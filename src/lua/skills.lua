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
