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
