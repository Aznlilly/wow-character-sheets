-- Minimap: the button on the minimap's edge, and the entry in the game's options.
local _, ns = ...

-- This is the last file in the .toc. See Upgraded in Core.lua.
ns.lastFile = "0.31.0"

local ICON = "Interface\\AddOns\\CharacterSheets\\Media\\logo.tga"
local button

local function Place()
	local angle = math.rad(ns.db.settings.minimapAngle or 200)
	local radius = Minimap:GetWidth() / 2 + 8
	button:ClearAllPoints()
	button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function FollowCursor()
	local x, y = Minimap:GetCenter()
	local cursorX, cursorY = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	ns.db.settings.minimapAngle = math.deg(math.atan2(cursorY / scale - y, cursorX / scale - x))
	Place()
end

function ns.UpdateMinimapButton()
	if button then
		button:SetShown(not ns.db.settings.hideMinimap)
		button.dot:SetShown(ns.SharingWaits())
	end
end

-- For messages that tell someone what to do next.
function ns.HowToOpen()
	return ns.db.settings.hideMinimap and "Type `/sheets`" or "Click the gold card on the minimap"
end

function ns.CreateMinimapButton()
	button = CreateFrame("Button", "CharacterSheetsMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(20)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture(ICON)
	icon:SetSize(20, 20)
	icon:SetPoint("TOPLEFT", 6, -5)
	local ring = button:CreateTexture(nil, "OVERLAY")
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	ring:SetSize(53, 53)
	ring:SetPoint("TOPLEFT")
	button.dot = ns.skin.Picture(button, "dot", 9, "warn", "OVERLAY")
	button.dot:SetPoint("TOPRIGHT", -2, -2)
	button:SetScript("OnClick", function(_, mouse)
		if mouse == "RightButton" then
			ns.OpenWindow("settings")
		else
			ns.ToggleWindow()
		end
	end)
	button:SetScript("OnDragStart", function(self)
		GameTooltip:Hide()
		self:SetScript("OnUpdate", FollowCursor)
	end)
	button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Character Sheets")
		if next(ns.db.requests) then
			GameTooltip:AddLine("Someone wants to share characters with you.", 1, 0.8, 0.3, true)
		elseif ns.SharingWaits() then
			GameTooltip:AddLine("A friend has to be approved again.", 1, 0.8, 0.3, true)
		end
		GameTooltip:AddLine("Click to open. Right-click for settings. Drag to move.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	Place()
	ns.UpdateMinimapButton()
end

-- The game's options panel only points to the window, so settings live in one place.
function ns.RegisterOptions()
	if not (Settings and Settings.RegisterCanvasLayoutCategory) then
		return
	end
	local panel = CreateFrame("Frame")
	panel:Hide()
	local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", 16, -16)
	title:SetText("Character Sheets")
	local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	open:SetSize(180, 24)
	open:SetPoint("TOPLEFT", 16, -48)
	open:SetText("Open settings")
	open:SetScript("OnClick", function() ns.OpenWindow("settings") end)
	Settings.RegisterAddOnCategory((Settings.RegisterCanvasLayoutCategory(panel, "Character Sheets")))
end
