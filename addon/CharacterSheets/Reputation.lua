-- What every faction thinks of a character. Anything the game counts for a whole account is
-- left out, because it would tell about characters that aren't shared.
local _, ns = ...

local EXALTED, FRIENDS = 8, 5
local known = {} -- in this session: faction -> its place in the list, also in a folded group
local unfolded = {} -- characters whose folded groups were looked into

local function ForAccount(id, data)
	return ns.Clean(data.isAccountWide) ~= false and data.isAccountWide ~= nil
		or C_Reputation.IsAccountWideReputation and ns.Clean(C_Reputation.IsAccountWideReputation(id)) ~= false
		or C_Reputation.IsMajorFaction and ns.Clean(C_Reputation.IsMajorFaction(id)) ~= false
end

local function Label(standing)
	local key = "FACTION_STANDING_LABEL" .. standing
	return ns.Filled(GetText and GetText(key, UnitSex("player"))) or ns.Filled(_G[key]) or tostring(standing)
end

local function Row(data, group)
	local id = ns.Clean(data.factionID) or 0
	local name = ns.Filled(data.name)
	if id <= 0 or not name or data.isHeader and not data.isHeaderWithRep or ForAccount(id, data) then
		return nil
	end
	local standing = ns.Clean(data.reaction) or 4
	local from, to, now = ns.Clean(data.currentReactionThreshold) or 0, ns.Clean(data.nextReactionThreshold) or 0, ns.Clean(data.currentStanding) or 0
	local label, last = nil, standing == EXALTED
	-- Some people have their own words instead.
	local friend = C_GossipInfo and C_GossipInfo.GetFriendshipReputation and C_GossipInfo.GetFriendshipReputation(id)
	if friend and (ns.Clean(friend.friendshipFactionID) or 0) > 0 then
		standing, label, last = FRIENDS, ns.Filled(friend.reaction), friend.nextThreshold == nil
		from, to, now = ns.Clean(friend.reactionThreshold) or 0, ns.Clean(friend.nextThreshold) or 0, ns.Clean(friend.standing) or 0
	end
	local most = last and 0 or math.max(to - from, 0)
	return { id = id, name = name, group = group, standing = standing, label = label or Label(standing), value = most > 0 and math.max(now - from, 0) or 0, most = most }
end

-- The list only has what isn't folded. So look into folded groups once, and leave them
-- the way they were. Later, what is in them is asked for by its number.
local function Unfold()
	local folded = {}
	local index = 1
	while index <= C_Reputation.GetNumFactions() and index < 500 do
		local data = C_Reputation.GetFactionDataByIndex(index)
		if data and data.isHeader and data.isCollapsed then
			folded[data.name] = true
			C_Reputation.ExpandFactionHeader(index)
		end
		index = index + 1
	end
	return folded
end

local function Fold(folded)
	for index = C_Reputation.GetNumFactions(), 1, -1 do
		local data = C_Reputation.GetFactionDataByIndex(index)
		if data and data.isHeader and not data.isCollapsed and folded[data.name] then
			C_Reputation.CollapseFactionHeader(index)
		end
	end
end

function ns.scans.reputation(char)
	if not (C_Reputation and C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex) then
		return nil
	end
	-- Not under the player's hands.
	local folded
	if unfolded[char.guid] == nil and not (ReputationFrame and ReputationFrame:IsVisible()) then
		unfolded[char.guid], known = true, {}
		folded = Unfold()
	end
	local rows, there, top, sub = {}, {}, nil, nil
	for index = 1, C_Reputation.GetNumFactions() do
		local data = C_Reputation.GetFactionDataByIndex(index)
		if data then
			-- Groups can have groups in them. Only what is in one of those is a child without being a header.
			if data.isHeader and not data.isChild then
				top, sub = ns.Filled(data.name), nil
			elseif data.isHeader then
				sub = ns.Filled(data.name)
			elseif not data.isChild then
				sub = nil
			end
			local row = Row(data, sub or top or "")
			if row then
				rows[#rows + 1], there[row.id] = row, true
			end
		end
	end
	if folded and next(folded) then
		Fold(folded)
	end
	if folded then
		for index, row in ipairs(rows) do
			known[row.id] = { group = row.group, at = index }
		end
	end
	for id, place in pairs(known) do
		local data = not there[id] and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(id)
		local row = data and Row(data, place.group)
		if row then
			rows[#rows + 1] = row
		end
	end
	for index, row in ipairs(rows) do
		row.at = known[row.id] and known[row.id].at or 1000 + index
	end
	table.sort(rows, function(a, b) return a.at < b.at end)
	for _, row in ipairs(rows) do
		row.at = nil
	end
	if #rows == 0 or not ns.Believe("reputation", #(char.reputation or {}), #rows) then
		return nil
	end
	return ns.Store(char, "reputation", rows)
end
