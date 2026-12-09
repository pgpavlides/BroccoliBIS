-- BroccoliBIS: the button on the minimap, like Broccoli Portals'.
--   left click    show or hide the window
--   right click   the best per slot in the chat (/bis best)
--   drag          move it round the minimap
-- /bis minimap hides or shows it.
local ADDON, ns = ...
local try = ns.try

local button

local function place()
	if not button then return end
	local angle = math.rad(ns.db().minimapAngle or 200)
	local radius = ((Minimap and try(Minimap.GetWidth, Minimap)) or 140) / 2 + 6
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function follow()
	local mx, my = Minimap:GetCenter()
	local px, py = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	if not (mx and px and scale) then return end
	ns.db().minimapAngle = math.deg(math.atan2(py / scale - my, px / scale - mx))
	place()
end

local function build()
	if button or not Minimap then return end
	button = CreateFrame("Button", "BroccoliBISMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	try(button.SetFrameLevel, button, 8)
	try(button.RegisterForClicks, button, "LeftButtonUp", "RightButtonUp")
	try(button.RegisterForDrag, button, "LeftButton")
	try(button.SetHighlightTexture, button, "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	-- the game's own minimap button: a dark disc, the icon, the round gold border over both
	local back = button:CreateTexture(nil, "BACKGROUND")
	back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	back:SetSize(20, 20)
	back:SetPoint("TOPLEFT", 7, -5)
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(ns.ICON)
	icon:SetSize(21, 21)
	icon:SetPoint("TOPLEFT", 6, -4)
	local border = button:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT")
	-- the press: the icon shrinks a little while the mouse button is down
	local function pressed(down)
		icon:SetSize(down and 18 or 21, down and 18 or 21)
		icon:ClearAllPoints()
		icon:SetPoint("TOPLEFT", down and 7.5 or 6, down and -5.5 or -4)
	end
	button:SetScript("OnMouseDown", function() pressed(true) end)
	button:SetScript("OnMouseUp", function() pressed(false) end)
	button:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then SlashCmdList.BROCCOLIBIS("best") else ns.Toggle() end
	end)
	button:SetScript("OnDragStart", function(self)
		if GameTooltip then GameTooltip:Hide() end
		self:SetScript("OnUpdate", follow)
	end)
	button:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
		pressed(false)
	end)
	button:SetScript("OnEnter", function(self)
		if not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("|cffd9a441Broccoli BIS|r")
		GameTooltip:AddLine(ns.Spec()[1], 1, 1, 1)
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine("Left click: show or hide", 1, 0.82, 0)
		GameTooltip:AddLine("Right click: the best per slot in the chat", 1, 0.82, 0)
		GameTooltip:AddLine("Drag: move round the minimap", 1, 0.82, 0)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	place()
end

function ns.SetMinimap(on)
	ns.db().noMinimap = (not on) or nil
	if on then
		build()
		if button then button:Show() end
	elseif button then
		button:Hide()
	end
end
ns.MinimapButton = function() return button end

local loader = CreateFrame("Frame")
try(loader.RegisterEvent, loader, "PLAYER_LOGIN")
loader:SetScript("OnEvent", function() ns.SetMinimap(not ns.db().noMinimap) end)
