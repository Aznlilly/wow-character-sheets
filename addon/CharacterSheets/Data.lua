-- Data: puts this account together with everyone else's characters, and searches
-- them. Other WoW accounts and friends come from sharing in the game, and from the
-- companion app for those who use it. Nothing here draws.
local _, ns = ...

ns.SLOTS = {
	{ 1, "Head" }, { 2, "Neck" }, { 3, "Shoulder" }, { 15, "Back" }, { 5, "Chest" }, { 4, "Shirt" }, { 19, "Tabard" },
	{ 9, "Wrist" }, { 10, "Hands" }, { 6, "Waist" }, { 7, "Legs" }, { 8, "Feet" }, { 11, "Ring 1" }, { 12, "Ring 2" },
	{ 13, "Trinket 1" }, { 14, "Trinket 2" }, { 16, "Main hand" }, { 17, "Off hand" }, { 18, "Ranged" },
}

local PARTS = { "gear", "bags", "bank", "mail", "professions", "recipes", "progress", "talents", "reputation", "legacy", "challenges", "history", "experience", "quests", "pastquests" }

function ns.FullName(char)
	return char.surname and (char.name .. " " .. char.surname) or char.name or "?"
end

-- The app also writes the account that is logged in now, which tells its name.
-- Only their pictures are used: this game's own record is newer.
local function IsThisAccount(source)
	for guid in pairs(source.characters) do
		if ns.db.characters[guid] then
			return true
		end
	end
	return false
end

-- When anything about a character was last recorded, on the computer it came from.
-- The gold history doesn't count: it is worked out from older gold, also for characters
-- nobody played.
function ns.LastSeen(char)
	local last = char.at or 0
	for part, at in pairs(char.scanned or {}) do
		last = part ~= "history" and math.max(last, at) or last
	end
	return last
end

-- When one part was recorded. A bank is often much older than the bags. What claims
-- to come from the future proves nothing, so any other copy goes before it.
local SECTION = { gold = "character", info = "character" }
function ns.PartTime(char, part)
	local at = char.times and char.times[part] or char.scanned and char.scanned[SECTION[part] or part] or ns.LastSeen(char)
	return at <= GetServerTime() + 300 and at or 0
end

function ns.Ago(at)
	local minutes = math.floor((GetServerTime() - at) / 60)
	if minutes < 1 then
		return "just now"
	elseif minutes < 60 then
		return minutes .. (minutes == 1 and " minute ago" or " minutes ago")
	elseif minutes < 1440 then
		local hours = math.floor(minutes / 60)
		return hours .. (hours == 1 and " hour ago" or " hours ago")
	end
	return date("%d %b %Y", at)
end

-- A day and time on this computer's clock, the way the game's own clock shows it.
-- What is stored and shared is always UTC.
function ns.Clock(at)
	local now = GetServerTime()
	local time = GetCVarBool("timeMgrUseMilitaryTime") and date("%H:%M", at) or date("%I:%M %p", at):gsub("^0", "")
	local day = date("%d %b %Y", at)
	if day == date("%d %b %Y", now) then
		day = "today"
	else
		-- Noon, because a day can have 23 or 25 hours.
		local today = date("*t", now)
		local yesterday = _G.time({ year = today.year, month = today.month, day = today.day - 1, hour = 12 })
		if day == date("%d %b %Y", yesterday) then
			day = "yesterday"
		else
			day = date(date("%Y", at) == date("%Y", now) and "%d %b" or "%d %b %Y", at):gsub("^0", "")
		end
	end
	return day .. ", " .. time
end

-- everything: also what the settings hide.
local function Sources(everything)
	local settings = everything and {} or ns.db.settings
	local mine = { mine = true, this = true, person = "Me", key = "me", characters = ns.db.characters, items = ns.db.items, recipes = ns.db.recipes }
	local sources = { mine }
	for _, source in ipairs(ns.shared and ns.shared.sources or {}) do
		if source.mine and IsThisAccount(source) then
			mine.account, mine.figures = source.account, source.characters
		elseif source.mine and not settings.hideAccounts or not source.mine and not settings.hideFriends then
			sources[#sources + 1] = source
		end
	end
	for order, source in ipairs(sources) do
		source.order = order
	end
	local own = false
	for _, friend in ipairs(ns.db.friends) do
		if ns.IsOwn(friend) then
			-- An account the app knows as well is one and the same.
			local app, name = ns.AppAccount(friend), ns.OtherAccountName(friend)
			own = true
			if not settings.hideAccounts then
				sources[#sources + 1] = {
					mine = true, person = "Me", key = app and app.key or "g" .. friend.mySecret, account = name or "Other account", unnamed = name == nil,
					order = app and app.order or #sources + 1, friend = friend, characters = friend.characters, items = ns.db.items, recipes = friend.recipes,
				}
			end
		elseif not settings.hideFriends then
			sources[#sources + 1] = { person = ns.FriendName(friend), friend = friend, characters = friend.characters, items = ns.db.items, recipes = friend.recipes }
		end
	end
	mine.account = mine.account or settings.accountName or ns.db.settings.accountName
	if own and not mine.account then
		mine.account, mine.unnamed = "This account", true
	end
	return sources
end

-- One entry per character. A friend can share one character in several sheets
-- with different parts, and in the game as well. Each part remembers the source
-- it came from, and the most recent copy wins.
function ns.Entries(everything)
	local entries, byKey = {}, {}
	for _, source in ipairs(Sources(everything)) do
		for id, char in pairs(source.characters) do
			if char.name then
				local key = source.mine and id or (source.person .. "\n" .. ns.FullName(char))
				local entry = byKey[key]
				if not entry then
					entry = { key = key, char = char, mine = source.mine, person = source.person, order = source.mine and source.order or 1000, parts = {}, unrecorded = {} }
					byKey[key] = entry
					entries[#entries + 1] = entry
				end
				if not entry.account then
					entry.account, entry.unnamed = source.account or char.account, source.unnamed
				end
				entry.accountKey = entry.accountKey or source.key
				-- What this game recorded itself is always the newest.
				local function time(part)
					return source.this and math.huge or ns.PartTime(char, part)
				end
				local at, goldAt = time("info"), time("gold")
				if entry.gold == nil or (char.money and goldAt > entry.goldAt) then
					entry.gold, entry.goldAt, entry.goldDay = char.money, goldAt, char.goldDay or ns.Day(ns.PartTime(char, "gold"))
				end
				if at > (entry.newest or 0) then
					entry.newest, entry.char = at, char
					entry.at = not source.this and math.max(at, char.at or 0) or nil
				end
				-- The newest thing any copy has, for the time on the card.
				local saved = ns.LastSeen(char)
				if saved <= GetServerTime() + 300 then
					entry.saved = math.max(saved, entry.saved or 0)
				end
				entry.friend = entry.friend or source.friend
				local figure = char.figure or (source.figures and source.figures[id] and source.figures[id].figure)
					or source.mine and ns.shared and ns.shared.figures and ns.shared.figures[id]
				if figure and (not entry.figure or at > entry.figureAt) then
					entry.figure, entry.figureAt = figure, at
				end
				for _, part in ipairs(PARTS) do
					local partAt = time(part)
					if char[part] and (not entry.parts[part] or partAt > entry.parts[part].at) then
						entry.parts[part] = { source = source, data = char[part], at = partAt, char = char }
					end
					if source.mine or (char.unrecorded and char.unrecorded[part]) then
						entry.unrecorded[part] = true
					end
				end
			end
		end
	end
	table.sort(entries, function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		elseif a.person ~= b.person then
			return a.person < b.person
		elseif (a.account or "") ~= (b.account or "") then
			return (a.account or "") < (b.account or "")
		elseif (a.char.level or 0) ~= (b.char.level or 0) then
			return (a.char.level or 0) > (b.char.level or 0)
		elseif ns.FullName(a.char) ~= ns.FullName(b.char) then
			return ns.FullName(a.char) < ns.FullName(b.char)
		end
		return a.key < b.key
	end)
	return entries
end

-- All of the owner's own characters, whatever the window shows.
function ns.MyEntries()
	local mine = {}
	for _, entry in ipairs(ns.Entries(true)) do
		if entry.mine then
			mine[#mine + 1] = entry
		end
	end
	return mine
end

-- When what a tab shows was recorded: the older one for professions with their recipes.
function ns.RecordedAt(entry, part)
	local found = entry.parts[part]
	local at = found and ns.PartTime(found.char, part)
	local second = part == "professions" and "recipes" or part == "legacy" and "challenges" or part == "quests" and "pastquests"
	local other = second and entry.parts[second]
	if other then
		at = math.min(at or math.huge, ns.PartTime(other.char, second))
	end
	return at
end

-- How far a character is in its level, and how much rested XP it has by now, as parts of
-- a level. Nil at the highest level. Rested XP keeps growing while logged out, which only
-- the game's servers see: 5% of a level every 8 hours in an inn or a city, a quarter of
-- that elsewhere, and up to one and a half levels. So `about` says it was worked out.
-- Each rank of the Legacy talent "Well Rested" makes both 4% more, as far as it is known.
local REST, RESTS, WELL_RESTED = 0.05 / (8 * 3600), 0.25, 0.04
ns.MOST_REST = 1.5

local function MoreRest(entry)
	for _, tree in ipairs(entry.parts.legacy and entry.parts.legacy.data or {}) do
		for _, talent in ipairs(tree.talents or {}) do
			if talent.name == "Well Rested" then
				return 1 + WELL_RESTED * math.min(talent.rank or 0, 5), talent.rank
			end
		end
	end
	return 1
end

function ns.Experience(entry)
	local found = entry.parts.experience
	local most = found and found.data.most or 0
	if most < 1 then
		return nil
	end
	local rested, at = (found.data.rested or 0) / most, ns.PartTime(found.char, "experience")
	local out = { now = found.data.now, most = most, share = math.min(found.data.now / most, 1), rested = rested, resting = found.data.resting }
	local more, ranks = MoreRest(entry)
	local limit, me = ns.MOST_REST * more, ns.Character()
	out.cap, out.ranks = limit, ranks
	if at > 0 and rested < limit and not (me and found.char == me) then
		local pace = REST * more * (found.data.resting and 1 or RESTS)
		out.rested = math.min(limit, rested + math.max(GetServerTime() - at, 0) * pace)
		out.about = out.rested < limit and out.rested - rested >= 0.005
		out.wait = (limit - out.rested) / pace
	end
	-- The game counts in whole points.
	out.full = out.rested >= limit - 0.0005
	-- What is left when this level is done, in levels of this size. The highest level needs none.
	local left = GetMaxPlayerLevel() - 1 - (entry.char.level or 0)
	out.over = math.max(0, math.min(out.share + out.rested - 1, left, 2))
	return out
end

function ns.Percent(share)
	return math.floor(share * 100 + 0.0001) .. "%"
end

-- "Rested 85%", with a ~ when it was worked out, or nil without any.
function ns.RestedText(one)
	if one.full then
		return "Fully rested, " .. math.floor(one.rested * 100 + 0.5) .. "%"
	end
	return one.rested >= 0.005 and (one.about and "Rested ~" or "Rested ") .. math.floor(one.rested * 100 + 0.5) .. "%" or nil
end

-- "shown", "unrecorded" or "private". What is shown can still be empty.
function ns.State(entry, part)
	return entry.parts[part] and "shown" or entry.unrecorded[part] and "unrecorded" or "private"
end

-- Entries come sorted, so a group is a run with one person and account.
function ns.Groups(entries)
	local groups = {}
	for _, entry in ipairs(entries) do
		local group = groups[#groups]
		if not group or group.person ~= entry.person or group.mine ~= entry.mine or group.account ~= entry.account then
			group = { person = entry.person, mine = entry.mine, account = entry.account, entries = {} }
			groups[#groups + 1] = group
		end
		group.entries[#group.entries + 1] = entry
		if entry.gold then
			group.gold = (group.gold or 0) + entry.gold
		else
			group.partial = true
		end
	end
	return groups
end

-- One entry per person: the owner first, with all of their own accounts, then every
-- friend. A friend's accounts are only told apart when that friend shows their names,
-- and nobody is taken for the same person because of what they share.
function ns.People(entries)
	local people = {}
	for _, group in ipairs(ns.Groups(entries)) do
		local person = people[#people]
		if not person or person.person ~= group.person or person.mine ~= group.mine then
			person = { person = group.person, mine = group.mine, groups = {}, entries = {} }
			people[#people + 1] = person
		end
		person.groups[#person.groups + 1] = group
		for _, entry in ipairs(group.entries) do
			person.entries[#person.entries + 1] = entry
		end
		person.partial = person.partial or group.partial
		if group.gold then
			person.gold = (person.gold or 0) + group.gold
		end
	end
	return people
end

function ns.GroupName(group)
	if group.mine then
		return group.account or "My characters"
	end
	return group.account and (group.person .. ": " .. group.account) or group.person
end

function ns.ItemName(source, stack)
	local item = source.items[stack.id]
	return stack.name or (item and item.name) or ("Item " .. stack.id)
end

-- Calls visit(stack, place) for everything in one part of a character.
function ns.EachStack(entry, part, visit)
	local found = entry.parts[part]
	if not found then
		return
	end
	if part == "gear" then
		for _, slot in ipairs(ns.SLOTS) do
			if found.data[slot[1]] then
				visit(found.data[slot[1]], slot[2])
			end
		end
	elseif part == "mail" then
		for _, message in ipairs(found.data.messages or {}) do
			for _, stack in ipairs(message.items or {}) do
				visit(stack, message)
			end
		end
	else
		local ids = {}
		for id in pairs(found.data) do
			ids[#ids + 1] = id
		end
		table.sort(ids)
		for _, id in ipairs(ids) do
			local bag = found.data[id]
			for slot = 1, bag.size do
				if bag.slots[slot] then
					visit(bag.slots[slot], id)
				end
			end
		end
	end
end

-- Anyone can learn these next to their two primary professions. The names are for
-- friends' characters, which come without ids.
local SECONDARY = { [185] = true, [129] = true, [356] = true, Cooking = true, ["First Aid"] = true, Fishing = true }

-- Sorts primary professions before secondary ones. Each needs an id and a name.
function ns.ProfessionBefore(a, b)
	local late, later = SECONDARY[a.id] or SECONDARY[a.name] or false, SECONDARY[b.id] or SECONDARY[b.name] or false
	if late ~= later then
		return later
	end
	return a.name < b.name
end

-- Professions with their recipes. The skill list and the profession window can
-- use different ids for one profession, so they are matched by name as well.
function ns.Professions(entry)
	local list, byName = {}, {}
	for id, profession in pairs(entry.parts.professions and entry.parts.professions.data or {}) do
		local row = { id = id, name = profession.name or "?", icon = profession.icon, rank = profession.rank, maxRank = profession.maxRank, recipes = {} }
		list[#list + 1] = row
		byName[row.name] = row
	end
	local recipes = entry.parts.recipes
	for id, known in pairs(recipes and recipes.data or {}) do
		if not known.unlearned then
			local name = known.name or "?"
			local row = byName[name]
			if not row then
				row = { id = id, name = name, recipes = {} }
				list[#list + 1] = row
				byName[name] = row
			end
			for recipeID in pairs(known.known) do
				local recipe = recipes.source.recipes[recipeID]
				if recipe then
					row.recipes[#row.recipes + 1] = recipe
				end
			end
			table.sort(row.recipes, function(a, b) return a.name < b.name end)
		end
	end
	table.sort(list, ns.ProfessionBefore)
	return list
end

local function Words(text)
	local words = {}
	for word in (text or ""):lower():gmatch("%S+") do
		words[#words + 1] = word
	end
	return words
end

local function Matches(words, text)
	text = text:lower()
	for _, word in ipairs(words) do
		if not text:find(word, 1, true) then
			return false
		end
	end
	return true
end

function ns.InFilter(entry, filter)
	return (filter.person == nil or (filter.person == entry.person and filter.mine == entry.mine))
		and (filter.account == nil or filter.account == entry.account)
		and (filter.character == nil or filter.character == entry.key)
end

local PLACES = { gear = "Wearing", bags = "Bags", bank = "Bank", mail = "Mail" }

-- filter: person, account (needs person), character (an entry's key) and kind
-- ("gear", "bags", "bank", "mail", "items", "recipes", "progress", "legacy", "talents", "reputation", "characters" or nil).
-- Friends' items have no real item ids, so results are grouped by name.
function ns.Search(text, filter)
	local words, kind = Words(text), filter.kind
	local characters, items, recipes, progress, legacy, talents, reputation, quests = {}, {}, {}, {}, {}, {}, {}, {}
	local itemsByName, recipesByName, legacyByName, talentsByName, reputationByName, questsById = {}, {}, {}, {}, {}, {}

	local function add(list, byName, name, entry, source, stack, recipe)
		local row = byName[name]
		if not row then
			row = { name = name, total = 0, owners = {} }
			byName[name] = row
			list[#list + 1] = row
		end
		-- Your own copy has a real link, so its tooltip is the better one.
		if not row.source or (not row.source.mine and source.mine) then
			row.source, row.stack, row.recipe = source, stack, recipe
		end
		local owner = row.owners[#row.owners]
		if not owner or owner.entry ~= entry then
			owner = { entry = entry, places = {} }
			row.owners[#row.owners + 1] = owner
		end
		return row, owner
	end

	for _, entry in ipairs(ns.Entries()) do
		if ns.InFilter(entry, filter) then
			if kind == nil or kind == "characters" then
				local char = entry.char
				local known = {}
				for _, profession in ipairs(ns.Professions(entry)) do
					known[#known + 1] = profession.name
				end
				local about = { ns.FullName(char), char.class or "", char.race or "", char.guild or "", entry.person, entry.account or "", table.concat(known, " ") }
				if Matches(words, table.concat(about, " ")) then
					characters[#characters + 1] = { entry = entry, professions = known }
				end
			end
			for part, place in pairs(PLACES) do
				if kind == nil or kind == "items" or kind == part then
					ns.EachStack(entry, part, function(stack)
						local source = entry.parts[part].source
						local name = ns.ItemName(source, stack)
						if Matches(words, name) then
							local row, owner = add(items, itemsByName, name, entry, source, stack)
							row.total = row.total + stack.count
							owner.places[place] = (owner.places[place] or 0) + stack.count
						end
					end)
				end
			end
			if kind == nil or kind == "recipes" then
				for _, profession in ipairs(ns.Professions(entry)) do
					for _, recipe in ipairs(profession.recipes) do
						if Matches(words, recipe.name .. " " .. profession.name) then
							local row = add(recipes, recipesByName, recipe.name .. "\n" .. profession.name, entry, entry.parts.recipes.source,
								recipe.itemID and { id = recipe.itemID, count = 1 }, recipe)
							row.name, row.profession = recipe.name, profession.name
						end
					end
				end
			end
			if kind == nil or kind == "talents" then
				for _, tree in ipairs(entry.parts.talents and entry.parts.talents.data or {}) do
					for _, talent in ipairs(tree.talents) do
						if Matches(words, talent.name .. " " .. tree.name .. " " .. (talent.about or "")) then
							-- Someone with two sets counts once, with the one in use.
							local row, owner = add(talents, talentsByName, talent.name .. "\n" .. tree.name, entry, talent)
							row.name, row.group = talent.name, tree.name
							if tree.active or not owner.rank then
								owner.rank = talent.rank .. "/" .. talent.max .. (tree.active and "" or " in the other set")
							end
						end
					end
				end
			end
			if kind == nil or kind == "reputation" then
				for _, one in ipairs(entry.parts.reputation and entry.parts.reputation.data or {}) do
					if Matches(words, one.name .. " " .. one.group .. " " .. one.label) then
						local row, owner = add(reputation, reputationByName, one.name, entry, one)
						row.name, row.group, owner.standing = one.name, one.group, one
					end
				end
			end
			if kind == nil or kind == "quests" then
				local log, past = entry.parts.quests, entry.parts.pastquests
				local function find(id, name, place, state)
					if Matches(words, name .. " " .. (place or "")) then
						local row, owner = add(quests, questsById, id, entry, entry)
						row.id, row.name, row.group, owner.state = id, name, place, state
					end
				end
				for _, quest in ipairs(log and log.data or {}) do
					find(quest.id, quest.name, quest.group, quest.state)
				end
				for _, id in ipairs(past and past.data.ids or {}) do
					local name, _, place = ns.Quest(id)
					name = name or past.data.names and past.data.names[id]
					if name then
						find(id, name, place, "done")
					end
				end
			end
			if kind == nil or kind == "legacy" then
				local function find(what, about, group, rank)
					if Matches(words, about.name .. " " .. group .. " " .. (about.about or "")) then
						local row, owner = add(legacy, legacyByName, what .. "\n" .. about.name .. "\n" .. group, entry, about)
						row.name, row.group, row.what, owner.rank = about.name, group, what, rank
					end
				end
				for _, tree in ipairs(entry.parts.legacy and entry.parts.legacy.data or {}) do
					for _, talent in ipairs(tree.talents) do
						find("talent", talent, tree.name, talent.rank .. "/" .. talent.max)
					end
				end
				-- What another character finished isn't this one's.
				for _, done in ipairs(entry.parts.challenges and entry.parts.challenges.data.done or {}) do
					local about = done.mine and ns.Challenge(done)
					if about then
						find("challenge", about, about.category or "")
					end
				end
			end
		end
	end
	if kind == nil or kind == "progress" then
		progress = ns.Progress(ns.Entries(), function(entry, row)
			return ns.InFilter(entry, filter) and Matches(words, row.name .. " " .. (row.key or ""))
		end)
	end
	local function byName(a, b)
		if a.name ~= b.name then
			return a.name < b.name
		end
		return (a.profession or "") < (b.profession or "")
	end
	table.sort(items, byName)
	table.sort(recipes, byName)
	table.sort(legacy, byName)
	table.sort(talents, byName)
	table.sort(reputation, byName)
	table.sort(quests, function(a, b)
		if a.name ~= b.name then
			return a.name < b.name
		end
		return a.id < b.id
	end)
	for _, row in ipairs(reputation) do
		table.sort(row.owners, function(a, b)
			if a.standing.standing ~= b.standing.standing then
				return a.standing.standing > b.standing.standing
			end
			return a.standing.value > b.standing.value
		end)
	end
	return { characters = characters, items = items, recipes = recipes, progress = progress, legacy = legacy, talents = talents, reputation = reputation, quests = quests }
end

local GROUP_ORDER = {}
for order, group in ipairs(ns.PROGRESS_GROUPS) do
	GROUP_ORDER[group[1]] = order
end
local STATES = { ready = 1, missing = 2, started = 3, none = 4 }

-- Everything someone has progress with, in order, each with everyone it was recorded
-- for: whoever is ready first, and then whoever is furthest.
function ns.Progress(entries, wanted)
	local list, byName = {}, {}
	for _, entry in ipairs(entries) do
		for _, row in ipairs(entry.parts.progress and entry.parts.progress.data or {}) do
			if not wanted or wanted(entry, row) then
				local id = (row.group or "") .. "/" .. row.name
				local found = byName[id]
				if not found then
					found = { name = row.name, key = row.key, group = row.group, one = row.one, icon = row.icon, owners = {}, ready = 0, begun = 0 }
					byName[id] = found
					list[#list + 1] = found
				end
				found.icon = found.icon or row.icon
				found.owners[#found.owners + 1] = { entry = entry, row = row, at = #found.owners }
				found.ready = found.ready + (row.state == "ready" and 1 or 0)
				found.begun = found.begun + (row.state ~= "none" and 1 or 0)
			end
		end
	end
	for _, found in ipairs(list) do
		table.sort(found.owners, function(a, b)
			local one, other = STATES[a.row.state] or 4, STATES[b.row.state] or 4
			if one ~= other then
				return one < other
			elseif a.row.step ~= b.row.step then
				return a.row.step > b.row.step
			end
			return a.at < b.at
		end)
	end
	table.sort(list, function(a, b)
		local one, other = GROUP_ORDER[a.group] or 99, GROUP_ORDER[b.group] or 99
		if one ~= other then
			return one < other
		end
		one, other = ns.ProgressOrder(a.group, a.name), ns.ProgressOrder(b.group, b.name)
		if one ~= other then
			return one < other
		end
		return a.name < b.name
	end)
	return list
end

-- "Bags 20, Bank 5"
function ns.PlacesText(places)
	local parts = {}
	for _, place in ipairs({ "Wearing", "Bags", "Bank", "Mail" }) do
		if places[place] then
			parts[#parts + 1] = place == "Wearing" and "Wearing" or (place .. " " .. places[place])
		end
	end
	return table.concat(parts, ", ")
end
