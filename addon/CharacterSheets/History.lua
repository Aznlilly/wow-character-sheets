-- History: how much gold each character had at the end of a day. Older days are kept
-- in weeks and then in months, so years of it stay small. Nothing here draws.
local _, ns = ...

local DAYS, WEEKS = 90, 365 -- how long every day is kept, and then every week

-- Days since 1970 where the player lives, so a day ends at their midnight.
function ns.Day(at)
	local now = date("*t", at or GetServerTime())
	-- Howard Hinnant's days_from_civil.
	local year = now.month <= 2 and now.year - 1 or now.year
	local era = math.floor(year / 400)
	local yearOfEra = year - era * 400
	local dayOfYear = math.floor((153 * (now.month + (now.month > 2 and -3 or 9)) + 2) / 5) + now.day - 1
	return era * 146097 + yearOfEra * 365 + math.floor(yearOfEra / 4) - math.floor(yearOfEra / 100) + dayOfYear - 719468
end

function ns.DayText(day, format)
	local at = day * 86400 + 43200
	-- Far from Greenwich, that moment can be on the day next to it.
	return (date(format or "%d %b %Y", at + (day - ns.Day(at)) * 86400):gsub("%f[%d]0(%d )", "%1"))
end

-- The day an old one is kept under: the last of its week or month, once all of that
-- is long enough ago.
local function Kept(day, today)
	local week, month = day - day % 7 + 6, day - day % 28 + 27
	if today - month > WEEKS then
		return month
	elseif today - week > DAYS then
		return week
	end
	return day
end

-- rows: { day, silver }, oldest first. What isn't there is the same as the day before.
function ns.Thin(rows, today)
	local out = {}
	for _, row in ipairs(rows) do
		local day, last = Kept(row[1], today), out[#out]
		if last and last[1] == day then
			last[2] = row[2]
		else
			out[#out + 1] = { day, row[2] }
		end
	end
	for index = #out, 2, -1 do
		if out[index][2] == out[index - 1][2] then
			table.remove(out, index)
		end
	end
	return out
end

-- Called with what is saved, before the gold is read again. On the first look of a
-- new day, the last gold of the day before goes into the history. So it changes once
-- a day at most, and today's gold is only in one place.
function ns.CloseDay(char)
	local seen = char.scanned and char.scanned.character
	if not char.money or not seen then
		-- Someone new. There is nothing to look back on yet.
		if not char.history then
			char.history, char.scanned.history = {}, GetServerTime()
		end
		return
	end
	local today, day = ns.Day(), ns.Day(seen)
	if char.history and day >= today then
		return
	end
	local rows = {}
	for _, row in ipairs(char.history or {}) do
		-- A clock that was wrong for a while can't stay in the way.
		if row[1] < math.min(day, today) then
			rows[#rows + 1] = row
		end
	end
	if day < today then
		rows[#rows + 1] = { day, math.floor(char.money / 100) }
	end
	char.history = ns.Thin(rows, today)
	char.scanned.history = GetServerTime()
end

-- Characters saved before there was a history start with the gold they had then.
function ns.StartHistories()
	for _, char in pairs(ns.db.characters) do
		if not char.history and char.money and char.scanned then
			ns.CloseDay(char)
		end
	end
end

-- ---- Reading it

-- Every known point of one character, oldest first, with today's gold as the last:
-- { day, copper }. Nil when the gold or the history isn't there to see.
function ns.GoldPoints(entry)
	local found = entry.parts.history
	if not found or not entry.gold then
		return nil
	end
	local points = {}
	for _, row in ipairs(found.data) do
		points[#points + 1] = { row[1], row[2] * 100 }
	end
	-- A friend's day can end before or after this one.
	local last = points[#points]
	points[#points + 1] = { math.max(entry.goldDay or 0, last and last[1] + 1 or 0), entry.gold }
	return points
end

-- What someone had at the end of a day. Before the first record that is what they had
-- then, so a character that is new here doesn't look like income.
function ns.GoldAt(points, day)
	local first, last = 1, #points
	while first < last do
		local middle = math.ceil((first + last) / 2)
		if points[middle][1] <= day then
			first = middle
		else
			last = middle - 1
		end
	end
	return points[first][2]
end

-- Several characters together.
function ns.GoldLine(members)
	local line = { members = members, first = math.huge, now = 0 }
	for _, points in ipairs(members) do
		line.first = math.min(line.first, points[1][1])
		line.now = line.now + points[#points][2]
	end
	return line
end

function ns.LineAt(line, day)
	local sum = 0
	for _, points in ipairs(line.members) do
		sum = sum + ns.GoldAt(points, day)
	end
	return sum
end

-- How much more there is now than that many days ago, and the day it counts from.
function ns.LineChange(line, today, days)
	local from = math.max(today - days, line.first)
	return line.now - ns.LineAt(line, from), from
end

-- The most there ever was, and when.
function ns.LinePeak(line, today)
	local most, when, seen = line.now, today, {}
	for _, points in ipairs(line.members) do
		for _, point in ipairs(points) do
			local day = point[1]
			if day < today and not seen[day] then
				seen[day] = true
				local sum = ns.LineAt(line, day)
				if sum > most or sum == most and day < when then
					most, when = sum, day
				end
			end
		end
	end
	return most, when
end

-- The days to draw: every one of a few weeks, and fewer the longer it is.
function ns.ChartDays(first, today, most)
	local step, days = math.max(1, math.ceil((today - first) / most)), {}
	for day = today, first, -step do
		table.insert(days, 1, day)
	end
	if days[1] ~= first then
		table.insert(days, 1, first)
	end
	return days
end

-- Round amounts for the side of a chart, in copper.
function ns.ChartScale(low, high)
	-- A small change to a large amount still shows, and otherwise it starts at nothing.
	if low < high * 0.6 then
		low = 0
	end
	local spread, step = math.max(high - low, 100), 100
	local size, found = 1, false
	while not found do
		for _, part in ipairs({ 1, 2, 5 }) do
			step = 100 * size * part
			if spread / step <= 4.5 then
				found = true
				break
			end
		end
		size = size * 10
	end
	local bottom, top = math.floor(low / step) * step, math.ceil(high / step) * step
	if top == bottom then
		top = bottom + step
	end
	return bottom, top, step
end
