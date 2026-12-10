-- BroccoliBIS: reads every dungeon drop (Data.lua), keeps the ones your class can wear, scores
-- them for your spec (Rules.lua) and ranks them per slot. The window is UI.lua; this file also
-- has the console, /bis.
local ADDON, ns = ...

local function try(f, ...)
	if type(f) ~= "function" then return nil end
	local ok, a, b, c, d, e, f2, g, h, i, j, k, l, m = pcall(f, ...)
	if ok then return a, b, c, d, e, f2, g, h, i, j, k, l, m end
	return nil
end
ns.try = try

local function say(msg) print("|cffd9a441Broccoli BIS|r: " .. tostring(msg)) end
ns.ICON = "Interface\\AddOns\\" .. ADDON .. "\\icon"    -- the addon's own icon (icon.tga): window, minimap button, TOC
ns.Print = say

local itemInfoFn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
local itemStatsFn = (C_Item and C_Item.GetItemStats) or GetItemStats
local itemIconFn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
local requestFn = C_Item and C_Item.RequestLoadItemDataByID

-- ---------------------------------------------------------------- the drops ----
-- SOURCE[item id] = { dungeon, boss }: where an item drops (the first boss that has it)
ns.SOURCE, ns.ALL = {}, {}
for di, d in ipairs(ns.DUNGEONS) do
	for bi, b in ipairs(d.bosses) do
		for _, id in ipairs(b.items) do
			if not ns.SOURCE[id] then
				ns.SOURCE[id] = { dungeon = d, boss = b, di = di, bi = bi }
				ns.ALL[#ns.ALL + 1] = id
			end
		end
	end
end

-- ---------------------------------------------------------------- the player ----
local function db() BroccoliBISCharDB = BroccoliBISCharDB or {} return BroccoliBISCharDB end
ns.db = db

-- your own class
function ns.PlayerClass()
	local _, file = try(UnitClass, "player")
	return ns.SPECS[file or ""] and file or "WARRIOR"
end

-- the class being looked at: your own, or any other picked in the window (for a friend, an alt)
function ns.Class()
	local c = db().viewClass
	if c and ns.SPECS[c] then return c end
	return ns.PlayerClass()
end

function ns.SetClass(file)
	if not ns.SPECS[file] then return false end
	db().viewClass = (file ~= ns.PlayerClass()) and file or nil
	ns.Dirty()
	return true
end

-- the spec, kept per class
function ns.Spec()
	local class = ns.Class()
	local specs = ns.SPECS[class]
	local d = db()
	if type(d.specs) ~= "table" then d.specs = {} end
	if d.spec and not d.specs[ns.PlayerClass()] then d.specs[ns.PlayerClass()] = d.spec end   -- the old single setting
	d.spec = nil
	local i = d.specs[class] or 1
	if not specs[i] then i = 1 end
	return specs[i], i, specs
end

function ns.SetSpec(i)
	local class = ns.Class()
	local specs = ns.SPECS[class]
	if specs[i] then
		ns.Spec()                                   -- makes sure the table is there
		db().specs[class] = i
		ns.Dirty()
	end
end

-- ---------------------------------------------------------------- one item ----
-- name, link, quality, item level, level to wear, equip location, icon, class id, subclass id;
-- nil while the game has not loaded the item yet (it is asked for, and comes later)
local infoCache, statCache = {}, {}
function ns.Info(id)
	local known = infoCache[id]
	if known then return known end
	local name, link, quality, ilvl, minLevel, _, _, _, loc, icon, _, classID, subID = try(itemInfoFn, id)
	if not name then return nil end
	known = { id = id, name = name, link = link, quality = quality or 1, ilvl = ilvl or 0, minLevel = minLevel or 0,
		loc = loc, icon = icon or try(itemIconFn, id), classID = classID, subID = subID }
	infoCache[id] = known                              -- kept: the game's answer for an item does not change
	return known
end

local function canWear(info, class)
	local wear = ns.WEAR[class]
	if info.classID == 2 then return wear.weapon[info.subID] == true end
	if info.classID == 4 then
		if info.loc == "INVTYPE_CLOAK" then return true end            -- every cloak is cloth: everyone wears it
		return wear.armor[info.subID] == true
	end
	return false
end

-- an item's stats, by the short names of Rules.lua
function ns.Stats(id)
	if statCache[id] then return statCache[id] end
	local raw = try(itemStatsFn, "item:" .. id)
	if type(raw) ~= "table" then return nil end
	local out = {}
	for key, value in pairs(raw) do
		for _, pair in ipairs(ns.STAT_KEYS) do
			if tostring(key):find(pair[1], 1, true) then
				out[pair[2]] = (out[pair[2]] or 0) + (tonumber(value) or 0)
				break
			end
		end
	end
	statCache[id] = out
	return out
end

-- how good an item is for a spec: its stats times the spec's weights; nil when it is not for you
function ns.Score(id, spec, class)
	local info = ns.Info(id)
	if not info or not info.loc or not ns.SLOT_OF[info.loc] then return nil, info end
	if not canWear(info, class) then return nil, info end
	local stats = ns.Stats(id)
	if not stats then return nil, info end
	local w, score = spec[2], 0
	for stat, value in pairs(stats) do
		local weight = w[stat] or 0
		if stat == "dps" and class == "HUNTER" and ns.SLOT_OF[info.loc].key ~= "ranged" then weight = weight * 0.2 end
		score = score + weight * value
	end
	if score <= 0 then return nil, info end
	return score, info
end

-- ---------------------------------------------------------------- where from ----
-- what the best is chosen from: dungeons and raids (nil), only dungeons, or only raids
ns.SOURCES = { { nil, "Both", "dungeons and raids" }, { "dungeons", "Dungeons", "dungeons" }, { "raids", "Raids", "raids" } }
local function source()
	if db().mode == "raid" then return "raids" end
	if db().mode ~= "gear" then return "dungeons" end              -- BY DUNGEON and IMPROVE
	return db().source
end
ns.Source = source

function ns.InSource(d)
	local s = source()
	if s == "dungeons" then return not d.raid end
	if s == "raids" then return d.raid and true or false end
	return true
end
function ns.SourceWords()
	for _, s in ipairs(ns.SOURCES) do if s[1] == source() then return s[3] end end
	return "dungeons and raids"
end
function ns.SetSource(s)
	db().source = (s == "dungeons" or s == "raids") and s or nil
	ns.Dirty()
end

-- ---------------------------------------------------------------- the ranking ----
-- ns.best[slot key] = { { id, score, info, src }, ... } best first, for this spec
-- ns.rank[item id] = its place in its slot (1 = best; for rings, trinkets and one-hands 1 and 2)
ns.best, ns.rank, ns.loaded = {}, {}, 0
function ns.Rank()
	local spec = ns.Spec()
	local class = ns.Class()
	local onlyLevel = db().onlyLevel
	local level = try(UnitLevel, "player") or 60
	local best, rank, loaded = {}, {}, 0
	for _, s in ipairs(ns.SLOTS) do best[s.key] = {} end
	for _, id in ipairs(ns.ALL) do
		local score, info = ns.Score(id, spec, class)
		if info then loaded = loaded + 1 end
		if score and not (onlyLevel and info.minLevel > level) and ns.InSource(ns.SOURCE[id].dungeon) then
			local list = best[ns.SLOT_OF[info.loc].key]
			list[#list + 1] = { id = id, score = score, info = info, src = ns.SOURCE[id] }
		end
	end
	for _, s in ipairs(ns.SLOTS) do
		local list = best[s.key]
		table.sort(list, function(a, b)
			if a.score ~= b.score then return a.score > b.score end
			return a.id < b.id
		end)
		for i, e in ipairs(list) do rank[e.id] = i end
	end
	ns.best, ns.rank, ns.loaded = best, rank, loaded
	return best
end

-- ---------------------------------------------------------------- IMPROVE ----
-- (George, 2026-12-10: "a new function that will read my character and suggest change on piece of the gear
-- from dungeon to improve. A new button, IMPROVE") Your own class and spec (not the one looked at), what
-- you wear now, slot by slot, scored the same way (its stats, with a random suffix's, times the spec's
-- weights), against the best dungeon drop you can wear at your level. A suggestion only when it is better.
-- Rings and trinkets: two slots, two different items, never the one you already wear in the other slot.
local INV = {                                       -- the character's slots: inventory id, slot key(s) to choose from
	{ 1, "head" }, { 2, "neck" }, { 3, "shoulder" }, { 15, "back" }, { 5, "chest" }, { 9, "wrist" }, { 10, "hands" },
	{ 6, "waist" }, { 7, "legs" }, { 8, "feet" }, { 11, "finger" }, { 12, "finger" }, { 13, "trinket" }, { 14, "trinket" },
	{ 16, "main" }, { 17, "off" }, { 18, "ranged" },
}
ns.INV = INV
local INV_NAMES = { [1] = "Head", [2] = "Neck", [3] = "Shoulders", [15] = "Back", [5] = "Chest", [9] = "Wrists", [10] = "Hands",
	[6] = "Waist", [7] = "Legs", [8] = "Feet", [11] = "Ring 1", [12] = "Ring 2", [13] = "Trinket 1", [14] = "Trinket 2",
	[16] = "Main hand", [17] = "Off hand", [18] = "Ranged" }
ns.INV_NAMES = INV_NAMES

-- your own spec (kept per class), whichever class the window looks at
function ns.OwnSpec()
	local class = ns.PlayerClass()
	local specs = ns.SPECS[class]
	local d = db()
	local i = type(d.specs) == "table" and d.specs[class] or 1
	return specs[i] or specs[1], class
end

-- a worn item's score from its link (its own stats, a random suffix's too), with the spec's weights
local linkStats = {}
function ns.ScoreLink(link, spec, class)
	if type(link) ~= "string" then return 0 end
	local st = linkStats[link]
	if not st then
		local raw = try(itemStatsFn, link)
		st = {}
		if type(raw) == "table" then
			for key, value in pairs(raw) do
				for _, pair in ipairs(ns.STAT_KEYS) do
					if tostring(key):find(pair[1], 1, true) then st[pair[2]] = (st[pair[2]] or 0) + (tonumber(value) or 0); break end
				end
			end
		end
		linkStats[link] = st
	end
	local w, score = spec[2], 0
	for stat, value in pairs(st) do score = score + (w[stat] or 0) * value end
	return math.max(0, score)
end

-- the best dungeon drops for you, per slot key, at your level: { { id, score, info, src }, ... } best first
local function ownBest(spec, class, level)
	local best = {}
	for _, s in ipairs(ns.SLOTS) do best[s.key] = {} end
	for _, id in ipairs(ns.ALL) do
		local src = ns.SOURCE[id]
		if not src.dungeon.raid then
			local score, info = ns.Score(id, spec, class)
			if score and info.minLevel <= level then
				local list = best[ns.SLOT_OF[info.loc].key]
				list[#list + 1] = { id = id, score = score, info = info, src = src }
			end
		end
	end
	for _, list in pairs(best) do
		table.sort(list, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.id < b.id end)
	end
	return best
end

local function itemIdOf(link) return link and tonumber(link:match("item:(%d+)")) or nil end

-- what to change: { { slot, name, now = { link, name, score } or nil, get = entry, gain, pct } } biggest gain first
-- (1.3.0; George, 2026-12-10: "when i click improve, a page will appear for me to select stats if i want or just
-- show suggested like now") How gear is judged: "suggested" (the spec's own weights) or "mine" (the stats George
-- ticked, each worth the same; weapon DPS counted at 2 a point). Kept in the character's settings.
ns.IMPROVE_STATS = { "str", "agi", "sta", "int", "spi", "ap", "rap", "crit", "hit", "haste", "sp", "heal", "mp5", "def", "dodge", "parry", "block", "armor", "dps" }
function ns.ImproveJudge()
	local d = db()
	if d.improveBy == "mine" and type(d.improveStats) == "table" and next(d.improveStats) then
		local w = {}
		for k in pairs(d.improveStats) do w[k] = (k == "dps") and 2 or (k == "armor" and 0.05 or 1) end
		local names = {}
		for _, k in ipairs(ns.IMPROVE_STATS) do if d.improveStats[k] then names[#names + 1] = ns.STAT_NAMES[k] or k end end
		return { "your stats", w }, table.concat(names, ", ")
	end
	return nil
end

function ns.Improve()
	local spec, class = ns.OwnSpec()
	local custom = ns.ImproveJudge()
	if custom then spec = custom end
	local level = try(UnitLevel, "player") or 60
	local best = ownBest(spec, class, level)
	local worn, wornIds = {}, {}
	for _, slot in ipairs(INV) do
		local link = try(GetInventoryItemLink, "player", slot[1])
		if link then
			worn[slot[1]] = { link = link, score = ns.ScoreLink(link, spec, class), id = itemIdOf(link) }
			wornIds[itemIdOf(link) or 0] = true
			local info = ns.Info(itemIdOf(link) or 0)
			worn[slot[1]].name = info and info.name or link:match("%[(.-)%]") or "?"
			worn[slot[1]].loc = info and info.loc
		end
	end
	local function choices(slotId, key)
		if key == "main" then
			local w = worn[16]
			if w and w.loc == "INVTYPE_2HWEAPON" then return { best.twohand } end
			return { best.onehand, best.mainhand, best.twohand }
		elseif key == "off" then
			local m = worn[16]
			if m and m.loc == "INVTYPE_2HWEAPON" then return {} end            -- a two-hander: no off hand
			return { best.offhand }
		end
		return { best[key] }
	end
	local taken, out = {}, {}
	for _, slot in ipairs(INV) do
		local id, key = slot[1], slot[2]
		local now = worn[id]
		local nowScore = now and now.score or 0
		local pick
		for _, list in ipairs(choices(id, key)) do
			for _, e in ipairs(list or {}) do
				if not taken[e.id] and not wornIds[e.id] then
					if not pick or e.score > pick.score then pick = e end
					break
				end
			end
		end
		if pick and pick.score > nowScore + 0.5 then
			taken[pick.id] = true
			out[#out + 1] = { slot = id, name = INV_NAMES[id], now = now, get = pick, gain = pick.score - nowScore,
				pct = nowScore > 0 and math.floor((pick.score / nowScore - 1) * 100 + 0.5) or nil }
		end
	end
	table.sort(out, function(a, b) return a.gain > b.gain end)
	return out, spec, class
end

-- the slot an item is the best in, or nil ("BiS" in the window)
function ns.IsBest(id)
	local r = ns.rank[id]
	if not r then return false end
	local info = ns.Info(id)
	local slot = info and ns.SLOT_OF[info.loc]
	return slot and r <= (slot.n or 1) or false
end

-- Quiet with other addons (George, 2026-11-29: RestedXP misbehaved next to it). At login this
-- addon does nothing but build its window. The item data is asked of the game only once the
-- window is first opened, 40 items every quarter of a second (about 20 seconds for all), and the
-- event that answers it (GET_ITEM_INFO_RECEIVED, which other addons listen to as well) is only
-- watched while that runs. Re-ranking happens only while the window is open.
local loader = CreateFrame("Frame")
local nextAsk, asking, wait = 1, false, 0
local BATCH, EVERY = 40, 0.25
-- (1.2.0; George, 2026-12-10: "proper preloader so when i open the app it doesnt lag for a moment") The
-- heavy part of a first opening was reading every drop's stats (GetItemStats, about 3,000 items) inside
-- one frame. Now it is done ahead, in the background: 20 s after login, a few items at a time (never in
-- combat), first asking the game for the items, then reading the stats of every item the game has handed
-- over (kept: ns.Stats). The window opened before that shows a progress bar and asks faster.
local QUIET_BATCH, QUIET_EVERY = 12, 0.4             -- in the background: gentle with other addons
local statsAt = 1                                    -- the stats pass, behind the asking
local quiet = false
local function loading(_, elapsed)
	wait = wait - (elapsed or EVERY)
	if wait > 0 then return end
	wait = quiet and QUIET_EVERY or EVERY
	if InCombatLockdown and InCombatLockdown() then return end   -- nothing heavy in a fight
	local n, batch = 0, quiet and QUIET_BATCH or BATCH
	while nextAsk <= #ns.ALL and n < batch do
		local id = ns.ALL[nextAsk]
		if not try(itemInfoFn, id) and requestFn then try(requestFn, id) end
		nextAsk, n = nextAsk + 1, n + 1
	end
	-- the stats of what has come, a few at a time (an item not handed over yet is looked at again later)
	local m = 0
	while statsAt < nextAsk and m < batch * 2 do
		local id = ns.ALL[statsAt]
		if ns.Info(id) then ns.Stats(id); statsAt = statsAt + 1
		elseif nextAsk > #ns.ALL and (loader.lastAt or 0) > 0 and GetTime and GetTime() - loader.lastAt > 3 then
			statsAt = statsAt + 1                        -- (1.3.1) asked long ago and never handed over: past it (stuck at 99% before)
		else break end
		m = m + 1
	end
	if nextAsk > #ns.ALL and not loader.lastAt and GetTime then loader.lastAt = GetTime() end
	if nextAsk > #ns.ALL and statsAt > #ns.ALL then
		loader:SetScript("OnUpdate", nil)
		if C_Timer and C_Timer.After then
			C_Timer.After(5, function() asking = false; try(loader.UnregisterEvent, loader, "GET_ITEM_INFO_RECEIVED"); ns.Dirty() end)
		end
	end
end
loader:SetScript("OnEvent", function() ns.Dirty() end)
function ns.Loading() return asking end
-- how far the preloading is, 0 to 1, and whether it is done
function ns.Ready()
	local total = math.max(1, #ns.ALL)
	local p = (math.min(nextAsk - 1, total) + math.min(statsAt - 1, total)) / (2 * total)
	return p >= 1, p
end

-- on demand: ask the game for these items now, ahead of the rest (a dungeon page, an item page)
function ns.RequestNow(ids)
	local any = false
	for _, id in ipairs(ids or {}) do
		if not try(itemInfoFn, id) and requestFn then try(requestFn, id); any = true end
	end
	if any then try(loader.RegisterEvent, loader, "GET_ITEM_INFO_RECEIVED") end
	return any
end

-- quietly: the background preload at login; not quietly: the window is open, faster
function ns.Warm(quietly)
	quiet = quietly and true or false
	if nextAsk > #ns.ALL and statsAt > #ns.ALL then return end
	if asking then return end
	asking = true
	try(loader.RegisterEvent, loader, "GET_ITEM_INFO_RECEIVED")
	loader:SetScript("OnUpdate", loading)
end

-- re-rank a moment after the game hands items over (they come in bursts); only while it is open
local pending = false
function ns.Dirty()
	if pending then return end
	if ns.IsOpen and not ns.IsOpen() then return end
	if ns.veil and ns.veil:IsShown() then return end     -- the preloader shows; it re-ranks once at the end (1.2.0)
	pending = true
	local function go()
		pending = false
		ns.Rank()
		if ns.Refresh then ns.Refresh() end
	end
	if C_Timer and C_Timer.After then C_Timer.After(ns.Loading() and 1.5 or 0.2, go) else go() end
end

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_LEVEL_UP" }) do try(events.RegisterEvent, events, e) end
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_LOGIN" then
		BroccoliBISDB = BroccoliBISDB or {}
		if ns.BuildUI then ns.BuildUI() end              -- nothing else at login...
		-- ...but 20 s later the items start to come, quietly, so the window opens without a stall (1.2.0)
		if C_Timer and C_Timer.After then C_Timer.After(20, function() ns.Warm(true) end) end
		return
	end
	ns.Dirty()
end)

-- ---------------------------------------------------------------- the console ----
local function find(list, text, field)
	text = (text or ""):lower()
	if text == "" then return nil end
	for i, x in ipairs(list) do
		if (field and x[field] or x[1]):lower() == text then return x, i end
	end
	for i, x in ipairs(list) do
		if (field and x[field] or x[1]):lower():find(text, 1, true) then return x, i end
	end
	return nil
end
ns.Find = find

local function itemLine(e)
	local src = e.src
	return (e.info.link or e.info.name) .. "  " .. src.dungeon.name .. " · " .. src.boss.name
		.. ("  |cff999999score %.0f|r"):format(e.score)
end

SLASH_BROCCOLIBIS1 = "/bis"
SLASH_BROCCOLIBIS2 = "/broccolibis"
SlashCmdList.BROCCOLIBIS = function(input)
	local cmd, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = cmd:lower()
	ns.Warm()
	ns.Rank()
	if cmd == "" or cmd == "show" or cmd == "hide" then
		if ns.Toggle then ns.Toggle(cmd == "show" and true or (cmd == "hide" and false or nil)) end
	elseif cmd == "spec" then
		local specs = ns.SPECS[ns.Class()]
		local _, i = find(specs, rest)
		if i then ns.SetSpec(i); ns.Rank(); say("spec: " .. specs[i][1])
		else
			local names = {}
			for _, s in ipairs(specs) do names[#names + 1] = s[1] end
			say("spec: " .. ns.Spec()[1] .. "  ·  " .. table.concat(names, ", "))
		end
	elseif cmd == "dungeon" or cmd == "d" then
		local d, i = find(ns.DUNGEONS, rest, "name")
		if not d then say("no dungeon called '" .. rest .. "'") return end
		if ns.ShowDungeon then ns.ShowDungeon(i) end
		local n = 0
		for _, b in ipairs(d.bosses) do
			for _, id in ipairs(b.items) do
				if ns.IsBest(id) then
					n = n + 1
					local info = ns.Info(id)
					say("BiS  " .. (info.link or info.name) .. "  " .. ns.SLOT_OF[info.loc].name .. "  ·  " .. b.name)
				end
			end
		end
		if n == 0 then say(d.name .. ": no best-in-slot item for " .. ns.Spec()[1] .. " here") end
	elseif cmd == "best" or cmd == "list" then
		say(ns.Spec()[1] .. ", the best from dungeons:")
		for _, s in ipairs(ns.SLOTS) do
			for k = 1, (s.n or 1) do
				local e = ns.best[s.key][k]
				if e then print("  " .. s.name .. ": " .. itemLine(e)) end
			end
		end
	elseif cmd == "slot" then
		local s = find(ns.SLOTS, rest, "name") or find(ns.SLOTS, rest, "key")
		if not s then say("no slot called '" .. rest .. "'") return end
		say(s.name .. ", the five best for " .. ns.Spec()[1] .. ":")
		for k = 1, 5 do
			local e = ns.best[s.key][k]
			if e then print("  " .. k .. ". " .. itemLine(e)) end
		end
	elseif cmd == "improve" or cmd == "upgrade" or cmd == "upgrades" then
		-- IMPROVE: what to change on your gear, from dungeons, at your level
		if ns.ShowImprove and rest ~= "chat" then ns.ShowImprove("list") end
		local list, spec = ns.Improve()
		if #list == 0 then say("nothing better from dungeons for your " .. spec[1] .. " right now") return end
		say(("%d upgrade%s from dungeons for your %s:"):format(#list, #list == 1 and "" or "s", spec[1]))
		for _, u in ipairs(list) do
			print(("  %s: %s  ->  %s  %s · %s  (%s)"):format(u.name, u.now and u.now.link or "empty", u.get.info.link or u.get.info.name,
				u.get.src.dungeon.name, u.get.src.boss.name, u.pct and ("+" .. u.pct .. "%") or "new"))
		end
	elseif cmd == "level" then
		db().onlyLevel = (rest == "on") or (rest ~= "off" and not db().onlyLevel) or nil
		ns.Dirty()
		say(db().onlyLevel and "only items you can wear at your level" or "every item, up to level 60")
	elseif cmd == "search" or cmd == "find" then
		if ns.Toggle then ns.Toggle(true) end
		if ns.Search then ns.Search(rest) end
	elseif cmd == "class" then
		-- /bis class mage: look at another class's best; /bis class: back to your own
		local name = rest:lower()
		local pick
		for _, c in ipairs(ns.CLASSES) do
			if name ~= "" and (c:lower() == name or ns.CLASS_NAMES[c]:lower():find(name, 1, true) == 1) then pick = c end
		end
		if rest == "" or rest == "me" or rest == "mine" then pick = ns.PlayerClass() end
		if not pick then say("no class called '" .. rest .. "'") return end
		ns.SetClass(pick)
		ns.Rank()
		if ns.Refresh then ns.Refresh() end
		say("class: " .. ns.CLASS_NAMES[pick] .. ", " .. ns.Spec()[1])
	elseif cmd == "gear" then
		-- BY GEAR: /bis gear opens it on the last slot, /bis gear <slot> on that one
		local s = find(ns.SLOTS, rest, "name") or find(ns.SLOTS, rest, "key")
		if rest ~= "" and not s then say("no slot called '" .. rest .. "'") return end
		if s then ns.ShowSlot(s.key) else ns.SetMode("gear") end
	elseif cmd == "bydungeon" or cmd == "dungeons" then
		ns.SetMode("dungeon")
	elseif cmd == "raid" or cmd == "raids" or cmd == "byraid" then
		ns.SetMode("raid")
	elseif cmd == "minimap" then
		ns.SetMinimap(ns.db().noMinimap and true or false)
		say("minimap button " .. (ns.db().noMinimap and "hidden" or "shown"))
	elseif cmd == "where" or cmd == "location" then
		local d, i = find(ns.DUNGEONS, rest, "name")
		if not d then say("no dungeon called '" .. rest .. "'") return end
		for _, line in ipairs(ns.Locations(d)) do say(line.text) end
		if ns.ShowCopy then ns.ShowCopy(i) end
	elseif cmd == "source" or cmd == "from" then
		-- /bis source dungeons | raids | both
		local pick = rest:lower()
		if db().mode ~= "gear" and ns.SetMode then ns.SetMode("gear") end    -- the switch belongs to BY GEAR
		if pick ~= "dungeons" and pick ~= "raids" and pick ~= "both" then
			say("the best from " .. ns.SourceWords() .. "  ·  /bis source dungeons | raids | both")
			return
		end
		ns.SetSource(pick)
		ns.Rank()
		if ns.Refresh then ns.Refresh() end
		say("the best from " .. ns.SourceWords())
	elseif cmd == "status" then
		local raids = 0
		for _, d in ipairs(ns.DUNGEONS) do if d.raid then raids = raids + 1 end end
		say(("%s %s  ·  %d dungeons and %d raids, %d drops, %d read by the game so far  ·  %s  ·  from %s"):format(
			ns.Spec()[1], ns.Class():lower(), #ns.DUNGEONS - raids, raids, #ns.ALL, ns.loaded,
			db().onlyLevel and "your level only" or "up to 60", ns.SourceWords()))
	else
		say("/bis  the window  ·  /bis best  the best per slot  ·  /bis slot <slot>  ·  /bis dungeon <name>")
		say("/bis spec [name]  ·  /bis level on|off  only what you can wear now  ·  /bis status")
		say("/bis where <dungeon>  where its entrance is, to copy  ·  /bis minimap  the minimap button")
		say("/bis gear [slot]  BY GEAR: a slot and every dungeon that drops one  ·  /bis dungeons  BY DUNGEON")
		say("/bis class <class>  the best for another class  ·  /bis class  back to yours")
		say("/bis search <words>  dungeons, slots and gear by name")
		say("/bis dungeons  ·  /bis gear [slot]  ·  /bis raids  the three tabs at the top")
		say("/bis source dungeons | raids | both  what BY GEAR chooses from")
	end
end
