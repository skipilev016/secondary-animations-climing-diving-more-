-- The key poses of every move, and the maths that blends them.
-- MIT License, Copyright (c) 2026 G94NG. Made with AI help.
-- A key is { u, root, neck, right arm, left arm, right leg, left leg }, u = 0..1 of the move. A joint is
-- { x, y, z, rx, ry, rz } in the parent body's axes (degrees): rx+ swings a limb forward and
-- up, rx- leans the body forward, rz- leans it to its right. Numbers are blended, not CFrames, so a roll can go right round.
local M = {}
local NAMES = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }

-- Right hand on the wall (reach pins it), body tipped over it, legs trailing past on the left.
M.Vault = {
	{ 0.00, { 0, -0.05, 0, -8, 0, 0 }, { 0, 0, 0, 2, 0, 0 }, { 0, 0, 0, 34, 0, 6 }, { 0, 0, 0, -16, 0, -30 }, { 0, 0, 0, 30, 0, 2 }, { 0, 0, 0, -22, 0, -2 } },
	{ 0.10, { 0, -0.08, 0, -12, 4, -6 }, { 0, 0, 0, 5, 0, 3 }, { 0, 0, 0, 72, 0, 8 }, { 0, 0, 0, 5, 0, -58 }, { 0, 0.2, 0, 30, 0, 0 }, { 0, 0, 0, -20, 0, -8 } },
	{ 0.25, { 0, 0, 0, -14, 8, -23 }, { 0, 0, 0, 6, 0, 10 }, { 0, 0, 0, 44, 0, 22 }, { 0, 0, 0, 8, 0, -76 }, { 0, 0.25, 0, -8, 0, -16 }, { 0, 0, 0, -24, 0, -32 } },
	{ 0.50, { 0, 0, 0, -12, 6, -40 }, { 0, 0, 0, 6, 0, 22 }, { 0, 0, 0, 6, 0, 40 }, { 0, 0, 0, 4, 0, -68 }, { 0, 0.4, 0, -34, 0, -36 }, { 0, 0, 0, -20, 0, -46 } },
	{ 0.70, { 0, 0, 0, -9, 2, -32 }, { 0, 0, 0, 4, 0, 18 }, { 0, 0, 0, -24, 0, 42 }, { 0, 0, 0, 16, 0, -54 }, { 0, 0.3, 0, -20, 0, -28 }, { 0, 0, 0, -8, 0, -36 } },
	{ 0.86, { 0, -0.05, 0, -8, 0, -13 }, { 0, 0, 0, 2, 0, 6 }, { 0, 0, 0, -24, 0, 30 }, { 0, 0, 0, 38, 0, -28 }, { 0, 0, 0, -14, 0, -4 }, { 0, 0, 0, 14, 0, -13 } },
	{ 1.00, { 0, -0.16, 0, -9, 0, -2 }, { 0, 0, 0, 0, 0, 0 }, { 0, 0, 0, -14, 0, 18 }, { 0, 0, 0, 50, 0, -11 }, { 0, 0, 0, -20, 0, 2 }, { 0, 0, 0, 26, 0, -2 } },
}
-- Off both feet with the legs wide, left arm first, flat through the opening.
M.Dive = {
	{ 0.00, { 0, -0.1, 0, -10, 0, 0 }, { 0, 0, 0, 4, 0, 0 }, { 0, 0, 0, 14, 0, 14 }, { 0, 0, 0, -8, 0, -40 }, { 0, 0, 0, 12, 0, 5 }, { 0, 0, 0, -12, 0, -4 } },
	{ 0.17, { 0, 0, 0, -44, 0, 3 }, { 0, 0, 0, 22, 0, 0 }, { 0, 0, 0, 78, 0, 26 }, { 0, 0, 0, 108, 0, -34 }, { 0, 0, 0, -16, 0, 25 }, { 0, 0, 0, -26, 0, -29 } },
	{ 0.34, { 0, 0, 0, -76, 0, 4 }, { 0, 0, 0, 30, 0, 0 }, { -0.05, 0, 0, 138, 0, 8 }, { 0.12, 0, 0, 156, 0, -4 }, { 0, 0, 0, -14, 0, 13 }, { 0, 0, 0, -6, 0, -16 } },
	{ 0.66, { 0, 0, 0, -94, 0, -7 }, { 0, 0, 0, 18, 0, 0 }, { -0.12, 0, 0, 164, 0, -4 }, { 0.15, 0, 0, 158, 0, 6 }, { 0, 0, 0, -9, 0, 3 }, { 0, 0, 0, 2, 0, -5 } },
	{ 1.00, { 0, 0, 0, -140, 0, -16 }, { 0, 0, 0, -20, 0, 12 }, { 0, 0, 0, 132, 0, 4 }, { 0, 0, 0, 146, 0, -8 }, { 0, 0.05, 0, 14, 0, 6 }, { 0, 0, 0, 30, 0, -9 } },
}
-- Over the right shoulder, lying on its side for a moment, legs trailing left, up in a lunge.
M.Roll = {
	{ 0.00, { 0, 0, 0, -140, 0, -16 }, { 0, 0, 0, -20, 0, 12 }, { 0, 0, 0, 132, 0, 4 }, { 0, 0, 0, 146, 0, -8 }, { 0, 0.05, 0, 14, 0, 6 }, { 0, 0, 0, 30, 0, -9 } },
	{ 0.20, { 0, 0, 0, -202, 0, -30 }, { 0, 0, 0, -40, 0, 12 }, { 0, 0, 0, 84, 0, -4 }, { 0, 0, 0, 104, 0, 4 }, { 0, 0.25, 0, 58, 0, 4 }, { 0, 0.15, 0, 40, 0, -10 } },
	{ 0.40, { 0, 0, 0, -262, 0, -54 }, { 0, 0, 0, -32, 0, 10 }, { 0, 0, 0, 58, 0, -6 }, { 0, 0, 0, 66, 0, 2 }, { 0, 0.25, 0, 62, 0, 2 }, { 0, 0.15, 0, 42, 0, -8 } },
	{ 0.56, { 0, 0, 0, -304, 0, -64 }, { 0, 0, 0, -18, 0, 12 }, { 0, 0, 0, 40, 0, 4 }, { 0, 0, 0, 34, 0, -14 }, { 0, 0.2, 0, 44, 0, 0 }, { 0, 0.05, 0, 14, 0, -14 } },
	{ 0.72, { 0, 0, 0, -334, 0, -44 }, { 0, 0, 0, -6, 0, 16 }, { 0, 0, 0, 22, 0, 22 }, { 0, 0, 0, 24, 0, -40 }, { 0, 0.3, 0, 52, 0, 8 }, { 0, 0, 0, -20, 0, -20 } },
	{ 0.87, { 0, -0.2, 0, -347, 0, -24 }, { 0, 0, 0, 0, 0, 12 }, { 0, 0, 0, 10, 0, 24 }, { 0, 0, 0, 30, 0, -32 }, { 0, 0.15, 0, 34, 0, 10 }, { 0, 0, 0, -30, 0, -20 } },
	{ 1.00, { 0, -0.15, 0, -351, 0, -9 }, { 0, 0, 0, 1, 0, 4 }, { 0, 0, 0, -14, 0, 18 }, { 0, 0, 0, 34, 0, -16 }, { 0, 0, 0, 18, 0, 4 }, { 0, 0, 0, -26, 0, -8 } },
}
-- Arms swing up sideways, both hands on the edge (reach pins them), head thrown back in the pull, left
-- knee out to the side, arms flare while standing up.
M.Climb = {
	{ 0.00, { 0, -0.15, 0, -8, 0, 0 }, { 0, 0, 0, 10, 0, 0 }, { 0, 0, 0, -8, 0, 20 }, { 0, 0, 0, -8, 0, -20 }, { 0, 0, 0, 10, 0, 3 }, { 0, 0, 0, -12, 0, -3 } },
	{ 0.07, { 0, -0.05, 0, -4, 0, 0 }, { 0, 0, 0, 16, 0, 0 }, { 0, 0, 0, 2, 0, 52 }, { 0, 0, 0, 2, 0, -46 }, { 0, 0, 0, -4, 0, 4 }, { 0, 0, 0, -10, 0, -4 } },
	{ 0.13, { 0, 0, 0, -2, 0, 0 }, { 0, 0, 0, 18, 0, 0 }, { 0, 0, 0, 14, 0, 96 }, { 0, 0, 0, 14, 0, -90 }, { 0, 0, 0, -6, 0, 4 }, { 0, 0, 0, 0, 0, -4 } },
	{ 0.20, { 0, 0, 0, 2, 0, 0 }, { 0, 0, 0, 16, 0, 0 }, { 0.25, 0, 0, 30, 0, 128 }, { -0.25, 0, 0, 30, 0, -126 }, { 0, 0.05, 0, 14, 0, 4 }, { 0, 0, 0, 5, 0, -4 } },
	{ 0.31, { 0, 0, 0, 3, 0, 0 }, { 0, 0, 0, 20, 0, 0 }, { 0.25, 0, 0, 32, 0, 128 }, { -0.25, 0, 0, 32, 0, -128 }, { 0, 0.1, 0, 10, 0, 4 }, { 0, 0, 0, 2, 0, -4 } },
	{ 0.40, { 0, 0, 0, -2, 0, 2 }, { 0, 0, 0, 46, 0, 0 }, { 0.25, 0, 0, 40, 0, 80 }, { -0.25, 0, 0, 40, 0, -80 }, { 0, 0, 0, -6, 0, 4 }, { 0, 0.05, 0, 10, 0, -4 } },
	{ 0.50, { 0, 0, 0, -10, 0, 0 }, { 0, 0, 0, 42, 0, 0 }, { 0, 0, 0, 36, 0, 48 }, { 0, 0, 0, 36, 0, -48 }, { 0, 0, 0, -10, 0, 4 }, { 0, 0.15, 0, 16, 0, -8 } },
	{ 0.62, { 0, 0, 0, -21, 0, -5 }, { 0, 0, 0, 10, 0, 3 }, { 0, 0, 0, 28, 0, 40 }, { 0, 0, 0, 30, 0, -44 }, { 0, 0, 0, -8, 0, 4 }, { -0.1, 0.7, 0, 12, 0, -20 } },
	{ 0.74, { 0, -0.05, 0, -24, 0, -10 }, { 0, 0, 0, -6, 0, 5 }, { 0, 0, 0, 20, 0, 34 }, { 0, 0, 0, 26, 0, -38 }, { 0, 0, 0, -16, 0, 6 }, { -0.15, 0.75, -0.2, 72, 0, -25 } },
	{ 0.86, { 0, -0.12, 0, -16, 0, -4 }, { 0, 0, 0, 0, 0, 2 }, { 0, 0, 0, 4, 0, 38 }, { 0, 0, 0, 8, 0, -40 }, { 0, 0.55, 0, 32, 0, 5 }, { -0.05, 0.3, -0.05, 30, 0, -12 } },
	{ 1.00, { 0, -0.1, 0, -5, 0, 0 }, { 0, 0, 0, 0, 0, 0 }, { 0, 0, 0, -2, 0, 30 }, { 0, 0, 0, -2, 0, -30 }, { 0, 0, 0, 4, 0, 5 }, { 0, 0, 0, 2, 0, -5 } },
}
-- Wall cover. The body faces away from the wall. The leans are for the body's right, mirrored for left.
M.Hide = {
	{ 0, { 0, -0.05, 0.03, 3, 0, 0 }, { 0, 0, 0, -3, 0, 0 }, { 0, 0, 0, -4, 0, 4 }, { 0, 0, 0, -4, 0, -4 }, { 0, 0, 0, 4, 0, 1 }, { 0, 0, 0, 4, 0, -1 } },
	{ 1, { 0.62, -0.1, -0.05, -4, -12, -14 }, { 0, 0, 0, 12, -54, 17 }, { 0.03, 0, 0, 9, 0, 15 }, { 0, 0, 0, -5, 0, -13 }, { 0, 0, 0, 6, 0, 14 }, { 0, 0.02, 0, 2, 0, -6 } },
}
M.Sit = {
	{ 0, { 0, -1.45, 0, -6, 0, 0 }, { 0, -0.05, 0, -6, 0, 0 }, { 0, 0, 0, 10, 0, 5 }, { 0, 0, 0, 10, 0, -5 }, { 0, 0.23, -0.1, 87, 0, 13 }, { 0, 0.65, -0.2, 74, 0, -2 } },
	{ 1, { 0.78, -1.44, -0.1, -13, -10, -17 }, { 0, 0, 0, 12, -48, 18 }, { 0.05, 0, 0, 14, 0, 17 }, { 0, 0, 0, 0, 0, -11 }, { 0, 0.28, -0.1, 94, 0, -4 }, { 0, 0.65, -0.2, 82, 0, -30 } },
}

local function build(v)
	return CFrame.new(v[1], v[2], v[3]) * CFrame.Angles(math.rad(v[4]), math.rad(v[5]), math.rad(v[6]))
end
local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
M.smooth = smooth

-- Smooth curve through the keys (Hermite with the neighbours' slope), so no joint stops at a key.
local function joint(clip, u, j)
	local i = 1
	while i < #clip - 1 and u > clip[i + 1][1] do
		i += 1
	end
	local a, b = clip[i], clip[i + 1]
	local before, after = clip[i - 1] or a, clip[i + 2] or b
	local span = b[1] - a[1]
	local s = math.clamp((u - a[1]) / span, 0, 1)
	local s2, s3 = s * s, s * s * s
	local v = {}
	for k = 1, 6 do
		local p0, p1 = a[j + 1][k], b[j + 1][k]
		local m0 = (p1 - before[j + 1][k]) / (b[1] - before[1]) * span
		local m1 = (after[j + 1][k] - p0) / (after[1] - a[1]) * span
		v[k] = (2 * s3 - 3 * s2 + 1) * p0 + (s3 - 2 * s2 + s) * m0 + (3 * s2 - 2 * s3) * p1 + (s3 - s2) * m1
	end
	return v
end
-- lag: the left arm and the neck run this much behind, so the two sides never move as one
function M.sample(clip, u, lag)
	local out = {}
	for j, name in NAMES do
		out[name] = build(joint(clip, (j == 4 or j == 2) and u - (lag or 0) or u, j))
	end
	return out
end
-- Two clips one after the other, in seconds, as one curve: no change of speed where they meet
function M.join(a, b, ta, tb)
	local out = {}
	for _, key in a do
		local copy = table.clone(key)
		copy[1] = key[1] * ta
		table.insert(out, copy)
	end
	for i = 2, #b do
		local copy = table.clone(b[i])
		copy[1] = ta + b[i][1] * tb
		table.insert(out, copy)
	end
	return out
end

-- One number along keys { t, value }: passes through every key without stopping and never swings past one.
-- from, to: speed at the first and last key (nil: whatever fits)
function M.curve(keys, t, from, to)
	local n = #keys
	t = math.clamp(t, keys[1][1], keys[n][1])
	local i = 1
	while i < n - 1 and t > keys[i + 1][1] do
		i += 1
	end
	local function secant(k)
		return (keys[k + 1][2] - keys[k][2]) / (keys[k + 1][1] - keys[k][1])
	end
	local function slope(k)
		if k == 1 then
			return from or secant(1)
		elseif k == n then
			return to or secant(n - 1)
		end
		local a, b = secant(k - 1), secant(k)
		if a * b <= 0 then
			return 0
		end
		local ha, hb = keys[k][1] - keys[k - 1][1], keys[k + 1][1] - keys[k][1]
		local w1, w2 = 2 * hb + ha, hb + 2 * ha
		return (w1 + w2) / (w1 / a + w2 / b)
	end
	local h = keys[i + 1][1] - keys[i][1]
	local s = (t - keys[i][1]) / h
	local s2, s3 = s * s, s * s * s
	return (2 * s3 - 3 * s2 + 1) * keys[i][2] + (s3 - 2 * s2 + s) * h * slope(i)
		+ (3 * s2 - 2 * s3) * keys[i + 1][2] + (s3 - s2) * h * slope(i + 1)
end

-- Turns an arm so its hand is at target (in the root's space). side 1 = right. The arm may slide out of the shoulder a little.
local SLACK = 0.45
function M.reach(pose, side, target, w)
	if w <= 0 then
		return
	end
	local name = side > 0 and "Right Shoulder" or "Left Shoulder"
	local goal = pose.RootJoint:PointToObjectSpace(target) - Vector3.new(side, 0.5, 0)
	local hand = Vector3.new(0.5 * side, -1.5, 0)
	local now = pose[name].Rotation * hand
	local axis = now:Cross(goal)
	local turn = pose[name].Rotation
	if axis.Magnitude > 0.001 then
		turn = CFrame.fromAxisAngle(axis.Unit, now:Angle(goal)) * turn
	end
	local slide = goal - turn * hand
	if slide.Magnitude > SLACK then
		slide = slide.Unit * SLACK
	end
	pose[name] = pose[name]:Lerp(CFrame.new(slide) * turn, w)
end

local SWAP = { 1, 2, 4, 3, 6, 5 }
local function side(key, s, j) -- joint j of a lean, mirrored when s < 0
	if s > 0 then
		return key[j + 1]
	end
	local v = key[SWAP[j] + 1]
	return { -v[1], v[2], v[3], v[4], -v[5], -v[6] }
end
-- A look to one side, a pause, a look somewhere else: quick turns, uneven pauses
local LOOKS = { -34, 6, 38, 22, -40, -12, 30, -26, 0 }
local function glance(t)
	local i = math.floor(t / 1.5)
	local late = (i * 0.37 % 1) * 0.6
	local a, b = LOOKS[(i - 1) % #LOOKS + 1], LOOKS[i % #LOOKS + 1]
	return a + (b - a) * smooth((t - i * 1.5 - late) / 0.26)
end
local BEHIND = { 2, 1, 3, 3, 4, 4 } -- which of o.peek drives a joint: 1 body, 2 head, 3 arms, 4 legs
-- o: t; low 0..1 (sitting behind a low wall); peek { body, head, arms, legs }, each -1..1, + = to the body's right;
-- step (studs shuffled), dir (1 = to the body's right), moving 0..1; enter 0..1 and turn (-1 / 1), the turn into the wall
M.STRIDE = 1.4 -- studs for one step of both feet
function M.cover(o)
	local breath = math.sin(o.t * 1.9)
	local look = glance(o.t) * (1 - o.moving) - 42 * o.dir * o.moving
	local out = {}
	for j = 1, 6 do
		local w = o.peek[j == 1 and 1 or j == 2 and 2 or j <= 4 and 3 or 4]
		local s, v = w >= 0 and 1 or -1, {}
		local up, down = M.Hide[1][j + 1], M.Sit[1][j + 1]
		local upLean, downLean = side(M.Hide[2], s, j), side(M.Sit[2], s, j)
		if j >= 5 and o.sit < 0 then
			down = side(M.Sit[1], -1, j)
		end
		for k = 1, 6 do
			local a = up[k] + (down[k] - up[k]) * o.low
			local b = upLean[k] + (downLean[k] - upLean[k]) * o.low
			v[k] = a + (b - a) * math.abs(w)
		end
		out[j] = v
	end
	local still = 1 - math.abs(o.peek[2])
	out[1][2] += breath * 0.012
	out[2][4] += breath
	out[2][5] += look * still * (1 - 0.2 * o.low)
	out[3][6] += breath * 0.7
	out[4][6] -= breath * 0.7
	if o.moving > 0.005 then
		-- The leading foot steps out while the other one stands, then the other one closes up. A standing foot stays put.
		local m, half = o.moving, M.STRIDE / 4
		for n = 0, 1 do
			local j = (o.dir > 0) == (n == 0) and 5 or 6
			local p = (o.step / M.STRIDE + n * 0.5) % 1
			local swing = p < 0.5
			local at = swing and -half + 2 * half * smooth(p * 2) or half - 2 * half * (p - 0.5) * 2
			local lift = swing and math.sin(p * 2 * math.pi) or 0
			local tall = (1 - o.low) * m
			out[j][6] += math.deg(math.asin((at + (n == 0 and 0.3 or -0.3)) / 2)) * o.dir * tall
			out[j][2] += 0.22 * lift * tall
			out[j][4] += (10 * lift) * tall
			-- sitting: heels reach out and pull, the seat lifts
			out[j][6] += (10 * at / half + (n == 0 and 5 or -5)) * o.dir * o.low * m
			out[j][4] += 9 * lift * o.low * m
		end
		local beat = math.sin(o.step / M.STRIDE * 2 * math.pi)
		out[1][2] -= (0.05 + 0.04 * math.cos(o.step / M.STRIDE * 4 * math.pi)) * m
		out[1][6] -= (2.5 * o.dir + 2 * beat * o.dir) * m
		out[3][4] += 7 * beat * m
		out[4][4] -= 7 * beat * m
		out[3][6] += 5 * m
		out[4][6] -= 5 * m
	end
	-- Turning the back to the wall: the head goes first, one foot comes up, the arms swing out behind it
	if o.enter < 1 then
		local early = math.sin(math.pi * smooth(o.enter * 1.35))
		local bell = math.sin(math.pi * o.enter)
		local late = math.sin(math.pi * smooth(o.enter * 1.3 - 0.3))
		out[2][5] += 28 * o.turn * early
		out[2][4] += 20 * math.max(1 - o.enter * 3, 0)
		local j = o.turn > 0 and 5 or 6
		out[j][2] += 0.28 * bell * (1 - o.low)
		out[j][4] += 34 * bell * (1 - o.low)
		out[3][6] += 20 * late
		out[4][6] -= 20 * late
		out[3][4] += 14 * o.turn * late
		out[4][4] -= 14 * o.turn * late
		out[1][6] += 5 * o.turn * bell
	end
	local pose = {}
	for j, name in NAMES do
		pose[name] = build(out[j])
	end
	return pose
end
return M
