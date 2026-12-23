-- contractor_buff.luau (The Contractor): the disguise on screen, drawn by the game itself (the VISE UI
-- kit's drawing layer: the game's script sprites and the game's own font, built from the install).
--
--   * The feed: when a disguise goes on, its name and perks come in at the right of the screen one
--     after another, as the game lists what you pick up, and leave after a few seconds.
--   * The chip (the disguise's icon, its name, the state of your cover): for a few seconds when a
--     disguise goes on and whenever your cover's state changes (held, watched, seen through...).
--   * The badge: while you wear a disguise, the cicada small and faint at the top left of the screen,
--     the disguise's icon under it, and the suspicion under that. In your own clothes, nothing.
--   * The detection meter: at the top of the screen under the compass, while a contract's guards
--     see you where you should not be or grow suspicious (lib\contractor_crew.luau tells it on
--     the event bus as "contractor_seen": { v = 0..1, t = its word, hot = they have drawn }).
--     Full, they draw. Shown with or without a disguise.
--   * A note: the same chip for a few seconds for something that just happened (hidden in a bush,
--     a body hidden): B.note(title, text, icon, seconds). Shown with or without a disguise.
--
-- Icons: lib\disguise\contractor_dis_<name>.png, white glyphs (source\icons\make-icons.html).
-- Used by contractor_cover.luau: B.show(kind, name, icon, lines: text or { text, icon }), B.state(text, hot), B.off(),
-- B.draw(dt) every tick.
local ok_draw, Draw = pcall(require, "ui_kit_draw")
if not ok_draw then
	Draw = nil
end

local B = {}
B.x, B.y = nil, nil   -- the chip's top left in UI units (1080 high); nil: above the minimap

local WHITE = { 255, 255, 255, 1 }
local DIM = { 200, 204, 210, 1 }
local INK = { 8, 10, 14, 0.62 }
local INK_SOFT = { 8, 10, 14, 0.42 }
local ACCENT = { 92, 214, 140, 1 }
local HOT = { 236, 84, 72, 1 }
local WARM = { 240, 190, 70, 1 }
local TRACK = { 255, 255, 255, 0.16 }

local FEED_IN, FEED_STAGGER, FEED_STAY, FEED_OUT = 0.28, 0.16, 6.5, 0.6
B.CHIP_STAY = 5        -- seconds the chip stays when its state changes (then it fades out)
-- The badge sits under the game's own bars at the top left (health, adrenaline, the eye: they reach
-- from 32 to 222 across and down to 111 when all three show), its left edge on theirs.
B.BADGE_X, B.BADGE_Y = 32, 124   -- the badge's top left (UI units, 1080 high)
B.BADGE_W, B.BADGE_H = 80, 40    -- the cicada (its picture is twice as wide as high)
B.BADGE_ICON = 32                -- the disguise's icon, centred under it
B.BADGE_ALPHA = 0.58   -- how strongly the cicada shows (the icon under it a little more)

local pics = {}
local function icon(name)
	if Draw == nil or name == nil then
		return nil
	end
	local p = pics[name]
	if p == nil then
		p = Draw.picture("lib/disguise/contractor_dis_" .. name .. ".png", "contractor_dis_" .. name) or false
		pics[name] = p
	end
	return p or nil
end

local feed = nil    -- { t, name, icon, lines }
local note = nil    -- { name, text, icon, t, stay }
local chip = nil    -- { name, icon, text, hot, t, sus (0..1, wanted), shown (drawn) }

-- The detection meter: what the crew last said, and what is drawn (it follows smoothly).
local seen = { v = 0, shown = 0, t = "", at = 0, hot = false, hot_for = 0 }
local now = 0
B.SEEN_Y, B.SEEN_W = 118, 300   -- the bar's top and width (UI units, 1080 high), centred
pcall(vise.events.on, "contractor_seen", function(t)
	if type(t) == "table" then
		seen.v = math.clamp(tonumber(t.v) or 0, 0, 1)
		seen.t, seen.hot, seen.at = tostring(t.t or ""), t.hot == true, now
	end
end)
function B.seen()
	return seen.v, seen.shown, seen.t
end

-- A disguise went on: its feed and its chip.
function B.show(kind, name, icon_name, lines)
	feed = { t = 0, name = name, icon = icon_name, lines = lines or {} }
	chip = { kind = kind, name = name, icon = icon_name, text = "", hot = false, t = 0, stay = B.CHIP_STAY }
end
-- The chip's second line: the cover left, or what became of it (`hot`: blown).
-- The suspicion meter under the chip (0..1; 0 hides it).
function B.meter(v)
	if chip ~= nil then
		chip.sus = math.clamp(tonumber(v) or 0, 0, 1)
	end
end
function B.state(text, hot)
	if chip ~= nil then
		chip.text, chip.hot = text or "", hot == true
		-- A new state (not the cover's countdown ticking on): the chip comes back for a while.
		local key = string.gsub(chip.text, "%d", "") .. (chip.hot and "!" or "")
		if key ~= chip.key then
			if chip.key ~= nil and chip.stay <= 0 then
				chip.t = 0
			end
			chip.key, chip.stay = key, B.CHIP_STAY
		end
	end
end
-- Something just happened: a chip for a few seconds (over the disguise's chip when that shows).
function B.note(name, text, icon_name, secs)
	note = { name = tostring(name or ""), text = tostring(text or ""), icon = icon_name, t = 0, stay = tonumber(secs) or 4 }
end
function B.noting()   -- (or the detection meter shows: the disguise script draws while this is true)
	return note ~= nil or seen.v > 0 or seen.shown > 0
end
-- Your own clothes again.
function B.off()
	feed, chip = nil, nil
end
function B.showing()
	return chip ~= nil
end

local function ease(t)
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
end

-- One row of the feed, right-aligned at `right`; `a` its fade, `slide` how far it still has to come.
local function row(right, y, h, text, size, face, pic, pic_size, color, a, slide)
	local tw = Draw.text(text, 0, 0, { size = size, face = face, measure = true })
	local pad = 14
	local w = pad + (pic and (pic_size + 12) or 0) + tw + pad
	local x = right - w + slide
	Draw.set_alpha(a)
	Draw.rect(x, y, w, h, INK)
	Draw.rect(right - 3 + slide, y, 3, h, ACCENT)
	local tx = x + pad
	if pic then
		Draw.image(pic, tx, y + (h - pic_size) / 2, pic_size, pic_size, color)
		tx += pic_size + 12
	end
	Draw.text(text, tx, y + (h - size * 0.72) / 2, { size = size, face = face, color = WHITE, capline = true })
	Draw.set_alpha(1)
end

local function draw_feed(dt)
	local f = feed
	f.t += dt
	local n = #f.lines + 1
	local total = FEED_STAGGER * (n - 1) + FEED_IN + FEED_STAY + FEED_OUT
	if f.t > total then
		feed = nil
		return
	end
	local right = Draw.width() - 56
	local y = 330
	for i = 0, n - 1 do
		local t0 = i * FEED_STAGGER
		local local_t = f.t - t0
		if local_t > 0 then
			local a = ease(local_t / FEED_IN)
			local out = f.t - (total - FEED_OUT)
			if out > 0 then
				a *= 1 - math.clamp(out / FEED_OUT, 0, 1)
			end
			local slide = (1 - ease(local_t / FEED_IN)) * 70
			if i == 0 then
				row(right, y, 58, f.name, 30, "condensed", icon(f.icon), 38, WHITE, a, slide)
				y += 66
			else
				-- A line is its text, or { text, icon } (the keycard: a key instead of the plus).
				local ln = f.lines[i]
				local text = type(ln) == "table" and ln[1] or ln
				local pic = icon(type(ln) == "table" and ln[2] or "plus")
				row(right, y, 40, text, 22, "plain", pic, 16, ACCENT, a, slide)
				y += 46
			end
		end
	end
end

-- The badge: the cicada, the disguise's icon under it, the suspicion under that.
local function draw_badge(dt)
	local c = chip
	local cic, pic = icon("cicada"), icon(c.icon)
	local x, y = B.BADGE_X, B.BADGE_Y
	c.badge = math.min(1, (c.badge or 0) + dt * 2)
	local a = ease(c.badge)
	local w, h, n = B.BADGE_W, B.BADGE_H, B.BADGE_ICON
	local mid = x + w / 2        -- everything is centred on the cicada's middle
	if cic then
		Draw.image(cic, x, y, w, h, { 255, 255, 255, B.BADGE_ALPHA * a })
	end
	local iy = y + h + 6
	if pic then
		local col = c.hot and HOT or WHITE
		Draw.image(pic, mid - n / 2, iy, n, n, { col[1], col[2], col[3], math.min(1, B.BADGE_ALPHA + 0.27) * a })
	end
	local v = c.shown or 0
	if v > 0.015 then
		local bw, by = 44, iy + n + 5
		Draw.rect(mid - bw / 2, by, bw, 3, { 255, 255, 255, 0.16 * a })
		local col = v >= 0.66 and HOT or v >= 0.33 and WARM or ACCENT
		Draw.rect(mid - bw / 2, by, bw * v, 3, { col[1], col[2], col[3], 0.9 * a })
	end
end

local function draw_chip(dt)
	local c = chip
	c.t += dt
	c.stay -= dt
	local x = B.x or 48
	local y = B.y or 668
	local a = ease(c.t / 0.4) * (c.stay < 0 and 1 - ease(-c.stay / 0.6) or 1)
	Draw.set_alpha(a)
	local nw = Draw.text(c.name, 0, 0, { size = 20, face = "condensed", measure = true })
	local sw = c.text ~= "" and Draw.text(c.text, 0, 0, { size = 17, face = "plain", measure = true }) or 0
	local w = 14 + 34 + 12 + math.max(nw, sw) + 16
	local h = c.text ~= "" and 52 or 44
	local bar = c.shown > 0.015
	if bar then
		h += 8
	end
	Draw.rect(x, y, w, h, INK_SOFT)
	Draw.rect(x, y, 3, h, c.hot and HOT or ACCENT)
	local pic = icon(c.icon)
	if pic then
		Draw.image(pic, x + 14, y + (h - 34) / 2, 34, 34, c.hot and HOT or WHITE)
	end
	local tx = x + 14 + 34 + 12
	if c.text ~= "" then
		Draw.text(c.name, tx, y + 9, { size = 20, face = "condensed", color = WHITE, capline = true })
		Draw.text(c.text, tx, y + 31, { size = 17, face = "plain", color = c.hot and HOT or DIM, capline = true })
	else
		Draw.text(c.name, tx, y + (h - 14) / 2, { size = 20, face = "condensed", color = WHITE, capline = true })
	end
	if bar then
		-- Suspicion: a thin bar along the chip's foot, warmer as it fills.
		local v = c.shown
		Draw.rect(x + 3, y + h - 5, w - 3, 5, TRACK)
		Draw.rect(x + 3, y + h - 5, (w - 3) * v, 5, v >= 0.66 and HOT or v >= 0.33 and WARM or ACCENT)
	end
	Draw.set_alpha(1)
end

local function draw_note(dt)
	local c = note
	c.t += dt
	c.stay -= dt
	if c.stay <= -0.6 then
		note = nil
		return
	end
	local x = B.x or 48
	local y = (B.y or 668) - ((chip ~= nil and chip.stay > -0.6) and 68 or 0)
	local a = ease(c.t / 0.35) * (c.stay < 0 and 1 - ease(-c.stay / 0.6) or 1)
	Draw.set_alpha(a)
	local nw = Draw.text(c.name, 0, 0, { size = 20, face = "condensed", measure = true })
	local sw = c.text ~= "" and Draw.text(c.text, 0, 0, { size = 17, face = "plain", measure = true }) or 0
	local w = 14 + 34 + 12 + math.max(nw, sw) + 16
	local h = c.text ~= "" and 52 or 44
	x -= (1 - ease(c.t / 0.35)) * 14   -- (it slides in from the left)
	Draw.rect(x, y, w, h, INK_SOFT)
	Draw.rect(x, y, 3, h, ACCENT)
	local pic = icon(c.icon)
	if pic then
		Draw.image(pic, x + 14, y + (h - 34) / 2, 34, 34, WHITE)
	end
	local tx = x + 14 + 34 + 12
	if c.text ~= "" then
		Draw.text(c.name, tx, y + 9, { size = 20, face = "condensed", color = WHITE, capline = true })
		Draw.text(c.text, tx, y + 31, { size = 17, face = "plain", color = DIM, capline = true })
	else
		Draw.text(c.name, tx, y + (h - 14) / 2, { size = 20, face = "condensed", color = WHITE, capline = true })
	end
	Draw.set_alpha(1)
end

local function draw_seen(dt)
	local s = seen
	if now - s.at > 1.2 then   -- (the crew says it five times a second while there is anything to say)
		s.v, s.hot = 0, false
	end
	s.hot_for = s.hot and s.hot_for + dt or 0
	local want = (s.hot and s.hot_for > 4) and 0 or s.v   -- once they have drawn it stays a moment, then goes
	s.shown += (want - s.shown) * math.min(1, dt * 6)
	local v = s.shown
	if v < 0.01 then
		s.shown = 0
		return
	end
	local w = B.SEEN_W
	local x, y = (Draw.width() - w) / 2, B.SEEN_Y
	local col = (s.hot or v >= 0.66) and HOT or v >= 0.33 and WARM or ACCENT
	Draw.set_alpha(math.min(1, v * 8))
	Draw.rect(x - 12, y - 32, w + 24, 54, INK_SOFT)
	local tw = Draw.text(s.t, 0, 0, { size = 18, face = "condensed", measure = true })
	Draw.text(s.t, x + (w - tw) / 2, y - 23, { size = 18, face = "condensed", color = col, capline = true })
	Draw.rect(x, y, w, 10, TRACK)
	Draw.rect(x, y, w * v, 10, col)
	Draw.set_alpha(1)
end

-- Every tick (before anything that returns early).
-- Something more drawn in the same frame (the admin panel): function(Draw, dt), or nil.
B.overlay = nil
function B.draw(dt)
	if Draw == nil or (feed == nil and chip == nil and note == nil and B.overlay == nil and seen.v <= 0 and seen.shown <= 0) then
		return
	end
	dt = math.clamp(type(dt) == "number" and dt or 1 / 30, 0, 0.25)
	now += dt
	local ok, why = pcall(function()
		Draw.begin_frame(dt)
		if feed ~= nil then
			draw_feed(dt)
		end
		if chip ~= nil then
			chip.shown = (chip.shown or 0) + ((chip.sus or 0) - (chip.shown or 0)) * math.min(1, dt * 8)
			draw_badge(dt)
			if chip.stay > -0.6 then
				draw_chip(dt)
			end
		end
		if note ~= nil then
			draw_note(dt)
		end
		draw_seen(dt)
		if B.overlay ~= nil then
			B.overlay(Draw, dt)
		end
		Draw.end_frame()
	end)
	if not ok and not B.said then
		B.said = true
		vise.log("contractor: cover: the disguise buff could not be drawn: " .. tostring(why))
	end
end

function B.available()
	return Draw ~= nil
end

return B
