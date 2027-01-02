-- Proof: shows that someone on the other side of a whisper is who they were when both
-- approved each other. Each friendship has a random key. Once they have it, neither sends
-- it to the other again: each side answers a number made up by the other, and only the key
-- gives the right answer. The game has no function for this, so SHA-256 (FIPS 180-4) and HMAC
-- (RFC 2104) are written out here.
local _, ns = ...

local band, bor, bxor, bnot, lshift, rshift = bit.band, bit.bor, bit.bxor, bit.bnot, bit.lshift, bit.rshift
local WORD = 4294967296

-- The first 32 bits of the fractions of roots of the first 64 primes.
local K, START = {}, {}
do
	local number = 2
	while #K < 64 do
		local prime = true
		for by = 2, math.floor(number ^ 0.5) do
			if number % by == 0 then
				prime = false
				break
			end
		end
		if prime then
			if #START < 8 then
				START[#START + 1] = math.floor(number ^ 0.5 % 1 * WORD)
			end
			K[#K + 1] = math.floor(number ^ (1 / 3) % 1 * WORD)
		end
		number = number + 1
	end
end

-- The bit functions may answer below zero.
local function Turn(x, by)
	return bor(rshift(x, by), lshift(x, 32 - by)) % WORD
end
local function Mix(a, b, c)
	return bxor(bxor(a, b), c) % WORD
end

local function Bytes(number)
	return string.char(math.floor(number / 16777216) % 256, math.floor(number / 65536) % 256, math.floor(number / 256) % 256, number % 256)
end

local function Sha256(text)
	local size = #text
	text = text .. "\128" .. ("\0"):rep((55 - size) % 64) .. Bytes(0) .. Bytes(size * 8)
	local state, w = {}, {}
	for index = 1, 8 do
		state[index] = START[index]
	end
	for from = 0, #text - 64, 64 do
		for index = 1, 16 do
			local one, two, three, four = text:byte(from + index * 4 - 3, from + index * 4)
			w[index] = one * 16777216 + two * 65536 + three * 256 + four
		end
		for index = 17, 64 do
			local x, y = w[index - 15], w[index - 2]
			w[index] = (w[index - 16] + Mix(Turn(x, 7), Turn(x, 18), rshift(x, 3)) + w[index - 7] + Mix(Turn(y, 17), Turn(y, 19), rshift(y, 10))) % WORD
		end
		local a, b, c, d, e, f, g, h = state[1], state[2], state[3], state[4], state[5], state[6], state[7], state[8]
		for index = 1, 64 do
			local one = h + Mix(Turn(e, 6), Turn(e, 11), Turn(e, 25)) + bxor(band(e, f), band(bnot(e), g)) % WORD + K[index] + w[index]
			local two = Mix(Turn(a, 2), Turn(a, 13), Turn(a, 22)) + Mix(band(a, b), band(a, c), band(b, c))
			a, b, c, d, e, f, g, h = (one + two) % WORD, a, b, c, (d + one) % WORD, e, f, g
		end
		for index, value in ipairs({ a, b, c, d, e, f, g, h }) do
			state[index] = (state[index] + value) % WORD
		end
	end
	local out = {}
	for index = 1, 8 do
		out[index] = Bytes(state[index])
	end
	return table.concat(out)
end

local function Hex(bytes)
	return (bytes:gsub(".", function(one) return ("%02x"):format(one:byte()) end))
end

local function Padded(key, with)
	return (key .. ("\0"):rep(64 - #key)):gsub(".", function(one) return string.char(bxor(one:byte(), with)) end)
end

local function Hmac(key, text)
	return Hex(Sha256(Padded(key, 0x5c) .. Sha256(Padded(key, 0x36) .. text)))
end

function ns.Hash(text)
	return Hex(Sha256(text))
end

-- 128 bits. The game's math.random is its secure one, not Lua's own.
function ns.RandomHex()
	local out = {}
	for index = 1, 16 do
		out[index] = ("%02x"):format(math.random(0, 255))
	end
	return table.concat(out)
end

function ns.IsHex(text, size)
	return type(text) == "string" and #text == size and not text:find("[^0-9a-f]")
end

-- Each part is for one purpose only, so an answer for one never fits another.
function ns.Prove(key, purpose, ...)
	return Hmac(key, table.concat({ purpose, ... }, "\n")):sub(1, 32)
end

-- Says which key is meant, without giving anything of it away.
local ids = {}
function ns.KeyID(key)
	ids[key] = ids[key] or ns.Prove(key, "id"):sub(1, 12)
	return ids[key]
end

-- Six digits that both sides see, for comparing outside the game.
function ns.KeyCode(key)
	local number = tonumber(ns.Prove(key, "code"):sub(1, 7), 16) % 1000000
	return ("%03d %03d"):format(math.floor(number / 1000), number % 1000)
end

-- Whether this game calculates the way it should. Without that nobody can be confirmed.
function ns.CanProve()
	return Hex(Sha256("abc")) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
		and Hmac("Jefe", "what do ya want for nothing?") == "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843"
end
