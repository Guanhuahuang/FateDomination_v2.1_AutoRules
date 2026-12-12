"""Extract exact printed card types, mana costs, base powers, and dynamic X formulas
for all Servant, Master, Skill, Attack, Token, and NPC cards in Fate/Domination.

Outputs:
    f:/fate/src/data/card_stats.json
"""
import collections
import concurrent.futures
import json
import os
import re
import time
import cv2
import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_JSON = os.path.join(ROOT, "src", "data", "card_stats.json")

MOD_PATH = r"c:\Users\54430\OneDrive\Documents\My Games\Tabletop Simulator\Mods\Workshop\3505539385.json"
IMG_DIR = r"c:\Users\54430\OneDrive\Documents\My Games\Tabletop Simulator\Mods\Images"
CDN_CACHE_DIR = r"C:\Users\54430\.gemini\antigravity\brain\4d4d8bef-95b1-4e7b-8510-ab13321569f2\scratch\cdn_cache"

SKIP_TOP_GUIDS = {
    "ca7252", "ed154c", "ab218a", "60aa4c", "9300b2", "79863c", "e8b225", "87b966",
    "e2267c", "53346c", "9dc944", "450d4b", "e8378f", "a879f4",
}
COMMAND_SPELL_HASH = "0B2C5A09E0FD1BE226E3636B2A0A2E1596B64366"
SERVANT_BACK_HASH = "EB547648E2A8701051047438913D852D076E9733"


def url_short_key(furl, sub_idx):
    clean = re.sub(r"[^a-zA-Z0-9]", "", furl or "")
    tail = clean[-32:] if len(clean) >= 32 else clean
    return f"{tail}#{sub_idx}"


def build_cache_lookup():
    exact_map, tail25_map = {}, {}
    for d in (IMG_DIR, CDN_CACHE_DIR):
        if not os.path.exists(d):
            continue
        for fn in os.listdir(d):
            base, ext = os.path.splitext(fn)
            if ext.lower() not in (".png", ".jpg", ".jpeg", ".webp"):
                continue
            full = os.path.join(d, fn)
            exact_map[base.lower()] = full
            if len(base) >= 25:
                tail25_map[base[-25:].lower()] = full

    def find_cached(url):
        clean = re.sub(r"[^a-zA-Z0-9]", "", url or "").lower()
        if clean in exact_map:
            return exact_map[clean]
        for suf in ("png", "jpg", "jpeg"):
            if clean.endswith(suf) and clean[:-len(suf)] in exact_map:
                return exact_map[clean[:-len(suf)]]
        return tail25_map.get(clean[-25:]) if len(clean) >= 25 else None

    return find_cached


def strip_color_tags(s):
    return re.sub(r"\[[0-9A-Fa-f]{6}\]", "", s or "").replace("[-]", "")


def parse_x_formula(desc):
    d = strip_color_tags(desc or "")
    dl = d.lower()
    # 1. N - 2 * (round + 1)
    if re.search(r"16\s*减去\s*Y\s*的两倍.*Y\s*是当前轮数\s*\+\s*1", d):
        return "14-2R"
    # 2. N - 2 * round (16, 14, 12, etc.)
    m = re.search(r"X\s*(?:等于|为|是|=|is)\s*(\d+)\s*(?:减去|−|-|minus)\s*(?:the\s+)?(?:当前轮数的两倍|current\s+round\s+number\s+times\s+2)", d, re.I)
    if m:
        return f"{m.group(1)}-2R"
    # 3. VP / 5 rounded up
    if "vp divided by 5" in dl or ("战果" in d and "除以" in d and "5" in d):
        return "VP_DIV5_UP"
    # 4. 3 * opponents at location
    if "3 times the number of opponents at your location" in dl or ("所在地点" in d and "对手" in d and "3" in d and ("倍" in d or "×" in d)):
        return "3_OPP_LOC"
    # 5. 1 + active attacks
    if "1 plus the number" in dl and "active attack" in dl or ("1" in d and "激活攻击" in d and "加" in d):
        return "1_PLUS_ATK"
    # 6. 2 * active attacks
    if "twice the number of attacks you control" in dl or ("控制的攻击" in d and "两倍" in d) or ("激活攻击" in d and "2倍" in d):
        return "2_MUL_ATK"
    # 7. players - round
    if "number of players minus the round" in dl or ("玩家数" in d and "减去" in d and "轮数" in d):
        return "PLAYERS_MINUS_R"
    # 8. mana / 2 + 2 (max 10, round up)
    if "half your mana total plus 2" in dl or ("魔力" in d and "一半" in d and "+2" in d.replace(" ", "")):
        return "HALF_MANA_PLUS2_MAX10"
    # 9. 12 - skills in skill zone
    if "12" in d and "技能区中的技能数量" in d:
        return "12_MINUS_SKILLS"
    # 10. 5 * Lucks in discard (max 15)
    if ("5 times the number of [lucks] in your discard" in dl) or ("弃牌" in d and "幸运" in d and "5" in d):
        return "5_LUCK_DISC_MAX15"
    return "MANUAL"


def clean_mana_mask(m_box):
    sub = m_box.astype(np.float32)
    h, w = sub.shape[:2]
    r, g, b = sub[:, :, 0], sub[:, :, 1], sub[:, :, 2]
    fg = np.maximum(g - 0.35 * r, np.minimum(np.minimum(r, g), b))
    yy, xx = np.mgrid[0:h, 0:w]
    fg[(xx - (w + 29)) ** 2 + (yy - (h / 2.0)) ** 2 <= 33.5 ** 2] = 0
    fg[:, :3] = 0
    for r_idx in (0, 1, h - 2, h - 1):
        if 0 <= r_idx < h and (fg[r_idx, :] > 95).mean() > 0.45:
            fg[r_idx, :] = 0
    return (fg > 95).astype(np.uint8) * 255


def clean_power_mask(p_box):
    sub = p_box[:, :min(73, p_box.shape[1])].astype(np.float32)
    h, w = sub.shape[:2]
    r, g, b = sub[:, :, 0], sub[:, :, 1], sub[:, :, 2]
    min_c = np.minimum(np.minimum(r, g), b)
    bg_med = np.median(sub[10:34, 6:min(66, w)].reshape(-1, 3), axis=0)
    dist_bg = np.linalg.norm(sub - bg_med, axis=2)

    yy, xx = np.mgrid[0:h, 0:w]
    slanted = (xx + yy < 15) | (xx < 4)
    min_c[slanted] = 0
    dist_bg[slanted] = 0

    raw_fg = (min_c > 155) | (dist_bg > 115)
    for r_idx in (0, 1, h - 2, h - 1):
        if 0 <= r_idx < h and raw_fg[r_idx, :].mean() > 0.45:
            raw_fg[r_idx, :] = False
    return raw_fg.astype(np.uint8) * 255


def segment_glyphs(mask):
    num_l, labels, stats, _ = cv2.connectedComponentsWithStats(mask, connectivity=8)
    clean = np.zeros_like(mask)
    for lid in range(1, num_l):
        area = stats[lid, cv2.CC_STAT_AREA]
        bh = stats[lid, cv2.CC_STAT_HEIGHT]
        if area >= 14 and bh >= 10:
            clean[labels == lid] = 255

    col_cnt = (clean > 0).sum(axis=0)
    runs = []
    in_run, s = False, 0
    for x in range(len(col_cnt)):
        if col_cnt[x] >= 1 and not in_run:
            in_run, s = True, x
        elif col_cnt[x] == 0 and in_run:
            in_run = False
            if x - s >= 3:
                runs.append((s, x))
    if in_run and len(col_cnt) - s >= 3:
        runs.append((s, len(col_cnt)))

    # Merge top/bottom-clipped '0' halves (combined width 18..34px, gap <= 12px, touching top & bottom rows)
    merged_runs = []
    i = 0
    while i < len(runs):
        if i + 1 < len(runs):
            x0, x1 = runs[i]
            nx0, nx1 = runs[i + 1]
            comb_w = nx1 - x0
            gap = nx0 - x1
            if 18 <= comb_w <= 34 and gap <= 13:
                ls, rs = clean[:, x0:x1], clean[:, nx0:nx1]
                if ls[:2, :].any() and ls[-2:, :].any() and rs[:2, :].any() and rs[-2:, :].any():
                    merged_runs.append((x0, nx1))
                    i += 2
                    continue
        merged_runs.append(runs[i])
        i += 1

    final_runs = []
    for x0, x1 in merged_runs:
        w = x1 - x0
        if w >= 35:
            mid_slice = col_cnt[x0 + 8 : x1 - 10]
            if len(mid_slice) > 0 and mid_slice.min() <= 4:
                split_x = x0 + 8 + int(np.argmin(mid_slice))
                final_runs.append((x0, split_x))
                final_runs.append((split_x + 1, x1))
                continue
        final_runs.append((x0, x1))

    glyphs = []
    for x0, x1 in final_runs:
        sub = clean[:, x0:x1]
        ys = np.where(sub.sum(axis=1) > 0)[0]
        if len(ys) == 0:
            continue
        y0, y1 = ys[0], ys[-1] + 1
        if y1 - y0 < 12:
            continue
        g_crop = sub[y0:y1, :]
        gh, gw = g_crop.shape
        scale = 34.0 / max(1, gh)
        nw = min(28, max(4, int(round(gw * scale))))
        resized = cv2.resize(g_crop, (nw, 34), interpolation=cv2.INTER_AREA)
        canvas = np.zeros((38, 30), dtype=np.uint8)
        ox = (30 - nw) // 2
        canvas[2:36, ox:ox + nw] = resized
        glyphs.append((x0, x1, canvas))
    return glyphs


def main():
    t0 = time.time()
    find_cached = build_cache_lookup()
    with open(MOD_PATH, "r", encoding="utf-8") as f:
        data = json.load(f)

    all_faces = {}
    seed_basics = {}

    for o in data.get("ObjectStates", []):
        g = o.get("GUID", "")
        if g in SKIP_TOP_GUIDS:
            continue
        stack = [(o, "")]
        while stack:
            cur, kit = stack.pop()
            if cur.get("Name") in ("Card", "CardCustom"):
                cd = list(cur.get("CustomDeck", {}).values())
                d0 = cd[0] if cd else {}
                furl, burl = d0.get("FaceURL", ""), d0.get("BackURL", "")
                if furl and COMMAND_SPELL_HASH not in burl and SERVANT_BACK_HASH not in burl:
                    idx = cur.get("CardID", 0) % 100
                    cp = find_cached(furl)
                    nick = (cur.get("Nickname") or "").strip()
                    ls = (cur.get("LuaScript") or "").strip()
                    # Skip catalyst summon cards
                    if "spawnServant" in ls or "getGMNotes" in ls:
                        continue
                    if cp and nick in ("力量 3", "魔术 3", "敏捷 3", "幸运") and nick not in seed_basics:
                        seed_basics[nick] = (cp, d0.get("NumWidth", 1), d0.get("NumHeight", 1), idx)
                    key = (furl, idx)
                    if key not in all_faces:
                        all_faces[key] = {
                            "key": key,
                            "short_key": url_short_key(furl, idx),
                            "root": g,
                            "kit": kit,
                            "nick": nick,
                            "desc": (cur.get("Description") or "").strip(),
                            "nw": d0.get("NumWidth", 1),
                            "nh": d0.get("NumHeight", 1),
                            "idx": idx,
                            "cp": cp,
                            "furl": furl,
                        }
            for ch in cur.get("ContainedObjects", []):
                stack.append((ch, kit or (ch.get("Nickname") or "")))

    def crop_one(cp, nw, nh, idx):
        with Image.open(cp) as im:
            rgb = np.array(im.convert("RGB"))
        h, w = rgb.shape[:2]
        cw, ch = w // max(1, nw), h // max(1, nh)
        c, r = idx % max(1, nw), idx // max(1, nw)
        crop = rgb[r * ch:(r + 1) * ch, c * cw:(c + 1) * cw]
        if (crop.shape[1], crop.shape[0]) != (750, 1050):
            crop = cv2.resize(crop, (750, 1050), interpolation=cv2.INTER_LINEAR)
        return crop

    # Check Jason :: 撕裂天际的光辉之船 speaker icon corner quickly
    for v in all_faces.values():
        if v["nick"] == "撕裂天际的光辉之船" and v["cp"]:
            jc = crop_one(v["cp"], v["nw"], v["nh"], v["idx"])
            Image.fromarray(jc).resize((300, 420)).save(
                r"C:\Users\54430\.gemini\antigravity\brain\4d4d8bef-95b1-4e7b-8510-ab13321569f2\scratch\jason_card.png"
            )
            break

    pill_templates_half = {}
    for label, basic_nick in [("Strength", "力量 3"), ("Magic", "魔术 3"), ("Agility", "敏捷 3"), ("Special", "幸运")]:
        c = crop_one(*seed_basics[basic_nick])
        pill_templates_half[label] = cv2.resize(c[16:76, 16:235], (0, 0), fx=0.5, fy=0.5)

    for v in all_faces.values():
        if v["kit"] == "Sun Tzu" and v["nick"] == "三十六计" and v["cp"]:
            c = crop_one(v["cp"], v["nw"], v["nh"], v["idx"])
            pill_templates_half["NP"] = cv2.resize(c[16:76, 16:235], (0, 0), fx=0.5, fy=0.5)
            break

    ref_card = crop_one(*seed_basics["力量 3"])
    mana_circle_half = cv2.resize(ref_card[779:831, 502:554], (0, 0), fx=0.5, fy=0.5)
    sword_icon_half = cv2.resize(cv2.cvtColor(ref_card[779:831, 667:715], cv2.COLOR_RGB2GRAY), (0, 0), fx=0.5, fy=0.5)

    # Load scan_cache.pkl if available to avoid re-decoding 4005 PNGs, otherwise scan live
    cache_pkl = r"C:\Users\54430\.gemini\antigravity\brain\4d4d8bef-95b1-4e7b-8510-ab13321569f2\scratch\scan_cache.pkl"
    cached_boxes = {}
    if os.path.exists(cache_pkl):
        import pickle
        with open(cache_pkl, "rb") as pf:
            raw_res = pickle.load(pf)
        for st, v, d in raw_res:
            if st == "OK":
                cached_boxes[v["key"]] = d

    # Load or build verified 12-class glyph templates ('0'..'9', 'X', 'Y')
    tmpl_npz = os.path.join(ROOT, "src", "data", "glyph_templates.npz")
    templates = collections.defaultdict(list)
    if os.path.exists(tmpl_npz):
        npz = np.load(tmpl_npz)
        for k_arr in npz.files:
            ch_c = k_arr.split("_")[0]
            templates[ch_c].append(npz[k_arr])
    elif os.path.exists(cache_pkl):
        atk_list_orig = [(v, d) for st, v, d in raw_res if st == "OK" and d["has_atk"]]
        s72 = atk_list_orig[::max(1, len(atk_list_orig) // 72)][:72]
        seed_specs = [
            ("0", 0, "P", 0), ("0", 7, "M", 0), ("0", 8, "P", 1),
            ("1", 0, "M", 0), ("1", 5, "P", 0), ("1", 8, "P", 0),
            ("2", 21, "P", 0), ("2", 22, "M", 0),
            ("3", 1, "M", 0), ("3", 9, "P", 0),
            ("4", 1, "P", 0), ("4", 8, "M", 0),
            ("5", 2, "P", 0), ("5", 10, "M", 0),
            ("6", 10, "P", 0), ("6", 18, "M", 0),
            ("7", 6, "M", 0), ("7", 25, "P", 0),
            ("8", 6, "P", 0), ("8", 18, "P", 0),
            ("9", 15, "M", 0), ("9", 17, "P", 0),
            ("X", 48, "M", 0), ("X", 55, "P", 0),
        ]
        for ch_c, s_idx, side, g_pos in seed_specs:
            _, d = s72[s_idx]
            msk = clean_mana_mask(d["m_box"]) if side == "M" else clean_power_mask(d["p_box"])
            gs = segment_glyphs(msk)
            templates[ch_c].append(gs[g_pos][2].astype(np.float32) / 255.0)
        for v_item, d in atk_list_orig:
            if v_item["nick"] in ("重启动心脏都市", "法阿育·七轮转"):
                gs = segment_glyphs(clean_power_mask(d["p_box"]))
                if gs:
                    templates["Y"].append(gs[0][2].astype(np.float32) / 255.0)
                break
        os.makedirs(os.path.dirname(tmpl_npz), exist_ok=True)
        save_dict = {}
        for ch_c, tlist in templates.items():
            for idx_t, arr in enumerate(tlist):
                save_dict[f"{ch_c}_{idx_t}"] = arr
        np.savez_compressed(tmpl_npz, **save_dict)
        print(f"Saved reusable glyph templates to {tmpl_npz}")

    expected_classes = {"0", "1", "2", "3", "4", "5", "6", "7", "8", "9", "X", "Y"}
    assert set(templates.keys()) == expected_classes, f"Missing glyph templates: {expected_classes - set(templates.keys())}"
    print("Glyph template classes loaded (all 12 verified):", sorted(templates.keys()))

    def classify_box(box, is_mana):
        mask = clean_mana_mask(box) if is_mana else clean_power_mask(box)
        gs = segment_glyphs(mask)
        if not gs or len(gs) > 2:
            return None, 0.0
        chars = []
        min_conf = 1.0
        for _, _, canv in gs:
            cf = canv.astype(np.float32) / 255.0
            cf_norm = cf - cf.mean()
            denom_c = np.linalg.norm(cf_norm) + 1e-6
            best_ch, best_sc = "?", -1.0
            for ch_c, tlist in templates.items():
                for tm in tlist:
                    tm_norm = tm - tm.mean()
                    sc = float(np.sum(cf_norm * tm_norm) / (denom_c * (np.linalg.norm(tm_norm) + 1e-6)))
                    if sc > best_sc:
                        best_sc = sc
                        best_ch = ch_c
            chars.append(best_ch)
            min_conf = min(min_conf, best_sc)
        return "".join(chars), min_conf

    # Scan any uncached faces if needed
    need_live = [v for k, v in all_faces.items() if k not in cached_boxes and v["cp"]]
    if need_live:
        print(f"Scanning {len(need_live)} faces not in scan_cache.pkl...")
        for v in need_live:
            try:
                crop = crop_one(v["cp"], v["nw"], v["nh"], v["idx"])
                roi_p = cv2.resize(crop[0:350, 0:300], (150, 175))
                pills = [pn for pn, pt in pill_templates_half.items() if cv2.matchTemplate(roi_p, pt, cv2.TM_CCOEFF_NORMED).max() >= 0.64]
                roi_m = cv2.resize(crop[700:890, 470:590], (60, 95))
                _, max_m, _, loc_m = cv2.minMaxLoc(cv2.matchTemplate(roi_m, mana_circle_half, cv2.TM_CCOEFF_NORMED))
                roi_s = cv2.resize(cv2.cvtColor(crop[700:890, 634:746], cv2.COLOR_RGB2GRAY), (56, 95))
                _, max_s, _, loc_s = cv2.minMaxLoc(cv2.matchTemplate(roi_s, sword_icon_half, cv2.TM_CCOEFF_NORMED))
                has_atk = (max_m >= 0.54 and max_s >= 0.54 and abs(loc_m[1] - loc_s[1]) <= 7)
                m_box, p_box = None, None
                if has_atk:
                    y_top = 700 + (loc_m[1] + loc_s[1])
                    x_mc = 470 + loc_m[0] * 2
                    x_sw = 634 + loc_s[0] * 2
                    m_box = crop[max(0, y_top + 4):min(1050, y_top + 48), max(0, x_mc - 68):max(1, x_mc - 4)].copy()
                    p_box = crop[max(0, y_top + 4):min(1050, y_top + 48), max(0, x_sw - 78):max(1, x_sw - 2)].copy()
                cached_boxes[v["key"]] = {"pills": pills, "has_atk": has_atk, "m_box": m_box, "p_box": p_box}
            except Exception:
                pass

    # Assemble final card_stats.json
    db = {}
    unknown_digits = 0
    atk_total = 0
    skill_total = 0

    for k, v in sorted(all_faces.items(), key=lambda x: x[1]["short_key"]):
        sk = v["short_key"]
        d = cached_boxes.get(k)
        desc_clean = strip_color_tags(v["desc"])

        if not d:
            # Manual fallback for the 2 known 404 Gilgamesh Myth Creation NP cards
            if v["nick"] == "天地乖离开辟之星":
                db[sk] = {"nick": v["nick"], "kit": v["kit"], "has_atk": True, "cost": 8, "power": 15, "types": ["Special", "NP"]}
                continue
            elif v["nick"] == "王律之键":
                db[sk] = {"nick": v["nick"], "kit": v["kit"], "has_atk": True, "cost": 2, "power": 4, "types": ["Special", "NP"]}
                continue
            continue

        types = sorted(set(d["pills"]))
        if ("真名解放" in desc_clean or "noble phantasm" in desc_clean.lower()) and "NP" not in types and d["has_atk"]:
            # Only trust visual pill if pills exist; if no NP pill, note some skills just trigger [真名解放] (like Confucius 美德)
            pass

        entry = {
            "nick": v["nick"],
            "kit": v["kit"],
            "has_atk": bool(d["has_atk"]),
            "types": types,
        }

        if d["has_atk"]:
            atk_total += 1
            m_str, _ = classify_box(d["m_box"], True)
            p_str, _ = classify_box(d["p_box"], False)
            if not m_str or "?" in m_str or not p_str or "?" in p_str:
                unknown_digits += 1
            entry["cost"] = int(m_str) if (m_str and m_str.isdigit()) else (m_str or 0)
            entry["power"] = int(p_str) if (p_str and p_str.isdigit()) else (p_str or 0)
            if entry["cost"] in ("X", "Y") or entry["power"] in ("X", "Y"):
                entry["x_expr"] = parse_x_formula(v["desc"])
        else:
            skill_total += 1
            entry["cost"] = None
            entry["power"] = None

        db[sk] = entry

    os.makedirs(os.path.dirname(OUT_JSON), exist_ok=True)
    with open(OUT_JSON, "w", encoding="utf-8") as wf:
        json.dump(db, wf, ensure_ascii=False, indent=2)

    print(f"[{time.time()-t0:.2f}s] Wrote {len(db)} cards to {OUT_JSON} ({os.path.getsize(OUT_JSON):,} bytes)")
    print(f"  Attack-stat cards: {atk_total} (unknown digits: {unknown_digits}), Pure Skill/Master/Token cards: {skill_total}")


if __name__ == "__main__":
    main()
