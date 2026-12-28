-- Scan: reads each part of a character into the saved data. A scan returns true
-- when it saved something, and nil when the game had nothing to read yet.
local _, ns = ...

ns.scans = {}
ns.waitingItems = {}
local scans = ns.scans

-- Item details are stored once per item, so search works without looking
-- anything up online. They may arrive later (GET_ITEM_INFO_RECEIVED).
function ns.RememberItem(itemID)
	local known = ns.db.items[itemID]
	if known and known.name then
		return
	end
	local name, _, quality, itemLevel, minLevel, itemType, subType, maxStack, equipLoc, icon, sellPrice, classID, subclassID =
		C_Item.GetItemInfo(itemID)
	if not name then
		ns.waitingItems[itemID] = true
		if not known then
			local _, _, _, instantLoc, instantIcon, instantClass, instantSubclass = C_Item.GetItemInfoInstant(itemID)
			ns.db.items[itemID] = { icon = instantIcon, equipLoc = instantLoc, classID = instantClass, subclassID = instantSubclass }
		end
		return
	end
	ns.waitingItems[itemID] = nil
	ns.db.items[itemID] = {
		name = name,
		quality = quality,
		itemLevel = itemLevel,
		minLevel = minLevel,
		type = itemType,
		subType = subType,
		maxStack = maxStack,
		equipLoc = equipLoc,
		icon = icon,
		sellPrice = sellPrice,
		classID = classID,
		subclassID = subclassID,
	}
end

local function Hex(color)
	if not color or (color.r == 1 and color.g == 1 and color.b == 1) then
		return nil
	end
	local function byte(part)
		return math.floor(part * 255 + 0.5)
	end
	return ("%02x%02x%02x"):format(byte(color.r), byte(color.g), byte(color.b))
end

local function ReadTooltip(link)
	local data = C_TooltipInfo.GetHyperlink(link, nil, nil, true)
	if not data or not data.lines then
		return nil
	end
	local types = Enum.TooltipDataLineType or {}
	local lines = {}
	for index, line in ipairs(data.lines) do
		local left, right = ns.Clean(line.leftText), ns.Clean(line.rightText)
		-- The name, item level and price are saved with the item itself.
		local known = index == 1 or (line.type and (line.type == types.ItemLevel or line.type == types.SellPrice))
		if not known and ((left and left:find("%S")) or (right and right:find("%S"))) then
			lines[#lines + 1] = {
				left = left,
				right = right,
				color = Hex(line.leftColor),
				rightColor = right and Hex(line.rightColor),
			}
		end
	end
	return lines
end

-- Saves what the game's tooltip says about an item: stats, effects, enchants.
-- Copies with the same link share one entry. Each is read once per session, so
-- changes in a game update are picked up.
ns.waitingTooltips = {}
local readThisSession = {}
function ns.RememberTooltip(itemID, link)
	link = link or ("item:" .. itemID)
	if readThisSession[link] or not (C_TooltipInfo and C_TooltipInfo.GetHyperlink) then
		return
	end
	-- Until the item has loaded, its tooltip only says that it's loading.
	if not C_Item.GetItemInfo(itemID) then
		ns.waitingTooltips[itemID] = ns.waitingTooltips[itemID] or {}
		ns.waitingTooltips[itemID][link] = true
		return
	end
	local ok, lines = pcall(ReadTooltip, link)
	if ok and lines then
		ns.db.tooltips[link] = lines
		readThisSession[link] = true
	end
end

-- Links change when an item is enchanted or its owner levels up, so drop the
-- tooltips that no saved item points to any more.
function ns.ForgetUnusedTooltips()
	local used = {}
	local function keep(stacks)
		for _, stack in pairs(stacks or {}) do
			used["item:" .. stack.id] = true
			if stack.link then
				used[stack.link] = true
			end
		end
	end
	local function keepBags(bags)
		for _, bag in pairs(bags or {}) do
			keep(bag.slots)
		end
	end
	local characters = { ns.db.characters }
	for _, friend in ipairs(ns.db.friends) do
		characters[#characters + 1] = friend.characters
		for _, recipe in pairs(friend.recipes) do
			if recipe.itemID then
				used["item:" .. recipe.itemID] = true
			end
		end
	end
	local function keepCharacter(char)
		keep(char.gear)
		keepBags(char.bags)
		keepBags(char.bank)
		for _, message in pairs(char.mail and char.mail.messages or {}) do
			keep(message.items)
		end
	end
	for _, group in ipairs(characters) do
		for _, char in pairs(group) do
			keepCharacter(char)
		end
	end
	keepBags(ns.db.accountBank and ns.db.accountBank.tabs)
	for _, recipe in pairs(ns.db.recipes) do
		if recipe.itemID then
			used["item:" .. recipe.itemID] = true
		end
	end
	for link in pairs(ns.db.tooltips) do
		if not used[link] then
			ns.db.tooltips[link] = nil
		end
	end
end

-- The link carries what is specific to this copy: enchants and random suffixes,
-- so its name can differ from the base item's ("... of the Bear").
local function ItemEntry(itemID, count, link, bound)
	ns.RememberItem(itemID)
	local itemString, name
	if link then
		itemString, name = link:match("|H(item:[^|]*)|h%[(.-)%]|h")
	end
	ns.RememberTooltip(itemID, itemString)
	return { id = itemID, count = count or 1, link = itemString, name = name, bound = bound or nil }
end

local function ScanContainer(bagID)
	local size = C_Container.GetContainerNumSlots(bagID) or 0
	if size == 0 then
		return nil
	end
	local bag = { size = size, slots = {} }
	for slot = 1, size do
		local info = C_Container.GetContainerItemInfo(bagID, slot)
		if info and info.itemID then
			bag.slots[slot] = ItemEntry(info.itemID, info.stackCount, info.hyperlink, info.isBound)
		end
	end
	return bag
end

-- Where the character is in its level. At the highest one there is nothing to tell.
function scans.experience(char)
	local now, most, level = ns.Clean(UnitXP("player")), ns.Clean(UnitXPMax("player")), ns.Clean(UnitLevel("player"))
	if not now or not most or not level or level < 1 then
		return nil
	end
	if most < 1 or level >= GetMaxPlayerLevel() then
		char.experience = { now = 0, most = 0, rested = 0 }
	else
		char.experience = { now = now, most = most, rested = math.max(ns.Clean(GetXPExhaustion()) or 0, 0), resting = IsResting() and true or nil }
	end
	return true
end

function scans.character(char)
	local name, surname = UnitName("player")
	name, surname = ns.Clean(name), ns.Clean(surname)
	if name then
		-- Some calls return "First Last" as one string; split it if so.
		if not surname or surname == "" then
			local separator = Constants and Constants.CharacterNameSeparatorConsts
				and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
			if separator and separator ~= "" then
				local at = name:find(separator, 1, true)
				if at then
					name, surname = name:sub(1, at - 1), name:sub(at + #separator)
				end
			end
		end
		char.name = name
		char.surname = surname ~= "" and surname or nil
	end

	local className, classFile = UnitClass("player")
	local raceName, raceFile = UnitRace("player")
	local faction = UnitFactionGroup("player")
	-- What the game doesn't know right now stays as it was.
	char.class, char.classFile = className or char.class, classFile or char.classFile
	char.race, char.raceFile = raceName or char.race, raceFile or char.raceFile
	char.faction = faction or char.faction
	char.sex = ns.Clean(UnitSex("player")) or char.sex
	local level = ns.Clean(UnitLevel("player"))
	char.level = level and level > 0 and level or char.level
	ns.CloseDay(char)
	char.money = ns.Clean(GetMoney()) or char.money
	char.goldDay = ns.Day()
	char.guild = ns.Clean((GetGuildInfo("player")))
	char.region = GetCurrentRegionName and GetCurrentRegionName() or char.region
	-- Forever has rulesets instead of realms, so this can be blank.
	local realm = GetRealmName()
	char.realm = realm ~= "" and realm or nil
	char.hardcore = C_GameRules and C_GameRules.IsHardcoreActive and C_GameRules.IsHardcoreActive() or nil
	return char.name ~= nil
end

local gearWasEmpty = false
function scans.gear(char)
	local gear, found = {}, false
	for slot = 1, 19 do
		local itemID = GetInventoryItemID("player", slot)
		if itemID then
			gear[slot] = ItemEntry(itemID, 1, GetInventoryItemLink("player", slot), true)
			found = true
		end
	end
	-- At login the game can briefly report no gear at all. Don't let that erase
	-- a good record.
	if not found and char.gear and next(char.gear) and not gearWasEmpty then
		gearWasEmpty = true
		ns.Queue("gear", 3)
		return nil
	end
	gearWasEmpty = false
	char.gear = gear
	return true
end

function scans.bags(char)
	local first, last = Enum.BagIndex.Backpack, Enum.BagIndex.ReagentBag
	local bags, found = {}, false
	for bagID = first, last do
		local bag = ScanContainer(bagID)
		if bag then
			bags[bagID] = bag
			found = true
		end
	end
	if not found then
		return nil
	end
	char.bags = bags
	return true
end

local function ScanBank(bankType)
	if not C_Bank.CanViewBank(bankType) then
		return nil
	end
	local tabs, found = {}, false
	for index, bagID in ipairs(C_Bank.FetchPurchasedBankTabIDs(bankType) or {}) do
		local bag = ScanContainer(bagID)
		if bag then
			tabs[index] = bag
			found = true
		end
	end
	return found and tabs or nil
end

function scans.bank(char)
	local bank = ScanBank(Enum.BankType.Character)
	if bank then
		char.bank = bank
	end
	-- Forever may not have a shared bank; if the game offers one, keep it too.
	if Enum.BankType.Account then
		local shared = ScanBank(Enum.BankType.Account)
		if shared then
			ns.db.accountBank = { tabs = shared, scannedAt = GetServerTime() }
		end
	end
	return bank ~= nil
end

function scans.mail(char)
	local shown, total = GetInboxNumItems()
	local mail = { total = total or shown, messages = {} }
	for index = 1, shown do
		local _, _, sender, subject, money, cod, daysLeft, itemCount = GetInboxHeaderInfo(index)
		local message = {
			sender = ns.Clean(sender),
			subject = ns.Clean(subject),
			money = money,
			cod = cod,
			expiresAt = daysLeft and math.floor(GetServerTime() + daysLeft * 86400) or nil,
			items = {},
		}
		if itemCount and itemCount > 0 then
			for attachment = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
				local _, itemID, _, count, _, _, isCurrency = GetInboxItem(index, attachment)
				if itemID and not isCurrency then
					message.items[#message.items + 1] = ItemEntry(itemID, count, GetInboxItemLink(index, attachment))
				end
			end
		end
		mail.messages[index] = message
	end
	char.mail = mail
	return true
end

function scans.professions(char)
	local professions, names = {}, {}
	-- The return order and count differ between versions, and unlearned ones are
	-- nil, so walk every return value.
	local indexes = { n = select("#", GetProfessions()), GetProfessions() }
	for i = 1, indexes.n do
		if indexes[i] then
			local name, icon, rank, maxRank, _, _, skillLine = GetProfessionInfo(indexes[i])
			if name and skillLine then
				professions[skillLine] = { name = name, icon = icon, rank = rank, maxRank = maxRank }
				names[name] = true
			end
		end
	end
	if not next(professions) and char.professions and next(char.professions) then
		-- Also what the game reports before skills have loaded.
		return nil
	end
	char.professions = professions
	for id, list in pairs(char.recipes or {}) do
		list.unlearned = not (professions[id] or names[list.name]) or nil
	end
	return true
end

-- True only when the open window is this character's own profession, and not one
-- linked in chat, a guild member's, or an NPC's.
local function IsOwnProfessionOpen()
	local T = C_TradeSkillUI
	local function yes(name)
		return T[name] and T[name]()
	end
	if yes("IsTradeSkillLinked") or yes("IsTradeSkillGuild") or yes("IsTradeSkillGuildMember")
		or yes("IsNPCCrafting") or yes("IsRuneforging") or yes("IsDataSourceChanging") then
		return false
	end
	return not T.IsTradeSkillReady or T.IsTradeSkillReady()
end

local function RememberRecipe(recipeID, info, professionID)
	if ns.db.recipes[recipeID] then
		return
	end
	local recipe = { name = info.name, icon = info.icon, professionID = professionID, reagents = {} }
	local schematic = C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
	if schematic then
		recipe.itemID = schematic.outputItemID
		recipe.makes = schematic.quantityMax
		if recipe.itemID then
			ns.RememberItem(recipe.itemID)
		end
		for _, slot in ipairs(schematic.reagentSlotSchematics or {}) do
			local reagent = slot.reagents and slot.reagents[1]
			if (slot.required or slot.reagentType == Enum.CraftingReagentType.Basic) and reagent and reagent.itemID then
				ns.RememberItem(reagent.itemID)
				recipe.reagents[#recipe.reagents + 1] = { id = reagent.itemID, count = slot.quantityRequired }
			end
		end
	end
	ns.db.recipes[recipeID] = recipe
end

function scans.recipes(char)
	if not IsOwnProfessionOpen() then
		return nil
	end
	local profession = C_TradeSkillUI.GetBaseProfessionInfo()
	if not profession or not profession.professionID or profession.professionID == 0 then
		return nil
	end
	local id = profession.professionID
	char.recipes = char.recipes or {}
	local list = char.recipes[id] or { known = {} }
	list.name = profession.professionName

	-- The game only lists recipes that match the window's search box and
	-- filters. So add what is visible, and never remove one for being absent.
	local seen = false
	for _, recipeID in ipairs(C_TradeSkillUI.GetFilteredRecipeIDs() or {}) do
		local info = C_TradeSkillUI.GetRecipeInfo(recipeID)
		if info then
			seen = true
			if info.learned then
				list.known[recipeID] = true
				RememberRecipe(recipeID, info, id)
				local made = ns.db.recipes[recipeID].itemID
				if made then
					ns.RememberTooltip(made)
				end
			else
				list.known[recipeID] = nil
			end
		end
	end
	if not seen then
		return nil
	end
	list.scannedAt = GetServerTime()
	char.recipes[id] = list
	return true
end
