-- ============================================================================
-- MODULE: board.lua
-- Pawn & VP Token auto-binding, Location & Terrain detection, Objective scan,
-- True Name reveal check, VP ranking, and Combat group / rule validation.
-- ============================================================================

FD = FD or {}

-- Check if an object can be bound as a player's Map Pawn or VP Token (no brittle obj.type whitelist!)
function FD.isBindablePiece(obj)
    if obj == nil then return false end
    local guid = obj.getGUID()
    if not guid or FD.isBuiltInManaToken(guid) then return false end
    if obj.getLock() then return false end
    local otype = obj.type
    if otype == "Card" or otype == "Deck" or otype == "Bag" or otype == "Counter"
        or otype == "Scripting" or otype == "Hand" or otype == "FogOfWar"
        or otype == "3DText" or otype == "Tablet" or otype == "PDF" or otype == "Surface" then
        return false
    end
    -- Exclude huge board tiles
    local sc = obj.getScale()
    if sc and (sc.x > 4.0 or sc.z > 4.0) then
        return false
    end
    return true
end

-- Find the best piece a player wants to bind.
-- IMPORTANT: When called from a UI button (fromUI=true), NEVER use getHoverObject(), because
-- clicking a UI button raycasts through the UI panel onto random objects behind the HUD!
function FD.resolveTargetPiece(callerColor, fromUI)
    if callerColor and Player[callerColor] then
        local p = Player[callerColor]
        if p.getSelectedObjects then
            local sel = p.getSelectedObjects()
            if sel then
                for _, o in ipairs(sel) do
                    if FD.isBindablePiece(o) then return o end
                end
            end
        end
        if p.getHoldingObjects then
            local hold = p.getHoldingObjects()
            if hold then
                for _, o in ipairs(hold) do
                    if FD.isBindablePiece(o) then return o end
                end
            end
        end
        if not fromUI and p.getHoverObject then
            local hov = p.getHoverObject()
            if FD.isBindablePiece(hov) then return hov end
        end
    end

    if callerColor and FD.runtime.lastPieceByColor[callerColor] then
        local lastObj = getObjectFromGUID(FD.runtime.lastPieceByColor[callerColor])
        if FD.isBindablePiece(lastObj) then return lastObj end
    end
    if FD.runtime.lastAnyPieceGuid then
        local anyObj = getObjectFromGUID(FD.runtime.lastAnyPieceGuid)
        if FD.isBindablePiece(anyObj) then return anyObj end
    end
    return nil
end

-- Attach convenient right-click bind menu (ASCII+CN label so TTS font always renders cleanly)
function FD.attachBindContextMenu(obj)
    if not FD.isBindablePiece(obj) then return end
    local guid = obj.getGUID()
    if FD.runtime.menuAttached[guid] then return end
    FD.runtime.menuAttached[guid] = true

    pcall(function()
        obj.addContextMenuItem("[FD] Bind Pawn", function(playerColor)
            if FD.SEATS[playerColor] then
                FD.bindPlayerPawn(playerColor, obj, false)
                FD.refreshAll(true)
            else
                printToAll("[位置绑定] 请先入座 7 个颜色席位之一再绑定棋子。", { 1, 0.7, 0.4 })
            end
        end)
        obj.addContextMenuItem("[FD] Bind VP", function(playerColor)
            if FD.SEATS[playerColor] then
                FD.bindPlayerVPToken(playerColor, obj, false)
                FD.refreshAll(true)
            else
                printToAll("[战果绑定] 请先入座 7 个颜色席位之一再绑定战果标记。", { 1, 0.7, 0.4 })
            end
        end)
    end)
end

-- Draw visual neon outlines on the table around each active player's Attack Zone (and optionally Map Zones)
function FD.updateAttackZoneVectorLines()
    if not FD.state.showAttackZones then
        pcall(function() Global.setVectorLines({}) end)
        return
    end

    local lines = {}
    local function addBoxLine(box, rgb, y, thick)
        table.insert(lines, {
            points = {
                { box.xMin, y, box.zMin },
                { box.xMax, y, box.zMin },
                { box.xMax, y, box.zMax },
                { box.xMin, y, box.zMax },
                { box.xMin, y, box.zMin },
            },
            color = rgb,
            thickness = thick or 0.14,
            rotation = { 0, 0, 0 },
        })
    end

    local activePlayers = FD.getActivePlayers()
    local expandLv = FD.state.attackExpandLevel or 1
    for _, color in ipairs(activePlayers) do
        local box = FD.getSeatAttackBox(color, expandLv)
        local seat = FD.SEATS[color]
        if box and seat then
            addBoxLine(box, FD.hexToRgb(seat.hex), 1.08, 0.14)
        end
    end

    -- Also draw Workshop mana slots (green) and Miyama/Shinto terrain slots (gold) so bounds are 100% visible
    for _, slot in ipairs(FD.LOCATIONS.Workshop.manaSlots) do
        if slot.box then
            local col = (slot.mana == 2) and { 0.2, 1.0, 0.5 } or { 0.2, 0.75, 0.7 }
            addBoxLine(slot.box, col, 1.05, 0.10)
        end
    end
    for _, locId in ipairs({ "Miyama", "Shinto" }) do
        if FD.LOCATIONS[locId].box then
            local bCol = (locId == "Miyama") and { 1.0, 0.88, 0.25 } or { 0.35, 0.95, 0.55 }
            addBoxLine(FD.LOCATIONS[locId].box, bCol, 1.03, 0.11)
        end
        for _, slot in ipairs(FD.LOCATIONS[locId].terrainSlots) do
            if slot.box then
                local col = (slot.bonus == 3) and { 1.0, 0.45, 0.25 } or { 1.0, 0.65, 0.25 }
                addBoxLine(slot.box, col, 1.06, 0.10)
            end
        end
    end

    pcall(function() Global.setVectorLines(lines) end)
end

function FD.bindPlayerPawn(color, obj, silent)
    if not FD.SEATS[color] or not obj then return end
    -- Unbind this GUID from any other seat first
    for _, c in ipairs(FD.SEAT_ORDER) do
        if FD.state.players[c].pawnGuid == obj.getGUID() and c ~= color then
            FD.state.players[c].pawnGuid = nil
        end
    end
    FD.state.players[color].pawnGuid = obj.getGUID()
    FD.state.players[color].manualLocation = nil
    pcall(function() obj.highlightOn(color, 3.0) end)
    if not silent then
        local pos = obj.getPosition()
        local loc = FD.classifyMapPosition(pos)
        local locDesc = loc.locName .. ((loc.slotLabel and loc.slotLabel ~= "") and ("(" .. loc.slotLabel .. ")") or "")
        local coordStr = string.format("(%.1f, %.1f)", pos.x, pos.z)
        broadcastToAll("[位置绑定] " .. FD.formatPlayerTag(color) .. " 已绑定 [" .. tostring(obj.type) .. " / " .. obj.getGUID() .. "] 坐标" .. coordStr .. " → " .. locDesc, { 0.6, 0.85, 1 })
    end
end

function FD.bindPlayerVPToken(color, obj, silent)
    if not FD.SEATS[color] or not obj then return end
    for _, c in ipairs(FD.SEAT_ORDER) do
        if FD.state.players[c].vpTokenGuid == obj.getGUID() and c ~= color then
            FD.state.players[c].vpTokenGuid = nil
        end
    end
    local ps = FD.state.players[color]
    ps.vpTokenGuid = obj.getGUID()
    pcall(function() obj.highlightOn(color, 3.0) end)

    local pos = obj.getPosition()
    if FD.isPosOnAnyVPTrack(pos) then
        -- Sync score from where the token currently sits on either the 0..39 or 40..79 VP track
        FD.getPlayerVP(color)
    elseif FD.setPlayerVP then
        -- Move newly bound VP token onto the scoreboard at the player's current tracked score (default 0)
        FD.setPlayerVP(color, ps.vpScore or 0)
    end

    if not silent then
        broadcastToAll("[战果绑定] " .. FD.formatPlayerTag(color) .. " 已绑定战果标记 (" .. obj.getGUID() .. ")，当前战果 = " .. tostring(ps.vpScore or 0), { 0.9, 0.85, 0.45 })
    end
end

-- Check if a GUID is one of the 7 built-in Mana Tokens
function FD.isBuiltInManaToken(guid)
    for _, c in ipairs(FD.SEAT_ORDER) do
        if FD.SEATS[c].manaTokenGuid == guid then
            return true
        end
    end
    return false
end

-- Auto-bind figurines sitting on player mats, and attach context menus
function FD.autoBindObjects(announce)
    local boundPawns = 0
    local boundVPs = 0

    for _, obj in ipairs(getAllObjects()) do
        local guid = obj.getGUID()
        local pos = obj.getPosition()

        FD.attachBindContextMenu(obj)

        if obj.type == "Figurine" then
            -- Check if already bound
            local alreadyBound = false
            for _, c in ipairs(FD.SEAT_ORDER) do
                if FD.state.players[c].pawnGuid == guid then
                    alreadyBound = true
                    break
                end
            end
            if not alreadyBound then
                for _, c in ipairs(FD.SEAT_ORDER) do
                    if not FD.state.players[c].pawnGuid and FD.inBox(pos, FD.SEATS[c].matBox) then
                        FD.bindPlayerPawn(c, obj, true)
                        boundPawns = boundPawns + 1
                        break
                    end
                end
            end
        elseif (obj.type == "Tile" or obj.type == "Generic" or obj.type == "Chip" or obj.type == "Token") and not FD.isBuiltInManaToken(guid) then
            local sc = obj.getScale()
            if sc and sc.x <= 0.7 and sc.z <= 0.7 then
                local alreadyBound = false
                for _, c in ipairs(FD.SEAT_ORDER) do
                    if FD.state.players[c].vpTokenGuid == guid then
                        alreadyBound = true
                        break
                    end
                end
                if not alreadyBound then
                    for _, c in ipairs(FD.SEAT_ORDER) do
                        if not FD.state.players[c].vpTokenGuid and FD.inBox(pos, FD.SEATS[c].matBox) then
                            FD.bindPlayerVPToken(c, obj, true)
                            boundVPs = boundVPs + 1
                            break
                        end
                    end
                end
            end
        end
    end

    if announce then
        broadcastToAll("[自动绑定] 扫描完成：新绑定位置棋子 " .. boundPawns .. " 个，战果标记 " .. boundVPs .. " 个。提示：也可直接拖动或右键棋子进行绑定。", { 0.65, 0.88, 1 })
    end
end

-- Get dynamic bounding box of Moon Cell tile if present on table
function FD.getMoonCellBox()
    local tile = getObjectFromGUID(FD.BOARD.moonCellTileGuid)
    if tile then
        local p = tile.getPosition()
        return { xMin = p.x - 4.0, xMax = p.x + 4.0, zMin = p.z - 6.4, zMax = p.z + 6.4 }, p
    end
    return FD.LOCATIONS.MoonCell.box, { x = 23.84, z = -5.13 }
end

-- Determine which map location a 3D position falls into, plus terrain / workshop slot details
function FD.classifyMapPosition(pos)
    if not pos then
        return { locId = "NONE", locName = "未部署", terrain = 0, workshopMana = 0, slotLabel = "" }
    end

    -- Check Moon Cell first (tile may be moved)
    local moonBox, moonCenter = FD.getMoonCellBox()
    if FD.inBox(pos, moonBox) then
        -- Moon Cell bottom area has +4, +2, +1 terrain bands from right to left
        local terrain = 0
        local slotLabel = ""
        if pos.z < moonCenter.z - 2.0 then
            local dx = pos.x - moonCenter.x
            if dx > 1.2 then
                terrain = 4
                slotLabel = "地利+4"
            elseif dx > -1.2 then
                terrain = 2
                slotLabel = "地利+2"
            else
                terrain = 1
                slotLabel = "地利+1"
            end
        end
        return { locId = "MoonCell", locName = "月之圣杯", terrain = terrain, workshopMana = 2, slotLabel = slotLabel }
    end

    -- Check standard 4 locations
    for _, locId in ipairs({ "Workshop", "Miyama", "Shinto", "Recon" }) do
        local loc = FD.LOCATIONS[locId]
        if FD.inBox(pos, loc.box) then
            local terrain = 0
            local workshopMana = 0
            local slotLabel = ""

            -- Check terrain bonus slots (+3 / +1) strictly inside printed grey boxes (anywhere else in Miyama/Shinto is non-terrain combat area!)
            if loc.terrainSlots and #loc.terrainSlots > 0 then
                for _, slot in ipairs(loc.terrainSlots) do
                    if slot.box and FD.inBox(pos, slot.box) then
                        terrain = slot.bonus
                        slotLabel = slot.label
                        break
                    end
                end
                if terrain == 0 then
                    for _, slot in ipairs(loc.terrainSlots) do
                        local rad = slot.radius or 0.85
                        local d = FD.dist2D(pos, slot)
                        if d <= rad then
                            terrain = slot.bonus
                            slotLabel = slot.label
                            break
                        end
                    end
                end
            end

            -- Check Magic Workshop mana circles (+2 / +1): ONLY trigger when actually inside one of the 4 +2/+1 slots!
            -- Standing elsewhere in Magic Workshop (left artwork, title bar, or "1 v" arrow bar) gives workshopMana = 0.
            if locId == "Workshop" then
                workshopMana = 0
                for _, slot in ipairs(loc.manaSlots) do
                    if slot.box and FD.inBox(pos, slot.box) then
                        workshopMana = slot.mana
                        slotLabel = slot.label
                        break
                    end
                end
                if workshopMana == 0 then
                    for _, slot in ipairs(loc.manaSlots) do
                        local rad = slot.radius or 1.05
                        local d = FD.dist2D(pos, slot)
                        if d <= rad then
                            workshopMana = slot.mana
                            slotLabel = slot.label
                            break
                        end
                    end
                end
            end

            return {
                locId = locId,
                locName = loc.name,
                terrain = terrain,
                workshopMana = workshopMana,
                slotLabel = slotLabel,
            }
        end
    end

    return { locId = "NONE", locName = "未部署", terrain = 0, workshopMana = 0, slotLabel = "" }
end

function FD.isPlayerPawnHeld(color)
    local ps = FD.state.players[color]
    if not ps or not ps.pawnGuid then return false end
    local pawn = getObjectFromGUID(ps.pawnGuid)
    if not pawn then return false end
    return (pawn.held_by_color ~= nil and pawn.held_by_color ~= "")
end

function FD.getPlayerLocation(color)
    local ps = FD.state.players[color]
    if not ps then
        return { locId = "NONE", locName = "未部署", terrain = 0, workshopMana = 0, slotLabel = "", bound = false }
    end
    if ps.pawnGuid then
        local pawn = getObjectFromGUID(ps.pawnGuid)
        if pawn then
            local res = FD.classifyMapPosition(pawn.getPosition())
            res.bound = true
            res.pawnGuid = ps.pawnGuid
            return res
        end
    end
    if ps.manualLocation and FD.LOCATIONS[ps.manualLocation] then
        local loc = FD.LOCATIONS[ps.manualLocation]
        return { locId = loc.id, locName = loc.name .. "(手动)", terrain = 0, workshopMana = (loc.id == "Workshop" and 1 or 0), slotLabel = "", bound = false }
    end
    return { locId = "NONE", locName = "未绑定棋子", terrain = 0, workshopMana = 0, slotLabel = "", bound = false }
end

-- Scan all face-up Objective cards (single Cards or face-up Decks) placed in a battlefield
function FD.getLocationObjectives(locId)
    local box = nil
    if locId == "MoonCell" then
        box = FD.getMoonCellBox()
    elseif FD.LOCATIONS[locId] then
        box = FD.LOCATIONS[locId].objBox
    end
    if not box then return {}, 0 end

    local objectives = {}
    local hiddenCount = 0

    local function addObjCard(name, desc, gmNotes)
        local obData = FD.lookupObjective(name, desc, gmNotes)
        if obData then
            table.insert(objectives, obData)
        else
            local nm = FD.trim(name or "")
            if nm ~= "" then
                table.insert(objectives, { name = nm, vp = 2, rule = "unknown", summary = "2分(默认) | 自定义事件牌" })
            end
        end
    end

    for _, obj in ipairs(getAllObjects()) do
        local pos = obj.getPosition()
        if FD.inBox(pos, box) then
            if obj.type == "Card" then
                if obj.is_face_down then
                    hiddenCount = hiddenCount + 1
                else
                    addObjCard(obj.getName(), obj.getDescription(), obj.getGMNotes())
                end
            elseif obj.type == "Deck" then
                if obj.is_face_down then
                    hiddenCount = hiddenCount + #obj.getObjects()
                else
                    for _, item in ipairs(obj.getObjects()) do
                        addObjCard(item.name, item.description, item.gm_notes)
                    end
                end
            end
        end
    end

    return objectives, hiddenCount
end

-- Check if a player's Servant card is face-up (真名解放) or face-down (真名隐藏)
function FD.isTrueNameRevealed(color)
    local seat = FD.SEATS[color]
    if not seat then return nil, nil end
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

    if not bestCard then
        return nil, nil -- No servant card placed
    end
    return (not bestCard.is_face_down), bestCard.getName()
end

-- Read player's VP from bound VP token across BOTH 0..39 main board and 40..79 second scoreboard (1ce40e)
function FD.getPlayerVP(color)
    local ps = FD.state.players[color]
    if not ps then return 0 end
    if ps.vpTokenGuid then
        local token = getObjectFromGUID(ps.vpTokenGuid)
        if token then
            local pos = token.getPosition()
            if FD.isPosOnAnyVPTrack(pos) then
                local bestVal = 0
                local bestDist = 999999
                for v = 0, 79 do
                    local pt = FD.getVPCellWorldPos(v)
                    local d = FD.dist2D(pos, pt)
                    if d < bestDist then
                        bestDist = d
                        bestVal = v
                    end
                end
                -- Keep 80+ tracked score if token is parked on final cell 79 and tracked vpScore > 79
                if bestVal == 79 and (ps.vpScore or 0) > 79 then
                    return ps.vpScore
                end
                ps.vpScore = bestVal
                return bestVal
            end
        end
    end
    return tonumber(ps.vpScore) or 0
end

-- Compute VP bottom-rank map among active players with known VP (for 铤而走险: 1=last, 2=2nd last, 3=3rd last)
function FD.computeVPBottomRanks(activePlayers)
    local vpMap = {}
    local list = {}
    for _, color in ipairs(activePlayers) do
        local vp = FD.getPlayerVP(color)
        vpMap[color] = vp
        if vp ~= nil then
            table.insert(list, { color = color, vp = vp })
        end
    end

    table.sort(list, function(a, b) return a.vp < b.vp end)

    -- Standard competition ranking from lowest VP (ties share same bottom rank)
    local bottomRank = {}
    for i, entry in ipairs(list) do
        if i > 1 and entry.vp == list[i - 1].vp then
            bottomRank[entry.color] = bottomRank[list[i - 1].color]
        else
            bottomRank[entry.color] = i
        end
    end
    return vpMap, bottomRank
end

-- Build combat groups and detect location/movement rule alerts
function FD.analyzeBoardPositions(activePlayers, activeEvent)
    local locations = {}
    local groups = {
        Miyama = {},
        Shinto = {},
        Workshop = {},
        Recon = {},
        MoonCell = {},
        NONE = {},
    }
    local alerts = {}

    for _, color in ipairs(activePlayers) do
        local loc = FD.getPlayerLocation(color)
        locations[color] = loc
        if not groups[loc.locId] then groups[loc.locId] = {} end
        table.insert(groups[loc.locId], color)

        -- Check closed locations (Climax cards like Heaven's Feel / At the Gates of Hell)
        if activeEvent and activeEvent.data and activeEvent.data.closedLocations then
            if activeEvent.data.closedLocations[loc.locId] then
                table.insert(alerts, FD.formatPlayerTag(color) .. " 位于已关闭地点【" .. loc.locName .. "】！")
            end
        end
    end

    -- Check Workshop capacity limit in Climax (e.g. max 1 slot in Workshop)
    if activeEvent and activeEvent.data and activeEvent.data.workshopLimit then
        if #groups.Workshop > activeEvent.data.workshopLimit then
            table.insert(alerts, "魔术工坊当前人数(" .. #groups.Workshop .. ")超过高潮上限(" .. activeEvent.data.workshopLimit .. ")！")
        end
    end

    -- Check Reality Marble (固有结界) movement lock on battlefields
    local lockedLocations = {}
    for _, locId in ipairs({ "Miyama", "Shinto", "MoonCell" }) do
        local objs = FD.getLocationObjectives(locId)
        for _, ob in ipairs(objs) do
            if ob.rule == "reality_marble" then
                lockedLocations[locId] = true
                table.insert(alerts, "【" .. FD.LOCATIONS[locId].name .. "】存在[固有结界]：禁特殊攻击且禁止移动进出！")
            end
        end
    end

    -- Also detect any unbound Figurine standees (e.g. NPCs or unbound opponent pawns) standing anywhere in Miyama / Shinto / MoonCell
    local boundPawnGuids = {}
    for _, c in ipairs(FD.SEAT_ORDER) do
        local pg = FD.state.players[c] and FD.state.players[c].pawnGuid
        if pg then boundPawnGuids[pg] = true end
    end
    local extraCombatants = { Miyama = 0, Shinto = 0, MoonCell = 0 }
    for _, obj in ipairs(getAllObjects()) do
        if obj.type == "Figurine" and not boundPawnGuids[obj.getGUID()] then
            local cl = FD.classifyMapPosition(obj.getPosition())
            if cl and extraCombatants[cl.locId] ~= nil then
                extraCombatants[cl.locId] = extraCombatants[cl.locId] + 1
            end
        end
    end

    return {
        locations = locations,
        groups = groups,
        extraCombatants = extraCombatants,
        alerts = alerts,
        lockedLocations = lockedLocations,
    }
end
