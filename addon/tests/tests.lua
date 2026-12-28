local passed = 0
local function check(what, ok)
	if not ok then error("FAILED: " .. what, 0) end
	passed = passed + 1
end
local function stack(id, n, name) return { itemID = id, stackCount = n, hyperlink = Link(id, name), isBound = false } end
local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end

Game.containers = { [0] = { size = 16, [1] = stack(100, 20), [4] = stack(102, 5) }, [5] = { size = 6 },
	[6] = { size = 48, [48] = stack(101, 1, "Rough Blade of the Bear") }, [7] = { size = 10 } }
Game.gear = { [16] = { id = 101, link = Link(101) } }
Game.professions = { 1, 2 }
Uncached[102] = true

Fire("ADDON_LOADED", "SomethingElse")
check("ignores other addons loading", CharacterSheetsDB == nil)
Fire("ADDON_LOADED", "CharacterSheets")
Fire("PLAYER_ENTERING_WORLD")
RunTimers()
local db = CharacterSheetsDB
local mira = db.characters["Player-9-0001"]
check("no scan errors", next(NS.errors) == nil)
db.settings.welcomed = true -- the first steps have their own check below
check("name and surname", mira.name == "Mira" and mira.surname == "Vale")
check("region, for the armory picture", mira.region == "US")
check("blank realm is not stored", mira.realm == nil)
check("gear", mira.gear[16].id == 101)
check("bags keep slot positions", mira.bags[0].slots[4].id == 102 and mira.bags[0].slots[1].count == 20)
check("empty bags are kept", mira.bags[5].size == 6)
check("professions skip nil returns", mira.professions[197].rank == 80 and mira.professions[356].name == "Fishing")
check("bank is not recorded unopened", mira.bank == nil and mira.scanned.bank == nil)
check("unknown events are tolerated", NS.missingEvents[1] == "BANK_TABS_CHANGED")

check("uncached item has no name yet", db.items[102].name == nil and db.items[102].icon == 5102)
check("uncached item has no tooltip yet", db.tooltips[mira.bags[0].slots[4].link] == nil)
Uncached[102] = nil
Fire("GET_ITEM_INFO_RECEIVED", 102, true)
check("item details fill in later", db.items[102].name == "Linen Cloth")
check("so does its tooltip", db.tooltips[mira.bags[0].slots[4].link] ~= nil)
local sword = db.tooltips[mira.gear[16].link]
check("tooltip keeps stats and effects only", #sword == 2 and sword[2].left == "Equip: Glows.")
check("tooltip colors", sword[1].color == nil and sword[1].rightColor == "ff2020" and sword[2].color == "00ff00")

Game.bankOpen = true
Fire("BANKFRAME_OPENED")
check("bank", mira.bank[1].slots[48].id == 101 and mira.bank[2].size == 10)
check("random suffix name is kept", mira.bank[1].slots[48].name == "Rough Blade of the Bear")
Game.containers[6][48] = nil
Fire("PLAYERBANKSLOTS_CHANGED")
check("bank changes are recorded", mira.bank[1].slots[48] == nil)
Game.containers[6][2] = stack(100, 7)
Fire("BAG_UPDATE_DELAYED")
Game.bankOpen = false
Fire("BANKFRAME_CLOSED")
Fire("BAG_UPDATE_DELAYED")
RunTimers()
check("closing the bank does not erase it", mira.bank[1].slots[2].count == 7)

Game.inbox = { { sender = "Bo", subject = "Cloth", money = 50, days = 2.5, items = { { id = 102, count = 9 } } } }
Fire("MAIL_INBOX_UPDATE")
RunTimers()
local message = mira.mail.messages[1]
check("mail items", message.items[1].id == 102 and message.items[1].count == 9)
check("mail expiry", message.expiresAt == 1800000000 + 216000)
check("mail beyond the visible inbox is counted", mira.mail.total == 4)

Game.visible = { 500, 501, 900 }
Fire("TRADE_SKILL_LIST_UPDATE")
RunTimers()
check("learned recipes only", count(mira.recipes[197].known) == 2)
check("reagents", #db.recipes[500].reagents == 1 and db.recipes[500].reagents[1].count == 3 and db.recipes[500].itemID == 103)
Game.visible = { 501 }
Fire("TRADE_SKILL_LIST_UPDATE")
RunTimers()
check("a search filter does not remove recipes", count(mira.recipes[197].known) == 2)
Game.linked, Game.visible = true, { 600 }
Fire("TRADE_SKILL_LIST_UPDATE")
RunTimers()
check("linked professions are ignored", mira.recipes[197].known[600] == nil)
Game.linked = false

Game.professions = { nil, 2 }
Fire("SKILL_LINES_CHANGED")
RunTimers()
check("dropped profession is flagged", mira.recipes[197].unlearned == true)

SlashCmdList.CHARACTERSHEETS("")
local w = CharacterSheetsWindow
check("window opens", w:IsShown())
local function lines(list)
	local out = {}
	for _, l in ipairs(list.lines) do
		out[#out + 1] = (l.heading or l.note or l.text or "cells") .. "/" .. tostring(l.sub or "") .. "/" .. tostring(l.right or "")
	end
	return table.concat(out, "\n")
end
local function plain(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function row(list, text)
	for i, l in ipairs(list.lines) do
		if (l.text or l.heading) == text then return list.rows[i], l end
	end
end
local characters, character, items, search = w.pages.characters, w.pages.character, w.pages.items, w.pages.search
local people = lines(w.roster)
check("this account, the other account and the friend are listed", people:find("Mira Vale", 1, true) and people:find("Bank alts", 1, true)
	and people:find("Bram Oakhollow", 1, true) and people:find("Pip Oakhollow", 1, true) and people:find('Jo "J"', 1, true))
check("gold for each account and in all", characters:IsShown() and #characters.list.lines == 8 and characters.gold:GetText() == "9222800c"
	and characters.list.lines[2].right == "12300c" and characters.list.lines[4].right == "9210400c")
check("own accounts come first, then friends", characters.list.lines[1].caption == "My accounts" and characters.list.lines[6].caption == "Friends"
	and w.roster.lines[1].caption == "My accounts")
characters.list.lines[3].cards[1].click()
check("a card opens its character", character:IsShown() and not characters:IsShown() and character.detail.lines[1].doll[17].text == "Rough Blade")
check("the character being played is live", character.detail.lines[1].live == true)
character.tabs.bags:Click()
check("bags", #character.detail.lines[2].cells == 17 and character.detail.lines[1].text == "2 of 22 slots used")
character.detail.lines[2].cells[1].tip(character.detail)
check("own items use the game's tooltip", GameTooltip.lines[1]:find("^item:100"))

select(2, row(w.roster, "Pip Oakhollow")).click()
check("private parts have no button", character.tabs.gear:IsShown() and character.tabs.bank:IsShown() and not character.tabs.mail:IsShown())
check("and are named", character.hidden:GetText() == 'Jo "J" doesn\'t share mail or gold.')
check("no gold is not zero gold", NS.Entries()[3].gold == nil)
character.tabs.bank:Click()
check("shared but never recorded", lines(character.detail):find("hasn't recorded it", 1, true))
character.tabs.gear:Click()
check("parts they keep to themselves are named", character.hidden:IsShown())
check("a friend is a picture", not character.detail.lines[1].live and character.detail.lines[1].figure == "us-1-394")
character.detail.lines[1].doll[1].tip(character.detail)
check("friends' items get their own tooltip", #GameTooltip.lines >= 1 and not GameTooltip.lines[1]:find("item:", 1, true))
select(2, row(w.roster, "Mira Vale")).click()
mira.bank, NS.keep = nil, mira.bank
character.tabs.bank:Click()
check("my own unopened bank says what to do", lines(character.detail):find("Open the bank", 1, true))
check("nothing about sharing on my own", not character.hidden:IsShown())
mira.bank = { { size = 4, slots = {} } }
NS.RefreshWindow()
check("an empty bank says so", lines(character.detail):find("The bank is empty", 1, true))
mira.bank = NS.keep

w.nav.items:Click()
w.search:SetText("copper b")
RunTimers()
local _, found = row(items.list, "Copper Bar")
check("search adds up places", items:IsShown() and found and found.right == 92
	and plain(found.sub) == 'Mira Vale Bags 20, Bank 7    Bram Oakhollow Bags 14, Bank 37    Pip Oakhollow (Jo "J") Bags 14')
found.tip(items.list)
check("the tooltip says where", plain(table.concat(GameTooltip.lines, "\n")):find("Where\nMira Vale Bags 20", 1, true))
found.click()
check("a result opens its character", character:IsShown() and not items:IsShown() and character.detail.lines[1].text:find("slots used"))
SlashCmdList.CHARACTERSHEETS("")
check("/sheets closes it again", not w:IsShown())
SlashCmdList.CHARACTERSHEETS(" oakhollow ")
check("/sheets with words searches", search:IsShown() and row(search.list, "Bram Oakhollow") ~= nil and row(search.list, "Pip Oakhollow") ~= nil)
search.dropdowns[1].options['Jo "J"'].choose()
check("filter by person", row(search.list, "Bram Oakhollow") == nil and search.dropdowns[1].options['Jo "J"'].chosen and search.dropdowns[2].options["Bram Oakhollow"] == nil)
w.nav.items:Click()
items.dropdowns[3].options["In the mail"].choose()
check("private is not the same as no match", lines(items.list):find("doesn't share this", 1, true))
items.clear:Click()
check("filters can be cleared", #items.list.lines > 20 and w.search:GetText() == "" and not items.clear:IsShown())
w.nav.recipes:Click()
local recipes = w.pages.recipes.list
check("recipes, mine and theirs", #recipes.lines == 3 and not lines(recipes):find("Characters", 1, true))
for _, l in ipairs(recipes.lines) do l.tip(recipes) end
local named = 0
for _, l in ipairs(recipes.lines) do named = named + (l.sub:find("^Known by  |c") and 1 or 0) end
check("every recipe says who knows it", named == #recipes.lines)

w.status:Click()
local checkup = w.pages.recorded.list
check("the check says what is recorded", #checkup.lines >= 12 and lines(checkup):find("Sharing in the game", 1, true))
RunTimers()
check("a message that can't be sent is a problem", checkup.lines[1].heading == "Something isn't working")
Whisper = function(prefix, text, target) Echo = { prefix, text, "WHISPER", target } return 0 end
checkup.lines[2].buttons[1].click()
check("the check waits for its message", checkup.lines[1].heading == "Checking…")
RunTimers()
check("a message that never comes back is a problem", checkup.lines[1].heading == "Something isn't working")
checkup.lines[2].buttons[1].click()
Fire("CHAT_MSG_ADDON", unpack(Echo))
check("a message that comes back works", checkup.lines[1].heading ~= "Something isn't working" and lines(checkup):find("Works", 1, true))
RunTimers()
check("and stays that way", lines(checkup):find("Works", 1, true))
Game.combat = true
checkup.lines[2].buttons[1].click()
check("a fight is not a problem", checkup.lines[1].heading == "It works")
Game.combat, Whisper = false, nil
checkup.lines[2].buttons[2].click()
local report = CharacterSheetsReport.text:GetText()
check("the report can be copied", CharacterSheetsReport:IsShown() and report:find("Character Sheets " .. NS.version, 1, true) and report:find("1.60.1", 1, true) and report:find("Friends: 0", 1, true))
for _, name in ipairs({ "Mira", "Vale", "Bram", "Oakhollow", "Pip", "Jo" }) do
	check("the report names nobody", not report:find(name, 1, true))
end
CharacterSheetsReport:Hide()
w.nav.settings:Click()
local function setting(name) return select(2, row(w.pages.settings.list, name)).switches[1] end
check("settings start as intended", setting("My other WoW accounts").on and setting("My friends").on and setting("Minimap button").on and not setting("Lock this window").on)
local function toggle(name) local s = setting(name); s.set(not s.on) end
toggle("Minimap button")
check("the minimap button can be hidden", not CharacterSheetsMinimapButton:IsShown() and db.settings.hideMinimap)
toggle("Minimap button")
toggle("My friends")
w.nav.characters:Click()
check("friends can be hidden", not lines(w.roster):find("Pip", 1, true) and lines(w.roster):find("Bram", 1, true))
db.settings.hideFriends = nil
w:Hide()
CharacterSheetsMinimapButton:Click()
check("the minimap button opens the window", w:IsShown())
CharacterSheetsMinimapButton.scripts.OnDragStart(CharacterSheetsMinimapButton)
CharacterSheetsMinimapButton.scripts.OnUpdate()
check("and can be dragged", db.settings.minimapAngle == 0)
check("the game's options list the addon", OptionsPage == "Character Sheets")
check("nothing from a friend's sheet runs or draws", NS.shared.sources[2].characters and w ~= nil)

-- A friend's accounts are told apart only when that friend shows them.
local function friend(...)
	local source = { person = "Ada", characters = {}, items = {}, recipes = {} }
	for index, account in ipairs({ ... }) do
		source.characters["a" .. index] = { name = "Ada" .. index, level = 10 * index, account = account ~= "" and account or nil }
	end
	NS.shared.sources = { source, { person = "Ada Two", characters = { b = { name = "Ada1", level = 10 } }, items = {}, recipes = {} } }
	NS.RefreshWindow()
	local out = {}
	for _, l in ipairs(w.roster.lines) do out[#out + 1] = l.caption or l.heading or l.text end
	return table.concat(out, "/")
end
local before = NS.shared.sources
local plain = "My characters/Mira Vale/Friends/Ada/Ada3/Ada2/Ada1/Ada Two/Ada1"
check("one plain group without account names", friend("", "", "") == plain)
check("no extra level for one account", friend("Main", "Main", "Main") == plain)
check("accounts under their owner", friend("Main", "Alts", "Main") == "My characters/Mira Vale/Friends/Ada/Alts/Ada2/Main/Ada3/Ada1/Ada Two/Ada1")
w.nav.characters:Click()
local found = {}
for _, l in ipairs(characters.list.lines) do found[#found + 1] = l.caption or l.heading or "cards" end
check("the same on the page", table.concat(found, "/") == "My characters/cards/Friends/Ada/Alts/cards/Main/cards/Ada Two/cards")
NS.shared.sources = before
NS.RefreshWindow()

-- The app also writes the account being played, to give it its name.
local copy = { mine = true, person = "Me", account = "Main", characters = { [Game.guid] = { name = "Old copy" } }, items = {}, recipes = {} }
table.insert(NS.shared.sources, 1, copy)
NS.RefreshWindow()
check("this account gets its name, not its old copy", lines(w.roster):find("Main/", 1, true) and not lines(w.roster):find("Old copy", 1, true))
SlashCmdList.CHARACTERSHEETS(" Test ")
check("/sheets test opens the check", w.pages.recorded:IsShown())
RunTimers()
-- The first steps show until they're put away, and can come back.
db.settings.welcomed = nil
w.nav.characters:Click()
local home = w.pages.characters.list
check("first steps", lines(home):find("Open your bank and a mailbox", 1, true))
for _, l in ipairs(home.lines) do if l.buttons then l.buttons[1].click() break end end
check("first steps can be put away", not lines(home):find("Open your bank and a mailbox", 1, true))
-- Someone asks to share: the next click on the minimap opens the answer.
w:Hide()
Fire("CHAT_MSG_ADDON", "CharacterSheets", "?:1::abcdef0123456789", "WHISPER", "Tam Fen")
check("a request shows on the minimap", CharacterSheetsMinimapButton.dot:IsShown())
CharacterSheetsMinimapButton:Click()
check("the minimap button opens the answer", w:IsShown() and w.pages.friends:IsShown())
CharacterSheetsMinimapButton:Click()
check("and closes the window after that", not w:IsShown())
NS.DismissRequest("tam fen")
check("answered requests leave the minimap", not CharacterSheetsMinimapButton.dot:IsShown())
local open = NS.OpenWindow
NS.OpenWindow = function() error("can't draw") end
SlashCmdList.CHARACTERSHEETS("")
check("a window that can't open says so", NS.errors.window ~= nil)
NS.OpenWindow, NS.errors.window = open, nil

Game.guid, Game.first, Game.last = "Player-9-0002", "Mira Stone", nil
Fire("PLAYER_ENTERING_WORLD")
RunTimers()
local other = db.characters["Player-9-0002"]
check("same first name is a separate character", other.name == "Mira" and other.surname == "Stone" and mira.surname == "Vale")
Game.first = SECRET
Fire("PLAYER_MONEY")
RunTimers()
check("hidden names are not saved", other.name == "Mira")
db.tooltips["item:101:old"] = {}
Game.gear = {}
Fire("PLAYER_LOGOUT")
check("unused tooltips are dropped", db.tooltips["item:101:old"] == nil and db.tooltips[mira.gear[16].link] ~= nil and db.tooltips["item:103"] ~= nil)
check("empty gear at logout does not erase it", other.gear[16] ~= nil)

-- Switching characters. While logging out the game says that there is no gold,
-- and other answers can be missing too.
local real = { GetMoney = GetMoney, UnitLevel = UnitLevel, UnitClass = UnitClass, UnitRace = UnitRace, C_Container = C_Container }
local function logout()
	GetMoney, UnitLevel, UnitClass, UnitRace = function() return 0 end, function() return 0 end, function() end, function() end
	C_Container = setmetatable({ GetContainerItemInfo = function() end }, { __index = real.C_Container })
	Fire("PLAYER_LEAVING_WORLD")
	Fire("PLAYER_MONEY")
	Fire("BAG_UPDATE_DELAYED")
	RunTimers()
	Fire("PLAYER_LOGOUT")
	RunTimers()
	for name, fn in pairs(real) do _G[name] = fn end
end
local function login(guid, first, money)
	Game.guid, Game.first, Game.last, Game.money = guid, first, nil, money
	Fire("PLAYER_ENTERING_WORLD")
	RunTimers()
end
local function same(char, money)
	return char.money == money and char.level == 22 and char.class == "Mage" and char.race ~= nil and next(char.bags[0].slots) ~= nil
end
login("Player-9-0001", "Mira Vale", 777)
logout()
check("gold and the rest survive logging out", same(mira, 777))
login("Player-9-0002", "Mira Stone", 5)
check("and logging in the next character", same(mira, 777) and other.money == 5)
Game.money = 0
Fire("PLAYER_MONEY")
RunTimers()
logout()
check("really having no gold is kept too", other.money == 0)
login("Player-9-0001", "Mira Vale", 900)
check("and it's right again on the way back", mira.money == 900 and other.money == 0)
local broken = GetMoney
GetMoney = function() error("boom") end
Fire("PLAYER_MONEY")
Fire("PLAYER_EQUIPMENT_CHANGED")
RunTimers()
check("one failing scan is reported", NS.errors.character ~= nil and NS.errors.gear == nil)

local order = {}
for _, row in ipairs(NS.Professions({ parts = { professions = { data = { [356] = { name = "Fishing" }, [197] = { name = "Tailoring" }, { name = "Cooking" }, [129] = { name = "Erste Hilfe" }, [186] = { name = "Mining" } } } } })) do
	order[#order + 1] = row.name
end
check("primary professions come first", table.concat(order, ",") == "Mining,Tailoring,Cooking,Erste Hilfe,Fishing")

do
	local now = GetServerTime()
	local char = { scanned = { gear = now - 60, bank = now - 9 * 86400, professions = now - 60 }, times = nil }
	local entry = { parts = { gear = { char = char }, bank = { char = char }, professions = { char = char }, recipes = { char = { times = { recipes = now - 3 * 86400 } } } } }
	check("every tab has its own age", NS.RecordedAt(entry, "gear") == now - 60 and NS.RecordedAt(entry, "bank") == now - 9 * 86400 and NS.RecordedAt(entry, "mail") == nil)
	check("professions are as old as their recipes", NS.RecordedAt(entry, "professions") == now - 3 * 86400)
end

-- ---- Data saved by another version of the addon
local function reload(saved, schema, upgrades)
	CharacterSheetsDB, NS.schema, NS.upgrades, NS.keptAside, NS.errors.saved = saved, schema, upgrades, nil, nil
	Fire("ADDON_LOADED", "CharacterSheets")
end
local function saved(schema) return { schema = schema, characters = { a = { guid = "a", gold = 5 } } } end
local before = saved(2)
reload(before, 1, {})
check("data from a newer addon stays as it was", CharacterSheetsDB == before and before.characters.a.gold == 5 and next(before.characters, "a") == nil and before.addonVersion == nil)
check("and the addon still works", NS.keptAside == "newer" and NS.db ~= before and next(NS.db.characters) == nil)
check("and says so", NS.AddonLines()[2][3] == "error")
local steps = {
	function(db) db.characters.a.money = db.characters.a.gold end,
	function(db) db.characters.a.gold = nil end,
}
reload(saved(1), 3, steps)
check("older data goes through every step", NS.db == CharacterSheetsDB and NS.db.schema == 3 and NS.db.characters.a.money == 5 and NS.db.characters.a.gold == nil)
reload(saved(nil), 2, steps)
check("also when it's from before layouts had numbers", NS.db.schema == 2 and NS.db.characters.a.money == 5)
before = saved(1)
reload(before, 3, { steps[1], function() error("boom") end })
check("a failed step changes nothing", CharacterSheetsDB == before and before.schema == 1 and before.characters.a.money == nil and NS.keptAside == "failed")
print(passed .. " checks passed")
