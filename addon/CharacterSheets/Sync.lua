-- Sync: shares characters directly in the game, with friends and between the
-- owner's own WoW accounts. Both sides add the other's character first. After that
-- each addon sends what its owner chose, and then only what changes. Two accounts
-- of one owner send each other everything, once both say that is what they are.
-- Everything travels as addon whispers.
--
-- A character name is no proof of who someone is: names come free when a character is
-- deleted or renamed. So each friendship has a key, and nothing is sent or read before
-- both sides have shown that they have it. See "Getting to know each other" and Proof.lua.
--
-- Only the account that plays a character says what it has. Every part carries the
-- time it was recorded, so an older copy never replaces a newer one, whichever way it
-- came. Once a part is there, only its changed rows are sent: "D" messages name the
-- copy they build on, and the result has to match the owner's checksum. If it
-- doesn't, the whole part is sent again.
local _, ns = ...

local PREFIX = "CharacterSheets"
local PIECE = 225 -- the game allows 255 bytes, and each piece carries a header
local DENSE = 240 -- the same without base64, which makes everything a third longer
local BATCH = 6000
local MOST_PIECES, MOST_CHARACTERS, MOST_REQUESTS = 600, 60, 20
local PARTS = { "gear", "bags", "bank", "mail", "professions", "recipes", "progress", "talents", "reputation", "legacy", "challenges", "gold", "history", "experience", "quests", "pastquests" }
local IS_PART = {}
for _, part in ipairs(PARTS) do
	IS_PART[part] = true
end

-- What is only known while playing: who is online, what they already have.
local peers = {}

local function Peer(friend)
	peers[friend] = peers[friend] or { queue = {}, have = nil, incoming = nil }
	return peers[friend]
end

local receiving, drawing = false, false
local function Changed()
	ns.UpdateMinimapButton()
	if not ns.RefreshWindow then
		return
	elseif not receiving then
		ns.RefreshWindow()
	elseif not drawing then
		-- With many friends online, data comes in all the time. Draw it now and then.
		drawing = true
		C_Timer.After(0.5, function()
			drawing = false
			ns.RefreshWindow()
		end)
	end
end

local function Key(name)
	return (name:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- Every name a friend is known by, for comparing and for reaching them.
local function NamesOf(friend)
	local names = { [Key(friend.added)] = friend.added }
	for _, char in pairs(friend.characters) do
		if char.name then
			names[Key(ns.FullName(char))] = ns.FullName(char)
		end
	end
	return names
end

local function MyName()
	local char = ns.Character()
	return char and char.name and ns.FullName(char)
end

-- ---- The owner's other accounts

-- Everything is only shared when both sides chose "My other account", so taking a
-- friend for yourself by mistake shares nothing more than before.
function ns.IsOwn(friend)
	return friend.kind == "own" and friend.theirKind == "own"
end

-- The app's record of the same account, when there is one. It brings the name.
function ns.AppAccount(friend)
	for _, source in ipairs(ns.shared and ns.shared.sources or {}) do
		if source.mine then
			for guid in pairs(friend.characters) do
				if source.characters[guid] then
					return source
				end
			end
		end
	end
end

-- What this account is called, and whether that comes from the app. Nil until
-- there is a name.
function ns.MyAccountName()
	for _, source in ipairs(ns.shared and ns.shared.sources or {}) do
		if source.mine and source.account then
			for guid in pairs(source.characters) do
				if ns.db.characters[guid] then
					return source.account, true
				end
			end
		end
	end
	return ns.db.settings.accountName, false
end

function ns.OtherAccountName(friend)
	local app = ns.AppAccount(friend)
	if app and app.account then
		return app.account, true
	elseif friend.label then
		return friend.label, false
	end
	for _, char in pairs(friend.characters) do
		if char.account then
			return char.account, false
		end
	end
	return nil, false
end

-- Asks the game who is on the other side: "own", "friend" (on the owner's
-- Battle.net friends list) or nil when it can't tell. The id comes from the other
-- side, so it only counts when the game gives it the name that is whispering.
local function Recognize(friend)
	local name = Peer(friend).name
	for guid, char in pairs(friend.characters) do
		if name and char.name and Key(ns.FullName(char)) == Key(name) and not ns.db.characters[guid] then
			local app = ns.AppAccount(friend)
			if app and app.characters[guid] and Key(ns.FullName(app.characters[guid])) == Key(name) then
				return "own"
			end
			local _, _, _, _, _, known = GetPlayerInfoByGUID(guid)
			known = ns.Clean(known)
			if type(known) ~= "string" or Key(known) ~= Key(name) then
				return nil
			end
			if ns.Clean(C_AccountInfo.IsGUIDRelatedToLocalAccount(guid)) == true then
				return "own"
			end
			local account = C_BattleNet.GetAccountInfoByGUID(guid)
			local tag, _, mine = account and ns.Clean(account.battleTag), BNGetInfo()
			if tag and tag == ns.Clean(mine) then
				return "own"
			end
			return account and ns.Clean(account.isFriend) == true and "friend" or nil
		end
	end
end

-- ---- What a friend may see

-- The choice made for a friend: made here, or taken from one of the owner's
-- sheets. Nil when that sheet is gone, and then nothing is sent.
function ns.Choice(friend)
	if not friend.sheet then
		return friend.choice
	end
	for _, sheet in ipairs(ns.shared and ns.shared.sheets or {}) do
		if sheet.id == friend.sheet then
			return sheet
		end
	end
	return nil
end

-- The choice made here for one account: its own parts, true for the same as the
-- others, or false when it isn't shared. Until someone chooses, only the account
-- being played is: a friend shouldn't learn about another one by accident.
function ns.AccountChoice(choice, accountKey)
	local own = choice.own[accountKey or "?"]
	if own == nil then
		return accountKey == "me"
	end
	return own
end

local NOTHING = { own = { me = false } }
local EVERYTHING = { own = {} }
for _, part in ipairs(PARTS) do
	EVERYTHING[part] = true
end

-- The table that holds the parts shared of one character, or nil when it isn't
-- shared. In a sheet's choice, `own` goes by character.
local function Allowed(choice, guid, accountKey)
	if choice.only and not choice.only[guid] or choice.skip and choice.skip[guid] then
		return nil
	end
	if choice.id then
		return choice.own and choice.own[guid] or choice
	end
	local own = ns.AccountChoice(choice, accountKey)
	-- A character made after the choice waits to be added, unless new ones may join.
	if own and choice.seen and not choice.auto and not choice.seen[guid] then
		return nil
	end
	return own == true and choice or own or nil
end

-- The history says more than the gold there is now, so it never goes without it.
local function Has(allowed, part)
	return allowed[part] == true and (part ~= "history" or allowed.gold == true)
end

-- Marks every character there is now, of one account or all, as decided on.
function ns.MarkSeen(choice, accountKey)
	choice.seen = choice.seen or {}
	for _, entry in ipairs(ns.MyEntries()) do
		if accountKey == nil or entry.accountKey == accountKey then
			choice.seen[entry.key] = true
		end
	end
end

function ns.IsShared(friend, entry)
	local choice = ns.Choice(friend)
	return ns.IsOwn(friend) or choice ~= nil and Allowed(choice, entry.key, entry.accountKey) ~= nil
end

-- Adds one character to what a friend sees, or takes it out. Only that one: when
-- its account wasn't shared yet, the others on it stay out.
-- What someone gets: which characters, and which parts of which character.
function ns.WhatTheySee(friend)
	local choice, characters, parts = ns.Choice(friend), {}, {}
	for _, entry in ipairs(ns.MyEntries()) do
		local allowed = ns.IsOwn(friend) and EVERYTHING or choice and Allowed(choice, entry.key, entry.accountKey)
		if allowed then
			characters[entry.key] = true
			for _, part in ipairs(PARTS) do
				if Has(allowed, part) then
					parts[part] = parts[part] or {}
					parts[part][entry.key] = true
				end
			end
		end
	end
	return characters, parts
end

-- Only changes the choice. Nothing goes out before ns.Chose.
function ns.SetShared(friend, entry, on)
	local choice = friend.choice
	choice.seen = choice.seen or {}
	if on and not ns.AccountChoice(choice, entry.accountKey) then
		for _, other in ipairs(ns.MyEntries()) do
			if other.accountKey == entry.accountKey then
				choice.seen[other.key] = nil
			end
		end
		choice.own[entry.accountKey] = true
	end
	choice.seen[entry.key], choice.skip[entry.key] = true, not on or nil
end

function ns.ShareCharacter(friend, entry, on)
	ns.SetShared(friend, entry, on)
	ns.Chose(friend)
end

-- Whether the companion app should ask about this character for a sheet: others of
-- this account are in it, and it was never decided on, here or there.
local function SheetAsks(sheet, guid)
	local asked = ns.db.sheetAdds[sheet.id]
	if not sheet.only or sheet.joins or sheet.only[guid] or sheet.known and sheet.known[guid] or asked and asked[guid] ~= nil then
		return false
	end
	for other in pairs(ns.db.characters) do
		if sheet.only[other] then
			return true
		end
	end
	return false
end

-- Everyone who doesn't have the character being played, and was never told no:
-- { friend, news } where news means its whole WoW account is new to them, or
-- { sheet }, which the companion app changes after the next save.
function ns.Offers()
	local me, found = ns.Character(), {}
	if not me or not me.name then
		return found
	end
	for _, friend in ipairs(ns.db.friends) do
		local choice = friend.choice
		if friend.kind ~= "own" and not friend.sheet and not choice.skip[me.guid] and not Allowed(choice, me.guid, "me") then
			local on = ns.AccountChoice(choice, "me")
			if on or choice.ask then
				found[#found + 1] = { friend = friend, news = not on }
			end
		end
	end
	for _, sheet in ipairs(ns.shared and ns.shared.sheets or {}) do
		if SheetAsks(sheet, me.guid) then
			found[#found + 1] = { sheet = sheet }
		end
	end
	return found
end

function ns.AddToSheet(sheet, guid, on)
	ns.db.sheetAdds[sheet.id] = ns.db.sheetAdds[sheet.id] or {}
	ns.db.sheetAdds[sheet.id][guid] = on
end

-- Gives other friends the same choices as this one: who and what they see.
function ns.Copy(value)
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, inner in pairs(value) do
		out[key] = ns.Copy(inner)
	end
	return out
end

function ns.CopyChoice(from, to)
	-- Who gets anything while the owner is hidden is decided for each person.
	local whileHidden = to.choice.whileHidden
	to.choice, to.sheet = ns.Copy(from.choice), from.sheet or nil
	to.choice.whileHidden = whileHidden
	ns.Chose(to)
end

-- Battle.net's "Appear Offline". Nothing at all is sent then, answers included, because
-- any of it would tell that someone is there. The exceptions are
-- the owner's other accounts, and a friend the owner chose for it: they get the changes,
-- and their addon goes on saying "Offline". While the game can't say, such as during
-- a Battle.net outage, what it said last still counts.
local function AppearsOffline()
	if BNGetInfo and (not BNConnected or BNConnected()) then
		local hidden = ns.Clean((select(8, BNGetInfo())))
		if type(hidden) == "boolean" then
			return hidden
		end
	end
end

function ns.IsHidden()
	local hidden = AppearsOffline()
	if hidden ~= nil and ns.db then
		ns.db.appearsOffline = hidden or nil
	end
	return ns.db ~= nil and ns.db.appearsOffline == true
end

-- Both sides said that they are the owner's accounts, or did before this connection got a new
-- key. Each has to say it again then, and can only do so while they stay in touch. That says
-- nothing about what is shared: until both said it, only what any friend would get.
local function StaysInTouch(friend)
	if ns.IsOwn(friend) then
		return true
	elseif friend.kind ~= "own" or friend.theirKind or not friend.linked then
		return false
	elseif friend.wasOwn then
		return true
	end
	-- 0.31.0 to 0.33.0 didn't remember it. The app's key is only for accounts on this computer.
	local key = ns.shared and ns.shared.ownKey
	for _, held in ipairs(key and friend.keys or {}) do
		if held == key then
			return true
		end
	end
	return false
end

-- Whether someone still gets the changes then.
function ns.SharesHidden(friend)
	if StaysInTouch(friend) then
		return not friend.choice.aloneHidden
	end
	return friend.choice.whileHidden == true
end

function ns.ShareHidden(friend, on)
	if StaysInTouch(friend) then
		friend.choice.aloneHidden = not on or nil
	else
		friend.choice.whileHidden = on or nil
	end
end

-- Whether this game says anything about it. The check in the settings tells.
function ns.KnowsHidden()
	return AppearsOffline() ~= nil
end

-- Right after logging in, Battle.net may still be connecting. Better a little late than
-- telling friends about someone who wanted to stay unseen.
local arriving = 0
local function Unsure()
	return GetTime() < arriving and BNConnected ~= nil and not BNConnected() and (not BNFeaturesEnabled or BNFeaturesEnabled())
end

-- They know the character being played from before, and it isn't shared any more. They have
-- to hear that once, also if it happened while they were away. Other characters stay quiet.
local function Owes(friend)
	local me = ns.Character()
	if not me or ns.IsOwn(friend) or not (friend.keys and friend.told and friend.told[me.guid]) or Unsure() or ns.IsHidden() then
		return false
	end
	local choice = ns.Choice(friend)
	if not choice then
		return ns.shared ~= nil -- the sheet it went by was removed in the app
	end
	return Allowed(choice, me.guid, "me") == nil
end

-- Being online on a character that isn't shared would give it away, so nothing
-- at all is sent or answered then.
local function MayTalk(friend)
	-- Someone who isn't paired yet would see that it was answered.
	if Unsure() or ns.IsHidden() and not (friend.linked and ns.SharesHidden(friend)) then
		return false
	end
	local choice, me = ns.Choice(friend), ns.Character()
	if me and StaysInTouch(friend) then
		return true
	end
	return choice ~= nil and me ~= nil and Allowed(choice, me.guid, "me") ~= nil or Owes(friend)
end

local function Checksum(text)
	local sum = 5381
	for index = 1, #text do
		sum = (sum * 33 + text:byte(index)) % 4294967296
	end
	return sum
end

local function Stack(stack, slot)
	return { slot or 0, stack.id, stack.count, stack.link or "", stack.name or "" }
end

-- Lists in a fixed order, so the same content always has the same checksum.
local PACK = {}
function PACK.gear(found)
	local out = {}
	for _, slot in ipairs(ns.SLOTS) do
		if found.data[slot[1]] then
			out[#out + 1] = Stack(found.data[slot[1]], slot[1])
		end
	end
	return out
end
function PACK.bags(found)
	local ids, out = {}, {}
	for id in pairs(found.data) do
		ids[#ids + 1] = id
	end
	table.sort(ids)
	for _, id in ipairs(ids) do
		local bag = found.data[id]
		local row = { bag.size }
		for slot = 1, bag.size do
			if bag.slots[slot] then
				row[#row + 1] = Stack(bag.slots[slot], slot)
			end
		end
		out[#out + 1] = row
	end
	return out
end
PACK.bank = PACK.bags
-- Only the items: senders and subjects are other people's words.
function PACK.mail(_, entry)
	local out = {}
	ns.EachStack(entry, "mail", function(stack) out[#out + 1] = Stack(stack) end)
	return out
end
-- Between the owner's own accounts the messages stay whole.
local function PackMessages(found)
	local out = {}
	for _, message in ipairs(found.data.messages or {}) do
		local row = { message.sender or "", message.subject or "", message.money or 0 }
		for _, stack in ipairs(message.items or {}) do
			row[#row + 1] = Stack(stack)
		end
		out[#out + 1] = row
	end
	return out
end
function PACK.professions(found)
	local out = {}
	for _, profession in pairs(found.data) do
		out[#out + 1] = { profession.name or "?", profession.rank or 0, profession.maxRank or 0 }
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end
function PACK.recipes(_, entry)
	local out = {}
	for _, profession in ipairs(ns.Professions(entry)) do
		if #profession.recipes > 0 then
			local row = { profession.name }
			for _, recipe in ipairs(profession.recipes) do
				local reagents = {}
				for _, reagent in ipairs(recipe.reagents or {}) do
					reagents[#reagents + 1] = reagent.id
					reagents[#reagents + 1] = reagent.count
				end
				row[#row + 1] = { recipe.name, recipe.itemID or 0, recipe.icon or 0, reagents }
			end
			out[#out + 1] = row
		end
	end
	return out
end
-- Only what was begun: the rest isn't started, and would only cost messages. Not where
-- a key is either, because the bank is a choice of its own.
-- The quests or bosses of a row in one short text. Of a quest it has the number, as the
-- difference from the one before, and ~ when that is below. Bosses go by name.
local SIGNS = { done = "+", active = "*", skipped = "=" }
local function PackParts(parts)
	local out, last = {}, 0
	local quests = parts and parts[1] and parts[1].id ~= nil
	for index, part in ipairs(parts or {}) do
		local sign = SIGNS[part.state] or "-"
		if quests then
			local step = (part.id or 0) - last
			out[index], last = sign .. (step < 0 and "~" or "") .. math.abs(step), part.id or 0
		else
			out[index] = sign .. part.name:gsub(";", ",")
		end
	end
	return quests and "q" .. table.concat(out) or #out > 0 and "b" .. table.concat(out, ";") or ""
end

-- `short` is for addons from before the quests and bosses were sent along.
function PACK.progress(found, _, short)
	local out = {}
	for _, row in ipairs(found.data) do
		if row.state ~= "none" then
			out[#out + 1] = {
				row.name, row.key or "", row.group or "", row.state, row.step or 0, row.steps or 0, row.note or "", row.icon or 0, row.one and 1 or 0,
				row.week or 0, row.reset or 0, not short and PackParts(row.parts) or nil,
			}
		end
	end
	return out
end

-- The words for what a talent does stay out, because the other game has them too.
local function PackTrees(found, sets)
	local out = {}
	for _, tree in ipairs(found.data) do
		local row = { tree.id or 0, tree.name, tree.spent or 0 }
		if sets then
			row[4] = { tree.set or 1, tree.active and 1 or 0, tree.icon or 0 }
		end
		for _, talent in ipairs(tree.talents) do
			row[#row + 1] = { talent.id or 0, talent.entry or 0, talent.name, talent.rank, talent.max, talent.icon or 0, talent.x or 0, talent.y or 0 }
		end
		out[#out + 1] = row
	end
	return out
end

-- The other game knows every challenge by its number.
function PACK.talents(found)
	return PackTrees(found, true)
end
function PACK.legacy(found)
	return PackTrees(found)
end
function PACK.reputation(found)
	local out = {}
	for _, row in ipairs(found.data) do
		out[#out + 1] = { row.id or 0, row.name, row.group or "", row.standing or 4, row.label or "", row.value or 0, row.most or 0 }
	end
	return out
end
-- More rested XP than usual would tell about a Legacy talent, so it only goes with those.
function PACK.experience(found, _, usual)
	local one = found.data
	local rested = one.rested or 0
	return { { one.now or 0, one.most or 0, usual and math.min(rested, math.floor((one.most or 0) * ns.MOST_REST)) or rested, one.resting and 1 or 0 } }
end
function PACK.history(found)
	local out = {}
	for index, row in ipairs(found.data) do
		out[index] = { row[1], row[2] }
	end
	return out
end
local QUEST_STATES = { "active", "ready", "failed" }
function PACK.quests(found)
	local out = {}
	for _, quest in ipairs(found.data) do
		local state = 1
		for index, name in ipairs(QUEST_STATES) do
			state = quest.state == name and index or state
		end
		local row = { quest.id, quest.name, quest.level or 0, quest.group or "", state }
		for _, step in ipairs(quest.steps or {}) do
			row[#row + 1] = { step.text, step.have or 0, step.most or 0, step.done and 1 or 0 }
		end
		out[#out + 1] = row
	end
	return out
end
-- Someone can have finished thousands. So those without a day go by hundreds, { 0, which
-- hundred, the last two digits... }, and the others by day, { day, numbers... }. One more
-- then changes a single row. { 1, number, name } is for those that not everyone knows.
function PACK.pastquests(found)
	local out, names, last = {}, {}, nil
	for _, id in ipairs(found.data.ids) do
		local day = found.data.days[id]
		local head, of = day or 0, day or math.floor(id / 100)
		if not last or last.of ~= of or last[1] ~= head then
			last = { head }
			out[#out + 1] = last
			if not day then
				last[2] = of
			end
			last.of = of
		end
		last[#last + 1] = day and id or id % 100
		-- A copy of a friend's goes by the names they sent.
		local name = ns.Quest(id)
		if found.data.names then
			name = found.data.names[id]
		elseif ns.QuestIsListed(id) then
			name = nil
		end
		if name then
			names[#names + 1] = { 1, id, name }
		end
	end
	for _, row in ipairs(out) do
		row.of = nil
	end
	for _, row in ipairs(names) do
		out[#out + 1] = row
	end
	return out
end
function PACK.challenges(found)
	local out = { { 0, found.data.points or 0, found.data.most or 0 } }
	for _, done in ipairs(found.data.done) do
		if done.id then
			out[#out + 1] = { done.id, done.mine and 1 or 0, done.mine and done.day or nil }
		end
	end
	return out
end

local function Info(entry, accountNames)
	local char = entry.char
	return {
		char.name, char.surname or "", char.level or 0, char.race or "", char.class or "", char.classFile or "",
		char.faction or "", char.guild or "", char.region or "", accountNames and not entry.unnamed and entry.account or "",
	}
end

local RowsSince

-- A part as one flat list of rows. A bag or a profession becomes a row of its own,
-- which starts with false, followed by what is in it.
local function Flat(data)
	local rows = {}
	for _, row in ipairs(data) do
		if type(row) ~= "table" then
			return nil
		end
		local head = { false }
		rows[#rows + 1] = head
		for _, value in ipairs(row) do
			if type(value) == "table" then
				rows[#rows + 1] = value
			else
				head[#head + 1] = value
			end
		end
	end
	return rows
end
local function Unflat(rows)
	local data = {}
	for _, row in ipairs(rows) do
		if row[1] == false then
			data[#data + 1] = { select(2, unpack(row)) }
		elseif #data > 0 then
			local last = data[#data]
			last[#last + 1] = row
		end
	end
	return data
end

local function RowKey(row)
	local out = {}
	for index, value in ipairs(row) do
		out[index] = type(value) == "table" and "{" .. table.concat(value, ",") .. "}" or tostring(value)
	end
	return table.concat(out, "\1")
end

-- What this account sent lately: [character and part][checksum] = its rows. After
-- logging in it is empty, and parts that changed meanwhile are sent whole.
local sentRows, sentOrder = {}, {}
local function RememberRows(unit)
	local key = unit.guid .. unit.part
	sentRows[key], sentOrder[key] = sentRows[key] or {}, sentOrder[key] or {}
	if not sentRows[key][unit.sum] then
		sentRows[key][unit.sum] = unit.data
		table.insert(sentOrder[key], unit.sum)
		if #sentOrder[key] > 8 then
			sentRows[key][table.remove(sentOrder[key], 1)] = nil
		end
	end
end

-- The new rows, and for the rest where to copy them from: the first row and how many
-- follow. Nil when the whole part is hardly longer.
function RowsSince(unit, base)
	local before = base and sentRows[unit.guid .. unit.part]
	before = before and before[base]
	if not before then
		return nil
	end
	unit.since = unit.since or {}
	local known = unit.since[base]
	if known == nil then
		known = false
		local old, new = Flat(before), Flat(unit.data)
		if old and new then
			local keys, places, rows, last = {}, {}, {}, nil
			for index = #old, 1, -1 do
				keys[index] = RowKey(old[index])
				places[keys[index]] = index
			end
			for _, row in ipairs(new) do
				local key = RowKey(row)
				if last and keys[last + 1] == key then
					last = last + 1
					rows[#rows] = rows[#rows] + 1
				elseif places[key] then
					last = places[key]
					rows[#rows + 1], rows[#rows + 2] = last, 1
				else
					last = nil
					rows[#rows + 1] = row
				end
			end
			local size = #C_EncodingUtil.SerializeCBOR(rows)
			if size < unit.size * 0.8 then
				known = { rows = rows, size = size }
			end
		end
		unit.since[base] = known
	end
	if known then
		return known.rows, known.size
	end
end

-- While one change goes out to many friends, each part is only packed once.
local packed
local function Pack(entry, part, kind, make)
	local key = entry.key .. part .. kind
	local unit = packed and packed[key]
	if not unit then
		local data = make()
		local text = C_EncodingUtil.SerializeCBOR(data)
		local char = entry.parts[part] and entry.parts[part].char or entry.char
		unit = { guid = entry.key, part = part, sum = Checksum(text), size = #text, data = data, at = ns.PartTime(char, part) }
		RememberRows(unit)
		if packed then
			packed[key] = unit
		end
	end
	return unit
end

-- Everything this friend may see now: the outline, and one unit per part. An own
-- account gets all of this account, and hears about the others from themselves.
local function Shareable(friend)
	local whole = ns.IsOwn(friend)
	local choice = whole and EVERYTHING or ns.Choice(friend) or NOTHING
	local outline, units = { parts = {}, characters = {} }, {}
	local used, entries, first = {}, {}, nil
	-- One account's name alone would only hint that there are more.
	local accountNames = false
	local mine = packed and packed.mine or ns.MyEntries()
	if packed then
		packed.mine = mine
	end
	for _, entry in ipairs(mine) do
		if Allowed(choice, entry.key, entry.accountKey) then
			entries[#entries + 1] = entry
			first = first or entry.accountKey
			accountNames = accountNames or choice.accountNames and entry.accountKey ~= first
		end
	end
	accountNames = accountNames or whole
	for _, entry in ipairs(entries) do
		local allowed = Allowed(choice, entry.key, entry.accountKey)
		if #outline.characters < MOST_CHARACTERS then
			local waiting, private = {}, {}
			local function add(part, kind, make)
				units[#units + 1] = Pack(entry, part, kind, make)
			end
			add("info", accountNames and "named" or "", function() return Info(entry, accountNames) end)
			for _, part in ipairs(PARTS) do
				if part == "progress" and not Peer(friend).takesProgress or (part == "legacy" or part == "challenges") and not Peer(friend).takesLegacy
					or (part == "talents" or part == "reputation") and not Peer(friend).takesTalents
					or part == "history" and not Peer(friend).takesHistory
					or (part == "quests" or part == "pastquests") and not Peer(friend).takesQuests
					or part == "experience" and not Peer(friend).takesExperience then
					-- An addon from before there were any would only keep asking what it is.
				elseif not Has(allowed, part) then
					private[#private + 1] = part
				else
					used[part] = true
					if part == "gold" then
						add(part, "", function() return { entry.gold or 0 } end)
					elseif part == "mail" and whole and entry.parts.mail then
						add(part, "whole", function() return PackMessages(entry.parts.mail) end)
					elseif entry.parts[part] then
						local short = part == "progress" and not Peer(friend).takesDeeds or part == "experience" and not Has(allowed, "legacy")
						add(part, short and "short" or "", function() return PACK[part](entry.parts[part], entry, short) end)
					else
						waiting[#waiting + 1] = part
					end
				end
			end
			outline.characters[#outline.characters + 1] = { entry.key, waiting, ns.LastSeen(entry.char), private }
		end
	end
	for _, part in ipairs(PARTS) do
		if used[part] then
			outline.parts[#outline.parts + 1] = part
		end
	end
	return outline, units
end

-- ---- Sending

local R = Enum.SendAddonMessageResult or {}
local pumping = false
local Pump, Say, Hello, Asking

local function Wake(delay)
	if not pumping then
		pumping = true
		C_Timer.After(delay, function()
			pumping = false
			Pump()
		end)
	end
end

local function GoneOffline(friend)
	local peer = Peer(friend)
	peer.online, peer.have, peer.incoming, peer.outline = false, nil, nil, nil
	peer.queue, peer.dirty, peer.total, peer.leaving, peer.quiet, peer.progress = {}, false, 0, false, nil, nil
	Changed()
end

-- { name, text, friend }. The first ones go to where someone was last seen. The
-- rest only matters to those who play something else now.
local hellos, guesses = {}, {}
-- When names were last tried by this addon, and whispered by the player.
local asked, whispered = {}, {}

-- The game may write a name with other spaces, quotes or the realm.
local function Squeeze(name)
	return (name:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower():gsub("[%s'\"]", ""))
end

local function Within(times, name, seconds)
	return times[name] ~= nil and GetTime() - times[name] < seconds
end

-- "No player named '%s' is currently playing.", in the game's language.
local NOT_FOUND
if ERR_CHAT_PLAYER_NOT_FOUND_S then
	local before, after = ERR_CHAT_PLAYER_NOT_FOUND_S:match("^(.-)%%%d*%$?s(.*)$")
	NOT_FOUND = before and { Squeeze(before), (Squeeze(after):gsub("%.$", "")) }
end

-- Whom the game couldn't find, when this addon tried that name in the last minute.
local function NotFound(text)
	text = ns.Clean(text)
	if not NOT_FOUND or type(text) ~= "string" then
		return
	end
	text = Squeeze(text):gsub("%.$", "")
	local before, after = NOT_FOUND[1], NOT_FOUND[2]
	if #text <= #before + #after or text:sub(1, #before) ~= before or after ~= "" and text:sub(-#after) ~= after then
		return
	end
	local name = text:sub(#before + 1, #text - #after)
	for _, one in ipairs({ name, (name:gsub("%-[^%-]*$", "")) }) do
		if Within(asked, one, 60) then
			return one
		end
	end
end

local function Send(name, text)
	asked[Squeeze(name)] = GetTime()
	return C_ChatInfo.SendAddonMessage(PREFIX, text, "WHISPER", name)
end

local function CanSend()
	if InCombatLockdown() then
		return false
	end
	return not (C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown())
end

-- Tells friends' addons what they should have by now. If something was lost on the
-- way, they answer with what they have. Older addons don't know the question.
local function Digest(sums)
	local list = {}
	for guid, parts in pairs(sums) do
		for part, sum in pairs(parts) do
			list[#list + 1] = ("%s %s %.0f"):format(guid, part, sum)
		end
	end
	table.sort(list)
	return Checksum(table.concat(list, "\n"))
end

local dense = true -- until this game refuses such a message
local function CheckLater(friend, sent)
	local peer = Peer(friend)
	if not peer.rows or peer.partly then
		return
	end
	if sent then
		peer.checkAt = GetTime() + 90
		peer.checkBy = peer.checkBy or GetTime() + 300
	end
	if peer.checking or not peer.checkAt then
		return
	end
	-- Every change says what it builds on, so while they keep coming most losses show by
	-- themselves. This one is for when it gets quiet, and otherwise now and then.
	peer.checking = true
	C_Timer.After(math.max(1, math.min(peer.checkAt, peer.checkBy) - GetTime()), function()
		peer.checking = false
		if peers[friend] == peer and peer.checkAt and GetTime() < math.min(peer.checkAt, peer.checkBy) - 1 then
			CheckLater(friend)
			return
		end
		peer.checkAt, peer.checkBy = nil, nil
		if peers[friend] ~= peer or not peer.online or not peer.have or #peer.queue > 0 or peer.dirty then
			return
		end
		local digest = Digest(peer.have)
		if digest ~= peer.checked then
			peer.checked = digest
			peer.queue[1] = ("E:%.0f"):format(digest)
			Wake(0.1)
		end
	end)
end

-- Those who still have to hear that this player is gone.
local goodbyes = {}
local function SayGoodbye()
	while goodbyes[1] do
		local result = Send(goodbyes[1], "B:1")
		if result ~= nil and (result == R.AddonMessageThrottle or result == R.ChannelThrottle or result == R.AddOnMessageLockdown) then
			C_Timer.After(3, SayGoodbye)
			return
		end
		table.remove(goodbyes, 1)
	end
end

-- Whether the player went into hiding or came back.
local wasHidden
local function CheckPresence()
	if not ns.db then
		return
	end
	local hidden, before = ns.IsHidden(), wasHidden
	wasHidden = hidden
	if hidden == before or before == nil and not hidden then
		return
	end
	if hidden then
		wipe(hellos)
		wipe(guesses)
	else
		wipe(goodbyes)
	end
	for _, friend in ipairs(ns.db.friends) do
		local peer = Peer(friend)
		if hidden then
			if peer.online and peer.name and not (StaysInTouch(friend) and MayTalk(friend)) then
				goodbyes[#goodbyes + 1] = peer.name
				GoneOffline(friend)
			end
		end
		peer.wait, peer.nextLook = nil, nil
		if not peer.online or not StaysInTouch(friend) then
			ns.Greet(friend)
		end
	end
	SayGoodbye()
	Changed()
end

local SMALL = 12
local nextPeer, guessed, longTurn = 0, false, false
local function NextHello(list)
	local hello = list[1]
	return hello.name, hello.text, function()
		table.remove(list, 1)
		guessed = list == guesses
	end
end

local function NextMessage()
	if #hellos > 0 then
		return NextHello(hellos)
	elseif #guesses > 0 and not guessed then
		return NextHello(guesses)
	end
	guessed = false
	-- Friends take turns with small updates. In between, whoever is closest to having
	-- everything gets the rest, so a long first exchange holds nobody up.
	local friends, found, long = ns.db.friends, nil, nil
	for step = 1, #friends do
		local index = (nextPeer + step - 1) % #friends + 1
		local peer = Peer(friends[index])
		if #peer.queue > 0 and peer.name then
			if #peer.queue <= SMALL then
				found = found or index
			elseif not long or #peer.queue < #Peer(friends[long]).queue then
				long = index
			end
		end
	end
	if long and (longTurn or not found) then
		found, longTurn = long, false
	else
		longTurn = true
	end
	if found then
		local friend = friends[found]
		local peer = Peer(friend)
		return peer.name, peer.queue[1], function()
			table.remove(peer.queue, 1)
			if found ~= long then
				nextPeer = found
			end
			if #peer.queue == 0 then
				peer.total = 0
				Changed()
			end
		end, friend
	end
	if #guesses > 0 then
		return NextHello(guesses)
	end
end

function Pump()
	CheckPresence()
	local name, text, done, friend = NextMessage()
	if not name then
		return
	end
	if not CanSend() then
		Wake(3)
		return
	end
	if friend and not MayTalk(friend) and not Peer(friend).leaving then
		GoneOffline(friend)
		Wake(0.1)
		return
	end
	local result = Send(name, text)
	if friend then
		Peer(friend).said = GetTime()
	end
	if result == R.AddonMessageThrottle or result == R.ChannelThrottle then
		Wake(3)
		return
	elseif result == R.AddOnMessageLockdown then
		Wake(15)
		return
	end
	if friend and dense and result == R.InvalidMessage and text:match("^%l:") then
		-- Start over with this friend, in plain letters.
		dense = false
		name = Peer(friend).name
		GoneOffline(friend)
		Hello(friend, name, Asking(friend))
		return
	end
	done()
	if friend and result == R.TargetOffline then
		GoneOffline(friend)
	elseif result == R.GeneralError or result == R.InvalidPrefix or result == R.InvalidMessage then
		ns.errors.sync = "message refused, result " .. tostring(result)
	end
	if friend and (#Peer(friend).queue == 0 or text:find("^[OoUuDd]:")) then
		local me, have = ns.Character(), Peer(friend).have
		if me and have and have[me.guid] then
			-- From now on they look for this character too.
			friend.told = friend.told or {}
			friend.told[me.guid] = true
		end
		if have and #Peer(friend).queue == 0 and not Peer(friend).dirty then
			for guid in pairs(friend.told or {}) do
				if not have[guid] then
					friend.told[guid] = nil -- taken back, and now they heard it
				end
			end
		end
	end
	if friend and #Peer(friend).queue == 0 then
		if Peer(friend).dirty then
			ns.Push(friend)
		elseif Peer(friend).leaving then
			if Peer(friend).have then
				Say(name, "B:1")
				GoneOffline(friend)
			end
		else
			CheckLater(friend, not text:find("^[EN]:"))
		end
	end
	-- Dungeons and battlegrounds allow one message a second.
	Wake(IsInInstance() and 1.1 or 0.3)
end

function Say(name, text, friend, guess)
	local list = guess and guesses or hellos
	for _, waiting in ipairs(list) do
		if waiting.name == name and waiting.text == text then
			return
		end
	end
	list[#list + 1] = { name = name, text = text, friend = friend }
	Wake(0.1)
end

-- Sends a hidden message to the character being played, for the check. Returns
-- nothing when it is on its way, and otherwise "busy" or "lost" and why.
function ns.SendTest(text)
	local name = MyName()
	if not (C_ChatInfo and C_ChatInfo.SendAddonMessage and C_EncodingUtil) then
		return "lost", "this game version has no addon messages"
	elseif not name or not CanSend() then
		return "busy"
	end
	local result = Send(name, "T:" .. text)
	if result == R.AddonMessageThrottle or result == R.ChannelThrottle or result == R.AddOnMessageLockdown then
		return "busy", "result " .. tostring(result)
	elseif type(result) == "number" and result ~= (R.Success or 0) then
		return "lost", "result " .. tostring(result)
	end
end

-- Messages can hold any byte but zero.
local function Dense(text)
	return (text:gsub("[%z\1]", { ["\0"] = "\1\2", ["\1"] = "\1\3" }))
end
local function Undense(text)
	return (text:gsub("\1([\2\3])", { ["\2"] = "\0", ["\3"] = "\1" }))
end

-- A small letter means that a message is dense. Older addons only read capitals.
local lastID = 0
local function Queue(friend, kind, content)
	local peer = Peer(friend)
	local packed, piece = C_EncodingUtil.CompressString(C_EncodingUtil.SerializeCBOR(content)), DENSE
	if peer.rows and dense and not peer.plain then
		packed, kind = Dense(packed), kind:lower()
	else
		packed, piece = C_EncodingUtil.EncodeBase64(packed), PIECE
	end
	lastID = lastID % 999 + 1
	local pieces = math.ceil(#packed / piece)
	for index = 1, pieces do
		peer.queue[#peer.queue + 1] = ("%s:%d:%d:%d:"):format(kind, lastID, index, pieces) .. packed:sub((index - 1) * piece + 1, index * piece)
	end
	peer.total = #peer.queue
	Wake(0.1)
end

-- After a reinstall this addon knows less than its friends do. What they have from before
-- stays with them: a part until it is recorded here again, and a character until it is
-- played here. Then the choices made here count for it as for any other.
local function KeepLost(friend, outline, peer)
	local held = peer.held or {}
	for _, character in ipairs(outline.characters) do
		local guid, waiting = character[1], {}
		for _, part in ipairs(character[2]) do
			local sum = held[guid] and held[guid][part]
			if sum then
				peer.have[guid] = peer.have[guid] or {}
				peer.have[guid][part] = sum
			else
				waiting[#waiting + 1] = part
			end
		end
		character[2] = waiting
	end
	local kept = {}
	for _, guid in ipairs(outline.keep or {}) do
		kept[guid] = true
	end
	for guid in pairs(ns.StillLost(friend)) do
		if held[guid] and not kept[guid] then
			outline.keep = outline.keep or {}
			outline.keep[#outline.keep + 1] = guid
			peer.have[guid] = ns.Copy(held[guid])
		end
	end
	if outline.keep then
		table.sort(outline.keep)
	end
end

-- The owner's characters this friend still has from before, which nobody played since.
function ns.StillLost(friend)
	local lost = {}
	for guid in pairs(friend.lost or {}) do
		lost[guid] = true
	end
	if next(lost) then
		for _, entry in ipairs(ns.MyEntries()) do
			lost[entry.key] = nil
		end
	end
	return lost
end

-- Takes those characters back from this friend.
function ns.ForgetLost(friend)
	friend.lost = {}
	ns.Push(friend)
	Changed()
end

-- Sends what this friend doesn't have yet. They have to say what they have first.
function ns.Push(friend)
	local peer = Peer(friend)
	if not peer.online or not peer.have or not (MayTalk(friend) or peer.leaving) then
		return
	end
	if #peer.queue > 0 then
		peer.dirty = true
		return
	end
	peer.dirty = false
	local outline, units = Shareable(friend)
	local new = {}
	-- Starts over from what is shared now: the other side drops everything else.
	local had = peer.have
	-- Another of the owner's accounts may have shared characters that haven't
	-- reached this one yet. They can stay.
	local others = false
	for key, own in pairs((ns.Choice(friend) or NOTHING).own or {}) do
		others = others or key ~= "me" and own ~= false
	end
	if others and not ns.IsOwn(friend) then
		local mine = {}
		for _, entry in ipairs(ns.MyEntries()) do
			mine[entry.key] = true
		end
		local skip = ns.Choice(friend).skip or {}
		for guid in pairs(peer.held or {}) do
			if not mine[guid] and not skip[guid] then
				outline.keep = outline.keep or {}
				outline.keep[#outline.keep + 1] = guid
			end
		end
	end
	peer.have, peer.partly = {}, outline.keep ~= nil
	KeepLost(friend, outline, peer)
	local shape = { outline.parts }
	for _, character in ipairs(outline.characters) do
		shape[#shape + 1] = { character[1], character[2], character[4] }
	end
	shape[#shape + 1] = outline.keep
	for _, unit in ipairs(units) do
		peer.have[unit.guid] = peer.have[unit.guid] or {}
		peer.have[unit.guid][unit.part] = unit.sum
		local sum = had[unit.guid] and had[unit.guid][unit.part]
		if sum ~= unit.sum then
			new[#new + 1] = { unit = unit, base = sum }
		end
	end
	local sum = Checksum(C_EncodingUtil.SerializeCBOR(shape))
	if sum ~= peer.outline then
		peer.outline = sum
		Queue(friend, "O", outline)
	end
	local times = {}
	for _, character in ipairs(outline.characters) do
		times[character[1]] = character[3]
	end
	local batch, size = {}, 0
	local kind = peer.rows and "D" or "U"
	for _, change in ipairs(new) do
		local unit = change.unit
		local rows, length
		if peer.rows then
			rows, length = RowsSince(unit, change.base)
		end
		if rows then
			batch[#batch + 1] = { unit.guid, unit.part, unit.sum, rows, unit.at, change.base }
		else
			batch[#batch + 1] = { unit.guid, unit.part, unit.sum, unit.data, peer.rows and unit.at or times[unit.guid] }
		end
		size = size + (length or unit.size)
		if size > BATCH then
			Queue(friend, kind, batch)
			batch, size = {}, 0
		end
	end
	if #batch > 0 then
		Queue(friend, kind, batch)
	end
	if ns.IsOwn(friend) then
		ns.PassOnFriends(friend)
	end
	Changed()
	return #peer.queue > 0
end

-- Playing changes something every few seconds, and every message counts towards what the
-- game lets addons send. So changes are gathered and go out together. The first one after
-- a quiet while goes soon, and then there is a pause: a short one for what friends would
-- notice, a longer one for what goes on all the time, like gold, bags and experience.
-- Whatever waits goes along with the next message, always as it is by then.
local SETTLE, SHORT, LONG = 5, 15, 60
local NOTICED = { level = true, gear = true, talents = true, legacy = true, challenges = true }
local lastPush, dueAt, hurry = -LONG * 10, nil, 0

local function Pause(section)
	if not section or GetTime() < hurry then
		return 0 -- chosen by the player, or about to log out
	elseif NOTICED[section] then
		return SHORT
	end
	local online = 0
	for _, friend in ipairs(ns.db.friends) do
		online = online + (Peer(friend).online and 1 or 0)
	end
	-- Logging out takes no time in an inn or a city, so less waits there.
	return math.max(IsResting() and LONG / 2 or LONG, online * 6)
end

local function PushAll()
	packed = {}
	local sent = false
	for _, friend in ipairs(ns.db.friends) do
		sent = ns.Push(friend) or sent
	end
	packed = nil
	return sent
end

-- section: what was recorded, or nil for what the player chose.
function ns.QueuePush(section)
	if not ns.db then
		return
	end
	local at = math.max(GetTime() + SETTLE, lastPush + Pause(section))
	if dueAt and dueAt <= at then
		return
	end
	dueAt = at
	local function Due()
		if dueAt ~= at then
			return -- something else was more urgent
		elseif not CanSend() then
			-- After the fight, with everything that changed until then.
			C_Timer.After(3, Due)
			return
		end
		dueAt = nil
		if PushAll() then
			lastPush = GetTime()
		end
	end
	C_Timer.After(at - GetTime(), Due)
end

-- Outside inns and cities, logging out takes 20 seconds. That's enough to send the rest.
local function Leaving()
	hurry = GetTime() + 25
	if dueAt then
		ns.QueuePush()
	end
end

-- Logging out at once. The rest goes in a few messages or not at all: friends get
-- whatever is missing when both are online again.
local function LastWords()
	if not dueAt or not CanSend() then
		return
	end
	PushAll()
	local left = 6
	for _, friend in ipairs(ns.db.friends) do
		local peer = Peer(friend)
		if peer.online and peer.name and MayTalk(friend) and #peer.queue <= left then
			left = left - #peer.queue
			for _, text in ipairs(peer.queue) do
				Send(peer.name, text)
			end
		end
	end
end

local function SendHave(friend)
	local have = {}
	for guid, sums in pairs(friend.sums) do
		local row = { guid }
		for part, sum in pairs(sums) do
			row[#row + 1] = part
			row[#row + 1] = sum
		end
		have[#have + 1] = row
	end
	Queue(friend, "H", have)
end

-- Tells the other side what the owner says they are: another account, or a friend.
local function SendKind(friend)
	local peer = Peer(friend)
	peer.queue[#peer.queue + 1] = "K:1:" .. (friend.kind == "own" and "own" or "friend")
	Wake(0.1)
end

-- Older addons pass over messages they don't know, these included. "C:1" says that
-- this one reads changed rows and dense messages, and "N:" names something that not
-- every version has.
local function SendVersion(friend)
	local peer = Peer(friend)
	peer.queue[#peer.queue + 1] = "V:" .. ns.changed
	peer.queue[#peer.queue + 1] = "N:close=" .. ns.closeBefore
	peer.queue[#peer.queue + 1] = "C:1"
	peer.queue[#peer.queue + 1] = "N:progress"
	peer.queue[#peer.queue + 1] = "N:deeds"
	peer.queue[#peer.queue + 1] = "N:legacy"
	peer.queue[#peer.queue + 1] = "N:talents"
	peer.queue[#peer.queue + 1] = "N:history"
	peer.queue[#peer.queue + 1] = "N:experience"
	peer.queue[#peer.queue + 1] = "N:quests"
	peer.queue[#peer.queue + 1] = "N:here"
	Wake(0.1)
end

-- kind: "own" or "friend". Chosen by hand it stays, whatever the game says.
function ns.SetKind(friend, kind)
	if friend.kind == kind then
		return
	end
	friend.kind, friend.wasOwn = kind, nil
	if Peer(friend).online then
		SendKind(friend)
	end
	ns.ChoiceChanged(friend)
end

-- ---- Getting to know each other

-- "?" asks, "!" answers and "=" confirms:
--   ?:2:<number>:<names of the keys>             who are you?
--   !:2:<that number>:<own number>:<key>:<proof>
--   =:2:<the second number>:<proof>
-- Each proof needs the key, both numbers and both characters' names. So an old answer is
-- worth nothing, and neither is one that was got out of somebody else. Whoever is hidden
-- says "q" and "a" for the first two: the other addon then shows them as offline.
--
-- Without a key in common they make one. Whoever notices says "k" with the hash of a
-- random half, gets the other half with "r", and then shows its own with "s". Neither can
-- pick a half to get a certain code, so six digits are enough to compare.
--
-- Between Battle.net friends those three go over Battle.net, and the first one repeats the
-- number that was whispered. So it comes from whoever plays that character.
--
-- Version 1 greetings had the secrets themselves in them. They prove nothing any more.
local asks, answers, offers, replies = {}, {}, {}, {} -- by the other character's name
local serial = 0 -- what came first

-- The game may write a name with other spaces, quotes or the realm.
local function Bare(name)
	return Squeeze((name or ""):gsub("%-[^%-]*$", ""))
end

local function KeysOf(who)
	local list = {}
	for index, key in ipairs(who.keys or {}) do
		list[index] = key
	end
	return list
end

local function HasKey(who, key)
	for _, other in ipairs(who.keys or {}) do
		if other == key then
			return true
		end
	end
	return false
end

-- The newest comes first. A friend with two accounts, or one who started over, has more.
local MOST_KEYS = 6

-- A sheet that was added for a friend in the app and turned out to be someone else's. Its
-- owner could pass as that friend with it, so it confirms nothing, and what it confirmed
-- before doesn't count any more.
local function IsWrong(who, key)
	for _, wrong in ipairs(who.added and ns.shared and ns.shared.wrong or {}) do
		if wrong.key == key and Key(wrong.inGame) == Key(who.added) then
			return true
		end
	end
	return false
end

function ns.DropWrongKeys()
	for _, friend in ipairs(ns.db.friends) do
		for index = #(friend.keys or {}), 1, -1 do
			if IsWrong(friend, friend.keys[index]) then
				table.remove(friend.keys, index)
			end
		end
		if friend.keys and #friend.keys == 0 then
			friend.keys = nil
		end
		if friend.broken and IsWrong(friend, friend.broken.key) then
			friend.broken = nil
		end
	end
end

local function AddKey(who, key)
	if IsWrong(who, key) then
		return
	end
	local keys = { key }
	for _, other in ipairs(who.keys or {}) do
		if other ~= key and #keys < MOST_KEYS then
			keys[#keys + 1] = other
		end
	end
	who.keys = keys
end

-- ---- Who can vouch for a friend
--
-- A new key needs a yes from the owner, who compares a code. Unless something better than
-- a name says who it is: a sheet, or Battle.net.

-- Two friends with the app who added each other's sheets: both apps come to the same key,
-- and only the owners of those sheets can. See connect.rs. Only links that fit the account
-- being played count, so nobody hears from an account that isn't in the sheet.
local function MyAccountKey()
	for _, source in ipairs(ns.shared and ns.shared.sources or {}) do
		if source.mine then
			for guid in pairs(source.characters) do
				if ns.db.characters[guid] then
					return source.key
				end
			end
		end
	end
end

local function Links(friend)
	local chosen, same, account, names = {}, {}, nil, nil
	for _, link in ipairs(friend.kind ~= "own" and ns.shared and ns.shared.links or {}) do
		account = account or MyAccountKey() or "none"
		if ns.IsHex(link.key, 32) and (not link.accounts or link.accounts[account]) then
			if link.inGame and Key(link.inGame) == Key(friend.added) then
				chosen[#chosen + 1] = link
			elseif not link.inGame then
				names = names or NamesOf(friend)
				for _, name in ipairs(link.names) do
					if names[Key(name)] then
						same[#same + 1] = link
						break
					end
				end
			end
		end
	end
	-- The owner's own accounts on this computer. Both have to say that they are.
	if friend.kind == "own" and ns.shared and ns.IsHex(ns.shared.ownKey, 32) then
		local id = ns.KeyID(ns.shared.ownKey)
		chosen[1] = { key = ns.shared.ownKey, mine = id, theirs = id, inGame = friend.added }
	end
	return #chosen > 0 and chosen or same
end

-- Whoever was only added and never answered yet: adding them was the approval.
local function IsNew(friend)
	return not (friend.keys or friend.linked or friend.theirSecret or friend.ended)
end

-- Anyone can write a friend's character into their own sheet. So it only counts by itself
-- when the owner said whose sheet it is. Otherwise they are asked, without a code.
local function Vouches(link, friend)
	return HasKey(friend, link.key) or not friend.ended and (link.inGame ~= nil or IsNew(friend))
end

-- Battle.net messages go to an account instead of a name. What the game says about one.
local function Battle(wanted)
	if not (C_BattleNet and C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendGameAccountInfo and C_BattleNet.GetFriendAccountInfo and BNGetNumFriends) then
		return
	end
	for index = 1, ns.Clean((BNGetNumFriends())) or 0 do
		for at = 1, ns.Clean(C_BattleNet.GetFriendNumGameAccounts(index)) or 0 do
			local game = C_BattleNet.GetFriendGameAccountInfo(index, at)
			local id, name, guid = game and ns.Clean(game.gameAccountID), game and ns.Clean(game.characterName), game and ns.Clean(game.playerGuid)
			if id and type(name) == "string" and wanted(id, name, guid) then
				local account = C_BattleNet.GetFriendAccountInfo(index)
				local tag = account and ns.Clean(account.battleTag)
				if type(tag) == "string" and tag ~= "" then
					return { id = id, guid = guid, name = tag:gsub("#.*$", ""):gsub("|", ""), tag = ns.Hash("tag\n" .. tag):sub(1, 16) }
				end
			end
		end
	end
end

-- The Battle.net friend who plays this character now. The game may give only the first name:
-- whoever it is has to know what was whispered to the whole one.
local function OnBattleNet(name)
	local first = Squeeze(name:match("^%S+") or name)
	return Battle(function(_, found) return Bare(found) == Bare(name) end) or Battle(function(_, found) return Squeeze(found) == first end)
end

local function SendBattle(id, text)
	local send = C_BattleNet and C_BattleNet.SendGameData or BNSendGameData
	if not send or not CanSend() then
		return false
	end
	local ok, result = pcall(send, id, PREFIX, text)
	return ok and (result == nil or result == true or result == (R.Success or 0))
end

-- Whether Battle.net says it's the one from before: the same account, or the very same
-- character. Someone who took the name has a character with another number.
local function IsSame(friend, name, battle)
	if friend.tags then
		return friend.tags[battle.tag] == true
	end
	local char = battle.guid and friend.characters[battle.guid]
	return char ~= nil and char.name ~= nil and Key(ns.FullName(char)) == Key(name)
end

local function Remember(friend, battle)
	if battle and friend.kind ~= "own" then
		friend.tags = friend.tags or {}
		friend.tags[battle.tag] = true
	end
end

-- who: a friend, or someone who was removed and has to hear it.
local MOST_IDS = 14 -- what fits in a message
local function Ask(who, name, kind, friend, guess)
	local list, there = {}, {}
	local function add(id)
		if not there[id] and #list < MOST_IDS then
			list[#list + 1], there[id] = id, true
		end
	end
	for _, key in ipairs(KeysOf(who)) do
		add(ns.KeyID(key))
	end
	-- One that waits for approval here counts as known, so they don't make another.
	if who.broken then
		add(ns.KeyID(who.broken.key))
	end
	-- Names their own sheet to them, which only tells something to whoever has it.
	for _, link in ipairs(friend and Links(friend) or {}) do
		if not HasKey(friend, link.key) and (not friend.keys or Vouches(link, friend)) then
			add(link.theirs)
		end
	end
	local ask = asks[Bare(name)]
	if not ask or ask.who ~= who then
		serial = serial + 1
		ask = { who = who, name = name, number = ns.RandomHex(), serial = serial }
		asks[Bare(name)] = ask
	end
	Say(name, ("%s:2:%s:%s"):format(kind, ask.number, table.concat(list, ",")), friend, guess)
end

function Hello(friend, name, kind, guess)
	Ask(friend, name, kind, friend, guess)
end

-- Between the owner's own accounts there is nothing to hide.
local function Quietly(friend)
	return ns.IsHidden() and not StaysInTouch(friend)
end
function Asking(friend)
	return Quietly(friend) and "q" or "?"
end

-- Nothing is sent to whoever stopped sharing, or has to be approved again.
local function Closed(friend)
	return friend.ended or friend.broken ~= nil and not friend.keys
end

-- Paired before there were keys. Both sides approve each other once more.
local function IsOld(friend)
	return friend.linked and not friend.keys
end

function ns.Greet(friend)
	if Closed(friend) or not MayTalk(friend) then
		return
	end
	local names, me, last = NamesOf(friend), MyName(), friend.last and Key(friend.last)
	-- The one they played last comes first. An answer calls off the rest.
	if last and names[last] and not (friend.broken and Key(friend.broken.name) == last) then
		Hello(friend, names[last], Asking(friend))
	end
	for key, name in pairs(names) do
		if key ~= last and (not me or key ~= Key(me)) and not (friend.broken and Key(friend.broken.name) == key) then
			Hello(friend, name, Asking(friend), last ~= nil and names[last] ~= nil)
		end
	end
end

-- A friend looks for the characters they know about. One they haven't heard of
-- yet has to keep looking for them instead, less and less often.
local LOOK, LONGEST = 180, 900
-- Someone whose game crashed can't say goodbye. So addons that know "N:here" repeat it,
-- and whoever stays silent for long isn't shown as online any more.
local SILENT = 600
local function LookAgain()
	local me = ns.Character()
	for _, friend in ipairs(ns.db and ns.db.friends or {}) do
		local peer = Peer(friend)
		if peer.online then
			peer.wait, peer.nextLook = nil, nil
			if peer.here and GetTime() - peer.heard > SILENT then
				GoneOffline(friend)
				ns.Greet(friend)
			elseif peer.here and #peer.queue == 0 and MayTalk(friend) and GetTime() - (peer.said or 0) > LOOK - 10 then
				peer.queue[1] = "N:here"
				Wake(0.1)
			end
		elseif me and friend.linked and not (friend.told and friend.told[me.guid]) and GetTime() >= (peer.nextLook or 0) then
			peer.wait = math.min((peer.wait or LOOK / 2) * 2, LONGEST)
			-- A little early, because the clock that calls this isn't exact.
			peer.nextLook = GetTime() + peer.wait - 10
			ns.Greet(friend)
		end
	end
end

-- The game says when someone can't be reached, and when someone on the friends list
-- comes online. Without the first, whoever lost their connection would stay "online"
-- here and every change would be sent to nobody.
local function Heard(text)
	local missing = NotFound(text)
	text = ns.Clean(text)
	local cameOnline = type(text) == "string" and ERR_FRIEND_ONLINE_SS and Squeeze(text:gsub("|H.-|h", ""):gsub("|h", ""))
	for _, friend in ipairs(ns.db and ns.db.friends or {}) do
		local peer = Peer(friend)
		if missing and peer.online and peer.name and Squeeze(peer.name) == missing then
			GoneOffline(friend)
		elseif cameOnline and friend.linked and not peer.online and not Closed(friend) and MayTalk(friend) then
			for _, name in pairs(NamesOf(friend)) do
				local line = ERR_FRIEND_ONLINE_SS:gsub("|H.-|h", ""):gsub("|h", ""):gsub("%%%d*%$?s", function() return name end)
				if cameOnline == Squeeze(line) then
					Hello(friend, name, Asking(friend))
				end
			end
		end
	end
end

local function Secret()
	local out = {}
	for index = 1, 16 do
		out[index] = ("%x"):format(math.random(0, 15))
	end
	return table.concat(out)
end

-- A friend who already shares a sheet, found by a character both have. A name that
-- another friend was really seen playing is theirs, whoever else lists it.
function ns.SheetPerson(names, friend)
	local taken = {}
	for _, other in ipairs(ns.db.friends) do
		if other ~= friend and other.linked and other.last then
			taken[Key(other.last)] = true
		end
	end
	for _, source in ipairs(ns.shared and ns.shared.sources or {}) do
		if not source.mine and not source.live then
			for _, char in pairs(source.characters) do
				local name = Key(ns.FullName(char))
				if names[name] and not taken[name] then
					return source.person
				end
			end
		end
	end
end

function ns.FriendName(friend)
	if friend.kind == "own" then
		return ns.OtherAccountName(friend) or ns.IsOwn(friend) and "Other account" or friend.added, false
	end
	local sheet = ns.SheetPerson(NamesOf(friend), friend)
	return sheet or friend.label or friend.added, sheet ~= nil
end

-- Someone to share with, who doesn't get anything and isn't told before ns.Invite.
-- Returns whoever was already added by that name.
function ns.NewFriend(name)
	name = name:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):gsub("|", "")
	local me = MyName()
	if name == "" or #name > 60 then
		return nil, "Type a character name."
	elseif me and Key(me) == Key(name) then
		return nil, "That's you."
	end
	for _, friend in ipairs(ns.db.friends) do
		if Key(friend.added) == Key(name) then
			return friend
		end
	end
	local friend = {
		added = name, mySecret = Secret(), linked = false,
		-- Starts like the "Crafting, for friends" sheet.
		choice = { professions = true, recipes = true, skip = {}, own = {} }, changed = GetServerTime(),
		parts = {}, characters = {}, recipes = {}, sums = {},
	}
	ns.MarkSeen(friend.choice)
	return friend, nil, true
end

function ns.Invite(friend)
	table.insert(ns.db.friends, friend)
	local key = Key(friend.added)
	ns.db.requests[key], ns.db.ignored[key] = nil, nil
	ns.QueuePush()
	ns.Greet(friend)
	Changed()
end

function ns.AddFriend(name)
	local friend, why, new = ns.NewFriend(name)
	if new then
		ns.Invite(friend)
	end
	return friend, why
end

local function Forget(friend)
	friend.linked = false
	friend.parts, friend.characters, friend.recipes, friend.sums = {}, {}, {}, {}
end

-- "mySecret" is this friendship's number, also for the owner's other accounts. It was the
-- proof once. Now it only tells them that two entries are one person. There is more than
-- one when two of the owner's accounts paired with them separately.
local function Secrets(friend)
	local all = { [friend.mySecret] = true }
	for secret in pairs(friend.also or {}) do
		all[secret] = true
	end
	return all
end

local function WasRemoved(friend)
	for secret in pairs(Secrets(friend)) do
		if ns.db.removed[secret] then
			return true
		end
	end
	return false
end

-- Whoever is removed while they can't hear it is told the next time both are online.
-- Until then their addon keeps what it has and goes on greeting this one.
local function RememberStop(friend)
	if not friend.keys and not friend.theirSecret then
		return
	end
	local names = {}
	for name in pairs(NamesOf(friend)) do
		names[name] = true
	end
	if friend.last then
		names[Key(friend.last)] = true
	end
	local stop = { keys = friend.keys, theirs = friend.theirSecret, last = friend.last, names = names, told = ns.Copy(friend.told or {}) }
	for secret in pairs(Secrets(friend)) do
		ns.db.stopped[secret] = stop
	end
end

-- Someone who was removed and then added again is no longer stopped.
local function FriendAgain(stop)
	for _, friend in ipairs(ns.db.friends) do
		if stop.names[Key(friend.added)] then
			return friend
		end
	end
end

-- Only said by characters they already knew, so nobody learns about another one.
local function MayStop(stop)
	local me = ns.Character()
	return me ~= nil and stop.told[me.guid] and not ns.IsHidden() and not Unsure()
end

-- From before there were keys: all they can do with it is stop showing what they have.
local function StopOld(name, stop)
	if MayStop(stop) then
		stop.heard = true
		Say(name, "x:2")
	end
end

-- After logging in, for those who didn't get in touch since.
local function SayStops()
	for _, stop in pairs(ns.db.stopped) do
		if stop.last and not stop.heard and not FriendAgain(stop) and MayStop(stop) then
			if stop.keys then
				Ask(stop, stop.last, "?")
			else
				StopOld(stop.last, stop)
			end
		end
	end
end

-- After they stopped sharing. Without the old key it is a new request to them.
function ns.AskAgain(friend)
	friend.ended = nil
	ns.Greet(friend)
	Changed()
end

function ns.RemoveFriend(friend)
	local peer = Peer(friend)
	if peer.online and peer.name and MayTalk(friend) then
		Say(peer.name, "X:1")
	end
	for index, other in ipairs(ns.db.friends) do
		if other == friend then
			table.remove(ns.db.friends, index)
			break
		end
	end
	peers[friend] = nil
	RememberStop(friend)
	if not ns.IsOwn(friend) and (friend.sheet or ns.shared and next(ns.shared.sheets or {})) then
		ns.Print("If " .. ns.FriendName(friend) .. " can also open one of your Google Sheets, take that back in Google: open the sheet and press Share.")
	end
	-- So the owner's other accounts forget them too.
	for secret in pairs(Secrets(friend)) do
		ns.db.removed[secret] = GetServerTime()
	end
	ns.QueuePush()
	Changed()
end

function ns.DismissRequest(key)
	ns.db.requests[key] = nil
	ns.db.ignored[key] = true
	Changed()
end

-- The one that was added, the one they played last, or another one they shared. A name
-- alone is no proof, so this only finds out whom to ask.
local function FindFriend(name)
	local friends = ns.db.friends
	name = Key(name)
	for _, friend in ipairs(friends) do
		if Key(friend.added) == name then
			return friend
		end
	end
	for _, friend in ipairs(friends) do
		if friend.last and Key(friend.last) == name then
			return friend
		end
	end
	for _, friend in ipairs(friends) do
		if NamesOf(friend)[name] then
			return friend
		end
	end
end

-- Whom a key belongs to, on any character: a friend, or someone who was removed.
local function FindKey(wanted)
	for _, friend in ipairs(ns.db.friends) do
		for _, key in ipairs(friend.keys or {}) do
			if wanted[ns.KeyID(key)] then
				return friend, key
			end
		end
	end
	for _, friend in ipairs(ns.db.friends) do
		if friend.broken and wanted[ns.KeyID(friend.broken.key)] then
			return friend -- not approved here yet
		end
	end
	for _, stop in pairs(ns.db.stopped) do
		for _, key in ipairs(stop.keys or {}) do
			if wanted[ns.KeyID(key)] then
				local friend = FriendAgain(stop)
				if friend then
					-- Removed and added again, and it's still them.
					AddKey(friend, key)
				end
				return friend or stop, key
			end
		end
	end
end

-- Someone can be added by one character and answer on another. That is one
-- friend, so whoever is still waiting under a name they turn out to have goes.
local function Tidy(friend)
	local names = NamesOf(friend)
	for index = #ns.db.friends, 1, -1 do
		local other = ns.db.friends[index]
		if other ~= friend and not other.linked and names[Key(other.added)] then
			friend.label = friend.label or other.label
			table.remove(ns.db.friends, index)
			peers[other] = nil
		end
	end
end

-- ---- Receiving

-- Friends' data comes from someone else's computer: keep only what has the
-- right shape, and never let text carry the game's codes for links and pictures.
local function Text(value, most)
	if type(value) ~= "string" or value == "" then
		return nil
	end
	return (value:sub(1, most or 80):gsub("%c", " "):gsub("|", "||"))
end
local function Number(value, most)
	if type(value) ~= "number" or value ~= value or value < 0 then
		return 0
	end
	return math.floor(math.min(value, most or 2147483647))
end
local function Rows(value, most)
	local rows = {}
	for index, row in ipairs(type(value) == "table" and value or {}) do
		if index > most then
			break
		end
		if type(row) == "table" then
			rows[#rows + 1] = row
		end
	end
	return rows
end

-- Tooltips take a lot of room, and friends can have thousands of items. What they
-- wear gets its own. Anything else has the one every copy of that item shares.
local function ReadStack(row, worn)
	local id = Number(row[2])
	if id == 0 then
		return nil
	end
	local link = type(row[4]) == "string" and #row[4] < 300 and row[4]:match("^item:[%w:%-]+$") or nil
	ns.RememberItem(id)
	ns.RememberTooltip(id, worn and link or nil)
	return { id = id, count = math.max(1, Number(row[3])), link = link, name = Text(row[5]) }, Number(row[1], 500)
end

local function ReadBags(data)
	local bags = {}
	for index, row in ipairs(Rows(data, 40)) do
		local bag = { size = Number(row[1], 200), slots = {} }
		for _, item in ipairs(Rows({ select(2, unpack(row)) }, 200)) do
			local stack, slot = ReadStack(item)
			if stack and slot >= 1 and slot <= bag.size then
				bag.slots[slot] = stack
			end
		end
		bags[index] = bag
	end
	return bags
end

local READ = {}
function READ.info(char, data)
	char.name, char.surname, char.level = Text(data[1]) or "?", Text(data[2]), Number(data[3], 1000)
	char.race, char.class, char.classFile = Text(data[4]), Text(data[5]), Text(data[6])
	char.faction, char.guild, char.region = Text(data[7]), Text(data[8]), Text(data[9])
	char.account = Text(data[10])
end
function READ.gold(char, data) char.money = Number(data[1], 1e12) end
function READ.gear(char, data)
	char.gear = {}
	for _, row in ipairs(Rows(data, 30)) do
		local stack, slot = ReadStack(row, true)
		if stack then
			char.gear[slot] = stack
		end
	end
end
function READ.bags(char, data) char.bags = ReadBags(data) end
function READ.bank(char, data) char.bank = ReadBags(data) end
function READ.mail(char, data)
	local items, messages = {}, {}
	for _, row in ipairs(Rows(data, 1000)) do
		if type(row[1]) == "string" then
			local message = { sender = Text(row[1]), subject = Text(row[2]), money = Number(row[3], 1e12), items = {} }
			for _, item in ipairs(Rows({ select(4, unpack(row)) }, 30)) do
				message.items[#message.items + 1] = ReadStack(item)
			end
			messages[#messages + 1] = message
		else
			items[#items + 1] = ReadStack(row)
		end
	end
	if #items > 0 then
		messages[1] = { subject = "Items in the mail", items = items }
	end
	char.mail = { total = 0, messages = messages }
	char.mail.total = #char.mail.messages
end
function READ.professions(char, data)
	char.professions = {}
	for index, row in ipairs(Rows(data, 30)) do
		char.professions[index] = { name = Text(row[1]) or "?", rank = Number(row[2], 10000), maxRank = Number(row[3], 10000) }
	end
end
function READ.recipes(char, data, friend)
	char.recipes = {}
	for index, row in ipairs(Rows(data, 30)) do
		local known, profession = {}, Text(row[1]) or "?"
		for _, item in ipairs(Rows({ select(2, unpack(row)) }, 2000)) do
			local name, itemID = Text(item[1]), Number(item[2])
			if name then
				-- One friend's characters can know the same recipe.
				local key = Checksum(profession .. "\n" .. name)
				local reagents, list = {}, type(item[4]) == "table" and item[4] or {}
				for at = 1, math.min(#list, 40), 2 do
					local id = Number(list[at])
					if id > 0 then
						ns.RememberItem(id)
						reagents[#reagents + 1] = { id = id, count = Number(list[at + 1]) }
					end
				end
				if itemID > 0 then
					ns.RememberItem(itemID)
					ns.RememberTooltip(itemID)
				end
				local icon = Number(item[3])
				friend.recipes[key] = { name = name, itemID = itemID > 0 and itemID or nil, icon = icon > 0 and icon or nil, reagents = reagents }
				known[key] = true
			end
		end
		char.recipes[index] = { name = profession, known = known }
	end
end
local STATES = { ready = true, missing = true, started = true, none = true }
local MEANS = { ["+"] = "done", ["*"] = "active", ["="] = "skipped" }
local function ReadParts(text)
	local parts, last = {}, 0
	text = type(text) == "string" and text:sub(1, 3000) or ""
	local quests = text:sub(1, 1) == "q"
	for sign, what in text:sub(2):gmatch(quests and "([-+*=])(~?%d+)" or "([-+*=])([^;]+)") do
		local name
		if quests then
			last = last + (what:sub(1, 1) == "~" and -1 or 1) * (tonumber(what:match("%d+")) or 0)
			-- A newer version can know quests that this one doesn't.
			name = ns.QUESTS[last] or "Quest " .. last
		else
			name = Text(what)
		end
		if name and #parts < 60 then
			parts[#parts + 1] = { id = quests and last or nil, name = name, state = MEANS[sign] }
		end
	end
	return #parts > 0 and parts or nil
end

function READ.progress(char, data)
	char.progress = {}
	for _, row in ipairs(Rows(data, 200)) do
		local name, icon, reset = Text(row[1]), Number(row[8]), Number(row[11])
		if name then
			char.progress[#char.progress + 1] = {
				name = name, key = Text(row[2]), group = Text(row[3], 20), state = STATES[row[4]] and row[4] or "none",
				step = Number(row[5], 1000), steps = Number(row[6], 1000), note = Text(row[7], 200), icon = icon > 0 and icon or nil, one = row[9] == 1 or nil,
				week = reset > 0 and Number(row[10], 1000) or nil, reset = reset > 0 and reset or nil,
				parts = ReadParts(row[12]),
			}
		end
	end
end

local function ReadTrees(data, sets)
	local trees = {}
	for _, row in ipairs(Rows(data, 10)) do
		local name = Text(row[2])
		if name then
			local tree = { id = Number(row[1]), name = name, spent = Number(row[3], 1000), talents = {} }
			local about = sets and type(row[4]) == "table" and row[4]
			if about then
				local icon = Number(about[3])
				tree.set, tree.active, tree.icon = math.max(Number(about[1], 10), 1), about[2] == 1 or nil, icon > 0 and icon or nil
			end
			for index = about and 5 or 4, math.min(#row, 63) do
				local talent = type(row[index]) == "table" and row[index] or {}
				local rank, entry, icon = Number(talent[4], 100), Number(talent[2]), Number(talent[6])
				if Text(talent[3]) and rank > 0 then
					tree.talents[#tree.talents + 1] = {
						id = Number(talent[1]), entry = entry, name = Text(talent[3]), rank = rank, max = math.max(Number(talent[5], 100), rank), icon = icon > 0 and icon or nil,
						x = Number(talent[7]), y = Number(talent[8]), about = ns.TalentText(entry, rank),
					}
				end
			end
			trees[#trees + 1] = tree
		end
	end
	return trees
end
function READ.talents(char, data)
	char.talents = ReadTrees(data, true)
end
function READ.legacy(char, data)
	char.legacy = ReadTrees(data)
end
function READ.reputation(char, data)
	char.reputation = {}
	for _, row in ipairs(Rows(data, 200)) do
		local name = Text(row[2])
		if name then
			char.reputation[#char.reputation + 1] = {
				id = Number(row[1]), name = name, group = Text(row[3]) or "", standing = math.max(Number(row[4], 8), 1), label = Text(row[5]) or "",
				value = Number(row[6], 1000000), most = Number(row[7], 1000000),
			}
		end
	end
end

function READ.experience(char, data)
	local row = Rows(data, 1)[1] or {}
	local most = Number(row[2], 1e8)
	char.experience = { now = Number(row[1], most), most = most, rested = Number(row[3], most * 3), resting = row[4] == 1 or nil }
end

function READ.quests(char, data)
	char.quests = {}
	for _, row in ipairs(Rows(data, 100)) do
		local id, name = Number(row[1]), Text(row[2])
		if id > 0 and name then
			local steps = {}
			for _, step in ipairs(Rows({ select(6, unpack(row)) }, 20)) do
				local text, most = Text(step[1], 200), Number(step[3], 1000000)
				if text then
					steps[#steps + 1] = { text = text, have = Number(step[2], most), most = most, done = step[4] == 1 or nil }
				end
			end
			char.quests[#char.quests + 1] = { id = id, name = name, level = Number(row[3], 1000), group = Text(row[4]), state = QUEST_STATES[row[5]] or "active", steps = steps }
		end
	end
end

function READ.pastquests(char, data)
	local ids, days, names, there, tomorrow = {}, {}, {}, {}, ns.Day() + 1
	local function add(id, day)
		if id > 0 and not there[id] and #ids < 10000 then
			there[id], ids[#ids + 1], days[id] = true, id, day
		end
	end
	for _, row in ipairs(Rows(data, 10000)) do
		local head = Number(row[1])
		if head == 0 then
			for index = 3, #row do
				add(Number(row[2], 100000000) * 100 + Number(row[index], 99))
			end
		elseif head == 1 then
			local id = Number(row[2])
			names[id] = there[id] and Text(row[3]) or nil
		elseif head > 10000 and head <= tomorrow then
			for index = 2, #row do
				add(Number(row[index]), head)
			end
		end
	end
	char.pastquests = { ids = ids, days = days, names = names }
end

function READ.history(char, data)
	local tomorrow = ns.Day() + 1
	char.history = {}
	for _, row in ipairs(Rows(data, 1000)) do
		local last, day = char.history[#char.history], Number(row[1])
		if day > 10000 and day <= tomorrow and (not last or day > last[1]) then
			char.history[#char.history + 1] = { day, Number(row[2], 1e10) }
		end
	end
end

function READ.challenges(char, data)
	local most = 0
	char.challenges = { points = 0, done = {} }
	for index, row in ipairs(Rows(data, 2000)) do
		if index == 1 then
			char.challenges.points, most = Number(row[2], 100000), Number(row[3], 100000)
		elseif Number(row[1]) > 0 then
			local day = Number(row[3])
			table.insert(char.challenges.done, { id = Number(row[1]), mine = row[2] == 1 or nil, day = row[2] == 1 and day > 10000 and day < 100000 and day or nil })
		end
	end
	char.challenges.most = most > 0 and most or nil
end

local GAME_FIELD = { gold = "money" }

-- Nobody else can say anything about the characters played on this account. A friend
-- can't either about those on the owner's other accounts.
local function IsMine(friend, guid)
	if ns.db.characters[guid] then
		return true
	elseif ns.IsOwn(friend) then
		return false
	end
	for _, source in ipairs(ns.shared and ns.shared.sources or {}) do
		if source.mine and source.characters[guid] then
			return true
		end
	end
	for _, other in ipairs(ns.db.friends) do
		if other ~= friend and ns.IsOwn(other) and other.characters[guid] then
			return true
		end
	end
	return false
end

local function Time(value)
	return math.min(Number(value, 1e11), GetServerTime())
end

-- When the copy of a part that is here was recorded, or nil without one.
local function HeldSince(char, part)
	local there = part == "info" and char.name or part ~= "info" and char[GAME_FIELD[part] or part]
	return there ~= nil and there ~= false and ns.PartTime(char, part) or nil
end

-- The outline says who and what is shared now. Anything else is dropped.
local function ReadOutline(friend, content)
	local parts, shared, listed = {}, {}, {}
	for _, part in ipairs(type(content.parts) == "table" and content.parts or {}) do
		if IS_PART[part] and not shared[part] then
			parts[#parts + 1], shared[part] = part, true
		end
	end
	for _, row in ipairs(Rows(content.characters, MOST_CHARACTERS)) do
		local guid = type(row[1]) == "string" and row[1]:match("^Player%-[%w%-]+$")
		if guid and #guid < 60 and not IsMine(friend, guid) then
			listed[guid] = true
			local char, at = friend.characters[guid] or {}, Time(row[3])
			char.unrecorded, char.private = {}, {}
			if not char.times then
				-- Saved by an older version, with one time for everything.
				char.times = {}
				for _, part in ipairs({ "info", unpack(PARTS) }) do
					char.times[part] = HeldSince(char, part)
				end
			end
			for _, part in ipairs(type(row[4]) == "table" and row[4] or {}) do
				if shared[part] then
					char.private[part] = true
				end
			end
			for _, part in ipairs(type(row[2]) == "table" and row[2] or {}) do
				-- Their other account may not know yet what this one recorded.
				if shared[part] and (HeldSince(char, part) or 0) <= at then
					char.unrecorded[part] = true
				end
			end
			for _, part in ipairs(PARTS) do
				if not shared[part] or char.private[part] or char.unrecorded[part] then
					char[GAME_FIELD[part] or part], char.times[part] = nil, nil
					if friend.sums[guid] then
						friend.sums[guid][part] = nil
					end
				end
			end
			char.at = math.max(at, char.at and char.at <= GetServerTime() + 300 and char.at or 0)
			friend.characters[guid] = char
			friend.sums[guid] = friend.sums[guid] or {}
		end
	end
	for _, guid in ipairs(type(content.keep) == "table" and content.keep or {}) do
		listed[guid] = true
	end
	for guid in pairs(friend.characters) do
		if not listed[guid] then
			friend.characters[guid], friend.sums[guid] = nil, nil
		end
	end
	friend.parts, friend.shared = parts, shared
	-- Recipes are kept once for all of their characters. Those nobody has any more go too.
	local known = {}
	for _, char in pairs(friend.characters) do
		for _, profession in ipairs(char.recipes or {}) do
			for key in pairs(profession.known) do
				known[key] = true
			end
		end
	end
	for key in pairs(friend.recipes) do
		if not known[key] then
			friend.recipes[key] = nil
		end
	end
end

-- The copy that is here, the way the owner's addon packs it.
local function PackAgain(friend, guid, part)
	local char = friend.characters[guid]
	local data = char[GAME_FIELD[part] or part]
	if part == "info" or part == "gold" or not data then
		return nil
	end
	local source = { characters = friend.characters, items = ns.db.items, recipes = friend.recipes }
	local entry = { key = guid, char = char, parts = { [part] = { data = data, source = source } } }
	if part == "mail" and ns.IsOwn(friend) then
		return PackMessages(entry.parts.mail)
	end
	return PACK[part](entry.parts[part], entry)
end

-- Puts a part together from the copy that is here and the rows that changed. Nil when
-- the outcome isn't exactly what the owner has.
local function Rebuild(friend, guid, part, sum, rows, base)
	if friend.sums[guid][part] ~= base then
		return nil
	end
	local old, new, index = PackAgain(friend, guid, part), {}, 1
	old = old and Flat(old)
	while old and index <= #rows and #new < 5000 do
		local row = rows[index]
		if type(row) == "table" then
			new[#new + 1] = row
			index = index + 1
		else
			local first, count = Number(row), Number(rows[index + 1])
			if first < 1 or count < 1 or first + count - 1 > #old then
				return nil
			end
			for place = first, first + count - 1 do
				new[#new + 1] = old[place]
			end
			index = index + 2
		end
	end
	local data = old and Unflat(new)
	return data and Checksum(C_EncodingUtil.SerializeCBOR(data)) == sum and data or nil
end

local function ReadUnits(friend, content)
	local missing = false
	for _, unit in ipairs(Rows(content, 1000)) do
		local guid, part, sum, data, at, base = unit[1], unit[2], Number(unit[3], 4294967296), unit[4], Time(unit[5]), unit[6]
		local char = friend.characters[guid]
		if char and READ[part] and type(data) == "table" and (part == "info" or (friend.shared and friend.shared[part] and not (char.private and char.private[part]))) then
			char.times = char.times or {}
			local held = HeldSince(char, part)
			if held and friend.sums[guid][part] == sum then
				-- Said twice.
				char.times[part] = math.max(at, held)
			elseif not held or at >= held then
				-- Someone's other account can have an older copy. Newer things stay.
				if base then
					data = Rebuild(friend, guid, part, sum, data, base)
				end
				if data then
					READ[part](char, data, friend)
					friend.sums[guid][part], char.times[part] = sum, at
					char.at = part ~= "history" and math.max(at, char.at or 0) or char.at
				else
					-- What is here stays until all of it comes again.
					friend.sums[guid][part], missing = nil, true
				end
			end
		end
	end
	if missing then
		SendHave(friend)
	end
	friend.at = GetServerTime()
	Tidy(friend)
	friend.recognized = Recognize(friend) or friend.recognized
end

local function ReadHave(friend, content)
	local have = {}
	for _, row in ipairs(Rows(content, MOST_CHARACTERS)) do
		local sums = {}
		for at = 2, math.min(#row, 40), 2 do
			sums[row[at]] = row[at + 1]
		end
		have[row[1] or 0] = sums
	end
	local peer = Peer(friend)
	if not friend.lost then
		-- The first time with this friend. Whatever they have that is unknown here is from
		-- before, when this addon had to start over.
		friend.lost = {}
		if (ns.db.born or 1) > 1 then
			for _, row in ipairs(Rows(content, MOST_CHARACTERS)) do
				if type(row[1]) == "string" and row[1]:match("^Player%-[%w%-]+$") and #row[1] < 60 then
					friend.lost[row[1]] = true
				end
			end
			friend.lost = ns.StillLost(friend)
		end
	end
	peer.have, peer.held, peer.outline, peer.checked = have, have, nil, nil
	ns.Push(friend)
end

-- ---- Friends, on every account of the owner

-- How one of the owner's accounts is told apart in the choices made here.
local function AccountKey(friend)
	local app = ns.AppAccount(friend)
	return app and app.key or "g" .. friend.mySecret
end

local function Parts(choice)
	local parts = {}
	for _, part in ipairs(PARTS) do
		parts[part] = type(choice) == "table" and choice[part] == true or nil
	end
	return parts
end

local function Listed(set)
	local list = {}
	for guid in pairs(set or {}) do
		list[#list + 1] = guid
	end
	table.sort(list)
	return list
end

local function Set(list)
	local set = {}
	for _, guid in ipairs(type(list) == "table" and list or {}) do
		if type(guid) == "string" and #guid < 60 then
			set[guid] = true
		end
	end
	return set
end

-- What one account shares: its own parts, true, false, or nil when undecided.
local function AsAccount(value)
	if type(value) == "table" then
		return Parts(value)
	end
	return type(value) == "boolean" and value or nil
end

-- Pairing is between people. The owner's accounts pass their friends on to each
-- other, with the keys that prove who they are, so nobody is added twice.
function ns.PassOnFriends(account)
	local key, list, removed = AccountKey(account), {}, {}
	for _, friend in ipairs(ns.db.friends) do
		if friend.kind ~= "own" then
			local choice = friend.choice
			list[#list + 1] = {
				added = friend.added, label = friend.label, last = friend.last, sheet = friend.sheet, changed = friend.changed or 0, linked = friend.linked,
				mySecret = friend.mySecret, theirSecret = friend.theirSecret, keys = friend.keys, parts = Parts(choice), auto = choice.auto, accountNames = choice.accountNames, whileHidden = choice.whileHidden,
				skip = Listed(choice.skip), seen = Listed(choice.seen), mine = AsAccount(ns.AccountChoice(choice, "me")), yours = AsAccount(choice.own[key]),
			}
		end
	end
	for secret, at in pairs(ns.db.removed) do
		removed[#removed + 1] = { secret, at }
	end
	table.sort(removed, function(a, b) return a[1] < b[1] end)
	local content = { list = list, removed = removed }
	local sum, peer = Checksum(C_EncodingUtil.SerializeCBOR(content)), Peer(account)
	if sum ~= peer.friends then
		peer.friends = sum
		Queue(account, "F", content)
	end
end

local function ReadFriends(account, content)
	if not ns.IsOwn(account) then
		return
	end
	local key, known, touched = AccountKey(account), {}, {}
	for _, row in ipairs(Rows(content.removed, 200)) do
		if type(row[1]) == "string" and row[1]:match("^%x+$") then
			ns.db.removed[row[1]] = math.max(Number(row[2]), ns.db.removed[row[1]] or 0)
		end
	end
	for index = #ns.db.friends, 1, -1 do
		local friend = ns.db.friends[index]
		if WasRemoved(friend) then
			RememberStop(friend)
			GoneOffline(friend)
			table.remove(ns.db.friends, index)
			peers[friend] = nil
		else
			for other in pairs(Secrets(friend)) do
				known[other] = friend
			end
		end
	end
	for _, row in ipairs(Rows(content.list, 100)) do
		local secret, added = row.mySecret, Text(row.added, 60)
		if added and type(secret) == "string" and secret:match("^%x+$") and #secret <= 32 and not ns.db.removed[secret] then
			local friend, changed = known[secret], Number(row.changed)
			if not friend and type(row.theirSecret) == "string" then
				-- One of the accounts lost its data and paired with them anew. They gave both the
				-- same secret, so it is one person. Both accounts settle on the same one of theirs.
				for _, other in ipairs(ns.db.friends) do
					if other.kind ~= "own" and other.theirSecret == row.theirSecret then
						friend, other.also = other, other.also or {}
						other.also[secret], other.also[other.mySecret] = true, true
						other.mySecret = secret < other.mySecret and secret or other.mySecret
						known[secret] = other
					end
				end
			end
			if not friend then
				local double = false
				for _, other in ipairs(ns.db.friends) do
					double = double or NamesOf(other)[Key(added)] ~= nil
				end
				if not double then
					friend = { added = added, mySecret = secret, linked = false, changed = -1, choice = { skip = {}, own = { me = false }, ask = true }, parts = {}, characters = {}, recipes = {}, sums = {} }
					table.insert(ns.db.friends, friend)
				end
			end
			if friend and not friend.theirSecret and row.theirSecret ~= friend.endedSecret and type(row.theirSecret) == "string" and row.theirSecret:match("^%x+$") and #row.theirSecret <= 32 then
				friend.theirSecret, friend.linked, friend.last = row.theirSecret, row.linked == true, Text(row.last, 60)
				touched[#touched + 1] = friend
			end
			if friend and not friend.ended and friend.kind ~= "own" then
				local had = friend.keys
				for index = 1, type(row.keys) == "table" and MOST_KEYS or 0 do
					local new = row.keys[index]
					if ns.IsHex(new, 32) and not HasKey(friend, new) and not (friend.endedKeys and friend.endedKeys[new]) then
						AddKey(friend, new)
						touched[#touched + 1] = friend
					end
				end
				if friend.broken and (not had and friend.keys or HasKey(friend, friend.broken.key)) then
					friend.broken = nil -- approved on the other account
				end
			end
			-- The latest choice counts, whichever account it was made on.
			if friend and changed > (friend.changed or 0) then
				local old, mine, yours = friend.choice, AsAccount(row.mine), AsAccount(row.yours)
				local choice = Parts(row.parts)
				choice.auto, choice.accountNames = row.auto == true or nil, row.accountNames == true or nil
				choice.whileHidden = row.whileHidden == true or nil
				choice.skip, choice.seen, choice.own, choice.ask = Set(row.skip), Set(row.seen), old.own, old.ask
				choice.own[key] = mine
				if yours ~= nil then
					choice.own.me, choice.ask = yours, nil
				end
				friend.choice, friend.changed, friend.label = choice, changed, Text(row.label, 40)
				friend.sheet = Text(row.sheet)
				touched[#touched + 1] = friend
			end
		end
	end
	for _, friend in ipairs(touched) do
		ns.ChoiceChanged(friend)
	end
	if #touched > 0 and ns.ShowOffer then
		ns.ShowOffer()
	end
end

local READERS = { O = ReadOutline, U = ReadUnits, D = ReadUnits, H = ReadHave, F = ReadFriends }

-- Long messages arrive in pieces, in order.
local function Repair(friend)
	local peer = Peer(friend)
	if not peer.repairing then
		peer.repairing = true
		C_Timer.After(10, function()
			peer.repairing = false
			if peer.online then
				SendHave(friend)
			end
		end)
	end
end

local function Collect(friend, kind, id, index, pieces, text)
	local peer = Peer(friend)
	local incoming = peer.incoming
	if incoming and incoming.id == id and incoming.kind == kind and index <= #incoming.parts and incoming.parts[index] == text then
		return -- the same piece twice
	end
	if index == 1 then
		if incoming then
			-- The end of the message before this one was lost.
			Repair(friend)
		end
		incoming = { kind = kind, id = id, pieces = pieces, parts = {} }
		peer.incoming = incoming
	end
	if not incoming or incoming.id ~= id or incoming.kind ~= kind or #incoming.parts ~= index - 1 or pieces > MOST_PIECES then
		-- Something was lost. Saying what arrived gets the rest sent again.
		peer.incoming = nil
		Repair(friend)
		return
	end
	incoming.parts[index] = text
	peer.progress = pieces > 5 and index < pieces and math.floor(100 * index / pieces) or nil
	if index < pieces then
		return
	end
	peer.incoming = nil
	local small = kind ~= kind:upper()
	local ok, content = pcall(function()
		local whole = table.concat(incoming.parts)
		return C_EncodingUtil.DeserializeCBOR(C_EncodingUtil.DecompressString(small and Undense(whole) or C_EncodingUtil.DecodeBase64(whole)))
	end)
	if ok and type(content) == "table" then
		local read, problem = pcall(READERS[kind:upper()], friend, content)
		if not read then
			ns.errors.sync = tostring(problem)
		end
	elseif small then
		-- Damaged on the way. Base64 is longer, but gets through anywhere.
		peer.queue[#peer.queue + 1] = "P:1"
		Repair(friend)
	end
	Changed()
end

local function Request(name)
	local key, count = Key(name), 0
	for _ in pairs(ns.db.requests) do
		count = count + 1
	end
	if ns.db.ignored[key] or ns.db.requests[key] or count >= MOST_REQUESTS then
		return
	end
	ns.db.requests[key] = name
	-- The next time the window opens, it opens on the answer.
	ns.unanswered = true
	ns.Print(name .. " wants to share characters with you. " .. ns.HowToOpen() .. " to answer.")
	Changed()
end

-- A key that waits for approval. Either their addon lost its data, or someone else has that
-- name now, or both paired before there were keys. Nothing is sent or read before the
-- owner approves. What they sent earlier stays here.
-- by: what vouches for them, such as { "sheet", "Pip" }. Without it the owner compares the code.
local function Break(friend, name, key, by)
	local first = not friend.broken
	friend.broken = { name = name, key = key, by = by and by[1], who = by and by[2] }
	local peer = Peer(friend)
	if peer.online and peer.name and Key(peer.name) == Key(name) then
		GoneOffline(friend)
	end
	if first then
		ns.unanswered = true
		ns.Print((IsOld(friend) and "Sharing with " .. ns.FriendName(friend) .. " is safer now, and has to be approved once. " or "The connection with " .. ns.FriendName(friend) .. " is broken. ")
			.. ns.HowToOpen() .. (by and " to approve it." or IsOld(friend) and " to compare the code." or " to compare the code and approve it again."))
	end
	if ns.ShowBroken then
		ns.ShowBroken()
	end
	Changed()
end

-- Whether someone waits for an answer on the Sharing page.
function ns.SharingWaits()
	for _, friend in ipairs(ns.db.friends) do
		if friend.broken then
			return true
		end
	end
	return next(ns.db.requests) ~= nil
end

-- From now on this key proves that it's them.
local function Approve(friend, name, key)
	AddKey(friend, key)
	friend.fresh, friend.last, friend.linked = key, name, true
	-- They have to hear about every character again, and say again whether this is their
	-- own account.
	friend.wasOwn = ns.IsOwn(friend) or friend.wasOwn
	friend.broken, friend.ended, friend.endedSecret, friend.told, friend.theirKind = nil, nil, nil, nil, nil
	GoneOffline(friend)
	ns.QueuePush()
end

-- key: the one whose code the owner saw, in case another came in just then.
function ns.Reconnect(friend, key)
	local broken = friend.broken
	if not broken or key and key ~= broken.key then
		return
	end
	Approve(friend, broken.name, broken.key)
	if MayTalk(friend) then
		Hello(friend, broken.name, Asking(friend))
	end
	ns.Greet(friend)
	Changed()
end

-- A new key that both sides have now. Returns whether it counts already.
local function Paired(friend, name, key, battle)
	if IsNew(friend) then
		AddKey(friend, key)
		friend.fresh = key
	elseif battle and not friend.ended and IsSame(friend, name, battle) then
		Approve(friend, name, key)
		ns.Print(ns.FriendName(friend) .. " is confirmed through Battle.net.")
	else
		-- Another Battle.net account than before is no help.
		Break(friend, name, key, battle and not friend.tags and { "battle", battle.name } or nil)
		return false
	end
	Remember(friend, battle)
	Changed()
	return true
end

-- They proved a key that came from the app. Returns whether that is enough.
local function Accept(friend, name, key)
	if HasKey(friend, key) then
		return true
	end
	for _, link in ipairs(Links(friend)) do
		if link.key == key then
			if not Vouches(link, friend) then
				Break(friend, name, key, { "sheet", link.person })
				return false
			elseif IsNew(friend) then
				AddKey(friend, key)
			else
				Approve(friend, name, key)
			end
			return true
		end
	end
	return false
end

local function Known(who)
	for _, friend in ipairs(ns.db.friends) do
		if friend == who then
			return true
		end
	end
	return false
end

-- Both proved it. Everything else starts here.
local function Begin(friend, name, quiet, new)
	if friend.broken and Key(friend.broken.name) == Key(name) then
		friend.broken = nil -- they have their data back
	end
	local peer = Peer(friend)
	-- A new greeting means a new start on their side, also after a crash.
	peer.name, peer.online, peer.heard, peer.here = name, true, GetTime(), nil
	peer.quiet = quiet or nil
	peer.have, peer.outline, peer.incoming, peer.queue = nil, nil, nil, {}
	peer.version, peer.ahead, peer.rows, peer.plain, peer.checked, peer.mended, peer.progress, peer.takesProgress, peer.takesDeeds, peer.takesLegacy, peer.takesTalents, peer.takesHistory, peer.takesExperience, peer.takesQuests = nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, nil
	peer.behind, peer.refused, peer.leaving = nil, nil, Owes(friend)
	serial = serial + 1
	peer.began = serial
	-- A key that was still being made isn't needed any more.
	offers[Bare(name)], replies[Bare(name)] = nil, nil
	friend.linked, friend.last, friend.fresh = true, name, nil
	for _, list in ipairs({ hellos, guesses }) do
		for index = #list, 1, -1 do
			if list[index].friend == friend then
				table.remove(list, index)
			end
		end
	end
	Remember(friend, Battle(function(_, _, guid)
		local char = guid and friend.characters[guid]
		return char ~= nil and char.name ~= nil and Key(ns.FullName(char)) == Key(name)
	end))
	peer.queue[1] = "I:2:" .. friend.mySecret
	if new then
		peer.queue[2] = "N:new"
	end
	SendKind(friend)
	SendVersion(friend)
	SendHave(friend)
	Changed()
end

-- since: when this side last asked. Both ask at the same time after logging in, and then
-- the second proof starts nothing anew.
local function Proven(who, name, quiet, since, new)
	if not Known(who) then
		-- Removed here, and now they hear it.
		who.heard = true
		Say(name, "X:1")
		return
	end
	local peer = Peer(who)
	if not (peer.online and peer.name and Key(peer.name) == Key(name) and (peer.began or 0) > since) then
		Begin(who, name, quiet, new)
	end
end

-- Someone with the right name and the wrong answer.
local function Refuse(who)
	if Known(who) then
		Peer(who).refused = true
		Changed()
	end
end

local GREET = {}
GREET["?"] = function(name, me, rest, kind)
	local number, list = rest:match("^(%x+):([%x,]*)$")
	if not ns.IsHex(number, 32) then
		return
	end
	local friend, wanted = FindFriend(name), {}
	for id in list:gmatch("%x+") do
		wanted[id] = true
	end
	-- "may" also takes sheets that the owner has to be asked about.
	local function fromApp(may)
		for _, link in ipairs(friend and Links(friend) or {}) do
			if (wanted[link.mine] or wanted[ns.KeyID(link.key)]) and (may or Vouches(link, friend)) then
				return friend, link.key
			end
		end
	end
	local who, key = fromApp(false)
	if not who then
		who, key = FindKey(wanted)
	end
	if not who then
		who, key = fromApp(true)
	end
	if who then
		if not key or Known(who) and not MayTalk(who) or not Known(who) and not MayStop(who) then
			return
		end
		serial = serial + 1
		local mine = ns.RandomHex()
		answers[Bare(name)] = { who = who, key = key, number = mine, theirs = number, quiet = kind == "q", serial = serial }
		Say(name, ("%s:2:%s:%s:%s:%s"):format(Known(who) and Quietly(who) and "a" or "!", number, mine, ns.KeyID(key), ns.Prove(key, "answer", number, mine, me, Bare(name))))
		return
	end
	if friend then
		serial = serial + 1
		Peer(friend).unproven = serial
	else
		for _, stop in pairs(ns.db.stopped) do
			if not stop.keys and not stop.heard and stop.names[Key(name)] then
				StopOld(name, stop)
				return
			end
		end
		if kind == "?" then
			Request(name)
		end
		return
	end
	if not MayTalk(friend) or Owes(friend) then
		return
	elseif list == "" and (friend.keys or friend.broken) then
		-- Sent before they had the key, or they lost it. If so, this makes them offer one.
		Hello(friend, name, Asking(friend))
	else
		local half = ns.RandomHex()
		local offer = { friend = friend, name = name, half = half, hash = ns.Hash(half), at = GetTime() }
		offers[Bare(name)] = offer
		local battle = friend.kind ~= "own" and OnBattleNet(name)
		if battle and SendBattle(battle.id, ("k:2:%s:%s"):format(offer.hash, number)) then
			offer.via = battle.id
			C_Timer.After(10, function()
				if offers[Bare(name)] == offer and Known(friend) and MayTalk(friend) then
					-- No answer. It wasn't them, or this game doesn't pass it on.
					offer.again, offer.at = true, GetTime()
					Say(name, "k:2:" .. offer.hash .. ":again")
				end
			end)
		else
			Say(name, "k:2:" .. offer.hash)
		end
	end
end
GREET.q = GREET["?"]

GREET["!"] = function(name, me, rest, kind)
	local number, theirs, id, proof = rest:match("^(%x+):(%x+):(%x+):(%x+)$")
	local ask = asks[Bare(name)]
	if not ask or ask.number ~= number or not ns.IsHex(theirs, 32) then
		return
	end
	local keys = KeysOf(ask.who)
	for _, link in ipairs(Known(ask.who) and Links(ask.who) or {}) do
		keys[#keys + 1] = link.key
	end
	for _, key in ipairs(keys) do
		if ns.KeyID(key) == id then
			if ns.Prove(key, "answer", number, theirs, Bare(name), me) ~= proof then
				Refuse(ask.who)
				return
			elseif Known(ask.who) and not MayTalk(ask.who) then
				return
			end
			asks[Bare(name)] = nil
			local new = Known(ask.who) and not HasKey(ask.who, key)
			if new and not Accept(ask.who, name, key) then
				return
			end
			Say(name, ("=:2:%s:%s"):format(theirs, ns.Prove(key, "confirm", number, theirs, me, Bare(name))))
			Proven(ask.who, name, kind == "a", ask.serial, new)
			return
		end
	end
end
GREET.a = GREET["!"]

GREET["="] = function(name, me, rest)
	local number, proof = rest:match("^(%x+):(%x+)$")
	local answer = answers[Bare(name)]
	if not answer or answer.number ~= number then
		return
	end
	answers[Bare(name)] = nil
	if ns.Prove(answer.key, "confirm", answer.theirs, number, Bare(name), me) ~= proof then
		Refuse(answer.who)
	elseif not Known(answer.who) then
		Proven(answer.who, name)
	elseif MayTalk(answer.who) then
		local new = not HasKey(answer.who, answer.key)
		if Accept(answer.who, name, answer.key) then
			Proven(answer.who, name, answer.quiet, answer.serial, new)
		end
	end
end

-- ---- Making a key

-- via: the Battle.net game account it came from, or nil for a whisper. It goes back the same way.
local function Back(name, via, text)
	if via then
		SendBattle(via, text)
	else
		Say(name, text)
	end
end

GREET.k = function(name, me, rest, _, via)
	local hash, again = rest:match("^(%x+)(.*)$")
	local friend, offer, reply = FindFriend(name), offers[Bare(name)], replies[Bare(name)]
	if not friend or not ns.IsHex(hash, 64) or not MayTalk(friend) or Owes(friend) then
		return
	end
	local peer = Peer(friend)
	if peer.online and peer.name and Key(peer.name) == Key(name) and peer.began > (peer.unproven or 0) then
		return -- from before they proved it another way
	elseif offer and GetTime() - offer.at < 60 then
		-- Both noticed at once. What began on Battle.net comes first, and then the first
		-- name's offer, on both sides.
		local mine, theirs = offer.via ~= nil, via ~= nil or again == ":again"
		if mine and not theirs or mine == theirs and me < Bare(name) then
			return
		end
	end
	offers[Bare(name)] = nil
	if not reply or reply.hash ~= hash or reply.friend ~= friend then
		reply = { friend = friend, hash = hash, half = ns.RandomHex(), name = name }
		replies[Bare(name)] = reply
	end
	-- The same offer can come both ways. Then either goes on.
	if via then
		reply.via = via
	else
		reply.whispered = true
	end
	Back(name, via, ("r:2:%s:%s"):format(hash:sub(1, 16), reply.half))
end

local function NewKey(first, second)
	return ns.Hash("key\n" .. first .. "\n" .. second):sub(1, 32)
end

local function Account(via)
	return via and Battle(function(id) return id == via end)
end

GREET.r = function(name, _, rest, _, via)
	local hash, half = rest:match("^(%x+):(%x+)$")
	local offer = offers[Bare(name)]
	if not offer or offer.via ~= via and not (offer.again and not via) or offer.hash:sub(1, 16) ~= hash or not ns.IsHex(half, 32) or not Known(offer.friend) then
		return
	end
	offers[Bare(name)], replies[Bare(name)] = nil, nil
	Back(name, via, "s:2:" .. offer.half)
	if Paired(offer.friend, name, NewKey(offer.half, half), Account(via)) and MayTalk(offer.friend) then
		Hello(offer.friend, name, Asking(offer.friend))
	end
end

GREET.s = function(name, _, half, _, via)
	local reply = replies[Bare(name)]
	if not reply or reply.via ~= via and not (reply.whispered and not via) or not ns.IsHex(half, 32) or ns.Hash(half) ~= reply.hash or not Known(reply.friend) then
		return
	end
	replies[Bare(name)], offers[Bare(name)] = nil, nil
	if Paired(reply.friend, name, NewKey(half, reply.half), Account(via)) and via and MayTalk(reply.friend) then
		-- Battle.net can be slower than the whisper that the other side sends next.
		Hello(reply.friend, name, Asking(reply.friend))
	end
end

-- Only for making a key. Everything else is whispered. Whoever plays the character that was
-- asked knows its number, and nobody else does.
local function ReceivedBattle(prefix, text, _, from)
	prefix, text, from = ns.Clean(prefix), ns.Clean(text), ns.Clean(from)
	if prefix ~= PREFIX or type(text) ~= "string" or type(from) ~= "number" or not ns.db or not MyName() then
		return
	end
	local step, rest = text:match("^([krs]):2:(.*)$")
	local name
	if step == "k" then
		local hash, number = rest:match("^(%x+):(%x+)$")
		for _, ask in pairs(asks) do
			if ask.number == number and Known(ask.who) then
				name, rest = ask.name, hash
			end
		end
	elseif step == "r" then
		for key, offer in pairs(offers) do
			name = offer.via == from and key or name
		end
		name = name and offers[name].name
	elseif step == "s" then
		for _, reply in pairs(replies) do
			name = reply.via == from and reply.name or name
		end
	end
	if name then
		GREET[step](name, Bare(MyName()), rest, step, from)
	end
end

-- They stopped sharing. What they sent goes.
local function Ended(friend)
	friend.ended, friend.endedSecret, friend.theirSecret = true, friend.theirSecret, nil
	friend.endedKeys = friend.endedKeys or {}
	for _, key in ipairs(friend.keys or {}) do
		friend.endedKeys[key] = true
	end
	friend.keys, friend.fresh, friend.broken = nil, nil, nil
	Forget(friend)
	GoneOffline(friend)
end

-- An addon from before there were keys.
local function GreetedOld(name, kind, secret, theirSecret)
	local stop = ns.db.stopped[secret]
	local friend = FindFriend(name)
	if friend then
		local peer = Peer(friend)
		if not ns.IsConnected(friend) and not peer.behind and MayTalk(friend) then
			peer.behind = true
			Hello(friend, name, Asking(friend)) -- tells their addon that there is a newer one
			Changed()
		end
	elseif stop then
		-- That secret is worth nothing here any more, so it can go back to whoever sent it.
		if kind ~= "!" and MayStop(stop) then
			Say(name, ("!:1:%s:%s"):format(theirSecret, secret))
			Say(name, "X:1")
		end
	elseif kind == "?" then
		Request(name)
	end
end

local function Received(prefix, text, channel, sender)
	prefix, text, sender = ns.Clean(prefix), ns.Clean(text), ns.Clean(sender)
	if prefix ~= PREFIX or channel ~= "WHISPER" or not text or not sender or not ns.db then
		return
	end
	local test = text:match("^T:(%d+)$")
	if test then
		ns.TestArrived(test, Bare(sender) == Bare(MyName()))
		return
	end
	-- Forever sends plain full names. Elsewhere a realm can follow.
	local name = sender:gsub("|", ""):gsub("%-[^%-]*$", "")
	local kind, secret, theirSecret = text:match("^([?!qa]):1:(%x*):(%x+)$")
	if kind then
		if #theirSecret <= 32 then
			GreetedOld(name, kind, secret, theirSecret)
		end
		return
	end
	local step, rest = text:match("^(.):2:(.*)$")
	if step and GREET[step] then
		if MyName() then
			GREET[step](name, Bare(MyName()), rest, step)
		end
		return
	elseif text == "x:2" then
		-- Removed there before there were keys. Nobody has to prove that.
		local friend = FindFriend(name)
		if friend and IsOld(friend) then
			Ended(friend)
		end
		return
	end
	-- A greeting this version can't read yet: they have a much newer addon.
	if (tonumber(text:match("^[?!]:(%d%d?):")) or 2) > 2 then
		local friend = FindFriend(name)
		if friend then
			Peer(friend).ahead = true
			ns.SawVersion(nil)
			Changed()
		end
		return
	end
	for _, friend in ipairs(ns.db.friends) do
		local peer = Peer(friend)
		if friend.linked and peer.online and peer.name and Key(peer.name) == Key(name) and MayTalk(friend) then
			peer.heard = GetTime()
			if text == "X:1" then
				Ended(friend)
			elseif text:find("^I:2:") then
				local id = text:sub(5)
				if id:find("^%x+$") and #id <= 32 and friend.theirSecret ~= id then
					friend.theirSecret = id
					ns.QueuePush()
				end
			elseif text == "B:1" then
				GoneOffline(friend)
				-- They may be playing on their other account as well.
				C_Timer.After(5, function()
					if friend.linked and not Peer(friend).online then
						ns.Greet(friend)
					end
				end)
			elseif ns.VersionNumber(text:match("^V:(.*)$") or "") then
				peer.version = text:sub(3)
				if not peer.quiet then
					ns.SawVersion(peer.version)
				end
				Changed()
			elseif text:find("^N:close=") then
				if peer.version and not peer.quiet then
					ns.SawCloseBefore(peer.version, text:sub(9))
				end
			elseif text == "N:new" then
				friend.told = nil -- they started over, and know none of the characters here
			elseif text == "C:1" then
				peer.rows = true
			elseif text == "N:progress" then
				peer.takesProgress = true
			elseif text == "N:deeds" then
				peer.takesDeeds = true
			elseif text == "N:legacy" then
				peer.takesLegacy = true
			elseif text == "N:talents" then
				peer.takesTalents = true
			elseif text == "N:history" then
				peer.takesHistory = true
			elseif text == "N:experience" then
				peer.takesExperience = true
			elseif text == "N:quests" then
				peer.takesQuests = true
			elseif text == "N:here" then
				peer.here = true
			elseif text == "P:1" then
				if not peer.plain then
					peer.plain = true
					SendHave(friend)
				end
			elseif text:match("^E:%d+$") then
				-- Once for each state, in case the two keep different copies for a reason.
				local digest = tonumber(text:sub(3))
				if digest ~= Digest(friend.sums) and digest ~= peer.mended then
					peer.mended = digest
					SendHave(friend)
				end
			elseif text == "K:1:own" or text == "K:1:friend" then
				local was = ns.IsOwn(friend)
				friend.theirKind, friend.wasOwn = text:sub(5), nil
				if ns.IsHidden() and not MayTalk(friend) then
					-- Not an own account any more, so they don't get to see this one either.
					goodbyes[#goodbyes + 1] = peer.name
					GoneOffline(friend)
					SayGoodbye()
				end
				if ns.IsOwn(friend) ~= was then
					ns.ChoiceChanged(friend)
				end
				Changed()
			else
				local type, id, index, pieces, piece = text:match("^([OUHFouhfDd]):(%d+):(%d+):(%d+):(.*)$")
				if type then
					Collect(friend, type, tonumber(id), tonumber(index), tonumber(pieces), piece)
				end
			end
			return
		end
	end
end

-- ---- What the window shows

function ns.FriendStatus(friend)
	local peer, name = Peer(friend), ns.FriendName(friend)
	if ns.IsHidden() then
		if StaysInTouch(friend) and MayTalk(friend) then
			return peer.online and "Connected. You appear offline, but your own accounts stay in sync." or "Offline." .. (friend.at and (" Last update " .. ns.Ago(friend.at) .. ".") or "")
		elseif not MayTalk(friend) then
			return "You appear offline, so nothing is sent or received. It goes on once you are online again."
		elseif not peer.have then
			return "You appear offline. They get your changes with addon 0.24.0 or newer."
		end
		return "You appear offline to them too. They still get your changes."
	elseif not ns.IsOwn(friend) and friend.sheet and not ns.Choice(friend) then
		return "The sheet you chose isn't there any more. Nothing is sent until you choose again."
	elseif Owes(friend) or not MayTalk(friend) then
		return "Paused: you don't share the character you're playing now."
	elseif friend.broken and not ns.IsConnected(friend) then
		return IsOld(friend) and "Waiting for your approval. Nothing is sent or received until then." or "Broken. Nothing is sent or received until you approve this connection again."
	elseif friend.ended then
		return name .. " stopped sharing with you, so neither of you gets anything from the other."
	elseif peer.ahead and not ns.IsConnected(friend) then
		return "Their addon is too new for yours. Update yours to share with them."
	elseif peer.refused and not ns.IsConnected(friend) then
		return "Someone with their name couldn't prove that it's them, so nothing is sent."
	elseif peer.behind and not ns.IsConnected(friend) then
		return "Their addon is too old for the new safety check. Sharing goes on once they update it."
	elseif friend.fresh and not ns.IsConnected(friend) then
		return "Waiting for " .. name .. " to approve you. The code is " .. ns.KeyCode(friend.fresh) .. ". Tell them outside the game, so they know it's you."
	elseif IsOld(friend) then
		return "Waiting. Sharing has a new safety check, and you both approve each other once. You both need the newest addon and have to be online."
	elseif not friend.linked and friend.kind == "own" then
		return "Waiting. On the other account, add " .. (MyName() or "this character") .. ". Both accounts have to be online."
	elseif not friend.linked then
		return "Waiting. " .. name .. " has to add " .. (MyName() or "your character") .. " too, or approve you again after a reinstall. You both have to be online."
	elseif not ns.IsConnected(friend) then
		return "Offline." .. (friend.at and (" Last update " .. ns.Ago(friend.at) .. ".") or "")
	elseif #peer.queue > 5 then
		return ("Connected. Sending, %d%% done."):format(math.floor(100 - 100 * #peer.queue / math.max(peer.total or 1, #peer.queue)))
	elseif peer.progress then
		return ("Connected. Receiving, %d%% done."):format(peer.progress)
	end
	if friend.kind == "own" and not ns.IsOwn(friend) then
		return "Connected. On the other account, choose “My other account” for " .. (MyName() or "this character") .. " too."
	end
	local theirs = peer.version and ns.VersionNumber(peer.version)
	local ours = ns.VersionNumber(ns.changed)
	if theirs and theirs ~= ours then
		local newer = theirs > ours
		return ("Connected. Their addon is %s (%s), so something new may be missing until %s is updated."):format(newer and "newer than yours" or "older than yours", peer.version, newer and "yours" or "theirs")
	end
	return "Connected. Changes are sent as they happen."
end

function ns.IsConnected(friend)
	return Peer(friend).online == true and not Peer(friend).quiet
end

-- Whether a character is the one being played right now. A friend is only online here
-- while playing someone they share, so this tells nothing about the others.
function ns.IsPlaying(entry)
	local me = ns.Character()
	if me and entry.mine and entry.key == me.guid then
		return not ns.IsHidden()
	end
	local peer = entry.friend and Peer(entry.friend)
	return peer ~= nil and ns.IsConnected(entry.friend) and peer.name ~= nil and Key(peer.name) == Key(ns.FullName(entry.char))
end

-- The WoW accounts a choice can be made for, once there is more than one.
function ns.MyAccounts()
	local accounts, seen = {}, {}
	for _, entry in ipairs(ns.MyEntries()) do
		local key = entry.accountKey
		if key and not seen[key] then
			seen[key] = true
			accounts[#accounts + 1] = { key = key, name = entry.account or "This account" }
		end
	end
	return #accounts > 1 and accounts or {}
end

-- The owner chose something for this friend.
function ns.Chose(friend)
	friend.changed = math.max(GetServerTime(), (friend.changed or 0) + 1)
	ns.QueuePush()
	ns.ChoiceChanged(friend)
end

-- What still waits to be sent was packed before the choice. Nothing of it may go out now.
local function DropWaiting(peer)
	local left, dropped = {}, false
	for _, text in ipairs(peer.queue) do
		if text:find("^[OoUuDd]:") then
			dropped = true
		else
			left[#left + 1] = text
		end
	end
	if dropped then
		-- It isn't known how much of it arrived, so they get everything that is shared now.
		peer.queue, peer.have, peer.outline, peer.total = left, {}, nil, #left
	end
end

-- After a different choice: whoever can't be reached now is caught up later.
function ns.ChoiceChanged(friend)
	local peer = Peer(friend)
	if ns.IsHidden() and not MayTalk(friend) then
		if peer.online and peer.name then
			goodbyes[#goodbyes + 1] = peer.name
			SayGoodbye()
		end
		GoneOffline(friend)
	elseif peer.online then
		-- Hiding the character being played still has to be passed on, once.
		peer.leaving = Owes(friend) or not MayTalk(friend)
		DropWaiting(peer)
		ns.Push(friend)
	else
		GoneOffline(friend)
		ns.Greet(friend)
	end
	Changed()
end

-- ---- Events

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
	if event == "CHAT_MSG_ADDON" then
		receiving = true
		Received(...)
		receiving = false
	elseif event == "BN_CHAT_MSG_ADDON" then
		ReceivedBattle(...)
	elseif event == "CHAT_MSG_SYSTEM" then
		Heard((...))
	elseif event == "BN_INFO_CHANGED" or event == "BN_CONNECTED" or event == "BN_DISCONNECTED" then
		CheckPresence()
	elseif event == "PLAYER_CAMPING" or event == "PLAYER_QUITING" then
		Leaving()
	elseif event == "PLAYER_LOGOUT" then
		CheckPresence()
		-- Saying goodbye matters more.
		local ok, problem = pcall(LastWords)
		if not ok then
			ns.errors.sync = tostring(problem)
		end
		for _, name in ipairs(goodbyes) do
			Send(name, "B:1")
		end
		for _, friend in ipairs(ns.db and ns.db.friends or {}) do
			local peer = Peer(friend)
			if peer.online and peer.name and MayTalk(friend) then
				Send(peer.name, "B:1")
			end
			GoneOffline(friend)
		end
	elseif event == "PLAYER_ENTERING_WORLD" then
		local isLogin, isReload = ...
		if isLogin or isReload then
			arriving = GetTime() + 60
			local function arrive()
				if Unsure() then
					C_Timer.After(5, arrive)
					return
				end
				CheckPresence()
				for _, friend in ipairs(ns.db.friends) do
					ns.Greet(friend)
				end
				SayStops()
				if ns.ShowOffer then
					ns.ShowOffer()
					ns.ShowBroken()
				end
			end
			-- Late enough for the character's own scan to be in.
			C_Timer.After(8, arrive)
		end
	end
end)
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix and C_EncodingUtil then
	C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
	frame:RegisterEvent("CHAT_MSG_ADDON")
	frame:RegisterEvent("PLAYER_LOGOUT")
	frame:RegisterEvent("PLAYER_ENTERING_WORLD")
	frame:RegisterEvent("CHAT_MSG_SYSTEM")
	for _, event in ipairs({ "BN_CHAT_MSG_ADDON", "BN_INFO_CHANGED", "BN_CONNECTED", "BN_DISCONNECTED", "PLAYER_CAMPING", "PLAYER_QUITING" }) do
		pcall(frame.RegisterEvent, frame, event)
	end
	C_Timer.NewTicker(LOOK, LookAgain)
	-- In case the game doesn't mention a change.
	C_Timer.NewTicker(10, CheckPresence)
end

-- Trying a friend who is offline makes the game say so in chat, once per message.
-- Hidden for names this addon tried, unless the player just whispered them too.
if ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter and NOT_FOUND then
	ChatFrameUtil.AddMessageEventFilter("CHAT_MSG_SYSTEM", function(_, _, text)
		local name = NotFound(text)
		return name ~= nil and not Within(whispered, name, 10)
	end)
	if hooksecurefunc and C_ChatInfo and C_ChatInfo.SendChatMessage then
		hooksecurefunc(C_ChatInfo, "SendChatMessage", function(_, kind, _, target)
			kind, target = ns.Clean(kind), ns.Clean(target)
			if type(kind) == "string" and kind:upper() == "WHISPER" and type(target) == "string" then
				whispered[Squeeze(target)] = GetTime()
			end
		end)
	end
end
