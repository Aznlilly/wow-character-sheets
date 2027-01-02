-- Check: tells in plain words whether the addon works, and writes the report that
-- someone can copy to whoever helps them.
local _, ns = ...

local INTERFACE = 16001 -- the game version this was made for
local WAIT = 8 -- seconds until a message to yourself counts as lost

-- The message test: nil before it ran, then "waiting", "ok", "busy" or "lost".
local messages, messagesDetail, token

local function Finish(state, detail)
	messages, messagesDetail, token = state, detail, nil
	ns.RefreshWindow()
end

-- Sends one hidden message to the character being played. If it comes back, sharing
-- with others can work too.
function ns.RunCheck()
	local now = tostring(math.random(100000, 999999))
	messages, messagesDetail, token = "waiting", nil, now
	local state, detail = ns.SendTest(now)
	if state then
		Finish(state, detail)
		return
	end
	C_Timer.After(WAIT, function()
		if token == now then
			Finish("lost", "sent, but it never came back")
		end
	end)
	ns.RefreshWindow()
end

-- mine: whether the game writes the sender's name the way it is known here. Friends can't
-- prove who they are otherwise, because the names are part of the proof.
function ns.TestArrived(text, mine)
	if text == token then
		Finish(mine and "ok" or "name")
	end
end

local MESSAGES = {
	waiting = { "Checking…", "todo" },
	ok = { "Works", "done" },
	busy = { "Can't be checked during a fight or right now. Try again in a minute.", "todo" },
	name = { "The game writes your name in a way the addon doesn't know, so friends can't be confirmed", "error" },
	lost = { "No answer from the game. Try again in a minute.", "error" },
}

-- { label, text, state, detail }. Details only go in the report.
function ns.AddonLines()
	local version, build, _, interface = GetBuildInfo()
	local lines = {}
	local known = #ns.missingEvents == 0
	lines[1] = { "Game version", not known and "Some things may not be noticed by themselves" or interface == INTERFACE and "Fits" or "Newer than the addon, which may need an update",
		known and interface == INTERFACE and "done" or "todo", not known and "missing: " .. table.concat(ns.missingEvents, ", ") or nil }
	if ns.keptAside then
		lines[#lines + 1] = { "Saved characters", (ns.AsideText():gsub("`", "")), "error", ns.errors.saved or ("layout " .. tostring(CharacterSheetsDB.schema)) }
	end
	if ns.errors.window then
		lines[#lines + 1] = { "This window", "Something couldn't be drawn", "error", ns.errors.window }
	end
	local test = MESSAGES[messages or "waiting"]
	lines[#lines + 1] = { "Sharing in the game", test[1], test[2], messagesDetail }
	local proves = ns.CanProve()
	lines[#lines + 1] = { "Safety check for friends", proves and "Works" or "This game calculates differently, so friends can't be confirmed", proves and "done" or "error" }
	local knows = ns.KnowsHidden()
	lines[#lines + 1] = { "Appear Offline", not knows and "The game doesn't tell addons right now, so sharing goes on" or ns.IsHidden() and "On, so nothing is shared" or "Off", knows and "done" or "todo" }
	local trees, second = ns.TalentCheck()
	lines[#lines + 1] = { "Talent trees", trees >= 9 and "Known for every class" or trees > 0 and "Known for " .. trees .. " of 9 classes" or "Not known yet", trees > 0 and "done" or "todo", ns.treesProblem }
	if second ~= nil then
		lines[#lines + 1] = { "Second set of talents", second and "Recorded" or "Switch to your other set once, and it's recorded from then on", second and "done" or "todo" }
	end
	if ns.errors.sync then
		lines[#lines + 1] = { "Exchange with friends", "A message didn't get through", "error", ns.errors.sync }
	end
	if next(ns.db.requests) then
		lines[#lines + 1] = { "Someone wants to share with you", "Answer on the Sharing page", "todo" }
	end
	return lines, version, build, interface
end

-- How it all looks: "error", "todo" or "done", and how many parts are left to visit.
function ns.Verdict()
	local broken, waiting, left = false, false, 0
	for _, line in ipairs((ns.AddonLines())) do
		broken, waiting = broken or line[3] == "error", waiting or line[3] == "todo"
	end
	for _, line in ipairs(ns.StatusLines()) do
		broken, left = broken or line[3] == "error", left + (line[3] == "todo" and 1 or 0)
	end
	return broken and "error" or (messages or "waiting") == "waiting" and "waiting" or (left > 0 or waiting) and "todo" or "done", left
end

-- The report may be sent to a friend, so it names no character, friend or account,
-- and doesn't tell that there are other accounts.
function ns.Report()
	local lines, version, build, interface = ns.AddonLines()
	local out = {
		"Character Sheets " .. ns.version,
		("Game %s.%s (%s), %s"):format(version, build, interface, GetLocale()),
	}
	local function add(line)
		out[#out + 1] = ("[%s] %s: %s"):format(line[3] == "done" and "ok" or line[3] == "todo" and "to do" or "PROBLEM", line[1], line[2])
		if line[4] then
			out[#out + 1] = "    " .. line[4]
		end
	end
	for _, line in ipairs(lines) do
		add(line)
	end
	for index, line in ipairs(ns.StatusLines()) do
		-- The first line is the character's name and level.
		add(index == 1 and line[3] == "done" and { line[1], "recorded", "done" } or line)
	end
	local friends, connected = 0, 0
	for _, friend in ipairs(ns.db.friends) do
		if friend.kind ~= "own" then
			friends, connected = friends + 1, connected + (ns.IsConnected(friend) and 1 or 0)
		end
	end
	out[#out + 1] = ("Friends: %d, connected now: %d"):format(friends, connected)
	return table.concat(out, "\n")
end
