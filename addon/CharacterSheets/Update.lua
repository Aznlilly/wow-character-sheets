-- Update: says so when there is a newer version of this addon. An addon can't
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

local THEN_RELOAD = " type `/reload` twice: the first loads the new version, the second saves your characters with it."
local THEN_START = " Starting the game loads it, and your next `/reload` or logout saves your characters with it."

-- Whether the jump from the version that is running needs WoW to be restarted, or nil
-- when nobody said. Every version states the last one that did, so one of those anywhere
-- in between counts, however many versions were passed over.
local function NeedsRestart()
	local update = ns.db.update
	if not update then
		return nil
	elseif update.before and IsNewer(update.before, ns.version) then
		return true
	elseif update.close ~= nil then
		return update.close
	end
	return update.before and false
end

function ns.HowToUpdate()
	local app = ns.shared and (ns.shared.app or {})
	-- Restarting the game always works, so that's the answer while nobody has said.
	local restart = NeedsRestart() ~= false
	if not app then
		local from = "Get it from " .. ns.SITE:gsub("^https://", "")
		return restart and "WoW needs a restart for this one. " .. from .. ", close WoW completely and put it in." .. THEN_START
			or "No restart needed. " .. from .. " and put it in. Then" .. THEN_RELOAD
	elseif app.manual then
		return restart and "WoW needs a restart for this one. Close it completely, then press Check now in the Character Sheets app's settings." .. THEN_START
			or "No restart needed. Press Check now in the Character Sheets app's settings. Then" .. THEN_RELOAD
	end
	return restart and "WoW needs a restart for this one. Close it completely, and the Character Sheets app puts it in." .. THEN_START
		or "No restart needed. The Character Sheets app puts it in while you play. Then" .. THEN_RELOAD
end

-- After an update, until the data is saved by the new version.
function ns.HowToSave()
	return "Type `/reload` once more, or log out, to save your characters with it." .. (ns.shared and " The app and your sheets get what's new after that." or "")
end

-- The same for the small window, which has no room for the reasons.
-- Returns what it needs, and how to do it.
function ns.HowToUpdateShort()
	local app = ns.shared and (ns.shared.app or {})
	local needs = NeedsRestart()
	-- Opening the app makes it look for new versions right away.
	local get = not app and "put in the new version from our website" or app.manual and "press Check now in the Character Sheets app's settings"
		or "open the Character Sheets app, which installs it"
	if needs == false then
		return "No restart needed", get:gsub("^%l", string.upper) .. ". Then type `/reload` twice."
	end
	return needs and "WoW needs a restart" or "Restart WoW to be safe", "Close WoW completely, " .. get .. ", and start WoW again."
end

local LATER = 4 * 3600 -- how long "Remind me later" is

function ns.UpdateLater()
	if ns.db.update then
		ns.db.update.later = GetServerTime() + LATER
	end
end

-- Not again for this version. The settings still show it.
function ns.SkipUpdate()
	if ns.db.update then
		ns.db.update.skipped = true
		ns.RefreshWindow()
	end
end

local waiting = false
local function Tell()
	waiting = false
	local update = ns.db.update
	local loaded = ns.justUpdated and not ns.toldUpdated
	local ask = update and not update.skipped
	if not loaded and not ask then
		return
	elseif InCombatLockdown() then
		waiting = true -- until the fight is over
		return
	end
	if loaded then
		ns.toldUpdated = true
		ns.Print(("Version %s is loaded. "):format(ns.version) .. ns.HowToSave())
	end
	if not ask then
		return
	end
	local wait = (update.later or 0) - GetServerTime()
	if wait > 0 and wait <= LATER then
		C_Timer.After(wait + 1, Tell)
	elseif not ns.ShowUpdate() then
		waiting = true -- until the other question is answered
	end
end

-- A fight or another question closes the window. It comes back afterwards.
function ns.HoldUpdate()
	if ns.HideUpdate() then
		waiting = true
	end
end

function ns.TellAgain()
	if waiting then
		Tell()
	end
end

local function Learned(version, key, value)
	local update = ns.db.update
	if update and update.version == version and update[key] ~= value then
		update[key] = value
		if ns.RefreshWindow then
			ns.RefreshWindow()
			ns.RefreshUpdate()
		end
	end
end

-- What the app says after comparing the files in the game's folder with the new ones.
function ns.SawClose(version, close)
	Learned(version, "close", close)
end

-- "0.17.0 needs a restart for everyone who has less than 0.16.0." From the app, or from
-- another addon. Kept as it is, because this addon may be updated only part of the way.
function ns.SawCloseBefore(version, before)
	if ns.VersionNumber(before) and not IsNewer(before, version) then
		Learned(version, "before", before)
	end
end

-- version: nil when it can't be read.
function ns.SawVersion(version)
	local known = ns.db.update
	if version and not IsNewer(version, known and known.version or ns.version) or not version and known then
		return
	end
	-- "seenBy" is the version that is too old. Whoever said "later" gets that time, also
	-- when yet another version comes out. Skipping is for one version only, which may
	-- have been heard of before its number was known.
	ns.db.update = { version = version, seenBy = ns.version, later = known and known.later, skipped = known and not known.version and known.skipped or nil }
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
		ns.HoldUpdate()
	elseif update and update.seenBy ~= ns.version then
		-- Updated, but not all the way. What was said about the files was about the old ones.
		update.seenBy, update.close = ns.version, nil
	end
	local app = ns.shared and ns.shared.app
	if app and app.addon then
		ns.SawVersion(app.addon)
		ns.SawClose(app.addon, app.close ~= false)
		ns.SawCloseBefore(app.addon, app.before)
	end
	if ns.justUpdated or ns.db.update and not ns.db.update.skipped then
		C_Timer.After(10, Tell)
	end
end
