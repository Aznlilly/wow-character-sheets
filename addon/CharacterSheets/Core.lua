-- Core: saved data, shared helpers and the event wiring.
local ADDON, ns = ...

ns.version = "0.33.1"
-- The last version that changed the addon. The app and the addon share one version, so a
-- new one can bring the same addon, and nobody has to hear of that or type /reload.
-- `versions check` sets it.
ns.changed = "0.33.1"
-- Coming from a version before this one, the game has to be closed for the update:
-- it brought new files or pictures. `versions check` sets it. For anything later a
-- /reload is enough.
ns.closeBefore = "0.31.0"
ns.schema = 1 -- how the saved data is laid out
-- What brings older saved data up to date: ns.upgrades[1] turns layout 1 into 2,
-- and so on. Whoever raises ns.schema adds a step here. The companion app reads the
-- same data, so its SCHEMA has to follow.
ns.upgrades = {}

ns.errors = {}

function ns.Print(msg)
	-- Commands are written `/reload`. "|W" keeps them in one piece at the end of a line.
	print("|cff7fd4ffCharacter Sheets|r: " .. msg:gsub("`(/%a+)`", "|W|cffffd200%1|r|w"))
end

-- The game hides some values from addons in combat. Never save or compare those.
function ns.Clean(value)
	if issecretvalue and issecretvalue(value) then
		return nil
	end
	return value
end

local function Copy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, inside in pairs(value) do
		copy[key] = Copy(inside)
	end
	return copy
end

-- Returns the saved data in today's layout. When that isn't possible, it returns
-- something to work with for now, and what is saved stays exactly as it was.
local function Upgraded(saved)
	local from = saved.schema or 1
	-- The game read this folder while the companion app was replacing it. The app goes
	-- from the last file to the first, so if anything is mixed, these two differ.
	if ns.lastFile ~= ns.version then
		ns.keptAside = "mixed"
		return {}
	elseif from == ns.schema then
		return saved
	elseif from > ns.schema then
		ns.keptAside = "newer"
		return {}
	end
	-- On a copy, so a step that fails halfway can't leave a mix.
	local copy = Copy(saved)
	for schema = from, ns.schema - 1 do
		local ok, problem = pcall(ns.upgrades[schema], copy)
		if not ok then
			ns.keptAside, ns.errors.saved = "failed", tostring(problem)
			return {}
		end
	end
	copy.schema = ns.schema
	return copy
end

-- Friends without a name or a secret can't be reached. Anyone else stays, but gets
-- nothing where the choice made for them is gone.
local function Mend(db)
	local friends = {}
	for _, friend in pairs(db.friends) do
		if type(friend) == "table" and type(friend.added) == "string" and type(friend.mySecret) == "string" then
			for _, name in ipairs({ "parts", "characters", "recipes", "sums" }) do
				friend[name] = type(friend[name]) == "table" and friend[name] or {}
			end
			for guid, char in pairs(friend.characters) do
				if type(char) ~= "table" then
					friend.characters[guid], friend.sums[guid] = nil, nil
				elseif type(friend.sums[guid]) ~= "table" then
					friend.sums[guid] = {}
				end
			end
			if type(friend.choice) ~= "table" then
				friend.choice = { own = { me = false } }
			end
			for _, name in ipairs({ "skip", "own" }) do
				friend.choice[name] = type(friend.choice[name]) == "table" and friend.choice[name] or {}
			end
			local keys = {}
			for _, key in ipairs(type(friend.keys) == "table" and friend.keys or {}) do
				keys[#keys + 1] = ns.IsHex(key, 32) and key or nil
			end
			friend.keys = #keys > 0 and keys or nil
			-- Before there were keys it had none, and then they make one.
			if type(friend.broken) ~= "table" or type(friend.broken.name) ~= "string" or not ns.IsHex(friend.broken.key, 32) then
				friend.broken = nil
			end
			friend.tags = type(friend.tags) == "table" and next(friend.tags) and friend.tags or nil
			if not ns.IsHex(friend.fresh, 32) then
				friend.fresh = nil
			end
			friends[#friends + 1] = friend
		end
	end
	db.friends = friends
end

local function InitDB()
	if type(CharacterSheetsDB) ~= "table" then
		ns.isNew = true
		CharacterSheetsDB = {}
	end
	local savedBy = CharacterSheetsDB.addonVersion
	local db = Upgraded(CharacterSheetsDB)
	if not ns.keptAside then
		-- What is saved is still from the version before, unless only the number is new.
		local saved, this = ns.VersionNumber(savedBy), ns.VersionNumber(ns.version)
		ns.justUpdated = savedBy ~= nil and not (saved and this and saved >= ns.VersionNumber(ns.changed) and saved <= this) and savedBy ~= ns.version
		CharacterSheetsDB = db
	end
	db.schema = db.schema or ns.schema
	db.addonVersion = ns.version
	-- When this saved data began. The companion app, and friends' addons, can tell by it that
	-- it started over, such as after a reinstall. 1 is from before this was recorded.
	db.born = db.born or ns.isNew and GetServerTime() or 1
	-- Files can come back incomplete. Whatever doesn't have the right shape starts empty.
	for _, name in ipairs({ "characters", "items", "recipes", "tooltips", "settings", "friends", "requests", "ignored", "removed", "stopped", "sheetAdds" }) do
		db[name] = type(db[name]) == "table" and db[name] or {}
	end
	for guid, char in pairs(db.characters) do
		if type(char) ~= "table" then
			db.characters[guid] = nil
		else
			char.guid, char.scanned = char.guid or guid, type(char.scanned) == "table" and char.scanned or {}
		end
	end
	ns.db = db
	Mend(db)
	for _, friend in ipairs(db.friends) do
		-- From before new characters had to be added: all there are were shared.
		if not friend.choice.seen then
			ns.MarkSeen(friend.choice)
		end
	end
	ns.DropWrongKeys()
	ns.StartHistories()
end

-- Why the saved data isn't in use.
function ns.AsideText()
	if ns.keptAside == "mixed" then
		return "This addon was being updated just as the game loaded it. Type `/reload` to finish."
	end
	return ns.keptAside == "newer" and "Your characters were saved by a newer version of this addon. Update it to see them."
		or "Your saved characters couldn't be brought up to date with this version of the addon."
end

-- Characters are keyed by GUID, because first names are not unique in Forever.
function ns.Character()
	if not ns.db then
		return nil
	end
	local guid = ns.Clean(UnitGUID("player"))
	if not guid then
		return nil
	end
	local char = ns.db.characters[guid]
	if not char then
		char = { guid = guid, scanned = {} }
		ns.db.characters[guid] = char
	end
	return char
end

-- Runs a scan and stamps when it succeeded. An error is kept for the status
-- window, so one broken scan can't stop the others.
local leaving = false -- between two places, or logging out
local current = {} -- section -> the character it was recorded for in this session
function ns.Run(section)
	local char = not leaving and ns.Character()
	if not char then
		return
	end
	local level = char.level
	local ok, result = pcall(ns.scans[section], char)
	if not ok then
		ns.errors[section] = tostring(result)
	else
		ns.errors[section] = nil
		if result then
			char.scanned[section] = GetServerTime()
			current[section] = char.guid
			ns.QueuePush(char.level ~= level and "level" or section)
		end
	end
	if ns.RefreshWindow then
		ns.RefreshWindow()
	end
end

-- Several events often fire together, so wait briefly and scan once.
local pending = {}
function ns.Queue(section, delay)
	if pending[section] then
		return
	end
	pending[section] = true
	C_Timer.After(delay or 0.5, function()
		pending[section] = nil
		ns.Run(section)
	end)
end

local handlers = {}

function handlers.ADDON_LOADED(name)
	if name == ADDON then
		InitDB()
		ns.CheckVersion()
		ns.CreateMinimapButton()
		ns.RegisterOptions()
	end
end

-- The answer comes with UPDATE_INSTANCE_INFO.
local function AskRaids()
	if RequestRaidInfo then
		RequestRaidInfo()
	end
end

function handlers.PLAYER_ENTERING_WORLD()
	leaving = false
	ns.Queue("character", 2)
	ns.Queue("gear", 2)
	ns.Queue("experience", 2)
	ns.Queue("bags", 2)
	ns.Queue("professions", 3)
	ns.Queue("progress", 4)
	ns.Queue("talents", 4)
	ns.Queue("legacy", 4)
	ns.Queue("reputation", 5)
	ns.Queue("challenges", 6)
	ns.Queue("quests", 5)
	ns.Queue("pastquests", 7)
	AskRaids()
	if not ns.learning then
		ns.learning = true
		C_Timer.After(20, ns.LearnClasses)
	end
	if ns.keptAside and not ns.toldAside then
		ns.toldAside = true
		C_Timer.After(5, function() ns.Print(ns.AsideText() .. " Nothing was lost, but nothing new is saved either.") end)
	end
	if ns.isNew then
		ns.isNew = nil
		C_Timer.After(5, function() ns.Print("Ready. " .. ns.HowToOpen() .. " to see your characters.") end)
	end
end

function handlers.PLAYER_REGEN_DISABLED()
	ns.HoldUpdate()
	ns.HoldBroken()
end
function handlers.PLAYER_REGEN_ENABLED()
	ns.ShowBroken()
	ns.TellAgain()
end
function handlers.PLAYER_LEVEL_UP()
	ns.Queue("character", 1)
	ns.Queue("experience", 1)
end
-- Every kill changes it, and every change goes to friends, so wait a while. Outside an
-- inn or a city logging out takes 20 seconds, so nothing is lost. Inside it is instant.
local function Experienced() ns.Queue("experience", IsResting() and 1 or 10) end
handlers.PLAYER_XP_UPDATE, handlers.UPDATE_EXHAUSTION, handlers.PLAYER_UPDATE_RESTING = Experienced, Experienced, Experienced
function handlers.PLAYER_MONEY() ns.Queue("character", 0.1) end
function handlers.PLAYER_GUILD_UPDATE() ns.Queue("character", 1) end
function handlers.PLAYER_EQUIPMENT_CHANGED() ns.Queue("gear") end
function handlers.QUEST_ACCEPTED()
	ns.Queue("progress", 1)
	ns.Queue("quests", 1)
end
function handlers.QUEST_TURNED_IN(id)
	ns.Queue("progress", 1)
	ns.Queue("quests", 1)
	id = ns.Clean(id)
	if id then
		ns.HandedIn(id)
	end
end
-- Handed in or abandoned. An abandoned one simply leaves the log, and what it would
-- have skipped counts again.
function handlers.QUEST_REMOVED()
	ns.Queue("progress", 1)
	ns.Queue("quests", 1)
end
-- This comes with most kills, and often for no reason.
function handlers.QUEST_LOG_UPDATE() ns.Queue("quests", 3) end
function handlers.UPDATE_INSTANCE_INFO() ns.Queue("progress", 1) end
function handlers.BOSS_KILL() C_Timer.After(5, AskRaids) end
function handlers.UPDATE_FACTION()
	ns.Queue("progress", 10)
	-- Every kill can change it, and every change goes to friends.
	ns.Queue("reputation", 20)
end
local function TalentsChanged()
	ns.Queue("talents", 1)
	ns.Queue("legacy", 1)
end
handlers.TRAIT_CONFIG_UPDATED = TalentsChanged
handlers.TRAIT_CONFIG_LIST_UPDATED = TalentsChanged
handlers.PLAYER_TALENT_UPDATE = TalentsChanged
handlers.ACTIVE_TALENT_GROUP_CHANGED = TalentsChanged
handlers.ACTIVE_COMBAT_CONFIG_CHANGED = TalentsChanged
function handlers.ACHIEVEMENT_EARNED() ns.Queue("challenges", 2) end
-- This comes with every kill, and only the steps of a challenge can be new.
function handlers.CRITERIA_UPDATE() ns.Queue("challengeSteps", 60) end
function handlers.MAJOR_FACTION_RENOWN_LEVEL_CHANGED() ns.Queue("challenges", 2) end
function handlers.SKILL_LINES_CHANGED()
	ns.Queue("professions", 1)
	ns.Queue("progress", 3)
end

-- Bank contents are only readable while the bank is open, so these scans run
-- immediately instead of being queued.
function handlers.BANKFRAME_OPENED()
	ns.bankOpen = true
	ns.Run("bank")
	-- Contents can arrive a moment after the window does.
	C_Timer.After(1, function()
		if ns.bankOpen then
			ns.Run("bank")
		end
	end)
end

function handlers.BANKFRAME_CLOSED() ns.bankOpen = false end

local function BankChanged()
	if ns.bankOpen then
		ns.Run("bank")
	end
end
handlers.PLAYERBANKSLOTS_CHANGED = BankChanged
handlers.BANK_TABS_CHANGED = BankChanged

function handlers.BAG_UPDATE_DELAYED()
	ns.Queue("bags")
	-- After the bags, because it looks for keys in them.
	ns.Queue("progress", 3)
	BankChanged()
end

-- Fires once the server has sent the inbox. MAIL_SHOW is too early: the inbox
-- still looks empty then.
function handlers.MAIL_INBOX_UPDATE() ns.Queue("mail", 0.3) end

function handlers.TRADE_SKILL_LIST_UPDATE() ns.Queue("recipes") end

function handlers.GET_ITEM_INFO_RECEIVED(itemID, success)
	if success and ns.waitingItems[itemID] then
		ns.RememberItem(itemID)
	end
	local links = success and ns.waitingTooltips[itemID]
	if links then
		ns.waitingTooltips[itemID] = nil
		for link in pairs(links) do
			ns.RememberTooltip(itemID, link)
		end
	end
end

function handlers.PLAYER_LEAVING_WORLD()
	leaving, ns.bankOpen = true, false
end

-- Never read anything here: while logging out the game answers that there is no
-- gold, which would replace what is saved. Every change was recorded when it
-- happened, so all that's left is to say that it was still true just now.
function handlers.PLAYER_LOGOUT()
	leaving = true
	local char = ns.Character()
	for _, section in ipairs({ "character", "gear", "bags", "progress", "talents", "reputation", "legacy", "challenges", "experience", "quests", "pastquests" }) do
		-- What still waits to be read could have changed.
		if char and current[section] == char.guid and not pending[section] then
			if section == "character" then
				-- Midnight can have passed since the gold was last read.
				ns.CloseDay(char)
				char.goldDay = ns.Day()
			end
			char.scanned[section] = GetServerTime()
		end
	end
	ns.ForgetUnusedTooltips()
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
	handlers[event](...)
end)

ns.missingEvents = {}
for event in pairs(handlers) do
	-- Registering an event the client doesn't know raises an error.
	if not pcall(frame.RegisterEvent, frame, event) then
		ns.missingEvents[#ns.missingEvents + 1] = event
	end
end
