-- Chart: lines over time, with round amounts at the side, days below, and what each
-- line was on the day under the pointer. It knows nothing about gold.
local _, ns = ...
local skin = ns.skin
local C = skin.colors

-- For telling lines apart, always handed out in this order. Checked for people who see
-- fewer colors, on the panel's background. The last is for all others together.
skin.LINES = {
	{ 0.200, 0.549, 0.929 }, { 0.906, 0.400, 0.141 }, { 0.000, 0.659, 0.533 }, { 0.824, 0.557, 0.020 },
	{ 0.886, 0.302, 0.541 }, { 0.039, 0.675, 0.137 }, { 0.596, 0.529, 0.937 },
}
skin.OTHERS = { 0.55, 0.55, 0.53 }

local LEFT, RIGHT, TOP, BOTTOM = 74, 18, 14, 28 -- around the lines
local COLUMN = 3 -- how wide the pieces of the area below a line are

-- Takes one from a list of things that are used again with every drawing.
local function Pool(create)
	local all, used = {}, 0
	return function()
		used = used + 1
		all[used] = all[used] or create()
		all[used]:Show()
		return all[used]
	end, function()
		for index = 1, #all do
			all[index]:Hide()
		end
		used = 0
	end
end

-- content: days, lines = { { name, color, values } } with false where a line hasn't
-- begun, scale = { bottom, top, step }, amount(value) and day(day, long) for the texts.
function skin.Chart(parent, width, height)
	local chart = CreateFrame("Frame", nil, parent)
	chart:SetSize(width, height)
	chart:EnableMouse(true)
	local wide, high = width - LEFT - RIGHT, height - TOP - BOTTOM
	local plot = CreateFrame("Frame", nil, chart)
	plot:SetPoint("BOTTOMLEFT", LEFT, BOTTOM)
	plot:SetSize(wide, high)
	local rule, noRules = Pool(function() return skin.Rule(plot) end)
	local label, noLabels = Pool(function() return skin.Text(chart, "small", "faint") end)
	local column, noColumns = Pool(function()
		local texture = plot:CreateTexture(nil, "BACKGROUND")
		texture:SetWidth(COLUMN)
		return texture
	end)
	local stroke, noStrokes = Pool(function()
		local line = plot:CreateLine(nil, "ARTWORK")
		line:SetThickness(2)
		return line
	end)
	local dot, noDots = Pool(function() return skin.Picture(plot, "dot", 8, nil, "OVERLAY") end)
	local cross = plot:CreateTexture(nil, "BORDER")
	cross:SetColorTexture(1, 1, 1, 0.3)
	cross:SetSize(1, high)
	cross:Hide()
	local content

	local function X(index)
		return #content.days > 1 and (content.days[index] - content.days[1]) / (content.days[#content.days] - content.days[1]) * wide or wide
	end
	local function Y(value)
		return (value - content.scale[1]) / (content.scale[2] - content.scale[1]) * high
	end

	function chart:Draw(new)
		content = new
		noRules() noLabels() noColumns() noStrokes() noDots()
		cross:Hide()
		self.content = new
		local bottom, top, step = unpack(content.scale)
		for value = bottom, top, step do
			local line, text = rule(), label()
			line:ClearAllPoints()
			line:SetPoint("BOTTOMLEFT", 0, Y(value))
			line:SetWidth(wide)
			text:SetText(content.amount(value))
			text:ClearAllPoints()
			text:SetPoint("RIGHT", self, "BOTTOMLEFT", LEFT - 12, BOTTOM + Y(value))
		end
		-- As many days as there is room for, always with the last one.
		local days = content.days
		local names = math.min(#days - 1, 5)
		for place = 0, names do
			local index = names > 0 and #days - math.floor(place * (#days - 1) / names + 0.5) or #days
			local text = label()
			text:SetText(content.day(days[index]))
			text:ClearAllPoints()
			text:SetPoint(index == #days and "BOTTOMRIGHT" or index == 1 and "BOTTOMLEFT" or "BOTTOM", self, "BOTTOMLEFT", LEFT + X(index), 4)
		end
		for _, line in ipairs(content.lines) do
			local from
			for index = 1, #days do
				local value = line.values[index]
				if value and from then
					local piece = stroke()
					piece:SetColorTexture(line.color[1], line.color[2], line.color[3], 1)
					piece:SetStartPoint("BOTTOMLEFT", plot, X(from), Y(line.values[from]))
					piece:SetEndPoint("BOTTOMLEFT", plot, X(index), Y(value))
				end
				from = value and index or from
			end
			if from then
				local mark = dot()
				skin.Paint(mark, line.color)
				mark:ClearAllPoints()
				mark:SetPoint("CENTER", plot, "BOTTOMLEFT", X(from), Y(line.values[from]))
			end
		end
		-- Below a single line, and only when the bottom is nothing at all: an area that
		-- starts higher would make a change look larger than it was.
		local one = #content.lines == 1 and bottom == 0 and content.lines[1]
		local index = 1
		for x = 0, one and wide - COLUMN or -1, COLUMN do
			while index < #days - 1 and X(index + 1) < x do
				index = index + 1
			end
			local before, after = one.values[index], one.values[index + 1]
			if before and after then
				local share = math.min(1, math.max(0, (x + COLUMN / 2 - X(index)) / (X(index + 1) - X(index))))
				local tall, piece = Y(before + (after - before) * share), column()
				piece:SetColorTexture(one.color[1], one.color[2], one.color[3], 0.12)
				piece:ClearAllPoints()
				piece:SetPoint("BOTTOMLEFT", x, 0)
				piece:SetHeight(math.max(tall, 0.1))
			end
		end
	end

	-- What everyone had on the day closest to the pointer.
	function chart:Point(x)
		local nearest, away = nil, math.huge
		for index = 1, content and #content.days or 0 do
			local distance = math.abs(X(index) - x)
			if distance < away then
				nearest, away = index, distance
			end
		end
		if not nearest or nearest == self.pointed then
			return
		end
		self.pointed = nearest
		cross:ClearAllPoints()
		cross:SetPoint("BOTTOMLEFT", X(nearest), 0)
		cross:Show()
		GameTooltip:SetOwner(self, "ANCHOR_CURSOR_RIGHT", 16, 0)
		GameTooltip:AddLine(content.day(content.days[nearest], true), unpack(C.dim))
		local rows = {}
		for _, line in ipairs(content.lines) do
			if line.values[nearest] then
				rows[#rows + 1] = line
			end
		end
		table.sort(rows, function(a, b) return a.values[nearest] > b.values[nearest] end)
		for _, line in ipairs(rows) do
			GameTooltip:AddDoubleLine(skin.Colored("• ", line.color) .. line.name, content.amount(line.values[nearest], true), C.text[1], C.text[2], C.text[3], 1, 1, 1)
		end
		GameTooltip:Show()
	end
	local function Follow(self)
		local left = plot:GetLeft()
		if left then
			self:Point(GetCursorPosition() / plot:GetEffectiveScale() - left)
		end
	end
	chart:SetScript("OnEnter", function(self) self:SetScript("OnUpdate", Follow) end)
	chart:SetScript("OnLeave", function(self)
		self:SetScript("OnUpdate", nil)
		self.pointed = nil
		cross:Hide()
		GameTooltip:Hide()
	end)
	return chart
end

-- A few ways to show the same thing, next to each other. items: { text, value }.
function skin.Segments(parent, choose)
	local row = CreateFrame("Frame", nil, parent)
	row:SetHeight(32)
	skin.Box(row, "panel")
	row.buttons = {}
	function row:Fill(items, chosen)
		for index = #self.buttons + 1, #items do
			local button = CreateFrame("Button", nil, self)
			button.back = skin.Box(button, "hover")
			button.text = skin.Text(button, "bold")
			button.text:SetPoint("CENTER")
			button:SetScript("OnClick", function(clicked) choose(clicked.value) end)
			self.buttons[index] = button
		end
		local x = 3
		for index, button in ipairs(self.buttons) do
			local item = items[index]
			button:SetShown(item ~= nil)
			if item then
				button.value = item[2]
				button.text:SetText(item[1])
				button.back:SetAlpha(item[2] == chosen and 1 or 0)
				skin.Paint(button.text, item[2] == chosen and C.text or C.dim)
				button:SetSize(math.ceil(button.text:GetStringWidth()) + 20, 26)
				button:ClearAllPoints()
				button:SetPoint("LEFT", x, 0)
				x = x + button:GetWidth() + 2
			end
		end
		self:SetWidth(x + 1)
	end
	return row
end
