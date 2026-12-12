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
