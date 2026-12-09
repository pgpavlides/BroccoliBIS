-- BroccoliBIS: the window. Left, the overview and every dungeon; right, the best per slot, or a
-- dungeon's bosses (their picture) with what each drops for you. /bis opens it.
local ADDON, ns = ...
local try = ns.try

local W, H, NAV_W, HEAD_H = 920, 640, 236, 104
local PAD = 16                          -- the space at every edge and between the parts
local GAP = 10                          -- between two items side by side
local ROW = 50                          -- one row of items
local GOLD, GREY, WHITE, GREEN = "|cffd9a441", "|cff8f877a", "|cffffffff", "|cff8cc47a"
local PORTRAITS = "Interface\\AddOns\\ForeverDungeonJournal\\Media\\Portraits\\"

local main, content, child, navChild, title, sub, progress
local view = { kind = "best" }            -- { kind = "best" }, { kind = "dungeon", i = n } or { kind = "slot", key = k }
local navButtons, specButtons = {}, {}
local sourceButtons, navLabels = {}, {}
local fromLabel, topButton   -- Dungeons | Raids | Both; the section titles in the left list
local classButtons, classIcon = {}, nil
local slotButtons, modeButtons = {}, {}   -- BY GEAR's list of slots; the BY DUNGEON / BY GEAR switch
local slotCopies, slotCopiesUsed = {}, 0  -- the "where it is" buttons on the BY GEAR page
local pools = { tile = {}, row = {}, card = {}, head = {}, link = {} }
local used = { tile = 0, row = 0, card = 0, head = 0, link = 0 }
local searchBox, query, beforeSearch = nil, "", nil   -- the search bar, what is in it, the page before it
local copyButton                       -- defined below: the "where it is" button
local pageCopy                         -- the one on a dungeon's page

local function fill(f, r, g, b, a, layer)
	local t = f:CreateTexture(nil, layer or "BACKGROUND")
	t:SetAllPoints()
	t:SetColorTexture(r, g, b, a)
	return t
end

local function text(parent, font, s)
	local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
	fs:SetJustifyH("LEFT")
	if s then fs:SetText(s) end
	return fs
end

local function qualityHex(q)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q or 1]
	return c and c.hex or "|cffffffff"
end

local function haveJournal()
	if not C_AddOns then return false end
	if C_AddOns.DoesAddOnExist then return C_AddOns.DoesAddOnExist("ForeverDungeonJournal") and true or false end
	local name = try(C_AddOns.GetAddOnInfo, "ForeverDungeonJournal")
	return name ~= nil
end

-- ---------------------------------------------------------------- pieces ----
-- an item: its icon, its name in its quality's colour, a line under it, and a badge
local function tile()
	used.tile = used.tile + 1
	local t = pools.tile[used.tile]
	if t then return t end
	t = CreateFrame("Button", nil, child)
	t:SetSize(300, 40)
	t.bg = fill(t, 1, 1, 1, 0.03)
	t.icon = t:CreateTexture(nil, "ARTWORK")
	t.icon:SetSize(34, 34)
	t.icon:SetPoint("LEFT", 3, 0)
	t.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	t.name = text(t, "GameFontNormal")
	t.name:SetPoint("TOPLEFT", t.icon, "TOPRIGHT", 8, -2)
	t.name:SetPoint("RIGHT", -52, 0)
	t.name:SetWordWrap(false)
	t.line = text(t, "GameFontDisableSmall")
	t.line:SetPoint("BOTTOMLEFT", t.icon, "BOTTOMRIGHT", 8, 2)
	t.line:SetPoint("RIGHT", -52, 0)
	t.line:SetWordWrap(false)
	t.badge = text(t, "GameFontNormalSmall")
	t.badge:SetPoint("RIGHT", -6, 0)
	t.badge:SetJustifyH("RIGHT")
	t:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
	t:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.06)
	t:SetScript("OnEnter", function(self)
		if not (GameTooltip and self.id) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		try(GameTooltip.SetItemByID, GameTooltip, self.id)
		if self.where then GameTooltip:AddLine(self.where, 0.85, 0.64, 0.25) end
		GameTooltip:AddLine("Shift + click: link it in the chat", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	t:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	t:SetScript("OnClick", function(self)
		if self.link and HandleModifiedItemClick then try(HandleModifiedItemClick, self.link) end
	end)
	pools.tile[used.tile] = t
	return t
end

local function showTile(t, e, x, y, width, line, badge)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", child, "TOPLEFT", x, y)
	t:SetWidth(width)
	t.id, t.link = e.id, e.info.link
	t.where = e.src and (e.src.dungeon.name .. "  ·  " .. e.src.boss.name) or nil
	t.icon:SetTexture(e.info.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
	t.name:SetText(qualityHex(e.info.quality) .. e.info.name .. "|r")
	t.line:SetText(line or "")
	t.badge:SetText(badge or "")
	t:Show()
end

-- a heading line across the right side
local function head(s, y)
	used.head = used.head + 1
	local h = pools.head[used.head]
	if not h then
		h = text(child, "GameFontNormalLarge")
		pools.head[used.head] = h
	end
	h:ClearAllPoints()
	h:SetPoint("TOPLEFT", child, "TOPLEFT", 2, y)
	h:SetText(s)
	h:Show()
	return h
end

-- a boss: its picture (the journal's portrait, else its model, else a skull), its name and level
local function card()
	used.card = used.card + 1
	local c = pools.card[used.card]
	if c then return c end
	c = CreateFrame("Frame", nil, child)
	c:SetSize(W - NAV_W - 3 * PAD - 22, 80)
	c.bg = fill(c, 0.85, 0.64, 0.25, 0.07)
	c.edge = c:CreateTexture(nil, "BORDER")
	c.edge:SetColorTexture(0.85, 0.64, 0.25, 0.8)
	c.edge:SetPoint("TOPLEFT")
	c.edge:SetPoint("BOTTOMLEFT")
	c.edge:SetWidth(3)
	c.pic = c:CreateTexture(nil, "ARTWORK")
	c.pic:SetSize(72, 72)
	c.pic:SetPoint("TOPLEFT", 12, -10)
	c.model = CreateFrame("PlayerModel", nil, c)
	c.model:SetSize(72, 72)
	c.model:SetPoint("TOPLEFT", 12, -10)
	c.name = text(c, "GameFontNormalLarge")
	c.name:SetPoint("TOPLEFT", 98, -12)
	c.note = text(c, "GameFontDisableSmall")
	c.note:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -3)
	pools.card[used.card] = c
	return c
end

local function showCard(c, boss, y, height, note)
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", child, "TOPLEFT", 0, y)
	c:SetHeight(height)
	c.name:SetText(boss.name)
	c.note:SetText(note or "")
	-- the picture is only changed when the card shows another boss: setting a model again makes
	-- the game load it again, which is the flashing; a redraw of the same boss leaves it alone
	-- every boss with a model shows it in 3D, dungeons and raids alike (George, 2026-11-29); the
	-- journal's flat portrait is only for a boss the game has no model for
	local want
	if boss.display then want = "model:" .. boss.display
	elseif boss.portrait and haveJournal() then want = "pic:" .. tostring(boss.display)
	else want = "none" end
	if c.showing ~= want then
		c.showing = want
		c.model:Hide()
		c.pic:Hide()
		if want:sub(1, 4) == "pic:" then
			c.pic:SetTexture(PORTRAITS .. boss.display)
			c.pic:SetTexCoord(0, 1, 0, 1)
			c.pic:Show()
		elseif want:sub(1, 6) == "model:" then
			try(c.model.SetDisplayInfo, c.model, boss.display)
			try(c.model.SetPortraitZoom, c.model, 0.6)
			c.model:Show()
		else
			c.pic:SetTexture("Interface\\Icons\\INV_Misc_Head_Dragon_01")
			c.pic:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			c.pic:Show()
		end
	end
	c:Show()
end

local function link(label, small, icon, x, y, width, onClick)
	used.link = used.link + 1
	local b = pools.link[used.link]
	if not b then
		b = CreateFrame("Button", nil, child)
		b:SetHeight(40)
		b.bg = fill(b, 1, 1, 1, 0.03)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetSize(30, 30)
		b.icon:SetPoint("LEFT", 6, 0)
		b.label = text(b, "GameFontNormal")
		b.label:SetPoint("TOPLEFT", 44, -5)
		b.small = text(b, "GameFontDisableSmall")
		b.small:SetPoint("TOPLEFT", 44, -22)
		b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
		b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.06)
		b:SetScript("OnClick", function(self) if self.go then self.go() end end)
		pools.link[used.link] = b
	end
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", child, "TOPLEFT", x, y)
	b:SetWidth(width)
	b.icon:SetTexture(icon)
	b.label:SetText(label)
	b.small:SetText(small or "")
	b.go = onClick
	b:Show()
	return b
end

local function hideUnused()
	for kind, list in pairs(pools) do
		for i = used[kind] + 1, #list do list[i]:Hide() end
	end
end

-- ---------------------------------------------------------------- where it is ----
-- A small map button next to a dungeon's name. A click opens a box with where its entrance is,
-- as a TomTom line (/way #map x y name) already selected: Ctrl+C copies it. With TomTom
-- installed, a second button puts the arrow on it.
local copyBox
local FORMS = 5                          -- lines in the box: one per form of the location
local BOX_W = 560

-- the game's own map pin on the entrance: shown on the map and the minimap, with an arrow on screen
local function setPin(loc)
	if not (loc and loc.map and C_Map and C_Map.SetUserWaypoint and UiMapPoint) then return false end
	if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(loc.map) then return false end
	local point = try(UiMapPoint.CreateFromCoordinates, loc.map, loc.x, loc.y)
	if not point then return false end
	try(C_Map.SetUserWaypoint, point)
	if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then try(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
	return true
end

local function buildCopyBox()
	copyBox = CreateFrame("Frame", "BroccoliBISCopyBox", UIParent)
	copyBox:SetSize(BOX_W, 120 + FORMS * 46)
	copyBox:SetPoint("CENTER", 0, 60)
	copyBox:SetFrameStrata("DIALOG")
	copyBox:EnableMouse(true)
	copyBox:SetMovable(true)
	copyBox:RegisterForDrag("LeftButton")
	copyBox:SetScript("OnDragStart", copyBox.StartMoving)
	copyBox:SetScript("OnDragStop", copyBox.StopMovingOrSizing)
	fill(copyBox, 0.06, 0.05, 0.04, 0.97)
	local edge = copyBox:CreateTexture(nil, "BORDER")
	edge:SetColorTexture(0.85, 0.64, 0.25, 0.9)
	edge:SetPoint("TOPLEFT")
	edge:SetPoint("TOPRIGHT")
	edge:SetHeight(2)
	if UISpecialFrames then table.insert(UISpecialFrames, "BroccoliBISCopyBox") end
	copyBox.title = text(copyBox, "GameFontNormalLarge")
	copyBox.title:SetPoint("TOPLEFT", PAD, -PAD)
	copyBox.hint = text(copyBox, "GameFontDisableSmall", "Click a line, Ctrl+C copies it  ·  Esc closes")
	copyBox.hint:SetPoint("TOPLEFT", PAD, -40)
	-- the ways in, when there are two (Stratholme's main gate and service entrance)
	copyBox.doors = {}
	for k = 1, 2 do
		local d = CreateFrame("Button", nil, copyBox, "UIPanelButtonTemplate")
		d:SetSize(150, 20)
		d:SetPoint("TOPRIGHT", -PAD - (2 - k) * 154, -38)
		d:SetScript("OnClick", function(self) copyBox.show(self.k) end)
		d.k = k
		copyBox.doors[k] = d
	end
	copyBox.lines = {}
	for k = 1, FORMS do
		local label = text(copyBox, "GameFontNormalSmall")
		label:SetPoint("TOPLEFT", PAD, -66 - (k - 1) * 46)
		local e = CreateFrame("EditBox", nil, copyBox, "InputBoxTemplate")
		e:SetSize(BOX_W - 2 * PAD - 8, 22)
		e:SetPoint("TOPLEFT", PAD + 6, -80 - (k - 1) * 46)
		e:SetAutoFocus(false)
		e:SetFontObject("ChatFontNormal")
		e:SetScript("OnEscapePressed", function() copyBox:Hide() end)
		e:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
		e:SetScript("OnTextChanged", function(self, user) if user and self.value then self:SetText(self.value); self:HighlightText() end end)
		e:SetScript("OnMouseUp", function(self) self:SetFocus(); self:HighlightText() end)
		e.label = label
		copyBox.lines[k] = e
	end
	local function act(label, x, fn)
		local b = CreateFrame("Button", nil, copyBox, "UIPanelButtonTemplate")
		b:SetSize(124, 22)
		b:SetPoint("BOTTOMLEFT", PAD + x, PAD)
		b:SetText(label)
		b:SetScript("OnClick", fn)
		return b
	end
	-- the game's map pin, a link to it in the chat (anyone can click it), and TomTom's arrow
	copyBox.pin = act("Map pin", 0, function()
		if setPin(copyBox.loc) then ns.Print("map pin set: " .. copyBox.loc.name) end
	end)
	copyBox.link = act("Pin to chat", 128, function()
		if not setPin(copyBox.loc) then return end
		local link = C_Map.GetUserWaypointHyperlink and try(C_Map.GetUserWaypointHyperlink)
		if not link then return end
		if ChatEdit_InsertLink and ChatEdit_InsertLink(link) then return end
		if ChatFrame_OpenChat then try(ChatFrame_OpenChat, link) end
	end)
	copyBox.arrow = act("TomTom arrow", 256, function()
		local loc = copyBox.loc
		if loc and loc.map and TomTom and TomTom.AddWaypoint then
			try(TomTom.AddWaypoint, TomTom, loc.map, loc.x, loc.y, { title = loc.name, persistent = false })
		end
	end)
	local close = CreateFrame("Button", nil, copyBox, "UIPanelButtonTemplate")
	close:SetSize(90, 22)
	close:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	close:SetText("Close")
	close:SetScript("OnClick", function() copyBox:Hide() end)

	-- show way in number k
	copyBox.show = function(k)
		local loc = copyBox.locs[k] or copyBox.locs[1]
		copyBox.loc = loc
		for n, d in ipairs(copyBox.doors) do
			local other = copyBox.locs[n]
			d:SetShown(#copyBox.locs > 1 and other ~= nil)
			if other then d:SetText((n == k) and (GOLD .. (other.door or ("way " .. n)) .. "|r") or (other.door or ("way " .. n))) end
		end
		local shown = 0
		for n, e in ipairs(copyBox.lines) do
			local form = loc.forms[n]
			if form then
				shown = n
				e.value = form[2]
				e:SetText(form[2])
				e.label:SetText(GREY .. form[1] .. "|r")
				e:Show()
				e.label:Show()
			else
				e:Hide()
				e.label:Hide()
			end
		end
		copyBox:SetHeight(120 + shown * 46)
		local canPin = loc.map and C_Map and C_Map.SetUserWaypoint and UiMapPoint and true or false
		copyBox.pin:SetShown(canPin)
		copyBox.link:SetShown(canPin and C_Map.GetUserWaypointHyperlink and true or false)
		copyBox.arrow:SetShown(loc.map and TomTom and TomTom.AddWaypoint and true or false)
		copyBox.lines[1]:SetFocus()
		copyBox.lines[1]:HighlightText()
	end
end

function ns.ShowCopy(i)
	local d = ns.DUNGEONS[i]
	if not d then return end
	if not copyBox then buildCopyBox() end
	copyBox.locs = ns.Locations(d)
	copyBox.title:SetText(GOLD .. d.name .. "|r" .. GREY .. "  ·  where it is|r")
	copyBox:Show()
	copyBox.show(1)
end

-- the small map button: on a dungeon's line in the list, or after its name at the top of its page
copyButton = function(anchor, i, inList)
	local b = CreateFrame("Button", nil, inList and anchor or child)
	b:SetSize(20, 20)
	if inList then
		b:SetPoint("RIGHT", anchor, "RIGHT", -6, 0)
	else
		b:SetPoint("LEFT", anchor, "RIGHT", 10, 0)
	end
	b.icon = b:CreateTexture(nil, "ARTWORK")
	b.icon:SetAllPoints()
	b.icon:SetTexture("Interface\\Icons\\INV_Misc_Map_01")
	b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
	b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.25)
	b.i = i
	b:SetScript("OnClick", function(self) ns.ShowCopy(self.i) end)
	b:SetScript("OnEnter", function(self)
		if not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine("Where it is")
		GameTooltip:AddLine("Click: the entrance's location, ready to copy", 1, 1, 1)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	return b
end

-- a place's level or size, in a few words
local function placeWords(d)
	if d.raid then return "raid" .. (d.size and (" · " .. d.size .. " players") or "") end
	return d.levels and ("level " .. d.levels[2] .. "-" .. d.levels[3]) or ""
end

-- ---------------------------------------------------------------- the views ----
local INNER = W - NAV_W - 3 * PAD - 22       -- the width of the right side, less its scroll bar
local COL_W = math.floor((INNER - GAP) / 2)

-- the best per slot, from every dungeon
local function drawBest()
	local spec = ns.Spec()
	local y = -4
	head(GOLD .. "Best in slot|r" .. GREY .. "  ·  " .. spec[1] .. ", from " .. ns.SourceWords() .. "|r", y)
	y = y - 36
	local col = 0
	for _, s in ipairs(ns.SLOTS) do
		local list = ns.best[s.key] or {}
		for k = 1, (s.n or 1) do
			local e = list[k]
			if e then
				local alts = {}
				for a = (s.n or 1) + 1, (s.n or 1) + 2 do
					if list[a] then alts[#alts + 1] = list[a].info.name end
				end
				showTile(tile(), e, col * (COL_W + GAP), y, COL_W,
					GREY .. s.name .. "  ·  |r" .. e.src.dungeon.name .. GREY .. "  ·  " .. e.src.boss.name .. "|r",
					GOLD .. "BiS|r")
				col = col + 1
				if col == 2 then col = 0; y = y - ROW end
			end
		end
	end
	if col == 1 then y = y - ROW end
	if ns.loaded < #ns.ALL then
		y = y - 6
		head(GREY .. "The game is still handing over items (" .. ns.loaded .. " of " .. #ns.ALL .. "): the list fills in.|r", y)
		y = y - 24
	end
	return -y
end

-- one dungeon: each boss with what it drops for you
local function drawDungeon(i)
	local d = ns.DUNGEONS[i]
	local y = -4
	local h = head(GOLD .. d.name .. "|r" .. GREY .. "  ·  " .. placeWords(d) .. (d.forever and "  ·  Forever" or "") .. "|r", y)
	pageCopy = pageCopy or copyButton(h, i)        -- one button, moved to each page's title
	pageCopy:ClearAllPoints()
	pageCopy:SetPoint("LEFT", h, "RIGHT", 10, 0)
	pageCopy.i = i
	pageCopy:Show()
	y = y - 40
	local shown = 0
	for _, b in ipairs(d.bosses) do
		local mine = {}
		for _, id in ipairs(b.items) do
			local score, info = ns.Score(id, ns.Spec(), ns.Class())
			if score then mine[#mine + 1] = { id = id, score = score, info = info, src = ns.SOURCE[id] } end
		end
		table.sort(mine, function(a, c) return a.score > c.score end)
		local rows = math.ceil(#mine / 2)
		local height = math.max(92, 44 + rows * ROW)
		local note = #mine == 0 and (GREY .. "nothing for " .. ns.Spec()[1] .. "|r")
			or (#mine .. (#mine == 1 and " item" or " items") .. " for " .. ns.Spec()[1])
		if b.trash then note = GREY .. "trash  ·  |r" .. note end
		showCard(card(), b, y, height, note)
		local x0, col, ty = 98, 0, y - 40
		local tw = math.floor((INNER - x0 - 12 - GAP) / 2)
		for _, e in ipairs(mine) do
			local slot = ns.SLOT_OF[e.info.loc]
			local r = ns.rank[e.id]
			local badge = ns.IsBest(e.id) and (GOLD .. "BiS|r") or (r and (GREY .. "#" .. r .. "|r") or "")
			showTile(tile(), e, x0 + col * (tw + GAP), ty, tw, GREY .. slot.name .. "|r", badge)
			col = col + 1
			if col == 2 then col = 0; ty = ty - ROW end
		end
		y = y - height - 12
		shown = shown + 1
	end
	return -y
end

-- one slot: every dungeon that drops something for it, the dungeon with the best first, each with
-- its items for the slot (best first) and the button to copy where it is
local function drawSlot(key)
	local slot
	for _, sl in ipairs(ns.SLOTS) do if sl.key == key then slot = sl end end
	local list = ns.best[key] or {}
	local y = -4
	head(GOLD .. slot.name .. "|r" .. GREY .. "  ·  " .. ns.Spec()[1] .. ", every dungeon that drops one|r", y)
	y = y - 36
	if #list == 0 then
		head(GREY .. "Nothing for " .. ns.Spec()[1] .. " in this slot from dungeons" ..
			(ns.loaded < #ns.ALL and " yet: the game is still handing over items." or ".") .. "|r", y)
		return -y + 30
	end
	local order, byDungeon = {}, {}
	for _, e in ipairs(list) do
		local d = e.src.dungeon
		if not byDungeon[d] then byDungeon[d] = {}; order[#order + 1] = d end
		table.insert(byDungeon[d], e)
	end
	slotCopiesUsed = 0
	for _, d in ipairs(order) do
		local lv = "  ·  " .. placeWords(d)
		local h = head(WHITE .. d.name .. "|r" .. GREY .. lv .. "|r", y)
		slotCopiesUsed = slotCopiesUsed + 1
		local cb = slotCopies[slotCopiesUsed]
		if not cb then
			cb = copyButton(h, 1)
			slotCopies[slotCopiesUsed] = cb
		end
		cb:ClearAllPoints()
		cb:SetPoint("LEFT", h, "RIGHT", 10, 0)
		for di, dd in ipairs(ns.DUNGEONS) do if dd == d then cb.i = di end end
		cb:Show()
		y = y - 30
		local col = 0
		for _, e in ipairs(byDungeon[d]) do
			local badge = ns.IsBest(e.id) and (GOLD .. "BiS|r") or (GREY .. "#" .. ns.rank[e.id] .. "|r")
			showTile(tile(), e, col * (COL_W + GAP), y, COL_W, GREY .. e.src.boss.name .. "|r", badge)
			col = col + 1
			if col == 2 then col = 0; y = y - ROW end
		end
		if col == 1 then y = y - ROW end
		y = y - 8
	end
	return -y
end

-- the search: dungeons, slots and items whose name has the words typed in
local function matches(name)
	return name and query ~= "" and name:lower():find(query, 1, true) ~= nil
end

local function drawSearch()
	local y = -4
	head(GOLD .. "Search|r" .. GREY .. "  ·  \"" .. query .. "\"  ·  " .. ns.CLASS_NAMES[ns.Class()] .. ", " .. ns.Spec()[1] .. "|r", y)
	y = y - 36
	local found = 0
	-- dungeons
	local col = 0
	for i, d in ipairs(ns.DUNGEONS) do
		if matches(d.name) then
			if found == 0 then head(WHITE .. "Dungeons|r", y); y = y - 26 end
			found = found + 1
			local lv = placeWords(d)
			link(d.name, lv .. "  ·  " .. #d.bosses .. " bosses", "Interface\\Icons\\INV_Misc_Map_01",
				col * (COL_W + GAP), y, COL_W, function() ns.ShowDungeon(i) end)
			col = col + 1
			if col == 2 then col = 0; y = y - ROW end
		end
	end
	if col == 1 then y = y - ROW end
	-- slots
	col = 0
	local slots = 0
	for _, sl in ipairs(ns.SLOTS) do
		if matches(sl.name) or matches(sl.key) then
			if slots == 0 then head(WHITE .. "Gear slots|r", y); y = y - 26 end
			slots = slots + 1
			local n = #(ns.best[sl.key] or {})
			link(sl.name, n .. " items for you", ns.SlotPicture(sl), col * (COL_W + GAP), y, COL_W,
				function() ns.ShowSlot(sl.key) end)
			col = col + 1
			if col == 2 then col = 0; y = y - ROW end
		end
	end
	if col == 1 then y = y - ROW end
	found = found + slots
	-- items: the ones for this spec first, best first, then the rest by name
	local mine, others = {}, {}
	for _, id in ipairs(ns.ALL) do
		local info = ns.Info(id)
		if info and matches(info.name) then
			local score = ns.Score(id, ns.Spec(), ns.Class())
			local e = { id = id, score = score or 0, info = info, src = ns.SOURCE[id] }
			if score then mine[#mine + 1] = e else others[#others + 1] = e end
		end
	end
	table.sort(mine, function(a, b) return a.score > b.score end)
	table.sort(others, function(a, b) return a.info.name < b.info.name end)
	local items = #mine + #others
	if items > 0 then
		head(WHITE .. "Gear|r" .. GREY .. "  ·  " .. items .. (items > 60 and ", the first 60" or "") .. "|r", y)
		y = y - 26
		col = 0
		local shown = 0
		for _, list in ipairs({ mine, others }) do
			for _, e in ipairs(list) do
				if shown >= 60 then break end
				shown = shown + 1
				local slot = e.info.loc and ns.SLOT_OF[e.info.loc]
				local badge
				if list == mine then
					badge = ns.IsBest(e.id) and (GOLD .. "BiS|r") or (GREY .. "#" .. (ns.rank[e.id] or "?") .. "|r")
				else
					badge = GREY .. "not for you|r"
				end
				showTile(tile(), e, col * (COL_W + GAP), y, COL_W,
					GREY .. (slot and (slot.name .. "  ·  ") or "") .. "|r" .. e.src.dungeon.name .. GREY .. "  ·  " .. e.src.boss.name .. "|r",
					badge)
				col = col + 1
				if col == 2 then col = 0; y = y - ROW end
			end
		end
		if col == 1 then y = y - ROW end
	end
	found = found + items
	if found == 0 then
		head(GREY .. "Nothing called that" .. (ns.loaded < #ns.ALL and " yet: the game is still handing over items." or ".") .. "|r", y)
		y = y - 30
	end
	return -y
end

function ns.Search(text)
	text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if text ~= "" and query == "" then beforeSearch = view end
	query = text
	if searchBox and (searchBox:GetText() or ""):lower() ~= text then searchBox:SetText(text) end
	if text ~= "" then
		view = { kind = "search" }
	elseif view.kind == "search" then
		view = beforeSearch or { kind = "best" }
	end
	if content then content:SetVerticalScroll(0) end
	ns.Refresh()
end

-- ---------------------------------------------------------------- refresh ----
function ns.Refresh()
	if not (main and main:IsShown()) then return end
	local spec, si, specs = ns.Spec()
	local class = ns.Class()
	local mine = class == ns.PlayerClass()
	sub:SetText(WHITE .. ns.CLASS_NAMES[class] .. "|r" .. GREY .. "  ·  |r" .. WHITE .. spec[1] .. "|r"
		.. (mine and "" or (GREY .. "   (looking at another class:  /bis class  for yours)|r")))
	local tc = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
	if tc then
		classIcon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
		classIcon:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
	end
	for _, cb in ipairs(classButtons) do
		local on = cb.file == class
		try(cb.icon.SetDesaturated, cb.icon, not on)
		cb.icon:SetAlpha(on and 1 or 0.6)
		cb.ring:SetShown(on)
	end
	for i, b in ipairs(specButtons) do
		if specs[i] then
			b:SetText(i == si and (GOLD .. specs[i][1] .. "|r") or specs[i][1])
			b:Show()
		else
			b:Hide()
		end
	end
	progress:SetText((ns.Loading() or ns.loaded < #ns.ALL) and
		(GREY .. "loading items " .. math.floor(ns.loaded * 100 / math.max(1, #ns.ALL)) .. "%|r") or "")
	local mode = ns.db().mode or "dungeon"
	local gear = mode == "gear"
	local ny = 0
	for _, sb in ipairs(sourceButtons) do sb:SetShown(gear) end
	if fromLabel then fromLabel:SetShown(gear) end
	if gear and fromLabel then
		-- BY GEAR chooses from dungeons, raids or both: a small switch above the slots
		fromLabel:ClearAllPoints()
		fromLabel:SetPoint("TOPLEFT", navChild, "TOPLEFT", 6, ny - 2)
		ny = ny - 18
		local bw = math.floor((NAV_W - PAD - 20 - 8) / 3)
		for k, sb in ipairs(sourceButtons) do
			sb:ClearAllPoints()
			sb:SetSize(bw, 22)
			sb:SetPoint("TOPLEFT", navChild, "TOPLEFT", (k - 1) * (bw + 4), ny)
		end
		ny = ny - 32
	end
	if topButton then
		topButton.small:SetText(mode == "raid" and "the best from every raid" or "the best from every dungeon")
	end
	local lastSection, shownLabel = nil, {}
	for _, l in ipairs(navLabels) do l:Hide() end
	for _, sb in ipairs(sourceButtons) do
		local on = ns.Source() == sb.source
		sb:SetText(on and (GOLD .. sb.name .. "|r") or sb.name)
	end
	for _, nb in ipairs(navButtons) do
		local on = (nb.kind == view.kind) and (nb.kind == "best" or nb.i == view.i)
		nb.bg:SetAlpha(on and 1 or 0)
		nb.bar:SetAlpha(on and 1 or 0)
		-- while searching, the list keeps only the dungeons whose name matches
		local d = nb.i and ns.DUNGEONS[nb.i]
		local keep = not gear and (nb.kind == "best" or ((query == "" or matches(d.name)) and ns.InSource(d)))
		nb:SetShown(keep)
		if keep then
			-- a section title before the first dungeon and before the first raid
			local section = d and (d.raid and 2 or 1)
			if section and section ~= lastSection and false then           -- one kind per tab: no titles
				navLabels[section]:ClearAllPoints()
				navLabels[section]:SetPoint("TOPLEFT", 6, ny - 4)
				navLabels[section]:Show()
				shownLabel[section] = true
				ny = ny - 20
				lastSection = section
			end
			nb:ClearAllPoints()
			nb:SetPoint("TOPLEFT", 0, ny)
			ny = ny - (nb.kind == "best" and 44 or 40)
		end
	end
	for _, sb in ipairs(slotButtons) do
		local on = view.kind == "slot" and view.key == sb.key
		sb.bg:SetAlpha(on and 1 or 0)
		sb.bar:SetAlpha(on and 1 or 0)
		local list = ns.best[sb.key] or {}
		local seen, n = {}, 0
		for _, e in ipairs(list) do
			if not seen[e.src.dungeon] then seen[e.src.dungeon] = true; n = n + 1 end
		end
		sb.small:SetText(n == 0 and "nothing for you" or (n .. (n == 1 and " dungeon" or " dungeons") ..
			(list[1] and ("  ·  best: " .. list[1].info.name) or "")))
		local keep = gear and (query == "" or matches(sb.name))
		sb:SetShown(keep)
		if keep then
			sb:ClearAllPoints()
			sb:SetPoint("TOPLEFT", 0, ny)
			ny = ny - 40
		end
	end
	navChild:SetHeight(-ny + 4)
	for _, mb in ipairs(modeButtons) do
		local on = mb.mode == mode
		mb.bg:SetColorTexture(0.85, 0.64, 0.25, on and 0.9 or 0.12)
		mb.line:SetShown(on)
		mb.label:SetText(on and ("|cff1a1408" .. mb.name .. "|r") or (GREY .. mb.name .. "|r"))
	end
	used.tile, used.row, used.card, used.head, used.link = 0, 0, 0, 0, 0
	if pageCopy then pageCopy:Hide() end
	for _, cb in ipairs(slotCopies) do cb:Hide() end
	local h
	if view.kind == "search" then h = drawSearch()
	elseif view.kind == "dungeon" then h = drawDungeon(view.i)
	elseif view.kind == "slot" then h = drawSlot(view.key)
	else h = drawBest() end
	hideUnused()
	child:SetHeight(math.max(h + 10, 10))
end

function ns.ShowDungeon(i)
	local d = ns.DUNGEONS[i]
	ns.db().mode = (d and d.raid) and "raid" or nil       -- a raid opens on BY RAID
	view = { kind = "dungeon", i = i }
	if ns.Toggle then ns.Toggle(true) end
	if content then content:SetVerticalScroll(0) end
	ns.Refresh()
end

local function showBest()
	view = { kind = "best" }
	if content then content:SetVerticalScroll(0) end
	ns.Refresh()
end

function ns.ShowSlot(key)
	ns.db().mode = "gear"
	ns.db().slot = key
	view = { kind = "slot", key = key }
	if ns.Toggle then ns.Toggle(true) end
	if content then content:SetVerticalScroll(0) end
	ns.Refresh()
end

-- BY DUNGEON: the overview and the dungeons; BY GEAR: the slots
function ns.SetMode(mode)
	ns.db().mode = (mode == "gear" or mode == "raid") and mode or nil
	if mode == "gear" then
		ns.ShowSlot(ns.db().slot or "head")
	else
		showBest()
	end
end

function ns.Toggle(show)
	if not main then return end
	if show == nil then show = not main:IsShown() end
	main:SetShown(show)
	if show then
		ns.Warm()                                      -- the first opening starts asking for the items
		ns.Rank()
		ns.Refresh()
	end
end

function ns.IsOpen() return main and main:IsShown() or false end

-- ---------------------------------------------------------------- the window ----
function ns.BuildUI()
	if main then return end
	main = CreateFrame("Frame", "BroccoliBISFrame", UIParent)
	main:SetSize(W, H)
	main:SetPoint("CENTER")
	main:SetFrameStrata("HIGH")
	main:SetClampedToScreen(true)
	main:SetMovable(true)
	main:EnableMouse(true)
	main:RegisterForDrag("LeftButton")
	main:SetScript("OnDragStart", main.StartMoving)
	main:SetScript("OnDragStop", main.StopMovingOrSizing)
	main:Hide()
	fill(main, 0.06, 0.05, 0.04, 0.97)
	if UISpecialFrames then table.insert(UISpecialFrames, "BroccoliBISFrame") end   -- Esc closes it
	local headBg = main:CreateTexture(nil, "BORDER")
	headBg:SetColorTexture(0.85, 0.64, 0.25, 0.10)
	headBg:SetPoint("TOPLEFT")
	headBg:SetPoint("TOPRIGHT")
	headBg:SetHeight(HEAD_H)
	local headLine = main:CreateTexture(nil, "ARTWORK")
	headLine:SetColorTexture(0.85, 0.64, 0.25, 0.8)
	headLine:SetPoint("TOPLEFT", 0, -HEAD_H)
	headLine:SetPoint("TOPRIGHT", 0, -HEAD_H)
	headLine:SetHeight(1)

	-- the addon's icon, the title, then the class's icon with the class and spec
	local logo = main:CreateTexture(nil, "ARTWORK")
	logo:SetSize(52, 52)
	logo:SetPoint("TOPLEFT", PAD - 2, -10)
	logo:SetTexture(ns.ICON)
	classIcon = main:CreateTexture(nil, "ARTWORK")
	classIcon:SetSize(16, 16)
	classIcon:SetPoint("TOPLEFT", PAD + 59, -44)
	-- every class, as its round icon: click one to see that class's best (yours is lit first)
	local cx = -PAD - 24
	for k = #ns.CLASSES, 1, -1 do
		local file = ns.CLASSES[k]
		local b = CreateFrame("Button", nil, main)
		b:SetSize(26, 26)
		b:SetPoint("TOPRIGHT", cx, -44)
		b.icon = b:CreateTexture(nil, "ARTWORK")
		b.icon:SetAllPoints()
		local tc = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[file]
		if tc then
			b.icon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
			b.icon:SetTexCoord(tc[1], tc[2], tc[3], tc[4])
		else
			b.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		end
		b.ring = b:CreateTexture(nil, "OVERLAY")
		b.ring:SetColorTexture(0.85, 0.64, 0.25, 1)
		b.ring:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 2, -2)
		b.ring:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", -2, -2)
		b.ring:SetHeight(2)
		b.file = file
		b:SetScript("OnClick", function(self) ns.SetClass(self.file); ns.Rank(); ns.Refresh() end)
		b:SetScript("OnEnter", function(self)
			if not GameTooltip then return end
			GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
			GameTooltip:AddLine(ns.CLASS_NAMES[self.file] .. (self.file == ns.PlayerClass() and "  (you)" or ""))
			GameTooltip:AddLine("Click: the best for this class", 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		classButtons[k] = b
		cx = cx - 30
	end
	title = text(main, "GameFontNormalHuge", GOLD .. "Broccoli BIS|r")
	title:SetPoint("TOPLEFT", PAD + 58, -15)
	sub = text(main, "GameFontHighlight")
	sub:SetPoint("LEFT", classIcon, "RIGHT", 5, 0)
	progress = text(main, "GameFontDisableSmall")
	progress:SetPoint("LEFT", title, "RIGHT", 14, -2)
	progress:SetJustifyH("RIGHT")

	-- the three tabs, at the top right: BY DUNGEON | BY GEAR | BY RAID
	local tx = -PAD - 30
	for k = 3, 1, -1 do
		local m = ({ { "dungeon", "BY DUNGEON" }, { "gear", "BY GEAR" }, { "raid", "BY RAID" } })[k]
		local mb = CreateFrame("Button", nil, main)
		mb:SetSize(132, 30)
		mb:SetPoint("TOPRIGHT", tx, -12)
		mb.bg = mb:CreateTexture(nil, "BACKGROUND")
		mb.bg:SetAllPoints()
		mb.line = mb:CreateTexture(nil, "ARTWORK")
		mb.line:SetColorTexture(0.85, 0.64, 0.25, 1)
		mb.line:SetPoint("BOTTOMLEFT")
		mb.line:SetPoint("BOTTOMRIGHT")
		mb.line:SetHeight(2)
		mb.label = text(mb, "GameFontNormal")
		mb.label:SetPoint("CENTER")
		mb.label:SetJustifyH("CENTER")
		mb:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
		mb:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.08)
		mb.mode, mb.name = m[1], m[2]
		mb:SetScript("OnClick", function(self) ns.SetMode(self.mode) end)
		modeButtons[k] = mb
		tx = tx - 136
	end
	-- the specs of the class: on the third row, after the class's name
	local x = PAD + 59
	for i = 1, 4 do
		local b = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
		b:SetSize(100, 22)
		b:SetPoint("TOPLEFT", x, -74)
		b:SetScript("OnClick", function() ns.SetSpec(i); ns.Rank(); ns.Refresh() end)
		specButtons[i] = b
		x = x + 104
	end
	local lvl = CreateFrame("CheckButton", nil, main, "UICheckButtonTemplate")
	lvl:SetSize(22, 22)
	lvl:SetPoint("TOPLEFT", PAD + 59 + 4 * 104 + 10, -74)
	-- Dungeons | Raids | Both: what the best is chosen from
	local sx = -PAD - 24
	for k = #ns.SOURCES, 1, -1 do
		local src = ns.SOURCES[k]
		local b = CreateFrame("Button", nil, main, "UIPanelButtonTemplate")
		b:SetSize(84, 22)
		b:SetPoint("TOPRIGHT", sx, -76)
		b.source, b.name = src[1], src[2]
		b:SetText(src[2])
		b:SetScript("OnClick", function(self) ns.SetSource(self.source); ns.Rank(); ns.Refresh() end)
		sourceButtons[k] = b
		sx = sx - 88
	end
	fromLabel = text(main, "GameFontDisableSmall", "BEST FROM")
	local from = fromLabel
	from:SetPoint("RIGHT", sourceButtons[1], "LEFT", -6, 0)
	local lt = text(main, "GameFontHighlightSmall", "Only what I can wear now")
	lt:SetPoint("LEFT", lvl, "RIGHT", 2, 0)
	lvl:SetChecked(ns.db().onlyLevel and true or false)
	lvl:SetScript("OnClick", function(self) ns.db().onlyLevel = self:GetChecked() and true or nil; ns.Rank(); ns.Refresh() end)
	local close = CreateFrame("Button", nil, main, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", -2, -2)

	-- left: the overview and the dungeons
	local navBg = main:CreateTexture(nil, "BORDER")
	navBg:SetColorTexture(0, 0, 0, 0.35)
	navBg:SetPoint("TOPLEFT", 0, -HEAD_H - 1)
	navBg:SetPoint("BOTTOMLEFT")
	navBg:SetWidth(NAV_W)
	local nav = CreateFrame("ScrollFrame", nil, main, "UIPanelScrollFrameTemplate")
	nav:SetPoint("TOPLEFT", PAD - 6, -HEAD_H - PAD - 34)
	-- the search bar: dungeons, slots and items by name; Esc or the x clears it
	searchBox = CreateFrame("EditBox", "BroccoliBISSearch", main, "InputBoxTemplate")
	searchBox:SetSize(NAV_W - 2 * PAD - 26, 24)
	searchBox:SetPoint("TOPLEFT", PAD + 22, -HEAD_H - PAD)
	searchBox:SetAutoFocus(false)
	searchBox:SetFontObject("ChatFontNormal")
	local glass = main:CreateTexture(nil, "ARTWORK")
	glass:SetSize(16, 16)
	glass:SetPoint("RIGHT", searchBox, "LEFT", -8, 0)
	glass:SetTexture("Interface\\Common\\UI-Searchbox-Icon")
	local hint = text(searchBox, "GameFontDisableSmall", "Search dungeons and gear")
	hint:SetPoint("LEFT", 2, 0)
	local clear = CreateFrame("Button", nil, searchBox)
	clear:SetSize(18, 18)
	clear:SetPoint("RIGHT", -2, 0)
	clear.x = text(clear, "GameFontNormal", GREY .. "x|r")
	clear.x:SetPoint("CENTER")
	clear:SetScript("OnClick", function() searchBox:SetText(""); searchBox:ClearFocus(); ns.Search("") end)
	searchBox:SetScript("OnTextChanged", function(self, user)
		local t = self:GetText() or ""
		hint:SetShown(t == "")
		clear:SetShown(t ~= "")
		if user then ns.Search(t) end
	end)
	searchBox:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus(); ns.Search("") end)
	searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	clear:Hide()
	nav:SetPoint("BOTTOMLEFT", PAD - 6, PAD)
	nav:SetWidth(NAV_W - PAD - 16)
	navChild = CreateFrame("Frame", nil, nav)
	navChild:SetSize(NAV_W - PAD - 16, 10)
	nav:SetScrollChild(navChild)
	local function navButton(label, small, y, onClick, icon)
		local b = CreateFrame("Button", nil, navChild)
		b:SetSize(NAV_W - PAD - 20, 36)
		b:SetPoint("TOPLEFT", 0, y)
		b.bg = fill(b, 0.85, 0.64, 0.25, 0.16)
		b.bar = b:CreateTexture(nil, "ARTWORK")
		b.bar:SetColorTexture(0.85, 0.64, 0.25, 1)
		b.bar:SetPoint("TOPLEFT")
		b.bar:SetPoint("BOTTOMLEFT")
		b.bar:SetWidth(3)
		local tx = 12
		if icon then                               -- a slot: its picture at the left
			b.icon = b:CreateTexture(nil, "ARTWORK")
			b.icon:SetSize(28, 28)
			b.icon:SetPoint("LEFT", 9, 0)
			b.icon:SetTexture(icon)
			tx = 44
		end
		b.label = text(b, "GameFontHighlight", label)
		b.label:SetPoint("TOPLEFT", tx, -5)
		b.label:SetPoint("RIGHT", -28, 0)
		b.label:SetWordWrap(false)
		b.small = text(b, "GameFontDisableSmall", small)
		b.small:SetPoint("TOPLEFT", tx, -20)
		b.small:SetPoint("RIGHT", -6, 0)
		b.small:SetWordWrap(false)
		b:SetHighlightTexture("Interface\\Buttons\\WHITE8x8", "ADD")
		b:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.05)
		b:SetScript("OnClick", onClick)
		navButtons[#navButtons + 1] = b
		return b
	end
	local top = navButton(GOLD .. "Best in slot|r", "the best from every dungeon", 0, showBest)
	topButton = top
	for _, sb in ipairs(sourceButtons) do sb:SetParent(navChild) end
	fromLabel:SetParent(navChild)
	-- the section titles of the list: Dungeons, Raids
	for k, name in ipairs({ "DUNGEONS", "RAIDS" }) do
		local l = text(navChild, "GameFontNormalSmall", GREY .. name .. "|r")
		navLabels[k] = l
	end
	top.kind = "best"
	local y = -44
	for i, d in ipairs(ns.DUNGEONS) do
		local b = navButton(d.name, placeWords(d) .. (d.forever and "  ·  Forever" or ""), y, function() ns.ShowDungeon(i) end)
		b.kind, b.i = "dungeon", i
		copyButton(b, i, true)
		y = y - 40
	end
	navChild:SetHeight(-y + 4)
	-- BY GEAR: one line per slot; the page shows every dungeon that drops something for it
	for k, sl in ipairs(ns.SLOTS) do
		local b = navButton(sl.name, "", -(k - 1) * 40, function() ns.ShowSlot(sl.key) end, ns.SlotPicture(sl))
		navButtons[#navButtons] = nil                -- a slot is not one of the dungeon list's lines
		b.key, b.name = sl.key, sl.name
		b:Hide()
		slotButtons[#slotButtons + 1] = b
	end
	if ns.db().mode == "gear" then view = { kind = "slot", key = ns.db().slot or "head" } end

	-- right: the view
	content = CreateFrame("ScrollFrame", nil, main, "UIPanelScrollFrameTemplate")
	content:SetPoint("TOPLEFT", NAV_W + PAD, -HEAD_H - PAD)
	content:SetPoint("BOTTOMRIGHT", -PAD - 22, PAD)
	try(content.SetClipsChildren, content, true)
	child = CreateFrame("Frame", nil, content)
	child:SetSize(INNER, 10)
	content:SetScrollChild(child)
end
