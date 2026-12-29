-- Skin: the look of the window. Colors, fonts, and the pieces every page is made
-- of. Nothing here knows what the pieces are used for.
local _, ns = ...

local MEDIA = "Interface\\AddOns\\CharacterSheets\\Media\\"
local QUESTION_MARK = 134400

-- The same colors as the companion app. The window itself stays gray: color
-- belongs to classes, item quality and gold.
local COLORS = {
	back = { 0.071, 0.075, 0.078 }, side = { 0.051, 0.055, 0.059 }, panel = { 0.102, 0.106, 0.114 },
	raised = { 0.137, 0.145, 0.153 }, hover = { 0.184, 0.192, 0.200 }, line = { 1, 1, 1, 0.08 }, edge = { 1, 1, 1, 0.16 },
	text = { 0.945, 0.937, 0.914 }, dim = { 0.66, 0.655, 0.63 }, faint = { 0.50, 0.495, 0.475 }, dark = { 0.08, 0.08, 0.08 },
	gold = { 0.941, 0.780, 0.369 }, good = { 0.388, 0.816, 0.549 }, rest = { 0.765, 0.647, 1 }, bad = { 1, 0.545, 0.482 }, warn = { 0.941, 0.690, 0.369 },
}
local skin = { colors = COLORS }
ns.skin = skin

-- The fonts only have Latin letters, so other languages keep the game's own.
local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true, ptBR = true, ptPT = true }
local FONTS = {
	body = { "Figtree.ttf", 13, "GameFontHighlight" }, small = { "Figtree.ttf", 12, "GameFontHighlightSmall" },
	bold = { "FigtreeBold.ttf", 13, "GameFontHighlight" }, count = { "FigtreeBold.ttf", 12, "NumberFontNormal" },
	heading = { "Marcellus.ttf", 19, "GameFontHighlightLarge" }, title = { "Marcellus.ttf", 28, "GameFontHighlightHuge" },
}
for name, info in pairs(FONTS) do
	local font = CreateFont("CharacterSheetsFont_" .. name)
	font:CopyFontObject(_G[info[3]] or GameFontHighlight)
	if LATIN[GetLocale()] then
		font:SetFont(MEDIA .. info[1], info[2], name == "count" and "OUTLINE" or "")
		font:SetShadowOffset(0, 0)
	end
	info.object = font
end

function skin.Paint(region, color, alpha)
	if region.SetTextColor then
		region:SetTextColor(color[1], color[2], color[3], alpha or color[4] or 1)
	else
		region:SetVertexColor(color[1], color[2], color[3], alpha or color[4] or 1)
	end
end

function skin.Font(name)
	return FONTS[name].object
end

function skin.Text(parent, font, color)
	local text = parent:CreateFontString(nil, "OVERLAY")
	text:SetFontObject(FONTS[font].object)
	text:SetJustifyH("LEFT")
	text:SetWordWrap(false)
	skin.Paint(text, COLORS[color or "text"])
	return text
end

function skin.Picture(parent, name, size, color, layer)
	local picture = parent:CreateTexture(nil, layer or "ARTWORK")
	picture:SetTexture(MEDIA .. name .. ".tga")
	picture:SetSize(size, size)
	if color then
		skin.Paint(picture, COLORS[color])
	end
	return picture
end

function skin.SetIcon(picture, name)
	picture:SetTexture(MEDIA .. "icon-" .. name .. ".tga")
end

-- Chat commands are written `/reload` in this addon's texts. They get a small box
-- behind them, like code, and stay in one piece at the end of a line. For that the lines
-- are broken here instead of by the game, which also breaks them after the slash.
-- Nothing here depends on where a text ends up, which the game may not know yet.
local rulers = {}
local function Width(font, words)
	local ruler = rulers[font] or skin.Text(UIParent, font)
	rulers[font] = ruler
	ruler:SetPoint("TOPLEFT")
	ruler:Hide()
	ruler:SetText(words)
	return ruler:GetStringWidth()
end

-- Whether the game's answers about widths can be right.
local function CanMeasure(font)
	local size, letter = FONTS[font][2], Width(font, "nnnnnnnnnn") / 10
	return letter > size * 0.35 and letter < size
end

-- width: how wide a line may get, or nil when there is only one line.
-- Returns the lines, and where the commands in them are.
local function Wrap(font, words, width)
	local lines, codes = { "" }, {}
	for word in words:gmatch("%S+") do
		-- A command has a space of its own on both sides, as room for the box.
		local code = word:match("`(.-)`")
		word = word:gsub("`(.-)`", " %1 ")
		local line = lines[#lines]
		local longer = line == "" and word or line .. " " .. word
		if width and line ~= "" and Width(font, longer) > width then
			longer = word
			lines[#lines + 1] = word
		end
		lines[#lines] = longer
		if code then
			local size = Width(font, code)
			codes[#codes + 1] = { line = #lines, size = size, left = Width(font, longer:sub(1, #longer - #word) .. word:match("^(.-" .. code:gsub("%p", "%%%0") .. ")")) - size }
		end
	end
	return lines, codes
end

-- How many lines these words take. Where widths can't be measured, the letters are
-- counted instead: too much room is better than words that are missing.
function skin.CountLines(font, words, width)
	return CanMeasure(font) and #Wrap(font, words, width) or math.ceil(#words * FONTS[font][2] * 0.65 / width)
end

function skin.SetProse(text, font, words, width)
	local chips = text.chips or {}
	text.chips = chips
	for _, chip in ipairs(chips) do
		chip.wide:Hide()
		chip.tall:Hide()
	end
	if not width and not words:find("`", 1, true) then
		text:SetText(words)
		return
	end
	if not CanMeasure(font) then
		-- The game breaks the lines, and the command is only colored.
		text:SetText((words:gsub("`(/%a+)`", "|cfff1efe9%1|r")))
		return
	end
	-- Only for placing the boxes. How the game counts the height of a text that isn't
	-- laid out yet isn't certain, so nothing is made to fit it.
	local size = FONTS[font][2]
	local height = text:GetLineHeight()
	height = height and height >= size * 0.8 and height <= size * 2 and height or size
	local pitch = height + text:GetSpacing()
	local lines, codes = Wrap(font, words, width)
	text:SetText((table.concat(lines, "\n"):gsub(" (/%a+) ", " |cfff1efe9%1|r ")))
	for index, code in ipairs(codes) do
		local chip = chips[index]
		if not chip then
			-- Two plain boxes, one a little wider and one a little taller, make soft corners.
			chip = { wide = text:GetParent():CreateTexture(nil, "ARTWORK"), tall = text:GetParent():CreateTexture(nil, "ARTWORK") }
			chip.wide:SetColorTexture(unpack(COLORS.hover))
			chip.tall:SetColorTexture(unpack(COLORS.hover))
			chips[index] = chip
		end
		local top = -(code.line - 1) * pitch - height / 2
		for box, more in pairs({ [chip.wide] = 0, [chip.tall] = 1 }) do
			box:ClearAllPoints()
			box:SetPoint("LEFT", text, "TOPLEFT", code.left - 4 + more, top)
			box:SetSize(code.size + 8 - 2 * more, height + 2 + 2 * more)
			box:Show()
		end
	end
end

-- A rounded box behind everything in a frame.
function skin.Box(parent, color, file, layer)
	local box = parent:CreateTexture(nil, layer or "BACKGROUND")
	box:SetTexture(MEDIA .. (file or "panel") .. ".tga")
	box:SetTextureSliceMargins(10, 10, 10, 10)
	box:SetAllPoints()
	skin.Paint(box, COLORS[color])
	return box
end

function skin.Rule(parent)
	local rule = parent:CreateTexture(nil, "BORDER")
	rule:SetColorTexture(unpack(COLORS.line))
	rule:SetHeight(1)
	return rule
end

local function Hover(frame, box, normal, hover)
	frame:HookScript("OnEnter", function() skin.Paint(box, COLORS[hover]) end)
	frame:HookScript("OnLeave", function() skin.Paint(box, COLORS[normal]) end)
end

-- kind: "main" for the one thing to do, "quiet" for the least important, or nil.
function skin.Button(parent, label, kind, click)
	local button = CreateFrame("Button", nil, parent)
	button.label = skin.Text(button, "bold", kind == "main" and "dark" or kind == "quiet" and "dim" or "text")
	button.label:SetPoint("CENTER")
	if kind == "main" then
		skin.Box(button, "text")
	else
		local box = skin.Box(button, kind == "quiet" and "back" or "raised")
		Hover(button, box, kind == "quiet" and "back" or "raised", "hover")
	end
	function button:Label(text)
		self.label:SetText(text)
		self:SetSize(math.ceil(self.label:GetStringWidth()) + 28, 30)
	end
	button:Label(label)
	if click then
		button:SetScript("OnClick", click)
	end
	return button
end

function skin.IconButton(parent, icon, click)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(28, 28)
	local box = skin.Box(button, "back")
	Hover(button, box, "back", "hover")
	button.icon = skin.Picture(button, "icon-" .. icon, 16, "dim")
	button.icon:SetPoint("CENTER")
	button:SetScript("OnClick", click)
	return button
end

-- A text field with a hint that shows while it's empty. changed(text) is called
-- while typing when `live` is set, and otherwise when typing ends.
function skin.Field(parent, hint, icon)
	local field = CreateFrame("EditBox", nil, parent)
	field:SetAutoFocus(false)
	field:SetFontObject(FONTS.body.object)
	field:SetTextColor(unpack(COLORS.text))
	field:SetHeight(32)
	field:SetTextInsets(icon and 34 or 12, 12, 0, 0)
	skin.Box(field, "panel")
	local edge = skin.Box(field, "line", "outline", "BORDER")
	if icon then
		skin.Picture(field, "icon-" .. icon, 16, "faint"):SetPoint("LEFT", 11, 0)
	end
	field.hint = skin.Text(field, "body", "faint")
	field.hint:SetPoint("LEFT", icon and 34 or 12, 0)
	field.hint:SetText(hint)
	field:SetScript("OnTextChanged", function(self) self.hint:SetShown(self:GetText() == "") end)
	field:SetScript("OnEditFocusGained", function() skin.Paint(edge, COLORS.dim) end)
	field:SetScript("OnEditFocusLost", function() skin.Paint(edge, COLORS.line) end)
	field:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	field:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	return field
end

-- fill(add) lists the choices with add(text, isChosen, choose). The one that is
-- chosen is what the closed dropdown says.
function skin.Dropdown(parent, width, fill, chosen)
	local dropdown = CreateFrame("DropdownButton", nil, parent)
	dropdown:SetSize(width, 32)
	local box = skin.Box(dropdown, "panel")
	Hover(dropdown, box, "panel", "hover")
	skin.Box(dropdown, "line", "outline", "BORDER")
	skin.Picture(dropdown, "icon-down", 14, "dim"):SetPoint("RIGHT", -10, 0)
	dropdown.label = skin.Text(dropdown, "body")
	dropdown.label:SetPoint("LEFT", 12, 0)
	dropdown.label:SetPoint("RIGHT", -28, 0)
	dropdown:SetupMenu(function(_, root)
		root:SetScrollMode(400)
		fill(function(text, isChosen, choose)
			if isChosen() then
				dropdown.label:SetText(text)
			end
			root:CreateRadio(text, isChosen, function()
				choose()
				chosen()
			end)
		end)
	end)
	return dropdown
end

local function PaintSwitch(switch, on, enabled)
	switch.picture:SetTexture(MEDIA .. (on and "switch-on" or "switch-off") .. ".tga")
	switch:SetAlpha(enabled and 1 or 0.35)
	switch:SetEnabled(enabled)
end

local function CreateSwitch(parent)
	local switch = CreateFrame("Button", nil, parent)
	switch:SetSize(38, 19)
	switch.picture = switch:CreateTexture(nil, "ARTWORK")
	switch.picture:SetAllPoints()
	return switch
end

function skin.QualityColor(quality)
	local color = quality and ITEM_QUALITY_COLORS[quality]
	return color and { color.r, color.g, color.b } or COLORS.text
end

function skin.ClassColor(char)
	local color = char.classFile and C_ClassColor.GetClassColor(char.classFile)
	return color and { color.r, color.g, color.b } or COLORS.text
end

function skin.Colored(text, color)
	return ("|cff%02x%02x%02x%s|r"):format(math.floor(color[1] * 255), math.floor(color[2] * 255), math.floor(color[3] * 255), text)
end

function skin.CreateCrest(parent, size)
	local crest = parent:CreateTexture(nil, "ARTWORK")
	crest:SetSize(size, size)
	return crest
end

function skin.PaintCrest(crest, char)
	if char.classFile then
		crest:SetAtlas("classicon-" .. char.classFile:lower())
	else
		crest:SetTexture(QUESTION_MARK)
	end
end

-- An item's icon in a frame of its quality's color.
local function CreateTile(parent, size)
	local tile = {}
	tile.edge = parent:CreateTexture(nil, "BORDER")
	tile.edge:SetSize(size, size)
	tile.icon = parent:CreateTexture(nil, "ARTWORK")
	tile.icon:SetPoint("TOPLEFT", tile.edge, 2, -2)
	tile.icon:SetPoint("BOTTOMRIGHT", tile.edge, -2, 2)
	tile.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	return tile
end

local function PaintTile(tile, icon, quality, empty)
	local color = skin.QualityColor(quality)
	tile.edge:SetColorTexture(color[1], color[2], color[3], empty and 0.05 or (quality or 1) > 1 and 0.95 or 0.28)
	tile.icon:SetTexture(icon or QUESTION_MARK)
	tile.icon:SetShown(not empty)
end

-- ---- Lists. Every page is a list of lines. What a line has decides what it is:
--   heading, right, sub          the start of a group
--   note                         text that can take several lines
--   text, sub, right, icon ...   one item, person or fact. inset moves it to the right
--   switches                     a choice, with a switch for each column
--   columns                      the names above those switches
--   picks                        people to choose by clicking
--   segments                     a heading with a few ways to show what follows
--   cells, cards, pair           several items or characters side by side
--   doll, live, figure           a whole character with the gear around it
--   bar                          a skill and how far along it is
--   buttons                      things to do
--   tree                         talents in their places, with the points in each
--   trees                        talent trees next to each other, with arrows between talents
--   caption                      sets the groups below it apart
--   empty                        a page with nothing on it, and why

skin.CELL, skin.CARDS, skin.PICKS = 42, 3, 3
local SWITCH_COLUMN = 92
local kinds = {}

local function KindOf(line)
	for _, kind in ipairs({ "caption", "segments", "heading", "note", "switches", "columns", "picks", "cells", "cards", "pair", "doll", "bar", "buttons", "empty", "step", "tree", "trees" }) do
		if line[kind] ~= nil then
			return kind
		end
	end
	return "text"
end

local function Enter(self)
	if self.tip then
		self.tip(self)
	end
end
local function Leave() GameTooltip:Hide() end

-- A part of a row that lights up and can be clicked.
local function Clickable(parent)
	local button = CreateFrame("Button", nil, parent)
	button.glow = skin.Box(button, "hover")
	button.glow:SetAlpha(0)
	button:SetScript("OnEnter", function(self)
		if self.click then
			self.glow:SetAlpha(0.6)
		end
		Enter(self)
	end)
	button:SetScript("OnLeave", function(self)
		self.glow:SetAlpha(0)
		Leave()
	end)
	button:SetScript("OnClick", function(self)
		if self.click then
			self.click(self)
		end
	end)
	return button
end

local function Reuse(list, count, create)
	for index = #list + 1, count do
		list[index] = create(index)
	end
	for index, frame in ipairs(list) do
		frame:SetShown(index <= count)
	end
end

kinds.heading = {
	height = function(line) return line.under and 28 or line.first and 34 or line.small and 34 or 46 end,
	create = function(f)
		f.title, f.minor = skin.Text(f, "heading"), skin.Text(f, "bold", "dim")
		f.right, f.sub = skin.Text(f, "body", "gold"), skin.Text(f, "small", "faint")
		f.title:SetPoint("BOTTOMLEFT", 2, 9)
		f.minor:SetPoint("BOTTOMLEFT", 2, 8)
		f.hit = CreateFrame("Button", nil, f)
		f.hit:SetAllPoints()
		f.arrow = skin.Picture(f, "icon-down", 12, "faint")
		f.arrow:SetPoint("BOTTOMRIGHT", -8, 9)
	end,
	draw = function(f, line)
		f.title:SetText(line.small and "" or line.heading)
		f.minor:SetText(line.small and line.heading or "")
		skin.Paint(f.minor, line.under and COLORS.faint or COLORS.dim)
		f.right:SetText(line.right or "")
		skin.Paint(f.right, line.plain and COLORS.faint or COLORS.gold)
		f.right:ClearAllPoints()
		f.right:SetPoint("BOTTOMRIGHT", line.click and -28 or line.small and -10 or -4, line.small and 8 or 10)
		-- With something to click, it opens and closes what follows.
		f.hit:SetShown(line.click ~= nil)
		f.hit:SetScript("OnClick", line.click)
		f.arrow:SetShown(line.click ~= nil)
		f.arrow:SetAlpha(line.open and 1 or 0.45)
		f.sub:SetText(line.sub or "")
		f.sub:ClearAllPoints()
		f.sub:SetPoint("BOTTOMLEFT", line.small and f.minor or f.title, "BOTTOMRIGHT", 12, line.small and 0 or 2)
	end,
}

-- Sets the owner's own accounts apart from friends.
kinds.caption = {
	height = function(line) return line.first and 26 or 38 end,
	create = function(f)
		f.text, f.rule = skin.Text(f, "small", "faint"), skin.Rule(f)
		f.text:SetPoint("BOTTOMLEFT", 2, 6)
		f.rule:SetPoint("BOTTOMLEFT", f.text, "BOTTOMRIGHT", 10, 5)
		f.rule:SetPoint("BOTTOMRIGHT", -8, 11)
	end,
	draw = function(f, line) f.text:SetText(line.caption) end,
}
kinds.note = {
	height = function(line) return 14 + 16 * skin.CountLines("small", line.note, line.width - 14 - (line.inset or 0)) end,
	create = function(f)
		f.text = skin.Text(f, "small", "dim")
		f.text:SetWordWrap(true)
		f.text:SetSpacing(2)
		f.text:SetPoint("TOPLEFT", 2, -6)
		f.text:SetJustifyV("TOP")
	end,
	draw = function(f, line)
		-- A row is used again for other lines while the list is redrawn. A text that takes
		-- its width from the row may then be cut off with "..." until the game has laid it
		-- out, so that is set here. So is the height, with room for lines to spare: a text
		-- that is a hair too high for its height is cut off as well.
		local inset = line.inset or 0
		local room = line.width - 14 - inset
		f.text:SetPoint("TOPLEFT", 2 + inset, -6)
		f.text:SetSize(room + 6, 20 * (skin.CountLines("small", line.note, room) + 2))
		skin.SetProse(f.text, "small", line.note, room)
		skin.Paint(f.text, COLORS[line.tone or "dim"])
	end,
}

local function CreateItem(f, size)
	f.button = Clickable(f)
	f.button:SetPoint("TOPLEFT", 0, -1)
	f.button:SetPoint("BOTTOMRIGHT", 0, 1)
	f.active = skin.Box(f.button, "raised", nil, "BORDER")
	f.tile = CreateTile(f.button, size)
	f.tile.edge:SetPoint("LEFT", 6, 0)
	f.crest = skin.CreateCrest(f.button, size)
	f.crest:SetPoint("LEFT", 6, 0)
	f.dot = skin.Picture(f.button, "dot", 8)
	f.dot:SetPoint("LEFT", 8, 0)
	f.right = skin.Text(f.button, "body", "dim")
	f.right:SetPoint("RIGHT", -10, 0)
	f.arrow = skin.Picture(f.button, "icon-right", 13, "dim")
	f.arrow:SetPoint("RIGHT", -10, 0)
	f.text, f.sub = skin.Text(f.button, "bold"), skin.Text(f.button, "small", "dim")
end

local function DrawItem(f, line, size)
	f.button:SetPoint("TOPLEFT", line.inset or 0, -1)
	f.tile.icon:SetDesaturated(line.gray == true)
	f.tile.icon:SetAlpha(line.gray and 0.5 or 1)
	f.button.click, f.button.tip = line.click, line.tip
	f.button:EnableMouse((line.click or line.tip) and true or false)
	f.active:SetShown(line.active == true)
	local tile = line.icon ~= nil or line.hollow == true
	f.tile.edge:SetShown(tile)
	if tile then
		PaintTile(f.tile, line.icon, line.quality, line.hollow)
	else
		f.tile.icon:Hide()
	end
	f.crest:SetShown(line.crest ~= nil)
	if line.crest then
		skin.PaintCrest(f.crest, line.crest)
	end
	f.dot:SetShown(line.dot ~= nil)
	if line.dot then
		skin.Paint(f.dot, COLORS[line.dot])
	end
	-- Rows that can be opened have an arrow at the end.
	f.arrow:SetShown(line.open ~= nil)
	if line.open ~= nil then
		skin.SetIcon(f.arrow, line.open and "down" or "right")
	end
	f.right:SetText(line.right or "")
	f.right:SetPoint("RIGHT", (line.open ~= nil or line.room) and -32 or -10, 0)
	skin.Paint(f.right, line.rightColor or COLORS.dim)
	-- With nothing on the right, the name gets that room too.
	local gap = (line.right or "") == "" and 6 or -10
	local left = (tile or line.crest) and size + 18 or line.dot and 26 or 10
	f.text:SetText(line.text)
	skin.Paint(f.text, line.color or COLORS.text)
	f.sub:SetText(line.sub or "")
	f.text:ClearAllPoints()
	f.text:SetPoint("LEFT", left, line.sub and 8 or 0)
	f.text:SetPoint("RIGHT", f.right, "LEFT", gap, line.sub and 8 or 0)
	f.sub:ClearAllPoints()
	f.sub:SetPoint("LEFT", left, -8)
	f.sub:SetPoint("RIGHT", f.right, "LEFT", gap, -8)
end

kinds.text = {
	height = function(line) return line.sub and 46 or 34 end,
	create = function(f) CreateItem(f, 34) end,
	draw = function(f, line)
		local size = line.sub and 34 or 26
		f.tile.edge:SetSize(size, size)
		f.crest:SetSize(size, size)
		DrawItem(f, line, size)
	end,
}

-- A quest or a boss below the row it belongs to.
kinds.step = {
	height = function(line) return line.last and 34 or 24 end,
	create = function(f)
		f.button = CreateFrame("Button", nil, f)
		f.button:SetPoint("TOPLEFT", 0, 0)
		f.button:SetPoint("TOPRIGHT", 0, 0)
		f.button:SetHeight(24)
		f.button:SetScript("OnEnter", Enter)
		f.button:SetScript("OnLeave", GameTooltip_Hide)
		f.check, f.dot = skin.Picture(f.button, "icon-check", 14, "good"), skin.Picture(f.button, "dot", 7)
		f.check:SetPoint("LEFT", 18, 0)
		f.dot:SetPoint("LEFT", 21, 0)
		f.right = skin.Text(f.button, "small", "dim")
		f.right:SetPoint("RIGHT", -32, 0)
		f.text = skin.Text(f.button, "body")
		f.text:SetPoint("LEFT", 44, 0)
		f.text:SetPoint("RIGHT", f.right, "LEFT", -10, 0)
	end,
	draw = function(f, line)
		local done = line.state == "done"
		f.button:SetPoint("TOPLEFT", line.inset or 0, 0)
		f.button.tip = line.tip
		f.button:SetScript("OnClick", line.click)
		f.button:EnableMouse((line.click or line.tip) and true or false)
		f.check:SetShown(done)
		f.dot:SetShown(not done)
		skin.Paint(f.dot, line.state == "active" and COLORS.gold or COLORS.faint)
		f.text:SetText(line.step)
		skin.Paint(f.text, done and COLORS.dim or COLORS.text)
		f.right:SetText(line.right or "")
		skin.Paint(f.right, line.rightColor or COLORS.dim)
	end,
}
kinds.pair = {
	height = function() return 42 end,
	create = function(f) f.sides = {} end,
	draw = function(f, line)
		-- A single one keeps to its half.
		local width = line.width / math.max(2, #line.pair)
		Reuse(f.sides, #line.pair, function()
			local side = CreateFrame("Frame", nil, f)
			CreateItem(side, 34)
			return side
		end)
		for index, content in ipairs(line.pair) do
			local side = f.sides[index]
			side:SetSize(width - 8, 42)
			side:SetPoint("TOPLEFT", (index - 1) * width, 0)
			DrawItem(side, content, 34)
			side:SetAlpha(content.hollow and 0.5 or 1)
		end
	end,
}

-- One place on the character. On the far side of the figure it is mirrored, so
-- the icons are always on the outside.
local function CreateSlot(parent, mirror)
	local slot = Clickable(parent)
	local side, other, inward = mirror and "RIGHT" or "LEFT", mirror and "LEFT" or "RIGHT", mirror and -1 or 1
	slot.tile = CreateTile(slot, 40)
	slot.tile.edge:SetPoint(side, 3 * inward, 0)
	slot.text, slot.sub = skin.Text(slot, "bold"), skin.Text(slot, "small", "dim")
	slot.text:SetJustifyH(side)
	slot.sub:SetJustifyH(side)
	slot.text:SetMaxLines(2)
	slot.Place = function(nameY, subY)
		for text, y in pairs({ [slot.text] = nameY, [slot.sub] = subY }) do
			text:ClearAllPoints()
			text:SetPoint(side, 53 * inward, y)
			text:SetPoint(other, -4 * inward, y)
		end
	end
	return slot
end

-- How wide a text would be if nothing cut it off.
local function FullWidth(text)
	return math.ceil(text.GetUnboundedStringWidth and text:GetUnboundedStringWidth() or text:GetStringWidth())
end

local NAME_AT = 57 -- the icon next to a name, and the room around both

-- A name that is too long for one line takes two.
local function SizeSlot(slot, width, height)
	local long = FullWidth(slot.text) > width - NAME_AT
	slot:SetSize(width, height)
	slot.text:SetWordWrap(long)
	slot.Place(long and 7 or 8, long and -16 or -8)
end

local function DrawSlot(slot, content)
	slot.click, slot.tip = content.click, content.tip
	slot:EnableMouse(content.tip ~= nil)
	PaintTile(slot.tile, content.icon, content.quality, content.hollow)
	slot.text:SetText(content.text)
	skin.Paint(slot.text, content.color)
	slot.sub:SetText(content.sub)
	slot:SetAlpha(content.hollow and 0.5 or 1)
end

-- The names reach over the empty sides of the stage, so long ones fit.
local SLOT, STAGE, SIDE = 47, 310, 268
local CLOSER = 0.8 -- how far away the camera is. The game leaves a lot of room.
local FIGURES = "Interface\\AddOns\\CharacterSheets\\Figures\\"

-- The character being played, as the game draws it. Drag to turn it around.
local function CreateModel(parent)
	local model = CreateFrame("PlayerModel", nil, parent)
	local turn, from = 0, nil
	local function Dress(self)
		self:SetUnit("player")
		self:SetRotation(turn)
		self:SetCamDistanceScale(CLOSER)
	end
	model:SetScript("OnShow", Dress)
	model:SetScript("OnModelLoaded", function(self) self:SetCamDistanceScale(CLOSER) end)
	model:SetScript("OnEvent", function(self, event, unit)
		if event ~= "UNIT_MODEL_CHANGED" then
			self:RefreshCamera()
			self:SetCamDistanceScale(CLOSER)
		elseif unit == "player" and self:IsVisible() then
			Dress(self)
		end
	end)
	for _, event in ipairs({ "UNIT_MODEL_CHANGED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
		pcall(model.RegisterEvent, model, event)
	end
	model:EnableMouse(true)
	model:SetScript("OnMouseDown", function(_, button)
		from = button == "LeftButton" and GetCursorPosition() or nil
	end)
	model:SetScript("OnMouseUp", function() from = nil end)
	model:SetScript("OnHide", function() from = nil end)
	model:SetScript("OnUpdate", function(self)
		if from then
			local x = GetCursorPosition()
			turn, from = turn + (x - from) * 0.01, x
			self:SetRotation(turn, false)
		end
	end)
	Dress(model)
	return model
end

local GAP = 16

kinds.doll = {
	height = function() return SLOT * 8 + 56 end,
	create = function(f)
		f.glow = skin.Picture(f, "glow", STAGE + 130, nil, "BACKGROUND")
		f.glow:SetPoint("TOP", 0, 24)
		f.picture = f:CreateTexture(nil, "ARTWORK")
		f.picture:SetSize(STAGE, SLOT * 8)
		f.picture:SetPoint("TOP")
		-- The app leaves the sides of its square pictures empty.
		f.picture:SetTexCoord(50 / 512, 462 / 512, 0, 1)
		f.crest = skin.CreateCrest(f, 110)
		f.crest:SetPoint("TOP", 0, -110)
		f.crest:SetAlpha(0.35)
		f.text = skin.Text(f, "small", "faint")
		f.text:SetPoint("TOP", 0, -240)
		f.text:SetWidth(210)
		f.text:SetJustifyH("CENTER")
		f.text:SetWordWrap(true)
		f.text:SetSpacing(3)
		f.slots = {}
	end,
	draw = function(f, line)
		skin.Paint(f.glow, skin.ClassColor(line.char), 0.28)
		if line.live and not f.model then
			f.model = CreateModel(f)
			f.model:SetSize(STAGE, SLOT * 8)
			f.model:SetPoint("TOP")
		end
		if f.model then
			f.model:SetShown(line.live == true)
		end
		-- The game says no to a file that wasn't there yet when it started.
		local picture = not line.live and line.figure ~= nil and f.picture:SetTexture(FIGURES .. line.figure .. ".tga") ~= false
		f.picture:SetShown(picture)
		local bare = not line.live and not picture
		f.crest:SetShown(bare)
		skin.PaintCrest(f.crest, line.char)
		f.text:SetShown(bare)
		f.text:SetText(line.figure and "This picture is new. Restart the game to see it." or line.missing or "")

		local widths, all = {}, 0
		for index, content in ipairs(line.doll) do
			local weapon = index - 16
			local mirror = index > 8 and weapon < 1
			local slot = f.slots[index] or CreateSlot(f, mirror)
			f.slots[index] = slot
			DrawSlot(slot, content)
			if weapon > 0 then
				-- As wide as what it says, so the row can be centered.
				widths[weapon] = math.min(math.max(FullWidth(slot.text), FullWidth(slot.sub)) + NAME_AT + 3, line.width / 3 - GAP)
				all = all + widths[weapon] + (weapon > 1 and GAP or 0)
			else
				SizeSlot(slot, SIDE, SLOT - 1)
				slot:SetPoint(mirror and "TOPRIGHT" or "TOPLEFT", 0, -((index - 1) % 8) * SLOT)
				-- Above the model, which would take the mouse otherwise.
				slot:SetFrameLevel(f:GetFrameLevel() + 5)
			end
		end
		local x = (line.width - all) / 2
		for weapon, width in ipairs(widths) do
			local slot = f.slots[16 + weapon]
			SizeSlot(slot, width, SLOT - 1)
			slot:SetPoint("TOPLEFT", x, -SLOT * 8 - 8)
			x = x + width + GAP
		end
	end,
}

kinds.cells = {
	height = function() return skin.CELL end,
	create = function(f) f.cells = {} end,
	draw = function(f, line)
		Reuse(f.cells, #line.cells, function(index)
			local cell = Clickable(f)
			cell:SetSize(skin.CELL - 5, skin.CELL - 5)
			cell:SetPoint("TOPLEFT", (index - 1) * skin.CELL + 1, -1)
			cell.tile = CreateTile(cell, skin.CELL - 5)
			cell.tile.edge:SetPoint("CENTER")
			cell.count = skin.Text(cell, "count")
			cell.count:SetPoint("BOTTOMRIGHT", -4, 4)
			return cell
		end)
		for index, content in ipairs(line.cells) do
			local cell = f.cells[index]
			cell.click, cell.tip = content.click, content.tip
			cell:EnableMouse(content.tip ~= nil)
			PaintTile(cell.tile, content.icon, content.quality, content.hollow)
			cell.count:SetText(content.count and content.count > 1 and content.count or "")
		end
	end,
}

-- A talent tree. Each talent has a row and a column, and its name below it.
local TREE_ROW, TALENT = 86, 38
kinds.tree = {
	height = function(line) return line.rows * TREE_ROW + 6 end,
	create = function(f)
		f.back = skin.Box(f, "panel")
		f.back:SetPoint("BOTTOMRIGHT", 0, 6)
		f.talents = {}
	end,
	draw = function(f, line)
		local wide = math.min((line.width - 12) / line.across, 170)
		local left = (line.width - wide * line.across) / 2
		Reuse(f.talents, #line.tree, function()
			local talent = Clickable(f)
			talent.tile = CreateTile(talent, TALENT)
			talent.tile.edge:SetPoint("TOP", 0, -8)
			talent.count = skin.Text(talent, "count")
			talent.count:SetPoint("CENTER", talent.tile.edge, "BOTTOMRIGHT", 2, 4)
			talent.name = skin.Text(talent, "small")
			talent.name:SetPoint("TOP", talent.tile.edge, "BOTTOM", 0, -7)
			talent.name:SetJustifyH("CENTER")
			talent.name:SetWordWrap(true)
			talent.name:SetMaxLines(2)
			return talent
		end)
		for index, content in ipairs(line.tree) do
			local talent, on = f.talents[index], content.rank > 0
			talent:SetSize(wide, TREE_ROW)
			talent:ClearAllPoints()
			talent:SetPoint("TOPLEFT", left + (content.column - 1) * wide, -(content.row - 1) * TREE_ROW)
			talent.tip = content.tip
			PaintTile(talent.tile, content.icon)
			skin.Paint(talent.tile.edge, on and COLORS.gold or COLORS.text, on and 0.9 or 0.16)
			talent.tile.icon:SetDesaturated(not on)
			talent.tile.icon:SetAlpha(on and 1 or 0.35)
			talent.count:SetText(content.rank .. "/" .. content.max)
			skin.Paint(talent.count, on and COLORS.gold or COLORS.faint)
			talent.name:SetWidth(wide - 8)
			talent.name:SetText(content.text)
			skin.Paint(talent.name, on and COLORS.text or COLORS.faint)
		end
	end,
}

-- Class talents: trees next to each other, as in the game. The names are in the tooltips.
local PLACE, SMALL, TREE_HEAD, TREE_GAP = 47, 36, 48, 10

-- An arrow from one talent to another: down, to the side, or around a corner. The parts
-- are plain color, the tip as four strips that get shorter.
local function DrawLink(panel, link, taken, left, wide, part)
	local color, alpha = link.on and COLORS.gold or COLORS.text, link.on and 0.9 or 0.35
	local function Piece(x, y, w, h)
		local piece = part()
		piece:ClearAllPoints()
		piece:SetPoint("TOPLEFT", x, -y)
		piece:SetSize(w, h)
		piece:SetColorTexture(color[1], color[2], color[3], alpha)
	end
	local function Middle(place)
		return left + (place[1] - 0.5) * wide, TREE_HEAD + (place[2] - 0.5) * PLACE
	end
	local x1, y1 = Middle(link.from)
	local x2, y2 = Middle(link.to)
	local half, side = SMALL / 2, x2 > x1 and 1 or -1
	local function Down(x, from)
		Piece(x - 1, from, 2, y2 - half - 4 - from)
		for strip = 0, 3 do
			Piece(x - 4 + strip, y2 - half - 4 + strip, 8 - strip * 2, 1)
		end
	end
	local function Across(y, from)
		local tip = x2 - side * half
		Piece(math.min(from, tip - side * 4), y - 1, math.abs(tip - side * 4 - from), 2)
		for strip = 0, 3 do
			Piece(side > 0 and tip - 4 + strip or tip + 3 - strip, y - 4 + strip, 1, 8 - strip * 2)
		end
	end
	if link.from[1] == link.to[1] then
		Down(x1, y1 + half)
	elseif link.from[2] == link.to[2] then
		Across(y1, x1 + side * half)
	elseif not taken[link.to[1] .. "/" .. link.from[2]] then
		local from = x1 + side * half
		Piece(math.min(from, x2 + side), y1 - 1, math.abs(x2 + side - from), 2)
		Down(x2, y1 + 1)
	else
		Piece(x1 - 1, y1 + half, 2, y2 + 1 - y1 - half)
		Across(y2, x1 + side)
	end
end

-- The picture behind the talents of a class in the game's own window. One picture goes
-- behind all trees together, so each shows its part of it, cut to fit and never stretched.
local ART_SHADE, ART_BRIGHT = 0.5, 0.85
local function DrawArt(panel, name, index, count, width, height)
	local art = name and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
	local file = art and (art.file or art.filename)
	local there = file and (art.width or 0) > 0 and (art.height or 0) > 0
	panel.art:SetShown(there and true or false)
	panel.shade:SetShown(there and true or false)
	if not there then
		return
	end
	local whole = width * count + TREE_GAP * (count - 1)
	local scale = math.max(whole / art.width, height / art.height)
	local wide, high = whole / scale / art.width, height / scale / art.height
	local from = (1 - wide) / 2 + wide * (index - 1) * (width + TREE_GAP) / whole
	local top = (1 - high) / 2
	local function Across(at) return art.leftTexCoord + (art.rightTexCoord - art.leftTexCoord) * at end
	local function Down(at) return art.topTexCoord + (art.bottomTexCoord - art.topTexCoord) * at end
	panel.art:SetTexture(file)
	panel.art:SetTexCoord(Across(from), Across(from + wide * width / whole), Down(top), Down(top + high))
end

kinds.trees = {
	height = function(line) return TREE_HEAD + line.rows * PLACE + 14 end,
	create = function(f)
		f.panels = {}
	end,
	draw = function(f, line)
		local count = math.max(#line.trees, 1)
		local width = (line.width - TREE_GAP * (count - 1)) / count
		Reuse(f.panels, #line.trees, function()
			local panel = CreateFrame("Frame", nil, f)
			skin.Box(panel, "panel"):SetAllPoints()
			-- Darker, so that names, points and arrows stay easy to read.
			panel.art, panel.shade = panel:CreateTexture(nil, "BACKGROUND", nil, 1), panel:CreateTexture(nil, "BACKGROUND", nil, 2)
			panel.art:SetPoint("TOPLEFT", 2, -2)
			panel.art:SetPoint("BOTTOMRIGHT", -2, 2)
			panel.art:SetVertexColor(ART_BRIGHT, ART_BRIGHT, ART_BRIGHT)
			panel.shade:SetAllPoints(panel.art)
			panel.shade:SetColorTexture(0.05, 0.05, 0.06, ART_SHADE)
			panel.icon = CreateTile(panel, 22)
			panel.icon.edge:SetPoint("TOPLEFT", 12, -12)
			panel.name, panel.spent = skin.Text(panel, "bold"), skin.Text(panel, "bold")
			panel.name:SetPoint("LEFT", panel.icon.edge, "RIGHT", 9, 0)
			panel.spent:SetPoint("RIGHT", panel, "TOPRIGHT", -14, -23)
			panel.name:SetPoint("RIGHT", panel.spent, "LEFT", -8, 0)
			panel.name:SetJustifyH("LEFT")
			panel.name:SetWordWrap(false)
			panel.talents, panel.parts = {}, {}
			return panel
		end)
		for index, tree in ipairs(line.trees) do
			local panel = f.panels[index]
			panel:ClearAllPoints()
			panel:SetPoint("TOPLEFT", (index - 1) * (width + TREE_GAP), 0)
			panel:SetSize(width, TREE_HEAD + line.rows * PLACE + 6)
			DrawArt(panel, line.art, index, count, width, TREE_HEAD + line.rows * PLACE + 6)
			PaintTile(panel.icon, tree.icon)
			panel.name:SetText(tree.name)
			panel.spent:SetText(tree.spent)
			skin.Paint(panel.spent, tree.spent > 0 and COLORS.gold or COLORS.faint)
			local wide = math.min((width - 12) / tree.columns, 54)
			local left, taken, used = (width - wide * tree.columns) / 2, {}, 0
			for _, cell in ipairs(tree.cells) do
				taken[cell.column .. "/" .. cell.row] = true
			end
			for _, link in ipairs(tree.links) do
				DrawLink(panel, link, taken, left, wide, function()
					used = used + 1
					panel.parts[used] = panel.parts[used] or panel:CreateTexture(nil, "ARTWORK")
					return panel.parts[used]
				end)
			end
			for at, piece in ipairs(panel.parts) do
				piece:SetShown(at <= used)
			end
			Reuse(panel.talents, #tree.cells, function()
				local talent = Clickable(panel)
				talent:SetSize(SMALL, SMALL)
				talent.back = talent:CreateTexture(nil, "BACKGROUND")
				talent.back:SetAllPoints()
				talent.back:SetColorTexture(unpack(COLORS.panel))
				talent.tile = CreateTile(talent, SMALL)
				talent.tile.edge:SetPoint("CENTER")
				talent.plate = talent:CreateTexture(nil, "OVERLAY")
				talent.plate:SetColorTexture(0, 0, 0, 0.82)
				talent.count = skin.Text(talent, "small")
				talent.count:SetPoint("CENTER", talent, "BOTTOMRIGHT", -6, 2)
				talent.plate:SetPoint("TOPLEFT", talent.count, -3, 1)
				talent.plate:SetPoint("BOTTOMRIGHT", talent.count, 3, -1)
				return talent
			end)
			for at, cell in ipairs(tree.cells) do
				local talent, on, full = panel.talents[at], cell.rank > 0, cell.rank >= cell.max
				talent:ClearAllPoints()
				talent:SetPoint("CENTER", panel, "TOPLEFT", left + (cell.column - 0.5) * wide, -(TREE_HEAD + (cell.row - 0.5) * PLACE))
				talent.tip = cell.tip
				PaintTile(talent.tile, cell.icon)
				-- Gold is full, green has room for more, as in the game.
				local edge = full and COLORS.gold or on and COLORS.good or COLORS.text
				talent.tile.edge:SetColorTexture(edge[1], edge[2], edge[3], on and 0.95 or 0.16)
				talent.tile.icon:SetDesaturated(not on)
				talent.tile.icon:SetAlpha(on and 1 or 0.35)
				talent.count:SetText(on and cell.rank .. "/" .. cell.max or "")
				skin.Paint(talent.count, full and COLORS.gold or COLORS.good)
				talent.plate:SetShown(on)
			end
		end
	end,
}

-- Cards next to each other are as tall as the one with the most facts, with the
-- time at the bottom.
-- How far a level is, in the color of the class. The rested XP after it is always the same
-- violet, which no class has, and grows brighter towards a glowing end.
local REST_FROM, REST_TO = { 0.427, 0.157, 0.851 }, { 0.780, 0.560, 1 }
local function Violet(texture, from, to)
	if texture.SetGradient and CreateColor then
		texture:SetColorTexture(1, 1, 1)
		texture:SetGradient("HORIZONTAL", CreateColor(from[1], from[2], from[3], 1), CreateColor(to[1], to[2], to[3], 1))
	else
		texture:SetColorTexture(unpack(from))
	end
end
function skin.CreateMeter(parent)
	local meter = CreateFrame("Frame", nil, parent)
	meter:SetHeight(6)
	meter.track, meter.rest, meter.fill = meter:CreateTexture(nil, "BORDER"), meter:CreateTexture(nil, "ARTWORK"), meter:CreateTexture(nil, "ARTWORK")
	meter.track:SetColorTexture(1, 1, 1, 0.1)
	meter.track:SetAllPoints()
	meter.glow, meter.shine, meter.tip = skin.Picture(meter, "glow", 22, "rest", "BORDER"), meter:CreateTexture(nil, "OVERLAY"), meter:CreateTexture(nil, "OVERLAY")
	meter.glow:SetPoint("CENTER", meter.tip)
	meter.shine:SetColorTexture(1, 1, 1, 0.28)
	meter.shine:SetPoint("TOPLEFT", meter.rest)
	meter.shine:SetPoint("TOPRIGHT", meter.rest)
	meter.shine:SetHeight(1)
	meter.tip:SetColorTexture(0.95, 0.9, 1)
	Violet(meter.rest, REST_FROM, REST_TO)
	-- One thin line below for each further level it reaches into.
	meter.more = {}
	for index = 1, 2 do
		local more = { track = meter:CreateTexture(nil, "BORDER"), fill = meter:CreateTexture(nil, "ARTWORK") }
		more.track:SetColorTexture(1, 1, 1, 0.1)
		more.track:SetPoint("TOPLEFT", 0, -4 - index * 4)
		more.track:SetPoint("TOPRIGHT", 0, -4 - index * 4)
		more.track:SetHeight(2)
		more.fill:SetPoint("TOPLEFT", 0, -4 - index * 4)
		Violet(more.fill, REST_FROM, REST_TO)
		meter.more[index] = more
	end
	return meter
end
function skin.PaintMeter(meter, color, share, rested, width, over)
	local done, more = width * share, width * math.min(rested, 1 - share)
	local there = more >= 4
	meter.fill:SetColorTexture(color[1], color[2], color[3], 1)
	for texture, piece in pairs({ [meter.fill] = { 0, there and done - 2 or done }, [meter.rest] = { done, more } }) do
		texture:ClearAllPoints()
		texture:SetPoint("LEFT", piece[1], 0)
		texture:SetSize(math.max(piece[2], 1), 6)
		texture:SetShown(piece[2] >= 1)
	end
	meter.rest:SetShown(there)
	meter.shine:SetShown(there)
	-- The light is where it ends, in whichever level that is.
	local last, tall = there and meter.rest, 6
	for index, more in ipairs(meter.more) do
		local part = width * math.min((over or 0) - index + 1, 1)
		more.track:SetShown(part >= 1)
		more.fill:SetShown(part >= 1)
		more.fill:SetSize(math.max(part, 1), 2)
		if part >= 1 then
			last, tall = more.fill, 2
		end
	end
	meter.tip:SetShown(last and true or false)
	meter.glow:SetShown(last and true or false)
	if last then
		meter.tip:ClearAllPoints()
		meter.tip:SetPoint("RIGHT", last)
		meter.tip:SetSize(2, tall)
	end
end

local CARD_TOP, FACT, SAVED, LEVEL = 62, 18, 22, 39
local function CardHeight(line)
	local most, saved, level = 0, false, false
	for _, card in ipairs(line.cards) do
		most, saved, level = math.max(most, #card.facts), saved or card.saved ~= nil or card.online, level or card.level ~= nil
	end
	return CARD_TOP + (level and LEVEL or 0) + (most > 0 and most * FACT + 8 or 0) + (saved and SAVED or 0), level
end

kinds.cards = {
	height = function(line) return (CardHeight(line)) + 10 end,
	create = function(f) f.cards = {} end,
	draw = function(f, line)
		local width = (line.width - (skin.CARDS - 1) * 10) / skin.CARDS
		Reuse(f.cards, #line.cards, function(index)
			local card = CreateFrame("Button", nil, f)
			card:SetPoint("TOPLEFT", (index - 1) * (width + 10), 0)
			card.back, card.tint = skin.Box(card, "panel"), skin.Box(card, "text", nil, "BORDER")
			-- Around whoever is being played right now.
			card.edge = skin.Box(card, "good", "outline", "ARTWORK")
			card.dot, card.online = skin.Picture(card, "dot", 8, "good"), skin.Text(card, "small", "good")
			card.online:SetPoint("BOTTOMRIGHT", -12, 10)
			card.online:SetText("Online")
			card.dot:SetPoint("RIGHT", card.online, "LEFT", -5, 0)
			card.crest = skin.CreateCrest(card, 38)
			card.crest:SetPoint("TOPLEFT", 12, -12)
			card.name, card.about = skin.Text(card, "heading"), skin.Text(card, "small", "dim")
			card.name:SetPoint("TOPLEFT", 60, -11)
			card.name:SetPoint("TOPRIGHT", -10, -11)
			card.about:SetPoint("TOPLEFT", 60, -33)
			card.about:SetPoint("TOPRIGHT", -10, -33)
			card.saved = skin.Text(card, "small", "faint")
			card.saved:SetPoint("BOTTOMLEFT", 12, 10)
			card.meter = skin.CreateMeter(card)
			card.meter:SetPoint("TOPLEFT", 12, -CARD_TOP)
			card.meter:SetPoint("TOPRIGHT", -12, -CARD_TOP)
			card.left, card.right = skin.Text(card, "small", "text"), skin.Text(card, "small", "dim")
			card.left:SetPoint("TOPLEFT", 12, -CARD_TOP - 17)
			card.right:SetPoint("TOPRIGHT", -12, -CARD_TOP - 17)
			card.facts = {}
			card:SetScript("OnEnter", function(self) skin.Paint(self.tint, self.color, 0.22) end)
			card:SetScript("OnLeave", function(self) skin.Paint(self.tint, self.color, 0.12) end)
			card:SetScript("OnClick", function(self) self.click() end)
			return card
		end)
		local height, leveled = CardHeight(line)
		-- Cards next to each other keep their lines at the same height.
		local top = CARD_TOP + (leveled and LEVEL or 0)
		for index, content in ipairs(line.cards) do
			local card, level = f.cards[index], content.level
			card:SetSize(width, height)
			card.meter:SetShown(level ~= nil)
			card.left:SetText(level and level.left or "")
			card.right:SetText(level and level.right or "")
			skin.Paint(card.right, level and level.one.rested >= 0.005 and COLORS.rest or COLORS.dim)
			if level then
				skin.PaintMeter(card.meter, content.color, level.share, level.rested, width - 24, level.one.over)
			end
			card.color, card.click = content.color, content.click
			skin.Paint(card.tint, content.color, 0.12)
			skin.PaintCrest(card.crest, content.crest)
			card.name:SetText(content.text)
			skin.Paint(card.name, content.color)
			card.about:SetText(content.sub)
			card.edge:SetShown(content.online == true)
			card.dot:SetShown(content.online == true)
			card.online:SetShown(content.online == true)
			card.saved:SetPoint("BOTTOMRIGHT", content.online and -74 or -12, 10)
			card.saved:SetText(content.saved or "")
			Reuse(card.facts, #content.facts, function(at)
				local fact = CreateFrame("Frame", nil, card)
				fact:SetHeight(FACT)
				fact.value, fact.label = skin.Text(fact, "small", "dim"), skin.Text(fact, "small", "dim")
				fact.value:SetPoint("RIGHT")
				fact.label:SetPoint("LEFT")
				fact.label:SetPoint("RIGHT", fact.value, "LEFT", -8, 0)
				return fact
			end)
			for at, info in ipairs(content.facts) do
				card.facts[at]:ClearAllPoints()
				card.facts[at]:SetPoint("TOPLEFT", 12, -top - (at - 1) * FACT)
				card.facts[at]:SetPoint("TOPRIGHT", -12, -top - (at - 1) * FACT)
				card.facts[at].label:SetText(info[1])
				card.facts[at].value:SetText(info[2])
				skin.Paint(card.facts[at].value, COLORS[info[3] or "text"])
			end
		end
	end,
}

kinds.bar = {
	height = function() return 50 end,
	create = function(f)
		f.text, f.right = skin.Text(f, "bold"), skin.Text(f, "small", "dim")
		f.text:SetPoint("TOPLEFT", 2, -14)
		f.right:SetPoint("TOPRIGHT", -4, -15)
		f.track, f.fill = f:CreateTexture(nil, "BORDER"), f:CreateTexture(nil, "ARTWORK")
		f.track:SetColorTexture(1, 1, 1, 0.09)
		f.track:SetPoint("BOTTOMLEFT", 2, 8)
		f.track:SetPoint("BOTTOMRIGHT", -4, 8)
		f.track:SetHeight(4)
		f.fill:SetPoint("BOTTOMLEFT", 2, 8)
		f.fill:SetHeight(4)
	end,
	draw = function(f, line)
		f.text:SetText(line.text)
		f.right:SetText(line.right or "")
		f.fill:SetColorTexture(unpack(line.color))
		f.fill:SetWidth(math.max(1, (line.width - 6) * line.bar))
		f.fill:SetShown(line.bar > 0)
		f.track:SetShown(line.bar > 0)
	end,
}

kinds.switches = {
	height = function(line) return line.sub and 48 or 38 end,
	create = function(f)
		f.switches = {}
		f.rule = skin.Rule(f)
		f.rule:SetPoint("BOTTOMLEFT")
		f.rule:SetPoint("BOTTOMRIGHT")
		f.icon = skin.Picture(f, "icon-gear", 16, "dim")
		f.icon:SetPoint("LEFT", 4, 0)
		f.text, f.sub = skin.Text(f, "bold"), skin.Text(f, "small", "dim")
		f.enter = function()
			if f.tip then
				GameTooltip:SetOwner(f, "ANCHOR_TOPLEFT")
				GameTooltip:SetText(f.tip, 1, 1, 1, 1, true)
				GameTooltip:Show()
			end
		end
		f.leave = function() GameTooltip:Hide() end
		f:SetScript("OnEnter", f.enter)
		f:SetScript("OnLeave", f.leave)
	end,
	draw = function(f, line)
		f.tip = line.tip
		f:EnableMouse(line.tip ~= nil)
		f.icon:SetShown(line.icon ~= nil)
		if line.icon then
			skin.SetIcon(f.icon, line.icon)
		end
		local left, right = line.icon and 32 or 2, #line.switches * (#line.switches > 1 and SWITCH_COLUMN or 60)
		f.text:SetText(line.text)
		skin.SetProse(f.sub, "small", line.sub or "")
		f.text:ClearAllPoints()
		f.text:SetPoint("LEFT", left, line.sub and 8 or 0)
		f.sub:SetPoint("LEFT", left, -9)
		f.sub:SetPoint("RIGHT", -right, -9)
		f.rule:SetShown(not line.last)
		Reuse(f.switches, #line.switches, function() return CreateSwitch(f) end)
		for index, switch in ipairs(f.switches) do
			local content = line.switches[index]
			if content then
				switch:ClearAllPoints()
				-- One switch ends the row. Several sit in the middle of their columns.
				switch:SetPoint("RIGHT", #line.switches == 1 and -4 or -(#line.switches - index) * SWITCH_COLUMN - (SWITCH_COLUMN - 38) / 2, 0)
				PaintSwitch(switch, content.on, content.enabled ~= false)
				switch:SetScript("OnClick", function() content.set(not content.on) end)
				switch:SetScript("OnEnter", f.enter)
				switch:SetScript("OnLeave", f.leave)
			end
		end
	end,
}

kinds.columns = {
	height = function() return 24 end,
	create = function(f) f.names = {} end,
	draw = function(f, line)
		Reuse(f.names, #line.columns, function()
			local name = skin.Text(f, "small", "dim")
			name:SetJustifyH("CENTER")
			name:SetWidth(SWITCH_COLUMN - 6)
			return name
		end)
		for index, name in ipairs(line.columns) do
			f.names[index]:ClearAllPoints()
			f.names[index]:SetPoint("RIGHT", -(#line.columns - index) * SWITCH_COLUMN - 3, 0)
			f.names[index]:SetText(name)
		end
	end,
}

kinds.picks = {
	height = function() return 38 end,
	create = function(f) f.picks = {} end,
	draw = function(f, line)
		local width = (line.width - (skin.PICKS - 1) * 8) / skin.PICKS
		Reuse(f.picks, #line.picks, function(index)
			local pick = CreateFrame("Button", nil, f)
			pick:SetPoint("TOPLEFT", (index - 1) * (width + 8), -1)
			pick.back, pick.edge = skin.Box(pick, "raised"), skin.Box(pick, "text", "outline", "BORDER")
			pick.crest = skin.CreateCrest(pick, 20)
			pick.crest:SetPoint("LEFT", 7, 0)
			pick.text = skin.Text(pick, "body")
			pick.text:SetPoint("LEFT", 34, 0)
			pick.text:SetPoint("RIGHT", -8, 0)
			return pick
		end)
		for index, content in ipairs(line.picks) do
			local pick = f.picks[index]
			pick:SetSize(width, 32)
			skin.PaintCrest(pick.crest, content.crest)
			pick.crest:SetDesaturated(not content.on)
			pick.crest:SetAlpha(content.on and 1 or 0.4)
			pick.back:SetAlpha(content.on and 1 or 0)
			skin.Paint(pick.edge, content.on and content.color or COLORS.line)
			pick.text:SetText(content.text)
			skin.Paint(pick.text, content.on and COLORS.text or COLORS.faint)
			pick:SetScript("OnClick", content.click)
			pick:SetEnabled(content.click ~= nil)
		end
	end,
}

kinds.segments = {
	height = function() return 50 end,
	create = function(f)
		f.title = skin.Text(f, "heading")
		f.title:SetPoint("BOTTOMLEFT", 2, 9)
		f.buttons = {}
	end,
	draw = function(f, line)
		f.title:SetText(line.heading)
		Reuse(f.buttons, #line.segments, function()
			local button = CreateFrame("Button", nil, f)
			button.back = skin.Box(button, "raised")
			button.text = skin.Text(button, "bold")
			button.text:SetPoint("CENTER")
			return button
		end)
		local x = 0
		for index = #line.segments, 1, -1 do
			local button, content = f.buttons[index], line.segments[index]
			button.text:SetText(content.text)
			skin.Paint(button.text, content.on and COLORS.text or COLORS.faint)
			button.back:SetAlpha(content.on and 1 or 0)
			button:SetSize(math.ceil(button.text:GetStringWidth()) + 24, 28)
			button:ClearAllPoints()
			button:SetPoint("BOTTOMRIGHT", -x, 5)
			button:SetScript("OnClick", content.click)
			x = x + button:GetWidth() + 2
		end
	end,
}

kinds.buttons = {
	height = function() return 46 end,
	create = function(f)
		f.buttons = {}
		f.text = skin.Text(f, "small", "dim")
	end,
	draw = function(f, line)
		-- The kind of a button never changes, so a row keeps one of each.
		for _, button in pairs(f.buttons) do
			button:Hide()
		end
		local x = 2
		for index, content in ipairs(line.buttons) do
			local key = index .. (content.kind or "")
			local button = f.buttons[key] or skin.Button(f, content.text, content.kind)
			f.buttons[key] = button
			button:Label(content.text)
			button:ClearAllPoints()
			button:SetPoint("LEFT", x, 0)
			button:SetScript("OnClick", content.click)
			button:Show()
			x = x + button:GetWidth() + 8
		end
		skin.SetProse(f.text, "small", line.text or "")
		f.text:ClearAllPoints()
		f.text:SetPoint("LEFT", x + 6, 0)
		f.text:SetPoint("RIGHT", -4, 0)
	end,
}

kinds.empty = {
	height = function() return 210 end,
	create = function(f)
		f.icon = skin.Picture(f, "icon-lock", 34, "faint")
		f.icon:SetPoint("TOP", 0, -52)
		f.title, f.text = skin.Text(f, "heading"), skin.Text(f, "body", "dim")
		f.title:SetPoint("TOP", f.icon, "BOTTOM", 0, -14)
		f.text:SetPoint("TOP", f.title, "BOTTOM", 0, -8)
		f.text:SetJustifyH("CENTER")
		f.text:SetWordWrap(true)
		f.text:SetSpacing(3)
	end,
	draw = function(f, line)
		skin.SetIcon(f.icon, line.empty)
		f.title:SetText(line.text)
		f.text:SetText(line.sub or "")
		f.text:SetWidth(math.min(line.width - 40, 400))
	end,
}

-- Rows are reused while scrolling, so every line sets everything.
local function DrawRow(row, line)
	local kind = KindOf(line)
	row.parts = row.parts or {}
	if not row.parts[kind] then
		local part = CreateFrame("Frame", nil, row)
		part:SetAllPoints()
		kinds[kind].create(part)
		row.parts[kind] = part
	end
	for name, part in pairs(row.parts) do
		part:SetShown(name == kind)
	end
	row.line = line
	kinds[kind].draw(row.parts[kind], line)
end

-- `width` is how wide the lines are. The scroll bar comes after that.
function skin.List(parent, width)
	local box = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
	box:SetWidth(width)
	box.lineWidth = width
	local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
	bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 5, -4)
	bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 5, 4)
	bar:SetHideIfUnscrollable(true)
	local view = CreateScrollBoxListLinearView()
	view:SetElementExtentCalculator(function(_, line) return kinds[KindOf(line)].height(line) end)
	view:SetElementInitializer("Frame", DrawRow)
	ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
	-- What goes on below or above fades out instead of being cut in half. The
	-- game would also fade the end of a list that fits.
	if box.SetEdgeFadeLength then
		local strength = box.CalculateEdgeFade
		box.CalculateEdgeFade = function(self)
			if self:HasScrollableExtent() then
				return strength(self)
			end
			return 0, 0
		end
		box:SetEdgeFadeLength(32)
	end
	return box
end

-- Keeps the place in the list when the same content is only updated.
function skin.Fill(list, lines, what)
	for _, line in ipairs(lines) do
		line.width = list.lineWidth
	end
	if lines[1] then
		lines[1].first = true
	end
	list.lines = lines
	list:SetDataProvider(CreateDataProvider(lines), list.what == what)
	list.what = what
end
