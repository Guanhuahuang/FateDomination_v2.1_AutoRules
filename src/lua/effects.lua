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
