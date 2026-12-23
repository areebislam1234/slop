--!strict
-- 9 extra interactive coding minigames alongside classic Bug Squash (10 total).
-- Purely visual/input: every tap routes back into server-authoritative build.Bugs via BugSquash.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BugGame = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BugGame"))
local Kit = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UIKit"))
local UITheme = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UITheme"))

-- Controller buttons for 1, 2 and 3 lanes. Lane 1 is the top (or left) one.
local LANE_BUTTONS = {
	{ Enum.KeyCode.ButtonA },
	{ Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonA },
	{ Enum.KeyCode.ButtonY, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonA },
}

export type ModeSpec = {
	Id: string,
	Title: string,
	Hint: string,
	SingleTap: boolean, -- true: tapping anywhere hits the active target; false: lane buttons matter
}

export type ModeHandle = {
	Update: (at: number, game: BugGame.Game, current: any, calm: boolean) -> (),
	OnHit: (hit: BugGame.Hit, index: number?, lane: number) -> (),
	Destroy: () -> (),
}

local MiniGameModes = { LaneButtons = LANE_BUTTONS }

MiniGameModes.List = {
	{ Id = "bug_squash", Title = "SQUASH THE BUGS", Hint = "HIT THEM IN THE RING!", SingleTap = false },
	{ Id = "whack_glitch", Title = "GLITCH POP", Hint = "POP THE GLITCH!", SingleTap = true },
	{ Id = "code_rain", Title = "CODE DROP", Hint = "CATCH THE CODE!", SingleTap = false },
	{ Id = "radar_pulse", Title = "PULSE RING", Hint = "HIT WHEN THE RINGS MEET!", SingleTap = true },
	{ Id = "server_meter", Title = "BOOST METER", Hint = "STOP IN GOLD!", SingleTap = true },
	{ Id = "rocket_fuel", Title = "TURBO LAUNCH", Hint = "HIT THE PEAK!", SingleTap = true },
	{ Id = "typing_zap", Title = "KEY ZAP", Hint = "SMASH THE KEY!", SingleTap = false },
	{ Id = "bubble_merge", Title = "BUBBLE MERGE", Hint = "SMASH AT CENTER!", SingleTap = true },
	{ Id = "wire_snap", Title = "CABLE SNAP", Hint = "PLUG IT IN!", SingleTap = true },
	{ Id = "compile_wave", Title = "WAVE SYNC", Hint = "CROSS THE LINE!", SingleTap = true },
} :: { ModeSpec }

local GLITCH_GLYPHS = { "⚡", "👾", "🐛", "🐞" }
local CODE_GLYPHS = { "{ }", "< >", "01", "★" }
local KEY_LABELS = { "A", "S", "D" }

local function corner(inst: Instance, scale: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(scale, 0)
	c.Parent = inst
end

local function stroke(inst: Instance, thick: number, color: Color3?): UIStroke
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Thickness = thick
	s.Color = color or UITheme.Edge
	s.Parent = inst
	return s
end

local function label(parent: Instance, text: string, size: UDim2, pos: UDim2, color: Color3?, maxT: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size = size
	l.Position = pos
	l.FontFace = UITheme.Font
	l.Text = text
	l.TextColor3 = color or UITheme.Text
	l.TextScaled = true
	l.Parent = parent
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = maxT or 48
	tc.Parent = l
	return l
end

local function box(parent: Instance, size: UDim2, pos: UDim2, grad: ColorSequence?, round: number?, edgeColor: Color3?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size = size
	f.Position = pos
	f.BorderSizePixel = 0
	f.BackgroundColor3 = if grad then Color3.new(1, 1, 1) else UITheme.Ink
	f.Parent = parent
	corner(f, round or 0.16)
	stroke(f, 2.5, edgeColor or UITheme.Edge)
	if grad then
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = grad
		g.Parent = f
	end
	return f
end

local function buttonOverlay(parent: Instance, size: UDim2, pos: UDim2, onDown: () -> ()): TextButton
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Size = size
	b.Position = pos
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AutoButtonColor = false
	b.ZIndex = 10
	b.Parent = parent
	b.MouseButton1Down:Connect(onDown)
	return b
end

-- Returns the earliest untapped bug still hittable (or approaching).
local function nextBug(game: BugGame.Game, at: number): (number?, BugGame.Bug?)
	local w = game.Level.Window
	for i, b in game.Bugs do
		if not game.Done[i] and b.At >= at - w then
			return i, b
		end
	end
	return nil, nil
end

local function progressTo(bug: BugGame.Bug, at: number): number
	-- 0 when appearing, 1 right at bug.At, >1 slightly past ring
	return 1 - (bug.At - at) / math.max(0.15, bug.Crawl)
end

local function buildMode(spec: ModeSpec, stage: Frame, tierName: string, level: BugGame.Level, onTap: (number) -> ()): ModeHandle
	stage:ClearAllChildren()
	local _, tierTag = UITheme.Tier(tierName)

	local function noopDestroy()
		stage:ClearAllChildren()
	end

	-- 2. WHACK-A-MOLE 3x2 CIRCUIT GRID
	if spec.Id == "whack_glitch" then
		local tiles: { { Frame: Frame, Stroke: UIStroke, Glyph: TextLabel, Halo: Frame } } = {}
		for i = 1, 6 do
			local col = (i - 1) % 3
			local row = math.floor((i - 1) / 3)
			local pos = UDim2.fromScale(0.18 + col * 0.32, 0.28 + row * 0.44)
			local f = box(stage, UDim2.fromScale(0.28, 0.38), pos, UITheme.Glass, 0.16, UITheme.Edge)
			local st = f:FindFirstChildOfClass("UIStroke") :: UIStroke
			local halo = box(f, UDim2.fromScale(0.92, 0.92), UDim2.fromScale(0.5, 0.5), nil, 0.18, UITheme.Neon)
			halo.BackgroundTransparency = 1
			halo.Visible = false
			local glyph = label(f, "", UDim2.fromScale(0.68, 0.68), UDim2.fromScale(0.5, 0.5), UITheme.Text, 58)
			buttonOverlay(f, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), function()
				onTap(1)
			end)
			tiles[i] = { Frame = f, Stroke = st, Glyph = glyph, Halo = halo }
		end
		return {
			Update = function(at, game, _cur, calm)
				local idx, b = nextBug(game, at)
				local activeSlot = if idx then ((idx * 5 + 2) % 6) + 1 else 0
				for i, t in tiles do
					if i == activeSlot and b then
						local p = progressTo(b, at)
						if p >= 0 then
							t.Glyph.Text = if b.Friend then "🤖" else GLITCH_GLYPHS[(idx :: number) % #GLITCH_GLYPHS + 1]
							t.Halo.Visible = true
							local s = math.clamp(1.25 - p * 0.45, 0.72, 1.25)
							t.Halo.Size = if calm then UDim2.fromScale(0.88, 0.88) else UDim2.fromScale(s, s)
							local near = math.abs(p - 1) <= 0.16
							t.Stroke.Color = if b.Friend then UITheme.Bad elseif near then UITheme.Gold else UITheme.Neon
							local hs = t.Halo:FindFirstChildOfClass("UIStroke")
							if hs then hs.Color = t.Stroke.Color end
						else
							t.Glyph.Text = ""; t.Halo.Visible = false; t.Stroke.Color = UITheme.Edge
						end
					else
						t.Glyph.Text = ""; t.Halo.Visible = false; t.Stroke.Color = UITheme.Edge
					end
				end
			end,
			OnHit = function(hit)
				local c = if hit == "Perfect" then UITheme.Gold elseif hit == "Good" then UITheme.Good else UITheme.Bad
				for _, t in tiles do
					if t.Halo.Visible then t.Stroke.Color = c end
				end
			end,
			Destroy = noopDestroy,
		}
	end

	-- 3. VERTICAL CODE DROP (3 SHAFTS)
	if spec.Id == "code_rain" then
		local numCols = math.max(1, level.Lanes)
		local colFrames: { Frame } = {}
		local catchStrokes: { UIStroke } = {}
		local orbs: { [number]: Frame } = {}
		for c = 1, numCols do
			local x = if numCols == 1 then 0.5 else 0.2 + (c - 1) * (0.6 / (numCols - 1))
			local w = if numCols == 1 then 0.42 else 0.26
			local shaft = box(stage, UDim2.fromScale(w, 0.94), UDim2.fromScale(x, 0.5), UITheme.Glass, 0.08, UITheme.Edge)
			shaft.ClipsDescendants = true
			local catchBar = box(shaft, UDim2.fromScale(0.90, 0.16), UDim2.fromScale(0.5, 0.84), UITheme.Button("Off"), 0.25, UITheme.Neon)
			catchStrokes[c] = catchBar:FindFirstChildOfClass("UIStroke") :: UIStroke
			if Kit.OnController() then
				local icon = Kit.ButtonIcon(catchBar, LANE_BUTTONS[numCols][c], 0)
				icon.Position, icon.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.95, 0.95)
			else
				label(catchBar, if numCols > 1 then tostring(c) else "HIT", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.5, 0.5), UITheme.Text, 28)
			end
			buttonOverlay(shaft, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), function()
				onTap(c)
			end)
			colFrames[c] = shaft
		end
		return {
			Update = function(at, game, cur, calm)
				for i, b in cur.Bugs do
					local p = progressTo(b, at)
					local orb = orbs[i]
					if game.Done[i] or p > 1.25 or p < 0 then
						if orb then orb:Destroy(); orbs[i] = nil end
						continue
					end
					if not orb then
						local parentCol = colFrames[math.clamp(b.Lane, 1, numCols)]
						orb = box(parentCol, UDim2.fromScale(0.52, 0.18), UDim2.fromScale(0.5, 0), if b.Friend then UITheme.Button("Stop") else tierTag, 0.35, if b.Friend then UITheme.Bad else UITheme.Gold)
						orb.ZIndex = 4
						label(orb, if b.Friend then "🤖" else CODE_GLYPHS[i % #CODE_GLYPHS + 1], UDim2.fromScale(0.84, 0.72), UDim2.fromScale(0.5, 0.5), UITheme.Text, 30).ZIndex = 5
						orbs[i] = orb
					end
					orb.Position = UDim2.fromScale(0.5, 0.08 + p * 0.76)
					if not calm then orb.Rotation = math.sin(at * 8 + i) * 6 end
				end
			end,
			OnHit = function(hit, _idx, lane)
				local st = catchStrokes[math.clamp(lane, 1, numCols)]
				if st then
					st.Color = if hit == "Perfect" then UITheme.Gold elseif hit == "Good" then UITheme.Good else UITheme.Bad
					task.delay(0.18, function() if st.Parent then st.Color = UITheme.Neon end end)
				end
			end,
			Destroy = function()
				orbs = {}
				noopDestroy()
			end,
		}
	end

	-- 4. PULSE RING (OSU-STYLE SHRINKING CIRCLE)
	if spec.Id == "radar_pulse" then
		local core = box(stage, UDim2.fromScale(0.18, 0.44), UDim2.fromScale(0.5, 0.5), tierTag, 1, UITheme.Gold)
		local ar = Instance.new("UIAspectRatioConstraint"); ar.AspectRatio = 1; ar.DominantAxis = Enum.DominantAxis.Height; ar.Parent = core
		local coreGlyph = label(core, "⚡", UDim2.fromScale(0.68, 0.68), UDim2.fromScale(0.5, 0.5), UITheme.Text, 50)
		local outer = Instance.new("Frame")
		outer.AnchorPoint = Vector2.new(0.5, 0.5)
		outer.BackgroundTransparency = 1
		outer.Size = UDim2.fromScale(2.0, 2.0)
		outer.Position = UDim2.fromScale(0.5, 0.5)
		outer.Parent = core
		corner(outer, 1)
		local outerStroke = stroke(outer, 5, UITheme.Neon)
		buttonOverlay(stage, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), function()
			onTap(1)
		end)
		return {
			Update = function(at, game)
				local idx, b = nextBug(game, at)
				if not idx or not b then core.Visible = false return end
				local p = progressTo(b, at)
				core.Visible = p >= 0
				if not core.Visible then return end
				local px = 0.22 + ((idx * 37) % 57) / 100
				local py = 0.28 + ((idx * 29) % 45) / 100
				core.Position = UDim2.fromScale(px, py)
				coreGlyph.Text = if b.Friend then "🤖" else "⚡"
				local ringScale = math.clamp(2.2 - p * 1.2, 0.85, 2.2)
				outer.Size = UDim2.fromScale(ringScale, ringScale)
				outerStroke.Color = if b.Friend then UITheme.Bad elseif math.abs(p - 1) <= 0.16 then UITheme.Gold else UITheme.Neon
			end,
			OnHit = function(hit)
				outerStroke.Color = if hit == "Perfect" then UITheme.Gold elseif hit == "Good" then UITheme.Good else UITheme.Bad
			end,
			Destroy = noopDestroy,
		}
	end

	-- 5. BOOST METER (OSCILLATING SWEET-SPOT BAR)
	if spec.Id == "server_meter" then
		local track = box(stage, UDim2.fromScale(0.86, 0.26), UDim2.fromScale(0.5, 0.52), UITheme.Glass, 0.35, UITheme.Edge)
		local zone = box(track, UDim2.fromScale(0.18, 0.90), UDim2.fromScale(0.5, 0.5), UITheme.Button("Reward"), 0.3, UITheme.Gold)
		local marker = box(track, UDim2.fromScale(0.055, 1.28), UDim2.fromScale(0.5, 0.5), UITheme.Button("Go"), 0.35, UITheme.Text)
		local topPrompt = label(stage, "STOP IN GOLD!", UDim2.fromScale(0.6, 0.18), UDim2.fromScale(0.5, 0.20), UITheme.Gold, 36)
		local botGlyph = label(stage, "⚡", UDim2.fromScale(0.2, 0.2), UDim2.fromScale(0.5, 0.80), UITheme.Text, 44)
		buttonOverlay(stage, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), function()
			onTap(1)
		end)
		return {
			Update = function(at, game)
				local idx, b = nextBug(game, at)
				if not idx or not b then marker.Visible = false return end
				local p = progressTo(b, at)
				marker.Visible = true
				local dir = if idx % 2 == 0 then -1 else 1
				local x = math.clamp(0.5 + (p - 1) * 0.48 * dir, 0.04, 0.96)
				marker.Position = UDim2.fromScale(x, 0.5)
				topPrompt.Text = if b.Friend then "🤖 A FRIEND! WAIT!" else "STOP IN GOLD!"
				topPrompt.TextColor3 = if b.Friend then UITheme.Bad else UITheme.Gold
				botGlyph.Text = if b.Friend then "🤖" else "⚡"
				zone.Visible = not b.Friend
			end,
			OnHit = function(hit)
				local g = track:FindFirstChildOfClass("UIStroke") :: UIStroke
				g.Color = if hit == "Perfect" then UITheme.Gold elseif hit == "Good" then UITheme.Good else UITheme.Bad
				task.delay(0.18, function() if g.Parent then g.Color = UITheme.Edge end end)
			end,
			Destroy = noopDestroy,
		}
	end

	-- 6. TURBO LAUNCH (CHARGING ROCKET BAR)
	if spec.Id == "rocket_fuel" then
		local rocket = label(stage, "🚀", UDim2.fromScale(0.22, 0.36), UDim2.fromScale(0.5, 0.30), UITheme.Text, 76)
		local bar = box(stage, UDim2.fromScale(0.76, 0.22), UDim2.fromScale(0.5, 0.68), nil, 0.35, UITheme.Edge)
		local fill = box(bar, UDim2.fromScale(0, 1), UDim2.fromScale(0, 0.5), UITheme.Header("Working"), 0.35, UITheme.Neon)
		fill.AnchorPoint = Vector2.new(0, 0.5)
		local goalLine = Instance.new("Frame")
		goalLine.AnchorPoint = Vector2.new(0.5, 0.5)
		goalLine.Size = UDim2.new(0, 6, 1.32, 0)
		goalLine.Position = UDim2.fromScale(0.84, 0.5)
		goalLine.BackgroundColor3 = UITheme.Gold
		goalLine.BorderSizePixel = 0
		goalLine.ZIndex = 6
		goalLine.Parent = bar
		corner(goalLine, 0.5)
		buttonOverlay(stage, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), function()
			onTap(1)
		end)
		return {
			Update = function(at, game, _c, calm)
				local _, b = nextBug(game, at)
				if not b then fill.Size = UDim2.fromScale(0, 1) return end
				local p = progressTo(b, at)
				fill.Size = UDim2.fromScale(math.clamp(p * 0.84, 0, 1), 1)
				rocket.Text = if b.Friend then "🤖" else "🚀"
				if not calm then
					rocket.Position = UDim2.fromScale(0.5, 0.30 - math.clamp(p, 0, 1.1) * 0.08 + math.sin(at * 18) * 0.01)
				end
			end,
			OnHit = function(hit)
				goalLine.BackgroundColor3 = if hit == "Perfect" then UITheme.Good elseif hit == "Good" then UITheme.Neon else UITheme.Bad
				task.delay(0.18, function() if goalLine.Parent then goalLine.BackgroundColor3 = UITheme.Gold end end)
			end,
			Destroy = noopDestroy,
		}
	end

	-- 7. KEY ZAP (3 ARCADE KEYCAPS)
	if spec.Id == "typing_zap" then
		local numKeys = math.max(1, level.Lanes)
		local keys: { { Frame: Frame, Stroke: UIStroke, Beam: Frame, Glyph: TextLabel } } = {}
		for k = 1, numKeys do
			local x = if numKeys == 1 then 0.5 else 0.2 + (k - 1) * (0.6 / (numKeys - 1))
			local col = box(stage, UDim2.fromScale(0.24, 0.38), UDim2.fromScale(x, 0.72), UITheme.Button("Off"), 0.2, UITheme.Edge)
			local st = col:FindFirstChildOfClass("UIStroke") :: UIStroke
			if Kit.OnController() then
				local icon = Kit.ButtonIcon(col, LANE_BUTTONS[numKeys][k], 0)
				icon.Position, icon.Size = UDim2.fromScale(0.5, 0.26), UDim2.fromScale(0.6, 0.46)
			else
				label(col, KEY_LABELS[k] or tostring(k), UDim2.fromScale(0.45, 0.45), UDim2.fromScale(0.5, 0.28), UITheme.Muted, 24)
			end
			local glyph = label(col, "", UDim2.fromScale(0.56, 0.48), UDim2.fromScale(0.5, 0.66), UITheme.Gold, 36)
			local beam = box(stage, UDim2.fromScale(0.14, 0.10), UDim2.fromScale(x, 0.12), tierTag, 0.4, UITheme.Neon)
			beam.Visible = false
			buttonOverlay(col, UDim2.fromScale(1, 1.4), UDim2.fromScale(0.5, 0.2), function()
				onTap(k)
			end)
			keys[k] = { Frame = col, Stroke = st, Beam = beam, Glyph = glyph }
		end
		return {
			Update = function(at, game)
				local _, b = nextBug(game, at)
				for k, ui in keys do
					if b and math.clamp(b.Lane, 1, numKeys) == k then
						local p = progressTo(b, at)
						ui.Beam.Visible = p >= 0
						ui.Beam.Position = UDim2.fromScale(ui.Frame.Position.X.Scale, 0.10 + math.clamp(p, 0, 1.1) * 0.46)
						ui.Glyph.Text = if b.Friend then "🤖" else "⚡"
						ui.Stroke.Color = if b.Friend then UITheme.Bad elseif math.abs(p - 1) <= 0.16 then UITheme.Gold else UITheme.Neon
					else
						ui.Beam.Visible = false
						ui.Glyph.Text = ""
						ui.Stroke.Color = UITheme.Edge
					end
				end
			end,
			OnHit = function(hit, _idx, lane)
				local ui = keys[math.clamp(lane, 1, numKeys)]
				if ui then
					ui.Stroke.Color = if hit == "Perfect" then UITheme.Gold elseif hit == "Good" then UITheme.Good else UITheme.Bad
				end
			end,
			Destroy = noopDestroy,
		}
	end

	-- 8. BUBBLE MERGE (TWIN COLLIDING ORBS)
	if spec.Id == "bubble_merge" then
		local center = box(stage, UDim2.fromScale(0.18, 0.42), UDim2.fromScale(0.5, 0.5), nil, 1, UITheme.Gold)
		local car = Instance.new("UIAspectRatioConstraint"); car.AspectRatio = 1; car.DominantAxis = Enum.DominantAxis.Height; car.Parent = center
		local centerIcon = label(center, "✦", UDim2.fromScale(0.6, 0.6), UDim2.fromScale(0.5, 0.5), UITheme.Gold, 44)
		local leftOrb = box(stage, UDim2.fromScale(0.13, 0.30), UDim2.fromScale(0.12, 0.5), UITheme.Header("Choose"), 1, UITheme.Neon)
		local lar = Instance.new("UIAspectRatioConstraint"); lar.AspectRatio = 1; lar.DominantAxis = Enum.DominantAxis.Height; lar.Parent = leftOrb
		label(leftOrb, "{", UDim2.fromScale(0.6, 0.6), UDim2.fromScale(0.5, 0.5), UITheme.Text, 36)
		local rightOrb = box(stage, UDim2.fromScale(0.13, 0.30), UDim2.fromScale(0.88, 0.5), UITheme.Header("Working"), 1, UITheme.Gold)
		local rar = Instance.new("UIAspectRatioConstraint"); rar.AspectRatio = 1; rar.DominantAxis = Enum.DominantAxis.Height; rar.Parent = rightOrb
		label(rightOrb, "}", UDim2.fromScale(0.6, 0.6), UDim2.fromScale(0.5, 0.5), UITheme.Text, 36)
		buttonOverlay(stage, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), function()
			onTap(1)
		end)
		return {
			Update = function(at, game)
				local _, b = nextBug(game, at)
				if not b then leftOrb.Visible = false; rightOrb.Visible = false return end
				local p = progressTo(b, at)
				leftOrb.Visible = true; rightOrb.Visible = true
				local dist = (1 - p) * 0.40
				leftOrb.Position = UDim2.fromScale(math.clamp(0.5 - dist, 0.08, 0.62), 0.5)
				rightOrb.Position = UDim2.fromScale(math.clamp(0.5 + dist, 0.38, 0.92), 0.5)
				centerIcon.Text = if b.Friend then "🤖" elseif math.abs(p - 1) <= 0.16 then "💥" else "✦"
				local cs = center:FindFirstChildOfClass("UIStroke")
				if cs then cs.Color = if b.Friend then UITheme.Bad else UITheme.Gold end
			end,
			OnHit = function(hit)
				centerIcon.Text = if hit == "Perfect" then "💥" elseif hit == "Good" then "✨" else "✕"
			end,
			Destroy = noopDestroy,
		}
	end

	-- 9. CABLE SNAP (SWINGING PENDULUM PLUG)
	if spec.Id == "wire_snap" then
		local socket = box(stage, UDim2.fromScale(0.18, 0.28), UDim2.fromScale(0.5, 0.78), UITheme.Button("Off"), 0.24, UITheme.Gold)
		label(socket, "⚡", UDim2.fromScale(0.65, 0.65), UDim2.fromScale(0.5, 0.5), UITheme.Gold, 44)
		local anchorDot = box(stage, UDim2.fromOffset(18, 18), UDim2.fromScale(0.5, 0.08), UITheme.Header("Choose"), 1, UITheme.Neon)
		local plug = box(stage, UDim2.fromOffset(82, 58), UDim2.fromScale(0.5, 0.68), tierTag, 0.28, UITheme.Gold)
		plug.ZIndex = 4
		local plugIcon = label(plug, "🔌", UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5), UITheme.Text, 38)
		plugIcon.ZIndex = 5
		local cordDots: { Frame } = {}
		for d = 1, 5 do
			local dot = box(stage, UDim2.fromOffset(10, 10), UDim2.fromScale(0.5, 0.1 + d * 0.1), UITheme.Header("Choose"), 1, UITheme.Neon)
			dot.ZIndex = 2
			cordDots[d] = dot
		end
		buttonOverlay(stage, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), function()
			onTap(1)
		end)
		return {
			Update = function(at, game)
				local idx, b = nextBug(game, at)
				if not idx or not b then return end
				local p = progressTo(b, at)
				local dir = if idx % 2 == 0 then -1 else 1
				local deg = math.clamp((1 - p) * 58 * dir, -62, 62)
				local rad = math.rad(deg)
				local px = 0.5 + math.sin(rad) * 0.34
				local py = 0.08 + math.cos(rad) * 0.62
				plug.Position = UDim2.fromScale(px, py)
				plug.Rotation = -deg * 0.65
				for d, dot in cordDots do
					local t = d / 6
					dot.Position = UDim2.fromScale(0.5 + (px - 0.5) * t, 0.08 + (py - 0.08) * t)
				end
				plugIcon.Text = if b.Friend then "🤖" else "🔌"
				local ss = socket:FindFirstChildOfClass("UIStroke")
				if ss then ss.Color = if b.Friend then UITheme.Bad elseif math.abs(p - 1) <= 0.16 then UITheme.Good else UITheme.Gold end
			end,
			OnHit = function(hit)
				local c = if hit == "Perfect" then UITheme.Gold elseif hit == "Good" then UITheme.Good else UITheme.Bad
				local as = anchorDot:FindFirstChildOfClass("UIStroke")
				if as then as.Color = c end
				task.delay(0.18, function() if as and as.Parent then as.Color = UITheme.Neon end end)
			end,
			Destroy = noopDestroy,
		}
	end

	-- 10. WAVE SYNC (EQUALIZER + SINE WAVE DOT)
	local eqBars: { Frame } = {}
	for i = 1, 7 do
		local bar = box(stage, UDim2.fromScale(0.08, 0.35), UDim2.fromScale(0.14 + (i - 1) * 0.12, 0.5), UITheme.Glass, 0.15, UITheme.Edge)
		bar.BackgroundTransparency = 0.25
		eqBars[i] = bar
	end
	local gate = Instance.new("Frame")
	gate.AnchorPoint = Vector2.new(0.5, 0.5)
	gate.Size = UDim2.new(0, 8, 0.90, 0)
	gate.Position = UDim2.fromScale(0.24, 0.5)
	gate.BackgroundColor3 = UITheme.Gold
	gate.BorderSizePixel = 0
	gate.ZIndex = 5
	gate.Parent = stage
	corner(gate, 0.5)
	local dot = box(stage, UDim2.fromScale(0.14, 0.32), UDim2.fromScale(0.9, 0.5), tierTag, 1, UITheme.Neon)
	local dar = Instance.new("UIAspectRatioConstraint"); dar.AspectRatio = 1; dar.DominantAxis = Enum.DominantAxis.Height; dar.Parent = dot
	dot.ZIndex = 6
	local dotIcon = label(dot, "♪", UDim2.fromScale(0.7, 0.7), UDim2.fromScale(0.5, 0.5), UITheme.Text, 40)
	dotIcon.ZIndex = 7
	buttonOverlay(stage, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5), function()
		onTap(1)
	end)
	return {
		Update = function(at, game, _c, calm)
			if not calm then
				for i, b in eqBars do
					b.Size = UDim2.fromScale(0.08, 0.22 + math.abs(math.sin(at * 5 + i * 0.9)) * 0.52)
				end
			end
			local _, b = nextBug(game, at)
			if not b then dot.Visible = false return end
			local p = progressTo(b, at)
			dot.Visible = p >= 0
			local x = 0.24 + (1 - p) * 0.72
			local y = if calm then 0.5 else 0.5 + math.sin((1 - p) * math.pi * 2) * 0.24
			dot.Position = UDim2.fromScale(math.clamp(x, 0.08, 0.96), y)
			dotIcon.Text = if b.Friend then "🤖" else "♪"
			gate.BackgroundColor3 = if b.Friend then UITheme.Bad elseif math.abs(p - 1) <= 0.16 then UITheme.Good else UITheme.Gold
		end,
		OnHit = function(hit)
			local ds = dot:FindFirstChildOfClass("UIStroke")
			if ds then ds.Color = if hit == "Perfect" then UITheme.Gold elseif hit == "Good" then UITheme.Good else UITheme.Bad end
		end,
		Destroy = noopDestroy,
	}
end

MiniGameModes.Build = buildMode
return MiniGameModes