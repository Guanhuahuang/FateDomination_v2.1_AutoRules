"""Static validator & cross-checker for Fate/Domination TTS Lua + XmlUI.

Checks:
1. Lua 5.2 (MoonSharp) syntax hygiene: balanced blocks, brackets, strings, forbidden Lua 5.3 ops,
   and UTF-8 multi-byte chars inside Lua pattern [...] classes.
2. XmlUI <-> Lua integrity:
   - Every onClick="fn" or onClick="fn(arg)" exists as a top-level Global function in Lua.
   - Every UI.setAttribute("id", ...) ID exists in global.xml.
3. Mod JSON integrity:
   - Every GUID referenced in config.lua exists in 3505539385.json.
   - 100% of Event/Climax cards (e2267c, 53346c, 9dc944) exist in rules_db.lua.
   - 100% of Objective cards (450d4b) exist in rules_db.lua.
"""
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def strip_lua_comments_and_strings(code):
    """Return code with comments and string literals replaced by spaces (for structural token check)."""
    out = []
    i = 0
    n = len(code)
    while i < n:
        ch = code[i]
        # Long comment --[[ ... ]]
        if code[i:i+4] == "--[[":
            end = code.find("]]", i + 4)
            if end == -1:
                raise SyntaxError("Unclosed block comment --[[")
            out.append("\n" * code[i:end+2].count("\n"))
            i = end + 2
        # Line comment --
        elif code[i:i+2] == "--":
            end = code.find("\n", i)
            if end == -1:
                break
            out.append("\n")
            i = end + 1
        # Double-quoted or single-quoted string
        elif ch in ('"', "'"):
            quote = ch
            i += 1
            while i < n:
                if code[i] == "\\":
                    i += 2
                    continue
                if code[i] == quote:
                    i += 1
                    break
                if code[i] == "\n":
                    raise SyntaxError(f"Unclosed string literal near char {i}")
                i += 1
            out.append(' "" ')
        else:
            out.append(ch)
            i += 1
    return "".join(out)


def check_lua_structure(lua_code):
    errors = []
    cleaned = strip_lua_comments_and_strings(lua_code)

    # 1. Forbidden Lua 5.3 integer division //
    if "//" in cleaned:
        errors.append("Found Lua 5.3 '//' operator (unsupported in TTS MoonSharp Lua 5.2)")

    # 2. Check bracket balance (), {}, []
    pairs = {"(": ")", "{": "}", "[": "]"}
    stack = []
    for line_no, line in enumerate(cleaned.splitlines(), 1):
        for ch in line:
            if ch in pairs:
                stack.append((ch, line_no))
            elif ch in pairs.values():
                if not stack or pairs[stack[-1][0]] != ch:
                    errors.append(f"Mismatched closing '{ch}' at line {line_no}")
                else:
                    stack.pop()
    for ch, line_no in stack:
        errors.append(f"Unclosed '{ch}' opened at line {line_no}")

    # 3. Check block keyword balance (function/if/for/while/do vs end, repeat vs until)
    # Note: 'for ... do' and 'while ... do' have a single 'end', so we count 'function', 'if', 'for', 'while', 'repeat'
    # and ignore 'do' that belongs to 'for'/'while'.
    tokens = re.findall(r"\b[A-Za-z_][A-Za-z0-9_]*\b", cleaned)
    block_stack = []
    expect_do = False
    for tok in tokens:
        if tok in ("for", "while"):
            block_stack.append(tok)
            expect_do = True
        elif tok == "do":
            if expect_do:
                expect_do = False
            else:
                block_stack.append("do")
        elif tok in ("function", "if", "repeat"):
            block_stack.append(tok)
        elif tok == "end":
            if not block_stack or block_stack[-1] == "repeat":
                errors.append("Unexpected 'end' token in Lua block structure")
            else:
                block_stack.pop()
        elif tok == "until":
            if not block_stack or block_stack[-1] != "repeat":
                errors.append("Unexpected 'until' without matching 'repeat'")
            else:
                block_stack.pop()
    if block_stack:
        errors.append(f"Unclosed Lua blocks remaining: {block_stack}")

    # 4. Check accidental UTF-8 characters inside Lua pattern [...] sets in string.match/gsub/find
    for m in re.finditer(r'string\.(?:match|gmatch|gsub)\([^,\n]+,\s*"([^"]+)"', lua_code):
        pat = m.group(1)
        for cls in re.findall(r'(?<!%)\[([^\]]+)\]', pat):
            if any(ord(c) > 127 for c in cls):
                errors.append(f"Non-ASCII character inside Lua pattern class [{cls}] in pattern {pat!r}")
    for m in re.finditer(r'string\.find\(([^()]+)\)', lua_code):
        call_args = m.group(1)
        # If plain=true is passed as 4th arg, [...] is literal text and safe
        if re.search(r',\s*true\s*$', call_args):
            continue
        pm = re.search(r',\s*"([^"]+)"', call_args)
        if pm:
            pat = pm.group(1)
            for cls in re.findall(r'(?<!%)\[([^\]]+)\]', pat):
                if any(ord(c) > 127 for c in cls):
                    errors.append(f"Non-ASCII character inside non-plain string.find pattern [{cls}] in {pat!r}")

    return errors


def check_xml_lua_links(xml_text, lua_code):
    errors = []
    root = ET.fromstring(f"<TTSRoot>{xml_text}</TTSRoot>")

    xml_ids = set()
    onclick_fns = set()
    for elem in root.iter():
        eid = elem.attrib.get("id")
        if eid:
            if eid in xml_ids:
                errors.append(f"Duplicate XmlUI id: {eid}")
            xml_ids.add(eid)
        oc = elem.attrib.get("onClick")
        if oc:
            fn = oc.split("(")[0].strip()
            onclick_fns.add(fn)

    # Check all Global functions in Lua (XmlUI handlers + 3D Card Button callbacks)
    global_fns = set(re.findall(r"^function\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(", lua_code, re.M))
    for fn in sorted(onclick_fns):
        if fn not in global_fns:
            errors.append(f"XmlUI onClick handler '{fn}' not found as Global Lua function")
    for card_cb in ("fd_act_btn_1", "fd_act_btn_2", "fd_act_btn_3", "fd_act_btn_4", "fd_act_x_dec", "fd_act_x_inc", "fd_act_x_info"):
        if card_cb not in global_fns:
            errors.append(f"3D Card Button callback '{card_cb}' not found as Global Lua function")

    # Check static UI.setAttribute("fd_...", ...) calls (exclude dynamic concatenations like "fd_row_" .. color)
    for m in re.finditer(r'UI\.setAttribute\(\s*"([^"]+)"\s*,', lua_code):
        ref_id = m.group(1)
        if ref_id not in xml_ids:
            errors.append(f"Lua UI.setAttribute references unknown XmlUI id: '{ref_id}'")

    # Check dynamic seat IDs referenced in ui.lua
    seats = ["Yellow", "Orange", "Red", "Green", "Blue", "Purple", "White"]
    for prefix in ("fd_row_", "fd_ov_name_", "fd_ov_loc_", "fd_ov_mana_", "fd_ov_vp_", "fd_ov_tn_", "fd_ov_pow_"):
        for s in seats:
            if (prefix + s) not in xml_ids:
                errors.append(f"Missing dynamic seat XmlUI id: {prefix + s}")
    for t in ("overview", "combat", "skills", "settings"):
        for prefix in ("fd_panel_", "fd_tab_"):
            if (prefix + t) not in xml_ids:
                errors.append(f"Missing tab XmlUI id: {prefix + t}")

    return errors, len(xml_ids), len(onclick_fns)


def check_mod_data_coverage(lua_code):
    errors = []
    with open(os.path.join(ROOT, "config.json"), "r", encoding="utf-8") as f:
        cfg = json.load(f)
    with open(cfg["source_mod"], "r", encoding="utf-8") as f:
        mod_data = json.load(f)

    top_guids = {o.get("GUID"): o for o in mod_data.get("ObjectStates", [])}

    # Check all GUIDs configured in config.lua
    with open(os.path.join(ROOT, "src", "lua", "config.lua"), "r", encoding="utf-8") as f:
        cfg_lua = f.read()
    ref_guids = re.findall(r'Guid\s*=\s*"([0-9a-f]{6})"', cfg_lua)
    for g in ref_guids:
        if g not in top_guids:
            errors.append(f"GUID '{g}' in config.lua not found in top-level ObjectStates of source mod")

    # Check 100% Event/Climax/Objective coverage in rules_db.lua
    with open(os.path.join(ROOT, "src", "lua", "rules_db.lua"), "r", encoding="utf-8") as f:
        rdb = f.read()

    event_cards = []
    for gid in ("e2267c", "53346c"):
        for c in top_guids[gid].get("ContainedObjects", []):
            event_cards.append(c.get("Nickname", "").strip())
    # Alt event deck 9dc944 inside Fate/Domination Kit b9ce5e
    for item in top_guids["b9ce5e"].get("ContainedObjects", []):
        if item.get("GUID") == "9dc944":
            for c in item.get("ContainedObjects", []):
                event_cards.append(c.get("Nickname", "").strip())

    for nm in event_cards:
        if f'["{nm}"]' not in rdb:
            errors.append(f"Event/Climax card '{nm}' missing from FD.EVENT_DB in rules_db.lua")

    obj_cards = [c.get("Nickname", "").strip() for c in top_guids["450d4b"].get("ContainedObjects", [])]
    for nm in set(obj_cards):
        if f'["{nm}"]' not in rdb:
            errors.append(f"Objective card '{nm}' missing from FD.OBJECTIVE_DB in rules_db.lua")

    return errors, len(ref_guids), len(event_cards), len(set(obj_cards))


def main():
    global_lua_path = os.path.join(ROOT, "dist", "Global.lua")
    global_xml_path = os.path.join(ROOT, "dist", "Global.xml")
    if not os.path.exists(global_lua_path):
        print("dist/Global.lua not found. Run tools/build.py first.", file=sys.stderr)
        sys.exit(1)

    with open(global_lua_path, "r", encoding="utf-8") as f:
        lua_code = f.read()
    with open(global_xml_path, "r", encoding="utf-8") as f:
        xml_text = f.read()

    all_errors = []

    e1 = check_lua_structure(lua_code)
    print(f"[validate] Lua 5.2 syntax/structure check: {'OK' if not e1 else f'{len(e1)} error(s)'}")
    all_errors.extend(e1)

    e2, n_ids, n_fns = check_xml_lua_links(xml_text, lua_code)
    print(f"[validate] XmlUI <-> Lua cross-check ({n_ids} IDs, {n_fns} handlers): {'OK' if not e2 else f'{len(e2)} error(s)'}")
    all_errors.extend(e2)

    e3, n_guids, n_ev, n_obj = check_mod_data_coverage(lua_code)
    print(f"[validate] Mod JSON coverage ({n_guids} GUIDs, {n_ev} Event/Climax cards, {n_obj} unique Objectives): {'OK' if not e3 else f'{len(e3)} error(s)'}")
    all_errors.extend(e3)

    if all_errors:
        print("\n=== VALIDATION FAILED ===")
        for err in all_errors:
            print("  -", err)
        sys.exit(1)
    else:
        print("\n=== ALL VALIDATIONS PASSED ===")


if __name__ == "__main__":
    main()
