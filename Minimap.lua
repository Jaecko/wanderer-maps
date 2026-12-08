local _, ns = ...

-- The route on the minimap: a pin for each step (numbered, the one followed
-- in gold, the ones done faded), the leg followed as a dotted line from you to
-- its point; what is beyond the minimap's reach sits on its edge, faded. Your
-- notes within its reach (and the radius chosen), small, with their sign, as
-- the world map's filter shows them. The minimap's own zoom and
-- rotation are followed. The pins are placed by HereBeDragons-Pins (BSD, Nevcairiel: the minimap's shape, zoom,
-- rotation, indoors and edge are its work); without it (a test outside the game, a failed load) they are placed
-- by hand, as before.

local W = Wanderer
local U = W and W.Util
-- (the family's gold: its accents)
local GOLD = W and W.Skin and W.Skin.COLORS.gold
local Safe, Clean = U and U.Safe, U and U.Clean

local STEP = 0.1 -- seconds between two looks
local EDGE = 8 -- pixels kept from the minimap's edge
local PIN, DOT, NOTE = 16, 4, 14
local GATHER, GATHER_MOST = 14, 60 -- a spot's pin, and the most shown at once (the nearest)
local NOTE_ALPHA = 0.8
-- The minimap's reach in yards by zoom level (the game's own values), outdoors and indoors.
local RADII = { outdoor = { 233.33, 200, 166.67, 133.33, 100, 66.67 }, indoor = { 150, 120, 90, 60, 40, 25 } }

local REF = "WandererMaps" -- (our entries in HereBeDragons-Pins: all taken away under this one name)
local HBD -- HereBeDragons-Pins when it is loaded (found at init, dropped for good if it ever fails)
local overlay, driver, since = nil, nil, 0
local pins, dots, notePins = {}, {}, {}
local placed = {} -- the pins HereBeDragons holds for us (one entry each, taken away when the pin goes)
local noteOf = {} -- with HereBeDragons: the pin of each note shown
local gatherPins, gatherOf = {}, {} -- the pins of the herbs and veins; with HereBeDragons: the pin of each spot shown
local spots = {} -- each step's world place, read once for each route
local noteSpots = setmetatable({}, { __mode = "k" }) -- each note's world place, read once
local last = {} -- what the last look was drawn for (where you stood, the minimap's turn and reach, the route's version)

local function Radius()
	local zoom = Clean(Safe(Minimap.GetZoom, Minimap)) or 0
	return (Clean(Safe(IsIndoors)) and RADII.indoor or RADII.outdoor)[zoom + 1] or RADII.outdoor[1]
end

-- Pins handed to HereBeDragons ---------------------------------------------------------------------------------

-- A pin handed to HereBeDragons at a world point (once: it moves the pin from then on). instance: the continent.
-- Anything it breaks on: it is dropped and the hand-made placing takes over from the next look.
local Drop
local function Place(pin, wx, wy, instance, edge)
	if pin.placed then return true end
	if not (HBD and wx and wy and instance) then return false end
	pin:Hide()
	local ok, added = pcall(HBD.AddMinimapIconWorld, HBD, REF, pin, instance, wx, wy, edge)
	if not ok then return Drop() end
	if not added then return false end
	pin.placed = true
	placed[pin] = true
	pin:SetFrameLevel(Minimap:GetFrameLevel() + 5)
	return true
end

-- The pin taken away from HereBeDragons (it is hidden with it).
local function Unplace(pin)
	if not pin.placed then return end
	pin.placed = nil
	placed[pin] = nil
	if HBD then pcall(HBD.RemoveMinimapIcon, HBD, REF, pin) end
	-- (HereBeDragons set it on the minimap: back under ours, hidden with it)
	if overlay then pin:SetParent(overlay) end
	pin:Hide()
end

local function Forget()
	for pin in pairs(placed) do
		pin.placed = nil
		if overlay then pin:SetParent(overlay) end
		pin:Hide()
	end
	wipe(placed)
	wipe(noteOf)
	wipe(gatherOf)
	for _, pin in ipairs(notePins) do pin.note = nil end
	for _, pin in ipairs(gatherPins) do pin.spot = nil end
	wipe(last)
end

-- Every pin taken away at once (nothing to show, the route or the notes changed).
local function Clear()
	if not HBD or next(placed) == nil then return end
	pcall(HBD.RemoveAllMinimapIcons, HBD, REF)
	Forget()
end

function Drop()
	if HBD then pcall(HBD.RemoveAllMinimapIcons, HBD, REF) end
	HBD = nil
	Forget()
	return false
end

-- Whether HereBeDragons has put a pin on the minimap's edge (beyond its reach).
local function OnEdge(pin)
	if not (HBD and pin.placed) then return false end
	local ok, edge = pcall(HBD.IsMinimapIconOnEdge, HBD, pin)
	return ok and edge and true or false
end

-- Where a world point falls on the minimap: x, y from its center (pixels), and whether it is within reach. at:
-- where you stand and how the minimap turns, read once for each look ({ x, y, instance, turn, radius, half }).
local function Project(wx, wy, instance, at)
	local angle, distance = ns.VectorFrom(at.x, at.y, at.instance, wx, wy, instance)
	if not angle then return nil end
	angle = angle - at.turn
	local radius, half = at.radius, at.half
	local share = distance / radius
	local within = share <= 1
	local d = math.min(share, 1) * (half - EDGE)
	return -math.sin(angle) * d, math.cos(angle) * d, within
end

-- A pin named under the mouse (pin.tip: its words), the minimap still taking the clicks (a game that cannot let
-- them through: no name, the clicks kept).
local function Named(pin)
	if not pin.SetMouseClickEnabled then return end
	pin:EnableMouse(true)
	pin:SetMouseClickEnabled(false)
	pin:SetScript("OnEnter", function(self)
		if not self.tip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(self.tip, GOLD[1], GOLD[2], GOLD[3])
		GameTooltip:Show()
	end)
	pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Pin(index)
	local pin = pins[index]
	if pin then return pin end
	pin = CreateFrame("Frame", nil, overlay)
	Named(pin)
	pin:SetSize(PIN, PIN)
	pin.icon = pin:CreateTexture(nil, "ARTWORK")
	pin.icon:SetAllPoints()
	pin.number = pin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	pin.number:SetPoint("CENTER", pin, "CENTER", 0, 1)
	pins[index] = pin
	return pin
end

local function Dot(index)
	local dot = dots[index]
	if dot then return dot end
	dot = overlay:CreateTexture(nil, "ARTWORK")
	dot:SetSize(DOT, DOT)
	dot:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.8)
	dots[index] = dot
	return dot
end

-- How far notes show on the minimap, in yards (the option; at most the minimap's own reach).
local NOTE_RADIUS = 250
function ns.NoteRadius()
	local settings = ns.Settings()
	return tonumber(settings and settings.noteRadius) or NOTE_RADIUS
end

local function NewNotePin()
	local pin = CreateFrame("Frame", nil, overlay)
	Named(pin)
	pin:SetSize(NOTE, NOTE)
	pin.icon = pin:CreateTexture(nil, "ARTWORK")
	pin.icon:SetAllPoints()
	notePins[#notePins + 1] = pin
	return pin
end

local function DressNote(pin, note)
	if pin.key ~= (note.icon or "place") then
		pin.key = note.icon or "place"
		ns.NoteIcon(pin.icon, note.icon)
	end
	pin.tip = note.title
	pin:SetAlpha(NOTE_ALPHA)
end

-- With HereBeDragons: the pin of a note near enough, put once where the note is (it hides it beyond the minimap).
local function PlaceNote(note, spot, at)
	local pin = noteOf[note]
	if not pin then
		for _, free in ipairs(notePins) do
			if not free.note then pin = free break end
		end
		pin = pin or NewNotePin()
		if not Place(pin, spot[1], spot[2], spot[3] or at.instance, false) then return false end
		pin.note = note
		noteOf[note] = pin
	end
	DressNote(pin, note)
	return true
end

-- Your notes within the minimap's reach and the radius chosen, as the world map's filter shows them (none on its
-- edge: only those around you).
local function Notes(at)
	local count = 0
	-- (with HereBeDragons the minimap's own reach is its work: only the radius chosen is kept here)
	local reach = HBD and ns.NoteRadius() or math.min(at.radius, ns.NoteRadius())
	local kept = HBD and {} or nil
	for _, note in ipairs(ns.Notes()) do
		local spot = noteSpots[note]
		if not spot then
			spot = { ns.WorldOf(note.map, note.x, note.y) }
			noteSpots[note] = spot
		end
		-- (the same continent, within the radius: placed)
		local near = spot[1] and (spot[3] == nil or at.instance == nil or spot[3] == at.instance) and ns.NoteShown(note)
			and (spot[1] - at.x) ^ 2 + (spot[2] - at.y) ^ 2 <= reach * reach
		if near and kept then
			if PlaceNote(note, spot, at) then kept[note] = true end
		elseif near then
			local x, y, within = Project(spot[1], spot[2], spot[3], at)
			if x and within then
				count = count + 1
				local pin = notePins[count] or NewNotePin()
				DressNote(pin, note)
				pin:ClearAllPoints()
				pin:SetPoint("CENTER", Minimap, "CENTER", x, y)
				pin:Show()
			end
		end
	end
	if kept then
		-- (the notes gone out of reach, hidden or deleted: their pins taken away, one entry each)
		for note, pin in pairs(noteOf) do
			if not kept[note] then
				noteOf[note] = nil
				pin.note = nil
				Unplace(pin)
			end
		end
		return
	end
	for index = count + 1, #notePins do notePins[index]:Hide() end
end

-- The herbs and veins of your trades around you (Gather.lua), the nearest ones, small, grayed when your rank cannot gather
-- them yet. Their world places are read once for each map.
local gatherMap, gatherList, gatherSaid -- (said: the cap, told once for the session)
local function NewGatherPin()
	local pin = CreateFrame("Frame", nil, overlay)
	Named(pin)
	pin:SetSize(GATHER, GATHER)
	pin.icon = pin:CreateTexture(nil, "ARTWORK")
	pin.icon:SetAllPoints()
	pin.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	gatherPins[#gatherPins + 1] = pin
	return pin
end

local function DressGather(pin, spot)
	pin.icon:SetTexture(ns.GATHER_ICONS[spot.kind])
	pin.icon:SetDesaturated(not spot.reachable)
	pin:SetAlpha(spot.reachable and 0.95 or 0.55)
	pin.tip = ("%s (%s %d)"):format(spot.name or "?", spot.job or "", spot.skill or 0)
end

local function GatherSpots()
	local map = Clean(Safe(C_Map.GetBestMapForUnit, "player"))
	if map ~= gatherMap or not gatherList then
		gatherMap, gatherList = map, {}
		for _, spot in ipairs(map and ns.GatherSpotsOn(map) or {}) do
			local wx, wy, instance = ns.WorldOf(map, spot.x, spot.y)
			if wx then
				spot.world = { wx, wy, instance }
				gatherList[#gatherList + 1] = spot
			end
		end
	end
	return gatherList
end

local function Gathering(at)
	local near = {}
	if ns.GatherOn() then
		for _, spot in ipairs(GatherSpots()) do
			local w = spot.world
			local d = (w[1] - at.x) ^ 2 + (w[2] - at.y) ^ 2
			if (w[3] == nil or at.instance == nil or w[3] == at.instance) and d <= at.radius * at.radius then
				near[#near + 1] = { spot = spot, d = d }
			end
		end
	end
	table.sort(near, function(a, b) return a.d < b.d end)
	-- (more than the most: said once for the map, never silently)
	if #near > GATHER_MOST then
		if not gatherSaid then
			gatherSaid = true
			if W and W.Print then W.Print(ns.L.GATHER_MINIMAP_CAPPED) end
		end
		for index = #near, GATHER_MOST + 1, -1 do near[index] = nil end
	end
	local kept = HBD and {} or nil
	local count = 0
	for _, item in ipairs(near) do
		local spot = item.spot
		local w = spot.world
		if kept then
			local pin = gatherOf[spot]
			if not pin then
				for _, free in ipairs(gatherPins) do
					if not free.spot then pin = free break end
				end
				pin = pin or NewGatherPin()
				if Place(pin, w[1], w[2], w[3] or at.instance, false) then
					pin.spot = spot
					gatherOf[spot] = pin
				else
					pin = nil
				end
			end
			if pin then
				DressGather(pin, spot)
				kept[spot] = true
			end
		else
			local x, y = Project(w[1], w[2], w[3], at)
			if x then
				count = count + 1
				local pin = gatherPins[count] or NewGatherPin()
				DressGather(pin, spot)
				pin:ClearAllPoints()
				pin:SetPoint("CENTER", Minimap, "CENTER", x, y)
				pin:Show()
			end
		end
	end
	if kept then
		-- (the spots out of reach now: their pins taken away, one entry each)
		for spot, pin in pairs(gatherOf) do
			if not kept[spot] then
				gatherOf[spot] = nil
				pin.spot = nil
				Unplace(pin)
			end
		end
		return
	end
	for index = count + 1, #gatherPins do gatherPins[index]:Hide() end
end

-- Anything to show on the minimap (the option on, a step or a note): else the look sleeps.
local function Wanted()
	local settings = ns.Settings()
	return settings and settings.enabled and settings.minimap and (ns.Route().steps[1] ~= nil or ns.Notes()[1] ~= nil or ns.GatherOn()) or false
end

-- Nothing to show now: the overlay hidden, and the pins taken away from HereBeDragons.
local function Off()
	Clear()
	overlay:Hide()
end

-- A step's pin, faded as the step asks: done, beyond the minimap's reach (on its edge), or the one followed.
local function FadeStep(pin, step, current)
	pin:SetAlpha(step.done and 0.35 or (current or not OnEdge(pin)) and 1 or 0.55)
end

local function Look()
	local route = ns.Route()
	if not (Wanted() and Minimap:IsVisible()) then return Off() end
	-- (where you stand, the facing and the minimap's turning read once for every point; nowhere: nothing shown)
	local px, py, here = ns.Here()
	if not px then return Off() end
	overlay:Show()
	local turn = Clean(Safe(GetCVar, "rotateMinimap")) == "1" and (Clean(Safe(GetPlayerFacing)) or 0) or 0
	local radius, half = Radius(), Minimap:GetWidth() / 2
	-- (nothing moved and nothing changed since the last look: the pins stand where they are)
	local drawn = last
	if drawn.x == px and drawn.y == py and drawn.instance == here and drawn.turn == turn and drawn.radius == radius
		and drawn.half == half and drawn.version == ns.version then
		-- (HereBeDragons moves the pins on its own: only their fading follows where its edge falls)
		if HBD then
			for index, step in ipairs(route.steps) do
				if pins[index] and pins[index].placed then FadeStep(pins[index], step, index == route.current) end
			end
		end
		return
	end
	drawn.x, drawn.y, drawn.instance, drawn.turn, drawn.radius, drawn.half, drawn.version = px, py, here, turn, radius, half, ns.version
	local at = { x = px, y = py, instance = here, turn = turn, radius = radius, half = half }
	Notes(at)
	Gathering(at)
	-- The steps.
	for index, step in ipairs(route.steps) do
		local pin = Pin(index)
		spots[index] = spots[index] or { ns.WorldOf(step.map, step.x, step.y) }
		local wx, wy, instance = unpack(spots[index])
		local x, y, within
		local current = index == route.current
		local placedNow
		if HBD then
			-- (HereBeDragons places it, on the edge when beyond the minimap, nothing on another continent)
			placedNow = wx and Place(pin, wx, wy, instance or here, true)
		elseif wx then
			x, y, within = Project(wx, wy, instance, at)
		end
		if x or placedNow then
			ns.StepIcon(pin.icon, current)
			pin.number:SetText(tostring(index))
			pin.tip = index .. ". " .. (ns.StepWords and ns.StepWords(step) or step.title or "")
			if placedNow then
				FadeStep(pin, step, current)
			else
				pin:SetAlpha(step.done and 0.35 or (within or current) and 1 or 0.55)
				pin:ClearAllPoints()
				pin:SetPoint("CENTER", Minimap, "CENTER", x, y)
				pin:Show()
			end
		else
			Unplace(pin)
			pin:Hide()
		end
	end
	for index = #route.steps + 1, #pins do
		Unplace(pins[index])
		pins[index]:Hide()
	end
	-- The leg followed: a dotted line from you to its point (the step itself when no leg).
	local leg = ns.CurrentLeg()
	local step = ns.CurrentStep()
	local wx, wy, instance
	if leg then
		wx, wy, instance = leg.wx, leg.wy, leg.instance
	elseif step and spots[route.current] then
		wx, wy, instance = unpack(spots[route.current])
	end
	local x, y
	if wx then x, y = Project(wx, wy, instance, at) end
	-- (its dots as its length asks: the minimap's reach over its pixels is its scale; its two ends always)
	local count = 0
	if x then
		local spaces = ns.DotSpaces(math.sqrt(x * x + y * y), radius / math.max(1, half - EDGE))
		for index = 0, spaces do
			local share = index / spaces
			local dot = Dot(index + 1)
			dot:ClearAllPoints()
			dot:SetPoint("CENTER", Minimap, "CENTER", x * share, y * share)
			dot:Show()
		end
		count = spaces + 1
	end
	for index = count + 1, #dots do dots[index]:Hide() end
end

-- Drawn again (the route, the notes or the options changed); the look runs only while there is something to show.
function ns.RefreshMinimap()
	if not overlay then return end
	wipe(spots)
	for note in pairs(noteSpots) do noteSpots[note] = nil end
	for _, pin in ipairs(notePins) do pin.key = nil end
	gatherList = nil
	-- (the pins put again where the route and the notes now are)
	Clear()
	wipe(last)
	since = STEP
	Look()
	driver:SetShown(Wanted())
end

function ns.InitMinimap()
	if not Minimap then return end
	-- (HereBeDragons-Pins, loaded by Libs/embeds.xml; missing: the pins are placed by hand)
	local stub = rawget(_G, "LibStub")
	HBD = stub and stub("HereBeDragons-Pins-2.0", true) or nil
	if HBD and not (HBD.AddMinimapIconWorld and HBD.RemoveMinimapIcon and HBD.RemoveAllMinimapIcons and HBD.IsMinimapIconOnEdge) then HBD = nil end
	overlay = CreateFrame("Frame", "WandererMapsMinimap", Minimap)
	overlay:SetAllPoints()
	overlay:SetFrameLevel(Minimap:GetFrameLevel() + 5)
	-- (its own frame: the overlay hidden with the minimap is shown again by the next look)
	driver = CreateFrame("Frame")
	driver:SetScript("OnUpdate", function(_, elapsed)
		since = since + elapsed
		if since < STEP then return end
		since = 0
		Look()
	end)
	ns.OnChanged(ns.RefreshMinimap)
	ns.RefreshMinimap()
end
