local _, ns = ...

-- Where the herbs and the veins grow, from Wanderer Professions (its public table: GatherJobs, GatherSpots), drawn on the
-- atlas (a layer) and on the minimap (Minimap.lua). One setting, per character, for both (settings.gather, the layer's
-- button and the option are the same switch). Only the trades you have: nothing at all (and no layer offered) with
-- neither herbalism nor mining, or without Wanderer Professions. A trade learned, forgotten or a rank gained is
-- followed from the game's skill event.

local W = Wanderer
local U = W and W.Util

local ATLAS_MOST = 400 -- marks of the atlas on one map (reachable ones first)
local ICONS = { herb = "Interface\\Icons\\Trade_Herbalism", ore = "Interface\\Icons\\Trade_Mining" }
ns.GATHER_ICONS = ICONS
local SIZE = 14

local function Api()
	local found = _G.WandererProfessions
	return type(found) == "table" and found.GatherSpots and found.GatherJobs and found or nil
end

local jobs -- the gathering trades you have (read again when the skills change)
local function Jobs()
	if jobs == nil then
		local api = Api()
		local ok, found = pcall(function() return api and api.GatherJobs() end)
		jobs = ok and type(found) == "table" and found or {}
	end
	return jobs
end

-- The layer can be offered: Wanderer Maps on, Wanderer Professions there, a gathering trade learned.
function ns.GatherAvailable()
	local settings = ns.Settings()
	return settings and settings.enabled and Api() ~= nil and Jobs()[1] ~= nil or false
end

-- The one switch: offered, and not turned off.
function ns.GatherOn()
	local settings = ns.Settings()
	return ns.GatherAvailable() and settings.gather ~= false
end

-- (written in every profile of this character, as the option's check box does)
function ns.GatherToggle()
	if not ns.Settings() then return end
	local function Flip() local settings = ns.Settings() if settings then settings.gather = settings.gather == false end end
	if W and W.ChangeEverywhere then W.ChangeEverywhere(Flip) else Flip() end
	ns.GatherChanged()
end

-- The spots of a map, for your trades: Wanderer Professions' (nothing when it fails).
function ns.GatherSpotsOn(map)
	local api = ns.GatherOn() and map and Api()
	if not api then return {} end
	local ok, list = pcall(api.GatherSpots, map)
	return ok and type(list) == "table" and list or {}
end

local capped = false
function ns.GatherNoCap() capped = false end
function ns.GatherCapped() return capped and ns.GatherOn() end

-- The marks of the atlas on a map, for DrawLayers: the places you can gather first.
function ns.GatherAtlasPins(map)
	capped = false
	local list = {}
	local spots = ns.GatherSpotsOn(map)
	table.sort(spots, function(a, b)
		if a.reachable ~= b.reachable then return a.reachable end
		return false
	end)
	for _, spot in ipairs(spots) do
		if #list >= ATLAS_MOST then capped = true break end
		local line = ("%s %d"):format(spot.job or "", spot.skill or 0)
		list[#list + 1] = { kind = "other", source = "Wanderer", x = spot.x, y = spot.y, title = spot.name, file = ICONS[spot.kind],
			coords = { 0.08, 0.92, 0.08, 0.92 }, size = SIZE, faded = not spot.reachable, alpha = spot.reachable and 0.95 or 0.55, level = 8,
			place = { map = map, x = spot.x, y = spot.y, title = spot.name },
			tip = { spot.name, ns.TipLine(line, spot.reachable and "blue" or "muted") } }
	end
	return list
end

-- What your gathering trades are, as a word: kind and rank of each (a weapon skill or cooking gained is not one).
local signature
local function Signature()
	local parts = {}
	for _, job in ipairs(Jobs()) do parts[#parts + 1] = tostring(job.kind) .. ":" .. tostring(job.rank) end
	table.sort(parts)
	return table.concat(parts, ",")
end

-- A change (the switch, a trade, a rank): the atlas and the minimap draw again.
function ns.GatherChanged()
	jobs = nil
	signature = Signature()
	local window = ns.AtlasFrame and ns.AtlasFrame()
	if window and window:IsShown() and ns.AtlasRefresh then ns.AtlasRefresh() end
	if ns.RefreshMinimap then ns.RefreshMinimap() end
end

-- The game's skills changed: nothing is done unless a gathering trade or its rank did.
function ns.GatherSkillsChanged()
	jobs = nil
	if Signature() ~= signature then ns.GatherChanged() end
end

local soon
local function Skills()
	soon = soon or (U and U.Debounce and U.Debounce(1, ns.GatherSkillsChanged)) or ns.GatherSkillsChanged
	soon()
end
-- (listened to once Wanderer Maps starts, not at load)
function ns.InitGather()
	local events = CreateFrame("Frame")
	events:RegisterEvent("SKILL_LINES_CHANGED")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:SetScript("OnEvent", Skills)
end
