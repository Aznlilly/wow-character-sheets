-- Gold: the page that shows how much gold there was over time, for a character, a WoW
-- account or a person.
local _, ns = ...
local skin = ns.skin
local C = skin.colors

local RANGES = { { "7 days", 7 }, { "30 days", 30 }, { "3 months", 90 }, { "1 year", 365 }, { "All", 100000 } }
local MOST_LINES, MOST_DAYS = 8, 120
local shown = { days = 30, split = "all" } -- and person, mine, account, character or everyone

-- "1,250g" or "3g 20s". Copper is too little to matter here.
local function Amount(copper)
	local gold, silver = math.floor(copper / 10000), math.floor(copper / 100) % 100
	local text = tostring(gold):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	if gold == 0 then
		return silver > 0 and silver .. "s" or "0g"
	end
	return text .. "g" .. (silver > 0 and gold < 100 and (" " .. silver .. "s") or "")
end

local function Change(copper)
	if math.abs(copper) < 100 then
		return "No change", C.dim
	end
	return (copper > 0 and "+" or "−") .. Amount(math.abs(copper)), copper > 0 and C.good or C.bad
end

-- Opens the page on one character.
function ns.OpenGold(entry)
	shown.person, shown.mine, shown.account, shown.character, shown.everyone, shown.split = nil, nil, nil, entry.key, nil, "all"
	ns.OpenWindow("gold")
end

local function IsShown(entry)
	return ns.InFilter(entry, shown)
end

local function FillWho(add)
	local people = ns.People(ns.Entries())
	local function choose(person, mine, account, character)
		shown.person, shown.mine, shown.account, shown.character, shown.everyone = person, mine, account, character, nil
	end
	if #people > 1 then
		add("Everyone", function() return shown.everyone == true end, function()
			choose()
			-- Friends' gold isn't one purse with yours.
			shown.everyone, shown.split = true, "people"
		end)
	end
	for _, person in ipairs(people) do
		local function is(account)
			return shown.character == nil and shown.person == person.person and shown.mine == person.mine and shown.account == account
		end
		add(person.mine and "All my characters" or person.person, function() return is(nil) end, function() choose(person.person, person.mine) end)
		for _, group in ipairs(#person.groups > 1 and person.groups or {}) do
			if group.account then
				add((person.mine and "" or person.person .. ": ") .. group.account, function() return is(group.account) end, function() choose(person.person, person.mine, group.account) end)
			end
		end
	end
	for _, entry in ipairs(ns.Entries()) do
		if ns.GoldPoints(entry) then
			add(ns.FullName(entry.char) .. (entry.mine and "" or " (" .. entry.person .. ")"), function() return shown.character == entry.key end, function() choose(nil, nil, nil, entry.key) end)
		end
	end
end

-- Those who can be shown, each with their points, and how many can't.
local function Gather()
	local found, without, people, accounts = {}, {}, {}, {}
	for _, entry in ipairs(ns.Entries()) do
		if IsShown(entry) then
			local points = ns.GoldPoints(entry)
			if points then
				found[#found + 1] = { entry = entry, points = points }
				local person = (entry.mine and "" or "+") .. entry.person
				people[person] = true
				accounts[person .. "\n" .. (entry.account or "")] = true
			elseif entry.gold then
				without[#without + 1] = ns.FullName(entry.char)
			end
		end
	end
	local function count(set)
		local all = 0
		for _ in pairs(set) do
			all = all + 1
		end
		return all
	end
	return found, without, count(people), count(accounts)
end

-- The lines for one way to split. The order, and so the color, follows the list of
-- characters and not who has the most, so nobody changes color along the way.
local function Lines(found, split)
	local groups, byKey = {}, {}
	for _, one in ipairs(found) do
		local entry, key, name = one.entry, "", "Together"
		if split == "people" then
			key, name = (entry.mine and "" or "+") .. entry.person, entry.mine and "Me" or entry.person
		elseif split == "accounts" then
			key = (entry.mine and "" or "+") .. entry.person .. "\n" .. (entry.account or "")
			name = entry.mine and (entry.account or "My characters") or entry.account and entry.person .. ": " .. entry.account or entry.person
		elseif split == "characters" then
			key, name = entry.key, ns.FullName(entry.char)
		end
		if not byKey[key] then
			byKey[key] = { name = name, members = {} }
			groups[#groups + 1] = byKey[key]
		end
		table.insert(byKey[key].members, one.points)
	end
	local lines = {}
	for index, group in ipairs(groups) do
		local line = ns.GoldLine(group.members)
		line.name, line.order, line.color = group.name, index, split == "all" and C.gold or nil
		lines[index] = line
	end
	if #lines > MOST_LINES then
		-- The largest get a line of their own.
		table.sort(lines, function(a, b)
			if a.now ~= b.now then
				return a.now > b.now
			end
			return a.order < b.order
		end)
		local rest = {}
		for index = #lines, MOST_LINES, -1 do
			for _, points in ipairs(lines[index].members) do
				rest[#rest + 1] = points
			end
			lines[index] = nil
		end
		local others = ns.GoldLine(rest)
		others.name, others.order, others.color = "All others", math.huge, skin.OTHERS
		table.sort(lines, function(a, b) return a.order < b.order end)
		lines[MOST_LINES] = others
	end
	for index, line in ipairs(lines) do
		line.color = line.color or skin.LINES[index] or skin.OTHERS
	end
	return lines
end

local span = 0 -- how many days the chart shows
local function DayName(day, long)
	return ns.DayText(day, long and "%A, %d %B %Y" or span > 200 and "%b %Y" or "%d %b")
end

function ns.GoldPage(parent, width, open)
	parent.title:SetText("Gold")
	local ranges = skin.Segments(parent, function(value)
		shown.days = value
		ns.RefreshWindow()
	end)
	ranges:SetPoint("TOPRIGHT", -22, -4)
	local who = skin.Dropdown(parent, 230, FillWho, ns.RefreshWindow)
	who:SetPoint("TOPLEFT", 0, -50)
	local splits = skin.Segments(parent, function(value)
		shown.split = value
		ns.RefreshWindow()
	end)
	splits:SetPoint("TOPLEFT", 238, -50)

	local tiles = {}
	for index, name in ipairs({ "Now", "Today", "7 days", "30 days", "Highest" }) do
		local tile = CreateFrame("Frame", nil, parent)
		local wide = (width - 32) / 5
		tile:SetSize(wide, 80)
		tile:SetPoint("TOPLEFT", (index - 1) * (wide + 8), -94)
		skin.Box(tile, "panel")
		tile.label, tile.value, tile.sub = skin.Text(tile, "small", "dim"), skin.Text(tile, "heading"), skin.Text(tile, "small", "faint")
		tile.label:SetText(name)
		tile.label:SetPoint("TOPLEFT", 12, -9)
		-- On a line of its own: the game writes wider than it seems, and dates differ in length.
		tile.sub:SetPoint("TOPLEFT", 12, -57)
		tile.sub:SetPoint("TOPRIGHT", -8, -57)
		tile.value:SetPoint("TOPLEFT", 12, -28)
		tile.value:SetPoint("TOPRIGHT", -8, -28)
		tiles[index] = tile
	end

	local panel = CreateFrame("Frame", nil, parent)
	panel:SetPoint("TOPLEFT", 0, -182)
	panel:SetSize(width, 248)
	skin.Box(panel, "panel")
	-- With names above it, the chart is less high.
	local charts, names = {}, {}
	for rows = 0, 2 do
		charts[rows] = skin.Chart(panel, width, 242 - rows * 20 - (rows > 0 and 8 or 0))
		charts[rows]:SetPoint("BOTTOMLEFT", 0, 4)
	end
	local soon = skin.Text(panel, "body", "dim")
	soon:SetPoint("CENTER")
	soon:SetJustifyH("CENTER")
	soon:SetWordWrap(true)
	soon:SetWidth(420)
	local list = skin.List(parent, width)
	list:SetPoint("TOPLEFT", 0, -436)
	list:SetPoint("BOTTOMLEFT")
	parent.ranges, parent.who, parent.splits, parent.tiles, parent.charts, parent.names, parent.list, parent.soon = ranges, who, splits, tiles, charts, names, list, soon

	return function()
		local entries, there = ns.Entries(), false
		for _, entry in ipairs(entries) do
			there = there or shown.character == entry.key
		end
		if not there then
			shown.character = nil
		end
		-- The owner's own gold, unless something else was chosen.
		if shown.person == nil and shown.character == nil and not shown.everyone then
			shown.person, shown.mine = "Me", true
		end
		who:GenerateMenu()
		local found, without, people, accounts = Gather()
		local ways = { { "Together", "all" } }
		if people > 1 then
			ways[#ways + 1] = { "People", "people" }
		end
		if accounts > people then
			ways[#ways + 1] = { "Accounts", "accounts" }
		end
		if #found > 1 then
			ways[#ways + 1] = { "Characters", "characters" }
		end
		local split = "all"
		for _, way in ipairs(ways) do
			split = way[2] == shown.split and way[2] or split
		end
		splits:SetShown(#ways > 1)
		splits:Fill(ways, split)
		ranges:Fill(RANGES, shown.days)

		local all = {}
		for index, one in ipairs(found) do
			all[index] = one.points
		end
		local together, today = ns.GoldLine(all), ns.Day()
		for _, points in ipairs(all) do
			-- For a friend it can be tomorrow already.
			today = math.max(today, points[#points][1])
		end
		local begun = #found > 0 and together.first < today
		for index, tile in ipairs(tiles) do
			tile.sub:SetText("")
			tile.value:SetText(#found > 0 and index == 1 and Amount(together.now) or "–")
			skin.Paint(tile.value, index == 1 and C.gold or C.dim)
		end
		if begun then
			for index, days in pairs({ [2] = 1, [3] = 7, [4] = 30 }) do
				local change, from = ns.LineChange(together, today, days)
				local text, color = Change(change)
				tiles[index].value:SetText(text)
				skin.Paint(tiles[index].value, color)
				tiles[index].sub:SetText(from > today - days and "since " .. ns.DayText(from, "%d %b") or "")
			end
			local most, when = ns.LinePeak(together, today)
			tiles[5].value:SetText(Amount(most))
			skin.Paint(tiles[5].value, C.text)
			tiles[5].sub:SetText(when == today and "today" or ns.DayText(when, today - when > 300 and "%b %Y" or "%d %b"))
		end

		local lines = begun and Lines(found, split) or {}
		local rows = #lines > 1 and math.ceil(#lines / 4) or 0
		for index, chart in pairs(charts) do
			chart:SetShown(begun and index == rows)
		end
		soon:SetShown(not begun)
		soon:SetText(#found > 0 and "The graph starts tomorrow. From now on, what you have at the end of each day is kept."
			or #without > 0 and "The gold here is shared, but not its history."
			or "No gold to show here.")
		for index = 1, math.max(#names, #lines) do
			if not names[index] then
				local name = CreateFrame("Frame", nil, panel)
				name:SetSize((width - 32) / 4, 20)
				name:SetPoint("TOPLEFT", 16 + (index - 1) % 4 * (width - 32) / 4, -10 - math.floor((index - 1) / 4) * 20)
				name.dot, name.text = skin.Picture(name, "dot", 9), skin.Text(name, "small", "dim")
				name.dot:SetPoint("LEFT")
				name.text:SetPoint("LEFT", 15, 0)
				name.text:SetPoint("RIGHT", -8, 0)
				names[index] = name
			end
			local line = rows > 0 and lines[index]
			names[index]:SetShown(line and true or false)
			if line then
				skin.Paint(names[index].dot, line.color)
				names[index].text:SetText(line.name)
			end
		end
		if begun then
			local first = math.max(today - shown.days, together.first)
			span = today - first
			local days, low, high = ns.ChartDays(first, today, MOST_DAYS), math.huge, 0
			for _, line in ipairs(lines) do
				line.values = {}
				for index, day in ipairs(days) do
					-- Alone, a line begins with its first record. Together, nobody's start is a jump.
					local value = (day >= line.first or index == #days) and ns.LineAt(line, day) or false
					line.values[index] = value
					if value then
						low, high = math.min(low, value), math.max(high, value)
					end
				end
			end
			charts[rows]:Draw({ days = days, lines = lines, scale = { ns.ChartScale(low, high) }, amount = Amount, day = DayName })
		end

		-- Who it came from, the largest gain first.
		local below = {}
		if begun and #found > 1 then
			local moved = {}
			for index, one in ipairs(found) do
				local line = ns.GoldLine({ one.points })
				moved[index] = { entry = one.entry, now = line.now, change = ns.LineChange(line, today, shown.days), order = index }
			end
			table.sort(moved, function(a, b)
				if a.change ~= b.change then
					return a.change > b.change
				end
				return a.order < b.order
			end)
			local range
			for _, one in ipairs(RANGES) do
				range = one[2] == shown.days and one[1] or range
			end
			below[1] = { heading = "Who gained and who lost", sub = range == "All" and "since the first day" or "in " .. range }
			for _, one in ipairs(moved) do
				local text, color = Change(one.change)
				below[#below + 1] = {
					crest = one.entry.char, text = ns.FullName(one.entry.char), color = skin.ClassColor(one.entry.char),
					sub = Amount(one.now) .. " now" .. (one.entry.mine and "" or ", " .. one.entry.person), right = text, rightColor = color, click = function() open(one.entry) end,
				}
			end
		end
		if #without > 0 and #found > 0 then
			below[#below + 1] = { note = "Not in here, because only today's gold is shared: " .. table.concat(without, ", ") .. "." }
		end
		skin.Fill(list, below, "gold" .. tostring(shown.person) .. tostring(shown.account) .. tostring(shown.character) .. shown.days)
	end
end
