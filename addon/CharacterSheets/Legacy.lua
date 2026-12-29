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

function ns.scans.challenges(char)
	if not (GetCategoryList and GetAchievementInfo and C_MajorFactions) then
		return nil
	end
	local known, done, order = {}, {}, 0
	local function add(category, ...)
		-- The game would also say which character finished it. That name isn't kept.
		local id, name, _, completed, _, _, _, about, _, icon, _, guild, mine = ...
		if not id or known[id] or guild or not ns.Filled(name) then
			return
		end
		order = order + 1
		known[id] = { name = name, category = category, order = order, points = Earned(id), icon = ns.Clean(icon), about = ns.Filled(about) }
		if ns.Clean(completed) then
			done[#done + 1] = { id = id, mine = ns.Clean(mine) and true or nil }
		end
		-- Of several steps, the list only has the one that is next.
		local before = GetPreviousAchievement and GetPreviousAchievement(id)
		if before then
			add(category, GetAchievementInfo(before))
		end
	end
	for _, category in ipairs(GetCategoryList() or {}) do
		local name = ns.Filled((GetCategoryInfo(category)))
		for index = 1, name and GetCategoryNumAchievements(category) or 0 do
			add(name, GetAchievementInfo(category, index))
		end
	end
	if order == 0 or not ns.Believe("challenges", char.challenges and #char.challenges.done or 0, #done) then
		return nil
	end
	ns.db.challenges = known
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

-- By category: { name, done = { { about, mine } }, left = { about } }.
function ns.Challenges(data)
	local groups, byName, finished = {}, {}, {}
	local function group(name)
		name = name or "Challenges"
		if not byName[name] then
			byName[name] = { name = name, done = {}, left = {}, order = math.huge }
			groups[#groups + 1] = byName[name]
		end
		return byName[name]
	end
	for index, row in ipairs(data.done) do
		local about = ns.Challenge(row)
		if about then
			local into = group(about.category)
			finished[row.id or 0], finished[about.name .. "\n" .. (about.category or "")] = true, true
			into.done[#into.done + 1] = { about = about, mine = row.mine }
			into.order = math.min(into.order, about.order or index)
		end
	end
	for id, about in pairs(ns.db.challenges or {}) do
		if not finished[id] and not finished[about.name .. "\n" .. about.category] then
			local into = group(about.category)
			into.left[#into.left + 1] = about
			into.order = math.min(into.order, about.order)
		end
	end
	for _, each in ipairs(groups) do
		table.sort(each.left, function(a, b) return a.order < b.order end)
	end
	table.sort(groups, function(a, b)
		if a.order ~= b.order then
			return a.order < b.order
		end
		return a.name < b.name
	end)
	return groups
end
