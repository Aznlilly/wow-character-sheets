-- One of the two players in sync.js.
passed = 0
function check(what, ok)
	if not ok then error("FAILED: " .. what, 0) end
	passed = passed + 1
end
function stack(id, n) return { itemID = id, stackCount = n, hyperlink = Link(id), isBound = false } end
function lines(list)
	local out = {}
	for _, l in ipairs(list.lines) do
		out[#out + 1] = (l.heading or l.note or l.text or "cells") .. "/" .. tostring(l.sub or "") .. "/" .. tostring(l.right or "")
	end
	return table.concat(out, "\n")
end
-- One line of the choices for the friend that is open.
function choice(name)
	for _, l in ipairs(CharacterSheetsWindow.pages.friends.choices.lines) do
		if (l.text or l.heading) == name then return l end
	end
end
-- Presses Apply, or Add for someone new.
function apply()
	local page = CharacterSheetsWindow.pages.friends
	check("something waits to be applied", page.bar:IsShown())
	page.apply:Click()
	check("nothing waits any more", not page.bar:IsShown())
end
function start(guid, first, last, money)
	Game.guid, Game.first, Game.last, Game.money = guid, first, last, money
	Fire("PLAYER_ENTERING_WORLD", true, false)
end
function theirs(guid)
	return NS.db.friends[1] and NS.db.friends[1].characters[guid]
end
