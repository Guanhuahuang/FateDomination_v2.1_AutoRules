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
