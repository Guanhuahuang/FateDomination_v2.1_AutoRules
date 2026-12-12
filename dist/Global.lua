-- ============================================================================
-- Fate/Domination Automatic Rules System (Bundled Global LuaScript)
-- Generated automatically by f:\fate\tools\build.py - DO NOT EDIT DIRECTLY.
-- ============================================================================

-- ============================================================================
-- MODULE: config.lua
-- Exact board geometry, player seats, snap tracks, and constants extracted
-- from Workshop 3505539385 (Fate/Domination).
-- ============================================================================

FD = FD or {}

FD.VERSION = "2.1.0"

-- Ordered arrow path for step-by-step movement cost calculation & rollback:
-- Workshop --(1)--> Miyama --(2)--> Shinto --(2)--> Recon
FD.ARROW_ORDER = { Workshop = 1, Miyama = 2, Shinto = 3, Recon = 4 }
FD.ARROW_STEP_COSTS = {
    [1] = { from = "Workshop", to = "Miyama", cost = 1 },
    [2] = { from = "Miyama",   to = "Shinto", cost = 2 },
    [3] = { from = "Shinto",   to = "Recon",  cost = 2 },
}
FD.MOVEMENT_COSTS = {
    Workshop = { Miyama = 1, Shinto = 3, Recon = 5 },
    Miyama   = { Shinto = 2, Recon = 4 },
    Shinto   = { Recon = 2 },
}

FD.ATTACK_EXPAND_MODES = {
    [1] = { level = 1, name = "标准(2格)", halfWidth = 3.6 },
    [2] = { level = 2, name = "扩张(4格)", halfWidth = 7.2 },
    [3] = { level = 3, name = "超宽(6格)", halfWidth = 11.4 },
}

FD.PHASES = {
    { id = "PREP",   name = "准备阶段", en = "Preparation", color = "#4FC3F7", hint = "翻开本轮Event牌，自动回复魔力并摸牌" },
    { id = "DEPLOY", name = "部署阶段", en = "Deployment",  color = "#81C784", hint = "放置棋子（工坊+2/+1自动回蓝，进下阶段锁定）" },
    { id = "ACTION", name = "行动阶段", en = "Action",      color = "#FFB74D", hint = "沿箭头移动自动扣蓝，反悔退回原位自动退蓝" },
    { id = "COMBAT", name = "战斗阶段", en = "Combat",      color = "#E57373", hint = "翻开攻击牌自动扣蓝并实时计算各战场总威力" },
    { id = "END",    name = "结算阶段", en = "Cleanup",     color = "#BA68C8", hint = "自动结算各战场战果并移动积分榜标记(单人无交战分)" },
}

FD.SEAT_ORDER = { "Yellow", "Orange", "Red", "Green", "Blue", "Purple", "White" }

FD.BOARD = {
    eventDeckGuid     = "e2267c",
    climaxDeckGuid    = "53346c",
    objectiveDeckGuid = "450d4b",
    moonCellTileGuid  = "6e2b61",

    -- Active Event slot (top-left of Magic Workshop, right of Events deck)
    eventSlotPos      = { x = -8.70, y = 1.0, z = 8.05 },
    eventDeckPos      = { x = -14.66, y = 1.0, z = 8.14 },
    eventScanRadius   = 3.4,

    -- VP Track bounding box (0..39 main board) + 40..79 second scoreboard tile GUID
    vpTrackBox        = { xMin = 10.2, xMax = 19.6, zMin = -11.3, zMax = 12.0 },
    vpTrack2TileGuid  = "1ce40e",
}

-- 40 exact VP Track snap points: index 0..39
FD.VP_TRACK = {
    [0]  = { x = 11.47, z = -9.97 }, [1]  = { x = 11.47, z = -7.66 },
    [2]  = { x = 11.46, z = -5.36 }, [3]  = { x = 11.44, z = -3.09 },
    [4]  = { x = 11.47, z = -0.75 }, [5]  = { x = 11.46, z =  1.54 },
    [6]  = { x = 11.46, z =  3.85 }, [7]  = { x = 11.45, z =  6.10 },
    [8]  = { x = 11.46, z =  8.40 }, [9]  = { x = 11.45, z = 10.68 },

    [10] = { x = 13.76, z = -9.97 }, [11] = { x = 13.76, z = -7.65 },
    [12] = { x = 13.76, z = -5.37 }, [13] = { x = 13.76, z = -3.07 },
    [14] = { x = 13.77, z = -0.77 }, [15] = { x = 13.76, z =  1.51 },
    [16] = { x = 13.76, z =  3.81 }, [17] = { x = 13.75, z =  6.12 },
    [18] = { x = 13.76, z =  8.40 }, [19] = { x = 13.78, z = 10.67 },

    [20] = { x = 16.03, z = -9.94 }, [21] = { x = 16.04, z = -7.67 },
    [22] = { x = 16.03, z = -5.37 }, [23] = { x = 16.02, z = -3.06 },
    [24] = { x = 16.03, z = -0.76 }, [25] = { x = 16.03, z =  1.53 },
    [26] = { x = 16.04, z =  3.82 }, [27] = { x = 16.03, z =  6.12 },
    [28] = { x = 16.04, z =  8.41 }, [29] = { x = 16.04, z = 10.68 },

    [30] = { x = 18.30, z = -9.99 }, [31] = { x = 18.32, z = -7.67 },
    [32] = { x = 18.31, z = -5.37 }, [33] = { x = 18.30, z = -3.07 },
    [34] = { x = 18.31, z = -0.79 }, [35] = { x = 18.30, z =  1.53 },
    [36] = { x = 18.30, z =  3.83 }, [37] = { x = 18.31, z =  6.11 },
    [38] = { x = 18.31, z =  8.39 }, [39] = { x = 18.32, z = 10.68 },
}

-- 40 exact snap points on the second Scoreboard Tile (1ce40e): index 40..79 (covers 40-80 scoreboard!)
-- Includes both tile-local (lx, lz) so moving/rotating tile 1ce40e works dynamically, and default world (x, z) fallback.
FD.VP_TRACK_40_79 = {
    [40] = { lx =  0.3166, lz =  0.8893, x = 45.63, z = 13.90 },
    [41] = { lx =  0.3171, lz =  0.6935, x = 45.62, z = 16.16 },
    [42] = { lx =  0.3164, lz =  0.4886, x = 45.63, z = 18.52 },
    [43] = { lx =  0.3158, lz =  0.2848, x = 45.64, z = 20.88 },
    [44] = { lx =  0.3144, lz =  0.0876, x = 45.65, z = 23.15 },
    [45] = { lx =  0.3142, lz = -0.1116, x = 45.66, z = 25.45 },
    [46] = { lx =  0.3164, lz = -0.3131, x = 45.63, z = 27.77 },
    [47] = { lx =  0.3152, lz = -0.5076, x = 45.65, z = 30.02 },
    [48] = { lx =  0.3161, lz = -0.7108, x = 45.63, z = 32.36 },
    [49] = { lx =  0.3163, lz = -0.9100, x = 45.63, z = 34.66 },

    [50] = { lx =  0.1134, lz =  0.8951, x = 47.97, z = 13.83 },
    [51] = { lx =  0.1117, lz =  0.6965, x = 47.99, z = 16.13 },
    [52] = { lx =  0.1107, lz =  0.4906, x = 48.01, z = 18.50 },
    [53] = { lx =  0.1105, lz =  0.2876, x = 48.01, z = 20.84 },
    [54] = { lx =  0.1140, lz =  0.0860, x = 47.97, z = 23.17 },
    [55] = { lx =  0.1091, lz = -0.1113, x = 48.02, z = 25.45 },
    [56] = { lx =  0.1123, lz = -0.3119, x = 47.99, z = 27.76 },
    [57] = { lx =  0.1126, lz = -0.5057, x = 47.98, z = 30.00 },
    [58] = { lx =  0.1120, lz = -0.7107, x = 47.99, z = 32.36 },
    [59] = { lx =  0.1099, lz = -0.9178, x = 48.01, z = 34.75 },

    [60] = { lx = -0.0906, lz =  0.8938, x = 50.33, z = 13.85 },
    [61] = { lx = -0.0898, lz =  0.6964, x = 50.32, z = 16.13 },
    [62] = { lx = -0.0886, lz =  0.4886, x = 50.30, z = 18.52 },
    [63] = { lx = -0.0901, lz =  0.2865, x = 50.32, z = 20.86 },
    [64] = { lx = -0.0907, lz =  0.0873, x = 50.33, z = 23.15 },
    [65] = { lx = -0.0914, lz = -0.1131, x = 50.34, z = 25.47 },
    [66] = { lx = -0.0933, lz = -0.3105, x = 50.36, z = 27.74 },
    [67] = { lx = -0.0910, lz = -0.5097, x = 50.33, z = 30.04 },
    [68] = { lx = -0.0900, lz = -0.7119, x = 50.32, z = 32.38 },
    [69] = { lx = -0.0899, lz = -0.9108, x = 50.32, z = 34.67 },

    [70] = { lx = -0.2975, lz =  0.8929, x = 52.71, z = 13.86 },
    [71] = { lx = -0.2965, lz =  0.6948, x = 52.70, z = 16.15 },
    [72] = { lx = -0.2972, lz =  0.4870, x = 52.71, z = 18.54 },
    [73] = { lx = -0.2946, lz =  0.2923, x = 52.68, z = 20.79 },
    [74] = { lx = -0.2960, lz =  0.0927, x = 52.70, z = 23.09 },
    [75] = { lx = -0.2951, lz = -0.1107, x = 52.69, z = 25.44 },
    [76] = { lx = -0.2957, lz = -0.3114, x = 52.69, z = 27.75 },
    [77] = { lx = -0.2943, lz = -0.5105, x = 52.68, z = 30.05 },
    [78] = { lx = -0.2968, lz = -0.7127, x = 52.71, z = 32.39 },
    [79] = { lx = -0.2959, lz = -0.9101, x = 52.70, z = 34.66 },
}

-- Resolve world position {x, y, z} of any VP Track cell 0..79 (dynamically tracks movable 40-80 tile 1ce40e!)
function FD.getVPCellWorldPos(cell)
    local c = math.max(0, math.min(79, math.floor(cell)))
    if c <= 39 then
        local pt = FD.VP_TRACK[c] or FD.VP_TRACK[0]
        return { x = pt.x, y = 1.18, z = pt.z }
    end
    local entry = FD.VP_TRACK_40_79[c] or FD.VP_TRACK_40_79[79]
    local tile2 = FD.BOARD.vpTrack2TileGuid and getObjectFromGUID(FD.BOARD.vpTrack2TileGuid) or nil
    if tile2 then
        local ok, wp = pcall(function()
            return tile2.positionToWorld({ x = entry.lx, y = 0.22, z = entry.lz })
        end)
        if ok and wp and wp.x and wp.z then
            return { x = wp.x, y = math.max(1.18, (wp.y or 1.0) + 0.16), z = wp.z }
        end
    end
    return { x = entry.x, y = 1.18, z = entry.z }
end

-- Check whether a 3D position sits on either the 0..39 main VP track OR the 40..79 second scoreboard tile
function FD.isPosOnAnyVPTrack(pos)
    if not pos then return false end
    if FD.inBox(pos, FD.BOARD.vpTrackBox) then
        return true
    end
    local tile2 = FD.BOARD.vpTrack2TileGuid and getObjectFromGUID(FD.BOARD.vpTrack2TileGuid) or nil
    if tile2 then
        local ok, lp = pcall(function() return tile2.positionToLocal(pos) end)
        if ok and lp and math.abs(lp.x) <= 0.48 and math.abs(lp.z) <= 1.06 then
            return true
        end
    else
        if pos.x >= 44.0 and pos.x <= 54.4 and pos.z >= 12.2 and pos.z <= 36.2 then
            return true
        end
    end
    return false
end

-- Map locations
FD.LOCATIONS = {
    Workshop = {
        id = "Workshop",
        name = "魔术工坊",
        en = "Magic Workshop",
        hasCombat = false,
        baseVP = 0,
        nextArrow = "Miyama",
        -- Full Workshop location box (standing outside the 4 manaSlots counts as in Workshop with +0 mana)
        box = { xMin = -11.45, xMax = 10.18, zMin = 4.18, zMax = 12.05 },
        -- Strictly the 4 printed [+2 / +1 + green circle] cells (excludes left artwork, top title, and bottom "1 v" arrow bar)
        manaSlots = {
            { x = 4.14, z = 9.03, mana = 2, label = "+2魔", radius = 1.05, box = { xMin = 1.85, xMax = 5.32, zMin = 8.03, zMax = 10.02 } },
            { x = 4.13, z = 7.00, mana = 1, label = "+1魔", radius = 1.05, box = { xMin = 1.85, xMax = 5.32, zMin = 5.98, zMax = 7.99 } },
            { x = 8.35, z = 9.02, mana = 1, label = "+1魔", radius = 1.05, box = { xMin = 6.00, xMax = 9.55, zMin = 8.03, zMax = 10.02 } },
            { x = 8.32, z = 6.99, mana = 1, label = "+1魔", radius = 1.05, box = { xMin = 6.00, xMax = 9.55, zMin = 5.98, zMax = 7.99 } },
        },
        terrainSlots = {},
    },
    Miyama = {
        id = "Miyama",
        name = "深山町",
        en = "Miyama",
        hasCombat = true,
        baseVP = 2,
        nextArrow = "Shinto",
        box = { xMin = -11.45, xMax = 10.18, zMin = -3.42, zMax = 4.18 },
        objBox = { xMin = -11.4, xMax = 5.9, zMin = -3.3, zMax = 4.0 },
        -- Strictly the printed +3 / +1 grey terrain boxes; anywhere else in Miyama.box is non-terrain Miyama (still in Miyama combat!)
        terrainSlots = {
            { x = 8.28, z =  1.22, bonus = 3, label = "地利+3", radius = 0.85, box = { xMin = 6.00, xMax = 9.62, zMin =  0.24, zMax = 2.20 } },
            { x = 8.27, z = -0.83, bonus = 1, label = "地利+1", radius = 0.85, box = { xMin = 6.00, xMax = 9.62, zMin = -1.82, zMax = 0.18 } },
        },
        manaSlots = {},
    },
    Shinto = {
        id = "Shinto",
        name = "新都",
        en = "Shinto",
        hasCombat = true,
        baseVP = 3,
        nextArrow = "Recon",
        box = { xMin = -11.45, xMax = 10.18, zMin = -12.05, zMax = -3.42 },
        objBox = { xMin = -11.4, xMax = 5.9, zMin = -11.8, zMax = -3.55 },
        -- Strictly the printed +3 / +1 grey terrain boxes; anywhere else in Shinto.box is non-terrain Shinto (still in Shinto combat!)
        terrainSlots = {
            { x = 8.32, z = -6.53, bonus = 3, label = "地利+3", radius = 0.85, box = { xMin = 6.00, xMax = 9.62, zMin = -7.50, zMax = -5.54 } },
            { x = 8.37, z = -8.56, bonus = 1, label = "地利+1", radius = 0.85, box = { xMin = 6.00, xMax = 9.62, zMin = -9.56, zMax = -7.56 } },
        },
        manaSlots = {},
    },
    Recon = {
        id = "Recon",
        name = "侦察",
        en = "Recon",
        hasCombat = false,
        baseVP = 2,
        nextArrow = "Workshop",
        box = { xMin = -18.55, xMax = -11.45, zMin = -12.05, zMax = -3.42 },
        terrainSlots = {},
        manaSlots = {},
    },
    MoonCell = {
        id = "MoonCell",
        name = "月之圣杯",
        en = "Moon Cell",
        hasCombat = true, -- Only if Moon Cancer is/was here; otherwise +2 Mana
        baseVP = 3,
        nextArrow = nil,
        box = { xMin = 20.0, xMax = 28.0, zMin = -11.5, zMax = 1.5 },
        objBox = { xMin = 20.2, xMax = 27.6, zMin = -5.2, zMax = 1.2 },
        terrainSlots = {},
        manaSlots = {},
    },
}

FD.LOCATION_ORDER = { "Miyama", "Shinto", "Workshop", "Recon", "MoonCell" }

-- All 7 player seats with exact GUIDs, Mana Tracks (0..12), and Zone Boxes
FD.SEATS = {
    Yellow = {
        color = "Yellow", label = "黄", hex = "#E7E52C", orient = "bottom",
        manaTokenGuid = "51ca78", powerCounterGuid = "9d5655", holderGuid = "df64f4",
        -- Attack Zone: ONLY the top Unrevealed Card Holder strip (z ~ -14.66), strictly above dark Command Spell row (-18.2) & red Skill row (-21.8)
        attackCenter = { x = -26.93, z = -14.66 },
        attackDepth  = { min = -16.45, max = -12.85 },
        commandBox   = { xMin = -31.0, xMax = -22.8, zMin = -19.9, zMax = -16.5 },
        skillBox     = { xMin = -31.0, xMax = -22.8, zMin = -23.4, zMax = -20.0 },
        extraSkillBox = { xMin = -39.5, xMax = -33.2, zMin = -23.4, zMax = -16.5 },
        masterPos  = { x = -32.04, z = -20.17 },
        servantPos = { x = -21.64, z = -20.16 },
        deckPosA   = { x = -19.03, z = -21.78 },
        deckPosB   = { x = -18.59, z = -18.53 },
        matBox     = { xMin = -39.8, xMax = -17.0, zMin = -25.2, zMax = -12.8 },
        manaTrack  = {
            [0]  = { x = -34.23, z = -24.32 }, [1]  = { x = -32.82, z = -24.32 },
            [2]  = { x = -31.43, z = -24.32 }, [3]  = { x = -30.06, z = -24.33 },
            [4]  = { x = -28.64, z = -24.32 }, [5]  = { x = -27.24, z = -24.31 },
            [6]  = { x = -25.86, z = -24.33 }, [7]  = { x = -24.47, z = -24.31 },
            [8]  = { x = -23.06, z = -24.33 }, [9]  = { x = -21.68, z = -24.32 },
            [10] = { x = -20.27, z = -24.33 }, [11] = { x = -18.88, z = -24.34 },
            [12] = { x = -17.48, z = -24.33 },
        },
        manaStep = { x = 1.396, z = 0 },
    },
    Orange = {
        color = "Orange", label = "橙", hex = "#F4641D", orient = "bottom",
        manaTokenGuid = "ee27b1", powerCounterGuid = "052d86", holderGuid = "acbdcb",
        attackCenter = { x = 0.75, z = -14.73 },
        attackDepth  = { min = -16.45, max = -12.85 },
        commandBox   = { xMin = -3.4, xMax = 4.9, zMin = -19.9, zMax = -16.5 },
        skillBox     = { xMin = -3.4, xMax = 4.9, zMin = -23.4, zMax = -20.0 },
        extraSkillBox = { xMin = -11.8, xMax = -5.5, zMin = -23.4, zMax = -16.5 },
        masterPos  = { x = -4.41, z = -20.17 },
        servantPos = { x = 5.98, z = -20.14 },
        deckPosA   = { x = 8.57, z = -21.80 },
        deckPosB   = { x = 9.04, z = -18.52 },
        matBox     = { xMin = -12.0, xMax = 10.6, zMin = -25.2, zMax = -12.8 },
        manaTrack  = {
            [0]  = { x = -6.61, z = -24.31 }, [1]  = { x = -5.21, z = -24.33 },
            [2]  = { x = -3.83, z = -24.33 }, [3]  = { x = -2.43, z = -24.30 },
            [4]  = { x = -1.03, z = -24.34 }, [5]  = { x =  0.37, z = -24.33 },
            [6]  = { x =  1.76, z = -24.34 }, [7]  = { x =  3.15, z = -24.32 },
            [8]  = { x =  4.54, z = -24.33 }, [9]  = { x =  5.94, z = -24.33 },
            [10] = { x =  7.34, z = -24.32 }, [11] = { x =  8.72, z = -24.33 },
            [12] = { x = 10.14, z = -24.34 },
        },
        manaStep = { x = 1.396, z = 0 },
    },
    Red = {
        color = "Red", label = "红", hex = "#DA1918", orient = "bottom",
        manaTokenGuid = "15f225", powerCounterGuid = "32c43b", holderGuid = "2187b7",
        attackCenter = { x = 28.36, z = -14.71 },
        attackDepth  = { min = -16.45, max = -12.85 },
        commandBox   = { xMin = 24.2, xMax = 32.5, zMin = -19.9, zMax = -16.5 },
        skillBox     = { xMin = 24.2, xMax = 32.5, zMin = -23.4, zMax = -20.0 },
        extraSkillBox = { xMin = 15.8, xMax = 22.1, zMin = -23.4, zMax = -16.5 },
        masterPos  = { x = 23.17, z = -20.20 },
        servantPos = { x = 33.59, z = -20.17 },
        deckPosA   = { x = 36.17, z = -21.79 },
        deckPosB   = { x = 36.66, z = -18.54 },
        matBox     = { xMin = 15.5, xMax = 38.5, zMin = -25.2, zMax = -12.8 },
        manaTrack  = {
            [0]  = { x = 20.99, z = -24.32 }, [1]  = { x = 22.38, z = -24.33 },
            [2]  = { x = 23.79, z = -24.33 }, [3]  = { x = 25.17, z = -24.32 },
            [4]  = { x = 26.57, z = -24.34 }, [5]  = { x = 27.97, z = -24.33 },
            [6]  = { x = 29.35, z = -24.34 }, [7]  = { x = 30.76, z = -24.33 },
            [8]  = { x = 32.15, z = -24.33 }, [9]  = { x = 33.53, z = -24.34 },
            [10] = { x = 34.95, z = -24.34 }, [11] = { x = 36.32, z = -24.32 },
            [12] = { x = 37.74, z = -24.33 },
        },
        manaStep = { x = 1.396, z = 0 },
    },
    Green = {
        color = "Green", label = "绿", hex = "#31B32B", orient = "left",
        manaTokenGuid = "92977d", powerCounterGuid = "038914", holderGuid = "6d4faa",
        attackCenter = { x = -32.15, z = -0.54 },
        attackDepth  = { min = -33.95, max = -30.25 },
        commandBox   = { xMin = -37.4, xMax = -34.0, zMin = -4.9, zMax = 3.5 },
        skillBox     = { xMin = -40.8, xMax = -37.5, zMin = -4.9, zMax = 3.5 },
        extraSkillBox = { xMin = -40.8, xMax = -33.8, zMin = 5.7, zMax = 11.6 },
        masterPos  = { x = -37.56, z = 4.60 },
        servantPos = { x = -37.57, z = -5.92 },
        deckPosA   = { x = -39.15, z = -8.57 },
        deckPosB   = { x = -35.94, z = -9.05 },
        matBox     = { xMin = -42.8, xMax = -30.2, zMin = -11.5, zMax = 12.0 },
        manaTrack  = {
            [0]  = { x = -41.65, z =   6.82 }, [1]  = { x = -41.65, z =   5.41 },
            [2]  = { x = -41.65, z =   3.99 }, [3]  = { x = -41.65, z =   2.60 },
            [4]  = { x = -41.67, z =   1.16 }, [5]  = { x = -41.65, z =  -0.24 },
            [6]  = { x = -41.65, z =  -1.65 }, [7]  = { x = -41.67, z =  -3.08 },
            [8]  = { x = -41.65, z =  -4.48 }, [9]  = { x = -41.65, z =  -5.91 },
            [10] = { x = -41.65, z =  -7.33 }, [11] = { x = -41.64, z =  -8.72 },
            [12] = { x = -41.66, z = -10.14 },
        },
        manaStep = { x = 0, z = -1.413 },
    },
    Blue = {
        color = "Blue", label = "蓝", hex = "#1E87FF", orient = "top",
        manaTokenGuid = "44a4af", powerCounterGuid = "c2a746", holderGuid = "0f1961",
        attackCenter = { x = -28.74, z = 14.74 },
        attackDepth  = { min = 12.85, max = 16.45 },
        commandBox   = { xMin = -33.2, xMax = -24.9, zMin = 16.5, zMax = 19.9 },
        skillBox     = { xMin = -33.2, xMax = -24.9, zMin = 20.0, zMax = 23.4 },
        extraSkillBox = { xMin = -22.8, xMax = -16.5, zMin = 16.5, zMax = 23.4 },
        masterPos  = { x = -23.82, z = 20.16 },
        servantPos = { x = -34.22, z = 20.18 },
        deckPosA   = { x = -36.83, z = 21.77 },
        deckPosB   = { x = -37.28, z = 18.53 },
        matBox     = { xMin = -39.2, xMax = -16.2, zMin = 12.8, zMax = 25.2 },
        manaTrack  = {
            [0]  = { x = -21.63, z = 24.33 }, [1]  = { x = -23.04, z = 24.32 },
            [2]  = { x = -24.43, z = 24.32 }, [3]  = { x = -25.82, z = 24.31 },
            [4]  = { x = -27.21, z = 24.33 }, [5]  = { x = -28.62, z = 24.32 },
            [6]  = { x = -30.02, z = 24.33 }, [7]  = { x = -31.41, z = 24.33 },
            [8]  = { x = -32.79, z = 24.32 }, [9]  = { x = -34.19, z = 24.33 },
            [10] = { x = -35.58, z = 24.32 }, [11] = { x = -36.97, z = 24.31 },
            [12] = { x = -38.37, z = 24.33 },
        },
        manaStep = { x = -1.395, z = 0 },
    },
    Purple = {
        color = "Purple", label = "紫", hex = "#A020F0", orient = "top",
        manaTokenGuid = "64c73f", powerCounterGuid = "8130a6", holderGuid = "166e85",
        attackCenter = { x = -1.51, z = 14.50 },
        attackDepth  = { min = 12.85, max = 16.45 },
        commandBox   = { xMin = -5.6, xMax = 2.7, zMin = 16.5, zMax = 19.9 },
        skillBox     = { xMin = -5.6, xMax = 2.7, zMin = 20.0, zMax = 23.4 },
        extraSkillBox = { xMin = 4.8, xMax = 11.1, zMin = 16.5, zMax = 23.4 },
        masterPos  = { x = 3.77, z = 20.19 },
        servantPos = { x = -6.62, z = 20.19 },
        deckPosA   = { x = -9.25, z = 21.78 },
        deckPosB   = { x = -9.69, z = 18.54 },
        matBox     = { xMin = -11.5, xMax = 11.4, zMin = 12.8, zMax = 25.2 },
        manaTrack  = {
            [0]  = { x =  5.96, z = 24.33 }, [1]  = { x =  4.57, z = 24.32 },
            [2]  = { x =  3.18, z = 24.32 }, [3]  = { x =  1.78, z = 24.32 },
            [4]  = { x =  0.39, z = 24.31 }, [5]  = { x = -1.02, z = 24.31 },
            [6]  = { x = -2.40, z = 24.33 }, [7]  = { x = -3.80, z = 24.33 },
            [8]  = { x = -5.19, z = 24.31 }, [9]  = { x = -6.58, z = 24.31 },
            [10] = { x = -7.99, z = 24.33 }, [11] = { x = -9.38, z = 24.30 },
            [12] = { x = -10.78, z = 24.32 },
        },
        manaStep = { x = -1.395, z = 0 },
    },
    White = {
        color = "White", label = "白", hex = "#E8E8E8", orient = "top",
        manaTokenGuid = "7e612b", powerCounterGuid = "2be8ea", holderGuid = "7ca6a6",
        attackCenter = { x = 26.19, z = 14.73 },
        attackDepth  = { min = 12.85, max = 16.45 },
        commandBox   = { xMin = 22.0, xMax = 30.3, zMin = 16.5, zMax = 19.9 },
        skillBox     = { xMin = 22.0, xMax = 30.3, zMin = 20.0, zMax = 23.4 },
        extraSkillBox = { xMin = 32.4, xMax = 38.8, zMin = 16.5, zMax = 23.4 },
        masterPos  = { x = 31.39, z = 20.18 },
        servantPos = { x = 21.00, z = 20.15 },
        deckPosA   = { x = 18.37, z = 21.78 },
        deckPosB   = { x = 17.92, z = 18.55 },
        matBox     = { xMin = 16.2, xMax = 39.2, zMin = 12.8, zMax = 25.2 },
        manaTrack  = {
            [0]  = { x = 33.59, z = 24.31 }, [1]  = { x = 32.18, z = 24.30 },
            [2]  = { x = 30.79, z = 24.32 }, [3]  = { x = 29.41, z = 24.33 },
            [4]  = { x = 28.01, z = 24.32 }, [5]  = { x = 26.60, z = 24.33 },
            [6]  = { x = 25.22, z = 24.32 }, [7]  = { x = 23.81, z = 24.33 },
            [8]  = { x = 22.42, z = 24.33 }, [9]  = { x = 21.03, z = 24.33 },
            [10] = { x = 19.64, z = 24.32 }, [11] = { x = 18.24, z = 24.33 },
            [12] = { x = 16.84, z = 24.33 },
        },
        manaStep = { x = -1.396, z = 0 },
    },
}

-- Compute dynamic Attack Zone box for a seat given expandLevel (1=2 slots, 2=4 slots, 3=6 slots)
function FD.getSeatAttackBox(color, expandLevel)
    local seat = FD.SEATS[color]
    if not seat then return nil end
    local mode = FD.ATTACK_EXPAND_MODES[expandLevel or 1] or FD.ATTACK_EXPAND_MODES[1]
    local hw = mode.halfWidth

    -- Use live holder position if available (in case player moved it slightly)
    local cx, cz = seat.attackCenter.x, seat.attackCenter.z
    local holder = getObjectFromGUID(seat.holderGuid)
    if holder then
        local hp = holder.getPosition()
        cx, cz = hp.x, hp.z
    end

    if seat.orient == "left" then
        -- Green seat: vertical strip along Z, strictly right of Command Spell row
        return {
            xMin = seat.attackDepth.min,
            xMax = seat.attackDepth.max,
            zMin = cz - hw,
            zMax = cz + hw,
        }
    else
        -- Bottom & Top seats: horizontal strip along X, strictly on the Holder row (never touches dark Command Spell or red Skill rows!)
        return {
            xMin = cx - hw,
            xMax = cx + hw,
            zMin = seat.attackDepth.min,
            zMax = seat.attackDepth.max,
        }
    end
end

function FD.inBox(pos, box)
    if not pos or not box then return false end
    return pos.x >= box.xMin and pos.x <= box.xMax and pos.z >= box.zMin and pos.z <= box.zMax
end

function FD.dist2D(a, b)
    local dx = a.x - b.x
    local dz = a.z - b.z
    return math.sqrt(dx * dx + dz * dz)
end

function FD.trim(s)
    if not s then return "" end
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

function FD.stripColorTags(s)
    if not s then return "" end
    return (s:gsub("%[[%x][%x][%x][%x][%x][%x]%]", ""))
end

function FD.hexToRgb(hex)
    if not hex then return { 1, 1, 1 } end
    local h = hex:gsub("^#", "")
    local r = tonumber(string.sub(h, 1, 2), 16) or 255
    local g = tonumber(string.sub(h, 3, 4), 16) or 255
    local b = tonumber(string.sub(h, 5, 6), 16) or 255
    return { r / 255, g / 255, b / 255 }
end

-- UTF-8 safe truncation so Chinese Steam nicknames never get cut mid-character
function FD.utf8Sub(s, maxChars)
    if not s or s == "" then return "" end
    local i = 1
    local len = #s
    local chars = 0
    while i <= len and chars < maxChars do
        local b = string.byte(s, i)
        if b < 128 then
            i = i + 1
        elseif b < 224 then
            i = i + 2
        elseif b < 240 then
            i = i + 3
        else
            i = i + 4
        end
        chars = chars + 1
    end
    return string.sub(s, 1, i - 1)
end

-- ============================================================================
-- MODULE: rules_db.lua
-- Complete database for all 23 Event/Climax cards and 20 Objective cards,
-- plus bilingual (CN/EN) + GMNotes card parser.
-- ============================================================================

FD = FD or {}

-- All 23 Event & Climax cards (10 Main + 3 Climax + 10 Alt)
-- Keyed by exact Chinese Nickname, with aliases table for English / alternate spelling.
FD.EVENT_DB = {
    -- === Main Event Deck (e2267c) ===
    ["深山町的杀机"] = {
        name = "深山町的杀机", en = "Killers in Miyama", mana = 2,
        npBanned = false, isClimax = false,
        extraObjectives = { Miyama = 1 },
        summary = "回魔+2 | 深山町增加1张明置事件牌",
    },
    ["此世万恶之诅"] = {
        name = "此世万恶之诅", en = "Angra Mainyu's Curse", mana = 0,
        npBanned = true, isClimax = false,
        typeBonus = { Strength = 1 },
        summary = "回魔+0 | 力量+1(深山/新都) | 禁用宝具",
    },
    ["新都，战起"] = {
        name = "新都，战起", en = "Battle in Shinto", mana = 2,
        npBanned = false, isClimax = false,
        extraObjectives = { Shinto = 1 },
        summary = "回魔+2 | 新都增加1张明置事件牌",
    },
    ["怒焰滔天"] = {
        name = "怒焰滔天", en = "Overwhelming Rage", mana = 2,
        npBanned = false, isClimax = false,
        typeBonus = { Strength = 2 },
        summary = "回魔+2 | 力量+2(深山/新都)",
    },
    ["此世恶之残影"] = {
        name = "此世恶之残影", en = "Angra Mainyu's Shade", mana = 0,
        npBanned = true, isClimax = false,
        typeBonus = { Agility = 1 },
        summary = "回魔+0 | 敏捷+1(深山/新都) | 禁用宝具",
    },
    ["暴风雨前，万籁俱寂"] = {
        name = "暴风雨前，万籁俱寂", en = "Calm before the Storm", mana = 2,
        npBanned = false, isClimax = false,
        typeBonus = { Agility = 2 },
        summary = "回魔+2 | 敏捷+2(深山/新都)",
    },
    ["此世全部之恶"] = {
        name = "此世全部之恶", en = "Angra Mainyu's Essence", mana = 0,
        npBanned = true, isClimax = false,
        typeBonus = { Magic = 1 },
        summary = "回魔+0 | 魔术+1(深山/新都) | 禁用宝具",
    },
    ["完美回路"] = {
        name = "完美回路", en = "Perfect Flow", mana = 2,
        npBanned = false, isClimax = false,
        typeBonus = { Magic = 2 },
        summary = "回魔+2 | 魔术+2(深山/新都)",
    },
    ["遥远的幻梦"] = {
        name = "遥远的幻梦", en = "Visions of a Distant Life", mana = 0,
        npBanned = false, isClimax = false,
        specialRule = "matching_type_3",
        summary = "回魔+0 | 全部激活攻击含共同类别时+3总威力(深山/新都)",
    },
    ["那一夜，命运在转折"] = {
        name = "那一夜，命运在转折", en = "Turning Point", mana = 2,
        npBanned = false, isClimax = false,
        extraObjectives = { Miyama = 1, Shinto = 1 },
        summary = "回魔+2 | 深山町与新都各加1张明置事件牌",
    },

    -- === Climax Deck (53346c) ===
    ["天之杯，圣杯战争之终焉"] = {
        name = "天之杯，圣杯战争之终焉", en = "Heaven's Feel", mana = 6,
        npBanned = false, isClimax = true, climaxKeep = 2,
        closedLocations = { Shinto = true, Recon = true },
        workshopLimit = 1,
        extraObjectives = { Miyama = 2 },
        summary = "【高潮】回魔+6 | 前2名留下 | 关闭新都与侦察 | 深山+2事件",
    },
    ["地狱门前，吾独伫"] = {
        name = "地狱门前，吾独伫", en = "At the Gates of Hell", mana = 4,
        npBanned = false, isClimax = true, climaxKeep = 3,
        closedLocations = { Shinto = true, Recon = true },
        workshopLimit = 1,
        extraObjectives = { Miyama = 1 },
        summary = "【高潮】回魔+4 | 前3名留下 | 关闭新都与侦察 | 深山+1事件",
    },
    ["那一夜，命运为之驻足"] = {
        name = "那一夜，命运为之驻足", en = "The Night Fate Stood Still", mana = 4,
        npBanned = false, isClimax = true, climaxKeep = 4,
        extraObjectives = { Miyama = 1, Shinto = 1 },
        summary = "【高潮】回魔+4 | 前4名留下 | 深山与新都各+1事件",
    },

    -- === Alternate Event Deck (9dc944 in Fate/Domination Kit) ===
    ["致死后生"] = {
        name = "致死后生", en = "Desperate Struggle", mana = 0,
        npBanned = true, isClimax = false,
        specialRule = "higher_cost_1",
        summary = "回魔+0 | 费用高于战场内另一攻击时+1 | 禁用宝具",
    },
    ["万象扭曲"] = {
        name = "万象扭曲", en = "Twisted Reality", mana = 0,
        npBanned = true, isClimax = false,
        specialRule = "lower_base_1",
        summary = "回魔+0 | 基础威力低于战场内另一攻击时+1 | 禁用宝具",
    },
    ["片刻的安宁"] = {
        name = "片刻的安宁", en = "Moment of Respite", mana = 0,
        npBanned = true, isClimax = false,
        maxSkills = 1,
        summary = "回魔+0 | 深山/新都至多用1次技能 | 禁用宝具",
    },
    ["灭世仪典"] = {
        name = "灭世仪典", en = "Ruinous Ritual", mana = 2,
        npBanned = false, isClimax = false,
        specialRule = "most_magic_4",
        summary = "回魔+2 | 战场内魔术攻击最多者+4总威力(深山/新都)",
    },
    ["无拘之威"] = {
        name = "无拘之威", en = "Unbound Might", mana = 2,
        npBanned = false, isClimax = false,
        specialRule = "most_strength_4",
        summary = "回魔+2 | 战场内力量攻击最多者+4总威力(深山/新都)",
    },
    ["尘世英勇"] = {
        name = "尘世英勇", en = "Everyday Heroism", mana = 0,
        npBanned = false, isClimax = false,
        specialRule = "basic_only_4",
        summary = "回魔+0 | 仅控制基础攻击时+4总威力(胜+2战果)",
    },
    ["万势尽出"] = {
        name = "万势尽出", en = "All Out Onslaught", mana = 2,
        npBanned = false, isClimax = false,
        specialRule = "all_out_onslaught",
        summary = "回魔+2 | 战后全场总威力最高2名玩家各+4战果",
    },
    ["猎宴之召"] = {
        name = "猎宴之召", en = "Call to Hunt", mana = 2,
        npBanned = false, isClimax = false,
        specialRule = "most_agility_4",
        summary = "回魔+2 | 战场内敏捷攻击最多者+4总威力(深山/新都)",
    },
    ["乾坤颠覆"] = {
        name = "乾坤颠覆", en = "Subversive Plots", mana = 2,
        npBanned = false, isClimax = false,
        summary = "回魔+2 | 翻开新都事件牌，最低战果战场加1暗置事件牌",
    },
    ["意志的交锋"] = {
        name = "意志的交锋", en = "Clash of Wills", mana = 2,
        npBanned = false, isClimax = false,
        summary = "回魔+2 | 部署结束时最多人+NPC的战场加1明置事件牌",
    },
}

-- English name lookup mirror for Event DB
FD.EVENT_BY_EN = {}
for _, ev in pairs(FD.EVENT_DB) do
    if ev.en then
        FD.EVENT_BY_EN[string.lower(ev.en)] = ev
    end
end

-- All Battlefield Objective cards (Base 20 Fuyuki + Extended Edo / Trifas / Moon Cell)
-- Every card's `vp` value has been verified directly from its printed purple laurel badge.
FD.OBJECTIVE_DB = {
    -- === Base Fuyuki Objectives (450d4b) ===
    ["偷袭"] = { name = "偷袭", en = "Ambush", aliases = { "sneak attack" }, vp = 2, rule = "sneak_attack", summary = "2分 | 真名隐藏+5威力" },
    ["铤而走险"] = { name = "铤而走险", en = "Desperation Move", aliases = { "desperate odds" }, vp = 4, rule = "desperate_odds", summary = "4分 | 战果倒数1/2/3名+12/+8/+4" },
    ["协同"] = { name = "协同", en = "Synergize", aliases = { "synergy" }, vp = 2, rule = "synergy", summary = "2分 | 全部攻击有共同类别+4" },
    ["废墟荒地"] = { name = "废墟荒地", en = "Scavenge Ground Zero", aliases = { "ruined ground" }, vp = 3, rule = "no_terrain", summary = "3分 | 不提供地利" },
    ["占据高地"] = { name = "占据高地", en = "Take High Ground", aliases = { "high ground" }, vp = 3, rule = "double_terrain", summary = "3分 | 地利翻倍" },
    ["地脉"] = { name = "地脉", en = "Open Ley Line", aliases = { "leyline", "ley line" }, vp = 2, rule = "leyline_mana", summary = "2分 | 战后此战场玩家+2魔力" },
    ["制衡威胁"] = { name = "制衡威胁", en = "Contain Neutral Threat", aliases = { "neutralize threat" }, vp = 2, rule = "base4_plus1", summary = "2分 | 基础威力4+攻击+1(赢家+1令咒)" },
    ["宿命对决"] = { name = "宿命对决", en = "Fated Confrontation", aliases = { "fated duel" }, vp = 3, rule = "base12_to5", summary = "3分 | 基础威力1/2攻击变为5" },
    ["固有结界"] = { name = "固有结界", en = "Break Bounded Field", aliases = { "reality marble" }, vp = 2, rule = "reality_marble", summary = "2分 | 禁特殊攻击且禁止移动进出" },
    ["骑士之约，生死一战"] = { name = "骑士之约，生死一战", en = "Honorable Duel", aliases = { "duel of knights" }, vp = 2, rule = "type_bonus", attackType = "Strength", bonus = 2, summary = "2分 | 力量攻击+2" },
    ["力之试炼"] = { name = "力之试炼", en = "Test of Strength", aliases = { "trial of strength" }, vp = 3, rule = "type_bonus", attackType = "Strength", bonus = 3, summary = "3分 | 力量攻击+3" },
    ["险地，寸步难行"] = { name = "险地，寸步难行", en = "Difficult Terrain", aliases = { "treacherous terrain" }, vp = 2, rule = "type_bonus", attackType = "Agility", bonus = 2, summary = "2分 | 敏捷攻击+2" },
    ["弹雨封天"] = { name = "弹雨封天", en = "Suppressive Fire", aliases = { "barrage" }, vp = 3, rule = "type_bonus", attackType = "Agility", bonus = 3, summary = "3分 | 敏捷攻击+3" },
    ["献祭之地"] = { name = "献祭之地", en = "Sacrificial Grounds", aliases = { "sacrificial ground" }, vp = 2, rule = "type_bonus", attackType = "Magic", bonus = 2, summary = "2分 | 魔术攻击+2" },
    ["神临之地"] = { name = "神临之地", en = "Sacred Grounds", aliases = { "sacred ground" }, vp = 3, rule = "type_bonus", attackType = "Magic", bonus = 3, summary = "3分 | 魔术攻击+3" },
    ["带回伊利亚"] = { name = "带回伊利亚", en = "Bring Illya Back", aliases = { "retrieve illya" }, vp = 5, rule = "custom_reminder", summary = "5分 | 高分目标" },

    -- === Extended Objectives (Edo / Trifas / Moon Cell from e8378f, VP verified from card badges) ===
    ["力敌万钧"] = { name = "力敌万钧", vp = 3, rule = "type_bonus", attackType = "Strength", bonus = 2, summary = "3分 | 力量攻击+2" },
    ["弦上杀机"] = { name = "弦上杀机", vp = 3, rule = "type_bonus", attackType = "Agility", bonus = 2, summary = "3分 | 敏捷攻击+2" },
    ["扬帆起航"] = { name = "扬帆起航", vp = 3, rule = "type_bonus", attackType = "Magic", bonus = 2, summary = "3分 | 魔术攻击+2" },
    ["无念崩毁"] = { name = "无念崩毁", vp = 2, rule = "type_bonus", attackType = "Strength", bonus = 3, summary = "2分 | 力量攻击+3" },
    ["浮脆懿德"] = { name = "浮脆懿德", vp = 2, rule = "type_bonus", attackType = "Agility", bonus = 3, summary = "2分 | 敏捷攻击+3" },
    ["残虐研证"] = { name = "残虐研证", vp = 2, rule = "type_bonus", attackType = "Magic", bonus = 3, summary = "2分 | 魔术攻击+3" },
    ["激战余威"] = { name = "激战余威", vp = 2, rule = "type_threshold", attackType = "Strength", baseBonus = 1, highBonus = 3, threshold = 3, summary = "2分 | 力量+1(战场≥3张则+3)" },
    ["侧翼奇袭"] = { name = "侧翼奇袭", vp = 2, rule = "type_threshold", attackType = "Agility", baseBonus = 1, highBonus = 3, threshold = 3, summary = "2分 | 敏捷+1(战场≥3张则+3)" },
    ["地脉紊乱"] = { name = "地脉紊乱", vp = 2, rule = "type_threshold", attackType = "Magic", baseBonus = 1, highBonus = 3, threshold = 3, summary = "2分 | 魔术+1(战场≥3张则+3)" },
    ["蛮怒迸发"] = { name = "蛮怒迸发", vp = 3, rule = "type_or_penalty", attackType = "Strength", bonus = 2, penalty = -3, summary = "3分 | 力量+2，无力量-3" },
    ["空中作战"] = { name = "空中作战", vp = 3, rule = "type_or_penalty", attackType = "Agility", bonus = 2, penalty = -3, summary = "3分 | 敏捷+2，无敏捷-3" },
    ["蚀骨酸霖"] = { name = "蚀骨酸霖", vp = 3, rule = "type_or_penalty", attackType = "Magic", bonus = 2, penalty = -3, summary = "3分 | 魔术+2，无魔术-3" },
    ["一决雌雄"] = { name = "一决雌雄", vp = 3, rule = "dual_type_combo", typeA = "Strength", typeB = "Magic", bonus = 2, comboBonus = 4, summary = "3分 | 力/魔+2，双卡兼备+4" },
    ["寸土不让"] = { name = "寸土不让", vp = 3, rule = "dual_type_combo", typeA = "Agility", typeB = "Magic", bonus = 2, comboBonus = 4, summary = "3分 | 敏/魔+2，双卡兼备+4" },
    ["短兵相接"] = { name = "短兵相接", vp = 3, rule = "dual_type_combo", typeA = "Strength", typeB = "Agility", bonus = 2, comboBonus = 4, summary = "3分 | 力/敏+2，双卡兼备+4" },
    ["直至核心"] = { name = "直至核心", vp = 2, rule = "basic_plus", bonus = 2, summary = "2分 | 基础攻击+2" },
    ["不可仿物"] = { name = "不可仿物", vp = 2, rule = "no_basic_plus4", summary = "2分 | 无基础攻击+4" },
    ["寻觅虚无"] = { name = "寻觅虚无", vp = 3, rule = "missing_types_plus2", summary = "3分 | 每缺一种基础属性+2" },
    ["焚尽之炎"] = { name = "焚尽之炎", vp = 4, rule = "lowest_vp_plus8", summary = "4分 | 最低战果+8威力" },
    ["女神变生"] = { name = "女神变生", vp = 4, rule = "vp_gap_bonus", summary = "4分 | 按战果差+威力" },
    ["致命一击"] = { name = "致命一击", vp = 3, rule = "higher_vp_opp_plus5", summary = "3分 | 每有更高战果对手+5" },
    ["仿造神器"] = { name = "仿造神器", vp = 3, rule = "allow_np_here", summary = "3分 | 此战场不禁宝具" },
    ["严阵以待"] = { name = "严阵以待", vp = 2, rule = "ban_special_only", summary = "2分 | 禁特殊攻击" },
    ["优势火力学说"] = { name = "优势火力学说", vp = 3, rule = "custom_reminder", summary = "3分 | 复制基础特殊攻击" },
    ["势均力敌"] = { name = "势均力敌", vp = 2, rule = "class_plus3", summary = "2分 | 职阶攻击+3" },
    ["命运，于此斩断"] = { name = "命运，于此斩断", vp = 2, rule = "custom_reminder", summary = "2分 | 人数限制移动" },
    ["夺取灵泉"] = { name = "夺取灵泉", vp = 3, rule = "custom_reminder", summary = "3分 | 经过战场+2地利" },
    ["嵌合漩涡"] = { name = "嵌合漩涡", vp = 2, rule = "custom_reminder", summary = "2分 | 无法离开此战场" },
    ["干饭时间"] = { name = "干饭时间", vp = 2, rule = "custom_reminder", summary = "2分 | 弃牌换魔力" },
    ["战至终章"] = { name = "战至终章", vp = 4, climaxExtraVP = 2, rule = "custom_reminder", summary = "4分(高潮6分)" },
    ["无懈可击"] = { name = "无懈可击", vp = 2, rule = "custom_reminder", summary = "2分 | 真名已解放禁战斗能力" },
    ["时来运转"] = { name = "时来运转", vp = 2, rule = "custom_reminder", summary = "2分 | 摸弃同属性+2" },
    ["月背宇返"] = { name = "月背宇返", vp = 2, rule = "custom_reminder", summary = "2分 | 令咒双选效果" },
    ["游击战术"] = { name = "游击战术", vp = 3, rule = "custom_reminder", summary = "3分 | 离开窃取战果" },
    ["灵光一现"] = { name = "灵光一现", vp = 2, rule = "attack_cost_minus2", summary = "2分 | 攻击魔力消耗-2" },
    ["王之盛宴"] = { name = "王之盛宴", vp = 3, rule = "most_nonzero_plus4", summary = "3分 | 最多非0攻击+4" },
    ["破晓前的虚宁"] = { name = "破晓前的虚宁", vp = 7, vpMinusPer5Power = true, rule = "custom_reminder", summary = "7分(最高每5威力-1分)" },
    ["群魔乱舞"] = { name = "群魔乱舞", vp = 2, alwaysContested = true, rule = "custom_reminder", summary = "2分 | 单人也视作交战" },
    ["额外招募"] = { name = "额外招募", vp = 2, rule = "custom_reminder", summary = "2分 | 胜者获职阶技" },
    ["勘探"] = { name = "勘探", vp = 2, rule = "custom_reminder", summary = "2分 | 箭头移动消耗0" },
    ["刹那洞明"] = { name = "刹那洞明", vp = 2, rule = "custom_reminder", summary = "2分 | 首次真名解放+2分" },
    ["反叛"] = { name = "反叛", vp = 2, rule = "per_cs_minus1", summary = "2分 | 每令咒-1威力" },
    ["臭名昭著"] = { name = "臭名昭著", vp = 2, rule = "custom_reminder", summary = "2分 | 用特殊攻击-3分" },
    ["人体炼成"] = { name = "人体炼成", vp = 3, rule = "custom_reminder", summary = "3分 | 无暗置战后回魔" },
    ["战将何在"] = { name = "战将何在", vp = 3, rule = "custom_reminder", summary = "3分 | 未交战弃置回令咒" },
    ["震慑万军"] = { name = "震慑万军", vp = 3, rule = "custom_reminder", summary = "3分 | 20+威力+2分+3力" },
}

FD.OBJECTIVE_BY_EN = {}
for _, ob in pairs(FD.OBJECTIVE_DB) do
    if ob.en then
        FD.OBJECTIVE_BY_EN[string.lower(ob.en)] = ob
    end
    if ob.aliases then
        for _, al in ipairs(ob.aliases) do
            FD.OBJECTIVE_BY_EN[string.lower(al)] = ob
        end
    end
end

function FD.lookupEvent(name, desc, gmNotes)
    local cleanName = FD.trim(name or "")
    if cleanName ~= "" then
        if FD.EVENT_DB[cleanName] then
            return FD.EVENT_DB[cleanName]
        end
        local enHit = FD.EVENT_BY_EN[string.lower(cleanName)]
        if enHit then return enHit end
    end
    -- Fallback: parse GMNotes if tagged (e.g. "event;mana=2;np_ban=1")
    if gmNotes and gmNotes ~= "" then
        local manaStr = string.match(gmNotes, "mana=(%d+)")
        if manaStr then
            return {
                name = cleanName ~= "" and cleanName or "自定义Event",
                mana = tonumber(manaStr) or 0,
                npBanned = (string.find(gmNotes, "np_ban=1", 1, true) ~= nil),
                isClimax = (string.find(gmNotes, "climax=1", 1, true) ~= nil),
                summary = "自定义Event | 回魔+" .. manaStr,
            }
        end
    end
    -- Fallback: detect basic properties from description text
    if desc and desc ~= "" then
        local cleanDesc = FD.stripColorTags(desc)
        local npBan = (string.find(cleanDesc, "宝具无法使用", 1, true) ~= nil)
            or (string.find(cleanDesc, "宝具不能被使用", 1, true) ~= nil)
            or (string.find(string.lower(cleanDesc), "noble phantasms cannot be used", 1, true) ~= nil)
        if npBan or string.find(cleanDesc, "高潮阶段", 1, true) then
            return {
                name = cleanName ~= "" and cleanName or "未知Event",
                mana = 0,
                npBanned = npBan,
                isClimax = (string.find(cleanDesc, "高潮阶段", 1, true) ~= nil),
                summary = "识别自描述(未匹配魔力表，默认+0)",
                unknownMana = true,
            }
        end
    end
    return nil
end

function FD.lookupObjective(name, desc, gmNotes)
    local cleanName = FD.trim(name or "")
    local cleanDesc = FD.stripColorTags(desc or "")
    local gmVP = gmNotes and tonumber(string.match(gmNotes, "vp=(%d+)")) or nil

    local function withVP(entry)
        if not entry then return nil end
        if gmVP ~= nil and gmVP ~= entry.vp then
            local copy = {}
            for k, v in pairs(entry) do copy[k] = v end
            copy.vp = gmVP
            return copy
        end
        if entry.vp == nil then
            local copy = {}
            for k, v in pairs(entry) do copy[k] = v end
            copy.vp = 2
            return copy
        end
        return entry
    end

    -- Disambiguate Edo's "协同" (same base power) vs Fuyuki's "协同" (shared type)
    if cleanName == "协同" and string.find(cleanDesc, "相同基础威力", 1, true) then
        return withVP({ name = "协同(江户)", vp = 2, rule = "synergy_same_power", summary = "2分 | 有两张相同基础威力攻击+4" })
    end

    if cleanName ~= "" then
        if FD.OBJECTIVE_DB[cleanName] then
            return withVP(FD.OBJECTIVE_DB[cleanName])
        end
        local enHit = FD.OBJECTIVE_BY_EN[string.lower(cleanName)]
        if enHit then return withVP(enHit) end
    end

    -- Generic text fallback for any custom or English/Chinese variant objective card
    if cleanDesc ~= "" then
        local lower = string.lower(cleanDesc)
        local defVP = gmVP or 2
        if string.find(cleanDesc, "至少1个类别", 1, true) or string.find(lower, "matching type", 1, true) then
            return { name = cleanName ~= "" and cleanName or "协同", vp = defVP, rule = "synergy", summary = defVP .. "分 | 全部攻击有共同类别+4" }
        end
        if string.find(cleanDesc, "真名隐藏", 1, true) and string.find(cleanDesc, "+5", 1, true) then
            return { name = cleanName ~= "" and cleanName or "偷袭", vp = defVP, rule = "sneak_attack", summary = defVP .. "分 | 真名隐藏+5威力" }
        end
        if string.find(cleanDesc, "地利翻倍", 1, true) or string.find(lower, "terrain advantage twice", 1, true) then
            return { name = cleanName ~= "" and cleanName or "占据高地", vp = gmVP or 3, rule = "double_terrain", summary = (gmVP or 3) .. "分 | 地利翻倍" }
        end
        if string.find(cleanDesc, "不会提供任何地利", 1, true) or string.find(lower, "no terrain", 1, true) then
            return { name = cleanName ~= "" and cleanName or "废墟荒地", vp = gmVP or 3, rule = "no_terrain", summary = (gmVP or 3) .. "分 | 不提供地利" }
        end
        if string.find(cleanDesc, "获得2点魔力", 1, true) or string.find(lower, "gain 2 mana", 1, true) then
            return { name = cleanName ~= "" and cleanName or "地脉", vp = defVP, rule = "leyline_mana", summary = defVP .. "分 | 战后此战场玩家+2魔力" }
        end
        local nStr = string.match(cleanDesc, "力量.-%+(%d+)%s*威力") or string.match(lower, "strength[^%.]*%+(%d+)%s*power")
        if nStr then
            return { name = cleanName ~= "" and cleanName or "自定义事件", vp = defVP, rule = "type_bonus", attackType = "Strength", bonus = tonumber(nStr), summary = defVP .. "分 | 力量攻击+" .. nStr }
        end
        local nAgi = string.match(cleanDesc, "敏捷.-%+(%d+)%s*威力") or string.match(lower, "agility[^%.]*%+(%d+)%s*power")
        if nAgi then
            return { name = cleanName ~= "" and cleanName or "自定义事件", vp = defVP, rule = "type_bonus", attackType = "Agility", bonus = tonumber(nAgi), summary = defVP .. "分 | 敏捷攻击+" .. nAgi }
        end
        local nMag = string.match(cleanDesc, "魔术.-%+(%d+)%s*威力") or string.match(lower, "magic[^%.]*%+(%d+)%s*power")
        if nMag then
            return { name = cleanName ~= "" and cleanName or "自定义事件", vp = defVP, rule = "type_bonus", attackType = "Magic", bonus = tonumber(nMag), summary = defVP .. "分 | 魔术攻击+" .. nMag }
        end
        local nBas = string.match(cleanDesc, "基础攻击.-%+(%d+)%s*威力") or string.match(lower, "basic attack[^%.]*%+(%d+)%s*power")
        if nBas then
            return { name = cleanName ~= "" and cleanName or "自定义事件", vp = defVP, rule = "basic_plus", bonus = tonumber(nBas), summary = defVP .. "分 | 基础攻击+" .. nBas }
        end
    end

    if gmVP ~= nil then
        return { name = cleanName ~= "" and cleanName or "自定义事件", vp = gmVP, rule = "unknown", summary = gmVP .. "分 | 自定义事件" }
    end

    return nil
end

-- Parse structured GMNotes string (supports both "[FD]atk=1;cost=4;power=6;type=Strength,NP;x=16-2R" and manual "!tag power=6;type=Strength")
function FD.parseGMNotes(gmNotes)
    local meta = {}
    if not gmNotes or gmNotes == "" then return meta end

    local function applySegment(seg)
        if not seg or seg == "" then return end
        local atkFlag = string.match(seg, "atk=([01])")
        if atkFlag == "1" then meta.hasAttackStats = true
        elseif atkFlag == "0" then meta.hasAttackStats = false end

        local pRaw = string.match(seg, "power=([^;%s]+)")
        if pRaw then
            if pRaw == "X" or pRaw == "Y" then
                meta.powerDynamic = pRaw
                meta.hasAttackStats = true
            else
                local pn = tonumber(pRaw)
                if pn ~= nil then
                    meta.power = pn
                    meta.hasAttackStats = true
                end
            end
        end

        local cRaw = string.match(seg, "cost=([^;%s]+)")
        if cRaw then
            if cRaw == "X" or cRaw == "Y" then
                meta.costDynamic = cRaw
            else
                local cn = tonumber(cRaw)
                if cn ~= nil then meta.cost = cn end
            end
        end

        local xExpr = string.match(seg, "x=([^;%s]+)")
        if xExpr and xExpr ~= "" then
            meta.xExpr = xExpr
        end

        local t = string.match(seg, "type=([^;%c]+)")
        if t then
            meta.types = meta.types or {}
            for part in string.gmatch(t, "[^,]+") do
                local k = string.lower(FD.trim(part))
                if k == "strength" or k == "str" or k == "力量" then meta.types.Strength = true
                elseif k == "magic" or k == "mag" or k == "魔术" then meta.types.Magic = true
                elseif k == "agility" or k == "agi" or k == "敏捷" then meta.types.Agility = true
                elseif k == "special" or k == "spc" or k == "特殊" then meta.types.Special = true
                elseif k == "np" or k == "宝具" then
                    meta.isNP = true
                    meta.types.NP = true
                elseif k == "basic" or k == "基础" then meta.isBasic = true
                end
            end
        end

        local ph = string.match(seg, "phase=([^;%c]+)")
        if ph then
            meta.phases = meta.phases or {}
            for part in string.gmatch(ph, "[^,]+") do
                local k = string.upper(FD.trim(part))
                meta.phases[k] = true
            end
        end

        if string.find(string.lower(seg), "np=1", 1, true) then
            meta.isNP = true
            meta.types = meta.types or {}
            meta.types.NP = true
        end
    end

    -- First parse [FD]... line if present, then any manual !tag line without [FD] so manual tags can override
    local fdLine = string.match(gmNotes, "%[FD%]([^\r\n]+)")
    if fdLine then
        applySegment(fdLine)
    end
    for line in string.gmatch(gmNotes, "[^\r\n]+") do
        if not string.find(line, "[FD]", 1, true) then
            applySegment(line)
        end
    end

    return meta
end

-- Check if a card Nickname is a Servant Class Attack/Skill card (for Objective "势均力敌": 职阶攻击+3)
function FD.isClassCardName(name, lowerName)
    if not name or name == "" then return false end
    local cnClassKeys = {
        "剑阶", "剑介", "枪阶", "枪介", "弓阶", "弓介", "骑阶", "骑介",
        "法阶", "法介", "术阶", "术介", "杀阶", "杀介", "狂阶", "狂介",
        "盾阶", "盾介", "复仇者", "裁决者", "月之癌", "月癌", "伪装者",
        "降临者", "外乡人", "他人格", "职阶", "职介",
    }
    for _, kw in ipairs(cnClassKeys) do
        if string.find(name, kw, 1, true) then return true end
    end
    local ln = lowerName or string.lower(name)
    if string.find(ln, " class", 1, true)
        or string.find(ln, "ex saber", 1, true)
        or string.find(ln, "ex archer", 1, true)
        or string.find(ln, "ex lancer", 1, true)
        or string.find(ln, "ex rider", 1, true)
        or string.find(ln, "ex caster", 1, true)
        or string.find(ln, "ex assassin", 1, true) then
        return true
    end
    return false
end

-- Evaluate dynamic X (and Y) value for cards whose printed Cost or Base Power is X / Y
function FD.evaluateCardDynamicX(xExpr, guid, ownerColor, desc)
    if guid and FD.state and FD.state.cardXValues and FD.state.cardXValues[guid] ~= nil then
        return math.max(0, math.floor(tonumber(FD.state.cardXValues[guid]) or 0)), true
    end

    local curRound = (FD.state and FD.state.round) or 1
    local expr = xExpr or "MANUAL"

    -- Formula 1: N - 2 * round (e.g. 16-2R, 14-2R, 12-2R)
    local baseN = string.match(expr, "^(%d+)%-2R$")
    if baseN then
        return math.max(0, (tonumber(baseN) or 16) - 2 * curRound), false
    end

    -- Formula 2: VP / 5 rounded up
    if expr == "VP_DIV5_UP" and ownerColor and FD.getPlayerVP then
        local vp = FD.getPlayerVP(ownerColor) or 0
        return math.max(0, math.floor((vp + 4) / 5)), false
    end

    -- Formula 3: 3 * opponents at your location
    if expr == "3_OPP_LOC" and ownerColor and FD.getPlayerLocation and FD.getActivePlayers then
        local myLoc = FD.getPlayerLocation(ownerColor)
        local oppCnt = 0
        if myLoc and myLoc.locId ~= "NONE" then
            for _, c in ipairs(FD.getActivePlayers()) do
                if c ~= ownerColor then
                    local ol = FD.getPlayerLocation(c)
                    if ol and ol.locId == myLoc.locId then
                        oppCnt = oppCnt + 1
                    end
                end
            end
        end
        return 3 * oppCnt, false
    end

    -- Formula 4 & 5: 1 + active attacks / 2 * active attacks
    if (expr == "1_PLUS_ATK" or expr == "2_MUL_ATK") and ownerColor and FD.SEATS[ownerColor] then
        local atkBox = FD.getSeatAttackBox(ownerColor, (FD.state and FD.state.attackExpandLevel) or 1)
        local cnt = 0
        if atkBox then
            for _, obj in ipairs(getAllObjects()) do
                if obj.type == "Card" and not obj.is_face_down and FD.inBox(obj.getPosition(), atkBox) then
                    cnt = cnt + 1
                end
            end
        end
        if expr == "1_PLUS_ATK" then return 1 + cnt, false end
        return 2 * cnt, false
    end

    -- Formula 6: number of players minus round
    if expr == "PLAYERS_MINUS_R" and FD.getActivePlayers then
        local nPlayers = #FD.getActivePlayers()
        return math.max(0, nPlayers - curRound), false
    end

    -- Formula 7: half your mana + 2 (round up, max 10)
    if expr == "HALF_MANA_PLUS2_MAX10" and ownerColor and FD.getPlayerMana then
        local m = FD.getPlayerMana(ownerColor) or 0
        return math.min(10, math.floor((m + 1) / 2) + 2), false
    end

    -- Formula 8: 12 - skills in skill zone
    if expr == "12_MINUS_SKILLS" and ownerColor and FD.SEATS[ownerColor] then
        local seat = FD.SEATS[ownerColor]
        local skCnt = 0
        for _, obj in ipairs(getAllObjects()) do
            if obj.type == "Card" then
                local p = obj.getPosition()
                if FD.inBox(p, seat.skillBox) or (seat.extraSkillBox and FD.inBox(p, seat.extraSkillBox)) then
                    skCnt = skCnt + 1
                end
            end
        end
        return math.max(0, 12 - skCnt), false
    end

    -- Formula 9: 5 * Luck cards in discard (max 15)
    if expr == "5_LUCK_DISC_MAX15" and ownerColor and FD.countCardInDiscard then
        local lucks = FD.countCardInDiscard(ownerColor, "幸运", "luck")
        return math.min(15, 5 * lucks), false
    end

    -- Fallback description parse in case a custom card has "X = 16 - 当前轮数的两倍" without xExpr tag
    if desc and desc ~= "" then
        local dBase = string.match(desc, "X%s*=%s*(%d+).-%s*当前轮数的两倍")
            or string.match(desc, "X等于(%d+)减去当前轮数的两倍")
            or string.match(string.lower(desc), "x is (%d+) minus the current round number times 2")
        if dBase then
            return math.max(0, (tonumber(dBase) or 16) - 2 * curRound), false
        end
    end

    return 0, false
end

-- Parse any card (Attack, Skill, NP, Master card) into a normalized descriptor
function FD.parseCard(cardObj, ownerColor)
    local guid = cardObj.getGUID and cardObj.getGUID() or nil
    local name = FD.trim(cardObj.getName() or "")
    local rawDesc = cardObj.getDescription() or ""
    local desc = FD.stripColorTags(rawDesc)
    local gm = cardObj.getGMNotes() or ""
    local lowerName = string.lower(name)
    local lowerDesc = string.lower(desc)

    local info = {
        guid = guid,
        name = name ~= "" and name or "(未命名卡牌)",
        rawDesc = rawDesc,
        desc = desc,
        types = {},
        basePower = nil,
        manaCost = nil,         -- Attack mana cost (for Event checks) or ability mana cost fallback
        playManaCost = nil,     -- Exact cost to play this card into Attack Zone
        abilityManaCost = nil,  -- Explicit "支付 N 点魔力" cost found in ability text
        hasAttackStats = false,
        hasDynamicX = false,
        xExpr = nil,
        xValue = nil,
        xIsManual = false,
        isBasic = false,
        isNP = false,
        isClassCard = FD.isClassCardName(name, lowerName),
        needsTrueName = false,
        doublesTerrain = false,
        phases = {},
        isPassive = false,
        isResidual = false,
        powerKnown = false,
    }

    -- 1. Detect basic attacks by bilingual Nickname (exact values verified from card sprite sheet)
    local num = string.match(name, "^力量%s*(%d+)") or string.match(lowerName, "^strength%s*(%d+)")
    if num then
        local p = tonumber(num)
        info.types.Strength = true
        info.basePower = p
        info.isBasic = true
        info.hasAttackStats = true
        info.powerKnown = true
        info.manaCost = (p >= 5) and 1 or 0
        info.playManaCost = info.manaCost
    end

    num = string.match(name, "^魔术%s*(%d+)") or string.match(lowerName, "^magic%s*(%d+)")
    if not info.powerKnown and num then
        local p = tonumber(num)
        info.types.Magic = true
        info.basePower = p
        info.isBasic = true
        info.hasAttackStats = true
        info.powerKnown = true
        info.manaCost = (p >= 5) and 1 or 0
        info.playManaCost = info.manaCost
    end

    num = string.match(name, "^敏捷%s*(%d+)") or string.match(lowerName, "^agility%s*(%d+)")
    if not info.powerKnown and num then
        local p = tonumber(num)
        info.types.Agility = true
        info.basePower = p
        info.isBasic = true
        info.hasAttackStats = true
        info.powerKnown = true
        info.manaCost = (p >= 5) and 1 or 0
        info.playManaCost = info.manaCost
    end

    if not info.powerKnown then
        if name == "幸运" or lowerName == "lucky" or lowerName == "luck" then
            info.types.Special = true
            info.basePower = 4
            info.isBasic = true
            info.hasAttackStats = true
            info.powerKnown = true
            info.manaCost = 0
            info.playManaCost = 0
        elseif name == "疾行" or lowerName == "surveil" or lowerName == "swift" or lowerName == "dash" then
            info.types.Special = true
            info.basePower = 3
            info.isBasic = true
            info.hasAttackStats = true
            info.powerKnown = true
            info.manaCost = 1
            info.playManaCost = 1
        elseif name == "远隔操作" or lowerName == "preparation" or lowerName == "remote" or lowerName == "projection" then
            info.types.Special = true
            info.basePower = 2
            info.isBasic = true
            info.hasAttackStats = true
            info.powerKnown = true
            info.doublesTerrain = true
            info.manaCost = 1
            info.playManaCost = 1
        elseif string.find(desc, "基础攻击", 1, true) or string.find(lowerDesc, "basic attack", 1, true) then
            info.isBasic = true
        end
    end

    -- 2. Detect description hints (phases, True Name, NP, ability mana cost, terrain double)
    if string.find(desc, "翻倍你的地利", 1, true) or string.find(desc, "使你的地利翻倍", 1, true) or string.find(lowerDesc, "double your terrain", 1, true) then
        info.doublesTerrain = true
    end

    if string.find(desc, "准备阶段", 1, true) or string.find(lowerDesc, "prep:", 1, true) or string.find(lowerDesc, "preparation", 1, true) then
        info.phases.PREP = true
    end
    if string.find(desc, "部署阶段", 1, true) or string.find(desc, "前哨阶段", 1, true) or string.find(lowerDesc, "deploy", 1, true) or string.find(lowerDesc, "outpost", 1, true) then
        info.phases.DEPLOY = true
    end
    if string.find(desc, "行动阶段", 1, true) or string.find(lowerDesc, "action:", 1, true) or string.find(lowerDesc, "action phase", 1, true) then
        info.phases.ACTION = true
    end
    if string.find(desc, "战斗阶段", 1, true) or string.find(lowerDesc, "combat:", 1, true) or string.find(lowerDesc, "combat phase", 1, true) then
        info.phases.COMBAT = true
    end
    if string.find(desc, "结算阶段", 1, true) or string.find(desc, "回合结束", 1, true) or string.find(desc, "一轮结束", 1, true) or string.find(lowerDesc, "end of round", 1, true) then
        info.phases.END = true
    end
    if string.find(desc, "打出时", 1, true) or string.find(desc, "激活时", 1, true) or string.find(lowerDesc, "on play", 1, true) then
        info.phases.ACTION = true
        info.phases.COMBAT = true
    end
    if string.find(desc, "被动", 1, true) or string.find(lowerDesc, "passive", 1, true) then
        info.isPassive = true
    end
    if string.find(desc, "残留", 1, true) or string.find(lowerDesc, "lingering", 1, true) or string.find(lowerDesc, "permanent", 1, true) then
        info.isResidual = true
    end

    -- Card requires True Name Revealed ONLY when [真名解放] / [Reveal Servant Name] is a header requirement at the start of the card text
    if string.find(rawDesc, "^%s*%[FFD700%]%[真名解放%]")
        or string.find(desc, "^%s*%[真名解放%]")
        or string.find(lowerDesc, "^%s*%[reveal servant name%]") then
        info.needsTrueName = true
        info.isNP = true
    end

    if string.find(name, "宝具", 1, true) then
        info.isNP = true
    end

    -- Detect explicit ability mana payment cost in description (kept separate from card playManaCost!)
    local costNum = string.match(desc, "支付%s*(%d+)%s*点?%s*%[?魔力")
        or string.match(desc, "消耗%s*(%d+)%s*点?%s*%[?魔力")
        or string.match(desc, "花费%s*(%d+)%s*点?%s*%[?魔力")
        or string.match(lowerDesc, "pay%s+(%d+)%s+mana")
    if costNum then
        info.abilityManaCost = tonumber(costNum)
    end

    if string.find(desc, "支付%s*%d*X%s*点?%s*%[?魔力") or string.find(lowerDesc, "pay%s+%d*x%s+mana") then
        info.hasDynamicX = true
    end

    -- 3. Apply GMNotes metadata ([FD] database stats + any manual !tag overrides)
    local meta = FD.parseGMNotes(gm)
    if meta.hasAttackStats ~= nil then
        info.hasAttackStats = meta.hasAttackStats
    end
    if meta.xExpr then
        info.xExpr = meta.xExpr
        info.hasDynamicX = true
    end

    if meta.costDynamic or meta.powerDynamic or info.hasDynamicX then
        info.hasDynamicX = true
        local xVal, isMan = FD.evaluateCardDynamicX(info.xExpr, guid, ownerColor, desc)
        info.xValue = xVal
        info.xIsManual = isMan
    end

    if meta.power ~= nil then
        info.basePower = meta.power
        info.powerKnown = true
        info.hasAttackStats = true
    elseif meta.powerDynamic then
        local xv = info.xValue or 0
        if meta.powerDynamic == "Y" and string.find(desc, "Y%s*=%s*X%s*%+%s*3") then
            info.basePower = xv + 3
        else
            info.basePower = xv
        end
        info.powerKnown = true
        info.hasAttackStats = true
    end

    if meta.cost ~= nil then
        info.playManaCost = meta.cost
        info.manaCost = meta.cost
    elseif meta.costDynamic then
        local xv = info.xValue or 0
        info.playManaCost = xv
        info.manaCost = xv
    end

    -- Apply permanent in-game card power / cost adjustments (e.g. 水炮: 魔力消耗和基础威力永久+1)
    if guid and FD.state and FD.state.cardMods and FD.state.cardMods[guid] then
        local cm = FD.state.cardMods[guid]
        if (cm.permAdd or 0) ~= 0 and info.basePower ~= nil then
            info.basePower = math.max(0, info.basePower + cm.permAdd)
        end
        if (cm.permCost or 0) ~= 0 and info.playManaCost ~= nil then
            info.playManaCost = math.max(0, info.playManaCost + cm.permCost)
            info.manaCost = info.playManaCost
        end
    end

    if info.manaCost == nil and info.abilityManaCost ~= nil then
        info.manaCost = info.abilityManaCost
    end

    if meta.types then
        for k, v in pairs(meta.types) do
            info.types[k] = v
        end
    end
    if meta.phases then
        for k, v in pairs(meta.phases) do
            info.phases[k] = v
        end
    end
    if meta.isNP ~= nil then info.isNP = meta.isNP end
    if meta.isBasic ~= nil then info.isBasic = meta.isBasic end

    -- Keep types.NP synced with isNP so Synergy / Visions recognize Noble Phantasm as a shared card type!
    if info.isNP then
        info.types.NP = true
    elseif info.types.NP then
        info.isNP = true
    end

    return info
end

-- ============================================================================
-- MODULE: state.lua
-- Persistent game state, save/load serialization, and active seat resolution.
-- ============================================================================

FD = FD or {}

function FD.createDefaultState()
    local players = {}
    for _, color in ipairs(FD.SEAT_ORDER) do
        players[color] = {
            pawnGuid = nil,
            vpTokenGuid = nil,
            vpScore = 0,          -- Fallback/exact VP score (synced with physical VP token when bound, supports 40+)
            tempPowerMod = 0,
            maxMana = 12,
            infiniteMana = false,
            manualLocation = nil, -- Optional override if player didn't place a pawn
        }
    end
    return {
        version = FD.VERSION,
        round = 1,
        phaseIndex = 1, -- 1=PREP, 2=DEPLOY, 3=ACTION, 4=COMBAT, 5=END
        autoMana = true,
        autoWorkshopMana = true, -- Only active during DEPLOY phase; settled on entering ACTION
        autoMoveMana = true,     -- Deduct arrow movement mana during ACTION phase
        autoAttackMana = true,   -- Automatically deduct mana when playing face-up attack cards into Attack Zone
        autoCardButtons = true,  -- Attach 3D trigger buttons directly onto face-up Skill/Attack/Master cards with effects
        autoScoreVP = true,      -- Automatically score battlefields & move VP tokens when entering END phase
        autoPower = true,
        attackExpandLevel = 1, -- 1=标准(2格), 2=扩张(4格), 3=超宽(6格)
        showAttackZones = false, -- Draw glowing vector border lines around each active seat's Attack Zone
        showAllSeats = false, -- When true, show all 7 seats (handy for solo testing)
        uiExpanded = true,
        activeTab = "overview", -- overview | combat | skills | settings
        currentEventName = nil,
        currentEventGuid = nil,
        lastManaAppliedKey = nil,
        lastManaSnapshot = nil,
        lastManaUndoMeta = nil,   -- Tracks context of lastManaSnapshot so Undo won't re-trigger auto deduction
        workshopSettledRound = 0, -- Round number when DEPLOY Workshop mana was settled/locked
        vpSettledRound = 0,       -- Round number when END phase VP scoring was settled
        lastVPSnapshot = nil,     -- [color] = previous VP integer (for 1-click Undo VP scoring)
        workshopManaGranted = {}, -- [color] = { round = number, amount = number }
        actionStartLoc = {},      -- [color] = settled origin locId at start of ACTION phase
        actionMoveManaSpent = {}, -- [color] = net movement mana deducted so far in current ACTION phase
        lastLocByPlayer = {},     -- [color] = last observed locId
        paidAttackCards = {},     -- [color] = { [guid] = { round = number, cost = number, name = string } }
        cardXValues = {},         -- [guid] = number (manual or override X value on a card)
        cardMods = {},            -- [guid] = { round = number, add = number, mult = number, set = number|nil, permAdd = number, permCost = number }
        abilityUsesRound = {},    -- [guid..":"..idx] = { round = number, count = number }
        abilityUsesGame = {},     -- [guid..":"..idx] = number
        freeAttackVouchers = {},  -- [color] = { round = number, count = number }
        defeatedRound = {},       -- [color] = round number when defeated in combat
        ignoreDefeatRound = {},   -- [color] = round number when ignoring [败北] (e.g. Luck / 幸运)
        skillDoubleTerrainRound = {}, -- [color] = round number when skill doubled terrain
        extraTerrain = {},        -- [color] = { round = number, bonus = number, perm = number }
        magicImmunityRound = {},  -- [color] = round number when opponent Magic attacks in fight are zeroed (对魔力/魔免)
        nullifyEvObjRound = {},   -- [color] = round number when Duel to Death (决斗荣光) prevents Events/Objectives from changing power on color's battlefield
        zeroOppTypeRound = {},    -- [color] = { round = number, attackType = string }
        players = players,
    }
end

FD.state = FD.createDefaultState()

-- Transient runtime cache (recomputed dynamically, not serialized)
FD.runtime = {
    bootTime = 0,
    lastEventDropTimes = {}, -- Used to detect Quick Play Setup bulk deals
    recentEventCardGuid = nil,
    recentEventCardName = nil,
    lastDroppedCardGuid = nil,
    lastPieceByColor = {}, -- [player_color] = guid of last touched/dropped non-card piece
    lastAnyPieceGuid = nil,
    pickupMatByGuid = {}, -- [guid] = seatColor from which a piece was most recently picked up
    menuAttached = {}, -- [guid] = true so we attach context menu once without clearing mod menus
    lowManaWarned = {}, -- [color..":"..round..":"..guid] = true to avoid spamming warnings
    moveManaWarned = {}, -- [color..":"..round..":"..locId] = true to avoid spamming insufficient move mana
    cardBtnSigs = {}, -- [guid] = string signature of currently rendered 3D buttons (prevents unnecessary rebuilds)
    managedCardGuids = {}, -- [guid] = true for cards that currently have fd_act_* 3D buttons attached
    parsedAbilitiesCache = {}, -- [guid..":"..descLen] = parsed ability list
    lastScan = {
        event = nil,
        locations = {},
        powers = {},
        skills = {},
        combats = {},
        vpMap = {},
    },
}

function FD.loadState(savedData)
    FD.state = FD.createDefaultState()
    if not savedData or savedData == "" then return end
    local ok, decoded = pcall(JSON.decode, savedData)
    if not ok or type(decoded) ~= "table" then return end

    FD.state.round = tonumber(decoded.round) or 1
    FD.state.phaseIndex = tonumber(decoded.phaseIndex) or 1
    if FD.state.phaseIndex < 1 or FD.state.phaseIndex > #FD.PHASES then
        FD.state.phaseIndex = 1
    end
    if decoded.autoMana ~= nil then FD.state.autoMana = decoded.autoMana end
    if decoded.autoWorkshopMana ~= nil then FD.state.autoWorkshopMana = decoded.autoWorkshopMana end
    if decoded.autoMoveMana ~= nil then FD.state.autoMoveMana = decoded.autoMoveMana end
    if decoded.autoAttackMana ~= nil then FD.state.autoAttackMana = decoded.autoAttackMana end
    if decoded.autoCardButtons ~= nil then FD.state.autoCardButtons = decoded.autoCardButtons end
    if decoded.autoScoreVP ~= nil then FD.state.autoScoreVP = decoded.autoScoreVP end
    if decoded.autoPower ~= nil then FD.state.autoPower = decoded.autoPower end
    if decoded.attackExpandLevel ~= nil then
        local lv = tonumber(decoded.attackExpandLevel) or 1
        if lv < 1 or lv > 3 then lv = 1 end
        FD.state.attackExpandLevel = lv
    end
    if decoded.showAttackZones ~= nil then FD.state.showAttackZones = decoded.showAttackZones end
    if decoded.showAllSeats ~= nil then FD.state.showAllSeats = decoded.showAllSeats end
    if decoded.uiExpanded ~= nil then FD.state.uiExpanded = decoded.uiExpanded end
    if decoded.activeTab then FD.state.activeTab = decoded.activeTab end
    FD.state.currentEventName = decoded.currentEventName
    FD.state.currentEventGuid = decoded.currentEventGuid
    FD.state.lastManaAppliedKey = decoded.lastManaAppliedKey
    FD.state.lastManaSnapshot = decoded.lastManaSnapshot
    FD.state.lastManaUndoMeta = decoded.lastManaUndoMeta
    FD.state.workshopSettledRound = tonumber(decoded.workshopSettledRound) or 0
    FD.state.vpSettledRound = tonumber(decoded.vpSettledRound) or 0
    FD.state.lastVPSnapshot = decoded.lastVPSnapshot
    if type(decoded.workshopManaGranted) == "table" then
        FD.state.workshopManaGranted = decoded.workshopManaGranted
    end
    if type(decoded.actionStartLoc) == "table" then
        FD.state.actionStartLoc = decoded.actionStartLoc
    end
    if type(decoded.actionMoveManaSpent) == "table" then
        FD.state.actionMoveManaSpent = decoded.actionMoveManaSpent
    end
    if type(decoded.lastLocByPlayer) == "table" then
        FD.state.lastLocByPlayer = decoded.lastLocByPlayer
    end
    if type(decoded.paidAttackCards) == "table" then
        FD.state.paidAttackCards = decoded.paidAttackCards
    end
    for _, tblKey in ipairs({
        "cardXValues", "cardMods", "abilityUsesRound", "abilityUsesGame",
        "freeAttackVouchers", "defeatedRound", "ignoreDefeatRound",
        "skillDoubleTerrainRound", "extraTerrain", "magicImmunityRound", "nullifyEvObjRound", "zeroOppTypeRound"
    }) do
        if type(decoded[tblKey]) == "table" then
            FD.state[tblKey] = decoded[tblKey]
        end
    end

    if type(decoded.players) == "table" then
        for _, color in ipairs(FD.SEAT_ORDER) do
            local p = decoded.players[color]
            if type(p) == "table" then
                FD.state.players[color].pawnGuid = p.pawnGuid
                FD.state.players[color].vpTokenGuid = p.vpTokenGuid
                FD.state.players[color].vpScore = tonumber(p.vpScore) or 0
                FD.state.players[color].tempPowerMod = tonumber(p.tempPowerMod) or 0
                FD.state.players[color].maxMana = tonumber(p.maxMana) or 12
                FD.state.players[color].infiniteMana = (p.infiniteMana == true)
                FD.state.players[color].manualLocation = p.manualLocation
            end
        end
    end
end

function FD.serializeState()
    local ok, encoded = pcall(JSON.encode, FD.state)
    if ok then return encoded end
    return ""
end

function FD.getCurrentPhase()
    return FD.PHASES[FD.state.phaseIndex] or FD.PHASES[1]
end

-- Determine which seats are currently participating in the match:
-- Seated players OR seats with bound pawns OR seats with cards on their mat.
-- If showAllSeats is enabled, returns all 7 seats.
function FD.getActivePlayers()
    if FD.state.showAllSeats then
        local all = {}
        for _, c in ipairs(FD.SEAT_ORDER) do
            table.insert(all, c)
        end
        return all
    end

    local activeSet = {}
    -- 1. Seated players
    local seated = getSeatedPlayers()
    if seated then
        for _, color in ipairs(seated) do
            if FD.SEATS[color] then
                activeSet[color] = true
            end
        end
    end

    -- 2. Bound pawns or non-zero temp modifiers
    for _, color in ipairs(FD.SEAT_ORDER) do
        local ps = FD.state.players[color]
        if ps.pawnGuid and getObjectFromGUID(ps.pawnGuid) then
            activeSet[color] = true
        end
        if ps.tempPowerMod ~= 0 or ps.manualLocation then
            activeSet[color] = true
        end
    end

    -- 3. Any seat that has cards in its attack/skill/servant area
    local allObjs = getAllObjects()
    for _, obj in ipairs(allObjs) do
        if obj.type == "Card" then
            local pos = obj.getPosition()
            for _, color in ipairs(FD.SEAT_ORDER) do
                if not activeSet[color] and FD.inBox(pos, FD.SEATS[color].matBox) then
                    activeSet[color] = true
                end
            end
        end
    end

    local result = {}
    for _, color in ipairs(FD.SEAT_ORDER) do
        if activeSet[color] then
            table.insert(result, color)
        end
    end

    -- Fallback: if nobody is seated and no cards are on mats yet, show all 7 seats so UI isn't empty
    if #result == 0 then
        for _, color in ipairs(FD.SEAT_ORDER) do
            table.insert(result, color)
        end
    end
    return result
end

function FD.formatPlayerTag(color)
    local seat = FD.SEATS[color]
    if not seat then return color end
    local pname = color
    if Player[color] and Player[color].seated and Player[color].steam_name and Player[color].steam_name ~= "" then
        pname = seat.label .. "(" .. Player[color].steam_name .. ")"
    else
        pname = seat.label .. "(" .. color .. ")"
    end
    return "[" .. string.sub(seat.hex, 2) .. "]" .. pname .. "[-]"
end

-- ============================================================================
-- MODULE: mana.lua
-- Event card reader, physical Mana Token controller (0..12 + extrapolation),
-- automatic Event mana recovery, Undo support, and Workshop/Leyline mana.
-- ============================================================================

FD = FD or {}

-- Apply original mod's color tint to a Mana Token based on mana level
function FD.applyManaTokenTint(token, manaVal)
    if not token then return end
    if manaVal >= 8 then
        token.setColorTint({ r = 53 / 255, g = 242 / 255, b = 124 / 255 })
    elseif manaVal >= 1 then
        token.setColorTint({ r = 201 / 255, g = 193 / 255, b = 106 / 255 })
    else
        token.setColorTint({ r = 102 / 255, g = 44 / 255, b = 44 / 255 })
    end
end

-- Compute target 3D world position on a player's Mana Track for any value (0..16+)
function FD.getManaTrackPosition(color, value)
    local seat = FD.SEATS[color]
    if not seat then return nil end
    local v = math.floor(value)
    if v < 0 then v = 0 end
    if v <= 12 and seat.manaTrack[v] then
        local pt = seat.manaTrack[v]
        return { x = pt.x, y = 1.15, z = pt.z }
    end
    -- Extrapolate linearly past 12 (e.g. Matou Zouken maxMana=16)
    local p12 = seat.manaTrack[12]
    local extra = v - 12
    return {
        x = p12.x + seat.manaStep.x * extra,
        y = 1.15,
        z = p12.z + seat.manaStep.z * extra,
    }
end

-- Read a player's current Mana from their physical Mana Token's position
function FD.getPlayerMana(color)
    local seat = FD.SEATS[color]
    if not seat then return 0 end
    local token = getObjectFromGUID(seat.manaTokenGuid)
    if not token then return 0 end
    local pos = token.getPosition()

    -- First check closest snap point 0..12
    local bestVal = 0
    local bestDist = 999999
    for v = 0, 12 do
        local pt = seat.manaTrack[v]
        local d = FD.dist2D(pos, pt)
        if d < bestDist then
            bestDist = d
            bestVal = v
        end
    end

    -- Check if token is beyond 12 (up to maxMana)
    local maxM = (FD.state.players[color] and FD.state.players[color].maxMana) or 12
    if maxM > 12 then
        for v = 13, maxM do
            local pt = FD.getManaTrackPosition(color, v)
            local d = FD.dist2D(pos, pt)
            if d < bestDist then
                bestDist = d
                bestVal = v
            end
        end
    end
    return bestVal
end

-- Physically move a player's Mana Token to target value (clamped 0..maxMana)
function FD.setPlayerMana(color, targetVal)
    local seat = FD.SEATS[color]
    if not seat then return 0, 0 end
    local ps = FD.state.players[color]
    local token = getObjectFromGUID(seat.manaTokenGuid)
    if not token then return 0, 0 end

    local oldVal = FD.getPlayerMana(color)
    if ps and ps.infiniteMana then
        return oldVal, oldVal
    end

    local maxM = (ps and ps.maxMana) or 12
    local newVal = math.floor(targetVal)
    if newVal < 0 then newVal = 0 end
    if newVal > maxM then newVal = maxM end

    local dest = FD.getManaTrackPosition(color, newVal)
    if dest then
        token.setPositionSmooth(dest, false, true)
        FD.applyManaTokenTint(token, newVal)
    end
    return oldVal, newVal
end

function FD.addPlayerMana(color, delta)
    local cur = FD.getPlayerMana(color)
    return FD.setPlayerMana(color, cur + delta)
end

-- Inspect the Active Event slot (-8.70, 8.05) and fallback Event deck slot (-14.66, 8.14)
function FD.detectCurrentEvent()
    local function scanSpot(spotPos, radius)
        local candidates = {}
        for _, obj in ipairs(getAllObjects()) do
            local otype = obj.type
            if otype == "Card" or otype == "Deck" then
                local pos = obj.getPosition()
                local dist = FD.dist2D(pos, spotPos)
                if dist <= radius then
                    table.insert(candidates, { obj = obj, dist = dist, y = pos.y })
                end
            end
        end

        table.sort(candidates, function(a, b)
            if math.abs(a.y - b.y) > 0.08 then
                return a.y > b.y
            end
            return a.dist < b.dist
        end)

        for _, cand in ipairs(candidates) do
            local obj = cand.obj
            if obj.type == "Card" and not obj.is_face_down then
                local ev = FD.lookupEvent(obj.getName(), obj.getDescription(), obj.getGMNotes())
                if ev then
                    return {
                        data = ev,
                        guid = obj.getGUID(),
                        name = ev.name,
                        source = "card",
                    }
                end
            elseif obj.type == "Deck" and not obj.is_face_down then
                local list = obj.getObjects()
                if list and #list > 0 then
                    if FD.runtime.recentEventCardName then
                        for _, item in ipairs(list) do
                            if FD.trim(item.name) == FD.runtime.recentEventCardName then
                                local ev = FD.lookupEvent(item.name, item.description, item.gm_notes)
                                if ev then
                                    return {
                                        data = ev,
                                        guid = item.guid,
                                        name = ev.name,
                                        source = "deck_tracked",
                                    }
                                end
                            end
                        end
                    end
                    local topItem = list[#list]
                    local ev = FD.lookupEvent(topItem.name, topItem.description, topItem.gm_notes)
                    if not ev then
                        topItem = list[1]
                        ev = FD.lookupEvent(topItem.name, topItem.description, topItem.gm_notes)
                    end
                    if ev then
                        return {
                            data = ev,
                            guid = topItem.guid,
                            name = ev.name,
                            source = "deck_top",
                        }
                    end
                end
            end
        end
        return nil
    end

    local hit = scanSpot(FD.BOARD.eventSlotPos, FD.BOARD.eventScanRadius)
    if hit then return hit end
    -- Fallback: if someone flipped an Event card face-up directly on the Events Deck spot
    return scanSpot(FD.BOARD.eventDeckPos, 2.4)
end

-- Check if a newly dropped/entered Event card is part of a bulk deal (e.g. Quick Play Setup)
function FD.recordEventDropAndCheckBurst()
    local now = (Time and Time.time) or os.clock()
    local recent = {}
    for _, t in ipairs(FD.runtime.lastEventDropTimes) do
        if (now - t) <= 1.8 then
            table.insert(recent, t)
        end
    end
    table.insert(recent, now)
    FD.runtime.lastEventDropTimes = recent
    return #recent >= 2
end

-- Apply Mana recovery from the current active Event to all active players
function FD.applyCurrentEventMana(isAuto, forceReapply)
    local evInfo = FD.detectCurrentEvent()
    if not evInfo then
        if not isAuto then
            broadcastToAll("[Fate系统] 未在事件活跃区检测到正面朝上的 Event 牌，请先将本轮 Event 翻开放到事件槽位。", { 1, 0.75, 0.3 })
        end
        return false
    end

    local ev = evInfo.data
    local manaGain = tonumber(ev.mana) or 0
    local eventKey = tostring(FD.state.round) .. ":" .. ev.name .. ":" .. tostring(evInfo.guid or "")

    if isAuto and not forceReapply and FD.state.lastManaAppliedKey == eventKey then
        return false
    end

    local activePlayers = FD.getActivePlayers()
    if #activePlayers == 0 then return false end

    -- Save snapshot for 1-click Undo
    local snapshot = {}
    local reportParts = {}
    for _, color in ipairs(activePlayers) do
        local before = FD.getPlayerMana(color)
        snapshot[color] = before
        local ps = FD.state.players[color]
        if ps and ps.infiniteMana then
            table.insert(reportParts, FD.formatPlayerTag(color) .. " ∞")
        else
            local _, after = FD.setPlayerMana(color, before + manaGain)
            local diff = after - before
            local cappedTag = (before + manaGain > (ps.maxMana or 12)) and "(满)" or ""
            table.insert(reportParts, FD.formatPlayerTag(color) .. " " .. before .. "→" .. after .. "(+" .. diff .. ")" .. cappedTag)
        end
    end

    FD.state.lastManaSnapshot = snapshot
    FD.state.lastManaUndoMeta = { kind = "event" }
    FD.state.lastManaAppliedKey = eventKey
    FD.state.currentEventName = ev.name
    FD.state.currentEventGuid = evInfo.guid

    local prefix = isAuto and "[自动回魔]" or "[手动回魔]"
    local climaxTag = ev.isClimax and "【高潮】" or ""
    local msg = prefix .. " " .. climaxTag .. "Event【" .. ev.name .. "】(+" .. manaGain .. " 魔力)\n"
        .. table.concat(reportParts, " | ")
    if ev.npBanned then
        msg = msg .. "\n[FF5555]⚠ 注意：本轮 Event 禁止使用【宝具】！[-]"
    end
    broadcastToAll(msg, { 0.45, 0.92, 0.65 })
    return true
end

-- 1-click Undo for the last mana change (Event / Attack / Action Move / Workshop)
function FD.undoLastMana()
    if not FD.state.lastManaSnapshot then
        broadcastToAll("[Fate系统] 没有可撤回的魔力记录。", { 1, 0.8, 0.4 })
        return false
    end
    local parts = {}
    for color, oldVal in pairs(FD.state.lastManaSnapshot) do
        FD.setPlayerMana(color, oldVal)
        table.insert(parts, FD.formatPlayerTag(color) .. "→" .. tostring(oldVal))
    end

    local meta = FD.state.lastManaUndoMeta
    if meta then
        if meta.kind == "event" then
            FD.state.lastManaAppliedKey = nil
        elseif meta.kind == "move" and meta.color and meta.newLoc then
            -- Treat the move to newLoc as free so the periodic timer won't re-deduct
            FD.state.actionStartLoc[meta.color] = meta.newLoc
            FD.state.actionMoveManaSpent[meta.color] = 0
        elseif meta.kind == "attack" and meta.color and meta.guid then
            FD.state.paidAttackCards[meta.color] = FD.state.paidAttackCards[meta.color] or {}
            FD.state.paidAttackCards[meta.color][meta.guid] = {
                round = FD.state.round or 1,
                cost = 0,
                name = meta.name or "攻击牌",
            }
        end
    end

    FD.state.lastManaSnapshot = nil
    FD.state.lastManaUndoMeta = nil
    broadcastToAll("[Fate系统] 已撤回上次魔力变动：" .. table.concat(parts, " | "), { 1, 0.8, 0.4 })
    return true
end

-- Automatic Magic Workshop mana sync: ONLY active during DEPLOY phase (before settlement),
-- and STRICTLY ONLY when standing on one of the 4 printed +2 / +1 slots (workshopMana > 0).
function FD.syncWorkshopManaForPlayer(color, loc, silent, allowSettleForce)
    if not FD.state.autoWorkshopMana then return false end
    if not color or not FD.SEATS[color] then return false end
    local curRound = FD.state.round or 1
    if not allowSettleForce then
        if FD.getCurrentPhase().id ~= "DEPLOY" then return false end
        if FD.state.workshopSettledRound == curRound then return false end
        if FD.isPlayerPawnHeld(color) then return false end
    end

    local ps = FD.state.players[color]
    if ps and ps.infiniteMana then return false end

    local rec = FD.state.workshopManaGranted[color]
    local prevGranted = 0
    if rec and rec.round == curRound then
        prevGranted = tonumber(rec.amount) or 0
    end

    local desired = 0
    if loc and loc.locId == "Workshop" then
        -- Strictly 0 when standing outside the +2 / +1 slots!
        desired = tonumber(loc.workshopMana) or 0
    end

    local delta = desired - prevGranted
    if delta == 0 then return false end

    local before = FD.getPlayerMana(color)
    FD.state.lastManaSnapshot = { [color] = before }
    FD.state.lastManaUndoMeta = { kind = "workshop", color = color }
    local _, after = FD.setPlayerMana(color, before + delta)

    if desired > 0 then
        FD.state.workshopManaGranted[color] = { round = curRound, amount = desired }
    else
        FD.state.workshopManaGranted[color] = nil
    end

    if not silent then
        if delta > 0 and prevGranted == 0 then
            broadcastToAll("[部署工坊回蓝] " .. FD.formatPlayerTag(color) .. " 站上魔术工坊(" .. (loc.slotLabel or ("+" .. desired .. "魔")) .. ")：" .. before .. " → " .. after .. " (+" .. delta .. ")", { 0.35, 0.92, 0.78 })
        elseif delta > 0 then
            broadcastToAll("[部署工坊调整] " .. FD.formatPlayerTag(color) .. " 更换至" .. (loc.slotLabel or ("+" .. desired .. "魔")) .. "槽位：" .. before .. " → " .. after .. " (+" .. delta .. ")", { 0.35, 0.92, 0.78 })
        elseif desired == 0 then
            broadcastToAll("[部署工坊退回] " .. FD.formatPlayerTag(color) .. " 离开工坊 +2/+1 回蓝槽，已退回：" .. before .. " → " .. after .. " (" .. delta .. ")", { 0.9, 0.8, 0.45 })
        else
            broadcastToAll("[部署工坊调整] " .. FD.formatPlayerTag(color) .. " 更换至" .. (loc.slotLabel or ("+" .. desired .. "魔")) .. "槽位：" .. before .. " → " .. after .. " (" .. delta .. ")", { 0.85, 0.85, 0.55 })
        end
    end
    return true
end

-- Settle DEPLOY phase when advancing into ACTION phase:
-- Finalizes Workshop mana (only +2/+1 slots), locks it for the round, and records each player's
-- settled ACTION starting location so forward & regret/rollback moves adjust mana reversibly!
function FD.settleDeployPhase()
    local curRound = FD.state.round or 1
    local activePlayers = FD.getActivePlayers()
    local settledParts = {}

    FD.state.actionStartLoc = {}
    FD.state.actionMoveManaSpent = {}
    FD.runtime.moveManaWarned = {}

    for _, color in ipairs(activePlayers) do
        local loc = FD.getPlayerLocation(color)
        if FD.state.workshopSettledRound ~= curRound and loc.locId == "Workshop" then
            FD.syncWorkshopManaForPlayer(color, loc, false, true)
        end
        if loc.locId ~= "NONE" then
            FD.state.actionStartLoc[color] = loc.locId
            FD.state.actionMoveManaSpent[color] = 0
            FD.state.lastLocByPlayer[color] = loc.locId
            local rec = FD.state.workshopManaGranted[color]
            local wsTag = ""
            if rec and rec.round == curRound and rec.amount > 0 then
                wsTag = "(工坊+" .. rec.amount .. "已结算)"
            elseif loc.locId == "Workshop" then
                wsTag = "(非回蓝位)"
            end
            table.insert(settledParts, FD.formatPlayerTag(color) .. ":" .. loc.locName .. wsTag)
        else
            FD.state.actionStartLoc[color] = nil
            FD.state.actionMoveManaSpent[color] = 0
            FD.state.lastLocByPlayer[color] = nil
        end
    end

    FD.state.workshopSettledRound = curRound
    local detail = (#settledParts > 0) and ("\n起始站位：" .. table.concat(settledParts, " | ")) or ""
    broadcastToAll("[部署阶段结算] 工坊魔力已锁定结算，进入【行动阶段】！沿箭头移动自动扣蓝，反悔移回原位会自动退还移动魔力。" .. detail, { 0.45, 0.92, 0.85 })
end

-- Compute net arrow movement mana cost from startLoc to targetLoc (supports "勘探" 0-cost arrow objective)
function FD.calcArrowPathCost(startLoc, targetLoc)
    if not startLoc or not targetLoc or startLoc == targetLoc then return 0, false end
    local iStart = FD.ARROW_ORDER[startLoc]
    local iEnd = FD.ARROW_ORDER[targetLoc]
    if not iStart or not iEnd or iEnd <= iStart then
        return 0, false
    end

    local total = 0
    local usedExplore = false
    for step = iStart, iEnd - 1 do
        local edge = FD.ARROW_STEP_COSTS[step]
        local stepCost = edge and edge.cost or 0
        if stepCost > 0 and edge and (edge.from == "Miyama" or edge.from == "Shinto") then
            local objs = FD.getLocationObjectives(edge.from)
            for _, ob in ipairs(objs) do
                if ob.name == "勘探" then
                    stepCost = 0
                    usedExplore = true
                    break
                end
            end
        end
        total = total + stepCost
    end
    return total, usedExplore
end

-- Reversible Action-phase movement mana controller:
-- Compares net arrow cost from player's settled ACTION start location against actual mana spent so far.
-- Moving forward deducts the difference; regretting and moving back refunds the difference automatically!
function FD.syncActionMovementMana(activePlayers, locations)
    local phaseId = FD.getCurrentPhase().id
    local curRound = FD.state.round or 1

    -- Outside ACTION phase, keep baseline updated without charging movement mana
    if phaseId ~= "ACTION" then
        for _, color in ipairs(activePlayers) do
            if not FD.isPlayerPawnHeld(color) then
                local loc = locations and locations[color]
                if loc and loc.locId and loc.locId ~= "NONE" then
                    FD.state.lastLocByPlayer[color] = loc.locId
                elseif loc and loc.locId == "NONE" and (phaseId == "PREP" or phaseId == "DEPLOY") then
                    FD.state.lastLocByPlayer[color] = nil
                end
                if phaseId == "PREP" or phaseId == "DEPLOY" then
                    FD.state.actionStartLoc[color] = nil
                    FD.state.actionMoveManaSpent[color] = 0
                end
            end
        end
        return
    end

    for _, color in ipairs(activePlayers) do
        -- Never trigger mid-air while player is dragging the pawn across locations!
        if not FD.isPlayerPawnHeld(color) then
            local loc = locations and locations[color]
            local curLoc = (loc and loc.locId) or "NONE"

            if curLoc ~= "NONE" then
                local startLoc = FD.state.actionStartLoc[color]
                if not startLoc or startLoc == "NONE" then
                    local fallbackStart = FD.state.lastLocByPlayer[color]
                    if fallbackStart and fallbackStart ~= "NONE" then
                        startLoc = fallbackStart
                    else
                        startLoc = curLoc
                    end
                    FD.state.actionStartLoc[color] = startLoc
                    FD.state.actionMoveManaSpent[color] = tonumber(FD.state.actionMoveManaSpent[color]) or 0
                end

                local prevLoc = FD.state.lastLocByPlayer[color] or startLoc
                local prevSpent = tonumber(FD.state.actionMoveManaSpent[color]) or 0
                local desiredCost, usedExplore = FD.calcArrowPathCost(startLoc, curLoc)
                local diff = desiredCost - prevSpent

                local fromName = (FD.LOCATIONS[prevLoc] and FD.LOCATIONS[prevLoc].name) or prevLoc
                local toName = (FD.LOCATIONS[curLoc] and FD.LOCATIONS[curLoc].name) or curLoc

                -- Warn on Reality Marble movement violation when changing battlefields
                if prevLoc ~= curLoc then
                    for _, checkLoc in ipairs({ prevLoc, curLoc }) do
                        if checkLoc == "Miyama" or checkLoc == "Shinto" or checkLoc == "MoonCell" then
                            local objs = FD.getLocationObjectives(checkLoc)
                            for _, ob in ipairs(objs) do
                                if ob.rule == "reality_marble" then
                                    broadcastToAll("[固有结界警告] " .. FD.formatPlayerTag(color) .. " 移动涉及存在【固有结界】的战场（" .. FD.LOCATIONS[checkLoc].name .. "），按规则禁止移动进出！", { 1, 0.4, 0.4 })
                                    break
                                end
                            end
                        end
                    end
                end

                if diff > 0 then
                    -- Moving further along arrows: deduct extra mana
                    if FD.state.autoMoveMana then
                        local ps = FD.state.players[color]
                        if ps and ps.infiniteMana then
                            FD.state.actionMoveManaSpent[color] = desiredCost
                            FD.state.lastLocByPlayer[color] = curLoc
                            broadcastToAll("[行动移动免扣] " .. FD.formatPlayerTag(color) .. " " .. fromName .. " → " .. toName .. " (无限魔力)", { 0.75, 0.65, 1 })
                        else
                            local curMana = FD.getPlayerMana(color)
                            if curMana >= diff then
                                FD.state.lastManaSnapshot = { [color] = curMana }
                                FD.state.lastManaUndoMeta = { kind = "move", color = color, newLoc = curLoc }
                                local before, after = FD.setPlayerMana(color, curMana - diff)
                                FD.state.actionMoveManaSpent[color] = desiredCost
                                FD.state.lastLocByPlayer[color] = curLoc
                                broadcastToAll("[行动移动扣蓝] " .. FD.formatPlayerTag(color) .. " " .. fromName .. " → " .. toName .. " (-" .. diff .. " 魔力)：" .. before .. " → " .. after, { 1.0, 0.72, 0.32 })
                            else
                                local warnKey = color .. ":" .. tostring(curRound) .. ":" .. curLoc
                                if not FD.runtime.moveManaWarned[warnKey] then
                                    FD.runtime.moveManaWarned[warnKey] = true
                                    broadcastToAll("[移动魔力不足] " .. FD.formatPlayerTag(color) .. " " .. fromName .. " → " .. toName .. " 需要 " .. diff .. " 点魔力，当前仅有 " .. curMana .. " 点！（未扣魔）", { 1, 0.35, 0.35 })
                                end
                            end
                        end
                    else
                        FD.state.lastLocByPlayer[color] = curLoc
                    end
                elseif diff < 0 then
                    -- Player regretted / moved back toward starting location: refund mana!
                    local refund = -diff
                    FD.state.actionMoveManaSpent[color] = desiredCost
                    FD.state.lastLocByPlayer[color] = curLoc
                    if FD.state.autoMoveMana then
                        local ps = FD.state.players[color]
                        if not (ps and ps.infiniteMana) then
                            local curMana = FD.getPlayerMana(color)
                            FD.state.lastManaSnapshot = { [color] = curMana }
                            FD.state.lastManaUndoMeta = nil
                            local before, after = FD.setPlayerMana(color, curMana + refund)
                            broadcastToAll("[移动反悔退蓝] " .. FD.formatPlayerTag(color) .. " " .. fromName .. " → " .. toName .. "，已退回 +" .. refund .. " 魔力：" .. before .. " → " .. after, { 0.55, 0.92, 0.65 })
                        end
                    end
                else
                    -- diff == 0 (same location or free explore move)
                    if prevLoc ~= curLoc and usedExplore then
                        broadcastToAll("[行动移动免扣] " .. FD.formatPlayerTag(color) .. " " .. fromName .. " → " .. toName .. " (勘探：移动消耗为0)", { 0.55, 0.9, 0.8 })
                    end
                    FD.state.lastLocByPlayer[color] = curLoc
                end
            end
        end
    end
end

-- Post-combat mana recovery: Magic Workshop slots (+2/+1 if not already granted this round), Leyline Objective (+2), MoonCell peaceful (+2)
function FD.applyPostCombatMana()
    local scan = FD.runtime.lastScan
    if not scan or not scan.locations then
        FD.refreshAll(false)
        scan = FD.runtime.lastScan
    end

    local activePlayers = FD.getActivePlayers()
    local curRound = FD.state.round or 1
    local snapshot = {}
    local gains = {}
    local reasons = {}

    for _, color in ipairs(activePlayers) do
        snapshot[color] = FD.getPlayerMana(color)
        gains[color] = 0
        reasons[color] = {}
    end

    -- 1. Magic Workshop mana circles (+2 or +1 ONLY when standing on a +2/+1 slot)
    for _, color in ipairs(activePlayers) do
        local loc = scan.locations[color]
        if loc and loc.locId == "Workshop" then
            local m = tonumber(loc.workshopMana) or 0
            local rec = FD.state.workshopManaGranted[color]
            local already = (rec and rec.round == curRound) and (tonumber(rec.amount) or 0) or 0
            local need = m - already
            if need > 0 then
                gains[color] = gains[color] + need
                FD.state.workshopManaGranted[color] = { round = curRound, amount = m }
                table.insert(reasons[color], "魔术工坊+" .. need)
            end
        end
    end

    -- 2. Leyline Objective (+2 mana to players in that battlefield)
    for _, locId in ipairs({ "Miyama", "Shinto", "MoonCell" }) do
        local objs = FD.getLocationObjectives(locId)
        local leylineCount = 0
        for _, ob in ipairs(objs) do
            if ob.rule == "leyline_mana" then
                leylineCount = leylineCount + 1
            end
        end
        if leylineCount > 0 then
            for _, color in ipairs(activePlayers) do
                local loc = scan.locations[color]
                if loc and loc.locId == locId then
                    local bonus = leylineCount * 2
                    gains[color] = gains[color] + bonus
                    table.insert(reasons[color], "地脉+" .. bonus)
                end
            end
        end
    end

    -- 3. Moon Cell peaceful (+2 mana if no fight or solo)
    local moonPlayers = {}
    for _, color in ipairs(activePlayers) do
        local loc = scan.locations[color]
        if loc and loc.locId == "MoonCell" then
            table.insert(moonPlayers, color)
        end
    end
    if #moonPlayers > 0 then
        for _, color in ipairs(moonPlayers) do
            gains[color] = gains[color] + 2
            table.insert(reasons[color], "月之圣杯+2")
        end
    end

    local report = {}
    for _, color in ipairs(activePlayers) do
        if gains[color] > 0 then
            local before = snapshot[color]
            local _, after = FD.setPlayerMana(color, before + gains[color])
            table.insert(report, FD.formatPlayerTag(color) .. " " .. before .. "→" .. after .. " (" .. table.concat(reasons[color], ",") .. ")")
        end
    end

    if #report == 0 then
        broadcastToAll("[Fate系统] 当前没有玩家满足魔术工坊 / 地脉 / 月之圣杯的回魔条件。", { 0.8, 0.85, 0.9 })
        return false
    end

    FD.state.lastManaSnapshot = snapshot
    broadcastToAll("[工坊/地脉回魔] " .. table.concat(report, " | "), { 0.4, 0.9, 0.85 })
    return true
end

-- Helper: check if a card is currently inside any player's Hand zone
function FD.isCardInAnyHand(cardObj)
    if cardObj == nil then return false end
    local ok, zones = pcall(function() return cardObj.getZones() end)
    if not ok or type(zones) ~= "table" then return false end
    for _, z in ipairs(zones) do
        if z and z.type == "Hand" then
            return true
        end
    end
    return false
end

-- Auto-deduct mana when a player plays a face-up attack card with known playManaCost into their Attack Zone.
-- Also supports smart refund if a player flips the card back face-down or pulls it back into their Hand (never refunds on discard/END phase).
function FD.syncAttackCardsMana(activePlayers, powerResults, activeEvent)
    if not FD.state.autoAttackMana then return end
    local curRound = FD.state.round or 1
    local phaseId = FD.getCurrentPhase().id

    for _, color in ipairs(activePlayers) do
        local pInfo = powerResults and powerResults[color]
        if pInfo then
            FD.state.paidAttackCards[color] = FD.state.paidAttackCards[color] or {}
            local paidMap = FD.state.paidAttackCards[color]
            local ps = FD.state.players[color]
            local atkBox = FD.getSeatAttackBox(color, FD.state.attackExpandLevel or 1)
            local locId = pInfo.loc and pInfo.loc.locId

            local presentFaceUp = {}
            for _, card in ipairs(pInfo.cards or {}) do
                if card.guid then
                    presentFaceUp[card.guid] = true
                    local rawCost = card.playManaCost
                    if rawCost and rawCost > 0 then
                        local rec = paidMap[card.guid]
                        if not (rec and rec.round == curRound) then
                            local costDiscount = (FD.computeCardPlayCostDiscount and FD.computeCardPlayCostDiscount(color, card, locId, activeEvent)) or 0
                            local cost = math.max(0, rawCost - costDiscount)

                            -- Check if player activated a "免费打出" skill voucher this round
                            local fv = FD.state.freeAttackVouchers and FD.state.freeAttackVouchers[color]
                            local usedVoucher = false
                            if cost > 0 and fv and fv.round == curRound and (fv.count or 0) > 0 then
                                fv.count = fv.count - 1
                                cost = 0
                                usedVoucher = true
                            end

                            if cost == 0 then
                                paidMap[card.guid] = { round = curRound, cost = 0, name = card.name }
                                local freeNote = usedVoucher and "(技能免费出牌)" or "(费用减免至0)"
                                broadcastToAll("[出牌免扣] " .. FD.formatPlayerTag(color) .. " 打出【" .. card.name .. "】" .. freeNote, { 0.55, 0.9, 0.8 })
                            elseif ps and ps.infiniteMana then
                                paidMap[card.guid] = { round = curRound, cost = 0, name = card.name }
                                broadcastToAll("[出牌免扣] " .. FD.formatPlayerTag(color) .. " 打出【" .. card.name .. "】(无限魔力)", { 0.75, 0.65, 1 })
                            else
                                local curMana = FD.getPlayerMana(color)
                                if curMana >= cost then
                                    FD.state.lastManaSnapshot = { [color] = curMana }
                                    FD.state.lastManaUndoMeta = { kind = "attack", color = color, guid = card.guid, name = card.name }
                                    local before, after = FD.setPlayerMana(color, curMana - cost)
                                    paidMap[card.guid] = { round = curRound, cost = cost, name = card.name }
                                    broadcastToAll("[出牌扣魔] " .. FD.formatPlayerTag(color) .. " 打出【" .. card.name .. "】(-" .. cost .. " 魔力)：" .. before .. " → " .. after, { 0.98, 0.68, 0.35 })
                                else
                                    local warnKey = color .. ":" .. tostring(curRound) .. ":" .. card.guid
                                    if not FD.runtime.lowManaWarned[warnKey] then
                                        FD.runtime.lowManaWarned[warnKey] = true
                                        broadcastToAll("[魔力不足警告] " .. FD.formatPlayerTag(color) .. " 打出【" .. card.name .. "】需要 " .. cost .. " 点魔力，当前仅有 " .. curMana .. " 点！（未扣魔）", { 1, 0.35, 0.35 })
                                    end
                                end
                            end
                        end
                    end
                end
            end

            -- Smart take-back refund (only if NOT in END phase and card was flipped face-down or returned to Hand)
            if phaseId ~= "END" then
                local toClear = {}
                for guid, rec in pairs(paidMap) do
                    if rec.round == curRound and (rec.cost or 0) > 0 and not presentFaceUp[guid] then
                        local obj = getObjectFromGUID(guid)
                        if obj ~= nil then
                            local flippedDownHere = obj.is_face_down and atkBox and FD.inBox(obj.getPosition(), atkBox)
                            local returnedToHand = FD.isCardInAnyHand(obj)
                            if flippedDownHere or returnedToHand then
                                local before, after = FD.addPlayerMana(color, rec.cost)
                                table.insert(toClear, guid)
                                local reason = returnedToHand and "收回手牌" or "翻回暗置"
                                broadcastToAll("[撤牌退魔] " .. FD.formatPlayerTag(color) .. " 将【" .. (rec.name or "攻击牌") .. "】" .. reason .. "，已退回 +" .. rec.cost .. " 魔力：" .. before .. " → " .. after, { 0.55, 0.9, 0.65 })
                            end
                        end
                    end
                end
                for _, g in ipairs(toClear) do
                    paidMap[g] = nil
                end
            end
        end
    end
end

-- ============================================================================
-- MODULE: board.lua
-- Pawn & VP Token auto-binding, Location & Terrain detection, Objective scan,
-- True Name reveal check, VP ranking, and Combat group / rule validation.
-- ============================================================================

FD = FD or {}

-- Check if an object can be bound as a player's Map Pawn or VP Token (no brittle obj.type whitelist!)
function FD.isBindablePiece(obj)
    if obj == nil then return false end
    local guid = obj.getGUID()
    if not guid or FD.isBuiltInManaToken(guid) then return false end
    if obj.getLock() then return false end
    local otype = obj.type
    if otype == "Card" or otype == "Deck" or otype == "Bag" or otype == "Counter"
        or otype == "Scripting" or otype == "Hand" or otype == "FogOfWar"
        or otype == "3DText" or otype == "Tablet" or otype == "PDF" or otype == "Surface" then
        return false
    end
    -- Exclude huge board tiles
    local sc = obj.getScale()
    if sc and (sc.x > 4.0 or sc.z > 4.0) then
        return false
    end
    return true
end

-- Find the best piece a player wants to bind.
-- IMPORTANT: When called from a UI button (fromUI=true), NEVER use getHoverObject(), because
-- clicking a UI button raycasts through the UI panel onto random objects behind the HUD!
function FD.resolveTargetPiece(callerColor, fromUI)
    if callerColor and Player[callerColor] then
        local p = Player[callerColor]
        if p.getSelectedObjects then
            local sel = p.getSelectedObjects()
            if sel then
                for _, o in ipairs(sel) do
                    if FD.isBindablePiece(o) then return o end
                end
            end
        end
        if p.getHoldingObjects then
            local hold = p.getHoldingObjects()
            if hold then
                for _, o in ipairs(hold) do
                    if FD.isBindablePiece(o) then return o end
                end
            end
        end
        if not fromUI and p.getHoverObject then
            local hov = p.getHoverObject()
            if FD.isBindablePiece(hov) then return hov end
        end
    end

    if callerColor and FD.runtime.lastPieceByColor[callerColor] then
        local lastObj = getObjectFromGUID(FD.runtime.lastPieceByColor[callerColor])
        if FD.isBindablePiece(lastObj) then return lastObj end
    end
    if FD.runtime.lastAnyPieceGuid then
        local anyObj = getObjectFromGUID(FD.runtime.lastAnyPieceGuid)
        if FD.isBindablePiece(anyObj) then return anyObj end
    end
    return nil
end

-- Attach convenient right-click bind menu (ASCII+CN label so TTS font always renders cleanly)
function FD.attachBindContextMenu(obj)
    if not FD.isBindablePiece(obj) then return end
    local guid = obj.getGUID()
    if FD.runtime.menuAttached[guid] then return end
    FD.runtime.menuAttached[guid] = true

    pcall(function()
        obj.addContextMenuItem("[FD] Bind Pawn", function(playerColor)
            if FD.SEATS[playerColor] then
                FD.bindPlayerPawn(playerColor, obj, false)
                FD.refreshAll(true)
            else
                printToAll("[位置绑定] 请先入座 7 个颜色席位之一再绑定棋子。", { 1, 0.7, 0.4 })
            end
        end)
        obj.addContextMenuItem("[FD] Bind VP", function(playerColor)
            if FD.SEATS[playerColor] then
                FD.bindPlayerVPToken(playerColor, obj, false)
                FD.refreshAll(true)
            else
                printToAll("[战果绑定] 请先入座 7 个颜色席位之一再绑定战果标记。", { 1, 0.7, 0.4 })
            end
        end)
    end)
end

-- Draw visual neon outlines on the table around each active player's Attack Zone (and optionally Map Zones)
function FD.updateAttackZoneVectorLines()
    if not FD.state.showAttackZones then
        pcall(function() Global.setVectorLines({}) end)
        return
    end

    local lines = {}
    local function addBoxLine(box, rgb, y, thick)
        table.insert(lines, {
            points = {
                { box.xMin, y, box.zMin },
                { box.xMax, y, box.zMin },
                { box.xMax, y, box.zMax },
                { box.xMin, y, box.zMax },
                { box.xMin, y, box.zMin },
            },
            color = rgb,
            thickness = thick or 0.14,
            rotation = { 0, 0, 0 },
        })
    end

    local activePlayers = FD.getActivePlayers()
    local expandLv = FD.state.attackExpandLevel or 1
    for _, color in ipairs(activePlayers) do
        local box = FD.getSeatAttackBox(color, expandLv)
        local seat = FD.SEATS[color]
        if box and seat then
            addBoxLine(box, FD.hexToRgb(seat.hex), 1.08, 0.14)
        end
    end

    -- Also draw Workshop mana slots (green) and Miyama/Shinto terrain slots (gold) so bounds are 100% visible
    for _, slot in ipairs(FD.LOCATIONS.Workshop.manaSlots) do
        if slot.box then
            local col = (slot.mana == 2) and { 0.2, 1.0, 0.5 } or { 0.2, 0.75, 0.7 }
            addBoxLine(slot.box, col, 1.05, 0.10)
        end
    end
    for _, locId in ipairs({ "Miyama", "Shinto" }) do
        if FD.LOCATIONS[locId].box then
            local bCol = (locId == "Miyama") and { 1.0, 0.88, 0.25 } or { 0.35, 0.95, 0.55 }
            addBoxLine(FD.LOCATIONS[locId].box, bCol, 1.03, 0.11)
        end
        for _, slot in ipairs(FD.LOCATIONS[locId].terrainSlots) do
            if slot.box then
                local col = (slot.bonus == 3) and { 1.0, 0.45, 0.25 } or { 1.0, 0.65, 0.25 }
                addBoxLine(slot.box, col, 1.06, 0.10)
            end
        end
    end

    pcall(function() Global.setVectorLines(lines) end)
end

function FD.bindPlayerPawn(color, obj, silent)
    if not FD.SEATS[color] or not obj then return end
    -- Unbind this GUID from any other seat first
    for _, c in ipairs(FD.SEAT_ORDER) do
        if FD.state.players[c].pawnGuid == obj.getGUID() and c ~= color then
            FD.state.players[c].pawnGuid = nil
        end
    end
    FD.state.players[color].pawnGuid = obj.getGUID()
    FD.state.players[color].manualLocation = nil
    pcall(function() obj.highlightOn(color, 3.0) end)
    if not silent then
        local pos = obj.getPosition()
        local loc = FD.classifyMapPosition(pos)
        local locDesc = loc.locName .. ((loc.slotLabel and loc.slotLabel ~= "") and ("(" .. loc.slotLabel .. ")") or "")
        local coordStr = string.format("(%.1f, %.1f)", pos.x, pos.z)
        broadcastToAll("[位置绑定] " .. FD.formatPlayerTag(color) .. " 已绑定 [" .. tostring(obj.type) .. " / " .. obj.getGUID() .. "] 坐标" .. coordStr .. " → " .. locDesc, { 0.6, 0.85, 1 })
    end
end

function FD.bindPlayerVPToken(color, obj, silent)
    if not FD.SEATS[color] or not obj then return end
    for _, c in ipairs(FD.SEAT_ORDER) do
        if FD.state.players[c].vpTokenGuid == obj.getGUID() and c ~= color then
            FD.state.players[c].vpTokenGuid = nil
        end
    end
    local ps = FD.state.players[color]
    ps.vpTokenGuid = obj.getGUID()
    pcall(function() obj.highlightOn(color, 3.0) end)

    local pos = obj.getPosition()
    if FD.isPosOnAnyVPTrack(pos) then
        -- Sync score from where the token currently sits on either the 0..39 or 40..79 VP track
        FD.getPlayerVP(color)
    elseif FD.setPlayerVP then
        -- Move newly bound VP token onto the scoreboard at the player's current tracked score (default 0)
        FD.setPlayerVP(color, ps.vpScore or 0)
    end

    if not silent then
        broadcastToAll("[战果绑定] " .. FD.formatPlayerTag(color) .. " 已绑定战果标记 (" .. obj.getGUID() .. ")，当前战果 = " .. tostring(ps.vpScore or 0), { 0.9, 0.85, 0.45 })
    end
end

-- Check if a GUID is one of the 7 built-in Mana Tokens
function FD.isBuiltInManaToken(guid)
    for _, c in ipairs(FD.SEAT_ORDER) do
        if FD.SEATS[c].manaTokenGuid == guid then
            return true
        end
    end
    return false
end

-- Auto-bind figurines sitting on player mats, and attach context menus
function FD.autoBindObjects(announce)
    local boundPawns = 0
    local boundVPs = 0

    for _, obj in ipairs(getAllObjects()) do
        local guid = obj.getGUID()
        local pos = obj.getPosition()

        FD.attachBindContextMenu(obj)

        if obj.type == "Figurine" then
            -- Check if already bound
            local alreadyBound = false
            for _, c in ipairs(FD.SEAT_ORDER) do
                if FD.state.players[c].pawnGuid == guid then
                    alreadyBound = true
                    break
                end
            end
            if not alreadyBound then
                for _, c in ipairs(FD.SEAT_ORDER) do
                    if not FD.state.players[c].pawnGuid and FD.inBox(pos, FD.SEATS[c].matBox) then
                        FD.bindPlayerPawn(c, obj, true)
                        boundPawns = boundPawns + 1
                        break
                    end
                end
            end
        elseif (obj.type == "Tile" or obj.type == "Generic" or obj.type == "Chip" or obj.type == "Token") and not FD.isBuiltInManaToken(guid) then
            local sc = obj.getScale()
            if sc and sc.x <= 0.7 and sc.z <= 0.7 then
                local alreadyBound = false
                for _, c in ipairs(FD.SEAT_ORDER) do
                    if FD.state.players[c].vpTokenGuid == guid then
                        alreadyBound = true
                        break
                    end
                end
                if not alreadyBound then
                    for _, c in ipairs(FD.SEAT_ORDER) do
                        if not FD.state.players[c].vpTokenGuid and FD.inBox(pos, FD.SEATS[c].matBox) then
                            FD.bindPlayerVPToken(c, obj, true)
                            boundVPs = boundVPs + 1
                            break
                        end
                    end
                end
            end
        end
    end

    if announce then
        broadcastToAll("[自动绑定] 扫描完成：新绑定位置棋子 " .. boundPawns .. " 个，战果标记 " .. boundVPs .. " 个。提示：也可直接拖动或右键棋子进行绑定。", { 0.65, 0.88, 1 })
    end
end

-- Get dynamic bounding box of Moon Cell tile if present on table
function FD.getMoonCellBox()
    local tile = getObjectFromGUID(FD.BOARD.moonCellTileGuid)
    if tile then
        local p = tile.getPosition()
        return { xMin = p.x - 4.0, xMax = p.x + 4.0, zMin = p.z - 6.4, zMax = p.z + 6.4 }, p
    end
    return FD.LOCATIONS.MoonCell.box, { x = 23.84, z = -5.13 }
end

-- Determine which map location a 3D position falls into, plus terrain / workshop slot details
function FD.classifyMapPosition(pos)
    if not pos then
        return { locId = "NONE", locName = "未部署", terrain = 0, workshopMana = 0, slotLabel = "" }
    end

    -- Check Moon Cell first (tile may be moved)
    local moonBox, moonCenter = FD.getMoonCellBox()
    if FD.inBox(pos, moonBox) then
        -- Moon Cell bottom area has +4, +2, +1 terrain bands from right to left
        local terrain = 0
        local slotLabel = ""
        if pos.z < moonCenter.z - 2.0 then
            local dx = pos.x - moonCenter.x
            if dx > 1.2 then
                terrain = 4
                slotLabel = "地利+4"
            elseif dx > -1.2 then
                terrain = 2
                slotLabel = "地利+2"
            else
                terrain = 1
                slotLabel = "地利+1"
            end
        end
        return { locId = "MoonCell", locName = "月之圣杯", terrain = terrain, workshopMana = 2, slotLabel = slotLabel }
    end

    -- Check standard 4 locations
    for _, locId in ipairs({ "Workshop", "Miyama", "Shinto", "Recon" }) do
        local loc = FD.LOCATIONS[locId]
        if FD.inBox(pos, loc.box) then
            local terrain = 0
            local workshopMana = 0
            local slotLabel = ""

            -- Check terrain bonus slots (+3 / +1) strictly inside printed grey boxes (anywhere else in Miyama/Shinto is non-terrain combat area!)
            if loc.terrainSlots and #loc.terrainSlots > 0 then
                for _, slot in ipairs(loc.terrainSlots) do
                    if slot.box and FD.inBox(pos, slot.box) then
                        terrain = slot.bonus
                        slotLabel = slot.label
                        break
                    end
                end
                if terrain == 0 then
                    for _, slot in ipairs(loc.terrainSlots) do
                        local rad = slot.radius or 0.85
                        local d = FD.dist2D(pos, slot)
                        if d <= rad then
                            terrain = slot.bonus
                            slotLabel = slot.label
                            break
                        end
                    end
                end
            end

            -- Check Magic Workshop mana circles (+2 / +1): ONLY trigger when actually inside one of the 4 +2/+1 slots!
            -- Standing elsewhere in Magic Workshop (left artwork, title bar, or "1 v" arrow bar) gives workshopMana = 0.
            if locId == "Workshop" then
                workshopMana = 0
                for _, slot in ipairs(loc.manaSlots) do
                    if slot.box and FD.inBox(pos, slot.box) then
                        workshopMana = slot.mana
                        slotLabel = slot.label
                        break
                    end
                end
                if workshopMana == 0 then
                    for _, slot in ipairs(loc.manaSlots) do
                        local rad = slot.radius or 1.05
                        local d = FD.dist2D(pos, slot)
                        if d <= rad then
                            workshopMana = slot.mana
                            slotLabel = slot.label
                            break
                        end
                    end
                end
            end

            return {
                locId = locId,
                locName = loc.name,
                terrain = terrain,
                workshopMana = workshopMana,
                slotLabel = slotLabel,
            }
        end
    end

    return { locId = "NONE", locName = "未部署", terrain = 0, workshopMana = 0, slotLabel = "" }
end

function FD.isPlayerPawnHeld(color)
    local ps = FD.state.players[color]
    if not ps or not ps.pawnGuid then return false end
    local pawn = getObjectFromGUID(ps.pawnGuid)
    if not pawn then return false end
    return (pawn.held_by_color ~= nil and pawn.held_by_color ~= "")
end

function FD.getPlayerLocation(color)
    local ps = FD.state.players[color]
    if not ps then
        return { locId = "NONE", locName = "未部署", terrain = 0, workshopMana = 0, slotLabel = "", bound = false }
    end
    if ps.pawnGuid then
        local pawn = getObjectFromGUID(ps.pawnGuid)
        if pawn then
            local res = FD.classifyMapPosition(pawn.getPosition())
            res.bound = true
            res.pawnGuid = ps.pawnGuid
            return res
        end
    end
    if ps.manualLocation and FD.LOCATIONS[ps.manualLocation] then
        local loc = FD.LOCATIONS[ps.manualLocation]
        return { locId = loc.id, locName = loc.name .. "(手动)", terrain = 0, workshopMana = (loc.id == "Workshop" and 1 or 0), slotLabel = "", bound = false }
    end
    return { locId = "NONE", locName = "未绑定棋子", terrain = 0, workshopMana = 0, slotLabel = "", bound = false }
end

-- Scan all face-up Objective cards (single Cards or face-up Decks) placed in a battlefield
function FD.getLocationObjectives(locId)
    local box = nil
    if locId == "MoonCell" then
        box = FD.getMoonCellBox()
    elseif FD.LOCATIONS[locId] then
        box = FD.LOCATIONS[locId].objBox
    end
    if not box then return {}, 0 end

    local objectives = {}
    local hiddenCount = 0

    local function addObjCard(name, desc, gmNotes)
        local obData = FD.lookupObjective(name, desc, gmNotes)
        if obData then
            table.insert(objectives, obData)
        else
            local nm = FD.trim(name or "")
            if nm ~= "" then
                table.insert(objectives, { name = nm, vp = 2, rule = "unknown", summary = "2分(默认) | 自定义事件牌" })
            end
        end
    end

    for _, obj in ipairs(getAllObjects()) do
        local pos = obj.getPosition()
        if FD.inBox(pos, box) then
            if obj.type == "Card" then
                if obj.is_face_down then
                    hiddenCount = hiddenCount + 1
                else
                    addObjCard(obj.getName(), obj.getDescription(), obj.getGMNotes())
                end
            elseif obj.type == "Deck" then
                if obj.is_face_down then
                    hiddenCount = hiddenCount + #obj.getObjects()
                else
                    for _, item in ipairs(obj.getObjects()) do
                        addObjCard(item.name, item.description, item.gm_notes)
                    end
                end
            end
        end
    end

    return objectives, hiddenCount
end

-- Check if a player's Servant card is face-up (真名解放) or face-down (真名隐藏)
function FD.isTrueNameRevealed(color)
    local seat = FD.SEATS[color]
    if not seat then return nil, nil end
    local bestCard = nil
    local bestDist = 2.0

    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Card" then
            local d = FD.dist2D(obj.getPosition(), seat.servantPos)
            if d < bestDist then
                bestDist = d
                bestCard = obj
            end
        end
    end

    if not bestCard then
        return nil, nil -- No servant card placed
    end
    return (not bestCard.is_face_down), bestCard.getName()
end

-- Read player's VP from bound VP token across BOTH 0..39 main board and 40..79 second scoreboard (1ce40e)
function FD.getPlayerVP(color)
    local ps = FD.state.players[color]
    if not ps then return 0 end
    if ps.vpTokenGuid then
        local token = getObjectFromGUID(ps.vpTokenGuid)
        if token then
            local pos = token.getPosition()
            if FD.isPosOnAnyVPTrack(pos) then
                local bestVal = 0
                local bestDist = 999999
                for v = 0, 79 do
                    local pt = FD.getVPCellWorldPos(v)
                    local d = FD.dist2D(pos, pt)
                    if d < bestDist then
                        bestDist = d
                        bestVal = v
                    end
                end
                -- Keep 80+ tracked score if token is parked on final cell 79 and tracked vpScore > 79
                if bestVal == 79 and (ps.vpScore or 0) > 79 then
                    return ps.vpScore
                end
                ps.vpScore = bestVal
                return bestVal
            end
        end
    end
    return tonumber(ps.vpScore) or 0
end

-- Compute VP bottom-rank map among active players with known VP (for 铤而走险: 1=last, 2=2nd last, 3=3rd last)
function FD.computeVPBottomRanks(activePlayers)
    local vpMap = {}
    local list = {}
    for _, color in ipairs(activePlayers) do
        local vp = FD.getPlayerVP(color)
        vpMap[color] = vp
        if vp ~= nil then
            table.insert(list, { color = color, vp = vp })
        end
    end

    table.sort(list, function(a, b) return a.vp < b.vp end)

    -- Standard competition ranking from lowest VP (ties share same bottom rank)
    local bottomRank = {}
    for i, entry in ipairs(list) do
        if i > 1 and entry.vp == list[i - 1].vp then
            bottomRank[entry.color] = bottomRank[list[i - 1].color]
        else
            bottomRank[entry.color] = i
        end
    end
    return vpMap, bottomRank
end

-- Build combat groups and detect location/movement rule alerts
function FD.analyzeBoardPositions(activePlayers, activeEvent)
    local locations = {}
    local groups = {
        Miyama = {},
        Shinto = {},
        Workshop = {},
        Recon = {},
        MoonCell = {},
        NONE = {},
    }
    local alerts = {}

    for _, color in ipairs(activePlayers) do
        local loc = FD.getPlayerLocation(color)
        locations[color] = loc
        if not groups[loc.locId] then groups[loc.locId] = {} end
        table.insert(groups[loc.locId], color)

        -- Check closed locations (Climax cards like Heaven's Feel / At the Gates of Hell)
        if activeEvent and activeEvent.data and activeEvent.data.closedLocations then
            if activeEvent.data.closedLocations[loc.locId] then
                table.insert(alerts, FD.formatPlayerTag(color) .. " 位于已关闭地点【" .. loc.locName .. "】！")
            end
        end
    end

    -- Check Workshop capacity limit in Climax (e.g. max 1 slot in Workshop)
    if activeEvent and activeEvent.data and activeEvent.data.workshopLimit then
        if #groups.Workshop > activeEvent.data.workshopLimit then
            table.insert(alerts, "魔术工坊当前人数(" .. #groups.Workshop .. ")超过高潮上限(" .. activeEvent.data.workshopLimit .. ")！")
        end
    end

    -- Check Reality Marble (固有结界) movement lock on battlefields
    local lockedLocations = {}
    for _, locId in ipairs({ "Miyama", "Shinto", "MoonCell" }) do
        local objs = FD.getLocationObjectives(locId)
        for _, ob in ipairs(objs) do
            if ob.rule == "reality_marble" then
                lockedLocations[locId] = true
                table.insert(alerts, "【" .. FD.LOCATIONS[locId].name .. "】存在[固有结界]：禁特殊攻击且禁止移动进出！")
            end
        end
    end

    -- Also detect any unbound Figurine standees (e.g. NPCs or unbound opponent pawns) standing anywhere in Miyama / Shinto / MoonCell
    local boundPawnGuids = {}
    for _, c in ipairs(FD.SEAT_ORDER) do
        local pg = FD.state.players[c] and FD.state.players[c].pawnGuid
        if pg then boundPawnGuids[pg] = true end
    end
    local extraCombatants = { Miyama = 0, Shinto = 0, MoonCell = 0 }
    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Figurine" and not boundPawnGuids[obj.getGUID()] then
            local cl = FD.classifyMapPosition(obj.getPosition())
            if cl and extraCombatants[cl.locId] ~= nil then
                extraCombatants[cl.locId] = extraCombatants[cl.locId] + 1
            end
        end
    end

    return {
        locations = locations,
        groups = groups,
        extraCombatants = extraCombatants,
        alerts = alerts,
        lockedLocations = lockedLocations,
    }
end

-- ============================================================================
-- MODULE: power.lua
-- Automatic attack power calculation (Basic + GMNotes + Event + Objective +
-- Terrain + Manual Modifier), rich breakdown tooltips, and live sync to each
-- player's physical Power Counter.
-- ============================================================================

FD = FD or {}

-- Scan ONLY cards inside the player's top Attack Zone (strictly excludes dark Command Spell row & red Skill row)
-- Width adapts dynamically to FD.state.attackExpandLevel (1=2 slots, 2=4 slots, 3=6 slots)
function FD.scanPlayerAttackCards(color)
    local atkBox = FD.getSeatAttackBox(color, FD.state.attackExpandLevel or 1)
    if not atkBox then return {}, 0 end

    local faceUpCards = {}
    local faceDownCount = 0
    local typeTokens = {}

    local allObjs = getAllObjects()

    -- Collect any attribute tokens placed in the Attack Zone (Token Strength/Magic/Agility/Special/NP)
    for _, obj in ipairs(allObjs) do
        local nm = obj.getName() or ""
        if nm == "Token Strength" or nm == "Token Magic" or nm == "Token Agility" or nm == "Token Special" or nm == "Token Noble Phantasm" then
            local pos = obj.getPosition()
            if FD.inBox(pos, atkBox) then
                table.insert(typeTokens, { name = nm, pos = pos })
            end
        end
    end

    local function applyNearbyTypeTokens(cardInfo, cardPos)
        for _, tk in ipairs(typeTokens) do
            if FD.dist2D(cardPos, tk.pos) <= 1.6 then
                if tk.name == "Token Strength" then cardInfo.types.Strength = true
                elseif tk.name == "Token Magic" then cardInfo.types.Magic = true
                elseif tk.name == "Token Agility" then cardInfo.types.Agility = true
                elseif tk.name == "Token Special" then cardInfo.types.Special = true
                elseif tk.name == "Token Noble Phantasm" then cardInfo.isNP = true
                end
            end
        end
    end

    for _, obj in ipairs(allObjs) do
        local pos = obj.getPosition()
        if FD.inBox(pos, atkBox) then
            if obj.type == "Card" then
                if obj.is_face_down then
                    faceDownCount = faceDownCount + 1
                else
                    local info = FD.parseCard(obj, color)
                    applyNearbyTypeTokens(info, pos)
                    table.insert(faceUpCards, info)
                end
            elseif obj.type == "Deck" then
                if obj.is_face_down then
                    faceDownCount = faceDownCount + #obj.getObjects()
                else
                    for _, item in ipairs(obj.getObjects()) do
                        local proxy = {
                            getGUID = function() return item.guid end,
                            getName = function() return item.name end,
                            getDescription = function() return item.description end,
                            getGMNotes = function() return item.gm_notes end,
                        }
                        local info = FD.parseCard(proxy, color)
                        applyNearbyTypeTokens(info, pos)
                        table.insert(faceUpCards, info)
                    end
                end
            end
        end
    end

    return faceUpCards, faceDownCount
end

-- Check if all active attacks share at least 1 common type (Strength / Magic / Agility / Special / NP)
function FD.hasSharedAttackType(cards)
    if not cards or #cards == 0 then return false end
    local typeList = { "Strength", "Magic", "Agility", "Special", "NP" }
    for _, t in ipairs(typeList) do
        local allHave = true
        for _, c in ipairs(cards) do
            if not c.types[t] then
                allHave = false
                break
            end
        end
        if allHave then return true, t end
    end
    return false, nil
end

-- Check if player has two distinct attacks with the same known base power (Edo Synergy)
function FD.hasDuplicateBasePower(cards)
    local seen = {}
    for _, c in ipairs(cards or {}) do
        if c.powerKnown and c.basePower ~= nil then
            if seen[c.basePower] then return true end
            seen[c.basePower] = true
        end
    end
    return false
end

-- Check if two DIFFERENT active attacks cover typeA and typeB respectively
function FD.hasDistinctDualTypes(cards, typeA, typeB)
    if not cards or #cards < 2 then return false end
    for i = 1, #cards do
        if cards[i].types[typeA] then
            for j = 1, #cards do
                if i ~= j and cards[j].types[typeB] then
                    return true
                end
            end
        end
    end
    return false
end

-- Count how many active attacks of a given type a player controls
function FD.countAttackType(cards, attackType)
    local cnt = 0
    for _, c in ipairs(cards) do
        if c.types[attackType] then
            cnt = cnt + 1
        end
    end
    return cnt
end

-- Format signed integer nicely (+3 / -2)
local function fmtSigned(n)
    if n >= 0 then return "+" .. tostring(n) end
    return tostring(n)
end

-- Compute total power and breakdown for all active players, optionally syncing physical Power Counters
function FD.calculateAllPowers(activePlayers, activeEvent, boardInfo, syncCounters)
    local vpMap, vpBottomRank = FD.computeVPBottomRanks(activePlayers)
    local evData = activeEvent and activeEvent.data or nil
    local curRound = (FD.state and FD.state.round) or 1

    -- Count face-up Luck/幸运 cards on table once (for Luminosite Eternelle / 吾主在此)
    local faceUpLuckCount = 0
    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Card" and not obj.is_face_down then
            local nm = FD.trim(obj.getName() or "")
            local lnm = string.lower(nm)
            if nm == "幸运" or lnm == "luck" or lnm == "lucky" then
                faceUpLuckCount = faceUpLuckCount + 1
            end
        end
    end

    -- Pre-scan every player's attack cards, skill/master cards & true name status
    local rawData = {}
    for _, color in ipairs(activePlayers) do
        local cards, hiddenCount = FD.scanPlayerAttackCards(color)
        local skillCards, masterCard = FD.scanPlayerSkillCards(color)
        local tnRevealed, servantName = FD.isTrueNameRevealed(color)
        local loc = boardInfo.locations[color] or { locId = "NONE", locName = "未部署", terrain = 0 }
        local nonZeroAtkCnt = 0
        for _, c in ipairs(cards) do
            if c.basePower and c.basePower > 0 then
                nonZeroAtkCnt = nonZeroAtkCnt + 1
            end
        end
        rawData[color] = {
            color = color,
            cards = cards,
            skillCards = skillCards,
            masterCard = masterCard,
            nonZeroAtkCnt = nonZeroAtkCnt,
            hiddenCount = hiddenCount,
            tnRevealed = tnRevealed,
            servantName = servantName,
            loc = loc,
            vp = vpMap[color],
            vpBottomRank = vpBottomRank[color],
        }
    end

    -- Pre-scan objectives per combat battlefield
    local locObjectives = {}
    local locHiddenObjCount = {}
    for _, locId in ipairs({ "Miyama", "Shinto", "MoonCell" }) do
        local objs, hCnt = FD.getLocationObjectives(locId)
        locObjectives[locId] = objs
        locHiddenObjCount[locId] = hCnt
    end

    -- Pre-compute battlefield-wide stats
    local fightMaxBase = {}
    local fightMinCost = {}
    local fightTypeMax = {}     -- max count by a single player in this battlefield
    local fightTypeTotal = {}   -- total cards of each type across all players in this battlefield (for Edo threshold objectives)
    local fightMinVP = {}
    local fightMaxVP = {}
    local fightMaxNonZero = {}
    local fightNPCount = {}
    for _, locId in ipairs({ "Miyama", "Shinto", "MoonCell" }) do
        fightMaxBase[locId] = -1
        fightMinCost[locId] = 9999
        fightTypeMax[locId] = { Strength = 0, Magic = 0, Agility = 0 }
        fightTypeTotal[locId] = { Strength = 0, Magic = 0, Agility = 0 }
        fightMinVP[locId] = nil
        fightMaxVP[locId] = nil
        fightMaxNonZero[locId] = 0
        fightNPCount[locId] = 0

        local members = boardInfo.groups[locId] or {}
        for _, c in ipairs(members) do
            local rd = rawData[c]
            if rd then
                if rd.nonZeroAtkCnt > fightMaxNonZero[locId] then
                    fightMaxNonZero[locId] = rd.nonZeroAtkCnt
                end
                if rd.vp ~= nil then
                    if fightMinVP[locId] == nil or rd.vp < fightMinVP[locId] then fightMinVP[locId] = rd.vp end
                    if fightMaxVP[locId] == nil or rd.vp > fightMaxVP[locId] then fightMaxVP[locId] = rd.vp end
                end
                for _, atkType in ipairs({ "Strength", "Magic", "Agility" }) do
                    local cnt = FD.countAttackType(rd.cards, atkType)
                    fightTypeTotal[locId][atkType] = fightTypeTotal[locId][atkType] + cnt
                    if cnt > fightTypeMax[locId][atkType] then
                        fightTypeMax[locId][atkType] = cnt
                    end
                end
                for _, card in ipairs(rd.cards) do
                    if card.isNP then
                        fightNPCount[locId] = fightNPCount[locId] + 1
                    end
                    if card.basePower and card.basePower > fightMaxBase[locId] then
                        fightMaxBase[locId] = card.basePower
                    end
                    if card.manaCost and card.manaCost < fightMinCost[locId] then
                        fightMinCost[locId] = card.manaCost
                    end
                end
            end
        end
    end

    -- Determine which battlefields currently have Duel to Death (决斗荣光 · 突破) active
    -- ("你战场上的玩家不会因[局势牌]或[事件牌]而改变威力" / "players that share your battlefield can't have their power changed because of Events or Objectives")
    local battlefieldNullifyEvObj = {}
    local negatedEvObjCards = { Miyama = 0, Shinto = 0, MoonCell = 0, NONE = 0 }
    for _, locId in ipairs({ "Miyama", "Shinto", "MoonCell" }) do
        for _, c in ipairs(boardInfo.groups[locId] or {}) do
            if FD.state.nullifyEvObjRound and FD.state.nullifyEvObjRound[c] == curRound then
                battlefieldNullifyEvObj[locId] = c
                break
            end
        end
    end

    -- Calculate each player's final power
    local results = {}
    for _, color in ipairs(activePlayers) do
        local rd = rawData[color]
        local locId = rd.loc.locId
        local inMainBattlefield = (locId == "Miyama" or locId == "Shinto")
        local inAnyBattlefield = (locId == "Miyama" or locId == "Shinto" or locId == "MoonCell")
        local objs = locObjectives[locId] or {}
        local locEvObjNullified = (inAnyBattlefield and battlefieldNullifyEvObj[locId] ~= nil)

        local cardSum = 0
        local eventBonus = 0
        local objBonus = 0
        local terrainBase = rd.loc.terrain or 0
        local terrainBonus = terrainBase
        local unknownCardCount = 0
        local notes = {}

        -- Collect Objective flags for this battlefield
        local hasFatedDuel = false
        local hasNeutralizeThreat = false
        local hasNoTerrain = false
        local hasDoubleTerrain = false
        local hasSneakAttack = false
        local hasSynergy = false
        local hasSynergySamePower = false
        local hasDesperateOdds = false
        local hasRealityMarble = false
        local hasBanSpecialOnly = false
        local hasAllowNP = false
        local hasNoBasicPlus4 = false
        local hasMissingTypesPlus2 = false
        local hasLowestVPPlus8 = false
        local hasVPGapBonus = false
        local hasHigherVPOppPlus5 = false
        local hasClassPlus3 = false
        local hasMostNonZeroPlus4 = false
        local hasPerCSMinus1 = false
        local basicPlusBonus = 0
        local objTypeBonuses = { Strength = 0, Magic = 0, Agility = 0 }
        local penaltyRules = {}
        local dualComboRules = {}

        for _, ob in ipairs(objs) do
            if ob.rule == "base12_to5" then hasFatedDuel = true
            elseif ob.rule == "base4_plus1" then hasNeutralizeThreat = true
            elseif ob.rule == "no_terrain" then hasNoTerrain = true
            elseif ob.rule == "double_terrain" then hasDoubleTerrain = true
            elseif ob.rule == "sneak_attack" then hasSneakAttack = true
            elseif ob.rule == "synergy" then hasSynergy = true
            elseif ob.rule == "synergy_same_power" then hasSynergySamePower = true
            elseif ob.rule == "desperate_odds" then hasDesperateOdds = true
            elseif ob.rule == "reality_marble" then hasRealityMarble = true
            elseif ob.rule == "ban_special_only" then hasBanSpecialOnly = true
            elseif ob.rule == "allow_np_here" then hasAllowNP = true
            elseif ob.rule == "no_basic_plus4" then hasNoBasicPlus4 = true
            elseif ob.rule == "missing_types_plus2" then hasMissingTypesPlus2 = true
            elseif ob.rule == "lowest_vp_plus8" then hasLowestVPPlus8 = true
            elseif ob.rule == "vp_gap_bonus" then hasVPGapBonus = true
            elseif ob.rule == "higher_vp_opp_plus5" then hasHigherVPOppPlus5 = true
            elseif ob.rule == "class_plus3" then hasClassPlus3 = true
            elseif ob.rule == "most_nonzero_plus4" then hasMostNonZeroPlus4 = true
            elseif ob.rule == "per_cs_minus1" then hasPerCSMinus1 = true
            elseif ob.rule == "basic_plus" then
                basicPlusBonus = basicPlusBonus + (ob.bonus or 2)
            elseif ob.rule == "type_bonus" and ob.attackType then
                objTypeBonuses[ob.attackType] = (objTypeBonuses[ob.attackType] or 0) + (ob.bonus or 0)
            elseif ob.rule == "type_threshold" and ob.attackType then
                local tot = (fightTypeTotal[locId] and fightTypeTotal[locId][ob.attackType]) or 0
                local add = (tot >= (ob.threshold or 3)) and (ob.highBonus or 3) or (ob.baseBonus or 1)
                objTypeBonuses[ob.attackType] = (objTypeBonuses[ob.attackType] or 0) + add
            elseif ob.rule == "type_or_penalty" and ob.attackType then
                objTypeBonuses[ob.attackType] = (objTypeBonuses[ob.attackType] or 0) + (ob.bonus or 2)
                table.insert(penaltyRules, ob)
            elseif ob.rule == "dual_type_combo" then
                if ob.typeA then objTypeBonuses[ob.typeA] = (objTypeBonuses[ob.typeA] or 0) + (ob.bonus or 2) end
                if ob.typeB then objTypeBonuses[ob.typeB] = (objTypeBonuses[ob.typeB] or 0) + (ob.bonus or 2) end
                table.insert(dualComboRules, ob)
            end
        end

        -- Check if an opponent in this battlefield activated Magic Immunity (对魔力/魔免) this round
        local oppMagicImmune = false
        local fightMembers = boardInfo.groups[locId] or {}
        if inAnyBattlefield then
            for _, otherC in ipairs(fightMembers) do
                if otherC ~= color and FD.state.magicImmunityRound and FD.state.magicImmunityRound[otherC] == curRound then
                    oppMagicImmune = true
                    break
                end
            end
        end

        -- Scan player's active Skill + Master cards for passive basic-attack / other-attack / Berserk bonuses
        local passiveBasicPlus = 0
        local passiveSkillTotalBonus = 0
        local berserkEvObjImmune = false
        local allActiveSources = {}
        if rd.masterCard then table.insert(allActiveSources, rd.masterCard) end
        for _, sk in ipairs(rd.skillCards or {}) do table.insert(allActiveSources, sk) end

        for _, src in ipairs(allActiveSources) do
            local sd = src.desc or ""
            local sdl = string.lower(sd)
            if (string.find(sd, "打出[狂战士]时", 1, true) and string.find(sd, "不会受到[局势牌]或[事件牌]影响", 1, true))
                or (string.find(sdl, "play [berserker class]", 1, true) and string.find(sdl, "not effected by events and objectives", 1, true)) then
                berserkEvObjImmune = true
            end
            if string.find(sd, "你的基础攻击拥有", 1, true) or string.find(sdl, "your basic attacks have +", 1, true) then
                local bn = tonumber(string.match(sd, "基础攻击拥有%s*%+?(%d+)"))
                    or tonumber(string.match(sdl, "your basic attacks have %+(%d+)")) or 1
                passiveBasicPlus = passiveBasicPlus + bn
            end
            if (string.find(sd, "你的其他攻击获得+1威力", 1, true) or string.find(sdl, "your other attacks have +1 power", 1, true)) and #rd.cards > 0 then
                passiveSkillTotalBonus = passiveSkillTotalBonus + #rd.cards
                table.insert(notes, src.name .. "+" .. #rd.cards)
            end
            if string.find(sdl, "for each face-up [luck] card in play", 1, true) or (string.find(sd, "[幸运]", 1, true) and string.find(sd, "每有一张", 1, true) and string.find(sd, "+2", 1, true)) then
                if faceUpLuckCount > 0 then
                    passiveSkillTotalBonus = passiveSkillTotalBonus + 2 * faceUpLuckCount
                    table.insert(notes, src.name .. "+" .. (2 * faceUpLuckCount))
                end
            end
        end

        -- Count how many attack cards have "你的其他攻击获得+1威力" inside the Attack Zone itself
        local atkOtherPlusCount = 0
        for _, card in ipairs(rd.cards) do
            local cd = card.desc or ""
            local cdl = string.lower(cd)
            if string.find(cd, "你的其他攻击获得+1威力", 1, true) or string.find(cd, "你的其他攻击拥有+1威力", 1, true)
                or string.find(cdl, "your other attacks have +1 power", 1, true) then
                atkOtherPlusCount = atkOtherPlusCount + 1
            end
        end

        -- 1. Evaluate each face-up attack card (adding Event, Objective, Passive & Active Skill bonuses!)
        local cardDoublesTerrain = false
        local allBasic = (#rd.cards > 0)
        local hasAnyBasic = false
        local skillCardBonus = passiveSkillTotalBonus
        local anyCardGotEvObj = false

        for _, card in ipairs(rd.cards) do
            if card.isBasic then
                hasAnyBasic = true
            else
                allBasic = false
            end
            if card.doublesTerrain then cardDoublesTerrain = true end

            local bp = card.basePower
            if bp == nil then
                unknownCardCount = unknownCardCount + 1
                bp = 0
            end

            -- Apply card-specific active modifier (set / add / mult from clicked 3D card buttons!)
            local cm = (card.guid and FD.state.cardMods and FD.state.cardMods[card.guid]) or nil
            if cm and cm.round == curRound and cm.set ~= nil then
                bp = cm.set
            end

            local cEvBonus = 0
            local cObjBonus = 0
            local cPassiveBonus = 0

            -- Objective: 宿命对决 (base power 1 or 2 becomes 5)
            if inAnyBattlefield and hasFatedDuel and card.powerKnown and (bp == 1 or bp == 2) then
                cObjBonus = cObjBonus + (5 - bp)
            end

            -- Objective: 制衡威胁 (base power 4+ gains +1)
            if inAnyBattlefield and hasNeutralizeThreat and card.powerKnown and bp >= 4 then
                cObjBonus = cObjBonus + 1
            end

            -- Objective: 直至核心 (basic attacks gain +2)
            if inAnyBattlefield and basicPlusBonus > 0 and card.isBasic then
                cObjBonus = cObjBonus + basicPlusBonus
            end

            -- Objective: 势均力敌 (Class attacks gain +3)
            if inAnyBattlefield and hasClassPlus3 and card.isClassCard then
                cObjBonus = cObjBonus + 3
            end

            -- Objective: Per-card type bonuses (+1/+2/+3 Strength/Agility/Magic)
            if inAnyBattlefield then
                for _, t in ipairs({ "Strength", "Magic", "Agility" }) do
                    if card.types[t] and objTypeBonuses[t] > 0 then
                        cObjBonus = cObjBonus + objTypeBonuses[t]
                    end
                end
            end

            -- Event: Per-card type bonuses (Miyama & Shinto)
            if inMainBattlefield and evData and evData.typeBonus then
                for t, bonus in pairs(evData.typeBonus) do
                    if card.types[t] then
                        cEvBonus = cEvBonus + bonus
                    end
                end
            end

            -- Alt Events: per-card checks (Miyama & Shinto)
            if inMainBattlefield and evData then
                if evData.specialRule == "lower_base_1" and card.powerKnown and fightMaxBase[locId] > bp then
                    cEvBonus = cEvBonus + 1
                elseif evData.specialRule == "higher_cost_1" and card.manaCost and fightMinCost[locId] < card.manaCost then
                    cEvBonus = cEvBonus + 1
                end
            end

            local rawCardEvObj = cEvBonus + cObjBonus
            local isBerserkerCard = string.find(card.name or "", "狂战士", 1, true) ~= nil
                or string.find(string.lower(card.name or ""), "berserker class", 1, true) ~= nil
            local cardEvObjSuppressed = locEvObjNullified or (berserkEvObjImmune and isBerserkerCard)

            if cardEvObjSuppressed then
                if cEvBonus ~= 0 or cObjBonus ~= 0 then
                    card.wasEvObjNegated = true
                end
                cEvBonus = 0
                cObjBonus = 0
            elseif rawCardEvObj > 0 then
                anyCardGotEvObj = true
            end

            -- Passive bonuses on this card (Duelist 决斗大师 1v1 +4, Basic +1, Other attacks +1, Enuma Elish +2/other NP)
            local cd = card.desc or ""
            local cdl = string.lower(cd)
            if card.isBasic and passiveBasicPlus > 0 then
                cPassiveBonus = cPassiveBonus + passiveBasicPlus
            end
            if atkOtherPlusCount > 0 and #rd.cards > 1 then
                local selfIsOtherSrc = (string.find(cd, "你的其他攻击获得+1威力", 1, true) ~= nil)
                    or (string.find(cd, "你的其他攻击拥有+1威力", 1, true) ~= nil)
                    or (string.find(cdl, "your other attacks have +1 power", 1, true) ~= nil)
                local buffsFromOthers = atkOtherPlusCount - (selfIsOtherSrc and 1 or 0)
                if buffsFromOthers > 0 then
                    cPassiveBonus = cPassiveBonus + buffsFromOthers
                end
            end
            if inAnyBattlefield and (#fightMembers + ((boardInfo.extraCombatants and boardInfo.extraCombatants[locId]) or 0)) == 2 then
                if string.find(cd, "恰好只同一名对手交战", 1, true) or string.find(cdl, "exactly one opponent", 1, true) then
                    local duelB = tonumber(string.match(cd, "%+(%d+)%s*威力")) or 4
                    cPassiveBonus = cPassiveBonus + duelB
                    table.insert(notes, "决斗大师+" .. duelB)
                end
            end
            if inAnyBattlefield and string.find(cd, "每有一张激活的其他宝具类别的牌，便令此牌威力+2", 1, true) then
                local otherNPs = math.max(0, (fightNPCount[locId] or 0) - (card.isNP and 1 or 0))
                if otherNPs > 0 then
                    cPassiveBonus = cPassiveBonus + 2 * otherNPs
                    table.insert(notes, "乖离剑+" .. (2 * otherNPs))
                end
            end

            -- Active 3D button card modifiers (add & mult)
            if cm and cm.round == curRound then
                if (cm.add or 0) ~= 0 then
                    cPassiveBonus = cPassiveBonus + cm.add
                end
                if (cm.mult or 1) > 1 then
                    local preMult = bp + cPassiveBonus
                    local multAdd = preMult * ((cm.mult or 1) - 1)
                    cPassiveBonus = cPassiveBonus + multAdd
                end
            end

            -- Opponent's Magic Immunity (魔免): zeroes opponent Magic attacks in this battlefield!
            if oppMagicImmune and card.types.Magic then
                bp = 0
                cEvBonus = 0
                cObjBonus = 0
                cPassiveBonus = 0
                table.insert(notes, "敌魔免(" .. card.name .. "归0)")
            end

            cardSum = cardSum + bp
            skillCardBonus = skillCardBonus + cPassiveBonus
            card.eventDelta = cEvBonus
            card.objDelta = cObjBonus
            card.skillDelta = cPassiveBonus
            card.effectivePower = bp + cEvBonus + cObjBonus + cPassiveBonus
            eventBonus = eventBonus + cEvBonus
            objBonus = objBonus + cObjBonus
        end

        -- Second pass passive: 戟兵 ("若当前没有局势或事件牌提升你其他已激活攻击的威力，则此牌获得 +2 威力")
        if not anyCardGotEvObj then
            for _, card in ipairs(rd.cards) do
                if string.find(card.desc or "", "没有局势或事件牌提升你其他已激活攻击的威力", 1, true) then
                    skillCardBonus = skillCardBonus + 2
                    table.insert(notes, "戟兵+2")
                end
            end
        end

        -- 2. Player-level Event bonuses (Miyama & Shinto)
        if inMainBattlefield and evData then
            if evData.specialRule == "matching_type_3" then
                if FD.hasSharedAttackType(rd.cards) then
                    eventBonus = eventBonus + 3
                    table.insert(notes, "幻梦+3")
                end
            elseif evData.specialRule == "basic_only_4" and allBasic then
                eventBonus = eventBonus + 4
                table.insert(notes, "尘世英勇+4")
            elseif evData.specialRule == "most_magic_4" then
                local cnt = FD.countAttackType(rd.cards, "Magic")
                if cnt > 0 and cnt == fightTypeMax[locId].Magic then
                    eventBonus = eventBonus + 4
                    table.insert(notes, "灭世仪典+4")
                end
            elseif evData.specialRule == "most_strength_4" then
                local cnt = FD.countAttackType(rd.cards, "Strength")
                if cnt > 0 and cnt == fightTypeMax[locId].Strength then
                    eventBonus = eventBonus + 4
                    table.insert(notes, "无拘之威+4")
                end
            elseif evData.specialRule == "most_agility_4" then
                local cnt = FD.countAttackType(rd.cards, "Agility")
                if cnt > 0 and cnt == fightTypeMax[locId].Agility then
                    eventBonus = eventBonus + 4
                    table.insert(notes, "猎宴之召+4")
                end
            end
        end

        -- 3. Player-level Objective bonuses
        if inAnyBattlefield then
            if hasSneakAttack and rd.tnRevealed == false then
                objBonus = objBonus + 5
                table.insert(notes, "偷袭+5")
            end
            if hasSynergy and FD.hasSharedAttackType(rd.cards) then
                objBonus = objBonus + 4
                table.insert(notes, "协同+4")
            end
            if hasSynergySamePower and FD.hasDuplicateBasePower(rd.cards) then
                objBonus = objBonus + 4
                table.insert(notes, "协同(江户)+4")
            end
            if hasDesperateOdds and rd.vpBottomRank then
                if rd.vpBottomRank == 1 then
                    objBonus = objBonus + 12
                    table.insert(notes, "铤而走险+12")
                elseif rd.vpBottomRank == 2 then
                    objBonus = objBonus + 8
                    table.insert(notes, "铤而走险+8")
                elseif rd.vpBottomRank == 3 then
                    objBonus = objBonus + 4
                    table.insert(notes, "铤而走险+4")
                end
            end
            -- Penalty objectives (蛮怒迸发 / 空中作战 / 蚀骨酸霖)
            for _, ob in ipairs(penaltyRules) do
                if FD.countAttackType(rd.cards, ob.attackType) == 0 then
                    local pen = ob.penalty or -3
                    objBonus = objBonus + pen
                    table.insert(notes, ob.name .. fmtSigned(pen))
                end
            end
            -- Dual-type combo objectives (一决雌雄 / 寸土不让 / 短兵相接)
            for _, ob in ipairs(dualComboRules) do
                if FD.hasDistinctDualTypes(rd.cards, ob.typeA, ob.typeB) then
                    local cb = ob.comboBonus or 4
                    objBonus = objBonus + cb
                    table.insert(notes, ob.name .. "+" .. cb)
                end
            end
            -- 不可仿物: no basic attacks -> +4
            if hasNoBasicPlus4 and not hasAnyBasic then
                objBonus = objBonus + 4
                table.insert(notes, "不可仿物+4")
            end
            -- 寻觅虚无: +2 per missing basic type (Str / Agi / Mag)
            if hasMissingTypesPlus2 then
                local miss = 0
                if FD.countAttackType(rd.cards, "Strength") == 0 then miss = miss + 1 end
                if FD.countAttackType(rd.cards, "Agility") == 0 then miss = miss + 1 end
                if FD.countAttackType(rd.cards, "Magic") == 0 then miss = miss + 1 end
                if miss > 0 then
                    objBonus = objBonus + miss * 2
                    table.insert(notes, "寻觅虚无+" .. (miss * 2))
                end
            end
            -- 焚尽之炎: lowest VP in battlefield -> +8
            if hasLowestVPPlus8 and rd.vp ~= nil and fightMinVP[locId] ~= nil and rd.vp == fightMinVP[locId] then
                objBonus = objBonus + 8
                table.insert(notes, "焚尽之炎+8")
            end
            -- 女神变生: +1 per VP below highest VP in battlefield
            if hasVPGapBonus and rd.vp ~= nil and fightMaxVP[locId] ~= nil and fightMaxVP[locId] > rd.vp then
                local gap = fightMaxVP[locId] - rd.vp
                objBonus = objBonus + gap
                table.insert(notes, "女神变生+" .. gap)
            end
            -- 致命一击: +5 per player in battlefield with higher VP
            if hasHigherVPOppPlus5 and rd.vp ~= nil then
                local higherCnt = 0
                for _, otherC in ipairs(boardInfo.groups[locId] or {}) do
                    if otherC ~= color and rawData[otherC] and rawData[otherC].vp ~= nil and rawData[otherC].vp > rd.vp then
                        higherCnt = higherCnt + 1
                    end
                end
                if higherCnt > 0 then
                    objBonus = objBonus + higherCnt * 5
                    table.insert(notes, "致命一击+" .. (higherCnt * 5))
                end
            end
            -- 王之盛宴: most non-0 basePower active attacks in battlefield -> +4
            if hasMostNonZeroPlus4 and rd.nonZeroAtkCnt > 0 and rd.nonZeroAtkCnt == fightMaxNonZero[locId] then
                objBonus = objBonus + 4
                table.insert(notes, "王之盛宴+4")
            end
            -- 反叛: -1 power per held Command Seal
            if hasPerCSMinus1 and FD.countPlayerCommandSeals then
                local csCnt = FD.countPlayerCommandSeals(color)
                if csCnt > 0 then
                    objBonus = objBonus - csCnt
                    table.insert(notes, "反叛-" .. csCnt)
                end
            end
        end

        -- 4. Terrain Bonus calculation (地利位置加威力 + 技能附加地利/翻倍)
        -- Note: When Duel to Death (决斗荣光) suppresses Objective power changes on this battlefield,
        -- Objective terrain modifiers (废墟荒地 / 占据高地) cannot alter the player's terrain power either!
        local et = FD.state.extraTerrain and FD.state.extraTerrain[color]
        if et then
            local addT = (et.perm or 0) + ((et.round == curRound) and (et.bonus or 0) or 0)
            if addT ~= 0 then
                terrainBase = terrainBase + addT
                terrainBonus = terrainBase
                table.insert(notes, "技能地利+" .. addT)
            end
        end

        local terrainChangedByObj = false
        local skillDoubledTerrain = (FD.state.skillDoubleTerrainRound and FD.state.skillDoubleTerrainRound[color] == curRound)
        if hasNoTerrain and not locEvObjNullified then
            if terrainBase > 0 then
                terrainChangedByObj = true
                table.insert(notes, "废墟荒地(地利失效)")
            end
            terrainBonus = 0
        else
            if hasDoubleTerrain and not locEvObjNullified and terrainBonus > 0 then
                terrainBonus = terrainBonus * 2
                terrainChangedByObj = true
                table.insert(notes, "高地×2")
            end
            if (cardDoublesTerrain or skillDoubledTerrain) and terrainBonus > 0 then
                terrainBonus = terrainBonus * 2
                table.insert(notes, "地利×2")
            end
        end

        -- If Duel to Death (决斗荣光 · 突破) is active on this battlefield, suppress all Event & Objective power changes!
        if locEvObjNullified then
            local playerHadLevelEvObj = (eventBonus ~= 0) or (objBonus ~= 0)
                or (hasNoTerrain and terrainBase > 0) or (hasDoubleTerrain and terrainBase > 0)
            for _, card in ipairs(rd.cards) do
                if card.wasEvObjNegated or playerHadLevelEvObj then
                    negatedEvObjCards[locId] = (negatedEvObjCards[locId] or 0) + 1
                end
            end
            eventBonus = 0
            objBonus = 0
            -- Clear player-level Event/Objective note tags that were suppressed, and add 决斗荣光 marker
            notes = { "决斗荣光(禁局势/事件改力)" }
            if (cardDoublesTerrain or skillDoubledTerrain) and terrainBase > 0 then
                table.insert(notes, "地利×2")
            end
        else
            for _, card in ipairs(rd.cards) do
                if card.wasEvObjNegated then
                    negatedEvObjCards[locId] = (negatedEvObjCards[locId] or 0) + 1
                end
            end
        end

        local affectedByEvObj = (eventBonus ~= 0) or (objBonus ~= 0) or terrainChangedByObj

        -- 5. Manual Temp Modifier + Skill Card Bonus
        local rawTempMod = (FD.state.players[color] and FD.state.players[color].tempPowerMod) or 0
        local tempMod = rawTempMod + skillCardBonus
        local isDefeated = FD.isPlayerDefeated and FD.isPlayerDefeated(color) or false
        if isDefeated then
            table.insert(notes, "【已败北】")
        elseif FD.state.defeatedRound and FD.state.defeatedRound[color] == curRound and FD.state.ignoreDefeatRound and FD.state.ignoreDefeatRound[color] == curRound then
            table.insert(notes, "好险(免疫败北)")
        end

        local total = cardSum + eventBonus + objBonus + terrainBonus + tempMod

        -- Build readable breakdown string for UI and Counter hover tooltip
        local bParts = {}
        table.insert(bParts, "牌" .. cardSum)
        if eventBonus ~= 0 then table.insert(bParts, "Event" .. fmtSigned(eventBonus)) end
        if objBonus ~= 0 then table.insert(bParts, "Obj" .. fmtSigned(objBonus)) end
        if terrainBonus ~= 0 then table.insert(bParts, "地利" .. fmtSigned(terrainBonus)) end
        if tempMod ~= 0 then table.insert(bParts, "修" .. fmtSigned(tempMod)) end
        local formulaStr = table.concat(bParts, " ")

        -- Sync physical Power Counter & hover tooltip on table (TTS built-in Counter uses .Counter.setValue!)
        if syncCounters and FD.state.autoPower then
            local seat = FD.SEATS[color]
            local counter = seat and getObjectFromGUID(seat.powerCounterGuid)
            if counter then
                local val = math.floor(total)
                pcall(function()
                    if counter.Counter and counter.Counter.setValue then
                        counter.Counter.setValue(val)
                    elseif counter.setValue then
                        counter.setValue(val)
                    end
                end)
                local tip = "总威力 " .. tostring(val) .. " = " .. formulaStr
                if #notes > 0 then
                    tip = tip .. "\n[" .. table.concat(notes, ", ") .. "]"
                end
                if locId == "NONE" and #rd.cards > 0 then
                    tip = tip .. "\n提示：棋子未部署至战场，暂未计入Event/Objective/地利加成"
                end
                pcall(function() counter.setDescription(tip) end)
            end
        end

        results[color] = {
            color = color,
            total = total,
            cardSum = cardSum,
            eventBonus = eventBonus,
            objBonus = objBonus,
            terrainBonus = terrainBonus,
            tempMod = tempMod,
            formulaStr = formulaStr,
            cards = rd.cards,
            hiddenCount = rd.hiddenCount,
            unknownCardCount = unknownCardCount,
            tnRevealed = rd.tnRevealed,
            servantName = rd.servantName,
            vp = rd.vp,
            loc = rd.loc,
            notes = notes,
            hasRealityMarble = hasRealityMarble,
            hasBanSpecial = (hasRealityMarble or hasBanSpecialOnly),
            hasAllowNP = hasAllowNP,
            isDefeated = isDefeated,
            affectedByEvObj = affectedByEvObj,
        }
    end

    -- Determine battlefield rankings / winners (excluding [败北] defeated players unless all defeated)
    local combats = {}
    for _, locId in ipairs(FD.LOCATION_ORDER) do
        local members = boardInfo.groups[locId] or {}
        local locCfg = FD.LOCATIONS[locId]
        local ranked = {}
        for _, c in ipairs(members) do
            local def = results[c] and results[c].isDefeated == true
            table.insert(ranked, { color = c, power = results[c] and results[c].total or 0, isDefeated = def })
        end
        table.sort(ranked, function(a, b)
            if a.isDefeated ~= b.isDefeated then
                return not a.isDefeated
            end
            return a.power > b.power
        end)

        local winners = {}
        if locCfg.hasCombat and #ranked > 0 and not ranked[1].isDefeated then
            local topP = ranked[1].power
            for _, r in ipairs(ranked) do
                if not r.isDefeated and r.power == topP then
                    table.insert(winners, r.color)
                end
            end
        end

        combats[locId] = {
            locId = locId,
            locName = locCfg.name,
            hasCombat = locCfg.hasCombat,
            members = members,
            extraCombatants = (boardInfo.extraCombatants and boardInfo.extraCombatants[locId]) or 0,
            ranked = ranked,
            winners = winners,
            objectives = locObjectives[locId] or {},
            hiddenObjCount = locHiddenObjCount[locId] or 0,
            isClosed = (evData and evData.closedLocations and evData.closedLocations[locId] == true) or false,
            isLocked = (boardInfo.lockedLocations and boardInfo.lockedLocations[locId] == true) or false,
        }
    end

    return results, combats, vpMap, negatedEvObjCards
end

-- ============================================================================
-- MODULE: scoring.lua
-- End-of-round (Cleanup / END phase) battlefield VP calculation, tie-splitting
-- (rounded up), uncontested solo rule (0 conflict VP), physical VP Track mover
-- (0..39 with anti-overlap micro-offsets), and 1-click Undo VP.
-- ============================================================================

FD = FD or {}

-- Seat index lookup (1..7) used for tiny anti-overlap offsets when multiple VP tokens share a cell
local SEAT_INDEX = {}
for idx, c in ipairs(FD.SEAT_ORDER) do
    SEAT_INDEX[c] = idx
end

-- Auto-bind an unbound VP token already sitting on the VP Track if unambiguous (great for solo/quick start)
function FD.autoBindVPTokensOnTrack(activePlayers)
    local missingColors = {}
    local boundGuids = {}
    for _, c in ipairs(FD.SEAT_ORDER) do
        local g = FD.state.players[c] and FD.state.players[c].vpTokenGuid
        if g and getObjectFromGUID(g) then
            boundGuids[g] = true
        end
        local pGuid = FD.state.players[c] and FD.state.players[c].pawnGuid
        if pGuid then
            boundGuids[pGuid] = true
        end
    end

    for _, c in ipairs(activePlayers) do
        local g = FD.state.players[c] and FD.state.players[c].vpTokenGuid
        if not (g and getObjectFromGUID(g)) then
            table.insert(missingColors, c)
        end
    end
    if #missingColors == 0 then return end

    local trackTokens = {}
    for _, obj in ipairs(getAllObjects()) do
        local guid = obj.getGUID()
        if not boundGuids[guid] and FD.isBindablePiece(obj) and obj.type ~= "Figurine" then
            local sc = obj.getScale()
            if sc and sc.x <= 0.85 and sc.z <= 0.85 and FD.isPosOnAnyVPTrack(obj.getPosition()) then
                table.insert(trackTokens, obj)
            end
        end
    end

    -- Unambiguous 1-to-1 match on the VP track
    if #missingColors == 1 and #trackTokens == 1 then
        FD.bindPlayerVPToken(missingColors[1], trackTokens[1], false)
    end
end

-- Compute target 3D world position across BOTH 0..39 main board and 40..79 second scoreboard (1ce40e),
-- adding a tiny radial offset if shared with other tokens
function FD.getVPTrackPosition(color, vpVal)
    local cell = math.max(0, math.min(79, math.floor(vpVal)))
    local basePt = FD.getVPCellWorldPos(cell)

    -- Count how many other seats currently have the same clamped VP cell (0..79)
    local sameCount = 0
    local myOrder = 0
    for _, c in ipairs(FD.SEAT_ORDER) do
        local ps = FD.state.players[c]
        if ps and ps.vpTokenGuid and getObjectFromGUID(ps.vpTokenGuid) then
            local otherCell = math.max(0, math.min(79, math.floor(ps.vpScore or 0)))
            if c == color then
                otherCell = cell
            end
            if otherCell == cell then
                sameCount = sameCount + 1
                if c == color then
                    myOrder = sameCount
                end
            end
        end
    end

    local dx, dz = 0, 0
    if sameCount > 1 and myOrder > 0 then
        local angle = ((myOrder - 1) / sameCount) * (2 * math.pi)
        local radius = 0.22 -- Well inside the circle, so tokens stay distinct and readable
        dx = math.cos(angle) * radius
        dz = math.sin(angle) * radius
    end

    local sIdx = SEAT_INDEX[color] or 1
    return {
        x = basePt.x + dx,
        y = (basePt.y or 1.18) + sIdx * 0.03,
        z = basePt.z + dz,
    }
end

-- Move a player's VP score & physical VP token to targetVal (>= 0)
function FD.setPlayerVP(color, targetVal)
    local ps = FD.state.players[color]
    if not ps then return 0, 0, false end

    local oldVal = FD.getPlayerVP(color)
    local newVal = math.max(0, math.floor(targetVal))
    ps.vpScore = newVal

    local movedToken = false
    if ps.vpTokenGuid then
        local token = getObjectFromGUID(ps.vpTokenGuid)
        if token then
            local dest = FD.getVPTrackPosition(color, newVal)
            token.setPositionSmooth(dest, false, true)
            movedToken = true
        end
    end

    -- Reposition any other tokens sharing the destination cell cleanly (across 0..79)
    local destCell = math.min(79, newVal)
    for _, otherC in ipairs(FD.SEAT_ORDER) do
        if otherC ~= color then
            local ops = FD.state.players[otherC]
            if ops and ops.vpTokenGuid and math.min(79, math.floor(ops.vpScore or 0)) == destCell then
                local oTok = getObjectFromGUID(ops.vpTokenGuid)
                if oTok then
                    oTok.setPositionSmooth(FD.getVPTrackPosition(otherC, ops.vpScore or 0), false, true)
                end
            end
        end
    end

    return oldVal, newVal, movedToken
end

function FD.addPlayerVP(color, delta)
    local cur = FD.getPlayerVP(color)
    return FD.setPlayerVP(color, cur + delta)
end

-- Calculate VP pool, conflict VP eligibility, objective VP, winners, and rounded-up shares for all locations
function FD.computeLocationScores(combats, activeEvent)
    local isClimax = (activeEvent and activeEvent.data and activeEvent.data.isClimax == true) or false
    local locScores = {}

    for _, locId in ipairs(FD.LOCATION_ORDER) do
        local cb = combats and combats[locId]
        local locCfg = FD.LOCATIONS[locId]
        if cb and locCfg then
            local members = cb.members or {}
            local numPlayers = #members

            if locCfg.hasCombat then
                -- Battlefields: Miyama (base 2), Shinto (base 3), MoonCell (base 3)
                local alwaysContested = false
                for _, ob in ipairs(cb.objectives or {}) do
                    if ob.alwaysContested then
                        alwaysContested = true
                        break
                    end
                end

                -- Key rule: All pawns anywhere in Miyama / Shinto / MoonCell (both non-terrain area AND +3/+1 terrain slots!)
                -- are in the SAME battlefield fight. A solo combatant (1 pawn total) gets 0 Conflict VP unless alwaysContested.
                local extraPawns = tonumber(cb.extraCombatants) or 0
                local totalCombatants = numPlayers + extraPawns
                local isContested = (totalCombatants >= 2) or (numPlayers == 1 and alwaysContested)
                local conflictVP = isContested and (locCfg.baseVP or 0) or 0

                local topPower = (#cb.ranked > 0) and cb.ranked[1].power or 0
                local objectiveVP = 0
                local objParts = {}
                for _, ob in ipairs(cb.objectives or {}) do
                    local v = tonumber(ob.vp) or 2
                    if ob.climaxExtraVP and isClimax then
                        v = v + ob.climaxExtraVP
                    end
                    if ob.vpMinusPer5Power then
                        v = math.max(0, v - math.floor(math.max(0, topPower) / 5))
                    end
                    objectiveVP = objectiveVP + v
                    table.insert(objParts, ob.name .. "+" .. v)
                end

                local totalPool = (numPlayers > 0) and (conflictVP + objectiveVP) or 0
                local winners = cb.winners or {}
                local eachGain = 0
                if totalPool > 0 and #winners > 0 then
                    -- Split rounded UP (向上取整) on ties!
                    eachGain = math.floor((totalPool + #winners - 1) / #winners)
                end

                locScores[locId] = {
                    locId = locId,
                    locName = locCfg.name,
                    isCombatLoc = true,
                    numPlayers = numPlayers,
                    extraCombatants = extraPawns,
                    totalCombatants = totalCombatants,
                    isContested = isContested,
                    conflictVP = conflictVP,
                    objectiveVP = objectiveVP,
                    objParts = objParts,
                    hiddenObjCount = cb.hiddenObjCount or 0,
                    totalPool = totalPool,
                    topPower = topPower,
                    winners = winners,
                    eachGain = eachGain,
                }
            elseif locId == "Recon" then
                -- Recon (侦察): non-combat location with 2 printed VP
                local totalPool = (numPlayers > 0) and (locCfg.baseVP or 2) or 0
                local eachGain = 0
                if totalPool > 0 and numPlayers > 0 then
                    eachGain = math.floor((totalPool + numPlayers - 1) / numPlayers)
                end
                locScores[locId] = {
                    locId = locId,
                    locName = locCfg.name,
                    isCombatLoc = false,
                    numPlayers = numPlayers,
                    isContested = false,
                    conflictVP = 0,
                    objectiveVP = 0,
                    objParts = {},
                    hiddenObjCount = 0,
                    totalPool = totalPool,
                    topPower = 0,
                    winners = members,
                    eachGain = eachGain,
                }
            end
        end
    end

    return locScores
end

-- Settle round VP across all locations and automatically move winners on the 0..39 VP Track!
function FD.settleRoundVP(isAuto, forceRescore)
    local curRound = FD.state.round or 1
    if isAuto and not forceRescore and FD.state.vpSettledRound == curRound then
        return false
    end

    -- Refresh powers & positions first
    FD.refreshAll(true)
    local activePlayers = FD.getActivePlayers()
    if #activePlayers == 0 then return false end

    FD.autoBindVPTokensOnTrack(activePlayers)

    local scan = FD.runtime.lastScan
    local locScores = FD.computeLocationScores(scan.combats, scan.event)

    -- Save Undo snapshot of all active players' VP before applying gains
    local snapshot = {}
    local gainByPlayer = {}
    local reasonByPlayer = {}
    for _, c in ipairs(activePlayers) do
        snapshot[c] = FD.getPlayerVP(c)
        gainByPlayer[c] = 0
        reasonByPlayer[c] = {}
    end

    local battleLines = {}
    local warnings = {}

    for _, locId in ipairs({ "Miyama", "Shinto", "MoonCell", "Recon" }) do
        local ls = locScores[locId]
        if ls and ls.numPlayers > 0 then
            if ls.isCombatLoc then
                local poolBreak = {}
                if ls.isContested then
                    table.insert(poolBreak, "交战+" .. ls.conflictVP)
                else
                    table.insert(poolBreak, "单人无交战+0")
                end
                for _, op in ipairs(ls.objParts) do
                    table.insert(poolBreak, op)
                end

                if ls.hiddenObjCount > 0 then
                    table.insert(warnings, "⚠ " .. ls.locName .. " 仍有 " .. ls.hiddenObjCount .. " 张暗置事件牌未翻开(未计入)，如需计入请翻开后点「撤回算分→结算战果」。")
                end

                local winTags = {}
                for _, w in ipairs(ls.winners) do
                    table.insert(winTags, FD.formatPlayerTag(w))
                    if ls.eachGain > 0 then
                        gainByPlayer[w] = (gainByPlayer[w] or 0) + ls.eachGain
                        table.insert(reasonByPlayer[w], ls.locName .. "+" .. ls.eachGain)
                    end
                    -- Friendly reminder if winner played Preparation / 远隔操作 (+2 VP on contested win)
                    local pInfo = scan.powers and scan.powers[w]
                    if pInfo and ls.isContested then
                        for _, card in ipairs(pInfo.cards or {}) do
                            if card.doublesTerrain then
                                table.insert(warnings, "提示：" .. FD.formatPlayerTag(w) .. " 战胜且控制了【" .. card.name .. "】，按卡面效果可额外 +2 战果。")
                            end
                        end
                    end
                end

                if ls.totalPool == 0 then
                    table.insert(battleLines, "  [" .. ls.locName .. "] (" .. table.concat(poolBreak, ", ") .. ") → 共 0 分")
                elseif #ls.winners == 1 then
                    table.insert(battleLines, "  [" .. ls.locName .. "] 共 " .. ls.totalPool .. " 分 (" .. table.concat(poolBreak, ", ") .. ") → 最高战力(" .. ls.topPower .. ") " .. winTags[1] .. " 独得 +" .. ls.eachGain .. " 分")
                else
                    table.insert(battleLines, "  [" .. ls.locName .. "] 共 " .. ls.totalPool .. " 分 (" .. table.concat(poolBreak, ", ") .. ") → 最高战力(" .. ls.topPower .. ") 平局(" .. table.concat(winTags, "/") .. ") 向上取整各 +" .. ls.eachGain .. " 分")
                end
            else
                -- Recon
                local winTags = {}
                for _, w in ipairs(ls.winners) do
                    table.insert(winTags, FD.formatPlayerTag(w))
                    if ls.eachGain > 0 then
                        gainByPlayer[w] = (gainByPlayer[w] or 0) + ls.eachGain
                        table.insert(reasonByPlayer[w], "侦察+" .. ls.eachGain)
                    end
                end
                if #ls.winners == 1 then
                    table.insert(battleLines, "  [侦察] " .. winTags[1] .. " 获得 +" .. ls.eachGain .. " 分")
                else
                    table.insert(battleLines, "  [侦察] 多人平分向上取整(" .. table.concat(winTags, "/") .. ") 各 +" .. ls.eachGain .. " 分")
                end
            end
        end
    end

    -- Apply VP changes & move physical tokens on the 0..39 VP Track
    local moveParts = {}
    local unboundWinners = {}
    for _, c in ipairs(activePlayers) do
        local g = gainByPlayer[c] or 0
        if g > 0 then
            local before, after, movedToken = FD.setPlayerVP(c, (snapshot[c] or 0) + g)
            local boardTag = (after >= 40 and (snapshot[c] or 0) < 40) and "[跃迁40-80计分板]" or ""
            table.insert(moveParts, FD.formatPlayerTag(c) .. " " .. before .. "→" .. after .. "(+" .. g .. ")" .. boardTag)
            if not movedToken then
                table.insert(unboundWinners, FD.formatPlayerTag(c))
            end
        end
    end

    FD.state.lastVPSnapshot = snapshot
    FD.state.vpSettledRound = curRound

    local header = (isAuto and "[结算阶段自动算分]" or "[手动结算战果]") .. " 第 " .. curRound .. " 轮战果结算："
    local out = { header }
    if #battleLines > 0 then
        for _, l in ipairs(battleLines) do table.insert(out, l) end
    else
        table.insert(out, "  当前各地点均无玩家得分。")
    end
    if #moveParts > 0 then
        table.insert(out, "  积分榜更新：" .. table.concat(moveParts, " | "))
    end
    if #unboundWinners > 0 then
        table.insert(out, "  [F6E05E]提示：" .. table.concat(unboundWinners, "、") .. " 尚未绑定实体战果标记（面板已记分，在「工具/设置」绑定战果标记后将自动跳至对应格）。[-]")
    end
    for _, w in ipairs(warnings) do
        table.insert(out, "  " .. w)
    end

    broadcastToAll(table.concat(out, "\n"), { 0.85, 0.72, 1.0 })
    FD.refreshAll(false)
    return true
end

-- 1-click Undo for the last VP settlement
function FD.undoLastVP()
    if not FD.state.lastVPSnapshot then
        broadcastToAll("[Fate系统] 没有可撤回的战果算分记录。", { 1, 0.8, 0.4 })
        return false
    end
    local parts = {}
    for color, oldVal in pairs(FD.state.lastVPSnapshot) do
        local _, after = FD.setPlayerVP(color, oldVal)
        table.insert(parts, FD.formatPlayerTag(color) .. "→" .. tostring(after))
    end
    FD.state.lastVPSnapshot = nil
    FD.state.vpSettledRound = 0
    broadcastToAll("[Fate系统] 已撤回上次战果结算，积分榜已回退：" .. table.concat(parts, " | "), { 1, 0.8, 0.4 })
    FD.refreshAll(false)
    return true
end

-- ============================================================================
-- MODULE: skills.lua
-- Skill & Noble Phantasm release validation: phase matching, NP-ban check,
-- Reality Marble Special-attack check, True Name Reveal check, Mana cost check.
-- ============================================================================

FD = FD or {}

-- Scan cards in a player's Skill Zone and Master Slot
function FD.scanPlayerSkillCards(color)
    local seat = FD.SEATS[color]
    if not seat then return {}, nil end

    local skills = {}
    local masterCard = nil
    local bestMasterDist = 2.0

    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Card" and not obj.is_face_down then
            local pos = obj.getPosition()
            if FD.inBox(pos, seat.skillBox) or (seat.extraSkillBox and FD.inBox(pos, seat.extraSkillBox)) then
                table.insert(skills, FD.parseCard(obj, color))
            else
                local dm = FD.dist2D(pos, seat.masterPos)
                if dm < bestMasterDist then
                    bestMasterDist = dm
                    masterCard = FD.parseCard(obj, color)
                end
            end
        end
    end

    return skills, masterCard
end

-- Check if player controls Matou Zouken (间桐脏砚) who bypasses Event NP bans
function FD.hasNPBanImmunity(masterCard, skillCards)
    local function checkText(card)
        if not card then return false end
        local d = card.desc or ""
        return (string.find(d, "局势牌无法阻止你使用", 1, true) ~= nil)
            or (string.find(card.name or "", "间桐脏砚", 1, true) ~= nil)
    end
    if checkText(masterCard) then return true end
    for _, c in ipairs(skillCards or {}) do
        if checkText(c) then return true end
    end
    return false
end

-- Validate all face-up Skills & Attacks for a single player against current phase/event/location
function FD.validatePlayerSkills(color, activeEvent, powerInfo)
    local phase = FD.getCurrentPhase()
    local phaseId = phase.id
    local evData = activeEvent and activeEvent.data or nil
    local skillCards, masterCard = FD.scanPlayerSkillCards(color)
    local attackCards = (powerInfo and powerInfo.cards) or {}
    local locId = (powerInfo and powerInfo.loc and powerInfo.loc.locId) or "NONE"
    local tnRevealed = powerInfo and powerInfo.tnRevealed
    local curMana = FD.getPlayerMana(color)
    local isInfMana = FD.state.players[color] and FD.state.players[color].infiniteMana
    local npImmune = FD.hasNPBanImmunity(masterCard, skillCards) or (powerInfo and powerInfo.hasAllowNP == true)

    local report = {
        color = color,
        masterName = masterCard and masterCard.name or nil,
        ready = {},    -- Usable in current phase with no blockers
        blocked = {},  -- Violates NP ban / Reality Marble / Mana / True Name
        other = {},    -- Active in other phases or passive
        warnings = {}, -- General seat-level rule warnings
    }

    -- Seat-level rule warnings
    if evData and evData.maxSkills and (locId == "Miyama" or locId == "Shinto") then
        table.insert(report.warnings, "片刻的安宁：本轮最多使用 " .. evData.maxSkills .. " 张技能")
    end

    -- Helper to evaluate a card
    local function evalCard(card, zoneTag)
        local reasons = {}
        local isBlocked = false

        -- 1. NP Ban check
        if card.isNP and evData and evData.npBanned and not npImmune then
            isBlocked = true
            table.insert(reasons, "本轮Event禁宝具")
        end

        -- 2. Reality Marble / 严阵以待 Special-attack ban check
        if zoneTag == "攻击" and powerInfo and powerInfo.hasBanSpecial and card.types.Special then
            isBlocked = true
            table.insert(reasons, "此战场禁特殊攻击")
        end

        -- 3. True Name Reveal check
        if card.needsTrueName and tnRevealed == false then
            isBlocked = true
            table.insert(reasons, "需先真名解放")
        end

        -- 4. Mana cost check
        if card.manaCost and card.manaCost > 0 and not isInfMana and curMana < card.manaCost then
            isBlocked = true
            table.insert(reasons, "魔力不足(" .. curMana .. "/" .. card.manaCost .. ")")
        end

        -- 5. Phase match check
        local hasAnyPhase = (card.phases.PREP or card.phases.DEPLOY or card.phases.ACTION or card.phases.COMBAT or card.phases.END)
        local matchesNow = card.phases[phaseId] == true

        local entry = {
            name = card.name,
            zone = zoneTag,
            isNP = card.isNP,
            manaCost = card.manaCost,
            reasons = reasons,
            matchesNow = matchesNow,
            isPassive = card.isPassive or card.isResidual,
        }

        if isBlocked then
            table.insert(report.blocked, entry)
        elseif matchesNow then
            table.insert(report.ready, entry)
        elseif hasAnyPhase or card.isPassive or card.isResidual then
            table.insert(report.other, entry)
        end
    end

    for _, card in ipairs(skillCards) do
        evalCard(card, "技能")
    end
    for _, card in ipairs(attackCards) do
        if not card.isBasic or (powerInfo and powerInfo.hasBanSpecial and card.types.Special) then
            evalCard(card, "攻击")
        end
    end
    if masterCard then
        evalCard(masterCard, "御主")
    end

    return report
end

function FD.validateAllSkills(activePlayers, activeEvent, powerResults)
    local all = {}
    for _, color in ipairs(activePlayers) do
        all[color] = FD.validatePlayerSkills(color, activeEvent, powerResults[color])
    end
    return all
end

-- ============================================================================
-- MODULE: effects.lua
-- Card activatable ability parser, passive modifier evaluator, deterministic
-- effect calculator, and non-destructive 3D card trigger button manager.
-- ============================================================================

FD = FD or {}

local CN_DIGIT_MAP = {
    ["一"] = 1, ["二"] = 2, ["两"] = 2, ["三"] = 3,
    ["四"] = 4, ["五"] = 5, ["六"] = 6, ["七"] = 7,
    ["八"] = 8, ["九"] = 9,
}

local function parseSmallNum(str, fallback)
    if not str or str == "" then return fallback or 1 end
    if str == "a" or str == "an" then return 1 end
    local n = tonumber(str)
    if n then return n end
    for k, v in pairs(CN_DIGIT_MAP) do
        if string.find(str, k, 1, true) then
            return v
        end
    end
    return fallback or 1
end

-- Determine which player seat and zone a card on the table currently belongs to
function FD.findCardOwnerAndZone(cardObj)
    if cardObj == nil then return nil, nil end
    local pos = cardObj.getPosition()
    if not pos then return nil, nil end
    local expLv = (FD.state and FD.state.attackExpandLevel) or 1

    for _, color in ipairs(FD.SEAT_ORDER) do
        local seat = FD.SEATS[color]
        local atkBox = FD.getSeatAttackBox(color, expLv)
        if atkBox and FD.inBox(pos, atkBox) then
            return color, "ATTACK"
        end
        if FD.inBox(pos, seat.matBox) then
            if FD.inBox(pos, seat.skillBox) or (seat.extraSkillBox and FD.inBox(pos, seat.extraSkillBox)) then
                return color, "SKILL"
            end
            if FD.dist2D(pos, seat.masterPos) <= 1.85 then
                return color, "MASTER"
            end
            if FD.dist2D(pos, seat.servantPos) <= 1.85 then
                return color, "SERVANT"
            end
        end
    end
    return nil, nil
end

-- Locate a player's face-down Draw Deck and Discard destination position
function FD.findPlayerDeckAndDiscard(color)
    local seat = FD.SEATS[color]
    if not seat or not seat.deckPosA or not seat.deckPosB then
        return nil, nil, nil
    end

    local drawDeck = nil
    local drawSlot = nil
    local discardObj = nil
    local bestDeckDist = 2.2
    local bestDiscDist = 2.2

    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Deck" or obj.type == "Card" then
            local p = obj.getPosition()
            local dA = FD.dist2D(p, seat.deckPosA)
            local dB = FD.dist2D(p, seat.deckPosB)
            local minD = math.min(dA, dB)
            if minD <= 2.2 then
                local slot = (dA <= dB) and "A" or "B"
                if obj.is_face_down then
                    if minD < bestDeckDist or (obj.type == "Deck" and (not drawDeck or drawDeck.type ~= "Deck")) then
                        bestDeckDist = minD
                        drawDeck = obj
                        drawSlot = slot
                    end
                else
                    if minD < bestDiscDist then
                        bestDiscDist = minD
                        discardObj = obj
                    end
                end
            end
        end
    end

    local discardPos = seat.deckPosB
    if discardObj then
        local dp = discardObj.getPosition()
        discardPos = { x = dp.x, y = dp.y + 0.35, z = dp.z }
    elseif drawSlot == "B" then
        discardPos = { x = seat.deckPosA.x, y = 1.35, z = seat.deckPosA.z }
    else
        discardPos = { x = seat.deckPosB.x, y = 1.35, z = seat.deckPosB.z }
    end

    return drawDeck, discardObj, discardPos
end

-- Count specific named cards in a player's face-up Discard pile (e.g. Round Avalon counting Luck/幸运)
function FD.countCardInDiscard(color, cnExact, enLower)
    local _, discardObj, _ = FD.findPlayerDeckAndDiscard(color)
    if not discardObj then return 0 end
    local cnt = 0
    if discardObj.type == "Card" then
        local nm = FD.trim(discardObj.getName() or "")
        if nm == cnExact or string.lower(nm) == enLower then
            cnt = 1
        end
    elseif discardObj.type == "Deck" then
        for _, item in ipairs(discardObj.getObjects() or {}) do
            local nm = FD.trim(item.name or "")
            if nm == cnExact or string.lower(nm) == enLower then
                cnt = cnt + 1
            end
        end
    end
    return cnt
end

-- Count face-up (unspent) Command Seals in a player's Command Spell box
function FD.countPlayerCommandSeals(color)
    local seat = FD.SEATS[color]
    if not seat or not seat.commandBox then return 0 end
    local cnt = 0
    for _, obj in ipairs(getAllObjects()) do
        if FD.inBox(obj.getPosition(), seat.commandBox) then
            if obj.type == "Card" and not obj.is_face_down then
                cnt = cnt + 1
            elseif obj.type == "Deck" and not obj.is_face_down then
                cnt = cnt + #(obj.getObjects() or {})
            end
        end
    end
    return cnt
end

-- Spend N face-up Command Seals by flipping them face-down in the player's Command Spell box
function FD.spendPlayerCommandSeals(color, count)
    local seat = FD.SEATS[color]
    if not seat or not seat.commandBox then return false end
    local available = {}
    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Card" and not obj.is_face_down and FD.inBox(obj.getPosition(), seat.commandBox) then
            table.insert(available, obj)
        end
    end
    if #available < count then
        return false
    end
    for i = 1, count do
        pcall(function() available[i].flip() end)
    end
    return true
end

-- Deal N cards from player's Draw Deck into their Hand Zone
function FD.drawCardsForPlayer(color, count)
    if not count or count <= 0 then return 0 end
    local deckObj, _, _ = FD.findPlayerDeckAndDiscard(color)
    if not deckObj then
        return 0
    end
    local dealt = 0
    if deckObj.type == "Deck" then
        local avail = #(deckObj.getObjects() or {})
        dealt = math.min(count, avail)
        if dealt > 0 then
            pcall(function() deckObj.deal(dealt, color) end)
        end
    elseif deckObj.type == "Card" then
        dealt = 1
        pcall(function() deckObj.deal(1, color) end)
    end
    return dealt
end

-- Flip Servant Portrait card at servantPos to reveal (true) or hide (false) True Name
function FD.setServantTrueName(color, reveal)
    local seat = FD.SEATS[color]
    if not seat then return false end
    local bestCard = nil
    local bestDist = 2.0
    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Card" then
            local d = FD.dist2D(obj.getPosition(), seat.servantPos)
            if d < bestDist then
                bestDist = d
                bestCard = obj
            end
        end
    end
    if not bestCard then return false end
    if reveal and bestCard.is_face_down then
        pcall(function() bestCard.flip() end)
        return true
    elseif (not reveal) and (not bestCard.is_face_down) then
        pcall(function() bestCard.flip() end)
        return true
    end
    return false
end

-- Smoothly move a player's bound pawn to a map location WITHOUT charging normal arrow movement mana
function FD.movePawnBySkill(color, destLocId)
    local ps = FD.state.players[color]
    local pawn = (ps and ps.pawnGuid) and getObjectFromGUID(ps.pawnGuid) or nil
    local locCfg = FD.LOCATIONS[destLocId]
    if not pawn or not locCfg or not locCfg.box then
        return false
    end

    local cx = (locCfg.box.xMin + locCfg.box.xMax) * 0.5
    local cz = (locCfg.box.zMin + locCfg.box.zMax) * 0.5
    if destLocId == "Miyama" or destLocId == "Shinto" then
        -- Place neatly in main battlefield area (left of terrain boxes so player chooses terrain manually if allowed)
        cx = 1.2
    elseif destLocId == "Workshop" then
        cx = -2.0
    end

    -- Offset slightly by seat index to avoid stacking pawns
    local idxOffset = 0
    for idx, c in ipairs(FD.SEAT_ORDER) do
        if c == color then idxOffset = (idx - 4) * 0.45 break end
    end

    pcall(function()
        pawn.setPositionSmooth({ x = cx + idxOffset, y = 1.45, z = cz }, false, true)
    end)

    -- Re-anchor Action-phase movement baseline to destLocId so skill movement isn't billed as arrow movement!
    if FD.getCurrentPhase().id == "ACTION" then
        FD.state.actionStartLoc[color] = destLocId
        FD.state.actionMoveManaSpent[color] = 0
        FD.state.lastLocByPlayer[color] = destLocId
    end
    return true
end

-- Check if a player is currently [败北] (Defeated) and NOT ignoring defeat
function FD.isPlayerDefeated(color)
    local curRound = (FD.state and FD.state.round) or 1
    if FD.state.defeatedRound[color] == curRound then
        if FD.state.ignoreDefeatRound[color] == curRound then
            return false
        end
        return true
    end
    return false
end

-- Compute card play mana cost discount from active Battlefield Objectives + Master/Skill passives
function FD.computeCardPlayCostDiscount(color, cardInfo, locId, activeEvent)
    local discount = 0

    -- 1. Battlefield Objective: 灵光一现 (-2 mana cost)
    if locId == "Miyama" or locId == "Shinto" or locId == "MoonCell" then
        local objs = FD.getLocationObjectives(locId)
        for _, ob in ipairs(objs) do
            if ob.rule == "attack_cost_minus2" or ob.name == "灵光一现" then
                discount = discount + 2
            end
        end
    end

    -- 2. Self card passives (e.g. 水神: 真名隐藏时消耗-1; 洗罪之潮: 禁宝具Event时消耗-6)
    local dSelf = cardInfo.desc or ""
    if string.find(dSelf, "真名处于隐藏状态", 1, true) and string.find(dSelf, "魔力消耗-1", 1, true) then
        local tnRev = FD.isTrueNameRevealed(color)
        if tnRev == false then discount = discount + 1 end
    end
    if activeEvent and activeEvent.data and activeEvent.data.npBanned then
        if string.find(dSelf, "阻止", 1, true) and string.find(dSelf, "减少 6", 1, true)
            or string.find(string.lower(dSelf), "prevents the use of noble phantasms, reduce this card's mana cost by 6", 1, true) then
            discount = discount + 6
        end
    end

    -- 3. Master & Skill Zone passive cost discounts (e.g. 黑桐鲜花: 基础特殊牌消耗-1; 巨王破军: 狂战士消耗-1)
    local skillCards, masterCard = FD.scanPlayerSkillCards(color)
    local sources = {}
    if masterCard then table.insert(sources, masterCard) end
    for _, sk in ipairs(skillCards) do table.insert(sources, sk) end

    for _, src in ipairs(sources) do
        local sd = src.desc or ""
        if cardInfo.isBasic and cardInfo.types.Special and string.find(sd, "基础特殊牌消耗减少", 1, true) then
            local n = tonumber(string.match(sd, "基础特殊牌消耗减少%s*(%d+)")) or 1
            discount = discount + n
        end
        if string.find(cardInfo.name or "", "狂战士", 1, true) or string.find(string.lower(cardInfo.name or ""), "berserker class", 1, true) then
            if string.find(sd, "[狂战士]打出时消耗减少", 1, true) then
                local n = tonumber(string.match(sd, "消耗减少%s*(%d+)")) or 1
                discount = discount + n
            elseif string.find(sd, "打出[狂战士]时", 1, true) and string.find(sd, "费用减少", 1, true)
                or string.find(string.lower(sd), "play [berserker class]", 1, true) then
                local n = tonumber(string.match(sd, "费用减少%s*(%d+)")) or 2
                discount = discount + n
            end
        end
    end

    return discount
end

-- ============================================================================
-- CLAUSE & ABILITY PARSER
-- ============================================================================

local function detectClausePhases(hdr)
    local phases = {}
    local tag = nil
    local hl = string.lower(hdr)

    if string.find(hdr, "准备阶段", 1, true) or string.find(hl, "prep", 1, true) then
        phases.PREP = true
        tag = "准备"
    end
    if string.find(hdr, "前哨阶段", 1, true) or string.find(hdr, "部署阶段", 1, true)
        or string.find(hl, "outpost", 1, true) or string.find(hl, "deploy", 1, true) then
        phases.DEPLOY = true
        tag = tag or "部署"
    end
    if string.find(hdr, "行动或战斗阶段", 1, true) or string.find(hl, "action or combat", 1, true) then
        phases.ACTION = true
        phases.COMBAT = true
        tag = "行/战"
    else
        if string.find(hdr, "行动阶段", 1, true) or hl == "action" or string.find(hl, "action", 1, true) then
            phases.ACTION = true
            tag = tag or "行动"
        end
        if string.find(hdr, "战斗阶段", 1, true) or hl == "combat" or string.find(hl, "combat", 1, true) then
            phases.COMBAT = true
            tag = tag or "战斗"
        end
    end
    if string.find(hdr, "打出时", 1, true) or string.find(hdr, "激活时", 1, true) or string.find(hl, "on play", 1, true) then
        phases.ACTION = true
        phases.COMBAT = true
        tag = "打出"
    end
    if string.find(hdr, "高潮阶段", 1, true) or string.find(hl, "climax", 1, true) then
        phases.PREP = true
        phases.DEPLOY = true
        phases.ACTION = true
        phases.COMBAT = true
        tag = "高潮"
    end
    if string.find(hdr, "结算阶段", 1, true) or string.find(hdr, "一轮结束", 1, true) or string.find(hdr, "回合结束", 1, true) then
        phases.END = true
        tag = "结算"
    end
    if not tag and (hdr == "命令" or hdr == "执行" or hdr == "激活") then
        phases.ACTION = true
        phases.COMBAT = true
        tag = hdr
    end

    if not tag then return nil, nil end
    return phases, tag
end

-- Compile a single (phaseTag, phases, hdr, body, fullCardDesc) into an executable Ability descriptor
local function compileAbilityClause(idx, phaseTag, phases, hdr, body, fullDesc)
    local bl = string.lower(body)
    local ops = {}
    local tags = {}

    -- Usage limits
    local maxPerGame = nil
    if string.find(fullDesc, "每局游戏限一次", 1, true) or string.find(fullDesc, "每局游戏一次", 1, true)
        or string.find(string.lower(fullDesc), "once per game", 1, true) then
        maxPerGame = 1
    elseif string.find(fullDesc, "每局游戏限三次", 1, true) or string.find(string.lower(fullDesc), "thrice per game", 1, true) then
        maxPerGame = 3
    end

    local maxPerRound = 1
    if string.find(body, "重复使用", 1, true) or string.find(body, "任意次数", 1, true) or string.find(bl, "any number of times", 1, true) then
        maxPerRound = 99
    end
    local rLim = string.match(body, "至多%s*(%d+)%s*次")
        or string.match(body, "最多%s*(%d+)%s*次")
        or string.match(body, "每轮可以使用此技能%s*(%d+)%s*次")
        or string.match(bl, "up to (%d+) times")
        or string.match(bl, "max (%d+) times per round")
    if rLim then
        maxPerRound = tonumber(rLim) or 1
    elseif string.find(body, "至多两次", 1, true) or string.find(body, "最多两次", 1, true) then
        maxPerRound = 2
    elseif string.find(body, "至多三次", 1, true) or string.find(body, "最多三次", 1, true) then
        maxPerRound = 3
    end

    -- === 1. COSTS ===
    local manaPay = string.match(body, "支付%s*(%d+)%s*点?%s*%[?魔力")
        or string.match(body, "消耗%s*(%d+)%s*点?%s*%[?魔力")
        or string.match(body, "花费%s*(%d+)%s*点?%s*%[?魔力")
        or string.match(bl, "pay%s+(%d+)%s+mana")
    if manaPay then
        local m = tonumber(manaPay) or 0
        if m > 0 then
            table.insert(ops, { kind = "pay_mana", amount = m })
            table.insert(tags, "-" .. m .. "魔")
        end
    elseif string.find(body, "支付%s*2X%s*点?%s*%[?魔力") or string.find(bl, "pay 2x mana", 1, true) then
        table.insert(ops, { kind = "pay_mana_x", mult = 2 })
        table.insert(tags, "-2X魔")
    elseif string.find(body, "支付%s*X%s*点?%s*%[?魔力") or string.find(bl, "pay x mana", 1, true) then
        table.insert(ops, { kind = "pay_mana_x", mult = 1 })
        table.insert(tags, "-X魔")
    end

    if string.find(body, "支付", 1, true) and string.find(body, "令咒", 1, true)
        or string.find(bl, "pay a command", 1, true) or string.find(bl, "pay 1 command", 1, true) then
        local csNum = tonumber(string.match(body, "支付%s*(%d+).-%[?令咒")) or 1
        table.insert(ops, { kind = "pay_cs", amount = csNum })
        table.insert(tags, "-" .. csNum .. "令咒")
    end

    -- Immediate discard / close self cost (exclude end-of-round close like "本轮结束时使此牌关闭")
    local endOfRoundClose = string.find(body, "结束时.-关闭") ~= nil or string.find(bl, "end of the round", 1, true) ~= nil
    if string.find(body, "^弃置此牌") or string.find(body, "^丢弃此牌") or string.find(body, "^将此牌移出游戏")
        or string.find(bl, "^discard this card") then
        table.insert(ops, { kind = "discard_self" })
        table.insert(tags, "弃此牌")
    elseif not endOfRoundClose and (string.find(body, "^关闭此牌") or string.find(bl, "^deactivate this card")) then
        table.insert(ops, { kind = "close_self" })
        table.insert(tags, "关此牌")
    end

    -- === 2. SPECIFIC ICONIC MECHANICS ===
    local handledSpecific = false

    -- 2a. Saber Class: 宝具绽放 (highest cost NP in fight -> +1 or +2 VP)
    if string.find(hdr, "宝具绽放", 1, true) or string.find(bl, "most expensive noble phantasm", 1, true) then
        table.insert(ops, { kind = "noble_radiance" })
        table.insert(tags, "宝具绽放")
        handledSpecific = true
    end

    -- 2b. Saber Class: 魔免 / 魔法免疫 (opponents' Magic attacks in fight set to 0 power)
    if string.find(hdr, "魔免", 1, true) or string.find(hdr, "魔法免疫", 1, true)
        or (string.find(body, "对手", 1, true) and (string.find(body, "魔术", 1, true) or string.find(body, "魔法", 1, true)) and string.find(body, "威力", 1, true) and string.find(body, "0", 1, true)) then
        table.insert(ops, { kind = "magic_immunity" })
        table.insert(tags, "对手魔术归0")
        handledSpecific = true
    end

    -- 2c. Assassin Class: 趁其不备 (3+ players in fight & 2nd place -> defeat top power opponents)
    if string.find(hdr, "趁其不备", 1, true) then
        table.insert(ops, { kind = "assassin_ambush" })
        table.insert(tags, "趁其不备")
        handledSpecific = true
    end

    -- 2d. Dice roll power (e.g. Rider Class 骑兵冲锋: roll 1d6, add result [or <=3] as power)
    if string.find(body, "六面骰", 1, true) or string.find(bl, "six sided dice", 1, true) or string.find(bl, "1d6", 1, true) then
        local cap3 = (string.find(body, "3或以下", 1, true) ~= nil) or (string.find(bl, "3 or less", 1, true) ~= nil)
        table.insert(ops, { kind = "roll_dice_power", maxValid = cap3 and 3 or 6 })
        table.insert(tags, cap3 and "骰≤3加力" or "掷骰+力")
        handledSpecific = true
    end

    -- 2f. Beowulf - Duel to Death (决斗荣光) Effect 1: "你战场上的玩家不会因[局势牌]或[事件牌]而改变威力"
    if (string.find(body, "不会因", 1, true) and (string.find(body, "局势牌", 1, true) or string.find(body, "事件牌", 1, true)) and string.find(body, "改变威力", 1, true))
        or string.find(bl, "can't have their power changed because of events or objectives", 1, true) then
        table.insert(ops, { kind = "nullify_ev_obj_power" })
        table.insert(tags, "禁局势事件")
        handledSpecific = true
    end

    -- 2g. Beowulf - Duel to Death (决斗荣光) Effect 2: "若你的威力未受到[局势牌]或[事件牌]影响，则获得+3点合计威力"
    if (string.find(body, "未受到", 1, true) and (string.find(body, "局势牌", 1, true) or string.find(body, "事件牌", 1, true)) and string.find(body, "威力", 1, true))
        or string.find(bl, "not effected by events or objectives", 1, true)
        or string.find(bl, "not affected by events or objectives", 1, true) then
        local bonusP = tonumber(string.match(body, "%+(%d+)")) or tonumber(string.match(bl, "%+(%d+)")) or 3
        table.insert(ops, { kind = "unaffected_ev_obj_power", amount = bonusP })
        table.insert(tags, "无影响+" .. bonusP .. "力")
        handledSpecific = true
    end

    -- 2h. Beowulf - Grendel Buster (源流斗争): "+2/+3 power per attack whose Event/Objective power change you negated"
    if (string.find(body, "正常会被改变合计威力", 1, true) and string.find(body, "抵消的攻击", 1, true))
        or string.find(bl, "negated", 1, true) and string.find(bl, "events or objectives", 1, true) then
        local perCard = tonumber(string.match(body, "获得%+(%d+)威力")) or tonumber(string.match(bl, "%+(%d+) power")) or 2
        table.insert(ops, { kind = "grendel_buster_power", perCard = perCard })
        table.insert(tags, "抵消×" .. perCard .. "加力")
        handledSpecific = true
    end
    -- 2e. Avenger Class active text: "战斗阶段：你的其他攻击获得+1威力" / "Your other attacks have +1 power"
    if not handledSpecific and ((string.find(body, "你的其他攻击", 1, true) and string.find(body, "+1", 1, true) and string.find(body, "威力", 1, true))
        or string.find(bl, "your other attacks have +1 power", 1, true)) then
        -- Note: Also handled passively in power.lua, so clicking confirms/announces without double-counting!
        table.insert(ops, { kind = "other_attacks_passive_note", bonus = 1 })
        table.insert(tags, "他攻+1(自动)")
        handledSpecific = true
    end

    -- === 3. GENERAL NUMERIC & BOARD EFFECTS ===
    if not handledSpecific then
        -- Terrain double / bonus
        if string.find(body, "翻倍你的地利", 1, true) or string.find(body, "使你的地利翻倍", 1, true)
            or string.find(body, "地利翻倍", 1, true) or string.find(bl, "double your terrain", 1, true) then
            table.insert(ops, { kind = "double_terrain" })
            table.insert(tags, "地利×2")
        end
        local permTerr = string.match(body, "永久获得%s*(%d+)%s*点?地利")
        if permTerr then
            table.insert(ops, { kind = "add_terrain", amount = tonumber(permTerr) or 1, permanent = true })
            table.insert(tags, "永地+" .. permTerr)
        elseif string.find(body, "永久获得X地利", 1, true) then
            table.insert(ops, { kind = "add_terrain_x", permanent = true })
            table.insert(tags, "永地+X")
        end

        -- Card Power Double / Halve / Permanent +1
        if string.find(body, "威力翻倍", 1, true) or string.find(body, "翻倍此牌的基础威力", 1, true)
            or string.find(body, "翻倍此牌的威力", 1, true)
            or (string.find(bl, "double", 1, true) and string.find(bl, "power", 1, true)) then
            table.insert(ops, { kind = "double_card_power" })
            table.insert(tags, "威力×2")
        elseif string.find(body, "基础威力减半", 1, true) then
            table.insert(ops, { kind = "halve_card_power" })
            table.insert(tags, "威力÷2")
        end

        if string.find(body, "魔力消耗和基础威力永久+1", 1, true) then
            table.insert(ops, { kind = "perm_cost_power_plus", cost = 1, power = 1 })
            table.insert(tags, "永费+1/力+1")
        end

        -- Self / Total Power +N or -N
        local selfPowPlus = string.match(body, "此牌.-获得%s*%+?(%d+)%s*点?威力")
            or string.match(body, "此牌拥有%s*%+?(%d+)%s*点?威力")
            or string.match(body, "令此牌的?威力%s*%+(%d+)")
            or string.match(bl, "add (%d+) power to this card")
            or string.match(bl, "this card gains %+?(%d+) power")
        if selfPowPlus then
            local p = tonumber(selfPowPlus) or 0
            if p > 0 then
                table.insert(ops, { kind = "add_card_power", amount = p })
                table.insert(tags, "此牌+" .. p .. "力")
            end
        else
            local totPowPlus = string.match(body, "获得%s*%+?(%d+)%s*点?合计威力")
                or string.match(body, "获得%s*%+(%d+)%s*点?威力")
                or string.match(bl, "gain %+?(%d+) total power")
                or string.match(bl, "gain %+(%d+) power")
            if totPowPlus then
                local p = tonumber(totPowPlus) or 0
                if p > 0 then
                    table.insert(ops, { kind = "add_total_power", amount = p })
                    table.insert(tags, "+" .. p .. "总力")
                end
            end
        end

        -- Opponent loses power
        local oppPowLoss = string.match(body, "对手.-失去%s*(%d+)%s*点?威力")
            or string.match(body, "对手.-攻击威力%s*%-(%d+)")
        if oppPowLoss then
            local p = tonumber(oppPowLoss) or 0
            if p > 0 then
                table.insert(ops, { kind = "opp_lose_power", amount = p })
                table.insert(tags, "敌-" .. p .. "力")
            end
        elseif string.find(body, "对手失去X点威力", 1, true) then
            table.insert(ops, { kind = "opp_lose_power_x" })
            table.insert(tags, "敌-X力")
        end

        -- Mana gain / steal / loss
        local stealM = string.match(body, "吸取%s*(%d+)%s*点?%s*%[?魔力")
            or string.match(body, "窃取%s*(%d+)%s*点?%s*%[?魔力")
            or string.match(body, "偷取%s*(%d+)%s*点?%s*%[?魔力")
            or string.match(bl, "steal (%d+) mana")
        if stealM then
            local m = tonumber(stealM) or 1
            table.insert(ops, { kind = "steal_mana", amount = m })
            table.insert(tags, "吸" .. m .. "魔")
        else
            local gainM = string.match(body, "获得%s*(%d+)%s*点%s*%[?魔力")
                or string.match(bl, "gain (%d+) mana")
            if gainM then
                local m = tonumber(gainM) or 0
                if m > 0 then
                    local needWorkshop = (phaseTag == "工坊")
                    table.insert(ops, { kind = "gain_mana", amount = m, requireWorkshop = needWorkshop })
                    table.insert(tags, "+" .. m .. "魔")
                end
            end
            local loseM = string.match(body, "失去%s*(%d+)%s*点%s*%[?魔力")
                or string.match(bl, "lose (%d+) mana")
            if loseM then
                local m = tonumber(loseM) or 0
                if m > 0 then
                    table.insert(ops, { kind = "lose_mana", amount = m })
                    table.insert(tags, "-" .. m .. "魔")
                end
            end
        end

        -- VP gain / steal / opponent loss / self loss
        local stealV = string.match(body, "吸取%s*(%d+)%s*点?%s*%[?战果")
            or string.match(body, "窃取%s*(%d+)%s*点?%s*%[?战果")
            or string.match(body, "偷取%s*(%d+)%s*点?%s*%[?战果")
            or string.match(bl, "steal (%d+) vp")
        if stealV then
            local v = tonumber(stealV) or 1
            table.insert(ops, { kind = "steal_vp", amount = v })
            table.insert(tags, "吸" .. v .. "分")
        else
            local gainV = string.match(body, "获得%s*(%d+)%s*点?%s*%[?战果")
                or string.match(bl, "gain (%d+) vp")
            if gainV then
                local v = tonumber(gainV) or 0
                if v > 0 then
                    local reqWin = (string.find(body, "若你战胜", 1, true) ~= nil)
                        or (string.find(body, "如果你战胜", 1, true) ~= nil)
                        or (string.find(body, "赢得一场战斗", 1, true) ~= nil)
                        or (string.find(bl, "if you win", 1, true) ~= nil)
                    local reqWs = (phaseTag == "工坊")
                    table.insert(ops, { kind = "gain_vp", amount = v, requireWin = reqWin, requireWorkshop = reqWs })
                    table.insert(tags, (reqWin and "胜+" or "+") .. v .. "分")
                end
            end

            local oppLoseV = string.match(body, "对手.-失去%s*(%d+)%s*点?%s*%[?战果")
                or string.match(body, "战胜你的所有玩家失去%s*(%d+)%s*点?%s*%[?战果")
            if oppLoseV then
                local v = tonumber(oppLoseV) or 1
                table.insert(ops, { kind = "opp_lose_vp", amount = v })
                table.insert(tags, "敌-" .. v .. "分")
            else
                local selfLoseV = string.match(body, "失去%s*(%d+)%s*点?%s*%[?战果")
                    or string.match(bl, "lose (%d+) vp")
                if selfLoseV then
                    local v = tonumber(selfLoseV) or 1
                    table.insert(ops, { kind = "lose_vp", amount = v })
                    table.insert(tags, "-" .. v .. "分")
                end
            end
        end

        -- Draw cards
        local drawNumStr = string.match(body, "摸%s*(%d+)%s*张牌")
            or string.match(body, "抽%s*(%d+)%s*张牌")
            or string.match(body, "抽取%s*(%d+)%s*张牌")
            or string.match(bl, "draw (%d+) card")
        local drawNum = nil
        if drawNumStr then
            drawNum = tonumber(drawNumStr)
        elseif string.find(body, "摸一张牌", 1, true) or string.find(body, "抽一张牌", 1, true)
            or string.find(bl, "draw a card", 1, true) then
            drawNum = 1
        elseif string.find(body, "摸两张牌", 1, true) or string.find(body, "抽两张牌", 1, true)
            or string.find(body, "摸二张牌", 1, true) then
            drawNum = 2
        elseif string.find(body, "摸三张牌", 1, true) or string.find(body, "抽三张牌", 1, true) then
            drawNum = 3
        end
        if drawNum and drawNum > 0 then
            table.insert(ops, { kind = "draw_cards", amount = drawNum })
            table.insert(tags, "摸" .. drawNum .. "牌")
        end

        -- Free play / extra attack expansion
        if string.find(body, "免费打出", 1, true) or string.find(bl, "without paying its cost", 1, true) then
            local freeCnt = tonumber(string.match(body, "免费打出%s*(%d+)")) or 1
            if string.find(body, "任意数量", 1, true) then freeCnt = 4 end
            table.insert(ops, { kind = "free_attack_voucher", count = freeCnt })
            table.insert(tags, "免魔出牌")
        end
        if string.find(body, "打出至多", 1, true) or string.find(body, "额外打出", 1, true)
            or string.find(body, "额外免费打出", 1, true) or string.find(bl, "additional attack", 1, true) then
            table.insert(ops, { kind = "expand_attack_zone" })
            if #tags == 0 then table.insert(tags, "扩攻击区") end
        end

        -- Defeat / Ignore Defeat
        if string.find(body, "无视[败北]", 1, true) or string.find(bl, "ignore the [defeat]", 1, true) then
            table.insert(ops, { kind = "ignore_defeat" })
            table.insert(tags, "免败北")
        elseif string.find(body, "[败北]", 1, true) or string.find(bl, "[defeat]", 1, true) then
            table.insert(ops, { kind = "defeat_opponent" })
            table.insert(tags, "令敌败北")
        end

        -- Pawn Movement
        if string.find(body, "顺着箭头移动", 1, true) then
            table.insert(ops, { kind = "move_arrow_free" })
            table.insert(tags, "顺箭头移")
        elseif string.find(body, "移动至[侦察]", 1, true) or string.find(body, "移动至 [侦察]", 1, true) then
            table.insert(ops, { kind = "move_to_loc", locId = "Recon" })
            table.insert(tags, "移至侦察")
        elseif string.find(body, "移动至除[魔术工坊]外", 1, true) then
            table.insert(ops, { kind = "move_non_workshop" })
            table.insert(tags, "追猎移动")
        elseif string.find(body, "移动到相邻地点", 1, true) or string.find(body, "移动至相邻地点", 1, true) then
            table.insert(ops, { kind = "move_adjacent" })
            table.insert(tags, "移相邻")
        elseif string.find(body, "重新部署至任意战场", 1, true) then
            table.insert(ops, { kind = "move_battlefield_cycle" })
            table.insert(tags, "部署战场")
        end

        -- True Name Reveal / Hide
        if string.find(body, "真名隐藏", 1, true) or string.find(body, "隐藏你的从者真名", 1, true) then
            table.insert(ops, { kind = "set_true_name", reveal = false })
            table.insert(tags, "真名隐藏")
        elseif string.find(body, "真名解放", 1, true) or string.find(bl, "reveal servant name", 1, true) then
            table.insert(ops, { kind = "set_true_name", reveal = true })
            table.insert(tags, "真名解放")
        end
    end

    -- Fallback log operation so even narrative/board-manipulation skills deduct costs, track limits, and broadcast cleanly!
    if #ops == 0 then
        table.insert(ops, { kind = "announce_only" })
    end

    local summaryTag = (#tags > 0) and table.concat(tags, "/") or "发动效果"
    summaryTag = FD.utf8Sub(summaryTag, 8)
    local baseLabel = phaseTag .. ":" .. summaryTag

    return {
        idx = idx,
        phaseTag = phaseTag,
        phases = phases,
        hdr = hdr,
        body = body,
        ops = ops,
        baseLabel = baseLabel,
        maxPerRound = maxPerRound,
        maxPerGame = maxPerGame,
    }
end

-- Parse up to 4 activatable abilities from a card's Description (cached by guid + desc length)
function FD.parseCardAbilities(cardObj, cardInfo)
    local desc = (cardInfo and cardInfo.desc) or FD.stripColorTags((cardObj and cardObj.getDescription and cardObj.getDescription()) or "")
    if not desc or desc == "" or desc == "基础攻击" or string.lower(desc) == "basic attack" then
        return {}
    end

    local guid = (cardInfo and cardInfo.guid) or (cardObj and cardObj.getGUID and cardObj.getGUID()) or ""
    local cacheKey = tostring(guid) .. ":" .. tostring(#desc) .. ":" .. tostring((cardInfo and cardInfo.name) or "")
    if FD.runtime.parsedAbilitiesCache[cacheKey] then
        return FD.runtime.parsedAbilitiesCache[cacheKey]
    end

    local abilities = {}
    local pendingChoicePhases = nil
    local pendingChoiceTag = nil

    for rawLine in string.gmatch(desc, "[^\r\n]+") do
        local line = FD.trim(rawLine)
        if line ~= "" and line ~= "基础攻击" and string.lower(line) ~= "basic attack" then
            -- Check numbered choice sub-options under a "选择一项：" header (e.g. "1. ..." / "2．...")
            local optNum, optBody = string.match(line, "^([1-4])%s*%.%s*(.+)$")
            if not optNum then
                optNum, optBody = string.match(line, "^([1-4])%s*．%s*(.+)$")
            end

            if optNum and optBody and pendingChoicePhases and #abilities < 4 then
                local ab = compileAbilityClause(#abilities + 1, "选" .. optNum, pendingChoicePhases, (pendingChoiceTag or "选项") .. optNum, optBody, desc)
                table.insert(abilities, ab)
            else
                -- Split "Header ： Body" or "Header : Body" or "行动阶段 - Body"
                local hdr, body = string.match(line, "^(.-)：%s*(.+)$")
                if not hdr then
                    hdr, body = string.match(line, "^([^:]-):%s*(.+)$")
                end
                if not hdr then
                    local hDash, bDash = string.match(line, "^(.-)%s*%-%s*(.+)$")
                    if hDash and detectClausePhases(hDash) then
                        hdr, body = hDash, bDash
                    end
                end

                if hdr and body and #hdr <= 64 then
                    hdr = FD.trim(hdr)
                    body = FD.trim(body)
                    local phases, phaseTag = detectClausePhases(hdr)

                    -- Also catch residual Workshop gain like "领域建造 - 残留：当你部署在[魔术工坊]时，获得1点魔力和2点战果。"
                    if not phases and (string.find(hdr, "残留", 1, true) or string.find(string.lower(hdr), "permanent", 1, true)) then
                        if (string.find(body, "魔术工坊", 1, true) or string.find(string.lower(body), "workshop", 1, true))
                            and (string.find(body, "获得", 1, true) or string.find(string.lower(body), "gain", 1, true)) then
                            phases = { DEPLOY = true, ACTION = true, END = true }
                            phaseTag = "工坊"
                        end
                    end

                    if phases and #abilities < 4 then
                        if string.find(body, "选择一项", 1, true)
                            or string.find(body, "选择以下效果之一", 1, true)
                            or string.find(body, "结算以下效果", 1, true) then
                            pendingChoicePhases = phases
                            pendingChoiceTag = phaseTag
                        else
                            pendingChoicePhases = nil
                            local ab = compileAbilityClause(#abilities + 1, phaseTag, phases, hdr, body, desc)
                            table.insert(abilities, ab)
                        end
                    end
                end
            end
        end
    end

    FD.runtime.parsedAbilitiesCache[cacheKey] = abilities
    return abilities
end

-- ============================================================================
-- EXECUTION ENGINE FOR CLICKED CARD ABILITIES
-- ============================================================================

local function getFightOpponents(color)
    local loc = FD.getPlayerLocation(color)
    local locId = loc and loc.locId or "NONE"
    local opps = {}
    if locId == "NONE" then return opps, locId end
    for _, c in ipairs(FD.getActivePlayers()) do
        if c ~= color then
            local ol = FD.getPlayerLocation(c)
            if ol and ol.locId == locId then
                table.insert(opps, c)
            end
        end
    end
    return opps, locId
end

function FD.executeCardAbility(cardObj, abilityIdx, clickerColor, altClick)
    if cardObj == nil then return end
    local ownerColor, zoneId = FD.findCardOwnerAndZone(cardObj)
    local actorColor = ownerColor or (FD.SEATS[clickerColor] and clickerColor) or nil
    if not actorColor then
        broadcastToAll("[技能触发] 请先将卡牌放置在对应玩家席位的技能区、攻击区或御主位上。", { 1, 0.75, 0.35 })
        return
    end

    local cardInfo = FD.parseCard(cardObj, actorColor)
    local abilities = FD.parseCardAbilities(cardObj, cardInfo)
    local ab = abilities[abilityIdx]
    if not ab then return end

    local guid = cardObj.getGUID()
    local curRound = FD.state.round or 1
    local useKey = tostring(guid) .. ":" .. tostring(abilityIdx)

    -- RIGHT-CLICK: Reset this card's round usage & round card power modifiers (Undo / Reset!)
    if altClick then
        FD.state.abilityUsesRound[useKey] = nil
        if FD.state.cardMods[guid] then
            FD.state.cardMods[guid].add = 0
            FD.state.cardMods[guid].mult = 1
            FD.state.cardMods[guid].set = nil
        end
        for _, op in ipairs(ab.ops) do
            if op.kind == "nullify_ev_obj_power" and FD.state.nullifyEvObjRound then
                FD.state.nullifyEvObjRound[actorColor] = nil
            end
        end
        broadcastToAll("[卡牌重置] " .. FD.formatPlayerTag(actorColor) .. " 已重置【" .. cardInfo.name .. " · " .. ab.baseLabel .. "】本轮发动次数与牌面状态。", { 0.95, 0.82, 0.45 })
        FD.refreshAll(true)
        return
    end

    -- === 1. PRE-FLIGHT VALIDATION CHECKS ===
    local evInfo = FD.detectCurrentEvent()
    local evData = evInfo and evInfo.data or nil
    local skillCards, masterCard = FD.scanPlayerSkillCards(actorColor)
    local loc = FD.getPlayerLocation(actorColor)
    local locId = (loc and loc.locId) or "NONE"

    -- Check NP Ban
    if cardInfo.isNP and evData and evData.npBanned then
        local allowHere = false
        if locId == "Miyama" or locId == "Shinto" or locId == "MoonCell" then
            for _, ob in ipairs(FD.getLocationObjectives(locId)) do
                if ob.rule == "allow_np_here" then allowHere = true break end
            end
        end
        if not allowHere and not FD.hasNPBanImmunity(masterCard, skillCards) then
            broadcastToAll("[宝具禁用拦截] " .. FD.formatPlayerTag(actorColor) .. " 无法发动【" .. cardInfo.name .. "】：本轮 Event【" .. evData.name .. "】禁止使用宝具！", { 1, 0.35, 0.35 })
            return
        end
    end

    -- Check True Name Requirement
    if cardInfo.needsTrueName then
        local tnRev = FD.isTrueNameRevealed(actorColor)
        if tnRev == false then
            broadcastToAll("[真名未解放] " .. FD.formatPlayerTag(actorColor) .. " 发动【" .. cardInfo.name .. "】前需要先将黄色从者区的从者牌翻面（真名解放）！", { 1, 0.45, 0.35 })
            return
        end
    end

    -- Check Once-Per-Game / Thrice-Per-Game limit
    local usedGame = FD.state.abilityUsesGame[useKey] or 0
    if ab.maxPerGame and usedGame >= ab.maxPerGame then
        broadcastToAll("[次数上限] 【" .. cardInfo.name .. "】本局游戏已达使用上限 (" .. usedGame .. "/" .. ab.maxPerGame .. ")！", { 1, 0.55, 0.35 })
        return
    end

    -- Check Per-Round limit
    local rRec = FD.state.abilityUsesRound[useKey]
    local usedRound = (rRec and rRec.round == curRound) and (rRec.count or 0) or 0
    if ab.maxPerRound and usedRound >= ab.maxPerRound then
        broadcastToAll("[本轮已发动] 【" .. cardInfo.name .. " · " .. ab.baseLabel .. "】本轮已使用 (" .. usedRound .. "/" .. ab.maxPerRound .. ")！（右键点击卡牌按钮可重置）", { 1, 0.72, 0.35 })
        return
    end

    -- Check Costs & Conditional Requirements BEFORE mutating anything!
    local ps = FD.state.players[actorColor]
    local isInfMana = ps and ps.infiniteMana
    local curMana = FD.getPlayerMana(actorColor)
    local xVal = cardInfo.xValue or (FD.state.cardXValues[guid] or 1)

    for _, op in ipairs(ab.ops) do
        if op.kind == "pay_mana" and not isInfMana and curMana < op.amount then
            broadcastToAll("[魔力不足] " .. FD.formatPlayerTag(actorColor) .. " 发动【" .. cardInfo.name .. "】需要 " .. op.amount .. " 点魔力，当前仅有 " .. curMana .. " 点！", { 1, 0.35, 0.35 })
            return
        elseif op.kind == "pay_mana_x" and not isInfMana and curMana < (op.mult * xVal) then
            broadcastToAll("[魔力不足] " .. FD.formatPlayerTag(actorColor) .. " 发动【" .. cardInfo.name .. "】(X=" .. xVal .. ") 需要 " .. (op.mult * xVal) .. " 点魔力，当前仅有 " .. curMana .. " 点！", { 1, 0.35, 0.35 })
            return
        elseif op.kind == "pay_cs" then
            local csAvail = FD.countPlayerCommandSeals(actorColor)
            if csAvail < op.amount then
                broadcastToAll("[令咒不足] " .. FD.formatPlayerTag(actorColor) .. " 发动【" .. cardInfo.name .. "】需要 " .. op.amount .. " 张正面朝上的令咒（令咒区当前仅有 " .. csAvail .. " 张）！", { 1, 0.35, 0.35 })
                return
            end
        elseif (op.kind == "gain_mana" or op.kind == "gain_vp") and op.requireWorkshop and locId ~= "Workshop" then
            broadcastToAll("[位置条件未满足] " .. FD.formatPlayerTag(actorColor) .. " 需要部署在【魔术工坊】才能触发【" .. cardInfo.name .. "】的领域回魔/加分！", { 1, 0.6, 0.35 })
            return
        elseif op.kind == "unaffected_ev_obj_power" then
            local pInfo = FD.runtime.lastScan and FD.runtime.lastScan.powers and FD.runtime.lastScan.powers[actorColor]
            if pInfo and pInfo.affectedByEvObj then
                broadcastToAll("[决斗荣光条件未满足] " .. FD.formatPlayerTag(actorColor) .. " 当前威力正受到局势牌/事件牌的影响，需先发动【突破】或处于无威力改动的战场才能获得 +" .. op.amount .. " 威力！", { 1, 0.55, 0.35 })
                return
            end
        elseif op.kind == "gain_vp" and op.requireWin then
            local combats = FD.runtime.lastScan and FD.runtime.lastScan.combats
            local locScores = FD.runtime.lastScan and FD.runtime.lastScan.locScores
            local cb = combats and combats[locId]
            local ls = locScores and locScores[locId]
            local isWinner = false
            if cb and cb.hasCombat and ls and ls.isContested then
                for _, w in ipairs(cb.winners or {}) do
                    if w == actorColor then isWinner = true break end
                end
            end
            if not isWinner then
                broadcastToAll("[胜负条件未满足] " .. FD.formatPlayerTag(actorColor) .. " 当前未在多人交战中取得领先/胜利，暂不能领取【" .. cardInfo.name .. "】的战胜战果！", { 1, 0.6, 0.35 })
                return
            end
        end
    end

    -- === 2. EXECUTE OPERATIONS ===
    local logs = {}
    local curPhase = FD.getCurrentPhase()
    if not ab.phases[curPhase.id] then
        table.insert(logs, "(跨阶段触发)")
    end

    local function ensureCardMod()
        local cm = FD.state.cardMods[guid]
        if not cm or cm.round ~= curRound then
            FD.state.cardMods[guid] = {
                round = curRound,
                add = 0,
                mult = 1,
                set = nil,
                permAdd = (cm and cm.permAdd) or 0,
                permCost = (cm and cm.permCost) or 0,
            }
        end
        return FD.state.cardMods[guid]
    end

    local opps, fightLocId = getFightOpponents(actorColor)

    for _, op in ipairs(ab.ops) do
        if op.kind == "pay_mana" then
            if isInfMana then
                table.insert(logs, "免扣" .. op.amount .. "魔(∞)")
            else
                local b, a = FD.addPlayerMana(actorColor, -op.amount)
                FD.state.lastManaSnapshot = { [actorColor] = b }
                FD.state.lastManaUndoMeta = { kind = "skill" }
                table.insert(logs, "魔力 " .. b .. "→" .. a .. "(-" .. op.amount .. ")")
            end

        elseif op.kind == "pay_mana_x" then
            local cost = op.mult * xVal
            if isInfMana then
                table.insert(logs, "免扣" .. cost .. "魔(X=" .. xVal .. ",∞)")
            else
                local b, a = FD.addPlayerMana(actorColor, -cost)
                FD.state.lastManaSnapshot = { [actorColor] = b }
                FD.state.lastManaUndoMeta = { kind = "skill" }
                table.insert(logs, "魔力 " .. b .. "→" .. a .. "(-" .. cost .. ",X=" .. xVal .. ")")
            end

        elseif op.kind == "pay_cs" then
            FD.spendPlayerCommandSeals(actorColor, op.amount)
            table.insert(logs, "消耗" .. op.amount .. "张令咒(已翻暗)")

        elseif op.kind == "discard_self" then
            local _, _, discPos = FD.findPlayerDeckAndDiscard(actorColor)
            if discPos then
                pcall(function() cardObj.setPositionSmooth(discPos, false, true) end)
                table.insert(logs, "此牌已移至弃牌区")
            end

        elseif op.kind == "close_self" then
            if not cardObj.is_face_down then
                pcall(function() cardObj.flip() end)
                table.insert(logs, "此牌已关闭(翻暗)")
            end

        elseif op.kind == "noble_radiance" then
            -- Check highest cost NP played in actorColor's fight
            local scanP = FD.runtime.lastScan and FD.runtime.lastScan.powers or {}
            local members = { actorColor }
            for _, oc in ipairs(opps) do table.insert(members, oc) end
            local bestNPCost = -1
            local myBestNPCost = -1
            for _, mc in ipairs(members) do
                local pi = scanP[mc]
                for _, c in ipairs((pi and pi.cards) or {}) do
                    if c.isNP then
                        local cst = c.playManaCost or c.manaCost or 0
                        if cst > bestNPCost then bestNPCost = cst end
                        if mc == actorColor and cst > myBestNPCost then myBestNPCost = cst end
                    end
                end
            end
            if myBestNPCost < 0 or myBestNPCost < bestNPCost then
                broadcastToAll("[宝具绽放未满足] " .. FD.formatPlayerTag(actorColor) .. " 本轮未在当前战场打出费用最高的宝具攻击！", { 1, 0.55, 0.35 })
                return
            end
            local gain = (myBestNPCost >= 4) and 2 or 1
            local b, a = FD.addPlayerVP(actorColor, gain)
            table.insert(logs, "最高费宝具(" .. myBestNPCost .. "魔) → 战果 " .. b .. "→" .. a .. "(+" .. gain .. ")")

        elseif op.kind == "magic_immunity" then
            FD.state.magicImmunityRound[actorColor] = curRound
            table.insert(logs, "魔法免疫生效：本轮同战场所有交战对手的【魔术】攻击威力归 0！")

        elseif op.kind == "nullify_ev_obj_power" then
            FD.state.nullifyEvObjRound[actorColor] = curRound
            table.insert(logs, "突破生效：本轮你所在战场的所有玩家均不会因【局势牌/Event】或【事件牌/Objective】而改变威力！")

        elseif op.kind == "unaffected_ev_obj_power" then
            ps.tempPowerMod = (ps.tempPowerMod or 0) + op.amount
            table.insert(logs, "未受局势/事件牌影响 → 合计威力 +" .. op.amount)

        elseif op.kind == "grendel_buster_power" then
            local negMap = (FD.runtime.lastScan and FD.runtime.lastScan.negatedEvObjCards) or {}
            local negCnt = (negMap[fightLocId] or 0)
            local addP = negCnt * (op.perCard or 2)
            if zoneId == "ATTACK" then
                local cm = ensureCardMod()
                cm.add = (cm.add or 0) + addP
                table.insert(logs, "共抵消 " .. negCnt .. " 张受影响攻击 → 此牌威力 +" .. addP)
            else
                ps.tempPowerMod = (ps.tempPowerMod or 0) + addP
                table.insert(logs, "共抵消 " .. negCnt .. " 张受影响攻击 → 合计威力 +" .. addP)
            end

        elseif op.kind == "assassin_ambush" then
            local combats = FD.runtime.lastScan and FD.runtime.lastScan.combats
            local cb = combats and combats[fightLocId]
            if not cb or #cb.ranked < 3 then
                broadcastToAll("[趁其不备未满足] 此战斗需要至少 3 名参与者（当前 " .. tostring(cb and #cb.ranked or 0) .. " 人）！", { 1, 0.55, 0.35 })
                return
            end
            local topP = cb.ranked[1].power
            local myP = (FD.runtime.lastScan.powers[actorColor] and FD.runtime.lastScan.powers[actorColor].total) or 0
            if myP >= topP then
                broadcastToAll("[趁其不备未满足] 你的战力(" .. myP .. ")必须低于当前最高战力(" .. topP .. ")！", { 1, 0.55, 0.35 })
                return
            end
            for _, r in ipairs(cb.ranked) do
                if r.power < topP and r.power > myP then
                    broadcastToAll("[趁其不备未满足] 存在战力介于最高者(" .. topP .. ")与你(" .. myP .. ")之间的对手(" .. r.power .. ")！", { 1, 0.55, 0.35 })
                    return
                end
            end
            local defNames = {}
            for _, r in ipairs(cb.ranked) do
                if r.power == topP and r.color ~= actorColor then
                    FD.state.defeatedRound[r.color] = curRound
                    table.insert(defNames, FD.formatPlayerTag(r.color))
                end
            end
            table.insert(logs, "趁其不备成功！令最高战力对手 " .. table.concat(defNames, "、") .. " 进入【败北】状态！")

        elseif op.kind == "roll_dice_power" then
            local roll = math.random(1, 6)
            if roll <= (op.maxValid or 6) then
                if zoneId == "ATTACK" then
                    local cm = ensureCardMod()
                    cm.add = (cm.add or 0) + roll
                    table.insert(logs, "🎲 掷出 " .. roll .. " 点 → 此牌威力 +" .. roll)
                else
                    ps.tempPowerMod = (ps.tempPowerMod or 0) + roll
                    table.insert(logs, "🎲 掷出 " .. roll .. " 点 → 总威力 +" .. roll)
                end
            else
                table.insert(logs, "🎲 掷出 " .. roll .. " 点 (>3，未加威力)")
            end

        elseif op.kind == "other_attacks_passive_note" then
            table.insert(logs, "已由系统自动为你的其他激活攻击各计算 +" .. op.bonus .. " 威力")

        elseif op.kind == "double_terrain" then
            FD.state.skillDoubleTerrainRound[actorColor] = curRound
            table.insert(logs, "本轮你的地利加成翻倍(×2)")

        elseif op.kind == "add_terrain" or op.kind == "add_terrain_x" then
            local addT = (op.kind == "add_terrain_x") and xVal or (op.amount or 1)
            local et = FD.state.extraTerrain[actorColor] or { round = curRound, bonus = 0, perm = 0 }
            if op.permanent then
                et.perm = (et.perm or 0) + addT
                table.insert(logs, "永久地利 +" .. addT .. "(累计+" .. et.perm .. ")")
            else
                if et.round ~= curRound then et.round = curRound; et.bonus = 0 end
                et.bonus = (et.bonus or 0) + addT
                table.insert(logs, "本轮地利 +" .. addT)
            end
            FD.state.extraTerrain[actorColor] = et

        elseif op.kind == "double_card_power" then
            if zoneId == "ATTACK" then
                local cm = ensureCardMod()
                cm.mult = (cm.mult or 1) * 2
                table.insert(logs, "此牌威力翻倍(×" .. cm.mult .. ")")
            else
                local curP = (FD.runtime.lastScan and FD.runtime.lastScan.powers[actorColor] and FD.runtime.lastScan.powers[actorColor].cardSum) or 0
                ps.tempPowerMod = (ps.tempPowerMod or 0) + curP
                table.insert(logs, "攻击威力翻倍(+" .. curP .. ")")
            end

        elseif op.kind == "halve_card_power" then
            local cm = ensureCardMod()
            local bp = cardInfo.basePower or 0
            cm.set = math.floor(bp / 2)
            table.insert(logs, "此牌基础威力减半(→" .. cm.set .. ")")

        elseif op.kind == "perm_cost_power_plus" then
            local cm = ensureCardMod()
            cm.permAdd = (cm.permAdd or 0) + (op.power or 1)
            cm.permCost = (cm.permCost or 0) + (op.cost or 1)
            table.insert(logs, "永久魔力消耗+" .. (op.cost or 1) .. " / 基础威力+" .. (op.power or 1))

        elseif op.kind == "add_card_power" then
            if zoneId == "ATTACK" then
                local cm = ensureCardMod()
                cm.add = (cm.add or 0) + op.amount
                table.insert(logs, "此牌威力 +" .. op.amount)
            else
                ps.tempPowerMod = (ps.tempPowerMod or 0) + op.amount
                table.insert(logs, "合计威力 +" .. op.amount)
            end

        elseif op.kind == "add_total_power" then
            ps.tempPowerMod = (ps.tempPowerMod or 0) + op.amount
            table.insert(logs, "合计威力 +" .. op.amount)

        elseif op.kind == "opp_lose_power" or op.kind == "opp_lose_power_x" then
            local loss = (op.kind == "opp_lose_power_x") and xVal or (op.amount or 0)
            if #opps > 0 and loss > 0 then
                for _, oc in ipairs(opps) do
                    FD.state.players[oc].tempPowerMod = (FD.state.players[oc].tempPowerMod or 0) - loss
                end
                table.insert(logs, "交战对手威力 -" .. loss)
            else
                table.insert(logs, "当前所在地无交战对手")
            end

        elseif op.kind == "gain_mana" then
            local b, a = FD.addPlayerMana(actorColor, op.amount)
            table.insert(logs, "魔力 " .. b .. "→" .. a .. "(+" .. op.amount .. ")")

        elseif op.kind == "lose_mana" then
            local b, a = FD.addPlayerMana(actorColor, -op.amount)
            table.insert(logs, "魔力 " .. b .. "→" .. a .. "(-" .. op.amount .. ")")

        elseif op.kind == "steal_mana" then
            if #opps > 0 then
                local target = opps[1]
                local ob = FD.getPlayerMana(target)
                local actual = math.min(op.amount, ob)
                FD.addPlayerMana(target, -actual)
                local mb, ma = FD.addPlayerMana(actorColor, actual)
                table.insert(logs, "从 " .. FD.formatPlayerTag(target) .. " 吸取 " .. actual .. " 魔力(" .. mb .. "→" .. ma .. ")")
            else
                table.insert(logs, "当前所在地无对手可吸取魔力")
            end

        elseif op.kind == "gain_vp" then
            local b, a = FD.addPlayerVP(actorColor, op.amount)
            table.insert(logs, "战果 " .. b .. "→" .. a .. "(+" .. op.amount .. ")")

        elseif op.kind == "lose_vp" then
            local b, a = FD.addPlayerVP(actorColor, -op.amount)
            table.insert(logs, "战果 " .. b .. "→" .. a .. "(-" .. op.amount .. ")")

        elseif op.kind == "opp_lose_vp" then
            if #opps > 0 then
                local parts = {}
                for _, oc in ipairs(opps) do
                    local b, a = FD.addPlayerVP(oc, -op.amount)
                    table.insert(parts, FD.formatPlayerTag(oc) .. " " .. b .. "→" .. a)
                end
                table.insert(logs, "对手失去战果: " .. table.concat(parts, ", "))
            else
                table.insert(logs, "当前所在地无对手")
            end

        elseif op.kind == "steal_vp" then
            if #opps > 0 then
                local target = opps[1]
                local ob = FD.getPlayerVP(target)
                local actual = math.min(op.amount, ob)
                FD.addPlayerVP(target, -actual)
                local mb, ma = FD.addPlayerVP(actorColor, actual)
                table.insert(logs, "从 " .. FD.formatPlayerTag(target) .. " 窃取 " .. actual .. " 战果(" .. mb .. "→" .. ma .. ")")
            else
                table.insert(logs, "当前所在地无对手可窃取战果")
            end

        elseif op.kind == "draw_cards" then
            local dealt = FD.drawCardsForPlayer(actorColor, op.amount)
            if dealt > 0 then
                table.insert(logs, "已从牌库自动摸 " .. dealt .. " 张牌")
            else
                table.insert(logs, "请从牌库摸 " .. op.amount .. " 张牌(未在牌库位检测到暗置牌堆)")
            end

        elseif op.kind == "free_attack_voucher" then
            local fv = FD.state.freeAttackVouchers[actorColor]
            local curCnt = (fv and fv.round == curRound) and (fv.count or 0) or 0
            FD.state.freeAttackVouchers[actorColor] = { round = curRound, count = curCnt + (op.count or 1) }
            table.insert(logs, "本轮接下来 " .. (op.count or 1) .. " 张攻击牌免除魔力消耗")

        elseif op.kind == "expand_attack_zone" then
            if (FD.state.attackExpandLevel or 1) < 2 then
                FD.state.attackExpandLevel = 2
                table.insert(logs, "已自动扩张攻击区至 4 格")
            end

        elseif op.kind == "ignore_defeat" then
            FD.state.ignoreDefeatRound[actorColor] = curRound
            table.insert(logs, "本轮你无视【败北】状态！")

        elseif op.kind == "defeat_opponent" then
            if #opps > 0 then
                local dTags = {}
                for _, oc in ipairs(opps) do
                    FD.state.defeatedRound[oc] = curRound
                    table.insert(dTags, FD.formatPlayerTag(oc))
                end
                table.insert(logs, "令交战对手 " .. table.concat(dTags, "、") .. " 进入【败北】状态！")
            else
                table.insert(logs, "已声明【败北】效果(当前所在地暂无交战对手)")
            end

        elseif op.kind == "move_arrow_free" then
            local nxt = (FD.LOCATIONS[locId] and FD.LOCATIONS[locId].nextArrow) or "Miyama"
            if FD.movePawnBySkill(actorColor, nxt) then
                table.insert(logs, "顺箭头免费移动至【" .. FD.LOCATIONS[nxt].name .. "】")
            else
                table.insert(logs, "顺箭头移动(请先绑定棋子)")
            end

        elseif op.kind == "move_to_loc" then
            if FD.movePawnBySkill(actorColor, op.locId) then
                table.insert(logs, "技能移动至【" .. FD.LOCATIONS[op.locId].name .. "】")
            end

        elseif op.kind == "move_non_workshop" then
            local order = { Miyama = "Shinto", Shinto = "Recon", Recon = "Miyama", Workshop = "Miyama", NONE = "Miyama" }
            local dest = order[locId] or "Miyama"
            if FD.movePawnBySkill(actorColor, dest) then
                table.insert(logs, "追猎移动至【" .. FD.LOCATIONS[dest].name .. "】(再点可切换目标)")
                ab.maxPerRound = math.max(ab.maxPerRound or 1, 3)
            end

        elseif op.kind == "move_adjacent" or op.kind == "move_battlefield_cycle" then
            local dest = (locId == "Miyama") and "Shinto" or "Miyama"
            if FD.movePawnBySkill(actorColor, dest) then
                table.insert(logs, "移动至【" .. FD.LOCATIONS[dest].name .. "】")
            end

        elseif op.kind == "set_true_name" then
            if FD.setServantTrueName(actorColor, op.reveal) then
                table.insert(logs, op.reveal and "从者牌已翻开【真名解放】！" or "从者牌已翻回【真名隐藏】！")
            else
                table.insert(logs, op.reveal and "【真名解放】" or "【真名隐藏】")
            end

        elseif op.kind == "announce_only" then
            table.insert(logs, FD.utf8Sub(ab.body, 42))
        end
    end

    -- Record usage count
    FD.state.abilityUsesRound[useKey] = { round = curRound, count = usedRound + 1 }
    if ab.maxPerGame then
        FD.state.abilityUsesGame[useKey] = usedGame + 1
    end

    local limitNote = ""
    if ab.maxPerGame then
        limitNote = " [本局 " .. (usedGame + 1) .. "/" .. ab.maxPerGame .. "]"
    elseif ab.maxPerRound and ab.maxPerRound < 50 then
        limitNote = " [本轮 " .. (usedRound + 1) .. "/" .. ab.maxPerRound .. "]"
    end

    broadcastToAll("⚡ " .. FD.formatPlayerTag(actorColor) .. " 发动【" .. cardInfo.name .. " · " .. ab.hdr .. "】" .. limitNote .. "\n   → " .. table.concat(logs, " | "), { 0.45, 0.92, 1.0 })
    FD.refreshAll(true)
end

function FD.adjustCardX(cardObj, delta, resetAuto)
    if cardObj == nil then return end
    local guid = cardObj.getGUID()
    local ownerColor, _ = FD.findCardOwnerAndZone(cardObj)
    local cardInfo = FD.parseCard(cardObj, ownerColor)

    if resetAuto then
        FD.state.cardXValues[guid] = nil
        local autoInfo = FD.parseCard(cardObj, ownerColor)
        broadcastToAll("[动态X重置] 【" .. cardInfo.name .. "】X 已恢复自动公式计算 (X = " .. tostring(autoInfo.xValue or 0) .. ")", { 0.7, 0.9, 1 })
    else
        local cur = cardInfo.xValue or 0
        local nxt = math.max(0, cur + delta)
        FD.state.cardXValues[guid] = nxt
        broadcastToAll("[动态X调整] 【" .. cardInfo.name .. "】X = " .. tostring(nxt), { 0.7, 0.9, 1 })
    end
    FD.refreshAll(true)
end

-- ============================================================================
-- 3D CARD TRIGGER BUTTON RENDERER (Non-destructive: preserves playMySound etc.)
-- ============================================================================

local function clearFDButtonsOnCard(cardObj)
    if cardObj == nil then return end
    local ok, btns = pcall(function() return cardObj.getButtons() end)
    if not ok or type(btns) ~= "table" then return end
    for i = #btns, 1, -1 do
        local b = btns[i]
        if b and b.click_function and string.sub(b.click_function, 1, 7) == "fd_act_" then
            pcall(function() cardObj.removeButton(b.index) end)
        end
    end
end

local function buildDesiredCardButtons(cardObj, ownerColor, zoneId, activeEvent)
    local cardInfo = FD.parseCard(cardObj, ownerColor)
    local abilities = FD.parseCardAbilities(cardObj, cardInfo)
    local showX = cardInfo.hasDynamicX == true

    if #abilities == 0 and not showX then
        return nil
    end

    local guid = cardObj.getGUID()
    local curRound = FD.state.round or 1
    local phaseId = FD.getCurrentPhase().id
    local curMana = FD.getPlayerMana(ownerColor)
    local isInf = FD.state.players[ownerColor] and FD.state.players[ownerColor].infiniteMana
    local evData = activeEvent and activeEvent.data or nil
    local tnRev = FD.isTrueNameRevealed(ownerColor)

    local desired = {}

    -- Optional top X adjuster strip: [-] [X=N] [+] at local z = -0.96
    if showX then
        local xv = cardInfo.xValue or 0
        local xTag = cardInfo.xIsManual and ("X=" .. xv .. "*") or ("X=" .. xv)
        table.insert(desired, {
            click_function = "fd_act_x_dec",
            label = "-X",
            tooltip = "左键: X - 1 | 右键: X - 5",
            position = { -0.64, 0.28, -0.96 },
            width = 460, height = 280, font_size = 150,
            color = { 0.28, 0.20, 0.22, 0.95 },
            font_color = { 1, 0.9, 0.9, 1 },
        })
        table.insert(desired, {
            click_function = "fd_act_x_info",
            label = xTag,
            tooltip = "当前动态 X = " .. xv .. "\n点击恢复自动公式计算",
            position = { 0, 0.28, -0.96 },
            width = 720, height = 280, font_size = 150,
            color = { 0.14, 0.26, 0.42, 0.95 },
            font_color = { 0.65, 0.92, 1, 1 },
        })
        table.insert(desired, {
            click_function = "fd_act_x_inc",
            label = "+X",
            tooltip = "左键: X + 1 | 右键: X + 5",
            position = { 0.64, 0.28, -0.96 },
            width = 460, height = 280, font_size = 150,
            color = { 0.16, 0.34, 0.24, 0.95 },
            font_color = { 0.85, 1, 0.9, 1 },
        })
    end

    -- Stack 1..4 ability trigger buttons neatly on lower artwork (z in [-0.60 .. +0.26])
    local nAb = #abilities
    local zCoords = {
        [1] = { 0.22 },
        [2] = { -0.18, 0.24 },
        [3] = { -0.56, -0.16, 0.24 },
        [4] = { -0.62, -0.32, -0.02, 0.28 },
    }
    local zList = zCoords[nAb] or zCoords[4]
    local btnH = (nAb >= 4) and 270 or 350
    local fontSz = (nAb >= 4) and 140 or 160

    for i, ab in ipairs(abilities) do
        local useKey = tostring(guid) .. ":" .. tostring(i)
        local rRec = FD.state.abilityUsesRound[useKey]
        local usedR = (rRec and rRec.round == curRound) and (rRec.count or 0) or 0
        local usedG = FD.state.abilityUsesGame[useKey] or 0

        local exhausted = (ab.maxPerGame and usedG >= ab.maxPerGame) or (ab.maxPerRound and usedR >= ab.maxPerRound)
        local blocked = false
        if cardInfo.isNP and evData and evData.npBanned then blocked = true end
        if cardInfo.needsTrueName and tnRev == false then blocked = true end
        for _, op in ipairs(ab.ops) do
            if op.kind == "pay_mana" and not isInf and curMana < op.amount then blocked = true end
            if op.kind == "pay_mana_x" and not isInf and curMana < (op.mult * (cardInfo.xValue or 0)) then blocked = true end
        end

        local suffix = ""
        if ab.maxPerGame then
            suffix = (usedG >= ab.maxPerGame) and " ✔" or (" " .. usedG .. "/" .. ab.maxPerGame)
        elseif ab.maxPerRound and ab.maxPerRound > 1 and ab.maxPerRound < 50 then
            suffix = " " .. usedR .. "/" .. ab.maxPerRound
        elseif usedR > 0 and ab.maxPerRound == 1 then
            suffix = " ✔"
        end

        local btnColor = { 0.16, 0.30, 0.46, 0.94 } -- Slate blue (usable, other phase)
        local txtColor = { 0.95, 0.98, 1.0, 1 }
        if exhausted then
            btnColor = { 0.22, 0.25, 0.28, 0.88 }
            txtColor = { 0.68, 0.74, 0.78, 1 }
        elseif blocked then
            btnColor = { 0.45, 0.14, 0.14, 0.94 }
            txtColor = { 1.0, 0.82, 0.82, 1 }
        elseif ab.phases[phaseId] then
            btnColor = { 0.11, 0.46, 0.28, 0.96 } -- Bright emerald green (matching current phase & ready!)
            txtColor = { 0.96, 1.0, 0.94, 1 }
        end

        local tip = "【" .. cardInfo.name .. "】" .. ab.hdr .. "\n" .. ab.body .. "\n(左键: 触发并自动计算 | 右键: 重置本轮状态)"
        table.insert(desired, {
            click_function = "fd_act_btn_" .. tostring(i),
            label = ab.baseLabel .. suffix,
            tooltip = tip,
            position = { 0, 0.28, zList[i] or 0.22 },
            width = 1860,
            height = btnH,
            font_size = fontSz,
            color = btnColor,
            font_color = txtColor,
        })
    end

    return desired
end

-- Sync 3D trigger buttons across all cards on the table (differential & flicker-free)
function FD.syncAllCardButtons(activeEvent)
    if not FD.state.autoCardButtons then
        for guid, _ in pairs(FD.runtime.managedCardGuids) do
            local obj = getObjectFromGUID(guid)
            if obj then clearFDButtonsOnCard(obj) end
        end
        FD.runtime.managedCardGuids = {}
        FD.runtime.cardBtnSigs = {}
        return
    end

    local seenActive = {}
    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Card" and not obj.is_face_down then
            local ownerColor, zoneId = FD.findCardOwnerAndZone(obj)
            if ownerColor and zoneId then
                local desired = buildDesiredCardButtons(obj, ownerColor, zoneId, activeEvent)
                if desired and #desired > 0 then
                    local guid = obj.getGUID()
                    seenActive[guid] = true

                    local sigParts = {}
                    for _, b in ipairs(desired) do
                        table.insert(sigParts, string.format("%s|%s|%.2f|%.2f", b.click_function, b.label, b.color[1], b.color[2]))
                    end
                    local sig = table.concat(sigParts, ";")

                    if FD.runtime.cardBtnSigs[guid] ~= sig then
                        clearFDButtonsOnCard(obj)
                        for _, b in ipairs(desired) do
                            pcall(function()
                                obj.createButton({
                                    click_function = b.click_function,
                                    function_owner = Global,
                                    label = b.label,
                                    tooltip = b.tooltip,
                                    position = b.position,
                                    rotation = { 0, 0, 0 },
                                    scale = { 0.5, 1, 0.5 },
                                    width = b.width,
                                    height = b.height,
                                    font_size = b.font_size,
                                    color = b.color,
                                    font_color = b.font_color,
                                })
                            end)
                        end
                        FD.runtime.cardBtnSigs[guid] = sig
                        FD.runtime.managedCardGuids[guid] = true
                    end
                end
            end
        end
    end

    -- Clean up buttons from any card that flipped face-down or left the active zones (e.g. moved to Discard or Hand)
    local toRemove = {}
    for guid, _ in pairs(FD.runtime.managedCardGuids) do
        if not seenActive[guid] then
            local obj = getObjectFromGUID(guid)
            if obj then
                clearFDButtonsOnCard(obj)
            end
            table.insert(toRemove, guid)
        end
    end
    for _, g in ipairs(toRemove) do
        FD.runtime.managedCardGuids[g] = nil
        FD.runtime.cardBtnSigs[g] = nil
    end
end

-- ============================================================================
-- STATIC GLOBAL CALLBACKS FOR 3D CARD BUTTONS
-- ============================================================================

function fd_act_btn_1(cardObj, player_color, alt_click)
    FD.executeCardAbility(cardObj, 1, player_color, alt_click)
end

function fd_act_btn_2(cardObj, player_color, alt_click)
    FD.executeCardAbility(cardObj, 2, player_color, alt_click)
end

function fd_act_btn_3(cardObj, player_color, alt_click)
    FD.executeCardAbility(cardObj, 3, player_color, alt_click)
end

function fd_act_btn_4(cardObj, player_color, alt_click)
    FD.executeCardAbility(cardObj, 4, player_color, alt_click)
end

function fd_act_x_dec(cardObj, player_color, alt_click)
    FD.adjustCardX(cardObj, alt_click and -5 or -1, false)
end

function fd_act_x_inc(cardObj, player_color, alt_click)
    FD.adjustCardX(cardObj, alt_click and 5 or 1, false)
end

function fd_act_x_info(cardObj, player_color, alt_click)
    FD.adjustCardX(cardObj, 0, true)
end

-- ============================================================================
-- MODULE: ui.lua
-- XmlUI synchronization and UI click callback handlers.
-- ============================================================================

FD = FD or {}

function FD.updateUI()
    local phase = FD.getCurrentPhase()
    local scan = FD.runtime.lastScan
    local activePlayers = FD.getActivePlayers()

    -- Header & Collapse state
    UI.setAttribute("fd_round_txt", "text", "第 " .. tostring(FD.state.round) .. " 轮")
    UI.setAttribute("fd_phase_txt", "text", phase.name .. " (" .. phase.en .. ")")
    UI.setAttribute("fd_phase_txt", "color", phase.color)

    if FD.state.uiExpanded then
        UI.setAttribute("fd_root", "height", "580")
        UI.setAttribute("fd_body", "active", "true")
        UI.setAttribute("fd_btn_toggle", "text", "收起")
    else
        UI.setAttribute("fd_root", "height", "84")
        UI.setAttribute("fd_body", "active", "false")
        UI.setAttribute("fd_btn_toggle", "text", "展开")
        return
    end

    -- Event Banner
    local evInfo = scan.event
    if evInfo and evInfo.data then
        local ev = evInfo.data
        local prefix = ev.isClimax and "【高潮】" or "当前Event："
        local banTag = ev.npBanned and " [禁宝具]" or ""
        UI.setAttribute("fd_event_name", "text", prefix .. ev.name .. banTag)
        UI.setAttribute("fd_event_name", "color", ev.npBanned and "#FC8181" or (ev.isClimax and "#D6BCFA" or "#FBD38D"))
        UI.setAttribute("fd_event_mana", "text", "魔力 +" .. tostring(ev.mana or 0))
        UI.setAttribute("fd_event_mana", "color", (ev.mana or 0) > 0 and "#68D391" or "#A0AEC0")
        UI.setAttribute("fd_event_desc", "text", ev.summary or "")
    else
        UI.setAttribute("fd_event_name", "text", "当前Event：未检测到正面Event牌")
        UI.setAttribute("fd_event_name", "color", "#A0AEC0")
        UI.setAttribute("fd_event_mana", "text", "魔力 -")
        UI.setAttribute("fd_event_mana", "color", "#A0AEC0")
        UI.setAttribute("fd_event_desc", "text", phase.hint or "翻开本轮Event牌放到事件槽后自动读取")
    end

    -- Toggle button labels
    local expMode = FD.ATTACK_EXPAND_MODES[FD.state.attackExpandLevel or 1] or FD.ATTACK_EXPAND_MODES[1]
    UI.setAttribute("fd_btn_auto_mana", "text", FD.state.autoMana and "自动回魔:开" or "自动回魔:关")
    UI.setAttribute("fd_btn_auto_mana", "color", FD.state.autoMana and "#2B6CB0" or "#4A5568")
    UI.setAttribute("fd_btn_expand_atk", "text", "攻击区:" .. expMode.name)
    UI.setAttribute("fd_btn_expand_atk", "color", (expMode.level > 1) and "#B7791F" or "#2D3748")
    UI.setAttribute("fd_btn_show_zones", "text", FD.state.showAttackZones and "显示攻击区框:开" or "显示攻击区框:关")
    UI.setAttribute("fd_btn_show_zones", "color", FD.state.showAttackZones and "#2B6CB0" or "#4A5568")
    UI.setAttribute("fd_btn_auto_ws", "text", FD.state.autoWorkshopMana and "工坊自动加蓝:开" or "工坊自动加蓝:关")
    UI.setAttribute("fd_btn_auto_ws", "color", FD.state.autoWorkshopMana and "#2C7A7B" or "#4A5568")
    UI.setAttribute("fd_btn_auto_move_mana", "text", FD.state.autoMoveMana and "行动移动扣蓝:开" or "行动移动扣蓝:关")
    UI.setAttribute("fd_btn_auto_move_mana", "color", FD.state.autoMoveMana and "#B7791F" or "#4A5568")
    UI.setAttribute("fd_btn_auto_atk_mana", "text", FD.state.autoAttackMana and "出牌自动扣蓝:开" or "出牌自动扣蓝:关")
    UI.setAttribute("fd_btn_auto_atk_mana", "color", FD.state.autoAttackMana and "#C05621" or "#4A5568")
    UI.setAttribute("fd_btn_auto_vp", "text", FD.state.autoScoreVP and "结算自动算分:开" or "结算自动算分:关")
    UI.setAttribute("fd_btn_auto_vp", "color", FD.state.autoScoreVP and "#805AD5" or "#4A5568")
    UI.setAttribute("fd_btn_card_btns", "text", FD.state.autoCardButtons and "卡牌3D按钮:开" or "卡牌3D按钮:关")
    UI.setAttribute("fd_btn_card_btns", "color", FD.state.autoCardButtons and "#2F855A" or "#4A5568")
    UI.setAttribute("fd_btn_show_all", "text", FD.state.showAllSeats and "显示模式:全7席" or "显示模式:仅活跃")
    UI.setAttribute("fd_btn_auto_power", "text", FD.state.autoPower and "同步Power计数器:开" or "同步Power计数器:关")
    UI.setAttribute("fd_btn_auto_power", "color", FD.state.autoPower and "#2F855A" or "#4A5568")

    -- Tabs visibility
    local tab = FD.state.activeTab or "overview"
    local tabs = { "overview", "combat", "skills", "settings" }
    for _, t in ipairs(tabs) do
        UI.setAttribute("fd_panel_" .. t, "active", (t == tab) and "true" or "false")
        UI.setAttribute("fd_tab_" .. t, "color", (t == tab) and "#3182CE" or "#2D3748")
    end

    -- Build active set for Overview rows
    local activeMap = {}
    for _, c in ipairs(activePlayers) do activeMap[c] = true end

    for _, color in ipairs(FD.SEAT_ORDER) do
        local isAct = activeMap[color] == true
        UI.setAttribute("fd_row_" .. color, "active", isAct and "true" or "false")
        if isAct then
            local seat = FD.SEATS[color]
            local ps = FD.state.players[color]
            local pInfo = scan.powers[color]
            local loc = scan.locations[color] or { locName = "未部署", slotLabel = "" }
            local mana = FD.getPlayerMana(color)

            local shortName = seat.label
            if Player[color] and Player[color].seated and Player[color].steam_name and Player[color].steam_name ~= "" then
                local sn = FD.utf8Sub(Player[color].steam_name, 4)
                shortName = seat.label .. "." .. sn
            end

            local locText = loc.locName
            if loc.slotLabel and loc.slotLabel ~= "" then
                locText = locText .. "(" .. loc.slotLabel .. ")"
            end
            local lsHere = scan.locScores and loc.locId and scan.locScores[loc.locId]
            if lsHere and lsHere.isCombatLoc and lsHere.isContested then
                locText = locText .. "⚔"
            end

            local manaText = ps.infiniteMana and "∞" or tostring(mana)
            local vpText = (pInfo and pInfo.vp ~= nil) and tostring(pInfo.vp) or "-"
            local tnText = "-"
            if pInfo then
                if pInfo.tnRevealed == true then tnText = "解放"
                elseif pInfo.tnRevealed == false then tnText = "隐藏" end
            end

            local powText = "0"
            if pInfo then
                powText = tostring(pInfo.total)
                if pInfo.isDefeated then
                    powText = powText .. "[败]"
                end
                local detail = {}
                if pInfo.eventBonus ~= 0 then
                    table.insert(detail, "局" .. (pInfo.eventBonus > 0 and "+" or "") .. tostring(pInfo.eventBonus))
                end
                if pInfo.objBonus ~= 0 then
                    table.insert(detail, "事" .. (pInfo.objBonus > 0 and "+" or "") .. tostring(pInfo.objBonus))
                end
                if pInfo.terrainBonus ~= 0 then
                    table.insert(detail, "地+" .. tostring(pInfo.terrainBonus))
                end
                if pInfo.tempMod ~= 0 then
                    table.insert(detail, "修" .. (pInfo.tempMod > 0 and "+" or "") .. tostring(pInfo.tempMod))
                end
                if pInfo.unknownCardCount > 0 then
                    table.insert(detail, "?" .. pInfo.unknownCardCount .. "卡")
                end
                if pInfo.hiddenCount > 0 then
                    table.insert(detail, "暗" .. pInfo.hiddenCount)
                end
                if #detail > 0 then
                    powText = powText .. " (" .. table.concat(detail, " ") .. ")"
                end
            end

            UI.setAttribute("fd_ov_name_" .. color, "text", shortName)
            UI.setAttribute("fd_ov_loc_" .. color, "text", locText)
            UI.setAttribute("fd_ov_mana_" .. color, "text", manaText)
            UI.setAttribute("fd_ov_vp_" .. color, "text", vpText)
            UI.setAttribute("fd_ov_tn_" .. color, "text", tnText)
            UI.setAttribute("fd_ov_pow_" .. color, "text", powText)
        end
    end

    -- Tab 2: Combat & Locations Summary
    if tab == "combat" then
        local lines = {}
        if scan.alerts and #scan.alerts > 0 then
            table.insert(lines, "【规则警告】")
            for _, a in ipairs(scan.alerts) do
                table.insert(lines, "⚠ " .. FD.stripColorTags(a))
            end
            table.insert(lines, "")
        end

        for _, locId in ipairs(FD.LOCATION_ORDER) do
            local cb = scan.combats[locId]
            local ls = scan.locScores and scan.locScores[locId] or nil
            if cb then
                local status = ""
                if ls and ls.isCombatLoc and ls.isContested then status = status .. " [⚔交战中]" end
                if cb.isClosed then status = status .. " [已关闭]" end
                if cb.isLocked then status = status .. " [禁移动/禁特殊]" end
                local extraNote = ((cb.extraCombatants or 0) > 0) and ("+" .. cb.extraCombatants .. "未绑棋/NPC") or ""
                local poolStr = ""
                if ls and (ls.numPlayers > 0 or (cb.extraCombatants or 0) > 0) then
                    if ls.isCombatLoc then
                        local cTag = ls.isContested and ("交战" .. ls.conflictVP) or "单人无交战0"
                        poolStr = "  [池:" .. ls.totalPool .. "分=" .. cTag .. "+事件" .. ls.objectiveVP .. "]"
                    else
                        poolStr = "  [侦察池:" .. ls.totalPool .. "分]"
                    end
                end
                table.insert(lines, "■ " .. cb.locName .. status .. " (" .. #cb.members .. "人" .. extraNote .. ")" .. poolStr)

                -- Active objectives at this battlefield
                if #cb.objectives > 0 or cb.hiddenObjCount > 0 then
                    local obNames = {}
                    for _, ob in ipairs(cb.objectives) do
                        table.insert(obNames, ob.name .. "(" .. ob.summary .. ")")
                    end
                    if cb.hiddenObjCount > 0 then
                        table.insert(obNames, "暗置事件×" .. cb.hiddenObjCount)
                    end
                    table.insert(lines, "   事件: " .. table.concat(obNames, "；"))
                end

                -- Players ranked
                if #cb.ranked == 0 then
                    table.insert(lines, "   无人部署")
                else
                    local pParts = {}
                    for idx, r in ipairs(cb.ranked) do
                        local pInfo = scan.powers[r.color]
                        local crown = (cb.hasCombat and #cb.ranked >= 1 and idx == 1) and "★" or ""
                        if cb.hasCombat and #cb.winners > 1 then
                            for _, w in ipairs(cb.winners) do
                                if w == r.color then crown = "⚖" end
                            end
                        end
                        local tag = FD.SEATS[r.color].label .. ":" .. tostring(r.power)
                        if r.isDefeated then
                            crown = "✖"
                            tag = tag .. "[败北]"
                        end
                        if pInfo then
                            local bd = {}
                            if pInfo.cardSum ~= 0 then table.insert(bd, "牌" .. pInfo.cardSum) end
                            if pInfo.eventBonus ~= 0 then table.insert(bd, "局" .. (pInfo.eventBonus > 0 and "+" or "") .. pInfo.eventBonus) end
                            if pInfo.objBonus ~= 0 then table.insert(bd, "事" .. (pInfo.objBonus > 0 and "+" or "") .. pInfo.objBonus) end
                            if pInfo.terrainBonus > 0 then table.insert(bd, "地+" .. pInfo.terrainBonus) end
                            if pInfo.tempMod ~= 0 then table.insert(bd, "修" .. (pInfo.tempMod > 0 and "+" or "") .. pInfo.tempMod) end
                            if #bd > 0 then
                                tag = tag .. "(" .. table.concat(bd, " ") .. ")"
                            end
                        end
                        table.insert(pParts, crown .. tag)
                    end
                    table.insert(lines, "   参战: " .. table.concat(pParts, " | "))
                end
            end
        end
        UI.setAttribute("fd_combat_text", "text", table.concat(lines, "\n"))
    end

    -- Tab 3: Skill & NP Validation Summary
    if tab == "skills" then
        local lines = {}
        table.insert(lines, "当前阶段：【" .. phase.name .. "】  " .. ((evInfo and evInfo.data and evInfo.data.npBanned) and "⚠ 本轮禁止宝具" or "宝具可用"))
        table.insert(lines, "")

        local anyDetail = false
        for _, color in ipairs(activePlayers) do
            local rep = scan.skills[color]
            if rep then
                local seatLabel = FD.SEATS[color].label
                local sub = {}
                for _, w in ipairs(rep.warnings) do
                    table.insert(sub, "⚠ " .. w)
                end
                for _, blk in ipairs(rep.blocked) do
                    table.insert(sub, "✖ [" .. blk.zone .. "]" .. blk.name .. " → " .. table.concat(blk.reasons, ", "))
                end
                if #rep.ready > 0 then
                    local rNames = {}
                    for _, r in ipairs(rep.ready) do
                        local costStr = (r.manaCost and r.manaCost > 0) and ("(" .. r.manaCost .. "魔)") or ""
                        table.insert(rNames, r.name .. costStr)
                    end
                    table.insert(sub, "✔ 当前阶段可发动: " .. table.concat(rNames, "、"))
                end
                if #sub > 0 then
                    anyDetail = true
                    table.insert(lines, "■ " .. seatLabel .. "(" .. color .. ")")
                    for _, s in ipairs(sub) do
                        table.insert(lines, "   " .. s)
                    end
                end
            end
        end

        if not anyDetail then
            table.insert(lines, "暂无异常拦截或阶段触发提示。\n将从者技能牌/御主牌正面放置于技能区，系统会自动解析阶段与费用。")
        end

        UI.setAttribute("fd_skills_text", "text", table.concat(lines, "\n"))
    end
end

-- Broadcast rich colorized combat report to all players
function FD.broadcastCombatSummary()
    FD.refreshAll(true)
    local scan = FD.runtime.lastScan
    local phase = FD.getCurrentPhase()
    local lines = {}
    table.insert(lines, "======== Fate/Domination 第 " .. FD.state.round .. " 轮 · " .. phase.name .. " ========")
    if scan.event and scan.event.data then
        table.insert(lines, "Event：【" .. scan.event.data.name .. "】 " .. (scan.event.data.summary or ""))
    end

    for _, locId in ipairs(FD.LOCATION_ORDER) do
        local cb = scan.combats[locId]
        if cb and #cb.members > 0 then
            local pParts = {}
            for _, r in ipairs(cb.ranked) do
                local pInfo = scan.powers[r.color]
                local extra = ""
                if pInfo then
                    local b = {}
                    if pInfo.cardSum ~= 0 then table.insert(b, "牌" .. pInfo.cardSum) end
                    if pInfo.eventBonus ~= 0 then table.insert(b, "局" .. pInfo.eventBonus) end
                    if pInfo.objBonus ~= 0 then table.insert(b, "事" .. pInfo.objBonus) end
                    if pInfo.terrainBonus ~= 0 then table.insert(b, "地" .. pInfo.terrainBonus) end
                    if pInfo.tempMod ~= 0 then table.insert(b, "修" .. pInfo.tempMod) end
                    if #b > 0 then extra = "(" .. table.concat(b, "+") .. ")" end
                end
                table.insert(pParts, FD.formatPlayerTag(r.color) .. "=" .. r.power .. extra)
            end
            local winText = ""
            if cb.hasCombat and #cb.winners > 0 then
                if #cb.winners == 1 then
                    winText = " → 领先:" .. FD.formatPlayerTag(cb.winners[1])
                else
                    winText = " → 平局(" .. #cb.winners .. "人)"
                end
            end
            table.insert(lines, "[" .. cb.locName .. "] " .. table.concat(pParts, " vs ") .. winText)
        end
    end

    broadcastToAll(table.concat(lines, "\n"), { 0.85, 0.92, 1 })
end

-- ============================================================================
-- GLOBAL UI CALLBACKS (invoked directly by TTS XmlUI onClick attributes)
-- ============================================================================

function ui_toggleExpand(player, value, id)
    FD.state.uiExpanded = not FD.state.uiExpanded
    FD.updateUI()
end

function ui_selectTab(player, value, id)
    FD.state.activeTab = value
    FD.refreshAll(false)
end

function ui_changeRound(player, value, id)
    local delta = tonumber(value) or 0
    local newR = math.max(1, FD.state.round + delta)
    if newR ~= FD.state.round then
        FD.state.round = newR
        FD.state.workshopSettledRound = 0
        FD.state.vpSettledRound = 0
        FD.state.workshopManaGranted = {}
        FD.state.actionStartLoc = {}
        FD.state.actionMoveManaSpent = {}
        FD.state.lastLocByPlayer = {}
        FD.state.paidAttackCards = {}
        FD.state.abilityUsesRound = {}
        FD.state.freeAttackVouchers = {}
        FD.state.defeatedRound = {}
        FD.state.ignoreDefeatRound = {}
        FD.state.skillDoubleTerrainRound = {}
        FD.state.magicImmunityRound = {}
        FD.state.nullifyEvObjRound = {}
        FD.state.zeroOppTypeRound = {}
        FD.runtime.lowManaWarned = {}
        FD.runtime.moveManaWarned = {}
    end
    FD.refreshAll(true)
end

function ui_nextPhase(player, value, id)
    local prevPhase = FD.getCurrentPhase().id
    FD.state.phaseIndex = FD.state.phaseIndex + 1
    if FD.state.phaseIndex > #FD.PHASES then
        FD.state.phaseIndex = 1
        FD.state.round = FD.state.round + 1
        FD.state.workshopSettledRound = 0
        FD.state.vpSettledRound = 0
        FD.state.workshopManaGranted = {}
        FD.state.actionStartLoc = {}
        FD.state.actionMoveManaSpent = {}
        FD.state.lastLocByPlayer = {}
        FD.state.paidAttackCards = {}
        FD.state.abilityUsesRound = {}
        FD.state.freeAttackVouchers = {}
        FD.state.defeatedRound = {}
        FD.state.ignoreDefeatRound = {}
        FD.state.skillDoubleTerrainRound = {}
        FD.state.magicImmunityRound = {}
        FD.state.nullifyEvObjRound = {}
        FD.state.zeroOppTypeRound = {}
        FD.runtime.lowManaWarned = {}
        FD.runtime.moveManaWarned = {}
        -- Clear manual temp power modifiers when entering a brand new round
        for _, c in ipairs(FD.SEAT_ORDER) do
            FD.state.players[c].tempPowerMod = 0
        end
        broadcastToAll("[Fate系统] 进入第 " .. FD.state.round .. " 轮【准备阶段】，已重置上轮临时威力修正、工坊结算与扣蓝记录。", { 0.4, 0.85, 1 })
    else
        local ph = FD.getCurrentPhase()
        -- Settle DEPLOY phase Workshop mana & snapshot positions when entering ACTION phase!
        if prevPhase == "DEPLOY" and ph.id == "ACTION" then
            FD.settleDeployPhase()
        else
            broadcastToAll("[Fate系统] 阶段切换 → 第 " .. FD.state.round .. " 轮【" .. ph.name .. "】(" .. ph.hint .. ")", { 0.7, 0.9, 1 })
        end
    end
    FD.refreshAll(true)

    local curPhaseId = FD.getCurrentPhase().id
    -- Auto-settle Round VP & move scoreboard tokens when entering END (Cleanup) phase!
    if curPhaseId == "END" and FD.state.autoScoreVP then
        FD.settleRoundVP(true, false)
    end
    -- If entering PREP and autoMana is enabled and a new Event card is already sitting in slot, apply it
    if curPhaseId == "PREP" and FD.state.autoMana then
        FD.applyCurrentEventMana(true, false)
        FD.updateUI()
    end
end

function ui_prevPhase(player, value, id)
    FD.state.phaseIndex = FD.state.phaseIndex - 1
    if FD.state.phaseIndex < 1 then
        FD.state.phaseIndex = #FD.PHASES
        if FD.state.round > 1 then
            FD.state.round = FD.state.round - 1
        end
    end
    FD.refreshAll(false)
end

function ui_applyEventMana(player, value, id)
    FD.applyCurrentEventMana(false, true)
    FD.refreshAll(false)
end

function ui_applyPostMana(player, value, id)
    FD.applyPostCombatMana()
    FD.refreshAll(false)
end

function ui_undoMana(player, value, id)
    FD.undoLastMana()
    FD.refreshAll(false)
end

function ui_toggleAutoMana(player, value, id)
    FD.state.autoMana = not FD.state.autoMana
    broadcastToAll("[Fate系统] 自动读取Event并回魔：" .. (FD.state.autoMana and "已开启" or "已关闭"), { 0.7, 0.9, 1 })
    FD.updateUI()
end

function ui_toggleAutoWorkshop(player, value, id)
    FD.state.autoWorkshopMana = not FD.state.autoWorkshopMana
    broadcastToAll("[Fate系统] 魔术工坊自动加蓝：" .. (FD.state.autoWorkshopMana and "已开启" or "已关闭"), { 0.4, 0.9, 0.85 })
    FD.refreshAll(false)
end

function ui_toggleAutoAttackMana(player, value, id)
    FD.state.autoAttackMana = not FD.state.autoAttackMana
    broadcastToAll("[Fate系统] 出牌自动扣蓝：" .. (FD.state.autoAttackMana and "已开启" or "已关闭"), { 0.98, 0.68, 0.35 })
    FD.refreshAll(false)
end

function ui_toggleAutoMoveMana(player, value, id)
    FD.state.autoMoveMana = not FD.state.autoMoveMana
    broadcastToAll("[Fate系统] 行动阶段移动扣蓝：" .. (FD.state.autoMoveMana and "已开启" or "已关闭"), { 0.95, 0.78, 0.35 })
    FD.refreshAll(false)
end

function ui_toggleAutoScoreVP(player, value, id)
    FD.state.autoScoreVP = not FD.state.autoScoreVP
    broadcastToAll("[Fate系统] 结算阶段自动算分：" .. (FD.state.autoScoreVP and "已开启" or "已关闭"), { 0.85, 0.72, 1.0 })
    FD.refreshAll(false)
end

function ui_toggleAutoCardButtons(player, value, id)
    FD.state.autoCardButtons = not FD.state.autoCardButtons
    broadcastToAll("[Fate系统] 卡牌3D可激活效果按钮：" .. (FD.state.autoCardButtons and "已开启" or "已关闭"), { 0.45, 0.92, 0.72 })
    FD.refreshAll(false)
end

function ui_settleVP(player, value, id)
    FD.settleRoundVP(false, true)
end

function ui_undoVP(player, value, id)
    FD.undoLastVP()
end

function ui_bindVPToSeat(player, value, id)
    local targetSeat = value
    if not targetSeat or not FD.SEATS[targetSeat] then return end
    local callerColor = player and player.color or nil
    local target = FD.resolveTargetPiece(callerColor, true)
    if target then
        FD.bindPlayerVPToken(targetSeat, target, false)
        FD.refreshAll(true)
    else
        broadcastToAll("[战果绑定] 请先在桌面上碰一下（或框选）战果圆片，再点「分" .. FD.SEATS[targetSeat].label .. "」！", { 1, 0.75, 0.35 })
    end
end

function ui_cycleAttackExpand(player, value, id)
    local cur = FD.state.attackExpandLevel or 1
    local nxt = cur + 1
    if nxt > 3 then nxt = 1 end
    FD.state.attackExpandLevel = nxt
    local mode = FD.ATTACK_EXPAND_MODES[nxt]
    -- Auto-enable attack zone border outline briefly so player can see the expanded boundary clearly!
    local wasShowing = FD.state.showAttackZones
    FD.state.showAttackZones = true
    FD.updateAttackZoneVectorLines()
    if not wasShowing then
        Wait.time(function()
            if not wasShowing then
                FD.state.showAttackZones = false
                FD.updateAttackZoneVectorLines()
                FD.updateUI()
            end
        end, 4.0)
    end
    broadcastToAll("[攻击区范围] 已切换为【" .. mode.name .. "】（严格只计上方攻击区，不计令咒区/技能区）", { 0.95, 0.8, 0.35 })
    FD.refreshAll(true)
end

function ui_toggleShowAttackZones(player, value, id)
    FD.state.showAttackZones = not FD.state.showAttackZones
    FD.updateAttackZoneVectorLines()
    FD.updateUI()
end

function ui_bindMyPawn(player, value, id)
    local callerColor = player and player.color or nil
    if not callerColor or not FD.SEATS[callerColor] then
        broadcastToAll("[位置绑定] 请先入座 7 个颜色席位之一（或在「工具/设置」里点对应颜色按钮直接绑定）。", { 1, 0.7, 0.4 })
        return
    end
    local target = FD.resolveTargetPiece(callerColor, true)
    if target then
        FD.bindPlayerPawn(callerColor, target, false)
        FD.refreshAll(true)
    else
        broadcastToAll("[位置绑定] 未找到目标棋子：请先拿起/碰一下你要绑定的棋子（或框选它），再点一次「绑定刚才碰的棋子」按钮！", { 1, 0.75, 0.35 })
    end
end

function ui_bindMyVP(player, value, id)
    local callerColor = player and player.color or nil
    if not callerColor or not FD.SEATS[callerColor] then
        broadcastToAll("[战果绑定] 请先入座 7 个颜色席位之一再绑定战果标记。", { 1, 0.7, 0.4 })
        return
    end
    local target = FD.resolveTargetPiece(callerColor, true)
    if target then
        FD.bindPlayerVPToken(callerColor, target, false)
        FD.refreshAll(true)
    else
        broadcastToAll("[战果绑定] 请先碰一下（或框选）战果标记，再点「绑定刚才碰的战果」按钮！", { 1, 0.75, 0.35 })
    end
end

function ui_bindPawnToSeat(player, value, id)
    local targetSeat = value
    if not targetSeat or not FD.SEATS[targetSeat] then return end
    local callerColor = player and player.color or nil
    local target = FD.resolveTargetPiece(callerColor, true)
    if target then
        FD.bindPlayerPawn(targetSeat, target, false)
        FD.refreshAll(true)
    else
        broadcastToAll("[位置绑定] 请先在桌面上碰一下（或框选）任意棋子，再点「绑" .. FD.SEATS[targetSeat].label .. "」！", { 1, 0.75, 0.35 })
    end
end

function ui_toggleAutoPower(player, value, id)
    FD.state.autoPower = not FD.state.autoPower
    FD.refreshAll(true)
end

function ui_toggleShowAll(player, value, id)
    FD.state.showAllSeats = not FD.state.showAllSeats
    FD.refreshAll(false)
end

function ui_modPower(player, value, id)
    local color, deltaStr = string.match(value or "", "^([^|]+)|([%-]?%d+)$")
    local delta = tonumber(deltaStr)
    if color and delta and FD.state.players[color] then
        FD.state.players[color].tempPowerMod = (FD.state.players[color].tempPowerMod or 0) + delta
        FD.refreshAll(true)
    end
end

function ui_clearTempMods(player, value, id)
    for _, c in ipairs(FD.SEAT_ORDER) do
        FD.state.players[c].tempPowerMod = 0
    end
    broadcastToAll("[Fate系统] 已清空所有玩家的临时威力修正。", { 0.8, 0.85, 0.9 })
    FD.refreshAll(true)
end

function ui_refreshAll(player, value, id)
    FD.refreshAll(true)
end

function ui_broadcastSummary(player, value, id)
    FD.broadcastCombatSummary()
end

function ui_broadcastSkills(player, value, id)
    FD.refreshAll(false)
    local scan = FD.runtime.lastScan
    local phase = FD.getCurrentPhase()
    local lines = { "=== 技能与宝具释放校验【" .. phase.name .. "】 ===" }
    for _, color in ipairs(FD.getActivePlayers()) do
        local rep = scan.skills[color]
        if rep then
            for _, blk in ipairs(rep.blocked) do
                table.insert(lines, FD.formatPlayerTag(color) .. " [FF5555]✖ " .. blk.name .. " (" .. table.concat(blk.reasons, ", ") .. ")[-]")
            end
            if #rep.ready > 0 then
                local names = {}
                for _, r in ipairs(rep.ready) do table.insert(names, r.name) end
                table.insert(lines, FD.formatPlayerTag(color) .. " [68D391]✔ 可发动: " .. table.concat(names, "、") .. "[-]")
            end
        end
    end
    if #lines == 1 then
        table.insert(lines, "当前无拦截警告或阶段技能提示。")
    end
    broadcastToAll(table.concat(lines, "\n"), { 0.85, 0.88, 1 })
end

function ui_autoBind(player, value, id)
    FD.autoBindObjects(true)
    FD.refreshAll(true)
end

function ui_resetMatch(player, value, id)
    FD.state.round = 1
    FD.state.phaseIndex = 1
    FD.state.lastManaAppliedKey = nil
    FD.state.lastManaSnapshot = nil
    FD.state.lastManaUndoMeta = nil
    FD.state.currentEventName = nil
    FD.state.currentEventGuid = nil
    FD.state.workshopSettledRound = 0
    FD.state.vpSettledRound = 0
    FD.state.lastVPSnapshot = nil
    FD.state.workshopManaGranted = {}
    FD.state.actionStartLoc = {}
    FD.state.actionMoveManaSpent = {}
    FD.state.lastLocByPlayer = {}
    FD.state.paidAttackCards = {}
    FD.runtime.lowManaWarned = {}
    FD.runtime.moveManaWarned = {}
    FD.state.cardXValues = {}
    FD.state.cardMods = {}
    FD.state.abilityUsesRound = {}
    FD.state.abilityUsesGame = {}
    FD.state.freeAttackVouchers = {}
    FD.state.defeatedRound = {}
    FD.state.ignoreDefeatRound = {}
    FD.state.skillDoubleTerrainRound = {}
    FD.state.magicImmunityRound = {}
    FD.state.nullifyEvObjRound = {}
    FD.state.zeroOppTypeRound = {}
    FD.state.extraTerrain = {}
    for _, c in ipairs(FD.SEAT_ORDER) do
        FD.state.players[c].tempPowerMod = 0
        FD.state.players[c].manualLocation = nil
    end
    broadcastToAll("[Fate系统] 已重置轮次至第1轮准备阶段，并清空临时威力修正。", { 1, 0.8, 0.4 })
    FD.refreshAll(true)
end

-- ============================================================================
-- MODULE: main.lua
-- TTS Global entry points, event hooks, periodic sync, and chat commands.
-- ============================================================================

FD = FD or {}

-- Helper: find which seat owns a given pawn GUID
function FD.findPawnOwner(guid)
    if not guid then return nil end
    for _, c in ipairs(FD.SEAT_ORDER) do
        if FD.state.players[c].pawnGuid == guid then
            return c
        end
    end
    return nil
end

-- Helper: find which seat's mat contains a given position
function FD.findMatOwnerByPos(pos)
    if not pos then return nil end
    for _, c in ipairs(FD.SEAT_ORDER) do
        if FD.inBox(pos, FD.SEATS[c].matBox) then
            return c
        end
    end
    return nil
end

-- Master scan + recalculation + auto Workshop mana check + UI update
function FD.refreshAll(syncCounters)
    local activePlayers = FD.getActivePlayers()
    local evInfo = FD.detectCurrentEvent()
    local boardInfo = FD.analyzeBoardPositions(activePlayers, evInfo)

    -- 1. DEPLOY phase only: auto-sync Magic Workshop mana (+2/+1) before settlement
    if FD.state.autoWorkshopMana and FD.getCurrentPhase().id == "DEPLOY" then
        for _, color in ipairs(activePlayers) do
            FD.syncWorkshopManaForPlayer(color, boardInfo.locations[color], false, false)
        end
    end

    -- 2. ACTION phase: detect location moves and auto-deduct arrow movement mana (Workshop->Miyama 1 / Shinto 3 / Recon 5, etc.)
    FD.syncActionMovementMana(activePlayers, boardInfo.locations)

    local powerResults, combats, vpMap, negatedEvObjCards = FD.calculateAllPowers(activePlayers, evInfo, boardInfo, syncCounters == true)
    local locScores = FD.computeLocationScores(combats, evInfo)

    -- Auto-deduct mana for newly played face-up attack cards (with smart take-back refund)
    if FD.state.autoAttackMana then
        FD.syncAttackCardsMana(activePlayers, powerResults, evInfo)
    end

    local skillReports = FD.validateAllSkills(activePlayers, evInfo, powerResults)

    -- Sync 3D activatable trigger buttons directly onto face-up Skill/Attack/Master cards
    if FD.syncAllCardButtons then
        FD.syncAllCardButtons(evInfo)
    end

    FD.runtime.lastScan = {
        event = evInfo,
        locations = boardInfo.locations,
        alerts = boardInfo.alerts,
        lockedLocations = boardInfo.lockedLocations,
        powers = powerResults,
        combats = combats,
        locScores = locScores,
        negatedEvObjCards = negatedEvObjCards,
        skills = skillReports,
        vpMap = vpMap,
    }

    FD.updateUI()
    if FD.state.showAttackZones then
        FD.updateAttackZoneVectorLines()
    end
end

-- Check if a newly placed card in the Active Event slot should trigger auto mana recovery
function FD.handlePotentialEventCard(cardName, cardDesc, cardGm, cardGuid, pos)
    if not pos then return end
    if FD.dist2D(pos, FD.BOARD.eventSlotPos) > FD.BOARD.eventScanRadius then
        return
    end

    local ev = FD.lookupEvent(cardName, cardDesc, cardGm)
    if not ev then return end

    -- Track most recently dropped event card (handles stacking on face-up pile)
    FD.runtime.recentEventCardName = ev.name
    FD.runtime.recentEventCardGuid = cardGuid

    -- Ignore bursts caused by Quick Play Setup dumping 4 cards into the discard slot at once
    local isBurst = FD.recordEventDropAndCheckBurst()
    if isBurst then
        if FD.state.autoMana then
            printToAll("[Fate系统] 检测到连续放入多张Event牌（如Quick Play开局设置），已跳过自动回魔；正式开局翻开本轮Event后将正常自动回魔。", { 0.85, 0.85, 0.5 })
        end
        Wait.time(function() FD.refreshAll(false) end, 0.6)
        return
    end

    if FD.state.autoMana then
        -- Wait a short moment for TTS card flip / stack settling before reading & recovering mana
        Wait.time(function()
            FD.refreshAll(true)
            FD.applyCurrentEventMana(true, false)
            FD.updateUI()
        end, 0.45)
    else
        Wait.time(function() FD.refreshAll(true) end, 0.35)
    end
end

-- ============================================================================
-- TTS GLOBAL LIFECYCLE CALLBACKS
-- ============================================================================

function onLoad(saved_data)
    FD.runtime.bootTime = (Time and Time.time) or os.clock()
    FD.loadState(saved_data)

    -- Initial delayed scan so all objects & XmlUI finish initializing
    Wait.time(function()
        FD.autoBindObjects(false)
        FD.refreshAll(false)
        broadcastToAll("[Fate/Domination 自动规则系统 v" .. FD.VERSION .. "] 已加载！右上角面板支持：阶段流程、位置/交战判定、自动算威力、技能/禁宝具校验、自动读取Event回魔。输入 !help 查看聊天指令。", { 0.55, 0.9, 1 })
    end, 1.0)

    -- Periodic lightweight refresh (every 2.0s) so card flips, mana drags, and VP moves stay live
    Wait.time(function()
        local ok, err = pcall(function() FD.refreshAll(true) end)
        if not ok then
            log("[FateSys refresh error] " .. tostring(err))
        end
    end, 2.0, -1)
end

-- Fires whenever ANY object spawns on the table (taken from a bag, cloned, dealt, etc.)
function onObjectSpawn(obj)
    if obj == nil then return end
    Wait.time(function()
        if obj ~= nil then
            FD.attachBindContextMenu(obj)
        end
    end, 0.2)
end

function onSave()
    return FD.serializeState()
end

function onObjectPickUp(player_color, obj)
    if obj == nil then return end
    if FD.isBindablePiece(obj) then
        FD.attachBindContextMenu(obj)
        local guid = obj.getGUID()
        FD.runtime.lastAnyPieceGuid = guid
        if player_color then
            FD.runtime.lastPieceByColor[player_color] = guid
        end
        local srcMat = FD.findMatOwnerByPos(obj.getPosition())
        if srcMat then
            FD.runtime.pickupMatByGuid[guid] = srcMat
        end
        -- Auto-bind Figurine on pickup (prefer source mat seat first so 1 host/player can move multiple seats' pawns!)
        if obj.type == "Figurine" and not FD.findPawnOwner(guid) then
            if srcMat and not FD.state.players[srcMat].pawnGuid then
                FD.bindPlayerPawn(srcMat, obj, false)
            elseif FD.SEATS[player_color] and not FD.state.players[player_color].pawnGuid then
                FD.bindPlayerPawn(player_color, obj, false)
            end
        end
    end
end

function onObjectDrop(player_color, obj)
    if obj == nil then return end
    local pos = obj.getPosition()

    -- Record last touched/dropped bindable piece for 1-click UI binding
    local isPiece = FD.isBindablePiece(obj)
    if isPiece then
        local guid = obj.getGUID()
        FD.runtime.lastAnyPieceGuid = guid
        if player_color then
            FD.runtime.lastPieceByColor[player_color] = guid
        end
        FD.attachBindContextMenu(obj)
    end

    -- 1. Handle Map Pawn drop (any bound pawn OR any bindable piece dropped onto the Map or a Mat)
    local boundPawnOwner = FD.findPawnOwner(obj.getGUID())
    local dropMapLoc = isPiece and FD.classifyMapPosition(pos) or nil
    local droppedOnMap = (dropMapLoc ~= nil and dropMapLoc.locId ~= "NONE")

    if boundPawnOwner or (isPiece and (obj.type == "Figurine" or droppedOnMap)) then
        local owner = boundPawnOwner
        local guid = obj.getGUID()
        local matSeat = FD.findMatOwnerByPos(pos) or FD.runtime.pickupMatByGuid[guid]
        if not owner and matSeat and not FD.state.players[matSeat].pawnGuid and (obj.type == "Figurine" or droppedOnMap) then
            FD.bindPlayerPawn(matSeat, obj, false)
            owner = matSeat
        elseif not owner and FD.SEATS[player_color] and not FD.state.players[player_color].pawnGuid then
            -- Dropping ANY piece onto a map location (or any Figurine) auto-binds it to that player!
            if droppedOnMap or obj.type == "Figurine" then
                FD.bindPlayerPawn(player_color, obj, false)
                owner = player_color
            end
        elseif not owner and droppedOnMap and obj.type == "Figurine" then
            -- If only 1 active seat currently lacks a bound pawn, auto-pair this figurine to that seat!
            local needPawnSeats = {}
            for _, c in ipairs(FD.getActivePlayers()) do
                local pg = FD.state.players[c] and FD.state.players[c].pawnGuid
                if not (pg and getObjectFromGUID(pg)) then
                    table.insert(needPawnSeats, c)
                end
            end
            if #needPawnSeats == 1 then
                FD.bindPlayerPawn(needPawnSeats[1], obj, false)
                owner = needPawnSeats[1]
            end
        end

        Wait.time(function()
            if obj == nil then return end
            local loc = FD.classifyMapPosition(obj.getPosition())
            local evInfo = FD.detectCurrentEvent()
            if owner then
                if evInfo and evInfo.data and evInfo.data.closedLocations and evInfo.data.closedLocations[loc.locId] then
                    broadcastToAll("[位置警告] " .. FD.formatPlayerTag(owner) .. " 移动到了本轮高潮已关闭的地点【" .. loc.locName .. "】！", { 1, 0.4, 0.4 })
                end
                if FD.getCurrentPhase().id == "DEPLOY" then
                    FD.syncWorkshopManaForPlayer(owner, loc, false, false)
                end
            end
            FD.refreshAll(true)
            if owner and (loc.locId == "Miyama" or loc.locId == "Shinto" or loc.locId == "MoonCell") then
                local pInfo = FD.runtime.lastScan.powers[owner]
                local ls = FD.runtime.lastScan.locScores and FD.runtime.lastScan.locScores[loc.locId]
                local cb = FD.runtime.lastScan.combats and FD.runtime.lastScan.combats[loc.locId]
                local tot = pInfo and pInfo.total or 0
                local areaTag = (loc.terrain and loc.terrain > 0)
                    and (loc.slotLabel .. ", 生效地利+" .. tostring((pInfo and pInfo.terrainBonus) or loc.terrain))
                    or "普通非地利区, 地利+0"
                local fightTag = ""
                if ls and ls.isContested and cb then
                    local rivals = {}
                    for _, rc in ipairs(cb.members or {}) do
                        if rc ~= owner then
                            local rLoc = FD.runtime.lastScan.locations[rc]
                            local rSub = (rLoc and rLoc.slotLabel and rLoc.slotLabel ~= "") and ("(" .. rLoc.slotLabel .. ")") or "(普通区)"
                            table.insert(rivals, FD.formatPlayerTag(rc) .. rSub)
                        end
                    end
                    if (cb.extraCombatants or 0) > 0 then
                        table.insert(rivals, "场上棋子/NPC×" .. cb.extraCombatants)
                    end
                    fightTag = " | ⚔ 与 " .. table.concat(rivals, "、") .. " 处于【战斗状态】"
                end
                broadcastToAll("[战场判定] " .. FD.formatPlayerTag(owner) .. " 位于【" .. loc.locName .. " · " .. areaTag .. "】(总威力=" .. tot .. ")" .. fightTag, { 0.95, 0.85, 0.45 })
            end
        end, 0.35)
        return
    end

    -- 2. Auto-bind small VP tokens when dropped on either 0..39 or 40..79 VP track
    if isPiece and FD.SEATS[player_color] and FD.isPosOnAnyVPTrack(pos) and not FD.state.players[player_color].vpTokenGuid then
        FD.bindPlayerVPToken(player_color, obj, false)
    end

    -- 3. Detect newly dropped face-up Event card (or Objective/Attack/Skill card)
    if obj.type == "Card" then
        FD.runtime.lastDroppedCardGuid = obj.getGUID()
        Wait.time(function()
            if obj == nil then return end
            if not obj.is_face_down then
                FD.handlePotentialEventCard(obj.getName(), obj.getDescription(), obj.getGMNotes(), obj.getGUID(), obj.getPosition())
            end
            if FD.SEATS[player_color] and not obj.is_face_down then
                local cardPos = obj.getPosition()
                local seat = FD.SEATS[player_color]
                local atkBox = FD.getSeatAttackBox(player_color, FD.state.attackExpandLevel or 1)
                if FD.inBox(cardPos, atkBox) or FD.inBox(cardPos, seat.skillBox) or (seat.extraSkillBox and FD.inBox(cardPos, seat.extraSkillBox)) then
                    local parsed = FD.parseCard(obj, player_color)
                    local evInfo = FD.detectCurrentEvent()
                    if parsed.isNP and evInfo and evInfo.data and evInfo.data.npBanned then
                        local sk, mst = FD.scanPlayerSkillCards(player_color)
                        if not FD.hasNPBanImmunity(mst, sk) then
                            broadcastToAll("[技能判定警告] " .. FD.formatPlayerTag(player_color) .. " 打出了宝具【" .. parsed.name .. "】，但当前Event【" .. evInfo.data.name .. "】禁止使用宝具！", { 1, 0.35, 0.35 })
                        end
                    end
                end
            end
            FD.refreshAll(true)
        end, 0.3)
        return
    end

    -- 4. Any other object drop (e.g. Mana Token manually dragged) -> refresh
    Wait.time(function() FD.refreshAll(true) end, 0.3)
end

-- Fires when a single Event card is stacked onto an existing Event discard Deck!
function onObjectEnterContainer(container, enter_object)
    if not container or not enter_object then return end
    if container.type == "Deck" and enter_object.type == "Card" then
        local cPos = container.getPosition()
        if FD.dist2D(cPos, FD.BOARD.eventSlotPos) <= FD.BOARD.eventScanRadius then
            if not enter_object.is_face_down then
                FD.handlePotentialEventCard(
                    enter_object.getName(),
                    enter_object.getDescription(),
                    enter_object.getGMNotes(),
                    enter_object.getGUID(),
                    cPos
                )
            end
        end
    end
end

function onObjectLeaveContainer(container, leave_object)
    if leave_object == nil then return end
    Wait.time(function()
        if leave_object ~= nil then
            FD.attachBindContextMenu(leave_object)
        end
    end, 0.25)
end

-- ============================================================================
-- CHAT COMMANDS (!help, !mana, !maxmana, !infmana, !power, !event, !tag)
-- ============================================================================

function onChat(message, sender)
    if not message or string.sub(message, 1, 1) ~= "!" then
        return true
    end

    local color = sender and sender.color or nil
    local cmd = string.lower(FD.trim(message))

    if cmd == "!help" then
        local helpMsg = table.concat({
            "[Fate 自动规则系统指令]",
            "  !mana +2 / !mana -3 / !mana =6   调整自己的魔力",
            "  !vp +2 / !vp -1 / !vp =10        调整自己的战果并移动积分榜标记",
            "  !score / !undovp                 立即结算本轮战果 / 撤回上次算分",
            "  !maxmana 16                      设置自己魔力上限(默认12)",
            "  !infmana                         开关无限魔力(如黑化圣杯)",
            "  !power +5 / !power -2 / !power 0 调整自己的临时威力修正",
            "  !event                           立即检测当前Event并播报",
            "  !eventmana                       按当前Event给全员回魔",
            "  !tag power=6;type=Strength,NP    给最近放下的牌打标(让其吃到Event/Obj加成)",
            "  !bind                            自动绑定桌面上的棋子与战果标记",
            "  !bindpawn / !bindvp              将鼠标悬停或最近碰过的物体绑定为棋子/战果标记",
            "  !debug                           输出当前棋子坐标、Event、Objective与攻击牌诊断",
        }, "\n")
        if color then printToColor(helpMsg, color, { 0.65, 0.9, 1 }) else printToAll(helpMsg) end
        return false
    end

    if cmd == "!event" then
        FD.refreshAll(true)
        local evInfo = FD.runtime.lastScan.event
        if evInfo and evInfo.data then
            broadcastToAll("[Event检测] 当前Event：【" .. evInfo.data.name .. "】 | " .. (evInfo.data.summary or ""), { 0.95, 0.85, 0.45 })
        else
            broadcastToAll("[Event检测] 事件槽位(-8.7, 8.05)未检测到正面Event牌。", { 1, 0.65, 0.4 })
        end
        return false
    end

    if cmd == "!eventmana" then
        FD.applyCurrentEventMana(false, true)
        FD.refreshAll(false)
        return false
    end

    if cmd == "!score" then
        FD.settleRoundVP(false, true)
        return false
    end

    if cmd == "!undovp" then
        FD.undoLastVP()
        return false
    end

    if cmd == "!bind" then
        FD.autoBindObjects(true)
        FD.refreshAll(true)
        return false
    end

    if cmd == "!debug" then
        FD.refreshAll(true)
        local scan = FD.runtime.lastScan
        local lines = { "=== Fate/Domination 诊断信息 v" .. FD.VERSION .. " ===" }
        if scan.event and scan.event.data then
            table.insert(lines, "Event: " .. scan.event.data.name .. " (source=" .. tostring(scan.event.source) .. ", mana=" .. tostring(scan.event.data.mana) .. ")")
        else
            table.insert(lines, "Event: 未检测到")
        end
        for _, locId in ipairs({ "Miyama", "Shinto", "MoonCell" }) do
            local cb = scan.combats[locId]
            local obStr = {}
            if cb then
                for _, ob in ipairs(cb.objectives) do table.insert(obStr, ob.name .. "[" .. ob.rule .. "]") end
            end
            table.insert(lines, locId .. " Objectives: " .. (#obStr > 0 and table.concat(obStr, ", ") or "无"))
        end
        for _, c in ipairs(FD.getActivePlayers()) do
            local ps = FD.state.players[c]
            local pawn = ps.pawnGuid and getObjectFromGUID(ps.pawnGuid) or nil
            local pCoord = pawn and string.format("(%.2f, %.2f) [%s]", pawn.getPosition().x, pawn.getPosition().z, tostring(pawn.type)) or "无"
            local loc = scan.locations[c]
            local pInfo = scan.powers[c]
            local cardDesc = {}
            if pInfo then
                for _, card in ipairs(pInfo.cards) do
                    table.insert(cardDesc, card.name .. "(费" .. tostring(card.playManaCost or 0) .. "/基" .. tostring(card.basePower) .. "+局" .. tostring(card.eventDelta) .. "+事" .. tostring(card.objDelta) .. "+技" .. tostring(card.skillDelta or 0) .. ")")
                end
            end
            table.insert(lines, string.format("%s: pawn=%s %s → %s(%s,ws=%s) | 行动起=%s(已扣=%s) | 威力=%s [%s] | 卡=%s",
                c, tostring(ps.pawnGuid), pCoord,
                loc and loc.locName or "?", loc and loc.slotLabel or "", loc and tostring(loc.workshopMana or 0) or "0",
                tostring(FD.state.actionStartLoc[c] or "-"), tostring(FD.state.actionMoveManaSpent[c] or 0),
                pInfo and tostring(pInfo.total) or "?",
                pInfo and pInfo.formulaStr or "",
                #cardDesc > 0 and table.concat(cardDesc, ", ") or "无"))
        end
        broadcastToAll(table.concat(lines, "\n"), { 0.85, 0.95, 0.7 })
        return false
    end

    -- !bindpawn / !bindvp (bind hovered, selected, or last touched piece to caller's seat)
    if cmd == "!bindpawn" or cmd == "!bindvp" then
        if not color or not FD.SEATS[color] then
            printToAll("[Fate系统] 请先入座 7 个颜色席位之一再使用该指令。", { 1, 0.6, 0.4 })
            return false
        end
        local target = FD.resolveTargetPiece(color, false)
        if target then
            if cmd == "!bindpawn" then
                FD.bindPlayerPawn(color, target, false)
            else
                FD.bindPlayerVPToken(color, target, false)
            end
            FD.refreshAll(true)
        else
            printToColor("[Fate系统] 请先碰一下（或框选）目标棋子/标记，再输入 " .. cmd, color, { 1, 0.75, 0.4 })
        end
        return false
    end

    -- !tag power=6;type=Strength,NP;cost=3  (tags hovered object or last dropped card)
    local tagStr = string.match(FD.trim(message), "^![Tt][Aa][Gg]%s+(.+)$")
    if tagStr then
        local targetObj = nil
        if color and Player[color] and Player[color].getHoverObject then
            targetObj = Player[color].getHoverObject()
        end
        if not targetObj and FD.runtime.lastDroppedCardGuid then
            targetObj = getObjectFromGUID(FD.runtime.lastDroppedCardGuid)
        end
        if targetObj and targetObj.type == "Card" then
            targetObj.setGMNotes(tagStr)
            broadcastToAll("[卡牌打标] 已为【" .. (targetObj.getName() ~= "" and targetObj.getName() or targetObj.getGUID()) .. "】设置 GMNotes: " .. tagStr, { 0.65, 0.9, 1 })
            FD.refreshAll(true)
        else
            printToAll("[卡牌打标] 请将鼠标悬停在目标卡牌上（或先放下一张牌）再输入 !tag power=6;type=Strength,NP", { 1, 0.7, 0.4 })
        end
        return false
    end

    -- Player-specific commands
    if not color or not FD.SEATS[color] then
        printToAll("[Fate系统] 请先入座 7 个颜色席位之一再使用个人指令。", { 1, 0.6, 0.4 })
        return false
    end

    -- !mana +2 / -1 / =8
    local mOp, mVal = string.match(cmd, "^!mana%s*([%+%-=])%s*(%d+)$")
    if mOp and mVal then
        local n = tonumber(mVal)
        local before, after
        if mOp == "+" then before, after = FD.addPlayerMana(color, n)
        elseif mOp == "-" then before, after = FD.addPlayerMana(color, -n)
        else before, after = FD.setPlayerMana(color, n) end
        broadcastToAll("[魔力调整] " .. FD.formatPlayerTag(color) .. " " .. before .. " → " .. after, { 0.45, 0.92, 0.65 })
        FD.refreshAll(false)
        return false
    end

    -- !vp +2 / -1 / =10
    local vOp, vVal = string.match(cmd, "^!vp%s*([%+%-=])%s*(%d+)$")
    if vOp and vVal then
        local n = tonumber(vVal)
        local before, after
        if vOp == "+" then before, after = FD.addPlayerVP(color, n)
        elseif vOp == "-" then before, after = FD.addPlayerVP(color, -n)
        else before, after = FD.setPlayerVP(color, n) end
        broadcastToAll("[战果调整] " .. FD.formatPlayerTag(color) .. " " .. before .. " → " .. after, { 0.95, 0.85, 0.45 })
        FD.refreshAll(true)
        return false
    end

    -- !maxmana 16
    local maxM = string.match(cmd, "^!maxmana%s+(%d+)$")
    if maxM then
        local n = math.max(1, math.min(30, tonumber(maxM)))
        FD.state.players[color].maxMana = n
        broadcastToAll("[魔力上限] " .. FD.formatPlayerTag(color) .. " 魔力上限设为 " .. n, { 0.6, 0.88, 1 })
        FD.refreshAll(false)
        return false
    end

    -- !infmana
    if cmd == "!infmana" then
        FD.state.players[color].infiniteMana = not FD.state.players[color].infiniteMana
        local st = FD.state.players[color].infiniteMana and "已开启(∞)" or "已关闭"
        broadcastToAll("[无限魔力] " .. FD.formatPlayerTag(color) .. " " .. st, { 0.85, 0.6, 1 })
        FD.refreshAll(false)
        return false
    end

    -- !power +5 / -2 / 0
    local pSign, pVal = string.match(cmd, "^!power%s*([%+%-]?)%s*(%d+)$")
    if pVal then
        local n = tonumber(pVal)
        if pSign == "+" then
            FD.state.players[color].tempPowerMod = (FD.state.players[color].tempPowerMod or 0) + n
        elseif pSign == "-" then
            FD.state.players[color].tempPowerMod = (FD.state.players[color].tempPowerMod or 0) - n
        else
            FD.state.players[color].tempPowerMod = n
        end
        broadcastToAll("[威力修正] " .. FD.formatPlayerTag(color) .. " 临时威力修正 = " .. FD.state.players[color].tempPowerMod, { 1, 0.75, 0.5 })
        FD.refreshAll(true)
        return false
    end

    return true
end
