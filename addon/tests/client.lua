-- A minimal stand-in for the WoW: Forever client.
Game = {
	guid = "Player-9-0001", first = "Mira", last = "Vale", money = 12345, bankOpen = false,
	timers = {}, containers = {}, gear = {}, inbox = {}, professions = {}, linked = false, visible = {},
}
Enum = {
	BagIndex = { Keyring = -1, Backpack = 0, ReagentBag = 5 },
	BankType = { Character = 0, Guild = 1, Account = 2 },
	CraftingReagentType = { Basic = 1 },
	TooltipDataLineType = { SellPrice = 11, ItemLevel = 31 },
}
Constants = { TraitConsts = { VIEW_TRAIT_CONFIG_ID = -3 }, CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " } }
ATTACHMENTS_MAX_RECEIVE = 16
SlashCmdList, UISpecialFrames, tinsert, unpack = {}, {}, table.insert, table.unpack or unpack

local names = { [100] = "Copper Bar", [101] = "Rough Blade", [102] = "Linen Cloth", [103] = "Wool Bag" }
Uncached = {}
function Link(id, name) return "|cnIQ1:|Hitem:" .. id .. "::::::::20:::::::::|h[" .. (name or names[id] or "Thing " .. id) .. "]|h|r" end

Region = {}
Region.__index = function(_, key)
	-- Methods start with a capital. Anything else is a field nobody has set.
	return Region[key] or (type(key) == "string" and key:find("^%u") and function() end) or nil
end
function Region:RegisterEvent(e)
	if e == "BANK_TABS_CHANGED" then error("unknown event") end
	Listeners[e] = Listeners[e] or {}
	table.insert(Listeners[e], self)
end
local function Create(kind, parent, name)
	local region = setmetatable({ kind = kind, parent = parent, scripts = {}, shown = true, points = {}, children = {} }, Region)
	if parent then table.insert(parent.children, region) end
	if name then _G[name] = region end
	return region
end
function Region:SetScript(k, fn) self.scripts[k] = fn end
function Region:HookScript(k, fn)
	local before = self.scripts[k]
	self.scripts[k] = before and function(...) before(...); fn(...) end or fn
end
function Region:CreateFontString() return Create("FontString", self) end
function Region:CreateTexture() return Create("Texture", self) end
function Region:CreateLine()
	local line = Create("Line", self)
	return line
end
function Region:SetStartPoint(...) self.from = { ... } end
function Region:SetEndPoint(...) self.to = { ... } end
function Region:GetText()
	-- Like the game: a label without text has nil, and only a field has "".
	if self.kind ~= "EditBox" and (self.shownText or "") == "" then return nil end
	return tostring(self.shownText or "")
end
function Region:Click(mouse) self.scripts.OnClick(self, mouse or "LeftButton") end
function Region:SetChecked(v) self.checked = v end
function Region:GetChecked() return self.checked end
function Region:SetPoint(...) self.points[(...)] = { ... } end
function Region:ClearAllPoints() self.points = {} end
function Region:SetWordWrap(on) self.wraps = on end
function Region:SetWidth(w) self.width = w end
function Region:SetHeight(h) self.height = h end
function Region:SetSize(w, h) self.width, self.height = w, h end
function Region:GetLineHeight() return 14 end
function Region:GetSpacing() return 0 end
function Region:GetParent() return self.parent or UIParent end
function Region:GetStringWidth() return #(self:GetText() or "") * 7 end
function Region:GetFrameLevel() return 1 end
function Region:HasFocus() return false end
function Region:GetPoint() return "CENTER", UIParent, "CENTER", 5, 6 end
function Region:GetWidth() return self.width or 198 end
function Region:GetCenter() return 100, 100 end
function Region:GetEffectiveScale() return 1 end
function Region:SetupMenu(fill) self.fill = fill end
function Region:GenerateMenu()
	self.options = {}
	self.fill(self, { SetScrollMode = function() end, CreateRadio = function(_, text, chosen, choose)
		self.options[text] = { chosen = chosen(), choose = choose }
	end, CreateCheckbox = function(_, text, chosen, choose)
		self.options[text] = { chosen = chosen(), choose = choose }
	end })
end
-- The game cuts a text over several lines off with "..." for a moment, when its width
-- comes from a row that is being used again. So such a text has a size of its own.
local function CheckTexts(region, room)
	for _, child in ipairs(region.children) do
		if child.kind == "FontString" and child.wraps then
			assert(child.width, "a text over several lines takes its width from its row: " .. tostring(child:GetText()))
			-- The words are broken by the addon. The game may still need a line more.
			local lines = 1 + select(2, tostring(child:GetText() or ""):gsub("\n", ""))
			assert(not child.height or child.height >= (lines + 1) * 16, "a text has no room to spare and may be cut off: " .. tostring(child:GetText()))
			assert(room >= lines * 16, "a text is higher than its row: " .. tostring(child:GetText()))
		end
		CheckTexts(child, room)
	end
end
function Region:SetDataProvider(lines)
	self.rows = {}
	for i, line in ipairs(lines) do
		assert(self.view.extent(i, line) > 0)
		-- One row is drawn twice, as when the list reuses it while scrolling.
		self.row = self.row or CreateFrame("Frame")
		self.view.draw(self.row, line)
		self.rows[i] = CreateFrame("Frame", nil, self)
		self.view.draw(self.rows[i], line)
		CheckTexts(self.rows[i], self.view.extent(i, line))
	end
end
function Region:SetText(t)
	self.shownText = t
	if self.kind == "EditBox" and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function Region:IsShown() return self.shown end
function Region:Hide() self:SetShown(false) end
function Region:SetShown(v)
	assert(type(v) == "boolean", "SetShown needs a boolean")
	local changed = v ~= self.shown
	self.shown = v
	local script = self.scripts[v and "OnShow" or "OnHide"]
	if changed and script then script(self) end
end
function Region:Show() self:SetShown(true) end
Listeners = {}
function CreateFrame(kind, name, parent) return Create(kind, parent, name) end
function CreateFont(name) return Create("Font", nil, name) end
function GetLocale() return "enUS" end
function Fire(e, ...)
	for _, f in ipairs(Listeners[e] or {}) do f.scripts.OnEvent(f, e, ...) end
end
-- most: how many, to stop in the middle of something.
function RunTimers(most)
	while #Game.timers > 0 and most ~= 0 do
		most = most and most - 1
		table.sort(Game.timers, function(a, b) return a.at < b.at end)
		local timer = table.remove(Game.timers, 1)
		Now = math.max(Now, timer.at)
		timer.fn()
	end
end
UIParent, Minimap = CreateFrame("Frame"), CreateFrame("Frame")
GameTooltip = setmetatable({ scripts = {}, lines = {} }, Region)
function GameTooltip:SetOwner() self.lines = {} end
function GameTooltip:SetText(t) self.lines = { t } end
function GameTooltip:AddLine(t) self.lines[#self.lines + 1] = t end
function GameTooltip:AddDoubleLine(l, r) self.lines[#self.lines + 1] = l .. "  " .. r end
function GameTooltip:SetHyperlink(link)
	if not link:find("^item:%d") then error("bad link") end
	self.lines = { link }
end
function CreateScrollBoxListLinearView()
	return { SetElementExtentCalculator = function(v, f) v.extent = f end, SetElementInitializer = function(v, _, f) v.draw = f end }
end
ScrollUtil = { InitScrollBoxListWithScrollBar = function(box, _, view) box.view = view end }
function CreateDataProvider(lines) return lines end
function GetMoneyString(money) return money .. "c" end
function GetCursorPosition() return 200, 100 end
function IsModifiedClick() return false end
function ReloadUI() Reloaded = true end
date, time = os.date, os.time
function GetCVarBool(name) return name == "timeMgrUseMilitaryTime" and Game24 == true end
math.atan2 = math.atan2 or math.atan
ITEM_QUALITY_COLORS = { [1] = { r = 1, g = 1, b = 1 }, [3] = { r = 0, g = 0.4, b = 0.9 } }
C_ClassColor = { GetClassColor = function() return { r = 0.2, g = 0.8, b = 0.9 } end }
Settings = {
	RegisterCanvasLayoutCategory = function(panel, name) return { name = name }, {} end,
	RegisterAddOnCategory = function(category) assert(category.name); OptionsPage = category.name end,
}
Now, Order = 0, 0
function GetTime() return Now end
-- What is hours away only runs when a test says so.
HoursAway = {}
C_Timer = { After = function(delay, fn)
	if delay >= 3600 then HoursAway[#HoursAway + 1] = fn return end
	Order = Order + 1
	table.insert(Game.timers, { at = Now + delay + Order / 1e6, fn = fn })
end }
-- Repeating timers only run when a test says so.
Tickers = {}
C_Timer.NewTicker = function(_, fn) Tickers[#Tickers + 1] = fn end
function InCombatLockdown() return Game.combat end
function IsInInstance() return Game.instance end
Enum.SendAddonMessageResult = { Success = 0, InvalidPrefix = 1, InvalidMessage = 2, AddonMessageThrottle = 3, ChannelThrottle = 8, GeneralError = 9, AddOnMessageLockdown = 11, TargetOffline = 12 }
C_ChatInfo = {
	RegisterAddonMessagePrefix = function(prefix) assert(#prefix <= 16) end,
	InChatMessagingLockdown = function() return false end,
	SendAddonMessage = function(prefix, text, channel, target)
		assert(#prefix <= 16 and #text <= 255 and channel == "WHISPER" and not text:find("%z"))
		return Whisper and Whisper(prefix, text, target) or 12
	end,
}
ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."
ERR_FRIEND_ONLINE_SS = "|Hplayer:%s|h[%s]|h has come online."
C_ChatInfo.SendChatMessage = function() end
function hooksecurefunc(t, name, fn) local old = t[name] t[name] = function(...) old(...) fn(...) end end
ChatFrameUtil = { AddMessageEventFilter = function(_, fn) ChatFilter = fn end }
-- Stands in for the game's own packing. Only the two ends have to agree.
local function pack(v)
	if type(v) == "table" then
		local keys, out = {}, {}
		for k in pairs(v) do keys[#keys + 1] = k end
		table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
		for i, k in ipairs(keys) do out[i] = "[" .. pack(k) .. "]=" .. pack(v[k]) end
		return "{" .. table.concat(out, ",") .. "}"
	end
	return type(v) == "string" and ("%q"):format(v) or tostring(v)
end
C_EncodingUtil = {
	SerializeCBOR = pack,
	DeserializeCBOR = function(text) return assert(load("return " .. text, "message", "t", {}))() end,
	CompressString = function(text) return Deflate and Deflate(text) or text end,
	DecompressString = function(text) return Inflate and Inflate(text) or text end,
	EncodeBase64 = function(text) return ToBase64 and ToBase64(text) or text end,
	DecodeBase64 = function(text) return FromBase64 and FromBase64(text) or text end,
}

SECRET = {}
function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function issecretvalue(v) return v == SECRET end
Players = {} -- who the game knows: [guid] = { name, own, tag, friend }
function GetPlayerInfoByGUID(guid) local p = Players[guid]; if p then return "Mage", "MAGE", "Gnome", "Gnome", 3, p.name, "" end end
C_AccountInfo = { IsGUIDRelatedToLocalAccount = function(guid) return Players[guid] ~= nil and Players[guid].own == true end }
C_BattleNet = { GetAccountInfoByGUID = function(guid) local p = Players[guid]; return p and p.tag and { battleTag = p.tag, isFriend = p.friend == true } or nil end }
-- Battle.net friends: { tag, { id of the game, character, its number } }. Tests fill it.
Game.battle = {}
BNGetNumFriends = function() return #Game.battle, 0 end
C_BattleNet.GetFriendNumGameAccounts = function(at) return Game.battle[at][2] and 1 or 0 end
C_BattleNet.GetFriendGameAccountInfo = function(at) local game = Game.battle[at][2] return { gameAccountID = game[1], characterName = game[2], playerGuid = game[3] } end
C_BattleNet.GetFriendAccountInfo = function(at) return { battleTag = Game.battle[at][1], isFriend = true } end
C_BattleNet.SendGameData = function(id, prefix, text) assert(#text <= 255) return BattleSend and BattleSend(tostring(id), prefix, text) or 12 end
function BNGetInfo() return 1, "Me#1", nil, "", false, false, false, Game.hidden or false end
function BNConnected() return Game.bnet ~= false end
function BNFeaturesEnabled() return true end
function UnitGUID() return Game.guid end
function UnitName() return Game.first, Game.last end
function UnitClass() return "Mage", "MAGE", 8 end
function UnitRace() return "Gnome", "Gnome", 7 end
function UnitFactionGroup() return "Alliance", "Alliance" end
function UnitSex() return 3 end
function UnitLevel() return Game.level or 22 end
function UnitXP() return Game.xp or 6200 end
function UnitXPMax() return Game.xpMost or 10000 end
function GetXPExhaustion() return Game.rested end
function IsResting() return Game.resting or false end
function GetMaxPlayerLevel() return 60 end
function GetMoney() return Game.money end
function GetGuildInfo() return nil end
function GetCurrentRegionName() return "US" end
function GetRealmName() return "" end
ServerTime = 1800000000
function GetServerTime() return ServerTime end
function GetBuildInfo() return "1.60.1", "71619", "", 16001 end
C_GameRules = { IsHardcoreActive = function() return false end }
C_Item = {
	GetItemInfo = function(id)
		if Uncached[id] then return nil end
		return names[id], Link(id), 1, 10, 5, "Trade Goods", "Metal", 20, "", 5000 + id, 25, 7, 7
	end,
	GetItemCount = function(id) local n = 0; for bag = 0, 5 do for _, s in pairs(Game.containers[bag] or {}) do if type(s) == "table" and s.itemID == id then n = n + s.stackCount end end end return n end,
	GetItemInfoInstant = function(id) return id, "Trade Goods", "Metal", "", 5000 + id, 7, 7 end,
}
Game.quests, Game.active, Game.standing = {}, {}, {}
-- The quest log: { header = "Elwynn Forest" } or { id, name, level, state, steps = { { text, have, most } } },
-- where the text is the way the game says it. Finished ones are in Game.quests.
Game.log = {}
local function Logged(id)
	for _, quest in ipairs(Game.log) do if quest.id == id then return quest end end
	return {}
end
C_QuestLog = {
	IsQuestFlaggedCompleted = function(id) return Game.quests[id] == true end,
	IsOnQuest = function(id) return Game.active[id] == true end,
	GetNumQuestLogEntries = function() return #Game.log, #Game.log end,
	GetInfo = function(index)
		local one = Game.log[index]
		return one and { title = one.header or one.name, isHeader = one.header ~= nil, questID = one.id or 0, level = one.level or 0, isHidden = one.hidden or false, isTask = false, isBounty = false, isInternalOnly = false }
	end,
	GetQuestObjectives = function(id)
		local out = {}
		for index, step in ipairs(Logged(id).steps or {}) do out[index] = { text = step[1], numFulfilled = step[2], numRequired = step[3], finished = step[2] >= step[3] } end
		return out
	end,
	IsFailed = function(id) return Logged(id).state == "failed" end,
	IsComplete = function(id) return Logged(id).state == "ready" end,
	ReadyForTurnIn = function(id) return Logged(id).state == "ready" end,
	GetTitleForQuestID = function(id) return Logged(id).name end,
	IsAccountQuest = function(id) return Game.accountQuests ~= nil and Game.accountQuests[id] == true end,
	GetAllCompletedQuestIDs = function()
		local out = {}
		for id, done in pairs(Game.quests) do if done then out[#out + 1] = id end end
		return out
	end,
	IsQuestFlaggedCompletedOnAccount = function() error("this tells about other characters") end,
}
-- Factions: { id, name, kind = "group" | "subgroup" | "child", folded, own = whether a group has its own
-- standing, standing, from, to, now, account }. Folded groups hide what is in them.
Game.factions, Game.folds = {}, 0
local function Shown()
	local out, top, sub = {}, false, false
	for _, f in ipairs(Game.factions) do
		if f.kind == "group" then top, sub = f.folded, false; out[#out + 1] = f
		elseif not top then
			if f.kind == "subgroup" then sub = f.folded; out[#out + 1] = f
			elseif f.kind ~= "child" then sub = false; out[#out + 1] = f
			elseif not sub then out[#out + 1] = f end
		end
	end
	return out
end
local function FactionData(f)
	return f and { factionID = f.id, name = f.name, isHeader = f.kind == "group" or f.kind == "subgroup", isChild = f.kind == "subgroup" or f.kind == "child", isCollapsed = f.folded or false,
		isHeaderWithRep = f.own or false, reaction = f.standing or 4, currentReactionThreshold = f.from or 0, nextReactionThreshold = f.to or 0, currentStanding = f.now or 0, isAccountWide = f.account == "said" }
end
local function FactionByID(id) for _, f in ipairs(Game.factions) do if f.id == id then return f end end end
C_Reputation = {
	GetFactionDataByID = function(id) return FactionData(FactionByID(id)) or Game.standing[id] and { reaction = Game.standing[id] } or nil end,
	GetNumFactions = function() return #Shown() end, GetFactionDataByIndex = function(index) return FactionData(Shown()[index]) end,
	ExpandFactionHeader = function(index) Shown()[index].folded = false; Game.folds = Game.folds + 1 end,
	CollapseFactionHeader = function(index) Shown()[index].folded = true; Game.folds = Game.folds + 1 end,
	IsAccountWideReputation = function(id) return FactionByID(id).account == "asked" end, IsMajorFaction = function(id) return FactionByID(id).account == "major" end,
}
-- Raids of this week: { name, seconds left, { boss = beaten } }.
Game.raids, Game.riding, Game.specs = {}, 0, 1
function RequestRaidInfo() end
function GetNumSavedInstances() return #Game.raids end
function GetSavedInstanceInfo(index)
	local raid, beaten = Game.raids[index], 0
	for _, boss in ipairs(raid[3]) do beaten = beaten + (boss[2] and 1 or 0) end
	return raid[1], 1, raid[2], 1, raid[2] > 0, false, 0, raid[4] ~= false, 40, "Normal", #raid[3], beaten
end
function GetSavedInstanceEncounterInfo(index, boss)
	local found = Game.raids[index][3][boss]
	return found[1], nil, found[2]
end
C_SkillInfo = { GetSkillLineInfoByID = function(id) return id == 762 and Game.riding > 0 and { rank = Game.riding } or nil end }
function GetNumSpecGroups() return Game.specs end
C_TooltipInfo = { GetHyperlink = function(link)
	local id = tonumber(link:match("^item:(%d+)"))
	if Uncached[id] then return { lines = { { leftText = "Retrieving item information" } } } end
	return { lines = {
		{ leftText = names[id], type = 22 }, { leftText = "Item Level 10", type = 31 },
		{ leftText = "Main Hand", rightText = "Sword", leftColor = { r = 1, g = 1, b = 1 }, rightColor = { r = 1, g = 0.125, b = 0.125 } },
		{ leftText = " " }, { leftText = SECRET },
		{ leftText = "Equip: Glows.", leftColor = { r = 0, g = 1, b = 0 } }, { leftText = "Sell Price", type = 11 },
	} }
end }
C_Container = {
	GetContainerNumSlots = function(bag)
		if bag > 5 and not Game.bankOpen then return 0 end
		return Game.containers[bag] and Game.containers[bag].size or 0
	end,
	GetContainerItemInfo = function(bag, slot) return Game.containers[bag][slot] end,
}
C_Bank = {
	CanViewBank = function(t) return Game.bankOpen and t == 0 end,
	FetchPurchasedBankTabIDs = function() return { 6, 7 } end,
}
function GetInventoryItemID(_, s) return Game.gear[s] and Game.gear[s].id end
function GetInventoryItemLink(_, s) return Game.gear[s].link end
function GetInboxNumItems() return #Game.inbox, #Game.inbox + 3 end
function GetInboxHeaderInfo(i) local m = Game.inbox[i]; return nil, nil, m.sender, m.subject, m.money, 0, m.days, #m.items end
function GetInboxItem(i, a) local it = Game.inbox[i].items[a]; if it then return names[it.id], it.id, 1, it.count, 1, true, false end end
function GetInboxItemLink(i, a) local it = Game.inbox[i].items[a]; return it and Link(it.id) end
function GetProfessions() return Game.professions[1], nil, Game.professions[2] end
function GetProfessionInfo(i) local p = Game.skills[i]; return p.name, 1, p.rank, 150, 1, 1, p.line end
Game.skills = { { name = "Tailoring", rank = 80, line = 197 }, { name = "Fishing", rank = 10, line = 356 } }
C_TradeSkillUI = {
	IsTradeSkillLinked = function() return Game.linked end,
	IsTradeSkillReady = function() return true end,
	GetBaseProfessionInfo = function() return { professionID = 197, professionName = "Tailoring" } end,
	GetFilteredRecipeIDs = function() return Game.visible end,
	GetRecipeInfo = function(id) return { recipeID = id, name = "Recipe " .. id, icon = 9, learned = id < 900 } end,
	GetRecipeSchematic = function()
		return { outputItemID = 103, quantityMax = 1, reagentSlotSchematics = {
			{ required = true, reagentType = 1, quantityRequired = 3, reagents = { { itemID = 102 } } },
			{ required = false, reagentType = 0, quantityRequired = 1, reagents = { { itemID = 100 } } },
		} }
	end,
}

-- Legacy: { tree = { { node, name, x, y, rank, max, seen } } }, what was clicked but not
-- applied, and what all characters of the Battle.net account did together.
Game.legacy, Game.staged, Game.renown = nil, false, 0
LEGACY_TREE_PROFESSIONS, LEGACY_TREE_ADVENTURE, LEGACY_TREE_PROGRESSION = "Professions", "Adventure", "Resourcefulness"
-- Class talents: { set = { { group, name, { node, name, x, y, rank, max }... } } }, as one tree with groups.
Game.talents, Game.set = nil, 1
-- What the game shows of a class someone looks at: { spec = the same three groups as above }.
Game.classes, Game.viewed = {}, nil
local function ClassNode(config, id)
	for _, group in ipairs(config == -3 and Game.viewed or {}) do for at = 3, #group do if group[at][1] == id then return group[at], group end end end
	for _, group in ipairs(Game.talents and Game.talents[config] or {}) do for at = 3, #group do if group[at][1] == id then return group[at], group end end end
end
local function LegacyNode(id)
	for _, tree in pairs(Game.legacy or {}) do for _, node in ipairs(tree) do if node[1] == id then return node end end end
end
C_Spell = C_Spell or {}
C_Spell.GetSpellInfo = function(id) return { name = (LegacyNode(id - 500000) or ClassNode(1, id - 500000) or ClassNode(-3, id - 500000))[2], iconID = 7000 + id % 1000 } end
C_Traits = {
	GetConfigIDByTreeID = function(tree) if Game.legacy and Game.legacy[tree] then return tree * 10 end end,
	ConfigHasStagedChanges = function() return Game.staged end,
	GetConfigInfo = function(config) return Game.talents and Game.talents[config] and { treeIDs = { 900 } } or nil end,
	GetGroupDisplayInfoByTreeID = function(tree) local out = {}; for at, g in ipairs(Game.classes[tree] or Game.talents and Game.talents[1] or {}) do table.insert(out, 1, { groupID = g[1], displayName = g[2], orderIndex = at, icon = 6000 + at }) end return out end,
	GetTreeNodes = function(tree) local out = {}
		if Game.classes[tree] then for _, g in ipairs(Game.classes[tree]) do for at = 3, #g do out[#out + 1] = g[at][1] end end return out end
		if tree == 900 then for _, g in ipairs(Game.talents[1]) do for at = 3, #g do out[#out + 1] = g[at][1] end end return out end for _, node in ipairs(Game.legacy[tree]) do out[#out + 1] = node[1] end return out end,
	GetNodeInfo = function(config, id)
		local n, group = LegacyNode(id), nil
		if not n then n, group = ClassNode(config, id) end
		return { ID = id, groupIDs = group and { 77, group[1] } or {}, posX = n[3], posY = n[4], isVisible = n[7] ~= false, ranksPurchased = n[5], maxRanks = n[6], visibleEdges = n[8] and { { targetNode = n[8], visualStyle = 1 }, { targetNode = 1, visualStyle = 0 } } or {}, entryIDs = { id + 1000 }, activeEntry = n[5] > 0 and { entryID = id + 1000, rank = n[5] } or nil }
	end,
	GetEntryInfo = function(_, entry) return { definitionID = entry + 1000 } end,
	GetDefinitionInfo = function(definition) return { spellID = definition - 2000 + 500000 } end,
	GetTraitDescription = function(entry, rank) return ("Gives %d%% more."):format(rank * 5) end,
	GetTreeCurrencyInfo = function(config, tree)
		local spent = 0; for _, node in ipairs(Game.legacy[tree]) do spent = spent + node[5] end
		return { { spentInTree = spent, quantity = 99177, maxQuantity = 99188 } }
	end,
	GetTraitCurrencyForAchievement = function(_, id) return id % 3 end,
	GetMaxAvailableTraitCurrency = function() return 7765 end,
}
C_MajorFactions = { GetCurrentRenownLevel = function() return Game.renown end }
-- Challenges: { category, { { id, name, finished, by this character, the step before } } }.
Game.challenges = {}
function GetCategoryList() local out = {}; for at in ipairs(Game.challenges) do out[at] = at end return out end
function GetCategoryInfo(at) if at > 1000 then return Game.above[at], -1 end return Game.challenges[at][1], Game.challenges[at][3] or -1 end
Game.above, Game.criteria = {}, {}
-- The game's own functions on 32 bits. This Lua counts from below zero there.
do
	local function int(x) x = math.floor(x % 4294967296) return math.tointeger(x >= 2147483648 and x - 4294967296 or x) end
	local function out(x) return x < 0 and x + 4294967296.0 or x end
	bit = {
		band = function(a, b) return out(int(a) & int(b)) end, bor = function(a, b) return out(int(a) | int(b)) end, bxor = function(a, b) return out(int(a) ~ int(b)) end,
		bnot = function(a) return out(~int(a)) end, lshift = function(a, by) return out(int(a) << by) end, rshift = function(a, by) return out(int(a) >> by) end,
	}
end
function GetAchievementNumCriteria(id) return #(Game.criteria[id] or {}) end
-- { text, finished, how many, out of how many }
function GetAchievementCriteriaInfo(id, index)
	local c = Game.criteria[id][index]
	return c[1], c[5] and 8 or 0, c[2], c[3] or 0, c[4] or 1, c[2] and "Hidden Alt" or "", c[4] and 1 or 0, c[5] or 0, ""
end
function GetCategoryNumAchievements(at) return #Game.challenges[at][2], 0, 0 end
function GetPreviousAchievement(id)
	for _, c in ipairs(Game.challenges) do for _, a in ipairs(c[2]) do if a[1] == id then return a[5] end end end
end
function GetAchievementInfo(at, index)
	local a = index and Game.challenges[at][2][index]
	if not index then a = Game.steps[at] end
	return a[1], a[2], 10, a[3], 1, 2, 26, "Do " .. a[2] .. ".", 0, 8000 + a[1], "", false, a[4], a[3] and not a[4] and "Hidden Alt" or ""
end
Game.steps = {}
C_ClassTalents = {
	GetTraitTreeForSpec = function(spec) return Game.classes[spec] and spec or nil end,
	InitializeViewLoadout = function(spec) Game.views = (Game.views or 0) + 1; Game.viewed = Game.classes[spec] end,
}
function GetNumSpecGroups() return Game.talents and #Game.talents or 1 end
C_SpecializationInfo = { GetActiveSpecGroup = function() return Game.set end, GetCombatConfigIDForSpecGroup = function(set) return Game.talents and Game.talents[set] and set or nil end }
for standing, label in ipairs({ "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }) do _G["FACTION_STANDING_LABEL" .. standing] = label end
function BreakUpLargeNumbers(n) return (tostring(n):reverse():gsub("(%d%d%d)(%d)", "%1,%2"):reverse()) end
