-- Progress: how far a character is with raids, keys, class quests, dungeon quests and
-- things that are unlocked once. What there is to follow is in ProgressData.lua.
local _, ns = ...

local STANDINGS = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

-- This character only. The game can also answer for the whole account, and that would
-- tell friends about characters they don't know of.
local function Done(id)
	return ns.Clean(C_QuestLog.IsQuestFlaggedCompleted(id)) == true
end
local function Active(id)
	return ns.Clean(C_QuestLog.IsOnQuest(id)) == true
end
local function Any(ids, test)
	for _, id in ipairs(type(ids) == "table" and ids or { ids }) do
		if test(id) then
			return true
		end
	end
	return false
end

-- What a row consists of: quests or bosses, done, in the quest log ("active"), or neither.
local function Part(id, name, state)
	return { id = id, name = name or ns.QUESTS[id] or ("Quest " .. id), state = state or nil }
end
local function StateOf(id)
	return Done(id) and "done" or Active(id) and "active" or nil
end

-- How many quests are done, out of how many, the next one, and all of them.
local function Quests(thing, faction)
	local all, quests = thing.quests, {}
	all = all and (all[faction] or all[1] and all) or {}
	for place, quest in ipairs(all) do
		for _, each in ipairs(type(quest[1]) == "table" and quest or { quest }) do
			quests[#quests + 1] = { quest = each, place = place }
		end
	end
	local last, done, following = 0, 0, nil
	for _, step in ipairs(quests) do
		step.done = Done(step.quest[1])
		last = step.done and step.place or last
	end
	if thing.any then
		return last > 0 and 1 or 0, 1, quests[1].quest
	end
	local parts = {}
	for index, step in ipairs(quests) do
		-- Nobody gets a later quest without the ones before it.
		local over = step.done or step.place < last
		parts[index] = Part(step.quest[1], step.quest[2], over and "done" or StateOf(step.quest[1]))
		if over then
			done = done + 1
		elseif not following or Active(step.quest[1]) and not following.active then
			following = { step.quest[1], step.quest[2], active = Active(step.quest[1]) }
		end
	end
	return done, #quests, following, parts
end

-- Every item in the bags, worn, on the keyring, and in the bank as it was last seen.
-- The game knows more about the bank than that in some versions, so it is asked too.
local function Carried(char)
	local here, bank = {}, {}
	local function count(bags, into)
		for _, bag in pairs(bags or {}) do
			for _, stack in pairs(bag.slots) do
				into[stack.id] = true
			end
		end
	end
	count(char.bags, here)
	count(char.bank, bank)
	for _, stack in pairs(char.gear or {}) do
		here[stack.id] = true
	end
	local ring = Enum.BagIndex.Keyring or KEYRING_CONTAINER
	for slot = 1, ring and C_Container.GetContainerNumSlots(ring) or 0 do
		local info = C_Container.GetContainerItemInfo(ring, slot)
		if info and info.itemID then
			here[info.itemID] = true
		end
	end
	local function ask(id, withBank)
		return (ns.Clean(C_Item.GetItemCount(id, withBank)) or 0) > 0
	end
	-- "here", "bank" or nil.
	return function(id)
		if here[id] or ask(id) then
			return "here"
		end
		return (bank[id] or ask(id, true)) and "bank" or nil
	end
end

local function Look(thing, faction, find)
	local done, steps, following, parts = Quests(thing, faction)
	local row = {
		name = thing.name, key = thing.key, group = thing.group, one = thing.one,
		state = "none", step = done, steps = thing.any and 0 or steps, parts = steps > 1 and parts or nil,
	}
	local where
	for _, id in ipairs(thing.items or {}) do
		local found = find(id)
		where = where ~= "here" and found or where
		ns.RememberItem(id)
		row.icon = row.icon or ns.db.items[id].icon
	end
	local complete = steps > 0 and done == steps
	if where or complete and (not thing.items or thing.used) then
		row.state, row.step, row.bank = "ready", row.steps, where == "bank" or nil
		return row
	elseif complete then
		row.state = "missing"
		row.note = "The quests are done, but the key wasn't found"
		return row
	end
	local notes, have, all = {}, 0, 0
	if thing.need and done == 0 then
		for index = 2, #thing.need do
			all, have = all + 1, have + (find(thing.need[index]) and 1 or 0)
		end
		if all > 1 then
			notes[1] = ("%s: %d of %d"):format(thing.need[1], have, all)
		elseif have > 0 then
			notes[1] = "Has the " .. thing.need[1]
		end
	end
	if done > 0 or have > 0 or following and following.active then
		row.state = "started"
	end
	if thing.faction then
		local id, name, needed = unpack(thing.faction)
		local data = C_Reputation.GetFactionDataByID(id)
		local standing = data and ns.Clean(data.reaction)
		if standing and standing < needed then
			notes[#notes + 1] = ("%s: %s, needs %s"):format(name, STANDINGS[standing] or "?", STANDINGS[needed])
		end
	end
	if following and (row.state == "started" and all == 0 or #notes == 0) then
		table.insert(notes, 1, (following.active and "On “%s”" or row.state == "started" and "Next is “%s”" or "Starts with “%s”"):format(following[2]))
	elseif #notes == 0 then
		notes[1] = thing.from
	end
	row.note = table.concat(notes, ". ")
	return row
end

-- How many quests of a list are done.
local function Count(done, steps, lists, list)
	list.parts, list.skipped = list.parts or {}, list.skipped or {}
	for _, ids in ipairs(lists or {}) do
		-- Of several versions of one quest, the one that this character has or had.
		local part
		for _, id in ipairs(type(ids) == "table" and ids or { ids }) do
			local state = StateOf(id)
			if not part or state == "done" or state and not part.state then
				part = Part(id, nil, state)
			end
		end
		-- What can't be done any more doesn't count.
		local later = not part.state and ns.BREADCRUMBS[part.id]
		if later and StateOf(later) then
			part.state = "skipped"
			list.skipped[#list.skipped + 1] = part
		else
			steps = steps + 1
			list.parts[#list.parts + 1] = part
		end
		done = done + (part.state == "done" and 1 or 0)
		list.active = list.active or part.state == "active"
	end
	return done, steps
end
local function State(done, steps, active)
	return done >= steps and steps > 0 and "ready" or (done > 0 or active) and "started" or "none"
end

local function Raids(char, rows)
	local kept = char.raids or {}
	for _, raid in ipairs(ns.RAIDS) do
		kept[raid[1]] = kept[raid[1]] or { bosses = {}, total = raid[2] }
	end
	local names = {}
	for name in pairs(kept) do
		names[name:lower():gsub("^the ", "")] = name
	end
	local now = GetServerTime()
	for index = 1, GetNumSavedInstances and ns.Clean(GetNumSavedInstances()) or 0 do
		local name, _, reset, _, locked, _, _, isRaid, _, _, total, beaten = GetSavedInstanceInfo(index)
		name, reset, total, beaten = ns.Clean(name), ns.Clean(reset), ns.Clean(total), ns.Clean(beaten)
		if name and ns.Clean(isRaid) and ns.Clean(locked) and (reset or 0) > 0 then
			name = names[name:lower():gsub("^the ", "")] or name
			local raid = kept[name] or { bosses = {}, total = 0 }
			kept[name] = raid
			raid.total = math.max(total or 0, raid.total)
			local week = 0
			for boss = 1, total or 0 do
				local who, _, dead = GetSavedInstanceEncounterInfo(index, boss)
				who = ns.Clean(who)
				if who then
					raid.names = raid.names or {}
					raid.names[boss] = who
				end
				if ns.Clean(dead) and who then
					raid.bosses[who] = true
					week = week + 1
				end
			end
			raid.week = math.max(week, beaten or 0)
			-- The seconds left are never quite the same. The moment itself is.
			if math.abs((raid.reset or 0) - (now + reset)) > 1800 then
				raid.reset = now + reset
			end
		end
	end
	local order = {}
	for name in pairs(kept) do
		order[#order + 1] = name
	end
	table.sort(order, function(a, b)
		local one, other = ns.ProgressOrder("boss", a), ns.ProgressOrder("boss", b)
		return one < other or one == other and a < b
	end)
	for _, name in ipairs(order) do
		local raid, done = kept[name], 0
		for _ in pairs(raid.bosses) do
			done = done + 1
		end
		done = math.min(math.max(done, raid.week or 0), raid.total)
		-- The game only tells the names once someone is saved to the raid.
		local parts, listed = {}, {}
		for boss = 1, raid.names and raid.total or 0 do
			local who = raid.names[boss]
			if who and not listed[who] then
				listed[who] = true
				parts[#parts + 1] = { name = who, state = raid.bosses[who] and "done" or nil }
			end
		end
		local others = {}
		for who in pairs(raid.bosses) do
			if not listed[who] then
				others[#others + 1] = { name = who, state = "done" }
			end
		end
		table.sort(others, function(a, b) return a.name < b.name end)
		for _, part in ipairs(others) do
			parts[#parts + 1] = part
		end
		local current = raid.reset and raid.reset > now and raid.week or nil
		rows[#rows + 1] = {
			name = name, key = "Bosses beaten", group = "boss", state = State(done, raid.total), step = done, steps = raid.total,
			week = current, reset = current and raid.reset or nil, parts = #parts > 0 and parts or nil,
		}
	end
	char.raids = kept
end

local function Unlocks(rows)
	local known = C_SpellBook and C_SpellBook.IsSpellKnown or IsSpellKnown
	local skill = C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID and C_SkillInfo.GetSkillLineInfoByID(762)
	local rank = skill and ns.Clean(skill.rank) or 0
	local riding = (rank >= 150 or known and ns.Clean(known(33391))) and 2 or (rank >= 75 or known and ns.Clean(known(33388))) and 1 or 0
	rows[#rows + 1] = {
		name = "Riding", key = "Apprentice at level 40, Journeyman at 60", group = "unlock", state = State(riding, 2), step = riding, steps = 2,
		note = riding == 1 and "Next is Journeyman Riding, at level 60" or riding == 0 and "Starts at level 40" or nil,
	}
	if GetNumSpecGroups then
		local both = (ns.Clean(GetNumSpecGroups()) or 1) > 1
		rows[#rows + 1] = { name = "Second specialization", key = "From a class trainer, at level 40", group = "unlock", state = both and "ready" or "none", step = 0, steps = 0 }
	end
	for _, unlock in ipairs(ns.UNLOCKS) do
		local list = {}
		local done, steps = Count(0, 0, unlock[3], list)
		if Any(unlock[3][steps], Done) then
			done = steps
			for _, part in ipairs(list.parts) do
				part.state = "done"
			end
		end
		rows[#rows + 1] = { name = unlock[1], key = unlock[2], group = "unlock", state = State(done, steps, list.active), step = done, steps = steps, parts = list.parts }
	end
end

local SIDES = {
	Human = "Alliance", Dwarf = "Alliance", NightElf = "Alliance", Gnome = "Alliance",
	Orc = "Horde", Scourge = "Horde", Tauren = "Horde", Troll = "Horde", SkyborneA = "Alliance", SkyborneH = "Horde",
}

-- The steps of a class quest for this character. Many have a way for each race, and some
-- have several to choose from: then it is the one that was begun.
local function Steps(key, race, faction)
	race = race and race:lower():find("skyborn") and "Skyborne" .. faction:sub(1, 1) or race
	local best, points, choice, own = nil, -1, {}, false
	for _, way in ipairs(ns.CLASS_STEPS[key] or {}) do
		local fits, exact = not way[1], false
		for who in (way[1] or ""):gmatch("%S+") do
			-- A race this version doesn't know gets everything of its side.
			fits = fits or who == faction or who == race or not SIDES[race] and SIDES[who] == faction
			exact = exact or who == race
		end
		if fits then
			local begun = 0
			for index = 2, #way do
				begun = begun + (StateOf(way[index]) and 1 or 0)
			end
			-- What is meant for the race goes before what is open to the whole side.
			begun = begun + (exact and 0.5 or 0)
			if begun > points then
				best, points = way, begun
			end
			if exact and not own then
				own, choice = true, {}
			end
			if exact or not own then
				choice[#choice + 1] = way
			end
		end
	end
	if not best then
		return nil
	end
	local parts, last = {}, 0
	if points < 1 then
		local names, different = {}, 0
		for index, way in ipairs(choice) do
			local id = way[#way]
			parts[index] = Part(id)
			different = different + (names[ns.QUESTS[id]] and 0 or 1)
			names[ns.QUESTS[id] or id] = true
		end
		if #choice > 1 and different == #choice then
			return parts, "One of these is enough"
		end
		parts = {}
	end
	for index = 2, #best do
		last = Done(best[index]) and index or last
	end
	for index = 2, #best do
		parts[#parts + 1] = Part(best[index], nil, index <= last and "done" or StateOf(best[index]))
	end
	return parts
end

local function ClassQuests(class, race, faction, rows)
	for _, quest in ipairs(ns.CLASS_QUESTS) do
		if quest[1] == class and (not quest[7] or quest[7] == faction) then
			local begun = Any(quest[5], Active) or Any(quest[6] or {}, Active) or Any(quest[6] or {}, Done)
			local parts, note = Steps(class .. "/" .. quest[3], race, faction)
			rows[#rows + 1] = {
				name = quest[3], key = ("Level %d: %s"):format(quest[2], quest[4]), group = "class",
				state = Any(quest[5], Done) and "ready" or begun and "started" or "none", step = 0, steps = 0,
				parts = parts and #parts > 1 and parts or nil, note = note,
			}
		end
	end
end

local function Dungeons(faction, rows)
	for _, dungeon in ipairs(ns.DUNGEONS) do
		local list = {}
		local done, steps = Count(0, 0, dungeon.all, list)
		done, steps = Count(done, steps, dungeon[faction], list)
		-- Last, because addons before 0.26.0 leave these out when a friend sends them.
		for _, part in ipairs(list.skipped) do
			list.parts[#list.parts + 1] = part
		end
		if steps > 0 then
			rows[#rows + 1] = {
				name = dungeon[1], key = "From level " .. dungeon[2], group = "dungeon", state = State(done, steps, list.active), step = done, steps = steps, parts = list.parts,
			}
		end
	end
end

-- Where something is in its group, the same for everyone. Rows of a newer version
-- come last.
local order = {}
do
	local function add(group, name)
		order.next = (order.next or 0) + 1
		order[group .. "/" .. name] = order[group .. "/" .. name] or order.next
	end
	for _, raid in ipairs(ns.RAIDS) do add("boss", raid[1]) end
	for _, thing in ipairs(ns.KEYS) do add(thing.group, thing.name) end
	for _, name in ipairs({ "Riding", "Second specialization" }) do add("unlock", name) end
	for _, unlock in ipairs(ns.UNLOCKS) do add("unlock", unlock[1]) end
	for _, quest in ipairs(ns.CLASS_QUESTS) do add("class", quest[3]) end
	for _, dungeon in ipairs(ns.DUNGEONS) do add("dungeon", dungeon[1]) end
end
function ns.ProgressOrder(group, name)
	return order[(group or "") .. "/" .. name] or 9999
end

local FIELDS = { "name", "key", "group", "state", "step", "steps", "note", "icon", "one", "bank", "week", "reset" }
local function Same(a, b)
	if not a or #a ~= #b then
		return false
	end
	for index, row in ipairs(a) do
		for _, field in ipairs(FIELDS) do
			if row[field] ~= b[index][field] then
				return false
			end
		end
		local parts, others = row.parts or {}, b[index].parts or {}
		if #parts ~= #others then
			return false
		end
		for at, part in ipairs(parts) do
			if part.id ~= others[at].id or part.name ~= others[at].name or part.state ~= others[at].state then
				return false
			end
		end
	end
	return true
end

local function Total(rows)
	local steps = 0
	for _, row in ipairs(rows or {}) do
		steps = steps + (row.step or 0) + (row.state == "ready" and 1 or 0)
	end
	return steps
end

local seen, less = nil, false
function ns.scans.progress(char)
	local faction = ns.Clean((UnitFactionGroup("player")))
	if faction ~= "Alliance" and faction ~= "Horde" then
		return nil
	end
	local rows, find = {}, Carried(char)
	Raids(char, rows)
	for _, thing in ipairs(ns.KEYS) do
		if not thing.only or thing.only == faction then
			rows[#rows + 1] = Look(thing, faction, find)
		end
	end
	Unlocks(rows)
	ClassQuests(char.classFile, char.raceFile, faction, rows)
	Dungeons(faction, rows)
	-- Quests stay done. Less than before means the game hasn't loaded them yet, or
	-- that a key is gone. Looking again tells.
	if Total(rows) < Total(char.progress) and not less then
		less = true
		ns.Queue("progress", 5)
		return nil
	end
	less = false
	-- Bags change all the time, and this hardly ever does.
	if seen == char.guid and Same(char.progress, rows) then
		return nil
	end
	seen, char.progress = char.guid, rows
	return true
end
