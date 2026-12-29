-- Legacy: where a character's Legacy points are spent, and which Legacy challenges are
-- finished. The points are spent for each character, but challenges are earned by all
-- characters of a Battle.net account together. So the two are recorded, and shared,
-- apart from each other, and the talents never say how many points there are to spend.
local _, ns = ...

local LEVELS, POINTS = 2802, 4225 -- the reward track, and the points it gives
local TREES = {
	{ 1187, "LEGACY_TREE_PROFESSIONS", "Professions" },
	{ 1188, "LEGACY_TREE_ADVENTURE", "Adventure" },
	{ 1189, "LEGACY_TREE_PROGRESSION", "Resourcefulness" },
}

local function Same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, value in pairs(a) do
		if not Same(value, b[key]) then
			return false
		end
	end
	for key in pairs(b) do
		if a[key] == nil then
			return false
		end
	end
	return true
end

function ns.Filled(text)
	text = ns.Clean(text)
	return type(text) == "string" and text ~= "" and text or nil
end

-- What a talent does at a rank, in the words of the game.
function ns.TalentText(entryID, rank)
	if not entryID or not (C_Traits and C_Traits.GetTraitDescription) then
		return nil
	end
	local ok, text = pcall(C_Traits.GetTraitDescription, entryID, math.max(rank or 1, 1))
	return ok and ns.Filled(text) or nil
end

-- One place in a tree, or nil when there is nothing to show there.
function ns.Talent(config, id)
	local node = C_Traits.GetNodeInfo(config, id)
	if not node or (node.ID or 0) == 0 then
		return nil
	end
	local rank = ns.Clean(node.ranksPurchased) or 0
	if not node.isVisible and rank == 0 then
		return nil
	end
	local entryID = node.activeEntry and node.activeEntry.entryID or node.entryIDs and node.entryIDs[1]
	local entry = entryID and C_Traits.GetEntryInfo(config, entryID)
	local about = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
	if not about then
		return nil
	end
	local spell = about.spellID and C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(about.spellID)
	local name = ns.Filled(about.overrideName) or spell and ns.Filled(spell.name)
	if not name then
		return nil
	end
	return {
		id = id, entry = entryID, name = name, icon = about.overrideIcon or spell and spell.iconID or nil, rank = rank,
		max = math.max(ns.Clean(node.maxRanks) or 1, 1), x = ns.Clean(node.posX) or 0, y = ns.Clean(node.posY) or 0,
		about = ns.Filled(about.overrideDescription) or ns.TalentText(entryID, rank),
	}
end

-- The same place in a tree nobody has points in.
function ns.EmptyPlace(talent)
	local place = {}
	for key, value in pairs(talent) do
		place[key] = value
	end
	place.rank, place.about = 0, talent.rank > 1 and ns.TalentText(talent.entry, 1) or talent.about
	return place
end

function ns.Ranks(trees)
	local ranks = 0
	for _, tree in ipairs(trees or {}) do
		for _, talent in ipairs(tree.talents) do
			ranks = ranks + talent.rank
		end
	end
	return ranks
end

local fewer = {}
-- Points and challenges stay. Less than before can mean that the game hasn't loaded
-- them yet, so it takes a second look.
function ns.Believe(section, before, now)
	if now < before and not fewer[section] then
		fewer[section] = true
		ns.Queue(section, 5)
		return false
	end
	fewer[section] = nil
	return true
end

local seen = {}
function ns.Store(char, section, value)
	if seen[section] == char.guid and Same(char[section], value) then
		return nil
	end
	seen[section], char[section] = char.guid, value
	return true
end

function ns.scans.legacy(char)
	if not (C_Traits and C_Traits.GetConfigIDByTreeID) then
		return nil
	end
	local spent, whole = {}, {}
	for _, info in ipairs(TREES) do
		local id = info[1]
		local config = C_Traits.GetConfigIDByTreeID(id)
		if config then
			-- Points that were clicked but not applied yet aren't spent.
			if C_Traits.ConfigHasStagedChanges(config) then
				return nil
			end
			local name = ns.Filled(_G[info[2]]) or info[3]
			local tree, shape = { id = id, name = name, talents = {} }, { id = id, name = name, talents = {} }
			local ranks = 0
			for _, node in ipairs(C_Traits.GetTreeNodes(id) or {}) do
				local talent = ns.Talent(config, node)
				if talent then
					if talent.rank > 0 then
						ranks = ranks + talent.rank
						tree.talents[#tree.talents + 1] = talent
					end
					shape.talents[#shape.talents + 1] = ns.EmptyPlace(talent)
				end
			end
			-- Only what is spent here. The same answer also tells how many points are left,
			-- which comes from the other characters as well.
			local currency = (C_Traits.GetTreeCurrencyInfo(config, id, false) or {})[1]
			tree.spent = currency and ns.Clean(currency.spentInTree) or ranks
			if #shape.talents > 0 then
				spent[#spent + 1], whole[#whole + 1] = tree, shape
			end
		end
	end
	if #spent == 0 or not ns.Believe("legacy", ns.Ranks(char.legacy), ns.Ranks(spent)) then
		return nil
	end
	-- How the trees look is the same for everyone, so it's kept once and never shared.
	ns.db.legacyTrees = whole
	return ns.Store(char, "legacy", spent)
end

-- ---- Challenges

local function Earned(id)
	return C_Traits and C_Traits.GetTraitCurrencyForAchievement and ns.Clean(C_Traits.GetTraitCurrencyForAchievement(POINTS, id)) or 0
end

-- What a challenge asks for, as in the game when it's opened, and how much of that this
-- character has. `most` is only there for what is counted, like a skill of 150.
local COUNTED = EVALUATION_TREE_FLAG_PROGRESS_BAR or 1
local function Needs(id, name)
	local needs, have = {}, nil
	for index = 1, GetAchievementNumCriteria and ns.Clean(GetAchievementNumCriteria(id)) or 0 do
		-- The game would also say which character did it. That name isn't kept.
		local text, kind, completed, quantity, most, _, flags, asset = GetAchievementCriteriaInfo(id, index)
		text, quantity, most = ns.Filled(text), ns.Clean(quantity) or 0, ns.Clean(most) or 0
		if not text and ns.Clean(kind) == (CRITERIA_TYPE_ACHIEVEMENT or 8) and asset then
			text = ns.Filled((select(2, GetAchievementInfo(asset))))
		end
		local counted = most > 0 and bit.band(ns.Clean(flags) or 0, COUNTED) == COUNTED
		needs[index] = { name = text or name, most = counted and most or nil }
		local part = ns.Clean(completed) and (counted and most or 1) or counted and math.min(quantity, most) or 0
		if part > 0 then
			have = have or {}
			have[index] = part
		end
	end
	return needs[1] and needs or nil, have
end

-- Days since 1970, like the gold history has them, from the parts the game gives.
local function DayDone(month, day, year)
	month, day, year = ns.Clean(month), ns.Clean(day), ns.Clean(year)
	if not (month and day and year) or month < 1 or day < 1 then
		return nil
	end
	year = year < 100 and year + 2000 or year
	-- Counted from March, so a leap day is the last of its year.
	if month < 3 then
		year, month = year - 1, month + 12
	end
	return 365 * year + math.floor(year / 4) - math.floor(year / 100) + math.floor(year / 400) + math.floor((153 * (month - 3) + 2) / 5) + day - 719469
end

-- The heading a group of challenges is under in the game, or nil when it is one itself.
local function Above(category)
	local name, parent = GetCategoryInfo(category)
	local above
	for _ = 1, 5 do
		if not parent or parent <= 0 then
			break
		end
		local next, further = GetCategoryInfo(parent)
		above, parent = ns.Filled(next) or above, further
	end
	return ns.Filled(name), above
end

function ns.scans.challenges(char)
	if not (GetCategoryList and GetAchievementInfo and C_MajorFactions) then
		return nil
	end
	local known, done, steps, order = {}, {}, {}, 0
	local function add(category, group, ...)
		-- The game would also say which character finished it. That name isn't kept.
		local id, name, _, completed, month, day, year, about, _, icon, _, guild, mine = ...
		if not id or known[id] or guild or not ns.Filled(name) then
			return
		end
		order = order + 1
		local needs, have = Needs(id, name)
		known[id] = { name = name, category = category, group = group, order = order, points = Earned(id), icon = ns.Clean(icon), about = ns.Filled(about), needs = needs }
		local own = ns.Clean(completed) and ns.Clean(mine) and true or nil
		if ns.Clean(completed) then
			-- When another character finished it is nobody's business either.
			done[#done + 1] = { id = id, mine = own, day = own and DayDone(month, day, year) }
		end
		if have and not own then
			steps[id] = have
		end
		-- Of several steps, the list only has the one that is next.
		local before = GetPreviousAchievement and GetPreviousAchievement(id)
		if before then
			add(category, group, GetAchievementInfo(before))
		end
	end
	for _, category in ipairs(GetCategoryList() or {}) do
		local name, above = Above(category)
		for index = 1, name and GetCategoryNumAchievements(category) or 0 do
			add(name, above, GetAchievementInfo(category, index))
		end
	end
	if order == 0 or not ns.Believe("challenges", char.challenges and #char.challenges.done or 0, #done) then
		return nil
	end
	-- How far the unfinished ones are is only for the owner. It isn't part of what is
	-- shared, so it's kept apart from that.
	ns.db.challenges, char.challengeSteps = known, next(steps) and steps or nil
	local all = C_Traits and C_Traits.GetMaxAvailableTraitCurrency and ns.Clean(C_Traits.GetMaxAvailableTraitCurrency(POINTS, false))
	return ns.Store(char, "challenges", { points = ns.Clean(C_MajorFactions.GetCurrentRenownLevel(LEVELS)) or 0, most = all, done = done })
end

-- ---- For the window

-- Every tree with all of its talents in reading order, also those without points. A
-- friend only sends the ones with points, and this game knows how the trees look.
function ns.WholeTrees(trees, shapes)
	local out, byID = {}, {}
	for _, tree in ipairs(trees or {}) do
		byID[tree.id] = tree
	end
	local function add(shape, tree)
		local whole, taken = { name = shape.name, icon = shape.icon, spent = tree and tree.spent or 0, talents = {}, links = {} }, {}
		for _, talent in ipairs(tree and tree.talents or {}) do
			taken[talent.id], whole.talents[#whole.talents + 1] = true, talent
		end
		for _, talent in ipairs(shape.talents) do
			for _, target in ipairs(talent.to or {}) do
				whole.links[#whole.links + 1] = { talent.id, target }
			end
			if not taken[talent.id] and (talent.rank == 0 or shape ~= tree) then
				whole.talents[#whole.talents + 1] = talent
			end
		end
		table.sort(whole.talents, function(a, b)
			if a.y ~= b.y then
				return a.y < b.y
			elseif a.x ~= b.x then
				return a.x < b.x
			end
			return a.id < b.id
		end)
		out[#out + 1] = whole
	end
	for _, shape in ipairs(shapes or {}) do
		add(shape, byID[shape.id])
		byID[shape.id] = nil
	end
	for _, tree in ipairs(trees or {}) do
		if byID[tree.id] then
			add(tree, tree)
		end
	end
	return out
end

function ns.LegacyTrees(trees)
	return ns.WholeTrees(trees, ns.db.legacyTrees)
end

-- What is known about a finished challenge. A sheet brings its own words, and of what
-- friends send in the game this game knows the rest.
function ns.Challenge(row)
	return row.name and row or ns.db.challenges and ns.db.challenges[row.id] or nil
end

-- For the steps alone. Nothing friends get is new then, so this doesn't count as an update.
function ns.scans.challengeSteps(char)
	ns.scans.challenges(char)
end

-- What a challenge asks for, and how much of that is there: { name, most, have, done }. For
-- others `have` is nil until all of it is finished.
function ns.ChallengeSteps(row, own)
	local steps, all = {}, row.mine and row.done
	for index, need in ipairs(row.about.needs or {}) do
		local most = need.most or 1
		local have = all and most or own and (own[row.id] and own[row.id][index] or 0) or nil
		steps[index] = { name = need.name, most = need.most, have = have, done = have ~= nil and have >= most }
	end
	return steps
end

-- In the groups of the game: { name, rows, subs = { { name, rows } }, mine, others, total }.
-- A row is { id, about, done, mine, day }, with the finished ones first.
function ns.Challenges(data)
	local groups, byName, finished, above, here, last = {}, {}, {}, {}, {}, math.huge
	for _, about in pairs(ns.db.challenges or {}) do
		above[about.category] = about.group
		here[about.name .. "\n" .. about.category] = about
	end
	local function new(list, names, name)
		if not names[name] then
			names[name] = { name = name, rows = {}, subs = {}, names = {}, mine = 0, others = 0, total = 0, order = last }
			list[#list + 1] = names[name]
		end
		return names[name]
	end
	local function add(row, order)
		local category = row.about.category or "Challenges"
		-- Sheets from before 19 don't say what is above a group, but this game may know.
		local top = row.about.group or above[category]
		local into = new(groups, byName, top or category)
		local both = { into, top and top ~= category and new(into.subs, into.names, category) or nil }
		for _, group in ipairs(both) do
			group.order, group.total = math.min(group.order, order), group.total + 1
			group.mine, group.others = group.mine + (row.mine and 1 or 0), group.others + (row.done and not row.mine and 1 or 0)
		end
		row.order = order
		table.insert(both[#both].rows, row)
	end
	for index, done in ipairs(data.done) do
		local about = ns.Challenge(done)
		-- One from a sheet has no number of the game's, but this game may know the name.
		about = about and here[about.name .. "\n" .. (about.category or "")] or about
		if about then
			finished[done.id or 0], finished[about.name .. "\n" .. (about.category or "")] = true, true
			add({ id = done.id, about = about, done = true, mine = done.mine, day = done.day }, about.order or index)
		end
	end
	for id, about in pairs(ns.db.challenges or {}) do
		if not finished[id] and not finished[about.name .. "\n" .. about.category] then
			add({ id = id, about = about }, about.order)
		end
	end
	local function sort(list)
		table.sort(list, function(a, b)
			if a.order ~= b.order then
				return a.order < b.order
			end
			return a.name < b.name
		end)
		for _, group in ipairs(list) do
			table.sort(group.rows, function(a, b)
				local one, other = a.mine and 1 or a.done and 2 or 3, b.mine and 1 or b.done and 2 or 3
				if one ~= other then
					return one < other
				elseif a.order ~= b.order then
					return a.order < b.order
				end
				return a.about.name < b.about.name
			end)
			sort(group.subs)
		end
	end
	sort(groups)
	return groups
end
