-- Wall movement for R6 characters: vault, window dive with a roll, pull up onto ledges, and hiding against a wall.
-- MIT License, Copyright (c) 2026 G94NG. Made with AI help. How to install and use it: see README.md.
--
-- Jump while moving at something:
--   low and thin              -> vault, one hand on it
--   an opening over a low sill -> dive through and roll
--   taller, up to ClimbMax    -> pull yourself up
-- Cover key against a wall: back to the wall. Walk to the corner to lean round it. Behind a low wall you sit. The cover
-- key, jump or walking away lets go.
-- While a move runs the character has the attribute ParkourMove = Vault / Dive / Climb / Cover, and while you lean
-- CoverPeek = 1 (to your right) or -1.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")
local player = Players.LocalPlayer
local Settings = require(script:WaitForChild("Settings"))
local Moves = require(script:WaitForChild("Poses"))

-- The cover key, as an input action so keyboard and controller share one handler
local controls = Instance.new("InputContext")
controls.Name = "WallMovementControls"
local coverAction = Instance.new("InputAction")
coverAction.Name = "Cover"
coverAction.Type = Enum.InputActionType.Bool
coverAction.Parent = controls
for name, key in { Keyboard = Settings.CoverKey, Gamepad = Settings.CoverButton } do
	local binding = Instance.new("InputBinding")
	binding.Name = name
	binding.KeyCode = key
	binding.Parent = coverAction
end
controls.Parent = ReplicatedStorage

local V, UP = Vector3.new, Vector3.yAxis
local FLAT = V(1, 0, 1)

local VAULT_MIN, VAULT_MAX, VAULT_DEEP = Settings.VaultMin, Settings.VaultMax, Settings.VaultDeep
local CLIMB_MAX, OPENING = Settings.ClimbMax, Settings.Opening
local COVER_TALL, COVER_LOW = Settings.CoverTall, Settings.CoverLow
local COVER_SPEED, COVER_SPEED_LOW = Settings.CoverSpeed, Settings.CoverSpeedLow
local BACK = 0.6 -- middle of the body to the wall
local PEEK_TALL, PEEK_LOW = { 0.2, 0.12, 0.26, 0.24 }, { 0.16, 0.1, 0.22, 0.2 } -- leaning: body, head, arms, legs

local character, hum, root
local joints = {} -- name -> { motor, the turn of its C0 }
local move -- the running move
local fade -- the last pose easing off after a move
local was = {} -- the pose the body had when the move began
local solid = {} -- body parts whose collision is off during a move
local tick_ = 0 -- length of this physics step
local readyAt, catchUntil, nextCatch = 0, 0, 0
local lean, leanSpeed = 0, 0 -- camera

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.RespectCanCollide = true
ray.IgnoreWater = true
local see = RaycastParams.new()
see.FilterType = Enum.RaycastFilterType.Exclude
see.IgnoreWater = true
local box = OverlapParams.new()
box.FilterType = Enum.RaycastFilterType.Exclude
box.RespectCanCollide = true
box.MaxParts = 1

local function smooth(t)
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function flat(v)
	return v * FLAT
end
local function aim() -- look through players and tagged things, collide like your body does
	local skip = CollectionService:GetTagged(Settings.IgnoreTag)
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(skip, other.Character)
		end
	end
	ray.FilterDescendantsInstances, see.FilterDescendantsInstances, box.FilterDescendantsInstances = skip, skip, skip
	ray.CollisionGroup, box.CollisionGroup = root.CollisionGroup, root.CollisionGroup
end
local function cast(from, by)
	return workspace:Raycast(from, by, ray)
end
local function empty(cf, size)
	return #workspace:GetPartBoundsInBox(cf, size, box) == 0
end
local function usable(part)
	if not part.Anchored then
		return false
	end
	local at = part
	while at and at ~= workspace do
		if at:GetAttribute(Settings.SkipAttribute) or at:FindFirstChildOfClass("Humanoid") then
			return false
		end
		at = at.Parent
	end
	return true
end
-- Something you can see but walk through (a painted wall over its collision body, a pane) also blocks the way
local function inSight(from, to)
	local hit = workspace:Raycast(from, to - from, see)
	if not hit or hit.Instance.Transparency > 0.9 then
		return false
	end
	local s = hit.Instance.Size
	local big = math.max(s.X, s.Y, s.Z)
	return s.X + s.Y + s.Z - big - math.min(s.X, s.Y, s.Z) >= 1.5
end

local function allowed()
	return root and root.Parent and hum.Health > 0 and not hum.Sit and not hum.PlatformStand and not root.Anchored
		and not player:GetAttribute(Settings.OffAttribute)
		and workspace.CurrentCamera.CameraType == Enum.CameraType.Custom
end
local function canStart()
	return not move and os.clock() > readyAt and allowed()
		and not UserInputService:GetFocusedTextBox() and not GuiService.MenuIsOpen
end

------------------------------------------------------------------------------------------------------------------------
-- What is in front of you
local function look(dir, reach)
	local feet = root.Position.Y - 3
	local near
	for _, h in { 0.8, 1.6, 2.4, 3.3, 4.2 } do
		local hit = cast(V(root.Position.X, feet + h, root.Position.Z), dir * reach)
		if hit and math.abs(hit.Normal.Y) < 0.3 and (not near or hit.Distance < near.Distance - 0.05) then
			near = hit
		end
	end
	if not near or not usable(near.Instance) then
		return nil
	end
	local normal = flat(near.Normal).Unit
	if -normal:Dot(dir) < 0.6 then
		return nil
	end
	local into = -normal
	local face = V(near.Position.X, 0, near.Position.Z)
	local gap = flat(near.Position - root.Position):Dot(into)
	local start = face - into * gap
	-- Going up in steps of a quarter stud: where is it solid, where is the first real opening above something solid
	local from, wasSolid = nil, false
	local function good(a, b)
		return a and b - a >= OPENING
	end
	local bottom, top
	for h = 0.25, 13, 0.25 do
		local open = h > 9 or cast(V(start.X, feet + h, start.Z), into * (gap + 0.6)) == nil
		if open then
			from = from or h
		else
			if good(from, h) then
				if wasSolid then
					bottom, top = from, h
					break
				elseif h - from >= 4.8 then
					return nil -- you can walk under it
				end
			end
			from, wasSolid = nil, true
		end
	end
	if not bottom then
		if not from or not wasSolid then
			return nil
		end
		bottom, top = from, 13
	end
	if bottom < VAULT_MIN - 0.25 or bottom > CLIMB_MAX + 0.25 then
		return nil
	end
	local y = feet + bottom
	for _, inside in { 0.3, 0.08 } do
		local at = face + into * inside
		local hit = cast(V(at.X, y + 0.4, at.Z), V(0, -1, 0))
		if hit then
			y = hit.Position.Y
			break
		end
	end
	if cast(V(root.Position.X, feet + 3, root.Position.Z), V(0, y - feet - 1.4, 0)) then
		return nil -- something over your head
	end
	return { into = into, face = face, gap = gap, y = y, height = y - feet, opening = feet + top - y, feet = feet, part = near.Instance }
end
-- The far side of a wall just under its top, or nil when it is too thick
local function farSide(w)
	local back = V(0, w.y - 0.25, 0) + w.face + w.into * (VAULT_DEEP + 0.3)
	local hit = cast(back, -w.into * (VAULT_DEEP + 0.25))
	return hit and VAULT_DEEP + 0.3 - hit.Distance or nil
end
local function floorUnder(at, y, down)
	return cast(V(at.X, y, at.Z), V(0, -down, 0))
end
local STAND = V(1.8, 4.5, 1.3)

------------------------------------------------------------------------------------------------------------------------
-- Starting and ending
local function hold()
	for part in solid do
		if part.Parent then
			part.CanCollide = false
		end
	end
end
local function begin(kind, m)
	m.kind, m.time, m.from = kind, 0, root.CFrame.Rotation
	m.rotate, m.falling = hum.AutoRotate, hum:GetStateEnabled(Enum.HumanoidStateType.FallingDown)
	move, fade = m, nil
	character:SetAttribute("ParkourMove", kind)
	table.clear(solid)
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") then
			solid[part] = part.CanCollide
		end
	end
	hold()
	hum.Jump = false
	hum.AutoRotate = false
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:ChangeState(Enum.HumanoidStateType.Physics)
	-- Starts from the pose the body is in right now (the normal animation stops at once under a move)
	was = {}
	for name, joint in joints do
		was[name] = joint.turn * joint.motor.Transform * joint.turn:Inverse()
	end
end
-- Puts the pose of the move over the normal animation, which has already played for this step
local function show(dt)
	local pose, w
	if move then
		pose, w = move.draw(dt), 1
		local blend = smooth(move.time / (move.blend or 0.12))
		if blend < 1 then
			for name, joint in pose do
				pose[name] = was[name] and was[name]:Lerp(joint, blend) or joint
			end
		end
		move.pose = pose
	elseif fade then
		fade.time += dt
		pose, w = fade.pose, 1 - smooth(fade.time / fade.length)
		if w <= 0 then
			fade = nil
		end
	end
	if not pose or w <= 0 then
		return
	end
	for name, offset in pose do
		local joint = joints[name]
		if joint then
			joint.motor.Transform = joint.motor.Transform:Lerp(joint.turn:Inverse() * offset * joint.turn, w)
		end
	end
end
-- velocity nil: something else (a cutscene, a seat, the server) has the body now, only give it back
local function finish(velocity, grounded)
	local m = move
	if not m then
		return
	end
	move = nil
	fade = { time = 0, length = m.kind == "Climb" and 0.3 or 0.24, pose = m.pose }
	readyAt = os.clock() + 0.12
	catchUntil = 0
	if character then
		character:SetAttribute("ParkourMove", nil)
	end
	for part, collide in solid do
		if part.Parent then
			part.CanCollide = collide
		end
	end
	table.clear(solid)
	if hum and hum.Parent then
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, m.falling)
		hum.AutoRotate = m.rotate
		if hum.Health > 0 and not hum.Sit then
			hum:ChangeState(grounded and Enum.HumanoidStateType.Running or Enum.HumanoidStateType.Freefall)
		end
	end
	if velocity and root and root.Parent then
		if m.at then
			root.CFrame = CFrame.new(m.at - velocity * tick_) * root.CFrame.Rotation
		end
		root.AssemblyLinearVelocity = velocity
		root.AssemblyAngularVelocity = Vector3.zero
	end
end
local function speedNow()
	return flat(root.AssemblyLinearVelocity).Magnitude
end
-- pos is where the body should be when the step is over: the velocity carries it there, whatever the frame rate does
local function put(pos, rotation, velocity)
	if move then
		move.at = pos
	end
	root.CFrame = CFrame.new(pos - velocity * tick_) * rotation
	-- half a step of gravity, or the body would sag with every slow frame
	root.AssemblyLinearVelocity = velocity + UP * (workspace.Gravity * tick_ / 2)
	root.AssemblyAngularVelocity = Vector3.zero
end
local function facing(dir)
	return CFrame.lookAlong(Vector3.zero, dir)
end

------------------------------------------------------------------------------------------------------------------------
local function startVault(w, dir)
	local deep = farSide(w)
	if not deep then
		return false
	end
	local speed = math.clamp(speedNow(), 13, 24)
	local go = dir:Dot(w.into) > 0.92 and dir or w.into -- keep a slight angle, straighten a wide one
	local lean_ = go:Dot(w.into)
	local here = flat(root.Position)
	local crossing = here + go * ((w.gap + deep / 2) / lean_)
	local apex = w.y + 1.85
	for _, d in { w.gap, w.gap + deep / 2, w.gap + deep } do
		if not empty(CFrame.new(here + go * (d / lean_) + V(0, apex + 0.25, 0)) * facing(go), V(2, 2.6, 1.2)) then
			return false
		end
	end
	-- Lands further on when you come fast, closer when there is no room
	local finishAt, grounded, endY
	for _, past in { math.clamp(speed * 0.3 - deep / 2, 1.9, 5), 1.9 } do
		local at = here + go * ((w.gap + deep) / lean_ + past)
		-- never over a wall into a deep drop
		local floor = not inSight(crossing - go * (deep / 2 + 0.4) + V(0, apex, 0), at + V(0, apex, 0)) and floorUnder(at, w.y + 1, 15)
		if floor then
			local level = floor.Position.Y > w.feet - 1.5
			local y = level and floor.Position.Y + 3 or root.Position.Y - 0.2
			if empty(CFrame.new(at + V(0, y + 0.1, 0)) * facing(go), STAND) then
				finishAt, grounded, endY = at, level, y
				break
			end
		end
	end
	if not finishAt then
		return false
	end
	local first, total = (crossing - here).Magnitude, (finishAt - here).Magnitude
	-- In seconds: over the wall at `over`, down at `length`
	local over = math.clamp(first / speed, 0.2, 0.34)
	local length = over + math.clamp((total - first) / speed, 0.3, 0.34)
	local y0 = root.Position.Y
	local height = { { 0, y0 }, { over, apex }, { length, endY } }
	local along = { { 0, 0 }, { over, first }, { length, total } }
	local beat = { { 0, 0 }, { over, 0.5 }, { length, 1 } }
	local rise, drop = math.max(apex - y0, 0) * 1.9 / over, (endY - apex) * 2 / (length - over)
	local arrive, leave = math.min(speed, first * 2.2 / over), math.min(speed, (total - first) * 1.3 / (length - over))
	local function path(t)
		return here + go * Moves.curve(along, t, arrive, leave) + V(0, Moves.curve(height, t, rise, drop), 0)
	end
	local m = { dir = go }
	local hand = flat(crossing) + go:Cross(UP) * 1.35 + V(0, w.y, 0)
	function m.draw()
		local q = Moves.curve(beat, m.time)
		local pose = Moves.sample(Moves.Vault, q, 0.02)
		Moves.reach(pose, 1, root.CFrame:PointToObjectSpace(hand), smooth((q - 0.2) / 0.14) * (1 - smooth((q - 0.6) / 0.14)))
		return pose
	end
	function m.step(dt)
		local t = math.min(m.time, length)
		put(path(t), m.from:Lerp(facing(go), smooth(m.time / 0.12)), (path(math.min(t + 0.01, length)) - path(math.min(t, length - 0.01))) / 0.01)
		if m.time >= length then
			finish(go * leave + V(0, grounded and 0 or -8, 0), grounded)
		end
	end
	begin("Vault", m)
	return true
end

local function startDive(w)
	local into = w.into
	local deep = farSide(w)
	if not deep then
		return false
	end
	local here = flat(root.Position)
	local right = into:Cross(UP)
	-- Room to both sides in the opening; steer to where the shoulders fit
	local middle = here + into * (w.gap + deep / 2) + V(0, w.y + math.min(w.opening / 2, 1.1), 0)
	local r, l = cast(middle, right * 5), cast(middle, right * -5)
	local a, b = r and r.Distance or 5, l and l.Distance or 5
	if a + b < 3 then
		return false
	end
	local want = math.min(1.7, (a + b) / 2)
	local shift = right * (a < want and a - want or b < want and want - b or 0)
	local apex = w.y + 0.95
	for _, d in { w.gap, w.gap + deep / 2, w.gap + deep } do
		if not empty(CFrame.new(here + shift + into * d + V(0, apex, 0)) * facing(into), V(2.3, 1.4, 0.4)) then
			return false
		end
	end
	if inSight(here + shift + into * math.max(w.gap - 0.4, 0) + V(0, apex, 0), here + shift + into * (w.gap + deep + 2.5) + V(0, apex, 0)) then
		return false
	end
	local down = here + shift + into * (w.gap + deep + 3.4)
	local floor = floorUnder(down, w.y + 0.9, 11)
	if not floor or w.feet - floor.Position.Y > 6 then
		return false
	end
	local ground = floor.Position.Y
	local rolled, out
	for _, d in { 6, 4.5, 3, 2.2 } do
		local at = down + into * d
		local under = floorUnder(at, ground + 2, 3.5)
		if under and empty(CFrame.new(V(at.X, under.Position.Y + 3.1, at.Z)) * facing(into), STAND)
			and not cast(down + V(0, ground + 1.6, 0), into * (d + 0.7)) then
			rolled, out = d, under.Position.Y + 3
			break
		end
	end
	if not rolled then
		return false
	end
	local speed = math.clamp(speedNow(), 14, 21)
	local reach = w.gap + deep + 3.4
	local fly = math.clamp(reach / speed, 0.5, 0.7)
	local roll = 0.52
	local cross = (w.gap + deep / 2) / reach
	local y0 = root.Position.Y
	local out0 = math.min(14, 1.3 * rolled / roll) -- speed coming out of the roll
	-- One curve for the whole move, in seconds: the floor takes the speed away gradually
	local height = { { 0, y0 }, { cross * fly, apex }, { fly, ground + 1.95 }, { fly + 0.22 * roll, ground + 1.62 }, { fly + 0.5 * roll, ground + 1.6 }, { fly + roll, out } }
	local along = { { 0, 0 }, { fly, reach }, { fly + roll, reach + rolled } }
	local rise = math.max(apex - y0, 0) * 1.8 / (cross * fly)
	local clip = Moves.join(Moves.Dive, Moves.Roll, fly, roll)
	local function path(t)
		return here + shift * smooth(t / math.max(cross * fly * 0.8, 0.05)) + into * Moves.curve(along, t, reach / fly, out0)
			+ V(0, Moves.curve(height, t, rise, 0), 0)
	end
	local m = { blend = 0.18, dir = into }
	function m.draw()
		return Moves.sample(clip, m.time, 0.012)
	end
	function m.step()
		put(path(m.time), m.from:Lerp(facing(into), smooth(m.time / 0.12)), (path(m.time + 0.01) - path(m.time)) / 0.01)
		if m.time >= fly + roll then
			finish(into * out0, true)
		end
	end
	begin("Dive", m)
	return true
end

local function startClimb(w, air)
	local into = w.into
	local hang = w.face - into * 0.78
	local top = w.face + into * 0.95
	local floor = floorUnder(top, w.y + 1, 2)
	if not floor or floor.Normal.Y < 0.75 or not usable(floor.Instance) then
		return false
	end
	local stand = V(top.X, floor.Position.Y + 3, top.Z)
	if not empty(CFrame.new(stand + V(0, 0.1, 0)) * facing(into), STAND)
		or not empty(CFrame.new(hang.X, w.y + 1.6, hang.Z) * facing(into), V(1.8, 3, 1))
		or inSight(V(hang.X, w.y + 1.2, hang.Z), V(top.X, w.y + 1.2, top.Z)) then
		return false
	end
	local start = root.Position
	local grip = math.max(w.y - 1.1, math.min(start.Y, w.y - 0.7))
	local length = 1.12 + math.clamp((grip - start.Y - 2.5) * 0.04, 0, 0.1)
	-- In the air already: the hands are nearly there
	local skip = air and 0.1 or 0
	local height = { { skip, start.Y }, { 0.18, grip }, { 0.25, grip - 0.12 }, { 0.32, grip }, { 0.52, w.y + 0.85 },
		{ 0.72, w.y + 1.75 }, { 0.86, w.y + 2.6 }, { 1, stand.Y } }
	-- Along the way to the wall, and the bit sideways to be straight in front of it
	local from, to, last = 0, flat(hang - start):Dot(into), flat(top - start):Dot(into)
	local side = flat(hang - start) - into * to
	local ahead = { { skip, from }, { 0.17, to }, { 0.42, to }, { 0.6, to + 0.35 }, { 0.8, last - 0.55 }, { 1, last } }
	local run = math.clamp(flat(root.AssemblyLinearVelocity):Dot(into) * length, 0, math.max(to, 0) * 2.5 / (0.17 - skip))
	local m = { dir = into }
	local right = into:Cross(UP)
	local edge = V(w.face.X, w.y + 0.05, w.face.Z) + into * 0.15
	local function grab(s) -- closer together on something narrow
		local best = 0.9
		for _, d in { 1.2, 1.6, 2.05 } do
			if not cast(edge + right * (s * d) + V(0, 0.6, 0), V(0, -0.9, 0)) then
				break
			end
			best = d
		end
		return right * (s * best)
	end
	local hands = { [1] = edge + grab(1), [-1] = edge + grab(-1) }
	local walkOut = hum.MoveDirection.Magnitude > 0.1 and 5 or 1.5
	local function path(u)
		return flat(start) + side * smooth((u - skip) / 0.17) + into * Moves.curve(ahead, u, run, walkOut * length)
			+ V(0, Moves.curve(height, u, nil, 0), 0)
	end
	function m.draw()
		local u = math.min(m.time / length + skip, 1)
		local pose = Moves.sample(Moves.Climb, u, 0.01)
		for _, s in { 1, -1 } do
			local late = s < 0 and 0.01 or 0
			local w_ = smooth((u - 0.12 - late) / 0.07) * (1 - smooth((u - 0.58 - late) / 0.14))
			Moves.reach(pose, s, root.CFrame:PointToObjectSpace(hands[s]), w_)
		end
		return pose
	end
	function m.step()
		local u = math.min(m.time / length + skip, 1)
		put(path(u), m.from:Lerp(facing(into), smooth(m.time / 0.16)), (path(math.min(u + 0.01, 1)) - path(math.min(u, 0.99))) / (0.01 * length))
		if u >= 1 then
			finish(into * walkOut, true)
		end
	end
	begin("Climb", m)
	return true
end

-- air: already jumped and a ledge comes past your hands
local function tryMove(air)
	if not canStart() then
		return false
	end
	local dir = flat(hum.MoveDirection)
	if dir.Magnitude < 0.1 then
		return false
	end
	dir = dir.Unit
	aim()
	local w = look(dir, air and 1.7 or 2.4 + speedNow() * 0.1)
	if not w then
		return false
	end
	if air then
		local above = w.y - root.Position.Y
		return above > 0.9 and above < 2.7 and w.opening >= 4.8 and startClimb(w, true)
	end
	if w.height <= VAULT_MAX then
		if w.opening < 4.8 then
			return startDive(w)
		end
		return startVault(w, dir)
	end
	return w.opening >= 4.8 and w.height <= CLIMB_MAX and w.gap < 3.4 and startClimb(w, false)
end

------------------------------------------------------------------------------------------------------------------------
-- Hiding against a wall
local function wallAt(pos, normal, feet, reach) -- hit at sitting height, and whether it is also there at head height
	local low = cast(V(pos.X, feet + 1.6, pos.Z), -normal * reach)
	if not low or low.Normal:Dot(normal) < 0.9 then
		return nil
	end
	local mid = cast(V(pos.X, feet + COVER_LOW - 0.15, pos.Z), -normal * reach)
	if not mid or math.abs(mid.Distance - low.Distance) > 0.6 then
		return nil
	end
	local high = cast(V(pos.X, feet + COVER_TALL - 0.1, pos.Z), -normal * reach)
	return mid.Distance < low.Distance and mid or low, high ~= nil and math.abs(high.Distance - low.Distance) < 0.8
end
local function startCover()
	if not canStart() or hum.FloorMaterial == Enum.Material.Air then
		return false
	end
	aim()
	local feet = root.Position.Y - 3
	local tries = {}
	if hum.MoveDirection.Magnitude > 0.1 then
		table.insert(tries, flat(hum.MoveDirection).Unit)
	end
	local ahead = flat(root.CFrame.LookVector)
	if ahead.Magnitude > 0.1 then
		ahead = ahead.Unit
		local side = ahead:Cross(UP)
		for _, d in { ahead, side, -side, -ahead } do
			table.insert(tries, d)
		end
	end
	local normal, wall, tall
	for _, d in tries do
		local hit = cast(V(root.Position.X, feet + 1.6, root.Position.Z), d * 3.4)
		if hit and math.abs(hit.Normal.Y) < 0.2 and usable(hit.Instance) then
			local n = flat(hit.Normal).Unit
			local found, high = wallAt(root.Position, n, feet, 3.6)
			if found then
				normal, wall, tall = n, found, high
				break
			end
		end
	end
	if not normal then
		return false
	end
	local right = (-normal):Cross(UP) * -1 -- your right hand once your back is to the wall
	local function against(hit)
		return flat(hit.Position) + normal * BACK
	end
	local spot = against(wall)
	if not empty(CFrame.new(spot + normal * 0.15 + V(0, feet + 2.2, 0)) * facing(normal), V(1.6, 2.4, 0.9)) then
		return false
	end
	local m = { blend = 0.12, dir = normal }
	local start, y = root.Position, feet + 3
	local low, moving, step, pace = 0, 0, 0, 0
	local peek, peekSpeed = { 0, 0, 0, 0 }, { 0, 0, 0, 0 } -- body, head, arms, legs: the head goes first, the arms last
	local way, sit = 1, 1
	local rush = root.AssemblyLinearVelocity * FLAT
	local away, atEdge, held = 0, 0, 0
	local turn = select(2, facing(normal):ToObjectSpace(root.CFrame.Rotation):ToOrientation())
	function m.draw(dt)
		local times = tall and PEEK_TALL or PEEK_LOW
		for n = 1, 4 do
			peek[n], peekSpeed[n] = TweenService:SmoothDamp(peek[n], atEdge, peekSpeed[n], times[n], math.huge, dt)
		end
		m.peek = peek[1]
		low += ((tall and 0 or 1) - low) * (1 - math.exp(-dt * 9))
		return Moves.cover({ t = m.time, low = smooth(low), peek = peek, step = step, dir = way, sit = sit, moving = moving,
			enter = math.min(m.time / 0.44, 1), turn = turn > 0 and -1 or 1 })
	end
	function m.step(dt)
		aim()
		local input = flat(hum.MoveDirection)
		if UserInputService:GetFocusedTextBox() then
			input = Vector3.zero
		end
		local wish = input:Dot(right)
		local arrived = m.time > 0.42
		if input:Dot(normal) > 0.75 and arrived then
			away += dt
			if away > 0.12 then
				finish(normal * 6, true)
				return
			end
		else
			away = 0
		end
		local side = wish > 0.35 and 1 or wish < -0.35 and -1 or 0
		if side ~= 0 and arrived and (side == way or moving < 0.15) then
			way = side
			if math.abs(peek[1]) < 0.1 then
				sit = side
			end
		end
		local velocity, stopped = Vector3.zero, false
		local still = side == 0 or not arrived or side ~= way
		pace += ((still and 0 or math.min(math.abs(wish), 1)) - pace) * (1 - math.exp(-dt * 12))
		if arrived and (not still or pace > 0.03) then
			local go = right * way
			local by = (tall and COVER_SPEED or COVER_SPEED_LOW) * pace * dt
			local probe = V(spot.X, 0, spot.Z) + go * by
			local here, high = wallAt(probe, normal, y - 3, 1.5)
			local corner = wallAt(V(spot.X, 0, spot.Z) + go * 0.46, normal, y - 3, 1.5) -- from the spot, not the step, or the lean flickers
			local floor = floorUnder(probe, y - 1, 3.4)
			local blocked = cast(V(spot.X, y - 1.2, spot.Z), go * 1.35) or cast(V(spot.X, y + 0.3, spot.Z), go * 1.35)
			if blocked then
				stopped, held, pace = true, 0, 0
			elseif here and corner and floor and math.abs(floor.Position.Y + 3 - y) < 0.7 and usable(here.Instance) then
				local to = against(here)
				velocity = (to - spot) / math.max(dt, 0.001)
				spot, y, tall = to, y + (floor.Position.Y + 3 - y) * (1 - math.exp(-dt * 14)), high
				step += by
				held = 0
			else
				stopped, pace = true, 0
				held = (corner or still) and 0 or held + dt
			end
		else
			held = 0
		end
		atEdge = held > 0.07 and side or 0
		character:SetAttribute("CoverPeek", atEdge ~= 0 and atEdge or nil)
		moving += ((stopped and 0 or math.min(pace * 1.2, 1)) - moving) * (1 - math.exp(-dt * 14))
		local s = math.clamp(m.time / 0.36, 0, 1)
		local goal = V(spot.X, y, spot.Z)
		-- Carries the speed you came with into the wall instead of stopping dead
		local toward = goal - start
		local carry = toward.Magnitude > 0.05 and toward.Unit * math.clamp(rush:Dot(toward.Unit) * 0.36, 0, toward.Magnitude * 2.4) or Vector3.zero
		local at = start:Lerp(goal, smooth(s)) + carry * (s * (1 - s) * (1 - s))
		put(at, facing(normal) * CFrame.Angles(0, turn * (1 - smooth((m.time - 0.1) / 0.32)), 0), velocity)
		m.right = right
	end
	begin("Cover", m)
	return true
end

------------------------------------------------------------------------------------------------------------------------
local function leaveCover()
	character:SetAttribute("CoverPeek", nil)
	finish(move.dir * 2, true)
end
UserInputService.JumpRequest:Connect(function()
	if not character or not root then
		return
	end
	if move then
		if move.kind == "Cover" and move.time > 0.35 then
			leaveCover()
			readyAt = os.clock() + 0.35
		end
		return
	end
	if hum.FloorMaterial ~= Enum.Material.Air then
		if not tryMove(false) then
			catchUntil = os.clock() + 0.75 -- in the air, look out for a ledge
		end
	end
end)
coverAction.Pressed:Connect(function()
	if move and move.kind == "Cover" then
		leaveCover()
	else
		startCover()
	end
end)

local function update(dt)
	if move then
		if not allowed() then
			character:SetAttribute("CoverPeek", nil)
			finish(nil, false)
			return
		end
		if hum:GetState() ~= Enum.HumanoidStateType.Physics then
			hum:ChangeState(Enum.HumanoidStateType.Physics)
		end
		hold()
		tick_ = math.min(dt, 0.05)
		move.time += tick_
		move.step(math.min(dt, 0.05))
		if not move then
			character:SetAttribute("CoverPeek", nil)
		end
	elseif os.clock() < catchUntil and os.clock() > nextCatch and hum.FloorMaterial == Enum.Material.Air then
		nextCatch = os.clock() + 0.04
		tryMove(true)
	end
end
RunService.PreSimulation:Connect(function(dt)
	if root and root.Parent then
		update(dt)
		show(math.min(dt, 0.05))
	end
end)

-- Leaning round a corner takes the camera along, so you see what your head sees
RunService:BindToRenderStep("WallMovementLean", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local goal = move and move.kind == "Cover" and move.peek or 0
	lean, leanSpeed = TweenService:SmoothDamp(lean, goal, leanSpeed, 0.1, math.huge, dt)
	if math.abs(lean) < 0.003 then
		return
	end
	local camera = workspace.CurrentCamera
	local right = move and move.right
	if not right or camera.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local by = right * lean * Settings.CameraLean
	if by.Magnitude < 0.001 then
		return
	end
	local hit = workspace:Spherecast(camera.CFrame.Position, 0.3, by, ray)
	camera.CFrame += hit and by.Unit * math.max(hit.Distance - 0.1, 0) or by
end)

local function clear()
	move, fade, character, hum, root = nil, nil, nil, nil, nil
	table.clear(solid)
	table.clear(joints)
end
local function bind(c)
	clear()
	local h, r = c:WaitForChild("Humanoid", 10), c:WaitForChild("HumanoidRootPart", 10)
	if not h or not r then
		return
	end
	if h.RigType ~= Enum.HumanoidRigType.R6 then
		warn("[WallMovement] only works with R6 characters. Set the avatar type of your game to R6.")
		return
	end
	local torso = c:WaitForChild("Torso", 10)
	if not torso then
		return
	end
	for name, parent in { RootJoint = r, Neck = torso, ["Right Shoulder"] = torso, ["Left Shoulder"] = torso, ["Right Hip"] = torso, ["Left Hip"] = torso } do
		local motor = parent:WaitForChild(name, 10)
		if not motor then
			return
		end
		joints[name] = { motor = motor, turn = motor.C0.Rotation }
	end
	if player.Character == c then
		character, hum, root = c, h, r
	end
end
player.CharacterRemoving:Connect(clear)
player.CharacterAdded:Connect(bind)
if player.Character then
	task.spawn(bind, player.Character)
end
