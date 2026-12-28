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

-- One set as three trees, and how those look. Nil while the game hasn't loaded it.
local function Trees(config, set, active)
	local info = C_Traits.GetConfigInfo(config)
	local id = info and info.treeIDs and info.treeIDs[1]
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
			table.insert(shapes[index].talents, ns.EmptyPlace(talent))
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
		for _, tree in ipairs(trees or {}) do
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
