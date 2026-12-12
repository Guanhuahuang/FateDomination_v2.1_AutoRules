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
