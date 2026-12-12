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
