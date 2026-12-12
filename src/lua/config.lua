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
