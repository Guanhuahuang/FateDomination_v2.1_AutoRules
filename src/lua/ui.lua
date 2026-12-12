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
