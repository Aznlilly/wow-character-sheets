-- Update: says so once when there is a newer version of this addon. An addon can't
-- look that up, so it hears it from the companion app, or from the addon of someone
-- the person already shares with. What another player's addon says is only a claim:
-- all it can ever do is show this notice, whose words and address are written here.
local _, ns = ...

ns.SITE = "https://wow-character-sheets.pixelhumble.com"

function ns.VersionNumber(text)
	if type(text) ~= "string" or #text > 11 then
		return nil
	end
	local major, minor, patch = text:match("^(%d%d?%d?)%.(%d%d?%d?)%.(%d%d?%d?)$")
	return major and tonumber(major) * 1e6 + tonumber(minor) * 1e3 + tonumber(patch) or nil
end

-- A jump over a whole main version isn't believed.
local function IsNewer(version, than)
	local theirs, ours = ns.VersionNumber(version), ns.VersionNumber(than)
	return theirs and ours and theirs > ours and math.floor(theirs / 1e6) <= math.floor(ours / 1e6) + 1 or false
end

-- What is known about a newer version, or nil: its number, unless all that's known is
-- that someone's addon says things this one can't read.
function ns.NewVersion()
	local update = ns.db and ns.db.update
	return update and (update.version or "") or nil
end

local THEN_RELOAD = " type /reload twice: the first loads the new version, the second saves your characters with it."
local THEN_START = " Starting the game loads it, and your next /reload or logout saves your characters with it."

function ns.HowToUpdate()
	local app = ns.shared and (ns.shared.app or {})
	-- Closing the game always works, so that's the answer while nobody has said.
	local close = ns.db.update == nil or ns.db.update.close ~= false
	if not app then
		local from = "Get it from " .. ns.SITE:gsub("^https://", "")
		return close and from .. ", close WoW completely and put it in." .. THEN_START or from .. " and put it in. Then" .. THEN_RELOAD
	elseif app.manual then
		return close and "Close WoW completely. Then press Check now in the Character Sheets app's settings." .. THEN_START
			or "Press Check now in the Character Sheets app's settings. Then" .. THEN_RELOAD
	end
	return close and "Close WoW completely, and the Character Sheets app puts it in." .. THEN_START
		or "The Character Sheets app puts it in while you play. Then" .. THEN_RELOAD
end

-- After an update, until the data is saved by the new version.
function ns.HowToSave()
	return "Type /reload once more, or log out, to save your characters with it." .. (ns.shared and " The app and your sheets get what's new after that." or "")
end

local waiting = false
local function Tell()
	waiting = false
	local update = ns.db.update
	local loaded = ns.justUpdated and not ns.toldUpdated
	if not loaded and (not update or update.told) then
		return
	elseif InCombatLockdown() then
		waiting = true -- until the fight is over
		return
	end
	if loaded then
		ns.toldUpdated = true
		ns.Print(("Version %s is loaded. "):format(ns.version) .. ns.HowToSave())
	end
	if not update or update.told then
		return
	end
	update.told = true
	ns.Print((update.version and ("Version %s is out, and you have %s. "):format(update.version, ns.version) or "A newer version is out. ") .. ns.HowToUpdate())
end

function ns.TellAfterFight()
	if waiting then
		Tell()
	end
end

-- What another addon, or the app, says about getting to that version.
function ns.SawClose(version, close)
	local update = ns.db.update
	if update and update.version == version and update.close ~= close then
		update.close = close
		if ns.RefreshWindow then
			ns.RefreshWindow()
		end
	end
end

-- "0.17.0 needs the game closed for everyone who has less than 0.16.0."
function ns.SawCloseBefore(version, before)
	if ns.VersionNumber(before) and not IsNewer(before, version) then
		ns.SawClose(version, IsNewer(before, ns.version))
	end
end

-- version: nil when it can't be read.
function ns.SawVersion(version)
	local known = ns.db.update
	if version and not IsNewer(version, known and known.version or ns.version) or not version and known then
		return
	end
	-- "seenBy" is the version that is too old. Kept, so a new login doesn't tell it again.
	ns.db.update = { version = version, seenBy = ns.version, told = known and not known.version and known.told or nil }
	C_Timer.After(3, Tell)
	if ns.RefreshWindow then
		ns.RefreshWindow()
	end
end

-- At login.
function ns.CheckVersion()
	local update = ns.db.update
	if update and (update.version and not IsNewer(update.version, ns.version) or not update.version and update.seenBy ~= ns.version) then
		ns.db.update = nil
	end
	local app = ns.shared and ns.shared.app
	if app and app.addon then
		ns.SawVersion(app.addon)
		ns.SawClose(app.addon, app.close ~= false)
	end
	if ns.justUpdated or ns.db.update and not ns.db.update.told then
		C_Timer.After(10, Tell)
	end
end
