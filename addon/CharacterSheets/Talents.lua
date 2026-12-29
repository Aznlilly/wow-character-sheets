-- The class talents of a character: three trees, and from level 40 on two sets of points
-- to switch between. The game keeps the three trees of a class as groups in one tree.
local _, ns = ...

local function Ordered(talents)
	table.sort(talents, function(a, b)
		if a.y ~= b.y then
			return a.y < b.y
		elseif a.x ~= b.x then
			return a.x < b.x
		end
		return a.id < b.id
	end)
	return talents
end

-- The places a talent leads to, for the arrows between them.
local function LeadsTo(node)
	local out = {}
	for _, edge in ipairs(node.visibleEdges or {}) do
		if edge.targetNode and edge.visualStyle ~= 0 then
			out[#out + 1] = edge.targetNode
		end
	end
	return #out > 0 and out or nil
end

-- One set as three trees, and how those look. Nil while the game hasn't loaded it.
local function Trees(config, set, active, id)
	local info = not id and C_Traits.GetConfigInfo(config)
	id = id or info and info.treeIDs and info.treeIDs[1]
	local groups = id and C_Traits.GetGroupDisplayInfoByTreeID(id) or {}
	if #groups == 0 then
		return nil
	end
	table.sort(groups, function(a, b) return a.orderIndex < b.orderIndex end)
	local trees, shapes, byGroup = {}, {}, {}
	for index, group in ipairs(groups) do
		local name = ns.Filled(group.displayName) or "Talents"
		trees[index] = { id = group.groupID, name = name, icon = ns.Clean(group.icon), set = set, active = active or nil, spent = 0, talents = {} }
		shapes[index] = { id = group.groupID, name = name, icon = ns.Clean(group.icon), spent = 0, talents = {} }
		byGroup[group.groupID] = index
	end
	local places = 0
	for _, node in ipairs(C_Traits.GetTreeNodes(id) or {}) do
		local about = C_Traits.GetNodeInfo(config, node)
		local index
		for _, group in ipairs(about and about.groupIDs or {}) do
			index = index or byGroup[group]
		end
		local talent = index and ns.Talent(config, node)
		if talent then
			places = places + 1
			if talent.rank > 0 then
				trees[index].spent = trees[index].spent + talent.rank
				table.insert(trees[index].talents, talent)
			end
			local place = ns.EmptyPlace(talent)
			place.to = LeadsTo(about)
			table.insert(shapes[index].talents, place)
		end
	end
	if places == 0 then
		return nil
	end
	for index in ipairs(groups) do
		Ordered(trees[index].talents)
		Ordered(shapes[index].talents)
	end
	return trees, shapes
end

function ns.scans.talents(char)
	local specs = C_SpecializationInfo
	if not (C_Traits and C_Traits.GetGroupDisplayInfoByTreeID and specs and specs.GetCombatConfigIDForSpecGroup) then
		return nil
	end
	local active, all, looks = ns.Clean(specs.GetActiveSpecGroup()) or 1, {}, nil
	for set = 1, math.max(GetNumSpecGroups and ns.Clean(GetNumSpecGroups()) or 1, active) do
		local config = specs.GetCombatConfigIDForSpecGroup(set)
		-- Points that were clicked but not applied yet aren't spent.
		if config and C_Traits.ConfigHasStagedChanges(config) then
			return nil
		end
		local trees, shapes
		if config then
			trees, shapes = Trees(config, set, set == active)
		end
		if not trees and set == active then
			return nil
		end
		if not trees then
			-- The set not in use can't always be read. What it was before still counts.
			trees = {}
			for _, tree in ipairs(char.talents or {}) do
				if tree.set == set then
					local kept = {}
					for key, value in pairs(tree) do
						kept[key] = value
					end
					kept.active = nil
					trees[#trees + 1] = kept
				end
			end
		end
		for _, tree in ipairs(trees) do
			all[#all + 1] = tree
		end
		looks = shapes or looks
	end
	if not ns.Believe("talents", ns.Ranks(char.talents), ns.Ranks(all)) then
		return nil
	end
	-- How the trees of a class look, kept once and never shared.
	local class = ns.Clean(select(2, UnitClass("player")))
	if class then
		ns.db.talentTrees = ns.db.talentTrees or {}
		ns.db.talentTrees[class] = looks
	end
	return ns.Store(char, "talents", all)
end

-- How the trees of every class look, for friends whose class nobody plays here. The game
-- can show any class to look at a build someone linked, and that is what is read here,
-- one class at a time and only once for each version of the game.
local CLASSES = { MAGE = 1482, DRUID = 1484, HUNTER = 1485, PALADIN = 1486, PRIEST = 1487, ROGUE = 1488, SHAMAN = 1489, WARLOCK = 1490, WARRIOR = 1491 }
local function LearnClass(class, spec)
	local id = C_ClassTalents.GetTraitTreeForSpec(spec)
	if not id then
		return
	end
	C_ClassTalents.InitializeViewLoadout(spec, 60)
	local _, shapes = Trees(Constants.TraitConsts.VIEW_TRAIT_CONFIG_ID, 1, nil, id)
	if shapes then
		ns.db.talentTrees[class] = shapes
		ns.db.talentTreesFrom[class] = select(2, GetBuildInfo())
	end
end

function ns.LearnClasses()
	local constants = Constants and Constants.TraitConsts
	if not (C_ClassTalents and C_ClassTalents.InitializeViewLoadout and C_ClassTalents.GetTraitTreeForSpec and constants and constants.VIEW_TRAIT_CONFIG_ID) then
		return
	end
	ns.db.talentTrees, ns.db.talentTreesFrom = ns.db.talentTrees or {}, ns.db.talentTreesFrom or {}
	local build, left = select(2, GetBuildInfo()), {}
	for class in pairs(CLASSES) do
		if ns.db.talentTreesFrom[class] ~= build then
			left[#left + 1] = class
		end
	end
	table.sort(left)
	local function Next()
		-- Not in a fight, and never while the game's own talent window could be showing a build.
		if InCombatLockdown() or PlayerSpellsFrame and PlayerSpellsFrame:IsShown() then
			C_Timer.After(30, Next)
			return
		end
		local class = table.remove(left)
		if class then
			local ok, problem = pcall(LearnClass, class, CLASSES[class])
			if not ok then
				ns.treesProblem = tostring(problem)
				return
			end
			C_Timer.After(1, Next)
		else
			ns.RefreshWindow()
		end
	end
	if #left > 0 then
		Next()
	end
end

-- For "Check that it's working": of how many classes the whole trees are known, and
-- whether a second set of talents could be read. Nil when there is no second set.
function ns.TalentCheck()
	local known, second = 0, nil
	for class in pairs(CLASSES) do
		known = known + (ns.db.talentTrees and ns.db.talentTrees[class] and 1 or 0)
	end
	local char = ns.Character()
	if char and GetNumSpecGroups and (ns.Clean(GetNumSpecGroups()) or 1) > 1 then
		local sets = {}
		for _, tree in ipairs(char.talents or {}) do
			sets[tree.set or 1] = true
		end
		second = sets[1] and sets[2] or false
	end
	return known, second
end

-- The game says where each talent is in small steps. Every talent gets a row, the same in
-- all trees, and a column of its tree. What is close together is in the same one.
local CLOSE, MOST_COLUMNS = 200, 6
local function Step(trees, axis)
	local step
	for _, tree in ipairs(trees) do
		local places = {}
		for index, talent in ipairs(tree.talents) do
			places[index] = talent[axis]
		end
		table.sort(places)
		for index = 2, #places do
			local gap = places[index] - places[index - 1]
			if gap >= CLOSE and (not step or gap < step) then
				step = gap
			end
		end
	end
	return step or 600
end
function ns.PlaceTalents(trees)
	local all, top = { talents = {} }, nil
	for _, tree in ipairs(trees) do
		for _, talent in ipairs(tree.talents) do
			all.talents[#all.talents + 1] = talent
			top = math.min(top or talent.y, talent.y)
		end
	end
	local across, down, rows = Step(trees, "x"), Step({ all }, "y"), 1
	for _, tree in ipairs(trees) do
		local left, at, last = nil, 0, nil
		for _, talent in ipairs(tree.talents) do
			left = math.min(left or talent.x, talent.x)
		end
		tree.places, tree.columns = {}, 1
		for _, talent in ipairs(tree.talents) do
			local place = { math.floor((talent.x - left) / across + 0.5) + 1, math.floor((talent.y - top) / down + 0.5) + 1 }
			tree.places[talent.id] = place
			tree.columns, rows = math.max(tree.columns, place[1]), math.max(rows, place[2])
		end
		if tree.columns > MOST_COLUMNS then
			-- No columns to speak of, so each row is filled from the left.
			tree.columns = 1
			for _, talent in ipairs(tree.talents) do
				local place = tree.places[talent.id]
				at, last = place[2] == last and at + 1 or 1, place[2]
				place[1] = at
				tree.columns = math.max(tree.columns, at)
			end
		end
	end
	return rows
end

-- For the window: { set, active, points = "31 / 20 / 0", trees }, the one in use first.
function ns.TalentSets(char, trees)
	local sets, bySet = {}, {}
	for _, tree in ipairs(trees or {}) do
		local set = bySet[tree.set or 1]
		if not set then
			set = { set = tree.set or 1, active = tree.active, own = {} }
			bySet[set.set], sets[#sets + 1] = set, set
		end
		table.insert(set.own, tree)
	end
	for _, set in ipairs(sets) do
		set.trees = ns.WholeTrees(set.own, ns.db.talentTrees and ns.db.talentTrees[char.classFile or ""])
		set.rows = ns.PlaceTalents(set.trees)
		local points = {}
		for index, tree in ipairs(set.trees) do
			points[index] = tree.spent
		end
		set.points = table.concat(points, " / ")
	end
	table.sort(sets, function(a, b)
		if (a.active or false) ~= (b.active or false) then
			return a.active or false
		end
		return a.set < b.set
	end)
	return sets
end
