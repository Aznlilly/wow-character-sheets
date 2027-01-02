-- Window: what each page shows. How it looks is in Skin.lua, and where the
-- characters come from is in Data.lua.
local _, ns = ...
local skin = ns.skin
local C = skin.colors

local ROWS = {
	{ key = "character", label = "Character", hint = "Recorded automatically" },
	{ key = "gear", label = "Gear", hint = "Recorded automatically" },
	{ key = "bags", label = "Bags", hint = "Recorded automatically" },
	{ key = "bank", label = "Bank", hint = "Open your bank" },
	{ key = "mail", label = "Mail", hint = "Open a mailbox" },
	{ key = "professions", label = "Professions", hint = "Recorded automatically" },
	{ key = "progress", label = "Progress", hint = "Recorded automatically" },
	-- Not every character has these yet, so they aren't asked for.
	{ key = "talents", label = "Talents", later = true },
	{ key = "reputation", label = "Reputation", later = true },
	{ key = "legacy", label = "Legacy talents", later = true },
	{ key = "challenges", label = "Legacy challenges", later = true },
	{ key = "quests", label = "Quest log", later = true },
	{ key = "pastquests", label = "Quest history", later = true },
}

local function CountItems(containers)
	local count = 0
	for _, bag in pairs(containers or {}) do
		for _ in pairs(bag.slots) do
			count = count + 1
		end
	end
	return count
end

local function CountKeys(t)
	local count = 0
	for _ in pairs(t or {}) do
		count = count + 1
	end
	return count
end

local function Plural(count, word)
	return count .. " " .. word .. (count == 1 and "" or "s")
end

local function Describe(char, key)
	if key == "character" then
		return ("%s, level %d"):format(char.surname and (char.name .. " " .. char.surname) or char.name or "?", char.level or 0)
	elseif key == "gear" then
		return CountKeys(char.gear) .. " equipped"
	elseif key == "bags" then
		return Plural(CountItems(char.bags), "stack")
	elseif key == "bank" then
		return Plural(CountItems(char.bank), "stack")
	elseif key == "mail" then
		return Plural(char.mail and char.mail.total or 0, "message")
	elseif key == "professions" then
		return CountKeys(char.professions) .. " known"
	elseif key == "progress" then
		local ready = 0
		for _, row in ipairs(char.progress or {}) do
			ready = ready + (row.state == "ready" and 1 or 0)
		end
		return ready .. " done"
	elseif key == "talents" then
		local sets = ns.TalentSets(char, char.talents)
		return sets[1] and sets[1].points or "None yet"
	elseif key == "reputation" then
		return Plural(#(char.reputation or {}), "faction")
	elseif key == "legacy" then
		local spent = 0
		for _, tree in ipairs(char.legacy or {}) do
			spent = spent + tree.spent
		end
		return Plural(spent, "point") .. " spent"
	elseif key == "quests" then
		return Plural(#(char.quests or {}), "quest")
	elseif key == "pastquests" then
		return #(char.pastquests and char.pastquests.ids or {}) .. " finished"
	elseif key == "challenges" then
		return #(char.challenges and char.challenges.done or {}) .. " finished"
	end
end

-- Fishing, herbalism, skinning and riding, which have no window to open.
local NO_RECIPES = { [356] = true, [182] = true, [393] = true, [762] = true }

-- Each line is { label, text, state, detail } where state is "done", "todo" or
-- "error". The detail is for the report.
function ns.StatusLines()
	local char = ns.Character()
	local lines = {}
	if not char then
		return lines
	end
	for _, row in ipairs(ROWS) do
		if ns.errors[row.key] then
			lines[#lines + 1] = { row.label, "Couldn't be recorded", "error", ns.errors[row.key] }
		elseif char.scanned[row.key] then
			lines[#lines + 1] = { row.label, Describe(char, row.key), "done" }
		elseif not row.later then
			lines[#lines + 1] = { row.label, row.hint, "todo" }
		end
	end
	if ns.errors.recipes then
		lines[#lines + 1] = { "Recipes", "Couldn't be recorded", "error", ns.errors.recipes }
	end
	local recipesByName = {}
	for _, list in pairs(char.recipes or {}) do
		recipesByName[list.name or "?"] = list
	end
	local known = {}
	for id, profession in pairs(char.professions or {}) do
		known[#known + 1] = { id = id, name = profession.name or "?" }
	end
	table.sort(known, ns.ProfessionBefore)
	for _, profession in ipairs(known) do
		local id = profession.id
		local list = (char.recipes and char.recipes[id]) or recipesByName[profession.name]
		if list then
			lines[#lines + 1] = { profession.name, Plural(CountKeys(list.known), "recipe"), "done" }
		else
			lines[#lines + 1] = { profession.name, NO_RECIPES[id] and "No recipes to record" or "Open its window once", NO_RECIPES[id] and "done" or "todo" }
		end
	end
	return lines
end

local QUESTION_MARK = 134400

local NAV = {
	{ key = "characters", label = "Characters", icon = "characters" },
	{ key = "items", label = "Items", icon = "items" },
	{ key = "recipes", label = "Recipes", icon = "recipes" },
	{ key = "progress", label = "Progress", icon = "progress" },
	{ key = "gold", label = "Gold", icon = "gold" },
	{ key = "friends", label = "Sharing", icon = "friends" },
	{ key = "settings", label = "Settings", icon = "settings" },
}

-- Challenges are the one thing here that tells about more than the characters shared.
local WARNING = "Challenges and points count for your whole Battle.net account. Whoever sees them could work out that you have characters or accounts you haven't shared."

-- What can be shown and shared of a character. Those with a tab have their own place
-- on the character's page.
local PARTS = {
	{ key = "experience", label = "Experience", icon = "characters", help = "How far they are in their level, and how rested" },
	{ key = "gear", label = "Gear", help = "What they wear, with item levels", tab = true },
	{ key = "bags", label = "Bags", help = "Everything they carry", tab = true },
	{ key = "bank", label = "Bank", help = "Everything in the bank", tab = true },
	{ key = "mail", label = "Mail", help = "Items waiting in the mail, never who sent them", tab = true },
	{ key = "professions", label = "Professions", help = "Which ones, and how high", tab = true },
	{ key = "recipes", label = "Recipes", help = "What they can make, with materials" },
	{ key = "progress", label = "Progress", help = "Raids, keys, class and dungeon quests, riding", tab = true },
	{ key = "quests", label = "Quest log", icon = "recipes", help = "The quests they are on, and how far along", tab = "Quests" },
	{ key = "pastquests", label = "Quest history", icon = "recipes", help = "Every quest they finished",
		note = "It also shows on which days quests were finished, and so when a character was played." },
	{ key = "talents", label = "Talents", help = "Where the points of their class are", tab = true },
	{ key = "reputation", label = "Reputation", help = "What each faction thinks of them", tab = true },
	{ key = "legacy", label = "Legacy talents", help = "Their three trees, and where the points are", tab = "Legacy",
		note = "All your characters earn points together, so many points on a low level can hint at others." },
	{ key = "challenges", label = "Legacy challenges", help = "What is finished, and how many points were earned", note = WARNING, tone = "warn" },
	{ key = "gold", label = "Gold", help = "Each character's gold and the total" },
	{ key = "history", label = "Gold history", help = "What they had at the end of each day, as a graph", needs = "gold",
		note = "It also shows on which days a character's gold changed, and so when it was played." },
}
local function Lower(label)
	return (label:lower():gsub("^legacy", "Legacy"))
end
-- Shown on the tab of another part.
local WITH = { professions = "recipes", legacy = "challenges", quests = "pastquests" }
local MANY = 8 -- from here on, lists get a search field or are folded

local WIDTH, HEIGHT, SIDE = 1010, 690, 216
local MAIN = WIDTH - SIDE - 54 -- how wide the lines of a page are

local window
local pages = {}
local page, section = "characters", "gear"
local selected -- the key of the character that is open
local query, filter = "", {}

local function Money(amount)
	-- Copper only when there is nothing else.
	return GetMoneyString(amount >= 100 and amount - amount % 100 or amount, true)
end

local function List(words, last)
	if #words < 2 then
		return words[1] or ""
	end
	return table.concat(words, ", ", 1, #words - 1) .. " " .. (last or "and") .. " " .. words[#words]
end

-- ---- Tooltips

-- Friends' items come without the game's item ids, so theirs is put together
-- from the text the friend shared. All others are the game's own tooltip.
local function ItemTooltip(owner, source, stack, extra)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	local item = source.items[stack.id] or {}
	if source.tooltips then
		GameTooltip:SetText(ns.ItemName(source, stack), unpack(skin.QualityColor(item.quality)))
		if item.itemLevel then
			GameTooltip:AddLine("Item Level " .. item.itemLevel, 1, 0.82, 0)
		end
		for _, line in ipairs(source.tooltips[stack.link or ("item:" .. stack.id)] or {}) do
			if line.right then
				GameTooltip:AddDoubleLine(line.left, line.right, 1, 1, 1, 1, 1, 1)
			else
				GameTooltip:AddLine(line.left, 1, 1, 1, true)
			end
		end
	elseif not pcall(GameTooltip.SetHyperlink, GameTooltip, stack.link or ("item:" .. stack.id)) then
		GameTooltip:SetText(ns.ItemName(source, stack), unpack(skin.QualityColor(item.quality)))
	end
	if extra then
		GameTooltip:AddLine(" ")
		extra()
	end
	GameTooltip:Show()
end

local function LinkInChat(source, stack)
	if not source.tooltips and IsModifiedClick("CHATLINK") then
		local _, link = C_Item.GetItemInfo(stack.link or stack.id)
		if link then
			HandleModifiedItemClick(link)
		end
		return true
	end
	return false
end

-- ---- Characters

local function About(char)
	local parts = {}
	if char.level and char.level > 0 then
		parts[#parts + 1] = "Level " .. char.level
	end
	parts[#parts + 1] = char.race
	parts[#parts + 1] = char.class
	return table.concat(parts, " ")
end

local function Find(entries, key)
	for _, entry in ipairs(entries) do
		if entry.key == key then
			return entry
		end
	end
end

-- What the bar of a character shows, and what its tooltip says.
local function Level(entry)
	local one = ns.Experience(entry)
	if not one then
		return nil
	end
	local next = entry.char.level and entry.char.level > 0 and " to level " .. entry.char.level + 1 or ""
	return { share = one.share, rested = one.rested, left = ns.Percent(one.share) .. next, right = ns.RestedText(one) or "Not rested", one = one }
end

local function Wait(seconds)
	local hours = math.max(math.floor(seconds / 3600 + 0.5), 1)
	return hours < 48 and hours .. (hours == 1 and " hour" or " hours") or math.floor(hours / 24 + 0.5) .. " days"
end

local function LevelTip(owner, level, entry)
	local one = level.one
	GameTooltip:SetOwner(owner, "ANCHOR_BOTTOM")
	GameTooltip:SetText(level.left)
	GameTooltip:AddDoubleLine("Experience", BreakUpLargeNumbers(one.now) .. " / " .. BreakUpLargeNumbers(one.most), 1, 1, 1, 1, 1, 1)
	GameTooltip:AddDoubleLine("Rested XP", (one.about and "about " or "") .. BreakUpLargeNumbers(math.floor(one.rested * one.most + 0.5)), C.rest[1], C.rest[2], C.rest[3], 1, 1, 1)
	GameTooltip:AddLine(("Kills give double XP until it is used up. It is full at %d%% of a level%s."):format(math.floor(one.cap * 100 + 0.5),
		(one.ranks or 0) > 0 and (", with %d in Well Rested"):format(one.ranks) or ""), 1, 0.82, 0, true)
	if one.over >= 0.005 then
		local levels = math.floor(one.over)
		GameTooltip:AddLine(("It lasts until about %d%% into level %d."):format(math.floor((one.over - levels) * 100 + 0.5), entry.char.level + 1 + levels), C.rest[1], C.rest[2], C.rest[3], true)
	end
	if one.about or one.wait and not one.full then
		GameTooltip:AddLine(("Worked out from when they logged out %s. Full in about %s."):format(one.resting and "in an inn or a city" or "outside an inn or city", Wait(one.wait)), 0.7, 0.7, 0.7, true)
	end
	GameTooltip:Show()
end

local function OpenCharacter(entry, which)
	selected = entry.key
	section = which or section
	ns.OpenWindow("character")
end

local HOW = {
	gear = "Log in on this character to record its gear.",
	bags = "Log in on this character to record its bags.",
	bank = "Open the bank on this character.",
	mail = "Open a mailbox on this character.",
	professions = "Log in on this character to record its professions.",
	recipes = "Open each profession's window on this character.",
	progress = "Log in on this character to record its progress.",
	talents = "Log in on this character to record its talents.",
	reputation = "Log in on this character to record its reputation.",
	legacy = "Log in on this character to record its Legacy talents.",
	challenges = "Log in on this character to record its Legacy challenges.",
	quests = "Log in on this character to record its quests.",
	pastquests = "Log in on this character to record its finished quests.",
}
local NOTHING = {
	gear = "Nothing equipped",
	bags = "The bags are empty",
	bank = "The bank is empty",
	mail = "No mail",
	professions = "No professions learned",
	progress = "Nothing started yet",
	talents = "No talents yet",
	reputation = "No factions known yet",
	legacy = "No Legacy talents yet",
	quests = "No quests yet",
}

local function NotRecorded(entry, part)
	return { { empty = HOW[part] and (part == "quests" or part == "pastquests") and "recipes" or part, text = "Not recorded yet", sub = entry.mine and HOW[part]
		or (entry.person .. " shares this, but hasn't recorded it on this character yet.") } }
end

local function RecipeTip(source, recipe, extra)
	return function(row)
		local function materials()
			if #(recipe.reagents or {}) > 0 then
				GameTooltip:AddLine("Materials", 1, 0.82, 0)
				for _, reagent in ipairs(recipe.reagents) do
					GameTooltip:AddLine(reagent.count .. " x " .. ns.ItemName(source, reagent), 1, 1, 1)
				end
			end
			if extra then
				extra()
			end
		end
		if recipe.itemID then
			ItemTooltip(row, source, { id = recipe.itemID, count = 1 }, materials)
		else
			GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
			GameTooltip:SetText(recipe.name)
			materials()
			GameTooltip:Show()
		end
	end
end

local function RecipeIcon(source, recipe)
	local item = recipe.itemID and source.items[recipe.itemID]
	return recipe.icon or (item and item.icon) or QUESTION_MARK
end

-- Several to a line, as many as fit.
local function InRows(lines, all, perLine, key)
	for first = 1, #all, perLine do
		local some = {}
		for index = first, math.min(first + perLine - 1, #all) do
			some[#some + 1] = all[index]
		end
		lines[#lines + 1] = { [key] = some }
	end
	return lines
end

local PER_LINE = math.floor(MAIN / skin.CELL)

local function Cell(source, stack)
	local item = source.items[stack.id] or {}
	return {
		icon = item.icon or QUESTION_MARK, quality = item.quality, count = stack.count, source = source, stack = stack,
		tip = function(owner) ItemTooltip(owner, source, stack) end,
		click = function() LinkInChat(source, stack) end,
	}
end

-- One place on the character: the item in it, or its outline.
local function Worn(part, slot)
	local stack = part.data[slot[1]]
	if not stack then
		return { hollow = true, text = "Empty", color = C.faint, sub = slot[2] }
	end
	local item = part.source.items[stack.id] or {}
	-- A shirt and a tabard have a level too, but nobody cares.
	local level = slot[1] ~= 4 and slot[1] ~= 19 and item.itemLevel
	return {
		icon = item.icon or QUESTION_MARK, quality = item.quality, text = ns.ItemName(part.source, stack), color = skin.QualityColor(item.quality),
		sub = slot[2] .. (level and level > 1 and (", level " .. level) or ""),
		tip = function(owner) ItemTooltip(owner, part.source, stack) end,
		click = function() LinkInChat(part.source, stack) end,
	}
end

-- Laid out like the game's own character window: two sides, then the weapons.
local LEFT, RIGHT, WEAPONS = { 1, 2, 3, 15, 5, 4, 19, 9 }, { 10, 6, 7, 8, 11, 12, 13, 14 }, { 16, 17, 18 }
local slots = {}
for _, slot in ipairs(ns.SLOTS) do
	slots[slot[1]] = slot
end

local function GearLines(entry, part)
	if not next(part.data) then
		return { { empty = "gear", text = NOTHING.gear } }
	end
	local doll, me = {}, ns.Character()
	for _, side in ipairs({ LEFT, RIGHT, WEAPONS }) do
		for _, slot in ipairs(side) do
			doll[#doll + 1] = Worn(part, slots[slot])
		end
	end
	return { {
		doll = doll, char = entry.char, live = entry.mine and me ~= nil and entry.key == me.guid, figure = entry.figure,
		-- Only the app can bring pictures of characters who aren't here.
		missing = entry.mine and "You see them here while you play them." or not ns.shared and "The companion app adds their armory picture."
			or (entry.char.level or 0) < 10 and "The armory shows characters from level 10." or "No armory picture yet.",
	} }
end

local function MailLines(entry, part)
	local lines = {}
	for _, message in ipairs(part.data.messages or {}) do
		local money = message.money and message.money > 0 and Money(message.money) or ""
		lines[#lines + 1] = { heading = message.subject or "No subject", small = true, sub = message.sender and ("from " .. message.sender) or "", right = money }
		local cells = {}
		for _, stack in ipairs(message.items or {}) do
			cells[#cells + 1] = Cell(part.source, stack)
		end
		InRows(lines, cells, PER_LINE, "cells")
	end
	local waiting = (part.data.total or 0) - #(part.data.messages or {})
	if waiting > 0 then
		lines[#lines + 1] = { note = Plural(waiting, "more message") .. " waiting. The game shows them once you take some out." }
	end
	return #lines > 0 and lines or { { empty = "mail", text = NOTHING.mail } }
end

local function BagLines(entry, part, which)
	local ids, cells, used, size = {}, {}, 0, 0
	for id, bag in pairs(part.data) do
		ids[#ids + 1] = id
		size = size + bag.size
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		for slot = 1, part.data[id].size do
			local stack = part.data[id].slots[slot]
			used = used + (stack and 1 or 0)
			cells[#cells + 1] = stack and Cell(part.source, stack) or { hollow = true }
		end
	end
	if used == 0 then
		return { { empty = which, text = NOTHING[which] } }
	end
	local lines = {}
	-- What a friend shares doesn't say how big the bags are.
	if entry.mine then
		lines[1] = { bar = used / size, text = ("%d of %d slots used"):format(used, size), color = skin.ClassColor(entry.char) }
	end
	return InRows(lines, cells, PER_LINE, "cells")
end

local function ProfessionLines(entry)
	-- Skills and recipes are shared and recorded separately.
	if not entry.parts.professions and not entry.parts.recipes then
		return NotRecorded(entry, "professions")
	end
	local lines, source = {}, entry.parts.recipes and entry.parts.recipes.source
	for _, profession in ipairs(ns.Professions(entry)) do
		local ranked = profession.rank and profession.maxRank and profession.maxRank > 0
		lines[#lines + 1] = {
			bar = ranked and profession.rank / profession.maxRank or 0, text = profession.name, color = skin.ClassColor(entry.char),
			right = (#profession.recipes > 0 and (Plural(#profession.recipes, "recipe") .. "     ") or "") .. (ranked and ("Current skill level:  " .. skin.Colored(profession.rank .. " / " .. profession.maxRank, C.text)) or ""),
		}
		local rows = {}
		for _, recipe in ipairs(profession.recipes) do
			local item = recipe.itemID and source.items[recipe.itemID] or {}
			local materials = {}
			for _, reagent in ipairs(recipe.reagents or {}) do
				materials[#materials + 1] = reagent.count .. " " .. ns.ItemName(source, reagent)
			end
			rows[#rows + 1] = {
				icon = RecipeIcon(source, recipe), quality = item.quality, text = recipe.name, color = skin.QualityColor(item.quality),
				sub = table.concat(materials, ", "), tip = RecipeTip(source, recipe),
			}
		end
		InRows(lines, rows, 2, "pair")
	end
	if #lines == 0 then
		return { { empty = "professions", text = NOTHING.professions } }
	end
	local state = ns.State(entry, "recipes")
	if state == "private" then
		table.insert(lines, 1, { note = entry.person .. " doesn't share recipes." })
	elseif state == "unrecorded" then
		table.insert(lines, 1, { note = entry.mine and "To add the recipes, open each profession's window once on this character."
			or (entry.person .. " hasn't recorded this character's recipes yet.") })
	end
	return lines
end

-- What each state is called, and its color. A key is ready to be used. Everything else
-- is simply done.
local STATES = { ready = { "Done", "good" }, missing = { "Key missing", "warn" }, started = { "Started", "text" }, none = { "Not started", "faint" } }
local KEYS = { raid = true, door = true, shortcut = true, summon = true, later = true }

local function ProgressText(row)
	if row.state == "started" and row.steps > 1 then
		return row.step .. " of " .. row.steps
	elseif row.state == "ready" and KEYS[row.group] then
		return "Ready"
	elseif row.state == "none" and row.steps == 0 then
		return "Not yet"
	end
	return (STATES[row.state] or STATES.none)[1]
end

-- A raid counts bosses that were ever beaten. This is about the current week, which is
-- over when the raid resets, whether or not that character was played since.
local function ThisWeek(row)
	if row.group ~= "boss" then
		return nil
	elseif row.reset and row.reset > GetServerTime() then
		return ("This week: %d of %d, until %s"):format(row.week or 0, row.steps, date("%b %d", row.reset))
	end
	return "This week: none"
end

-- Rows that were opened, until the next /reload.
local opened = {}
local function Toggle(key)
	return function()
		opened[key] = not opened[key]
		ns.RefreshWindow()
	end
end

local DEEDS = { done = { "Done", "good" }, active = { "In the quest log", "gold" }, skipped = { "Skipped", "faint" } }

-- What is left comes first where the order means nothing.
local function InOrder(row, parts)
	if row.group ~= "dungeon" and row.group ~= "boss" then
		return parts
	end
	local rank, out = { active = 1, done = 3, skipped = 4 }, {}
	for at, part in ipairs(parts) do
		out[at] = { part = part, at = at }
	end
	table.sort(out, function(a, b)
		local one, other = rank[a.part.state] or 2, rank[b.part.state] or 2
		return one < other or one == other and a.at < b.at
	end)
	for at, sorted in ipairs(out) do
		out[at] = sorted.part
	end
	return out
end

-- What the game hasn't named yet.
local function Unnamed(row, shown)
	local left = row.group == "boss" and (row.steps or 0) - shown or 0
	return left > 0 and { step = left .. (left == 1 and " more boss" or " more bosses") .. ". The game shows the names once you are saved to the raid." } or nil
end

-- One character's quests or bosses of a row.
local function PartLines(row)
	local lines = {}
	for _, part in ipairs(InOrder(row, row.parts)) do
		local state = DEEDS[part.state] or { "Missing", "faint" }
		lines[#lines + 1] = { step = part.name, state = part.state, right = state[1], rightColor = C[state[2]] }
	end
	lines[#lines + 1] = Unnamed(row, #lines)
	lines[#lines].last = true
	return lines
end

-- Headings for the groups. In groups with a line below, what nobody has begun takes one
-- line in all, which opens. `draw` gives a row and what is below it.
local SHORT = { later = "Not open in the game yet: %s.", dungeon = "Not started: %s.", boss = "Not started: %s." }
local function Grouped(lines, list, draw, place)
	local groups = {}
	for _, row in ipairs(list) do
		groups[row.group or ""] = groups[row.group or ""] or {}
		table.insert(groups[row.group or ""], row)
	end
	local function put(row)
		local line, below = draw(row)
		lines[#lines + 1] = line
		for _, each in ipairs(below or {}) do
			lines[#lines + 1] = each
		end
	end
	local function add(title, rows, short)
		local rest = {}
		lines[#lines + 1] = { heading = title }
		for _, row in ipairs(rows) do
			if short and row.begun == 0 then
				rest[#rest + 1] = row
			else
				put(row)
			end
		end
		if #rest > 0 then
			local names, key = {}, place .. "/" .. title
			for index, row in ipairs(rest) do
				names[index] = row.name
			end
			local open = opened[key] or false
			local text, all = short:match("^([^:]+)"), table.concat(names, ", ")
			lines[#lines + 1] = { text = text .. " (" .. #rest .. ")", sub = not open and all or nil, color = C.dim, open = open, click = Toggle(key) }
			for _, row in ipairs(open and rest or {}) do
				put(row)
			end
		end
	end
	for _, group in ipairs(ns.PROGRESS_GROUPS) do
		if groups[group[1]] then
			add(group[2], groups[group[1]], SHORT[group[1]])
			groups[group[1]] = nil
		end
	end
	-- From a newer version.
	for _, rows in pairs(groups) do
		add("More", rows)
	end
	return lines
end

local function ProgressLines(entry, part)
	if #part.data == 0 then
		return { { empty = "progress", text = NOTHING.progress } }
	end
	local whole, guid = false, entry.char.guid or ns.FullName(entry.char)
	local lines = Grouped({}, ns.Progress({ entry }), function(found)
		local row = found.owners[1].row
		local notes = {}
		for _, text in ipairs({ row.key or "", ThisWeek(row) or "", row.bank and "In the bank" or row.note or "" }) do
			if text ~= "" then
				notes[#notes + 1] = text
			end
		end
		local key = guid .. "/" .. (row.group or "") .. "/" .. row.name
		local open
		if row.parts then
			open = opened[key] or false
		end
		return {
			icon = row.icon, text = row.name, sub = table.concat(notes, ".  "), short = not row.icon, open = open, room = true, click = row.parts and Toggle(key) or nil,
			right = ProgressText(row), rightColor = C[(STATES[row.state] or STATES.none)[2]], color = row.state == "none" and C.dim or C.text,
		}, open and PartLines(row) or nil
	end, guid)
	for _, row in ipairs(part.data) do
		whole = whole or row.state == "none"
	end
	if not whole then
		lines[#lines + 1] = { note = "Everything else isn't started." }
	end
	return lines
end

local function IsOpen(entry, key)
	if key == "gold" then
		return entry.gold ~= nil
	end
	return ns.State(entry, key) ~= "private"
end

local function TalentTip(name, sub, about)
	return function(frame)
		GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
		GameTooltip:SetText(name)
		GameTooltip:AddLine(sub, unpack(C.gold))
		if about then
			GameTooltip:AddLine(about, 1, 1, 1, true)
		end
		GameTooltip:Show()
	end
end

-- The talents of a tree in the rows and columns of the game. When that is too many
-- columns to read the names, each row is simply filled from the left.
local MOST_COLUMNS = 6
local function TreeLine(tree)
	local columns, cells, row, last = {}, {}, 0, nil
	local places = {}
	for _, talent in ipairs(tree.talents) do
		if not places[talent.x] then
			places[talent.x] = true
			columns[#columns + 1] = talent.x
		end
	end
	table.sort(columns)
	for at, x in ipairs(columns) do
		places[x] = at
	end
	local fits, at, most = #columns <= MOST_COLUMNS, 0, 1
	for _, talent in ipairs(tree.talents) do
		if talent.y ~= last or not fits and at == MOST_COLUMNS then
			row, at, last = row + 1, 0, talent.y
		end
		at = at + 1
		most = math.max(most, fits and #columns or at)
		cells[#cells + 1] = {
			row = row, column = fits and places[talent.x] or at, text = talent.name, icon = talent.icon, rank = talent.rank, max = talent.max,
			tip = TalentTip(talent.name, ("%d of %d points"):format(talent.rank, talent.max), talent.about),
		}
	end
	return { tree = cells, rows = row, across = most }
end

local function AddTrees(lines, trees)
	for _, tree in ipairs(trees) do
		lines[#lines + 1] = { heading = tree.name, right = tree.spent == 0 and "No points" or Plural(tree.spent, "point"), plain = tree.spent == 0 }
		if #tree.talents > 0 then
			lines[#lines + 1] = TreeLine(tree)
		end
	end
end

-- Three trees next to each other, as in the game. Pointing at a talent says what it is.
local function ClassTrees(set, class)
	local trees = {}
	for index, tree in ipairs(set.trees) do
		local needs, names, ranks, cells = {}, {}, {}, {}
		for _, talent in ipairs(tree.talents) do
			names[talent.id], ranks[talent.id] = talent.name, talent.rank
		end
		local links = {}
		for _, link in ipairs(tree.links) do
			local from, to = tree.places[link[1]], tree.places[link[2]]
			if from and to then
				needs[link[2]] = names[link[1]]
				links[#links + 1] = { from = from, to = to, on = ranks[link[2]] > 0 }
			end
		end
		for at, talent in ipairs(tree.talents) do
			local place = tree.places[talent.id]
			local sub = ("%d of %d points"):format(talent.rank, talent.max) .. (needs[talent.id] and "\nNeeds " .. needs[talent.id] or "")
			cells[at] = { column = place[1], row = place[2], icon = talent.icon, rank = talent.rank, max = talent.max, tip = TalentTip(talent.name, sub, talent.about) }
		end
		trees[index] = { name = tree.name, icon = tree.icon, spent = tree.spent, columns = tree.columns, cells = cells, links = links }
	end
	return { trees = trees, rows = set.rows, art = class and "talent-background-" .. class:lower() }
end

local function TalentLines(entry, part)
	local lines, sets = {}, ns.TalentSets(entry.char, part.data)
	for _, set in ipairs(sets) do
		if #sets > 1 then
			lines[#lines + 1] = { heading = set.set == 1 and "First set" or "Second set", sub = set.active and skin.Colored("In use", C.good) or "Not in use", right = set.points, plain = not set.active, first = #lines == 0 }
		end
		lines[#lines + 1] = ClassTrees(set, entry.char.classFile)
	end
	return #lines > 0 and lines or { { empty = "talents", text = NOTHING.talents } }
end

-- From hated to exalted.
local STANDINGS = { C.bad, C.bad, C.warn, C.dim, C.good, C.good, C.good, C.gold }
local function StandingText(one)
	return one.label .. (one.most > 0 and ("   %s / %s"):format(BreakUpLargeNumbers(one.value), BreakUpLargeNumbers(one.most)) or "")
end

local function ReputationLines(part)
	local lines, groups, byName = {}, {}, {}
	for _, one in ipairs(part.data) do
		local group = byName[one.group]
		if not group then
			group = { name = one.group }
			byName[one.group], groups[#groups + 1] = group, group
		end
		group[#group + 1] = one
	end
	for _, group in ipairs(groups) do
		lines[#lines + 1] = { heading = group.name ~= "" and group.name or "Other" }
		for _, one in ipairs(group) do
			local color = STANDINGS[one.standing] or C.dim
			lines[#lines + 1] = {
				bar = one.most > 0 and math.min(one.value / one.most, 1) or one.standing == 8 and 1 or 0, text = one.name, color = color,
				right = skin.Colored(one.label, color) .. (one.most > 0 and ("   %s / %s"):format(BreakUpLargeNumbers(one.value), BreakUpLargeNumbers(one.most)) or ""),
			}
		end
	end
	return #lines > 0 and lines or { { empty = "reputation", text = NOTHING.reputation } }
end

local function ChallengeLines(lines, entry, part, place)
	local data = part.data
	lines[#lines + 1] = { heading = "Challenges", right = data.most and ("%d of %d points earned"):format(data.points, data.most) or Plural(data.points, "point") .. " earned" }
	local whose = entry.mine and "Points are earned by all characters of your Battle.net account together."
		or "Points are earned by all characters of a Battle.net account together."
	lines[#lines + 1] = { note = whose }
	-- As in the game: groups, what is in them, and what each challenge asks for.
	local own = entry.mine and entry.char.challengeSteps or nil
	local function Challenge(row, key, inset)
		local about, open = row.about, opened[key] or false
		local steps = ns.ChallengeSteps(row, entry.mine and (own or {}) or nil)
		local right, color = "Not finished", C.faint
		if row.mine then
			right, color = row.day and ns.DayText(row.day) or "Finished", C.good
		elseif row.done then
			right, color = "By another character", C.dim
		elseif #steps == 1 and steps[1].most and (steps[1].have or 0) > 0 then
			right = ("%s of %s"):format(BreakUpLargeNumbers(steps[1].have), BreakUpLargeNumbers(steps[1].most))
		elseif #steps > 1 then
			local ready = 0
			for _, step in ipairs(steps) do
				ready = ready + (step.done and 1 or 0)
			end
			right = ready > 0 and ("%d of %d"):format(ready, #steps) or right
		end
		lines[#lines + 1] = {
			icon = about.icon or QUESTION_MARK, gray = not row.mine, text = about.name, color = not row.mine and C.dim or nil, sub = about.about,
			right = right, rightColor = color, open = open, room = true, click = Toggle(key), inset = inset,
		}
		if not open then
			return
		end
		-- The row only has room for one line of it.
		if about.about and skin.CountLines("small", about.about, 420) > 1 then
			lines[#lines + 1] = { note = about.about, inset = inset + 42 }
		end
		for _, step in ipairs(steps) do
			local count = step.most and (step.have and ("%s of %s"):format(BreakUpLargeNumbers(step.have), BreakUpLargeNumbers(step.most)) or BreakUpLargeNumbers(step.most))
			lines[#lines + 1] = { step = step.name, state = step.done and "done" or nil, right = count or step.done and "Done" or "", rightColor = step.done and C.good or C.faint, inset = inset + 26 }
		end
		if (about.points or 0) > 0 then
			lines[#lines + 1] = { step = "Worth " .. Plural(about.points, "Legacy point"), state = row.mine and "done" or nil, inset = inset + 26 }
		end
		if lines[#lines].step then
			lines[#lines].last = true
		end
	end
	local function Group(group, key, inset)
		local open = opened[key] or false
		lines[#lines + 1] = {
			text = group.name, open = open, room = true, click = Toggle(key), color = group.mine + group.others == 0 and C.dim or nil, inset = inset,
			sub = group.others > 0 and (group.others .. " finished by another character") or nil,
			right = ("%d of %d"):format(group.mine, group.total), rightColor = group.mine > 0 and C.text or C.faint,
		}
		if open then
			for _, sub in ipairs(group.subs) do
				Group(sub, key .. "/" .. sub.name, inset + 22)
			end
			for _, row in ipairs(group.rows) do
				Challenge(row, key .. "//" .. row.about.name, inset + 22)
			end
		end
	end
	for _, group in ipairs(ns.Challenges(data)) do
		Group(group, place .. "/challenge/" .. group.name, 0)
	end
end

local QUEST_STATES = { ready = { "Ready to hand in", C.good }, failed = { "Failed", C.bad }, done = { "Finished", C.good }, active = { "In the log", C.dim } }

local function CopyQuest(id, name)
	ns.ShowCopy(name, "Press Ctrl+C, then paste the link in your browser with Ctrl+V.", ns.QuestLink(id))
end

local function QuestTip(name, sub, click)
	return function(frame)
		GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
		GameTooltip:SetText(name)
		if sub then
			GameTooltip:AddLine(sub, unpack(C.gold))
		end
		GameTooltip:AddLine(click, 1, 1, 1, true)
		GameTooltip:Show()
	end
end

local function QuestLogLines(lines, part, place)
	lines[#lines + 1] = { heading = "Quest log", right = Plural(#part.data, "quest") }
	if #part.data == 0 then
		lines[#lines + 1] = { note = "The quest log is empty." }
	end
	for _, group in ipairs(ns.QuestLog(part.data)) do
		lines[#lines + 1] = { note = group.name }
		for _, quest in ipairs(group.quests) do
			local key, ready = place .. "/quest/" .. quest.id, 0
			local open = opened[key] or false
			for _, step in ipairs(quest.steps) do
				ready = ready + (step.done and 1 or 0)
			end
			local one, state = #quest.steps == 1 and quest.steps[1], QUEST_STATES[quest.state] or QUEST_STATES.active
			lines[#lines + 1] = {
				text = quest.name, sub = quest.level > 0 and "Level " .. quest.level or nil, short = true, open = open, room = true, click = Toggle(key),
				right = quest.state ~= "active" and state[1] or one and one.most > 1 and ("%d of %d"):format(one.have, one.most) or #quest.steps > 1 and ("%d of %d"):format(ready, #quest.steps) or "",
				rightColor = quest.state ~= "active" and state[2] or C.faint,
			}
			if open then
				for _, step in ipairs(quest.steps) do
					lines[#lines + 1] = {
						step = step.text, state = step.done and "done" or nil, right = step.most > 1 and ("%d of %d"):format(step.have, step.most) or step.done and "Done" or "",
						rightColor = step.done and C.good or C.faint,
					}
				end
				lines[#lines + 1] = { step = "Copy the Wowhead link", last = true, click = function() CopyQuest(quest.id, quest.name) end }
			end
		end
	end
end

local LATELY = 10
local function PastQuestLines(lines, part, place)
	local lately, places, noDay = ns.PastQuests(part.data)
	local function Quest(quest, right, inset)
		lines[#lines + 1] = {
			step = quest.name, state = "done", right = right, rightColor = C.faint, inset = inset,
			click = function() CopyQuest(quest.id, quest.name) end,
			tip = QuestTip(quest.name, quest.level and "Level " .. quest.level or nil, "Click to copy the Wowhead link."),
		}
	end
	lines[#lines + 1] = { heading = "Quest history", right = #part.data.ids .. " finished" }
	if #part.data.ids == 0 then
		lines[#lines + 1] = { note = "No quests finished yet." }
		return
	end
	if noDay > 0 then
		lines[#lines + 1] = { note = "The game doesn't say when a quest was finished, so only quests handed in since this addon started recording them have a day." }
	end
	local function Fold(key, text, count)
		local open = opened[key] or false
		lines[#lines + 1] = { text = text, right = tostring(count), rightColor = C.faint, open = open, room = true, click = Toggle(key) }
		return open
	end
	if #lately > 0 then
		local key = place .. "/lately"
		lines[#lines + 1] = { note = "Finished lately" }
		for index, quest in ipairs(lately) do
			if index > LATELY and not opened[key] then
				break
			end
			Quest(quest, ns.DayText(quest.day), 0)
		end
		if #lately > LATELY then
			lines[#lines + 1] = { step = opened[key] and "Show fewer" or "Show all " .. #lately, click = Toggle(key) }
		end
		lines[#lines].last = true
	end
	lines[#lines + 1] = { note = "By place" }
	for _, group in ipairs(places) do
		if Fold(place .. "/place/" .. group.name, group.name, #group.quests) then
			for _, quest in ipairs(group.quests) do
				Quest(quest, (quest.level and "Level " .. quest.level or "") .. (quest.day and ".  " .. ns.DayText(quest.day) or ""), 22)
			end
			lines[#lines].last = true
		end
	end
end

-- The log, and below that what was finished, if both are there to see.
local function QuestLines(entry)
	local lines, log, past = {}, entry.parts.quests, entry.parts.pastquests
	if not log and not past then
		return NotRecorded(entry, IsOpen(entry, "quests") and "quests" or "pastquests")
	end
	if log then
		QuestLogLines(lines, log, entry.key)
	end
	if past then
		PastQuestLines(lines, past, entry.key)
	end
	return lines
end

-- Where the points are, and below that the challenges, if both are there to see.
local function LegacyLines(entry)
	local lines, talents, challenges = {}, entry.parts.legacy, entry.parts.challenges
	if talents then
		AddTrees(lines, ns.LegacyTrees(talents.data))
	elseif not challenges then
		return NotRecorded(entry, IsOpen(entry, "legacy") and "legacy" or "challenges")
	elseif ns.State(entry, "legacy") == "private" then
		lines[1] = { note = entry.person .. " doesn't share Legacy talents." }
	end
	if challenges then
		ChallengeLines(lines, entry, challenges, entry.key)
	end
	return #lines > 0 and lines or { { empty = "legacy", text = NOTHING.legacy } }
end

local function SectionLines(entry, which)
	if which == "professions" then
		return ProfessionLines(entry)
	elseif which == "legacy" then
		return LegacyLines(entry)
	elseif which == "quests" then
		return QuestLines(entry)
	end
	local part = entry.parts[which]
	if not part then
		return NotRecorded(entry, which)
	elseif which == "gear" then
		return GearLines(entry, part)
	elseif which == "mail" then
		return MailLines(entry, part)
	elseif which == "progress" then
		return ProgressLines(entry, part)
	elseif which == "talents" then
		return TalentLines(entry, part)
	elseif which == "reputation" then
		return ReputationLines(part)
	end
	return BagLines(entry, part, which)
end

-- Everyone, with the owner's gold in all and for each WoW account.
-- What to do the first time, above the characters until it is put away.
local function FirstSteps(lines)
	local char = ns.Character()
	local scanned = char and char.scanned or {}
	local crafts = true
	for _, line in ipairs(ns.StatusLines()) do
		if line[2] == "Open its window once" then
			crafts = false
		end
	end
	local function step(text, sub, done)
		lines[#lines + 1] = { text = text, sub = sub, dot = done and "good" or "warn", right = done and "Done" or "" }
	end
	lines[#lines + 1] = { heading = "First steps", sub = "Once with each character you play" }
	step("Just play", "What you wear and carry, your gold and your professions are recorded by themselves.", scanned.gear ~= nil and scanned.bags ~= nil)
	step("Open your bank and a mailbox", "The game only shows what's in them while they're open.", scanned.bank ~= nil and scanned.mail ~= nil)
	step("Open the window of each crafting profession", "That records which recipes you know.", scanned.professions ~= nil and crafts)
	lines[#lines + 1] = { buttons = {
		{ text = "Got it", kind = "main", click = function()
			ns.db.settings.welcomed = true
			ns.RefreshWindow()
		end },
		{ text = "Share with a friend", click = function() ns.OpenWindow("friends") end },
	} }
end

function pages.characters(parent)
	parent.title:SetText("Characters")
	local list = skin.List(parent, MAIN)
	list:SetPoint("TOPLEFT", 0, -52)
	list:SetPoint("BOTTOMLEFT")
	local gold = skin.Text(parent, "heading", "gold")
	gold:SetPoint("TOPRIGHT", -22, -8)
	local label = skin.Text(parent, "small", "dim")
	label:SetPoint("RIGHT", gold, "LEFT", -10, -1)
	label:SetText("Your gold")
	parent.list, parent.gold = list, gold

	return function()
		local lines, total = {}, 0
		if not ns.db.settings.welcomed then
			FirstSteps(lines)
		end
		local function gather(group)
			local cards = {}
			for index, entry in ipairs(group.entries) do
				local facts = {}
				for _, profession in ipairs(ns.Professions(entry)) do
					if profession.rank and (profession.maxRank or 0) > 0 then
						facts[#facts + 1] = { profession.name, profession.rank .. " / " .. profession.maxRank }
					end
				end
				if entry.gold then
					table.insert(facts, 1, { "Gold", Money(entry.gold), "gold" })
				end
				cards[index] = {
					crest = entry.char, text = ns.FullName(entry.char), color = skin.ClassColor(entry.char), sub = About(entry.char),
					facts = facts, level = Level(entry), online = ns.IsPlaying(entry), saved = (entry.saved or 0) > 0 and "Saved " .. ns.Clock(entry.saved) or nil, click = function() OpenCharacter(entry) end,
				}
			end
			InRows(lines, cards, skin.CARDS, "cards")
		end
		local function heading(name, group, more)
			local at, friend = 0, group.entries[1].friend
			for _, entry in ipairs(group.entries) do
				at = math.max(at, entry.at or 0)
			end
			more.heading, more.right = name, group.gold and (Money(group.gold) .. (group.partial and " shared" or "")) or ""
			if not more.under then
				more.sub = friend and ns.IsConnected(friend) and skin.Colored("Live", C.good) or at > 0 and ("Updated " .. ns.Ago(at)) or ""
			end
			lines[#lines + 1] = more
		end
		local people = ns.People(ns.Entries())
		for index, person in ipairs(people) do
			local several = #person.groups > 1
			if person.mine then
				total = total + (person.gold or 0)
				if several then
					lines[#lines + 1] = { caption = "My accounts" }
				end
			elseif index == 1 or people[index - 1].mine then
				lines[#lines + 1] = { caption = "Friends" }
			end
			if not person.mine then
				heading(person.person, person, {})
			end
			for _, group in ipairs(person.groups) do
				if person.mine then
					heading(several and not group.account and "This account" or ns.GroupName(group), group, {})
				elseif several and group.account then
					heading(group.account, group, { small = true, under = true })
				end
				gather(group)
			end
		end
		gold:SetText(Money(total))
		skin.Fill(list, #lines > 0 and lines or { { empty = "characters", text = "No characters yet" } }, "characters")
	end
end

function pages.character(parent)
	local hero = CreateFrame("Frame", nil, parent)
	hero:SetPoint("TOPLEFT")
	hero:SetSize(MAIN, 88)
	skin.Box(hero, "panel")
	local tint = skin.Box(hero, "text", nil, "BORDER")
	local crest = skin.CreateCrest(hero, 56)
	crest:SetPoint("LEFT", 18, 0)
	local name, about = skin.Text(hero, "title"), skin.Text(hero, "body", "dim")
	name:SetPoint("TOPLEFT", 92, -17)
	about:SetPoint("TOPLEFT", 93, -52)
	name:SetPoint("TOPRIGHT", -220, -17)
	about:SetPoint("TOPRIGHT", -220, -52)
	local facts = {}
	for index, label in ipairs({ "Gold", "Item level", "Experience" }) do
		local value, under = skin.Text(hero, "heading", index == 1 and "gold" or "text"), skin.Text(hero, "small", "dim")
		under:SetText(label)
		facts[index] = { value = value, under = under }
	end
	-- The gold leads to how it came about.
	-- The gold it has now. The small graph next to the word opens the Gold page.
	local GRAPH = 17
	local purse = CreateFrame("Button", nil, hero)
	purse:SetPoint("TOPLEFT", facts[1].value, -8, 6)
	purse:SetPoint("BOTTOMRIGHT", facts[1].under, 8 + GRAPH, -6)
	purse.icon = skin.Picture(purse, "icon-history", 12, "dim")
	purse.icon:SetPoint("LEFT", facts[1].under, "RIGHT", GRAPH - 12, 0)
	purse:SetScript("OnEnter", function(self)
		skin.Paint(self.icon, C.text)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		GameTooltip:SetText("Show gold over time")
		GameTooltip:Show()
	end)
	purse:SetScript("OnLeave", function(self)
		skin.Paint(self.icon, C.dim)
		GameTooltip:Hide()
	end)
	parent.purse, parent.facts = purse, facts
	-- The whole lower edge is how far the level is.
	local meter = skin.CreateMeter(hero)
	meter:SetPoint("BOTTOMLEFT", 93, 14)
	meter:SetPoint("BOTTOMRIGHT", -20, 14)
	local hover = CreateFrame("Frame", nil, hero)
	hover:SetPoint("TOPLEFT", meter, 0, 7)
	hover:SetPoint("BOTTOMRIGHT", meter, 0, -11)
	hover:EnableMouse(true)
	hover:SetScript("OnLeave", function() GameTooltip:Hide() end)
	parent.meter, parent.hover = meter, hover

	local tabs = {}
	for _, info in ipairs(PARTS) do
		-- The others are shown on another tab, or at the top.
		if info.tab then
			local tab = CreateFrame("Button", nil, parent)
			tab.back = skin.Box(tab, "raised")
			tab.icon, tab.label = skin.Picture(tab, "icon-" .. (info.icon or info.key), 15), skin.Text(tab, "bold")
			tab.icon:SetPoint("LEFT", 12, 0)
			tab.label:SetText(info.tab == true and info.label or info.tab)
			tab:SetScript("OnClick", function()
				section = info.key
				ns.RefreshWindow()
			end)
			tabs[info.key] = tab
		end
	end
	local detail = skin.List(parent, MAIN)
	detail:SetPoint("TOPLEFT", 0, -148)
	detail:SetPoint("BOTTOMLEFT", 0, 24)
	local lock = skin.Picture(parent, "icon-lock", 13, "faint")
	lock:SetPoint("BOTTOMLEFT", 2, 2)
	local hidden = skin.Text(parent, "small", "faint")
	hidden:SetPoint("LEFT", lock, "RIGHT", 8, 0)
	local second = skin.Text(parent, "small", "faint")
	second:SetPoint("BOTTOMLEFT", 23, 2)
	-- How old the open tab is, when it's not from today.
	local age = skin.Text(parent, "small", "faint")
	age:SetPoint("BOTTOMRIGHT", -22, 2)
	-- Who sees this character, to change right here.
	local open
	local function Friends()
		local friends = {}
		for _, friend in ipairs(ns.db.friends) do
			if friend.kind ~= "own" and not friend.sheet then
				friends[#friends + 1] = friend
			end
		end
		return friends
	end
	local seenBy = skin.Button(parent, "Not shared", nil, function()
		local entry, rows = open, {}
		for _, friend in ipairs(Friends()) do
			rows[#rows + 1] = { friend = friend, text = ns.FriendName(friend), on = ns.IsShared(friend, entry) }
		end
		ns.Pick({
			char = entry.char, title = "Who sees " .. ns.FullName(entry.char) .. "?", text = "Each friend sees the parts you chose for them.", rows = rows,
			label = function(count) return count == 0 and "Share with nobody" or "Share with " .. count end,
			done = function()
				for _, row in ipairs(rows) do
					if row.on ~= ns.IsShared(row.friend, entry) then
						ns.ShareCharacter(row.friend, entry, row.on)
					end
				end
			end,
		})
	end)
	seenBy:SetPoint("TOPRIGHT", -22, -101)
	parent.detail, parent.hidden, parent.tabs, parent.seenBy = detail, hidden, tabs, seenBy

	return function()
		local entries, me = ns.Entries(), ns.Character()
		local entry = Find(entries, selected) or (me and Find(entries, me.guid)) or entries[1]
		if not entry then
			ns.OpenWindow("characters")
			return
		end
		selected = entry.key
		-- Only parts that are shared get a tab. The rest is named at the bottom.
		local shown, first, x, private, row = nil, nil, 0, {}, {}
		for _, info in ipairs(PARTS) do
			local open, tab = IsOpen(entry, info.key), tabs[info.key]
			if not open and (not info.needs or IsOpen(entry, info.needs)) then
				private[#private + 1] = Lower(info.label)
			end
			if tab then
				-- Recipes are listed under their profession, and challenges under the talents.
				open = open or (WITH[info.key] ~= nil and IsOpen(entry, WITH[info.key]))
				tab:SetShown(open)
				if open then
					row[#row + 1], x = tab, x + math.ceil(tab.label:GetStringWidth()) + 52
					first = first or info.key
					shown = info.key == section and section or shown
				end
			end
		end
		shown = shown or first
		for key, tab in pairs(tabs) do
			local on = key == shown
			tab.back:SetAlpha(on and 1 or 0)
			skin.Paint(tab.icon, on and C.text or C.dim)
			skin.Paint(tab.label, on and C.text or C.dim)
		end
		local less = #private > 0 and not entry.mine and shown ~= nil
		local text = less and (entry.person .. " doesn't share " .. List(private, "or") .. ".") or ""
		-- Many parts take two lines, broken after a comma near the middle.
		local cut = #text > 90 and text:find(", ", math.floor(#text / 2) - 5, true)
		hidden:SetText(cut and text:sub(1, cut) or text)
		second:SetText(cut and text:sub(cut + 2) or "")
		lock:SetPoint("BOTTOMLEFT", 2, cut and 19 or 2)
		detail:SetPoint("BOTTOMLEFT", 0, cut and 42 or 24)
		lock:SetShown(less)
		hidden:SetShown(less)
		local at = shown and ns.RecordedAt(entry, shown)
		local old = at ~= nil and at > 0 and GetServerTime() - at > 86400
		age:SetText(old and ("Recorded " .. ns.Ago(at)) or "")
		age:SetShown(old)

		open = entry
		seenBy:SetShown(entry.mine == true and #Friends() > 0)
		local names = {}
		for _, friend in ipairs(entry.mine and Friends() or {}) do
			if ns.IsShared(friend, entry) then
				names[#names + 1] = ns.FriendName(friend)
			end
		end
		seenBy:Label(#names == 0 and "Not shared" or #names == 1 and #names[1] < 16 and "Shared with " .. names[1] or "Shared with " .. #names)
		-- With many tabs there is no room for their pictures next to that button.
		local pictures = x <= MAIN - (seenBy:IsShown() and seenBy:GetWidth() + 30 or 0)
		-- And with all of them, less room around the names.
		local room, wide = MAIN - (seenBy:IsShown() and 122 or 0), 0
		for _, tab in ipairs(row) do
			wide = wide + math.ceil(tab.label:GetStringWidth()) + 21
		end
		local around = wide > room and 5 or 10
		x = 0
		for _, tab in ipairs(row) do
			tab.icon:SetShown(pictures)
			tab.label:ClearAllPoints()
			tab.label:SetPoint("LEFT", pictures and 34 or around, 0)
			tab:SetSize(math.ceil(tab.label:GetStringWidth()) + (pictures and 48 or around * 2), 32)
			tab:ClearAllPoints()
			tab:SetPoint("TOPLEFT", x, -100)
			x = x + tab:GetWidth() + (pictures and 4 or 1)
		end
		if seenBy:IsShown() and #names == 1 and x > MAIN - seenBy:GetWidth() - 12 then
			seenBy:Label("Shared with 1")
		end

		local color = skin.ClassColor(entry.char)
		skin.Paint(tint, color, 0.16)
		skin.PaintCrest(crest, entry.char)
		name:SetText(ns.FullName(entry.char))
		skin.Paint(name, color)
		local fresh = ""
		if entry.friend and ns.IsConnected(entry.friend) then
			fresh = ". " .. skin.Colored("Live", C.good) .. " from " .. (entry.mine and entry.account or entry.person) .. (ns.IsPlaying(entry) and ", playing now" or "")
		elseif entry.mine and entry.at then
			fresh = ". Updated " .. ns.Ago(entry.at)
		elseif not entry.mine then
			fresh = ". Shared by " .. entry.person .. ((entry.at or 0) > 0 and (", " .. ns.Ago(entry.at)) or "")
		end
		about:SetText(About(entry.char) .. (entry.char.guild and (" of <" .. entry.char.guild .. ">") or "") .. fresh)

		local levels, count = 0, 0
		if entry.parts.gear then
			for slot, stack in pairs(entry.parts.gear.data) do
				if slot ~= 4 and slot ~= 19 then
					levels, count = levels + ((entry.parts.gear.source.items[stack.id] or {}).itemLevel or 0), count + 1
				end
			end
		end
		local level = Level(entry)
		meter:SetShown(level ~= nil)
		hover:SetShown(level ~= nil)
		if level then
			skin.PaintMeter(meter, color, level.share, level.rested, MAIN - 113, level.one.over)
			hover:SetScript("OnEnter", function(self) LevelTip(self, level, entry) end)
		end
		-- With a bar below, everything moves up a little.
		local up = level and 8 or 0
		crest:SetPoint("LEFT", 18, 0)
		name:ClearAllPoints()
		about:ClearAllPoints()
		name:SetPoint("TOPLEFT", 92, up - 17)
		about:SetPoint("TOPLEFT", 93, up - 52)
		local right = 20
		purse:SetShown(entry.gold ~= nil)
		for index, value in ipairs({
			entry.gold and Money(entry.gold) or false, levels > 0 and math.floor(levels / count + 0.5) or false,
			level and ns.Percent(level.share) or false,
		}) do
			local fact, beside = facts[index], 0
			fact.value:SetShown(value and true or false)
			fact.under:SetShown(value and true or false)
			if value then
				fact.value:SetText(value)
				if index == 3 then
					fact.under:SetText(level.right)
					skin.Paint(fact.under, level.one.rested >= 0.005 and C.rest or C.dim)
				elseif index == 1 then
					local there = ns.GoldPoints(entry) ~= nil
					purse:SetScript("OnClick", function() ns.OpenGold(entry) end)
					purse:EnableMouse(there)
					purse.icon:SetShown(there)
					fact.under:SetText("Gold")
					beside = there and GRAPH or 0
				end
				fact.value:ClearAllPoints()
				fact.value:SetPoint("TOPRIGHT", -right, up - 24)
				fact.under:ClearAllPoints()
				fact.under:SetPoint("TOPRIGHT", -right - beside, up - 49)
				right = right + math.max(fact.value:GetStringWidth(), fact.under:GetStringWidth() + beside) + 26
			end
		end
		name:SetPoint("TOPRIGHT", -right, up - 17)
		about:SetPoint("TOPRIGHT", -right, up - 52)
		if shown then
			skin.Fill(detail, SectionLines(entry, shown), entry.key .. shown)
		else
			skin.Fill(detail, { { empty = "lock", text = "Only the basics", sub = entry.person .. " shares this character's name and level, and nothing else." } }, entry.key)
		end
	end
end

-- ---- Finding things: the Items and Recipes pages, and the search for everything

local KINDS = { { "items", "Anywhere" }, { "gear", "Wearing" }, { "bags", "In bags" }, { "bank", "In the bank" }, { "mail", "In the mail" } }

local function SamePerson(group)
	return filter.person == group.person and filter.mine == group.mine
end

local function FillWho(add)
	add("Everyone", function() return filter.person == nil end, function()
		filter.person, filter.mine, filter.account, filter.character = nil, nil, nil, nil
	end)
	local people = ns.People(ns.Entries())
	for _, person in ipairs(people) do
		local function choose(account)
			filter.person, filter.mine, filter.account, filter.character = person.person, person.mine, account, nil
		end
		add(person.person, function() return SamePerson(person) and filter.account == nil end, function() choose(nil) end)
		if #person.groups > 1 then
			for _, group in ipairs(person.groups) do
				if group.account then
					add(person.person .. ": " .. group.account,
						function() return SamePerson(person) and filter.account == group.account end,
						function() choose(group.account) end)
				end
			end
		end
	end
end

local function FillCharacters(add)
	add("Any character", function() return filter.character == nil end, function() filter.character = nil end)
	for _, entry in ipairs(ns.Entries()) do
		if filter.person == nil or (SamePerson(entry) and (filter.account == nil or filter.account == entry.account)) then
			local name = ns.FullName(entry.char) .. (entry.mine and "" or (" (" .. entry.person .. ")"))
			add(name, function() return filter.character == entry.key end, function() filter.character = entry.key end)
		end
	end
end

local function FillWhere(add)
	for _, kind in ipairs(KINDS) do
		add(kind[2], function() return (filter.where or "items") == kind[1] end, function() filter.where = kind[1] end)
	end
end

-- "Mira Vale Bags 20, Bank 5", with the name in its class color.
local function OwnerLine(owner)
	local entry, places = owner.entry, ns.PlacesText(owner.places)
	return skin.Colored(ns.FullName(entry.char), skin.ClassColor(entry.char)) .. ((entry.mine or entry.person == ns.FullName(entry.char)) and "" or (" (" .. entry.person .. ")")) .. (places ~= "" and (" " .. places) or "")
end

-- As many as fit in this many letters, then how many more. The tooltip has them all.
local function OwnersText(row, room)
	local texts, used = {}, 0
	for index, owner in ipairs(row.owners) do
		local text = OwnerLine(owner)
		used = used + #text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") + 4
		if index > 1 and used > room - (index < #row.owners and 10 or 0) then
			texts[index] = "+" .. (#row.owners - index + 1) .. " more"
			break
		end
		texts[index] = text
	end
	return table.concat(texts, "    ")
end

local function AddOwners(row, title)
	return function()
		GameTooltip:AddLine(title, unpack(C.gold))
		for _, owner in ipairs(row.owners) do
			GameTooltip:AddLine(OwnerLine(owner), 1, 1, 1)
		end
	end
end

local SECTION_OF = { { "Wearing", "gear" }, { "Bags", "bags" }, { "Bank", "bank" }, { "Mail", "mail" } }

local function OpenOwner(owner)
	for _, place in ipairs(SECTION_OF) do
		if owner.places[place[1]] then
			OpenCharacter(owner.entry, place[2])
			return
		end
	end
	OpenCharacter(owner.entry, "professions")
end

local KIND_PARTS = {
	items = { "gear", "bags", "bank", "mail" }, gear = { "gear" }, bags = { "bags" }, bank = { "bank" }, mail = { "mail" }, recipes = { "recipes" }, progress = { "progress" },
}

-- A friend who doesn't share something isn't the same as nothing matching.
local function NothingFound()
	local parts = KIND_PARTS[filter.kind]
	if not parts then
		return "Nothing matches", "Try fewer words, or part of a name."
	end
	local private, unrecorded, all = 0, 0, 0
	for _, entry in ipairs(ns.Entries()) do
		if ns.InFilter(entry, filter) then
			for _, part in ipairs(parts) do
				local state = ns.State(entry, part)
				all = all + 1
				private = private + (state == "private" and 1 or 0)
				unrecorded = unrecorded + (state == "unrecorded" and 1 or 0)
			end
		end
	end
	if all > 0 and private == all then
		return (filter.person or "Nobody here") .. (filter.person and " doesn't share this" or " shares this")
	elseif all > 0 and private + unrecorded == all then
		return "Not recorded yet", "Play with the addon on, and open the bank, the mailbox and each profession once."
	end
	return "Nothing matches", "Try fewer words, or part of a name."
end

-- Who is ready, and how far the others are.
local function ProgressOwner(owner)
	local entry, row = owner.entry, owner.row
	return skin.Colored(ns.FullName(entry.char), skin.ClassColor(entry.char)) .. ((entry.mine or entry.person == ns.FullName(entry.char)) and "" or (" (" .. entry.person .. ")"))
		.. (row.state == "ready" and "" or " " .. (row.state == "started" and row.steps > 1 and row.step .. "/" .. row.steps or ProgressText(row):lower()))
end

-- The quests or bosses of a row, and who still misses each.
local function FoundParts(found)
	local parts, byKey, first = {}, {}, nil
	for _, owner in ipairs(found.owners) do
		local count = {}
		first = first or owner.row.parts and owner.row
		for _, part in ipairs(owner.row.parts or {}) do
			-- Steps of one quest line often share a name.
			count[part.name] = (count[part.name] or 0) + 1
			local key = part.name .. "\n" .. count[part.name]
			local all = byKey[key]
			if not all then
				all = { name = part.name, done = {}, active = {}, missing = {}, skipped = {} }
				byKey[key] = all
				parts[#parts + 1] = all
			end
			table.insert(all[part.state or "missing"] or all.missing, owner.entry)
		end
	end
	return parts, first
end

local function FoundLinesBelow(found)
	local parts, first = FoundParts(found)
	local lines = {}
	for _, part in ipairs(parts) do
		part.state = #part.missing == 0 and (#part.active > 0 and "active" or #part.done > 0 and "done" or "skipped") or nil
	end
	for _, part in ipairs(InOrder(found, parts)) do
		local function names(entries)
			local out = {}
			for index, entry in ipairs(entries) do
				if index > 2 and #entries > 3 then
					out[#out + 1] = "+" .. #entries - 2 .. " more"
					break
				end
				out[index] = skin.Colored(ns.FullName(entry.char), skin.ClassColor(entry.char))
			end
			return table.concat(out, ", ")
		end
		lines[#lines + 1] = {
			step = part.name, state = part.state,
			right = part.state == "done" and "Done" or part.state == "skipped" and "Skipped" or #part.missing > 0 and "Missing:  " .. names(part.missing) or "In the quest log:  " .. names(part.active),
			rightColor = part.state == "done" and C.good or C.faint,
			tip = function(frame)
				GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
				GameTooltip:SetText(part.name)
				for _, group in ipairs({ { "Missing", part.missing }, { "In the quest log", part.active }, { "Done", part.done }, { "Skipped, a later quest is done or taken", part.skipped } }) do
					if #group[2] > 0 then
						GameTooltip:AddLine(group[1], unpack(C.gold))
						for index, entry in ipairs(group[2]) do
							if index > 12 then
								GameTooltip:AddLine("and " .. #group[2] - 12 .. " more", 1, 1, 1)
								break
							end
							GameTooltip:AddLine(skin.Colored(ns.FullName(entry.char), skin.ClassColor(entry.char)) .. ((entry.mine or entry.person == ns.FullName(entry.char)) and "" or "  (" .. entry.person .. ")"), 1, 1, 1)
						end
					end
				end
				GameTooltip:Show()
			end,
		}
	end
	lines[#lines + 1] = first and Unnamed(first, #parts) or nil
	if lines[1] then
		lines[#lines].last = true
	end
	return lines
end

local function ProgressLine(found)
	local texts, used, more = {}, 0, 0
	for _, owner in ipairs(found.owners) do
		if owner.row.state ~= "none" then
			local text = ProgressOwner(owner)
			used = used + #text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") + 4
			if #texts > 0 and used > 92 then
				more = more + 1
			else
				texts[#texts + 1] = text
			end
		end
	end
	if more > 0 then
		texts[#texts + 1] = "+" .. more .. " more"
	end
	local key, open = "all/" .. (found.group or "") .. "/" .. found.name, nil
	for _, owner in ipairs(found.owners) do
		if owner.row.parts then
			open = opened[key] or false
		end
	end
	return {
		open = open, room = true, icon = found.icon, short = not found.icon, text = found.name, color = found.begun == 0 and C.dim or nil,
		sub = #texts > 0 and table.concat(texts, "    ") or "Nobody yet",
		right = KEYS[found.group] and found.ready .. " ready" or found.ready > 0 and found.ready .. " done" or "", rightColor = found.ready > 0 and C.good or C.faint,
		tip = function(frame)
			GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
			GameTooltip:SetText(found.name)
			GameTooltip:AddLine(found.key, unpack(C.gold))
			if KEYS[found.group] then
				GameTooltip:AddLine(found.one and "One person with it is enough for the group." or "Everyone needs their own.", 1, 1, 1, true)
			end
			GameTooltip:AddLine(" ")
			for index, owner in ipairs(found.owners) do
				if index > 25 then
					GameTooltip:AddLine("and " .. #found.owners - 25 .. " more", 1, 1, 1)
					break
				end
				GameTooltip:AddDoubleLine(skin.Colored(ns.FullName(owner.entry.char), skin.ClassColor(owner.entry.char)), ProgressText(owner.row) .. (owner.row.group == "boss" and ".  " .. ThisWeek(owner.row) or ""), 1, 1, 1, 1, 1, 1)
			end
			GameTooltip:Show()
		end,
		click = open ~= nil and Toggle(key) or function() OpenCharacter(found.owners[1].entry, "progress") end,
	}, open and FoundLinesBelow(found) or nil
end

local SOME = 5 -- of each kind, when everything is searched

local function FoundLines()
	local found, lines = ns.Search(query, filter), {}
	local everything = filter.kind == nil
	local function Section(title, rows, target, draw)
		if #rows == 0 then
			return
		end
		if everything then
			lines[#lines + 1] = { heading = title, right = #rows, plain = true }
		end
		for index, row in ipairs(rows) do
			if everything and target and index > SOME and #rows > SOME + 1 then
				lines[#lines + 1] = { text = "See all " .. #rows, color = C.dim, click = function() ns.OpenWindow(target) end }
				break
			end
			local line, below = draw(row)
			lines[#lines + 1] = line
			for _, each in ipairs(below or {}) do
				lines[#lines + 1] = each
			end
		end
	end
	Section("Characters", found.characters, nil, function(row)
		local char = row.entry.char
		return {
			crest = char, text = ns.FullName(char), color = skin.ClassColor(char),
			sub = About(char) .. (row.entry.mine and "" or (", shared by " .. row.entry.person)) .. (#row.professions > 0 and (". " .. table.concat(row.professions, ", ")) or ""),
			right = row.entry.gold and Money(row.entry.gold) or "", rightColor = C.gold, click = function() OpenCharacter(row.entry) end,
		}
	end)
	Section("Items", found.items, "items", function(row)
		local item = row.source.items[row.stack.id] or {}
		return {
			icon = item.icon or QUESTION_MARK, quality = item.quality, text = row.name, color = skin.QualityColor(item.quality),
			sub = OwnersText(row, 108), right = row.total,
			tip = function(frame) ItemTooltip(frame, row.source, row.stack, AddOwners(row, "Where")) end,
			click = function()
				if not LinkInChat(row.source, row.stack) then
					OpenOwner(row.owners[1])
				end
			end,
		}
	end)
	Section("Recipes", found.recipes, "recipes", function(row)
		local item = row.recipe.itemID and row.source.items[row.recipe.itemID] or {}
		return {
			icon = RecipeIcon(row.source, row.recipe), quality = item.quality, text = row.name, color = skin.QualityColor(item.quality),
			sub = "Known by  " .. OwnersText(row, 82), right = row.profession,
			tip = RecipeTip(row.source, row.recipe, AddOwners(row, "Known by")),
			click = function() OpenOwner(row.owners[1]) end,
		}
	end)
	local function Who(row, say)
		local texts = {}
		for index, owner in ipairs(row.owners) do
			if index > 3 and #row.owners > 4 then
				texts[index] = "+" .. #row.owners - 3 .. " more"
				break
			end
			local what = say(owner)
			texts[index] = OwnerLine(owner) .. (what and " " .. what or "")
		end
		return table.concat(texts, "    ")
	end
	local function Rank(owner) return owner.rank end
	Section("Talents", found.talents, nil, function(row)
		return {
			icon = row.source.icon or QUESTION_MARK, text = row.name, sub = Who(row, Rank), right = row.group,
			tip = TalentTip(row.name, row.group, row.source.about), click = function() OpenCharacter(row.owners[1].entry, "talents") end,
		}
	end)
	Section("Reputation", found.reputation, nil, function(row)
		return {
			text = row.name, sub = Who(row, function(owner) return owner.standing.label end), short = true, right = row.group,
			tip = function(frame)
				GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
				GameTooltip:SetText(row.name)
				for _, owner in ipairs(row.owners) do
					GameTooltip:AddDoubleLine(OwnerLine(owner), StandingText(owner.standing), 1, 1, 1, unpack(STANDINGS[owner.standing.standing] or C.dim))
				end
				GameTooltip:Show()
			end,
			click = function() OpenCharacter(row.owners[1].entry, "reputation") end,
		}
	end)
	Section("Quests", found.quests, nil, function(row)
		return {
			text = row.name, sub = Who(row, function(owner) return QUEST_STATES[owner.state][1]:lower() end), short = true, right = row.group,
			tip = QuestTip(row.name, row.group, "Click to copy the Wowhead link."), click = function() CopyQuest(row.id, row.name) end,
		}
	end)
	Section("Legacy", found.legacy, nil, function(row)
		return {
			icon = row.source.icon or QUESTION_MARK, text = row.name, sub = Who(row, Rank), right = row.what == "talent" and row.group .. " talent" or "Challenge",
			tip = TalentTip(row.name, row.group, row.source.about), click = function() OpenCharacter(row.owners[1].entry, "legacy") end,
		}
	end)
	if everything then
		Section("Progress", found.progress, "progress", ProgressLine)
	else
		Grouped(lines, found.progress, ProgressLine, "all")
	end
	if #lines == 0 then
		local title, help = NothingFound()
		return { { empty = "search", text = title, sub = help } }
	end
	return lines
end

-- kind: "items", "recipes", "progress", or nil for everything.
local function Finder(parent, title, kind)
	local dropdowns = {
		skin.Dropdown(parent, 170, FillWho, ns.RefreshWindow),
		skin.Dropdown(parent, 190, FillCharacters, ns.RefreshWindow),
		kind == "items" and skin.Dropdown(parent, 140, FillWhere, ns.RefreshWindow) or nil,
	}
	local x = 0
	for _, dropdown in ipairs(dropdowns) do
		dropdown:SetPoint("TOPLEFT", x, -50)
		x = x + dropdown:GetWidth() + 8
	end
	local clear = skin.Button(parent, "Clear filters", "quiet", function()
		query, filter = "", {}
		ns.RefreshWindow()
	end)
	clear:SetPoint("TOPLEFT", x, -51)
	local list = skin.List(parent, MAIN)
	list:SetPoint("TOPLEFT", 0, -94)
	list:SetPoint("BOTTOMLEFT")
	local count = skin.Text(parent, "small", "faint")
	count:SetPoint("LEFT", parent.title, "RIGHT", 12, -3)
	parent.dropdowns, parent.list, parent.clear = dropdowns, list, clear

	return function()
		filter.kind = kind == "items" and (filter.where or "items") or kind
		parent.title:SetText(kind and (query ~= "" and (title .. " with “" .. query .. "”") or title) or ("Results for “" .. query .. "”"))
		-- The choices follow the person, and characters come and go.
		for _, dropdown in ipairs(dropdowns) do
			dropdown:GenerateMenu()
		end
		clear:SetShown(query ~= "" and kind ~= nil or filter.person ~= nil or filter.character ~= nil or (kind == "items" and (filter.where or "items") ~= "items"))
		local lines = FoundLines()
		count:SetText(kind and kind ~= "progress" and not lines[1].empty and #lines or "")
		skin.Fill(list, lines, table.concat({ query, tostring(filter.person), tostring(filter.account), tostring(filter.character), tostring(filter.kind) }, "\n"))
	end
end

function pages.items(parent) return Finder(parent, "Items", "items") end
function pages.recipes(parent) return Finder(parent, "Recipes", "recipes") end
function pages.progress(parent) return Finder(parent, "Progress", "progress") end
function pages.search(parent) return Finder(parent, "Results") end
function pages.gold(parent) return ns.GoldPage(parent, MAIN, function(entry) OpenCharacter(entry) end) end

-- ---- Friends

local openFriend, sure

-- Nothing on this page goes out before it is confirmed. Until then the choices are kept
-- in a draft: it looks like the friend, with a choice of its own. A /reload drops it.
local drafts = setmetatable({}, { __mode = "k" })
-- Someone who was typed in and not added yet.
local newFriend

local function Equal(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return (a or false) == (b or false)
	end
	for key, value in pairs(a) do
		if not Equal(value, b[key]) then
			return false
		end
	end
	for key, value in pairs(b) do
		if a[key] == nil and not Equal(value, nil) then
			return false
		end
	end
	return true
end

-- What someone set up for a friend, or in a draft.
local function Setup(friend)
	return { choice = ns.Copy(friend.choice), sheet = friend.sheet, kind = friend.kind }
end

local function IsChanged(draft)
	return not Equal(Setup(draft), Setup(draft.of))
end

-- Something else changed the choice meanwhile, such as the question about a new
-- character. The draft would undo that.
local function IsOutdated(draft)
	return not Equal(draft.from, Setup(draft.of))
end

local function Draft(friend)
	local draft = drafts[friend]
	if not draft or IsOutdated(draft) then
		draft = setmetatable({ of = friend, from = Setup(friend), choice = ns.Copy(friend.choice), sheet = friend.sheet or false, kind = friend.kind or false }, { __index = friend })
		drafts[friend] = draft
	end
	return draft
end

local function HasDraft(friend)
	local draft = drafts[friend]
	return draft ~= nil and not IsOutdated(draft) and IsChanged(draft)
end

local function Apply(friend)
	local draft = Draft(friend)
	drafts[friend] = nil
	friend.choice, friend.sheet = ns.Copy(draft.choice), draft.sheet or nil
	if friend == newFriend then
		friend.kind = draft.kind or nil
		newFriend = nil
		ns.Invite(friend)
	else
		-- First what they get, so that nothing goes out by the old choice.
		ns.Chose(friend)
		ns.SetKind(friend, draft.kind or nil)
	end
end

-- "They'll also see gold and bank."
local function Changes(draft)
	local friend, person = draft.of, ns.FriendName(draft.of)
	if draft.kind == "own" and friend.kind ~= "own" then
		return "Everything on this account goes to that one, once it says the same."
	end
	local before, partsBefore = ns.WhatTheySee(friend)
	local after, partsAfter = ns.WhatTheySee(draft)
	local more, less, some, texts = {}, {}, {}, {}
	for _, info in ipairs(PARTS) do
		local old, new = partsBefore[info.key], partsAfter[info.key]
		if new and not old then
			more[#more + 1] = Lower(info.label)
		elseif old and not new then
			less[#less + 1] = Lower(info.label)
		elseif old and new then
			for key in pairs(after) do
				if before[key] and (old[key] or false) ~= (new[key] or false) then
					some[#some + 1] = Lower(info.label)
					break
				end
			end
		end
	end
	local function people(from, without)
		local names = {}
		for _, entry in ipairs(ns.MyEntries()) do
			if from[entry.key] and not without[entry.key] then
				names[#names + 1] = ns.FullName(entry.char)
			end
		end
		return #names > 2 and #names .. " characters" or #names > 0 and List(names) or nil
	end
	local added, gone = people(after, before), people(before, after)
	if added then
		texts[#texts + 1] = person .. " will also see " .. added .. "."
	end
	if #more > 0 then
		texts[#texts + 1] = (added and "Also shares " or person .. " will also see ") .. List(more) .. "."
	end
	if gone then
		texts[#texts + 1] = "No longer shares " .. gone .. "."
	end
	if #less > 0 then
		texts[#texts + 1] = "No longer shares " .. List(less) .. "."
	end
	if #some > 0 then
		texts[#texts + 1] = "Changes " .. List(some) .. " for some characters."
	end
	if (draft.choice.auto or false) ~= (friend.choice.auto or false) then
		texts[#texts + 1] = draft.choice.auto and "New characters are shared by themselves." or "You're asked about new characters."
	end
	if (draft.choice.accountNames or false) ~= (friend.choice.accountNames or false) then
		texts[#texts + 1] = draft.choice.accountNames and "Shows WoW account names." or "Hides WoW account names."
	end
	if ns.SharesHidden(draft) ~= ns.SharesHidden(friend) then
		texts[#texts + 1] = ns.SharesHidden(draft) and "Keeps sharing while you appear offline." or "Shares nothing while you appear offline."
	end
	return #texts > 0 and table.concat(texts, " ") or "They keep seeing the same."
end

-- Someone chose something for the friend that is open.
local function Chosen()
	ns.RefreshWindow()
end

-- What each account shares can only differ once there is more than one, and it is
-- on when any account has its own choices.
local function PerAccount(choice, accounts)
	for _, account in ipairs(accounts) do
		if type(ns.AccountChoice(choice, account.key)) == "table" then
			return true
		end
	end
	return false
end

local function SetPerAccount(choice, accounts, on)
	for _, account in ipairs(accounts) do
		local now = ns.AccountChoice(choice, account.key)
		if now and on then
			local own = {}
			for _, info in ipairs(PARTS) do
				own[info.key] = choice[info.key]
			end
			choice.own[account.key] = own
		elseif now then
			choice.own[account.key] = true
		end
	end
	Chosen()
end

local function WhoLines(lines, draft, accounts)
	local choice = draft.choice
	local function People(accountKey)
		local picks = {}
		for _, entry in ipairs(ns.MyEntries()) do
			if accountKey == nil or entry.accountKey == accountKey then
				picks[#picks + 1] = {
					crest = entry.char, text = ns.FullName(entry.char), color = skin.ClassColor(entry.char), on = ns.IsShared(draft, entry),
					click = function()
						ns.SetShared(draft, entry, not ns.IsShared(draft, entry))
						Chosen()
					end,
				}
			end
		end
		InRows(lines, picks, skin.PICKS, "picks")
	end
	lines[#lines + 1] = { heading = "Who they see" }
	if #accounts == 0 then
		People()
	end
	for _, account in ipairs(accounts) do
		local on = ns.AccountChoice(choice, account.key) ~= false
		lines[#lines + 1] = { text = account.name, last = true, switches = { { on = on, set = function(value)
			local own = value
			-- An account that joins the others follows how they are set up.
			if value and PerAccount(choice, accounts) then
				own = {}
				for _, info in ipairs(PARTS) do
					own[info.key] = choice[info.key]
				end
			end
			choice.own[account.key] = own
			if account.key == "me" then
				choice.ask = nil
			end
			if value then
				ns.MarkSeen(choice, account.key)
			end
			Chosen()
		end } } }
		if on then
			People(account.key)
		end
	end
	lines[#lines + 1] = { text = "Add new characters by themselves", sub = "Otherwise you're asked once, when you first play them", last = true, switches = { { on = choice.auto == true, set = function(on)
		if not on then
			ns.MarkSeen(choice)
		end
		choice.auto = on or nil
		Chosen()
	end } } }
end

local function HiddenLine(lines, draft, own)
	lines[#lines + 1] = { heading = "When you appear offline" }
	lines[#lines + 1] = { text = own and "Keep this account in sync" or "Keep sharing with them", tip = not own and "They still see you as offline, but may notice that something is new." or nil, last = true, switches = { { on = ns.SharesHidden(draft), set = function(on)
		ns.ShareHidden(draft, on)
		Chosen()
	end } } }
end

local function ShowsChallenges(choice)
	local shows = choice.challenges == true
	for _, own in pairs(choice.own or {}) do
		shows = shows or type(own) == "table" and own.challenges == true
	end
	return shows
end

local function WhatLines(lines, choice, accounts)
	local shared = {}
	for _, account in ipairs(accounts) do
		if ns.AccountChoice(choice, account.key) then
			shared[#shared + 1] = account
		end
	end
	local separate = PerAccount(choice, accounts)
	if #shared > 1 then
		lines[#lines + 1] = { heading = "What they see", segments = {
			{ text = "Same for all", on = not separate, click = function() SetPerAccount(choice, accounts, false) end },
			{ text = "Per account", on = separate, click = function() SetPerAccount(choice, accounts, true) end },
		} }
	else
		lines[#lines + 1] = { heading = "What they see" }
	end
	-- One switch for each table of choices that is in use.
	local tables = {}
	if separate then
		local names = {}
		for index, account in ipairs(shared) do
			local own = ns.AccountChoice(choice, account.key)
			tables[index], names[index] = type(own) == "table" and own or choice, account.name
		end
		if #shared > 1 then
			lines[#lines + 1] = { columns = names }
		end
	elseif #accounts == 0 or #shared > 0 then
		tables[1] = choice
	end
	if #tables == 0 then
		lines[#lines + 1] = { note = "Nothing. Turn on a WoW account above to share it." }
		return
	end
	for index, info in ipairs(PARTS) do
		local switches = {}
		for column, parts in ipairs(tables) do
			local possible = not info.needs or parts[info.needs] == true
			switches[column] = { on = possible and parts[info.key] == true, enabled = possible, set = function(on)
				parts[info.key] = on or nil
				Chosen()
			end }
		end
		lines[#lines + 1] = { icon = info.icon or info.key, text = info.label, sub = #tables == 1 and (switches[1].enabled and info.help or "Turn on Gold to share this too") or nil, switches = switches, last = index == #PARTS and #shared < 2 }
		if info.note then
			for _, parts in ipairs(tables) do
				if parts[info.key] and (not info.needs or parts[info.needs]) then
					lines[#lines + 1] = { note = info.note, tone = info.tone }
					break
				end
			end
		end
	end
	if #shared > 1 then
		lines[#lines + 1] = { text = "WoW account names", sub = "Show which account each character is on", icon = "characters", last = true, switches = { { on = choice.accountNames == true, set = function(on)
			choice.accountNames = on or nil
			Chosen()
		end } } }
	end
end

function pages.friends(parent)
	parent.title:SetText("Sharing")
	local LEFT_SIDE = 208
	local box = skin.Field(parent, "Character name, first and last")
	box:SetPoint("TOPRIGHT", -86, 0)
	box:SetWidth(270)
	box:SetMaxLetters(60)
	local problem = skin.Text(parent, "small", "bad")
	problem:SetPoint("RIGHT", box, "LEFT", -12, 0)
	local function add(name)
		local friend, why, new = ns.NewFriend(name)
		problem:SetText(why or "")
		if friend then
			openFriend, newFriend = friend, new and friend or newFriend
			box:SetText("")
			box:ClearFocus()
		end
		ns.RefreshWindow()
	end
	box:SetScript("OnEnterPressed", function(self) add(self:GetText()) end)
	box:HookScript("OnTextChanged", function() problem:SetText("") end)
	local addButton = skin.Button(parent, "Add", "main", function() add(box:GetText()) end)
	addButton:SetPoint("TOPRIGHT", -22, -1)

	local list = skin.List(parent, LEFT_SIDE)
	list:SetPoint("TOPLEFT", 0, -52)
	list:SetPoint("BOTTOMLEFT")
	local find = skin.Field(parent, "Find", "search")
	find:SetPoint("TOPLEFT", 0, -52)
	find:SetWidth(LEFT_SIDE)
	find:HookScript("OnTextChanged", function() ns.RefreshWindow() end)
	parent.find = find
	local none = skin.List(parent, MAIN)
	none:SetPoint("TOPLEFT", 0, -52)
	none:SetPoint("BOTTOMLEFT")

	local detail = CreateFrame("Frame", nil, parent)
	detail:SetPoint("TOPLEFT", LEFT_SIDE + 26, -52)
	detail:SetPoint("BOTTOMRIGHT")
	local inside = MAIN - LEFT_SIDE - 26
	local title = skin.Text(detail, "title")
	title:SetPoint("TOPLEFT", 2, 0)
	local dot = skin.Picture(detail, "dot", 8)
	dot:SetPoint("TOPLEFT", 3, -42)
	local status = skin.Text(detail, "small", "dim")
	status:SetPoint("TOPLEFT", 18, -38)
	status:SetWidth(inside - 20)
	status:SetHeight(32)
	status:SetWordWrap(true)
	status:SetJustifyV("TOP")
	local remove = skin.Button(detail, "Remove", "quiet", function()
		if sure ~= openFriend then
			sure = openFriend
		else
			drafts[openFriend] = nil
			ns.RemoveFriend(openFriend)
			openFriend, sure = nil, nil
		end
		ns.RefreshWindow()
	end)
	remove:SetPoint("TOPRIGHT", -22, 0)

	-- These stay put while the choices below them scroll.
	local nameLabel, likeLabel = skin.Text(detail, "small", "dim"), skin.Text(detail, "small", "dim")
	nameLabel:SetPoint("TOPLEFT", 2, -76)
	nameLabel:SetText("What do you call them?")
	likeLabel:SetPoint("TOPLEFT", inside / 2 + 7, -76)
	likeLabel:SetText("What do they get?")
	local name = skin.Field(detail, "Any name you like")
	name:SetPoint("TOPLEFT", 0, -94)
	name:SetWidth(inside / 2 - 5)
	name:SetMaxLetters(40)
	name:HookScript("OnEditFocusLost", function()
		local text = name:GetText():gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
		if openFriend then
			local label = text ~= "" and text or nil
			if label ~= openFriend.label and (label or openFriend.added) ~= (openFriend.label or openFriend.added) then
				openFriend.label = label
				openFriend.changed = GetServerTime()
				if openFriend ~= newFriend then
					ns.QueuePush()
				end
			end
		end
		ns.RefreshWindow()
	end)
	local like = skin.Dropdown(detail, inside / 2 - 5, function(add_)
		if not openFriend then
			return
		end
		local function option(text, sheet)
			add_(text, function() return (Draft(openFriend).sheet or nil) == sheet end, function() Draft(openFriend).sheet = sheet or false end)
		end
		option("What I choose here", nil)
		for _, sheet in ipairs(ns.shared and ns.shared.sheets or {}) do
			option("The same as my sheet “" .. sheet.name .. "”", sheet.id)
		end
	end, Chosen)
	like:SetPoint("TOPLEFT", inside / 2 + 5, -94)
	local choices = skin.List(detail, inside)
	choices:SetPoint("TOPLEFT", 0, -136)
	-- What was chosen and doesn't count yet.
	local bar = CreateFrame("Frame", nil, detail)
	bar:SetPoint("BOTTOMLEFT", 0, 6)
	bar:SetPoint("BOTTOMRIGHT", -22, 6)
	bar:SetHeight(58)
	skin.Box(bar, "panel")
	local apply = skin.Button(bar, "Apply", "main", function()
		Apply(openFriend)
		ns.RefreshWindow()
	end)
	apply:SetPoint("RIGHT", -12, 0)
	local cancel = skin.Button(bar, "Cancel", "quiet", function()
		drafts[openFriend] = nil
		if openFriend == newFriend then
			openFriend, newFriend = nil, nil
		end
		ns.RefreshWindow()
	end)
	cancel:SetPoint("RIGHT", apply, "LEFT", -6, 0)
	local barTitle, barText = skin.Text(bar, "bold"), skin.Text(bar, "small", "dim")
	barTitle:SetPoint("TOPLEFT", 14, -7)
	barText:SetPoint("TOPLEFT", 14, -24)
	barText:SetPoint("TOPRIGHT", -200, -24)
	barText:SetHeight(30)
	barText:SetWordWrap(true)
	barText:SetJustifyV("TOP")
	parent.bar, parent.apply, parent.cancel, parent.barText = bar, apply, cancel, barText
	-- Two accounts of one owner get everything, so there is only a name to choose.
	local myName = skin.Field(detail, "This account")
	myName:SetPoint("TOPLEFT", inside / 2 + 5, -94)
	myName:SetWidth(inside / 2 - 27)
	myName:SetMaxLetters(40)
	myName:HookScript("OnEditFocusLost", function()
		if myName:IsShown() and not select(2, ns.MyAccountName()) then
			local text = myName:GetText():gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
			ns.db.settings.accountName = text ~= "" and text or nil
			ns.QueuePush()
			ns.RefreshWindow()
		end
	end)
	parent.myName = myName
	parent.box, parent.addButton, parent.list, parent.none, parent.detail, parent.problem = box, addButton, list, none, detail, problem
	parent.status, parent.choices, parent.like, parent.remove, parent.name = status, choices, like, remove, name

	local function RequestLines(lines)
		for key, from in pairs(ns.db.requests) do
			-- Whoever is being added is in the list below already.
			if not (newFriend and newFriend.added:lower() == key) then
				if #lines == 0 then
					lines[1] = { heading = "Want to share", small = true }
				end
				lines[#lines + 1] = { text = from, sub = "Added you", dot = "warn" }
				lines[#lines + 1] = { buttons = {
					{ text = "Add back", kind = "main", click = function() add(from) end },
					{ text = "Ignore", kind = "quiet", click = function() ns.DismissRequest(key) end },
				} }
			end
		end
		return lines
	end

	return function()
		local friends, known = {}, false
		for _, friend in ipairs(ns.db.friends) do
			friends[#friends + 1] = friend
			-- Their other account added them meanwhile.
			if newFriend and friend.added:lower() == newFriend.added:lower() then
				openFriend, newFriend = openFriend == newFriend and friend or openFriend, nil
			end
		end
		if newFriend then
			table.insert(friends, 1, newFriend)
		end
		for _, friend in ipairs(friends) do
			known = known or friend == openFriend
		end
		openFriend = known and openFriend or friends[1]
		list:SetShown(#friends > 0)
		none:SetShown(#friends == 0)
		detail:SetShown(#friends > 0)
		if #friends == 0 then
			local lines = RequestLines({})
			lines[#lines + 1] = { empty = "friends", text = "Share right here in the game",
				sub = "Type a character name above, first and last. It can be a friend's, or one on your other WoW account. Once they add you too, you see each other's characters, and they update live." }
			skin.Fill(none, lines, "none")
			return
		end

		local lines = RequestLines({})
		local many = #friends > MANY
		find:SetShown(many)
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", 0, many and -90 or -52)
		list:SetPoint("BOTTOMLEFT")
		-- Whoever is online comes first, and then by name.
		local wanted, ordered = many and find:GetText():lower() or "", {}
		for _, friend in ipairs(friends) do
			local known = { ns.FriendName(friend), friend.added }
			for _, char in pairs(friend.characters) do
				known[#known + 1] = ns.FullName(char)
			end
			if table.concat(known, "\n"):lower():find(wanted, 1, true) then
				ordered[#ordered + 1] = { friend = friend, name = known[1]:lower(), rank = friend == newFriend and -1 or ns.IsConnected(friend) and 0 or friend.linked and 1 or 2 }
			end
		end
		table.sort(ordered, function(a, b)
			if a.rank ~= b.rank then
				return a.rank < b.rank
			elseif a.name ~= b.name then
				return a.name < b.name
			end
			return a.friend.mySecret < b.friend.mySecret
		end)
		local sorted = {}
		for _, own in ipairs({ true, false }) do
			local before = #sorted
			for _, place in ipairs(ordered) do
				local friend = place.friend
				if (friend.kind == "own") == own then
					sorted[#sorted + 1] = { friend = friend, heading = #sorted == before and (own and "My other accounts" or "Friends") or nil }
				end
			end
		end
		for _, row in ipairs(sorted) do
			local friend = row.friend
			if row.heading then
				lines[#lines + 1] = { heading = row.heading, small = true }
			end
			local connected = ns.IsConnected(friend)
			lines[#lines + 1] = {
				text = ns.FriendName(friend), sub = friend == newFriend and "Not added yet" or HasDraft(friend) and "Not applied yet" or connected and "Live" or friend.broken and "Approve again" or friend.ended and "Stopped sharing" or friend.linked and "Offline" or friend.kind == "own" and "Add it there too" or "Waiting for them",
				dot = (friend == newFriend or HasDraft(friend)) and "warn" or connected and "good" or friend.linked and not friend.broken and "faint" or "warn", active = friend == openFriend,
				click = function()
					openFriend = friend
					ns.RefreshWindow()
				end,
			}
		end
		if ns.IsHidden() and #ordered > 0 then
			table.insert(lines, 1, { note = "You appear offline. Only those you chose for it still get your changes." })
		end
		if #ordered == 0 then
			lines[#lines + 1] = { note = "Nobody by that name." }
		end
		skin.Fill(list, lines, "friends")

		local new = openFriend == newFriend
		-- From here on it is about the draft.
		local friend = Draft(openFriend)
		local waiting = new or IsChanged(friend)
		local person, fromSheet = ns.FriendName(openFriend)
		title:SetText(person)
		status:SetText(new and "Not added yet. Choose what they get, and then add them." or ns.FriendStatus(openFriend))
		bar:SetShown(waiting)
		choices:SetPoint("BOTTOMLEFT", 0, waiting and 70 or 0)
		if waiting then
			barTitle:SetText(new and "Nothing is sent yet" or "Not applied yet")
			barText:SetText(new and (friend.kind == "own" and "Everything on this account goes to that one, once it says the same." or "They get what is turned on here, once they add you too.") or Changes(friend))
			apply:Label(new and "Add" or "Apply")
		end
		skin.Paint(dot, not new and ns.IsConnected(openFriend) and C.good or friend.linked and not friend.broken and C.faint or C.warn)
		remove:SetShown(not new)
		remove:Label(sure == openFriend and "Really remove?" or "Remove")
		local own, whole = friend.kind == "own", not new and ns.IsOwn(friend)
		nameLabel:SetText(own and "What do you call that account?" or "What do you call them?")
		likeLabel:SetText(own and "What do you call this account?" or "What do they get?")
		like:SetShown(not own)
		myName:SetShown(own)
		local mine, fromApp = ns.MyAccountName()
		myName:SetEnabled(not fromApp)
		myName:SetAlpha(fromApp and 0.5 or 1)
		if not myName:HasFocus() then
			myName:SetText(mine or "")
		end
		if own then
			fromSheet = select(2, ns.OtherAccountName(openFriend))
		end
		like:GenerateMenu()
		-- With a sheet, the name comes from the companion app.
		name:SetEnabled(not fromSheet)
		name:SetAlpha(fromSheet and 0.5 or 1)
		if not name:HasFocus() then
			name:SetText(fromSheet and person or friend.label or own and "" or friend.added)
		end

		lines = {}
		if openFriend.broken and not new then
			lines[#lines + 1] = { heading = ns.BrokenTitle(openFriend) }
			ns.shownKey = openFriend.broken.key
			lines[#lines + 1] = { note = ns.WhyBroken(openFriend) }
			lines[#lines + 1] = { buttons = { { text = "Approve", kind = "main", click = function() ns.Reconnect(openFriend, ns.shownKey) end } } }
		elseif openFriend.ended then
			lines[#lines + 1] = { note = "You can ask them to share again, or remove them." }
			lines[#lines + 1] = { buttons = { { text = "Ask again", click = function() ns.AskAgain(openFriend) end } } }
		end
		local lost = 0
		for _ in pairs(not new and ns.StillLost(openFriend) or {}) do
			lost = lost + 1
		end
		if lost > 0 then
			lines[#lines + 1] = { note = (lost == 1 and "They still see one character" or "They still see " .. lost .. " characters") .. " from before your addon started over. Each one updates once you play it and share it." }
			lines[#lines + 1] = { buttons = { { text = "Stop showing " .. (lost == 1 and "it" or "them"), kind = "quiet", click = function() ns.ForgetLost(openFriend) end } } }
		end
		lines[#lines + 1] = { heading = "Who is this?", segments = {
			{ text = "A friend", on = not own, click = function()
				-- Back to how it was, which can also be that nobody said.
				friend.kind = friend.of.kind == "own" and "friend" or friend.of.kind or false
				Chosen()
			end },
			{ text = "My other account", on = own, click = function()
				friend.kind = "own"
				Chosen()
			end },
		} }
		if friend.recognized == "own" then
			lines[#lines + 1] = { note = "The game says this is one of your own accounts." }
		elseif friend.recognized == "friend" then
			lines[#lines + 1] = { note = "The game says this is someone on your friends list." }
		end
		if whole then
			lines[#lines + 1] = { note = "These two accounts share everything with each other. Both count as yours in lists, gold and searches." }
			lines[#lines + 1] = { note = "Your friends don't see that you have this account, unless you turn it on for them." }
			lines[#lines + 1] = { note = "They catch up whenever both are online at the same time." }
			HiddenLine(lines, friend, true)
			skin.Fill(choices, lines, openFriend)
			return
		elseif own then
			lines[#lines + 1] = { note = "Choose “My other account” there too, and they share everything. Until then, it only gets what you turn on for a friend. New ones start with professions and recipes." }
			skin.Fill(choices, lines, openFriend)
			return
		elseif not new and not friend.kind and (friend.theirKind == "own" or friend.recognized == "own") then
			lines[#lines + 1] = { note = (friend.theirKind == "own" and person .. " says this is your other WoW account. " or "Do you want to share everything with it? ") .. "Only say yes if you own both. Each then gets everything, with gold and mail." }
			lines[#lines + 1] = { buttons = {
				{ text = "Yes, it's mine", kind = "main", click = function() ns.SetKind(openFriend, "own") end },
				{ text = "No, a friend", kind = "quiet", click = function() ns.SetKind(openFriend, "friend") end },
			} }
		end
		local choice = ns.Choice(friend)
		if friend.sheet then
			local names = {}
			for _, info in ipairs(PARTS) do
				if choice and choice[info.key] and (not info.needs or choice[info.needs]) then
					names[#names + 1] = Lower(info.label)
				end
			end
			lines[#lines + 1] = { heading = "What they see" }
			lines[#lines + 1] = { note = choice and ("Names and levels" .. (#names > 0 and (", " .. List(names)) or "") .. ", as in that sheet. Change the sheet in the companion app and this follows.")
				or "That sheet isn't there any more, so nothing is sent. Choose something else above." }
		else
			local accounts = ns.MyAccounts()
			WhoLines(lines, friend, accounts)
			WhatLines(lines, friend.choice, accounts)
		end
		HiddenLine(lines, friend)
		local others = {}
		for _, other in ipairs(friends) do
			if other ~= openFriend and other ~= newFriend and other.kind ~= "own" then
				others[#others + 1] = { friend = other, text = ns.FriendName(other), on = false }
			end
		end
		if #others > 0 and not waiting then
			lines[#lines + 1] = { text = "Use the same choices for others.", buttons = { { text = "Copy to…", click = function()
				ns.Pick({
					title = "Copy " .. person .. "'s choices", text = "The friends you pick see the same characters and parts. What you chose for them before is replaced." .. (ShowsChallenges(friend.choice) and " " .. WARNING or ""), rows = others,
					label = function(count) return count == 0 and "Copy to nobody" or "Copy to " .. count end,
					done = function()
						for _, row in ipairs(others) do
							if row.on then
								ns.CopyChoice(openFriend, row.friend)
							end
						end
					end,
				})
			end } } }
		end
		lines[#lines + 1] = { heading = "What you see" }
		if friend.linked and next(friend.characters) then
			local shared, names = {}, {}
			for _, part in ipairs(friend.parts) do
				shared[part] = true
			end
			for _, info in ipairs(PARTS) do
				if shared[info.key] then
					names[#names + 1] = Lower(info.label)
				end
			end
			lines[#lines + 1] = { note = person .. " shares " .. (#names > 0 and List(names) or "names and levels only") .. "." }
		else
			lines[#lines + 1] = { note = "Nothing yet. It appears once you're both online." }
		end
		if fromSheet then
			lines[#lines + 1] = { note = person .. " also shares a sheet with you. They count as one friend, and the newest data is shown." }
		end
		skin.Fill(choices, lines, openFriend)
	end
end

-- ---- Choosing several at once

local picker
local function DrawPicker()
	local spec, lines, count = picker.spec, {}, 0
	local wanted = #spec.rows > MANY and picker.find:GetText():lower() or ""
	for _, row in ipairs(spec.rows) do
		count = count + (row.on and 1 or 0)
		if row.text:lower():find(wanted, 1, true) then
			lines[#lines + 1] = { text = row.text, sub = row.sub, switches = { { on = row.on, set = function(on)
				row.on = on
				DrawPicker()
			end } } }
		end
	end
	if #lines == 0 then
		lines[1] = { note = "Nobody by that name." }
	end
	skin.Fill(picker.list, lines, spec)
	picker.yes:Label(spec.label(count))
	picker.every:Label(count == #spec.rows and "Select none" or "Select all")
end

-- spec: title, text, char (or nil), rows of { text, sub, on }, label(count) for the
-- button, and done(), after which each row says whether it is on.
function ns.Pick(spec)
	if not picker then
		picker = CreateFrame("Frame", "CharacterSheetsPicker", UIParent)
		picker:SetWidth(440)
		picker:SetPoint("TOP", 0, -140)
		picker:SetFrameStrata("DIALOG")
		picker:EnableMouse(true)
		picker:SetScript("OnHide", function(self)
			if not self:IsShown() then
				ns.ShowBroken()
				ns.TellAgain()
			end
		end)
		skin.Box(picker, "back")
		skin.Box(picker, "edge", "outline", "BORDER")
		picker.crest = skin.CreateCrest(picker, 40)
		picker.crest:SetPoint("TOPLEFT", 16, -16)
		picker.title, picker.text = skin.Text(picker, "heading"), skin.Text(picker, "small", "dim")
		picker.text:SetHeight(32)
		picker.text:SetWordWrap(true)
		picker.text:SetJustifyV("TOP")
		picker.find = skin.Field(picker, "Find", "search")
		picker.find:SetPoint("TOPLEFT", 16, -80)
		picker.find:SetWidth(408)
		picker.find:HookScript("OnTextChanged", function()
			if picker:IsShown() then
				DrawPicker()
			end
		end)
		picker.list = skin.List(picker, 396)
		picker.yes = skin.Button(picker, "", "main", function()
			picker:Hide()
			picker.spec.done()
			ns.RefreshWindow()
		end)
		picker.yes:SetPoint("BOTTOMRIGHT", -14, 14)
		picker.later = skin.Button(picker, "", "quiet", function() picker:Hide() end)
		picker.later:SetPoint("RIGHT", picker.yes, "LEFT", -8, 0)
		picker.every = skin.Button(picker, "", "quiet", function()
			local on = false
			for _, row in ipairs(picker.spec.rows) do
				on = on or not row.on
			end
			for _, row in ipairs(picker.spec.rows) do
				row.on = on
			end
			DrawPicker()
		end)
		picker.every:SetPoint("BOTTOMLEFT", 8, 14)
	end
	picker.spec = spec
	local left, rows, tall = spec.char and 68 or 18, #spec.rows, 0
	picker.crest:SetShown(spec.char ~= nil)
	if spec.char then
		skin.PaintCrest(picker.crest, spec.char)
	end
	picker.title:ClearAllPoints()
	picker.title:SetPoint("TOPLEFT", left, -16)
	picker.title:SetPoint("TOPRIGHT", -16, -16)
	picker.title:SetText(spec.title)
	picker.text:ClearAllPoints()
	picker.text:SetPoint("TOPLEFT", left, -40)
	picker.text:SetWidth(424 - left)
	picker.text:SetText(spec.text)
	picker.find:SetText("")
	picker.find:SetShown(rows > MANY)
	picker.later:Label(spec.later or "Cancel")
	for index = 1, math.min(rows, MANY) do
		tall = tall + (spec.rows[index].sub and 48 or 38)
	end
	local top = rows > MANY and 120 or 80
	picker:SetHeight(top + tall + 58)
	picker.list:ClearAllPoints()
	picker.list:SetPoint("TOPLEFT", 18, -top)
	picker.list:SetPoint("BOTTOMLEFT", 18, 54)
	DrawPicker()
	ns.HoldUpdate()
	ns.HoldBroken()
	picker:Show()
end

-- One question for a character that friends or sheets don't have yet, with everyone
-- it could go to. Whoever is left out isn't asked about that character again.
function ns.ShowOffer()
	local char, rows = ns.Character(), {}
	for _, offer in ipairs(ns.Offers()) do
		if offer.sheet then
			rows[#rows + 1] = { sheet = offer.sheet, text = offer.sheet.name, sub = "Google Sheet. It changes after you log out", on = true }
		else
			rows[#rows + 1] = { friend = offer.friend, text = ns.FriendName(offer.friend), sub = offer.news and "Doesn't know you have this WoW account" or nil, on = not offer.news }
		end
	end
	if #rows == 0 then
		if picker and picker.spec.offer then
			picker:Hide()
		end
		return
	end
	ns.Pick({
		offer = true, char = char, title = "Share " .. ns.FullName(char) .. " too?", later = "Ask me later", rows = rows,
		text = #rows == 1 and rows[1].text .. " doesn't have this character yet." or "They don't have this character yet. Each one gets the parts you chose for them.",
		label = function(count) return count == 0 and "Don't share" or #rows == 1 and "Share" or "Share with " .. count end,
		done = function()
			for _, row in ipairs(rows) do
				if row.sheet then
					ns.AddToSheet(row.sheet, char.guid, row.on)
				else
					ns.ShareCharacter(row.friend, { key = char.guid, accountKey = "me" }, row.on)
				end
			end
		end,
	})
end

-- ---- Someone who has to be approved again

-- Their addon started over, and they added this player again. This side still has the old
-- connection, so this is where the question goes.
local again
local declined = {} -- until the next login
function ns.ShowBroken()
	local friend
	for _, other in ipairs(ns.db.friends) do
		friend = friend or other.broken and not declined[other] and other
	end
	if not friend then
		if again then
			again:Hide()
		end
		return
	elseif InCombatLockdown() or picker and picker:IsShown() then
		return -- until the fight is over, or the other question is answered
	end
	ns.HoldUpdate()
	if not again then
		again = CreateFrame("Frame", "CharacterSheetsReconnect", UIParent)
		again:SetSize(440, 262)
		again:SetPoint("TOP", 0, -140)
		again:SetFrameStrata("DIALOG")
		again:EnableMouse(true)
		skin.Box(again, "back")
		skin.Box(again, "edge", "outline", "BORDER")
		local logo = skin.Picture(again, "logo", 44)
		logo:SetPoint("TOPLEFT", 16, -18)
		again.title, again.text = skin.Text(again, "heading"), skin.Text(again, "small", "dim")
		again.title:SetPoint("TOPLEFT", 74, -16)
		again.title:SetPoint("TOPRIGHT", -16, -16)
		again.text:SetPoint("TOPLEFT", 74, -44)
		again.text:SetSize(350, 162)
		again.text:SetSpacing(4)
		again.text:SetWordWrap(true)
		again.text:SetJustifyV("TOP")
		again.yes = skin.Button(again, "Approve", "main", function()
			local one, key = again.friend, again.key
			again:Hide()
			ns.Reconnect(one, key)
		end)
		again.yes:SetPoint("BOTTOMRIGHT", -14, 14)
		again.no = skin.Button(again, "Not now", nil, function() again:Hide() end)
		again.no:SetPoint("RIGHT", again.yes, "LEFT", -8, 0)
		-- However it closes, that means not now. Hiding the whole interface leaves it open.
		again:SetScript("OnHide", function(self)
			if not self:IsShown() and not self.held then
				declined[self.friend] = true
				C_Timer.After(1, function()
					ns.ShowBroken()
					ns.TellAgain()
				end)
			end
		end)
		tinsert(UISpecialFrames, "CharacterSheetsReconnect") -- closes with Escape
	end
	again.friend, again.key = friend, friend.broken.key
	again.title:SetText(ns.BrokenTitle(friend))
	again.text:SetText(ns.WhyBroken(friend))
	again:Show()
end

function ns.BrokenTitle(friend)
	return (friend.keys or friend.ended) and "Reconnect with " .. ns.FriendName(friend) .. "?" or "Approve " .. ns.FriendName(friend) .. " once?"
end

function ns.WhyBroken(friend)
	local code, own = "|cffffd100" .. ns.KeyCode(friend.broken.key) .. "|r", friend.kind == "own"
	local why = (friend.keys or friend.ended) and friend.broken.name .. " added you again without the old connection. Their addon started over, or someone else has that name now."
		or "Sharing now checks that it's really them, and not someone who took their character's name."
	if friend.broken.by == "battle" then
		return why .. "\n\nBattle.net says it's " .. friend.broken.who .. ". Approve if that's who you share with here."
	elseif friend.broken.by == "sheet" then
		return why .. "\n\nThey own the sheet you call “" .. (friend.broken.who or "?") .. "”. Approve if that's who you share with here."
	end
	return why .. (own and "\n\nYour other account has to show this code: " or "\n\nAsk them outside the game which code they see. It has to be ") .. code
		.. ".\n\nIf it's another one, don't approve." .. (own and " That account gets everything." or "")
end

-- A fight closes it. It comes back afterwards.
function ns.HoldBroken()
	if again and again:IsShown() then
		again.held = true
		again:Hide()
		again.held = nil
	end
end

-- ---- A new version

local update
local function DrawUpdate()
	local new = ns.NewVersion()
	update.title:SetText(new == "" and "New version out, please update" or "New version " .. new .. ", please update")
	update.text:SetText("Your Character Sheets addon is still version " .. ns.version .. ".")
	local needs, how = ns.HowToUpdateShort()
	update.needs:SetText(needs)
	skin.Paint(update.needs, needs == "No restart needed" and C.good or C.warn)
	skin.SetProse(update.how, "small", how, 344)
	-- Without the app, the address is what they need. With it, there is nothing to press here.
	update.copy:SetShown(not ns.shared)
	update.later:ClearAllPoints()
	if ns.shared then
		update.later:SetPoint("BOTTOMRIGHT", -14, 14)
	else
		update.later:SetPoint("RIGHT", update.copy, "LEFT", -8, 0)
	end
end

-- Says so in a small window. Returns whether that was possible: one question at a time.
function ns.ShowUpdate()
	if picker and picker:IsShown() or again and again:IsShown() then
		return false
	elseif not update then
		update = CreateFrame("Frame", "CharacterSheetsUpdate", UIParent)
		update:SetSize(440, 174)
		update:SetPoint("TOP", 0, -140)
		update:SetFrameStrata("DIALOG")
		update:EnableMouse(true)
		skin.Box(update, "back")
		skin.Box(update, "edge", "outline", "BORDER")
		local logo = skin.Picture(update, "logo", 44)
		logo:SetPoint("TOPLEFT", 16, -18)
		update.title, update.text, update.how = skin.Text(update, "heading"), skin.Text(update, "body"), skin.Text(update, "small", "dim")
		update.title:SetPoint("TOPLEFT", 74, -16)
		update.title:SetPoint("TOPRIGHT", -16, -16)
		update.text:SetPoint("TOPLEFT", 74, -42)
		update.text:SetPoint("TOPRIGHT", -16, -42)
		update.needs = skin.Text(update, "bold")
		update.needs:SetPoint("TOPLEFT", 74, -66)
		update.how:SetPoint("TOPLEFT", 74, -86)
		update.how:SetSize(350, 60) -- more than it needs, or the game may cut it off
		update.how:SetSpacing(4)
		update.how:SetWordWrap(true)
		update.how:SetJustifyV("TOP")
		update.copy = skin.Button(update, "Copy the link", "main", function()
			update:Hide()
			ns.ShowCopy("Get the new version", "Press Ctrl+C, then paste it in your browser.", ns.SITE)
		end)
		update.copy:SetPoint("BOTTOMRIGHT", -14, 14)
		update.later = skin.Button(update, "Remind me later", nil, function() update:Hide() end)
		update.skip = skin.Button(update, "Skip this version", "quiet", function()
			ns.SkipUpdate()
			update:Hide()
		end)
		update.skip:SetPoint("BOTTOMLEFT", 8, 14)
		-- However it closes, that means later, unless something else needs the
		-- room for a moment. Hiding the whole
		-- interface leaves it open.
		update:SetScript("OnHide", function(self)
			if not self:IsShown() and not self.held then
				ns.UpdateLater()
			end
		end)
		tinsert(UISpecialFrames, "CharacterSheetsUpdate") -- closes with Escape
	end
	DrawUpdate()
	update:Show()
	return true
end

function ns.RefreshUpdate()
	if update and update:IsShown() and ns.NewVersion() then
		DrawUpdate()
	end
end

function ns.HideUpdate()
	if not update or not update:IsShown() then
		return false
	end
	update.held = true
	update:Hide()
	update.held = nil
	return true
end

-- ---- Is it working?

local DOTS = { done = "good", todo = "warn", error = "bad" }

-- Addons can't copy anything themselves, so this selects the text for Ctrl+C.
local report
function ns.ShowCopy(title, hint, copy)
	if not report then
		report = CreateFrame("Frame", "CharacterSheetsReport", UIParent)
		report:SetSize(520, 440)
		report:SetPoint("CENTER")
		report:SetFrameStrata("DIALOG")
		report:EnableMouse(true)
		skin.Box(report, "back")
		skin.Box(report, "edge", "outline", "BORDER")
		report.title = skin.Text(report, "heading")
		report.title:SetPoint("TOPLEFT", 18, -16)
		report.hint = skin.Text(report, "small", "dim")
		report.hint:SetPoint("TOPLEFT", 18, -44)
		report.hint:SetPoint("TOPRIGHT", -18, -44)
		local back = CreateFrame("Frame", nil, report)
		back:SetPoint("TOPLEFT", 14, -72)
		back:SetPoint("BOTTOMRIGHT", -14, 58)
		back:SetClipsChildren(true)
		skin.Box(back, "panel")
		local text = CreateFrame("EditBox", nil, back)
		text:SetMultiLine(true)
		text:SetAutoFocus(false)
		text:SetFontObject(skin.Font("small"))
		text:SetTextColor(unpack(C.text))
		text:SetPoint("TOPLEFT", 12, -10)
		text:SetWidth(466)
		-- Typing by accident changes nothing.
		text:SetScript("OnTextChanged", function(self, typed)
			if typed then
				self:SetText(report.copy)
				self:HighlightText()
			end
		end)
		text:SetScript("OnKeyUp", function(_, key)
			if key == "C" and IsControlKeyDown() then
				report.hint:SetText("Copied. Now paste it in a message with Ctrl+V.")
			end
		end)
		text:SetScript("OnEscapePressed", function() report:Hide() end)
		text:SetScript("OnMouseUp", function(self) self:HighlightText() end)
		report.text = text
		local done = skin.Button(report, "Done", "main", function() report:Hide() end)
		done:SetPoint("BOTTOMRIGHT", -14, 14)
	end
	report.copy = copy
	report.title:SetText(title)
	report.hint:SetText(hint)
	report.text:SetText(report.copy)
	report:Show()
	report.text:SetFocus()
	report.text:HighlightText()
end

local VERDICTS = {
	done = { "Everything works", "Nothing left to do." },
	waiting = { "Checking…", "This takes a few seconds." },
	error = { "Something isn't working", "Copy the report and send it to whoever gave you the addon." },
}

function pages.recorded(parent)
	parent.title:SetText("Is it working?")
	local list = skin.List(parent, MAIN)
	list:SetPoint("TOPLEFT", 0, -44)
	list:SetPoint("BOTTOMLEFT")
	parent.list = list

	return function()
		local char = ns.Character()
		local state, left = ns.Verdict()
		local verdict = VERDICTS[state] or { "It works", left > 0 and Plural(left, "thing") .. " left to visit with this character." or "There's something for you to look at below." }
		local lines = {
			{ heading = verdict[1], sub = verdict[2] },
			{ buttons = {
				{ text = "Check again", kind = "main", click = function() ns.RunCheck() end },
				{ text = "Copy the report", click = function()
					ns.ShowCopy("Copy the report", "Press Ctrl+C, then paste it in a message to whoever helps you. It has no names in it.", ns.Report())
				end },
			} },
		}
		local function add(from)
			for _, line in ipairs(from) do
				lines[#lines + 1] = { text = line[1], right = line[2], dot = DOTS[line[3]], rightColor = line[3] == "done" and C.dim or C[DOTS[line[3]]] }
			end
		end
		lines[#lines + 1] = { heading = "Recorded for " .. (char and ns.FullName(char) or "this character") }
		add(ns.StatusLines())
		lines[#lines + 1] = { heading = "The addon" }
		add((ns.AddonLines()))
		-- Only for those who use it: nothing here needs the companion app.
		if ns.shared then
			lines[#lines + 1] = { text = "From the companion app", right = date("%d %b, %H:%M", ns.shared.at), dot = "good" }
		end
		lines[#lines + 1] = { heading = "Saving" }
		lines[#lines + 1] = { buttons = { { text = "Save now", click = function() ReloadUI() end } }, text = "The game saves by itself when you log out. This does it now, with a short loading screen." }
		skin.Fill(list, lines, "recorded")
	end
end

-- ---- Settings

function pages.settings(parent)
	parent.title:SetText("Settings")
	local list = skin.List(parent, MAIN)
	list:SetPoint("TOPLEFT", 0, -44)
	list:SetPoint("BOTTOMLEFT")
	parent.list = list

	return function()
		local settings = ns.db.settings
		-- Settings are saved only when they differ from how things start out.
		local function switch(text, sub, key, inverted, last)
			local on = settings[key] == true
			return { text = text, sub = sub, last = last, switches = { { on = on ~= inverted, set = function(value)
				settings[key] = value ~= inverted or nil
				ns.UpdateMinimapButton()
				ns.RefreshWindow()
			end } } }
		end
		local new, lines = ns.NewVersion(), {}
		if new then
			lines = {
				{ heading = new == "" and "A newer version is out" or "Version " .. new .. " is out" },
				{ note = ns.HowToUpdate() },
			}
			if not ns.shared then
				lines[#lines + 1] = { buttons = { { text = "Copy the address", click = function()
					ns.ShowCopy("Get the new version", "Press Ctrl+C, then paste it in your browser.", ns.SITE)
				end } } }
			end
		end
		if ns.justUpdated or ns.keptAside == "mixed" then
			if not new then
				lines[1] = { heading = "Update" }
			end
			lines[#lines + 1] = { text = ns.justUpdated and "Version " .. ns.version .. " is loaded" or "One more step", switches = {}, last = true, sub = ns.justUpdated and ns.HowToSave() or ns.AsideText() }
			lines[#lines + 1] = { buttons = { { text = ns.justUpdated and "Save now" or "Reload now", click = function() ReloadUI() end } }, text = "The same as typing `/reload`." }
		end
		for _, line in ipairs({
			{ heading = "Who this window shows" },
			switch("My other WoW accounts", "The ones you share with on the Sharing page" .. (ns.shared and ", and those from the companion app" or ""), "hideAccounts", true),
			switch("My friends", ns.shared and "From sharing in the game, and from their sheets" or "The ones you share with on the Sharing page", "hideFriends", true, true),
			{ heading = "On your screen" },
			switch("Minimap button", "If you hide it, type `/sheets` in the chat to open this window.", "hideMinimap", true),
			switch("Lock this window", "Keeps it from being dragged.", "locked", false, true),
			{ buttons = { { text = "Move the window to the middle", click = function()
				settings.position = nil
				ns.PlaceWindow()
			end } } },
			{ heading = "Help" },
			{ text = "Version " .. ns.version, switches = {}, last = true, sub = ns.keptAside and ns.AsideText() or "A small window says when there is a new one, and how to get it." },
			{ buttons = { { text = "Check that it's working", click = function() ns.StartCheck() end } }, text = "Tests the addon and tells you what's left to do." },
			{ buttons = { { text = "Show the first steps", click = function()
				settings.welcomed = nil
				ns.OpenWindow("characters")
			end } } },
		}) do
			lines[#lines + 1] = line
		end
		skin.Fill(list, lines, "settings")
	end
end

-- ---- The window

function ns.PlaceWindow()
	local position = ns.db.settings.position
	window:ClearAllPoints()
	if position then
		window:SetPoint(position[1], UIParent, position[2], position[3], position[4])
	else
		window:SetPoint("CENTER")
	end
end

local unfolded = {}
local RefreshSidebar
function RefreshSidebar()
	local lines, entries, counts = {}, ns.Entries(), {}
	local people, theirs = ns.People(entries), 0
	for _, person in ipairs(people) do
		theirs = theirs + (person.mine and 0 or 1)
	end
	local function list(group)
		for _, entry in ipairs(group.entries) do
			lines[#lines + 1] = {
				crest = entry.char, text = ns.FullName(entry.char), color = skin.ClassColor(entry.char), sub = ((entry.char.level or 0) > 0 and (entry.char.level .. " ") or "") .. (entry.char.class or ""),
				active = page == "character" and entry.key == selected, click = function() OpenCharacter(entry) end,
			}
		end
	end
	for index, person in ipairs(people) do
		local several = #person.groups > 1
		if person.mine then
			if several then
				lines[#lines + 1] = { caption = "My accounts" }
			end
			for _, group in ipairs(person.groups) do
				lines[#lines + 1] = { heading = several and not group.account and "This account" or ns.GroupName(group), small = true, right = #group.entries, plain = true }
				list(group)
			end
		else
			if index == 1 or people[index - 1].mine then
				lines[#lines + 1] = { caption = "Friends" }
			end
			local called, open, click = person.person, true, nil
			-- Many friends only fit when most of them are folded.
			if theirs > MANY then
				open = unfolded[called] == true
				for _, entry in ipairs(person.entries) do
					open = open or page == "character" and entry.key == selected
				end
				click = function()
					unfolded[called] = not open or nil
					RefreshSidebar()
				end
			end
			lines[#lines + 1] = { heading = called, small = true, right = #person.entries, plain = true, open = open, click = click }
			for _, group in ipairs(open and person.groups or {}) do
				if several and group.account then
					lines[#lines + 1] = { heading = group.account, small = true, under = true, right = #group.entries, plain = true }
				end
				list(group)
			end
		end
	end
	skin.Fill(window.roster, lines, "roster")
	for _, friend in ipairs(ns.db.friends) do
		counts.friends = (counts.friends or 0) + 1
	end
	for key, button in pairs(window.nav) do
		local on = key == page
		button.back:SetAlpha(on and 1 or 0)
		skin.Paint(button.label, on and C.text or C.dim)
		skin.Paint(button.icon, on and C.text or C.dim)
		button.count:SetText(counts[key] or "")
		button.dot:SetShown(key == "friends" and ns.SharingWaits() or key == "settings" and ns.NewVersion() ~= nil and not ns.db.update.skipped)
		if button.dot:IsShown() then
			button.count:SetText("")
		end
	end
	local done, all, broken = 0, 0, false
	for _, line in ipairs(ns.StatusLines()) do
		all = all + 1
		done, broken = done + (line[3] == "done" and 1 or 0), broken or line[3] == "error"
	end
	skin.Paint(window.status.dot, broken and C.bad or done == all and C.good or C.warn)
	window.status.label:SetText(broken and "Needs a look" or done == all and "All recorded" or ("%d of %d recorded"):format(done, all))
	skin.Paint(window.status.label, page == "recorded" and C.text or C.dim)
	if not window.search:HasFocus() then
		window.search:SetText(query)
	end
end

function ns.RefreshWindow()
	if window and window:IsShown() then
		window.pages[page].refresh()
		RefreshSidebar()
	end
end

local SEARCHED = { items = true, recipes = true, progress = true, search = true }

local function CreateSearch(parent)
	local search = skin.Field(parent, "Search everything", "search")
	search:SetPoint("TOPLEFT", 12, -54)
	search:SetWidth(SIDE - 24)
	local waiting
	search:HookScript("OnTextChanged", function(self)
		if self:GetText() == query or waiting then
			return
		end
		-- Waits for a pause in typing instead of searching for every letter.
		waiting = true
		C_Timer.After(0.2, function()
			waiting = false
			query = self:GetText()
			-- On pages that are lists it searches there. Anywhere else, everything.
			if query == "" and page == "search" then
				ns.OpenWindow("characters")
			elseif query ~= "" and not SEARCHED[page] then
				filter = {}
				ns.OpenWindow("search")
			else
				ns.RefreshWindow()
			end
		end)
	end)
	return search
end

local function CreateWindow()
	local f = CreateFrame("Frame", "CharacterSheetsWindow", UIParent)
	f:SetSize(WIDTH, HEIGHT)
	f:SetFrameStrata("HIGH")
	f:SetToplevel(true)
	f:SetMovable(true)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self)
		if not ns.db.settings.locked then
			self:StartMoving()
		end
	end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, relativePoint, x, y = self:GetPoint()
		ns.db.settings.position = { point, relativePoint, x, y }
	end)
	f:SetScript("OnShow", function() ns.RefreshWindow() end)
	f:Hide()
	skin.Box(f, "back")

	local side = CreateFrame("Frame", nil, f)
	side:SetPoint("TOPLEFT")
	side:SetPoint("BOTTOMLEFT")
	side:SetWidth(SIDE)
	skin.Box(side, "side")
	skin.Box(f, "edge", "outline", "BORDER")
	local brand = skin.Text(side, "heading")
	brand:SetPoint("TOPLEFT", 18, -20)
	brand:SetText("Character Sheets")
	f.search = CreateSearch(side)
	f.nav = {}
	for index, info in ipairs(NAV) do
		local button = CreateFrame("Button", nil, side)
		button:SetSize(SIDE - 24, 32)
		button:SetPoint("TOPLEFT", 12, -96 - (index - 1) * 34)
		button.back = skin.Box(button, "raised")
		button.icon, button.label = skin.Picture(button, "icon-" .. info.icon, 16, "dim"), skin.Text(button, "bold", "dim")
		button.icon:SetPoint("LEFT", 11, 0)
		button.label:SetPoint("LEFT", 38, 0)
		button.label:SetText(info.label)
		button.count, button.dot = skin.Text(button, "small", "faint"), skin.Picture(button, "dot", 8, "warn")
		button.count:SetPoint("RIGHT", -12, 0)
		button.dot:SetPoint("RIGHT", -12, 0)
		button:SetScript("OnEnter", function(self) skin.Paint(self.label, C.text) end)
		button:SetScript("OnLeave", function(self) skin.Paint(self.label, info.key == page and C.text or C.dim) end)
		button:SetScript("OnClick", function()
			if not SEARCHED[info.key] then
				query = ""
			end
			ns.OpenWindow(info.key)
		end)
		f.nav[info.key] = button
	end
	local top, bottom = skin.Rule(side), skin.Rule(side)
	top:SetPoint("TOPLEFT", 0, -342)
	top:SetPoint("TOPRIGHT", 0, -342)
	bottom:SetPoint("BOTTOMLEFT", 0, 46)
	bottom:SetPoint("BOTTOMRIGHT", 0, 46)
	f.roster = skin.List(side, SIDE - 32)
	f.roster:SetPoint("TOPLEFT", 12, -346)
	f.roster:SetPoint("BOTTOMLEFT", 12, 50)
	f.status = CreateFrame("Button", nil, side)
	f.status:SetPoint("BOTTOMLEFT", 12, 8)
	f.status:SetSize(SIDE - 24, 30)
	f.status.dot, f.status.label = skin.Picture(f.status, "dot", 8), skin.Text(f.status, "small", "dim")
	f.status.dot:SetPoint("LEFT", 8, 0)
	f.status.label:SetPoint("LEFT", 26, 0)
	f.version = skin.Text(f.status, "small", "faint")
	f.version:SetPoint("RIGHT", -8, 0)
	f.version:SetText("v" .. ns.version)
	f.status:SetScript("OnClick", function() ns.StartCheck() end)

	f.pages = {}
	for key, create in pairs(pages) do
		local content = CreateFrame("Frame", nil, f)
		content:SetPoint("TOPLEFT", SIDE + 26, -42)
		content:SetPoint("BOTTOMRIGHT", -6, 20)
		content:Hide()
		content.title = skin.Text(content, "title")
		content.title:SetPoint("TOPLEFT", 0, -2)
		content.refresh = create(content)
		f.pages[key] = content
	end
	local close = skin.IconButton(f, "close", function() f:Hide() end)
	close:SetPoint("TOPRIGHT", -8, -8)
	close:SetFrameLevel(f:GetFrameLevel() + 20)
	f.close = close
	tinsert(UISpecialFrames, "CharacterSheetsWindow") -- closes with Escape
	return f
end

function ns.OpenWindow(which)
	if not window then
		window = CreateWindow()
		ns.PlaceWindow()
	end
	page = which or page
	if page == "friends" then
		ns.unanswered = nil
	end
	for key, content in pairs(window.pages) do
		content:SetShown(key == page)
	end
	if window:IsShown() then
		ns.RefreshWindow()
	else
		window:Show()
	end
end

-- A window that can't be drawn would just not appear, so say something in chat.
local function Safely(open, ...)
	local ok, problem = pcall(open, ...)
	if not ok then
		ns.errors.window = tostring(problem)
		ns.Print("The window couldn't be opened. Please send this to whoever gave you the addon:")
		print(ns.Report())
	end
end

function ns.ToggleWindow()
	if ns.unanswered then
		Safely(ns.OpenWindow, "friends")
	elseif window and window:IsShown() then
		window:Hide()
	else
		Safely(ns.OpenWindow)
	end
end

function ns.StartCheck()
	Safely(function()
		ns.OpenWindow("recorded")
		ns.RunCheck()
	end)
end

function ns.SearchFor(text)
	query, filter = text, {}
	ns.OpenWindow("search")
end

-- Nobody has to know these: everything is a click away in the window. A few words
-- are shortcuts, and any others are searched for.
local WORDS = { test = ns.StartCheck, status = ns.StartCheck, help = ns.StartCheck }
WORDS.sharing = function() ns.OpenWindow("friends") end
WORDS.friends = WORDS.sharing
WORDS.settings = function() ns.OpenWindow("settings") end

SLASH_CHARACTERSHEETS1 = "/sheets"
SlashCmdList.CHARACTERSHEETS = function(msg)
	local text = (msg or ""):match("^%s*(.-)%s*$")
	if text == "" then
		ns.ToggleWindow()
	else
		Safely(WORDS[text:lower()] or function() ns.SearchFor(text) end)
	end
end
