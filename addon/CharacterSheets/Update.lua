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

function ns.HowToUpdate()
	local app = ns.shared and (ns.shared.app or {})
	if not app then
		return "Get it from " .. ns.SITE:gsub("^https://", "") .. ", then restart the game."
	elseif app.manual then
		return "In the Character Sheets app, open Settings and look for updates. Then close the game for a moment."
	end
	return "Close the game for a moment, and the Character Sheets app puts it in."
end

local waiting = false
local function Tell()
	waiting = false
	local update = ns.db.update
	if not update or update.told then
		return
	elseif InCombatLockdown() then
		waiting = true -- until the fight is over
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
	end
	if ns.db.update and not ns.db.update.told then
		C_Timer.After(10, Tell)
	end
end
