"""Extract exact SnapPoints and object GUIDs from the source TTS mod JSON
and print/verify exact board geometry for src/lua/config.lua.
"""
import json

with open(r"f:\fate\config.json", "r", encoding="utf-8") as f:
    cfg = json.load(f)

with open(cfg["source_mod"], "r", encoding="utf-8") as f:
    data = json.load(f)

sps = [sp["Position"] for sp in data.get("SnapPoints", [])]
objs = {o["GUID"]: o for o in data.get("ObjectStates", [])}

# 1. VP Track: 4 columns (0..9, 10..19, 20..29, 30..39)
# From table image: bottom row is 0, 10, 20, 30 (z ~ -9.97), going UP (+z) to 9, 19, 29, 39 (z ~ +10.68)
vp_raw = [p for p in sps if 10.5 < p["x"] < 19.5 and -11 < p["z"] < 12]
cols = sorted(set(round(p["x"], 0) for p in vp_raw))
print("VP columns x:", cols, "total VP snap points:", len(vp_raw))
vp_points = []
for col_idx, cx in enumerate(sorted([11.46, 13.76, 16.03, 18.31])):
    col_pts = sorted([p for p in vp_raw if abs(p["x"] - cx) < 0.8], key=lambda p: p["z"])
    for row_idx, p in enumerate(col_pts):
        vp_val = col_idx * 10 + row_idx
        vp_points.append((vp_val, round(p["x"], 2), round(p["z"], 2)))

print(f"VP points mapped: {len(vp_points)} (0={vp_points[0]}, 5={vp_points[5]}, 10={vp_points[10]}, 39={vp_points[-1]})")

# 2. Seat zones verification
seats_meta = [
    ("Yellow", "51ca78", "9d5655", "df64f4", "f3d720", "bottom"),
    ("Orange", "ee27b1", "052d86", "acbdcb", "6485aa", "bottom"),
    ("Red",    "15f225", "32c43b", "2187b7", "1b9e2d", "bottom"),
    ("Green",  "92977d", "038914", "6d4faa", "5c3320", "left"),
    ("Blue",   "44a4af", "c2a746", "0f1961", "e49428", "top"),
    ("Purple", "64c73f", "8130a6", "166e85", "28d6db", "top"),
    ("White",  "7e612b", "2be8ea", "7ca6a6", "c362d1", "top"),
]

for color, mt_g, pc_g, hd_g, hand_g, orient in seats_meta:
    hd = objs[hd_g]["Transform"]
    cx, cz = hd["posX"], hd["posZ"]
    if orient == "bottom":
        mana = sorted([p for p in sps if abs(p["x"] - cx) < 12 and -24.6 < p["z"] < -24.0], key=lambda p: p["x"])
        # Attack zone: centered at holder.x, width ~8 (x in [cx-4.2, cx+4.2]), z in [-23.2, -16.5]
        # Skill zone: to the left of servant (x in [cx-12, cx-6.8]), z in [-23.2, -16.5]
        # Servant slot: (cx-5.2, -20.17)
        # Master slot: (cx+5.2, -20.17)
        atk_box = (round(cx - 4.2, 2), round(cx + 4.2, 2), -23.2, -16.4)
        skl_box = (round(cx - 12.2, 2), round(cx - 6.4, 2), -23.2, -16.4)
        srv_pos = (round(cx - 5.2, 2), -20.18)
        mst_pos = (round(cx + 5.2, 2), -20.18)
    elif orient == "top":
        mana = sorted([p for p in sps if abs(p["x"] - cx) < 12 and 24.0 < p["z"] < 24.6], key=lambda p: -p["x"])
        # Mirrored 180 deg:
        # Attack zone: centered at holder.x (actually slightly shifted by +0.3? Let's verify!)
        card_sps = [p for p in sps if abs(p["x"] - cx) < 12 and 16.5 < p["z"] < 23.2]
        atk_xs = sorted([p["x"] for p in card_sps if abs(p["z"] - 18.2) < 0.3])
        # For top row, 5 points at z~18.2: 3 are Attack (leftmost 3 of the 5? Wait: Skills are on RIGHT!)
        # Let's check: Blue holder x=-28.74. Card SPs at z~18.2: -31.63, -29.04, -26.45 (Attack!) and -21.25, -18.66 (Skills!)
        atk_center = atk_xs[1]
        atk_box = (round(atk_center - 4.2, 2), round(atk_center + 4.2, 2), 16.4, 23.2)
        skl_box = (round(atk_center + 6.4, 2), round(atk_center + 12.2, 2), 16.4, 23.2)
        srv_pos = (round(atk_center + 5.2, 2), 20.18)
        mst_pos = (round(atk_center - 5.2, 2), 20.18)
    else: # left (Green)
        mana = sorted([p for p in sps if -41.9 < p["x"] < -41.4 and -11 < p["z"] < 8], key=lambda p: -p["z"])
        # Green Attack zone: x in [-40.6, -34.0], z in [-4.8, 3.4]
        # Green Skill zone: x in [-40.6, -34.0], z in [5.8, 11.4]
        # Green Servant: (-37.56, 4.60), Master: (-37.57, -5.92)
        atk_box = (-40.6, -34.0, -4.8, 3.4)
        skl_box = (-40.6, -34.0, 5.8, 11.4)
        srv_pos = (-37.56, 4.60)
        mst_pos = (-37.57, -5.92)

    print(f"{color:6s}: mana={len(mana)} atk={atk_box} skl={skl_box} srv={srv_pos} mst={mst_pos}")
