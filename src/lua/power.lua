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
