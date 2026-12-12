"""Build & package Fate/Domination Automatic Rules Mod for Tabletop Simulator.

Usage:
    python tools/build.py [--no-copy-saves]
"""
import argparse
import json
import os
import re
import shutil
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

LUA_MODULES = [
    "config.lua",
    "rules_db.lua",
    "state.lua",
    "mana.lua",
    "board.lua",
    "power.lua",
    "scoring.lua",
    "skills.lua",
    "effects.lua",
    "ui.lua",
    "main.lua",
]

# Event GMNotes metadata to non-destructively inject into Event & Climax cards
EVENT_GMNOTES = {
    "深山町的杀机": "event;mana=2;np_ban=0",
    "此世万恶之诅": "event;mana=0;np_ban=1",
    "新都，战起": "event;mana=2;np_ban=0",
    "怒焰滔天": "event;mana=2;np_ban=0",
    "此世恶之残影": "event;mana=0;np_ban=1",
    "暴风雨前，万籁俱寂": "event;mana=2;np_ban=0",
    "此世全部之恶": "event;mana=0;np_ban=1",
    "完美回路": "event;mana=2;np_ban=0",
    "遥远的幻梦": "event;mana=0;np_ban=0",
    "那一夜，命运在转折": "event;mana=2;np_ban=0",
    "天之杯，圣杯战争之终焉": "event;mana=6;np_ban=0;climax=1",
    "地狱门前，吾独伫": "event;mana=4;np_ban=0;climax=1",
    "那一夜，命运为之驻足": "event;mana=4;np_ban=0;climax=1",
    "致死后生": "event;mana=0;np_ban=1",
    "万象扭曲": "event;mana=0;np_ban=1",
    "片刻的安宁": "event;mana=0;np_ban=1",
    "灭世仪典": "event;mana=2;np_ban=0",
    "无拘之威": "event;mana=2;np_ban=0",
    "尘世英勇": "event;mana=0;np_ban=0",
    "万势尽出": "event;mana=2;np_ban=0",
    "猎宴之召": "event;mana=2;np_ban=0",
    "乾坤颠覆": "event;mana=2;np_ban=0",
    "意志的交锋": "event;mana=2;np_ban=0",
}

OBJECTIVE_GMNOTES = {
    "偷袭": "objective;vp=2",
    "铤而走险": "objective;vp=4",
    "协同": "objective;vp=2",
    "废墟荒地": "objective;vp=3",
    "地脉": "objective;vp=2",
    "占据高地": "objective;vp=3",
    "带回伊利亚": "objective;vp=5",
    "制衡威胁": "objective;vp=2",
    "宿命对决": "objective;vp=3",
    "固有结界": "objective;vp=2",
    "骑士之约，生死一战": "objective;vp=2",
    "力之试炼": "objective;vp=3",
    "险地，寸步难行": "objective;vp=2",
    "弹雨封天": "objective;vp=3",
    "献祭之地": "objective;vp=2",
    "神临之地": "objective;vp=3",
}


def bundle_lua():
    parts = [
        "-- ============================================================================",
        "-- Fate/Domination Automatic Rules System (Bundled Global LuaScript)",
        "-- Generated automatically by f:\\fate\\tools\\build.py - DO NOT EDIT DIRECTLY.",
        "-- ============================================================================\n",
    ]
    lua_dir = os.path.join(ROOT, "src", "lua")
    for mod in LUA_MODULES:
        p = os.path.join(lua_dir, mod)
        with open(p, "r", encoding="utf-8") as f:
            parts.append(f.read().rstrip() + "\n")
    return "\n".join(parts)


def load_and_check_xml():
    xml_path = os.path.join(ROOT, "src", "ui", "global.xml")
    with open(xml_path, "r", encoding="utf-8") as f:
        xml_text = f.read()
    # TTS XmlUI supports multiple top-level tags (<Defaults> + <Panel>), wrap to validate XML
    ET.fromstring(f"<TTSRoot>{xml_text}</TTSRoot>")
    return xml_text


SKIP_CARD_STATS_GUIDS = {
    "ca7252", "ed154c", "ab218a", "60aa4c", "9300b2", "79863c", "e8b225", "87b966",
    "e2267c", "53346c", "9dc944", "450d4b", "e8378f", "a879f4",
}
COMMAND_SPELL_HASH = "0B2C5A09E0FD1BE226E3636B2A0A2E1596B64366"
SERVANT_BACK_HASH = "EB547648E2A8701051047438913D852D076E9733"


def url_short_key(furl, sub_idx):
    clean = re.sub(r"[^a-zA-Z0-9]", "", furl or "")
    tail = clean[-32:] if len(clean) >= 32 else clean
    return f"{tail}#{sub_idx}"


def format_fd_gmnotes(stat):
    parts = [f"atk={1 if stat.get('has_atk') else 0}"]
    if stat.get("has_atk"):
        if stat.get("cost") is not None:
            parts.append(f"cost={stat['cost']}")
        if stat.get("power") is not None:
            parts.append(f"power={stat['power']}")
    types = stat.get("types") or []
    if types:
        parts.append("type=" + ",".join(types))
    if stat.get("x_expr"):
        parts.append(f"x={stat['x_expr']}")
    return "[FD]" + ";".join(parts)


def inject_mod_gmnotes(obj, root_guid, card_stats, count_ref):
    if obj.get("Name") in ("Card", "CardCustom"):
        nick = (obj.get("Nickname") or "").strip()
        existing_gm = (obj.get("GMNotes") or "").strip()
        ls = (obj.get("LuaScript") or "").strip()

        if not existing_gm and nick in EVENT_GMNOTES:
            obj["GMNotes"] = EVENT_GMNOTES[nick]
            count_ref[0] += 1
        elif not existing_gm and nick in OBJECTIVE_GMNOTES:
            obj["GMNotes"] = OBJECTIVE_GMNOTES[nick]
            count_ref[1] += 1
        elif root_guid not in SKIP_CARD_STATS_GUIDS and "spawnServant" not in ls and "getGMNotes" not in ls:
            cd = list(obj.get("CustomDeck", {}).values())
            d0 = cd[0] if cd else {}
            furl = d0.get("FaceURL", "")
            burl = d0.get("BackURL", "")
            if furl and COMMAND_SPELL_HASH not in burl and SERVANT_BACK_HASH not in burl:
                sk = url_short_key(furl, obj.get("CardID", 0) % 100)
                stat = card_stats.get(sk)
                if stat:
                    fd_tag = format_fd_gmnotes(stat)
                    if not existing_gm:
                        obj["GMNotes"] = fd_tag
                    elif "[FD]" not in existing_gm:
                        obj["GMNotes"] = existing_gm + "\n" + fd_tag
                    if stat.get("has_atk"):
                        count_ref[2] += 1
                    else:
                        count_ref[3] += 1

    for ch in obj.get("ContainedObjects", []):
        inject_mod_gmnotes(ch, root_guid, card_stats, count_ref)
    for st in obj.get("States", {}).values():
        inject_mod_gmnotes(st, root_guid, card_stats, count_ref)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--no-copy-saves", action="store_true", help="Do not copy output to TTS Saves folder")
    args = parser.parse_args()

    with open(os.path.join(ROOT, "config.json"), "r", encoding="utf-8") as f:
        cfg = json.load(f)

    bundled_lua = bundle_lua()
    xml_ui = load_and_check_xml()

    dist_dir = os.path.join(ROOT, "dist")
    os.makedirs(dist_dir, exist_ok=True)

    # Save readable Global.lua and Global.xml for inspection / TTS external editor
    with open(os.path.join(dist_dir, "Global.lua"), "w", encoding="utf-8") as f:
        f.write(bundled_lua)
    with open(os.path.join(dist_dir, "Global.xml"), "w", encoding="utf-8") as f:
        f.write(xml_ui)

    print(f"[build] Bundled {len(LUA_MODULES)} Lua modules ({len(bundled_lua):,} chars)")
    print(f"[build] Validated XmlUI ({len(xml_ui):,} chars)")

    src_mod = cfg["source_mod"]
    print(f"[build] Loading source mod: {src_mod}")
    with open(src_mod, "r", encoding="utf-8") as f:
        mod_data = json.load(f)

    mod_data["SaveName"] = cfg.get("save_display_name", "Fate/Domination [自动规则系统]")
    mod_data["LuaScript"] = bundled_lua
    mod_data["LuaScriptState"] = ""
    mod_data["XmlUI"] = xml_ui

    card_stats_path = os.path.join(ROOT, "src", "data", "card_stats.json")
    card_stats = {}
    if os.path.exists(card_stats_path):
        with open(card_stats_path, "r", encoding="utf-8") as f:
            card_stats = json.load(f)
        print(f"[build] Loaded {len(card_stats):,} extracted Servant/Master/Token card faces from card_stats.json")

    injected = [0, 0, 0, 0]
    for obj in mod_data.get("ObjectStates", []):
        inject_mod_gmnotes(obj, obj.get("GUID", ""), card_stats, injected)
    print(
        f"[build] Non-destructively tagged {injected[0]} Event/Climax cards, {injected[1]} Objective cards, "
        f"{injected[2]:,} Attack-stat card instances, and {injected[3]:,} Skill/Master/Token card instances with GMNotes"
    )

    out_mod = cfg["output_mod"]
    os.makedirs(os.path.dirname(out_mod), exist_ok=True)
    with open(out_mod, "w", encoding="utf-8") as f:
        json.dump(mod_data, f, ensure_ascii=False, indent=2)
    print(f"[build] Wrote output mod: {out_mod} ({os.path.getsize(out_mod):,} bytes)")

    if not args.no_copy_saves:
        saves_dir = cfg.get("tts_saves_dir")
        save_name = cfg.get("tts_save_name", "FateDomination_AutoRules.json")
        if saves_dir and os.path.isdir(saves_dir):
            dest = os.path.join(saves_dir, save_name)
            shutil.copy2(out_mod, dest)
            print(f"[build] Copied playable save to TTS Saves: {dest}")
        else:
            print(f"[build] Warning: TTS Saves directory not found: {saves_dir}", file=sys.stderr)


if __name__ == "__main__":
    main()
