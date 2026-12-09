-- BroccoliBIS: where a dungeon's entrance is, as lines to copy.
--
-- The exact spot comes from ForeverDungeonJournal when it is installed: it keeps every dungeon's
-- entrance (map id and x, y) in ForeverDungeonJournal_NS.DB[<dungeon>].entrance. It is only read
-- here, at run time; nothing of it is copied. Without that addon a line says the zone, from the
-- small table below.
local ADDON, ns = ...
local try = ns.try

-- the journal's names where they are not ours, and dungeons with two ways in
local JOURNAL_NAMES = {
	["Stratholme"] = { "Stratholme: Living", "Stratholme: Undead" },
}
local MAIN_DOOR = { ["Stratholme: Living"] = "main gate", ["Stratholme: Undead"] = "service entrance" }

-- the zone of each classic dungeon (and the Forever ones we know), for when the journal is missing
local ZONE = {
	["Ragefire Chasm"] = "Orgrimmar", ["Wailing Caverns"] = "The Barrens", ["The Deadmines"] = "Westfall",
	["Shadowfang Keep"] = "Silverpine Forest", ["Blackfathom Deeps"] = "Ashenvale", ["The Stockade"] = "Stormwind City",
	["Gnomeregan"] = "Dun Morogh", ["Razorfen Kraul"] = "The Barrens",
	["Scarlet Monastery: Graveyard"] = "Tirisfal Glades", ["Scarlet Monastery: Library"] = "Tirisfal Glades",
	["Scarlet Monastery: Armory"] = "Tirisfal Glades", ["Scarlet Monastery: Cathedral"] = "Tirisfal Glades",
	["Razorfen Downs"] = "The Barrens", ["Uldaman"] = "Badlands", ["Zul'Farrak"] = "Tanaris", ["Maraudon"] = "Desolace",
	["Sunken Temple"] = "Swamp of Sorrows", ["Blackrock Depths"] = "Blackrock Mountain",
	["Lower Blackrock Spire"] = "Blackrock Mountain", ["Upper Blackrock Spire"] = "Blackrock Mountain",
	["Dire Maul: East"] = "Feralas", ["Dire Maul: West"] = "Feralas", ["Dire Maul: North"] = "Feralas",
	["Scholomance"] = "Western Plaguelands", ["Stratholme"] = "Eastern Plaguelands",
	["Excavation Site: Wetlands"] = "Wetlands", ["Alcaz Prison"] = "Dustwallow Marsh",
	["Molten Core"] = "Blackrock Mountain", ["Blackwing Lair"] = "Blackrock Mountain", ["Onyxia's Lair"] = "Dustwallow Marsh",
	["Zul'Gurub"] = "Stranglethorn Vale", ["Ruins of Ahn'Qiraj"] = "Silithus", ["Temple of Ahn'Qiraj"] = "Silithus",
	["Naxxramas"] = "Eastern Plaguelands", ["World Bosses"] = "Azshara, Blasted Lands, Duskwood, Ashenvale, Feralas, The Hinterlands",
}

local function mapName(id)
	local info = C_Map and try(C_Map.GetMapInfo, id)
	return type(info) == "table" and info.name or nil
end

-- { { text = the line to copy, detail, map, x, y, name } } for a dungeon
function ns.Locations(d)
	local out = {}
	local fdj = _G.ForeverDungeonJournal_NS
	local db = type(fdj) == "table" and type(fdj.DB) == "table" and fdj.DB or nil
	if db then
		for _, key in ipairs(JOURNAL_NAMES[d.name] or { d.name }) do
			local e = type(db[key]) == "table" and db[key].entrance
			if type(e) == "table" and e.mapID and e.x and e.y then
				local name = d.name .. (MAIN_DOOR[key] and (" (" .. MAIN_DOOR[key] .. ")") or "")
				local zone = mapName(e.mapID)
				local x, y = e.x * 100, e.y * 100
				local where = zone and ("%s %.1f, %.1f"):format(zone, x, y) or ("%.1f, %.1f"):format(x, y)
				out[#out + 1] = {
					text = ("/way #%d %.1f %.1f %s"):format(e.mapID, x, y, name),
					detail = (zone and (zone .. ": ") or "") .. (e.detail or ""),
					map = e.mapID, x = e.x, y = e.y, name = name, zone = zone, how = e.detail,
					door = MAIN_DOOR[key],
					forms = {},
				}
				-- the same place, in every form it can be copied in (no gaps: a form that
				-- does not apply is left out, not left empty)
				local forms = out[#out].forms
				forms[#forms + 1] = { "TomTom, by map id", ("/way #%d %.1f %.1f %s"):format(e.mapID, x, y, name) }
				if zone then forms[#forms + 1] = { "TomTom, by zone name", ("/way %s %.1f %.1f %s"):format(zone, x, y, name) } end
				forms[#forms + 1] = { "Coordinates", where }
				forms[#forms + 1] = { "A line for the chat", ("%s: %s"):format(name, where) }
				if e.detail and e.detail ~= "" then forms[#forms + 1] = { "How to get in", e.detail } end
			end
		end
	end
	if #out == 0 then
		local zone = ZONE[d.name]
		out[1] = {
			text = d.name .. (zone and (", " .. zone) or ""),
			detail = "The exact spot shows here when ForeverDungeonJournal is installed.",
			forms = { { "Where it is", d.name .. (zone and (", " .. zone) or "") } },
		}
	end
	return out
end
