--!strict
-- 刀「白障」の障子と影の手。斬った所に障子が浮かんで手の影が映り、溜め斬りで、手が紙を突き破って伸びる
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, img = require(Shared.Config), require(Shared.Assets).img :: any
local M = C.M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Waza = require(script.Parent:WaitForChild("Waza")) :: any
local Shoji = {}
local HOT, CORE, DARK = Color3.fromRGB(255, 184, 96), Color3.fromRGB(255, 240, 212), Color3.fromRGB(12, 8, 8)
local TAU = math.pi * 2
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function flat(v: Vector3): Vector3 v = Vector3.new(v.X, 0, v.Z); return v.Magnitude > 0.05 and v.Unit or Vector3.new(0, 0, -1) end
local function out(a: number): Vector3 return Vector3.new(math.cos(a), 0, math.sin(a)) end
local function pic(name: string): string return "rbxassetid://" .. tostring(img[name] or 0) end
-- 障子一枚。cut: 上下二つに分けておく（斬り開く時のため）
-- set(真ん中, 見え方 0〜1, 灯り 0〜1, 斬り口の開き(stud))。hand(): 手の影が一つ映る
local function pane(w: number, h: number, lamp: boolean?, cut: boolean?): any
	local s: any = { l = {}, hands = {}, at = Vector3.zero, see = 0, lit = 1 }
	for _, v in cut and { { 0, 0.54 }, { 0.54, 1 } } or { { 0, 1 } } do
		local o = Fx.spot(Vector3.new(0, -500, 0))
		o.Size = Vector3.new(w, h * (v[2] - v[1]), 0.05)
		local q: any = { o = o, v = v, g = {} }
		for _, f in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g, i = Instance.new("SurfaceGui"), Instance.new("ImageLabel")
			g.Face, g.LightInfluence, g.Brightness, g.CanvasSize, g.ClipsDescendants, g.Adornee = f, 0, 1.6, Vector2.new(512, 1024 * (v[2] - v[1])), true, o
			i.BackgroundTransparency, i.Size, i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageTransparency = 1, UDim2.fromScale(1, 1), pic("fx_shoji"), Vector2.new(0, 1024 * v[1]), Vector2.new(512, 1024 * (v[2] - v[1])), 1
			i.Parent, g.Parent = g, o
			table.insert(q.g, { g = g, i = i, w = f == Enum.NormalId.Front and 1 or -1 })
		end
		table.insert(s.l, q)
	end
	if lamp then local l = Instance.new("PointLight"); l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = HOT, 16, 0, false, s.l[1].o; s.lamp = l end
	function s.set(cf: CFrame, see: number, lit: number, gap: number?)
		s.at, s.cf, s.see, s.lit = cf.Position, cf, see, lit
		local c = Color3.new(0.10 + 0.90 * lit, 0.10 + 0.90 * lit, 0.13 + 0.87 * lit)
		for k, q in s.l do
			local y = h * (0.5 - (q.v[1] + q.v[2]) / 2)
			local z = (gap or 0) * (k == 1 and 1 or -1)
			q.o.CFrame = cf * CFrame.new(z * 0.9, y + z * 0.35, z * 0.25) * CFrame.Angles(0, 0, z * -0.05)
			for _, e in q.g do e.i.ImageTransparency, e.i.ImageColor3 = 1 - see, c end
		end
		for _, a in s.hands do a.k = math.min(1, a.k + 0.12); for _, i in a.list do i.ImageTransparency = 1 - 0.90 * a.k * see * math.clamp(lit * 1.4, 0, 1) end end
		if s.lamp then s.lamp.Brightness = 1.5 * see * lit end
	end
	function s.hand(x: number, y: number, size: number, turn: number) -- x, y: 0〜1
		local n, a = math.random(0, 3), { k = 0, list = {} }
		for _, q in s.l do for _, e in q.g do
			local i = Instance.new("ImageLabel")
			i.BackgroundTransparency, i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageTransparency, i.ZIndex = 1, pic("fx_te"), Vector2.new(n % 2 * 512, n // 2 * 512), Vector2.new(512, 512), 1, 2
			i.AnchorPoint, i.Rotation, i.Size = Vector2.new(0.5, 0.5), turn * e.w, UDim2.fromOffset(size, size)
			i.Position = UDim2.fromOffset(512 * (e.w > 0 and x or 1 - x), 1024 * (y - q.v[1]))
			i.Parent = e.g
			table.insert(a.list, i)
		end end
		table.insert(s.hands, a)
	end
	function s.drop() for _, q in s.l do q.o:Destroy() end end
	return s
end
-- 紙が破れて散る
local function rip(p: Vector3, d: Vector3, k: number)
	Fx.papers(p, math.ceil(5 * k)); Fx.motes("paper", p, d, k); Fx.card(p, "glint", 3.4 * k, math.random(0, 360), CORE, 0.18, 1.4, 2.4)
end
-- 影の手が一本、a から b へ伸びて、つかむ。hit: 届くまでの秒
local function reach(a: Vector3, b: Vector3, size: number, wait: number, hit: number, keep: number)
	task.spawn(function()
		if wait > 0 then task.wait(wait) end
		local h, g, i = Fx.spot(a), Instance.new("BillboardGui"), Instance.new("ImageLabel")
		g.Size, g.LightInfluence, g.MaxDistance = UDim2.fromScale(size, size), 0, 400
		local n = math.random(0, 3)
		i.BackgroundTransparency, i.Size, i.Image, i.ImageRectOffset, i.ImageRectSize = 1, UDim2.fromScale(1, 1), pic("fx_te"), Vector2.new(n % 2 * 512, n // 2 * 512), Vector2.new(512, 512)
		i.Parent, g.Parent = g, h
		local root, tip = Instance.new("Attachment"), Instance.new("Attachment")
		root.Parent, tip.Parent = h, h
		local arm = Instance.new("Beam")
		arm.Attachment0, arm.Attachment1, arm.FaceCamera, arm.Segments, arm.Width0, arm.Width1 = root, tip, true, 12, size * 0.34, size * 0.17
		arm.Color, arm.LightInfluence, arm.LightEmission, arm.Transparency, arm.Parent = ColorSequence.new(DARK), 0, 0, NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(1, 0.08) }), h
		local d = b - a
		local bow = (Vector3.new(-d.Z, 0, d.X).Magnitude > 0.1 and Vector3.new(-d.Z, 0, d.X).Unit or Vector3.xAxis) * (n % 2 == 0 and 1 or -1) + Vector3.new(0, 0.7, 0)
		local t = 0
		while t < hit + keep and h.Parent do
			t += math.min(0.05, task.wait())
			local u = t < hit and (t / hit) ^ 1.7 or 1 - ease((t - hit - keep * 0.35) / (keep * 0.65)) * 0.55 -- つかんで、引き戻る
			local p = a:Lerp(b, u) + bow * math.sin(math.min(1, u) * math.pi) * 0.9
			local q = a:Lerp(b, u - 0.06) + bow * math.sin(math.clamp(u - 0.06, 0, 1) * math.pi) * 0.9
			local c = workspace.CurrentCamera.CFrame
			local v = p - q
			h.Position = p
			root.Position, tip.Position = a - p, -v.Unit * size * 0.24
			i.Rotation = math.deg(math.atan2(v:Dot(c.RightVector), v:Dot(c.UpVector)))
			i.ImageTransparency = t < hit and 0.04 or ease((t - hit) / keep)
			if t > hit then arm.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, math.max(0.08, ease((t - hit) / keep))) }) end
		end
		h:Destroy()
	end)
end
---------------------------------------------------------------- 斬った跡
function Shoji.mark(p: Vector3, sec: number): any
	local w = (0.62 + math.random() * 0.16) * M
	local s = pane(w, w * 2)
	local a = math.random() * TAU
	local cf = CFrame.lookAt(p, p + out(a)) * CFrame.Angles(0, 0, math.rad(math.random(-13, 13)))
	local o: any = { at = p, on = true, pane = s }
	local t = 0
	s.hand(0.38 + math.random() * 0.24, 0.40 + math.random() * 0.16, 430, math.random(-24, 24))
	Fx.card(p, "glint", 2.6, math.random(0, 360), CORE, 0.18, 1.3, 2)
	task.spawn(function()
		while t < sec and o.on do
			t += math.min(0.05, task.wait())
			if not o.on then return end
			local k = ease(t / 0.12)
			s.set(cf * CFrame.new(0, math.sin(t * 1.6 + a) * 0.10, 0), 0.70 * k * (1 - ease((t - sec + 0.5) / 0.5)), 0.72 + 0.28 * math.noise(t * 5, a))
		end
		if o.on then o.on = false; s.drop() end
	end)
	function o.stop() if o.on then o.on = false; s.drop() end end
	return o
end
-- 溜め斬り：映った手の数だけ、手が障子を破って相手へ伸びる（届くのは 0.24 秒後）
function Shoji.grab(from: Vector3, to: Vector3, marks: { any }, mine: boolean)
	local n = #marks
	local d = flat(to - from)
	for i, m in marks do
		local a = m.at
		m.stop()
		local v = to - a
		if v.Magnitude < 1.6 * M then -- 近すぎる障子の手は、いちど外へ回り込んで伸びる
			a = to + (out(i * 2.4) + Vector3.new(0, 0.15 + i % 3 * 0.2, 0)).Unit * (2.0 + i % 3 * 0.35) * M
			local q, eye = a - to, workspace.CurrentCamera.CFrame.Position - to
			if q.X * eye.X + q.Z * eye.Z > 0 then a = to + Vector3.new(-q.X, q.Y, -q.Z) end -- 視点の側には立てない
			v = to - a
			local s, t = pane(0.8 * M, 1.6 * M), 0
			task.spawn(function() while t < 0.42 do t += math.min(0.05, task.wait()); s.set(CFrame.lookAt(a, Vector3.new(to.X, a.Y, to.Z)), ease(t / 0.05) * (1 - ease((t - 0.2) / 0.2)), 1) end; s.drop() end)
		end
		rip(a, v.Unit, 0.8)
		reach(a, to + Vector3.new(math.random(-9, 9), math.random(-9, 11), math.random(-9, 9)) / 10, (0.95 + n * 0.03) * M, i * 0.008, 0.24 - i * 0.008, 0.34)
	end
	Fx.sound("shoji_yaburu", from, 1, 1); Fx.sound("te_nobiru", to, 0.8, 1)
	task.delay(0.24, function()
		local k = 0.65 + n * 0.09
		Fx.card(to, "burst", 6 + n * 0.8, math.random(0, 360), HOT, 0.28, 1.8, 3, true); Fx.card(to, "splat", 5 + n * 0.5, math.random(0, 360), DARK, 0.45, 1.6, 1); Fx.impact(to, d, k, HOT)
		Fx.motes("paper", to, d, 1 + n * 0.2); Fx.hoop(to, 1.2, 7 + n, 0.4, 0.6 * k, CORE)
		Fx.sound("te_tsukamu", to, 1, 1.05 - n * 0.02); Fx.sound("cut_heavy", to, 0.8, 1)
		if mine then Fx.hit(math.min(1.6, 0.7 + n * 0.1)) end
	end)
end
---------------------------------------------------------------- 無双：影障子。左右に三枚ずつ、障子が立ち並び、太刀に合わせて影の手が打つ
local live: { [any]: any } = {}
local N = 6 -- 真ん中は空けておく。背中ごしの視点をふさがない
function Shoji.follow(key: any, on: boolean, cf: CFrame, dt: number)
	local a = live[key]
	if not a then
		if not on then return end
		a = { t = 0, a = 0, list = {} }
		for i = 1, N do
			local s = pane(1.05 * M, 2.1 * M, i % 2 == 1)
			for j = 1, 2 do s.hand(0.28 + j * 0.18 + math.random() * 0.08, 0.26 + j * 0.2 + math.random() * 0.1, 360, math.random(-26, 26)) end
			a.list[i] = { s = s }
		end
		live[key] = a
		Fx.sound("shoji_shimaru", cf.Position, 0.8, 1.1)
	end
	a.t += dt
	if a.hide then a.hide -= dt; if a.hide <= 0 then a.hide = nil end end
	a.a = math.clamp(a.a + (on and not a.hide and dt / 0.4 or -dt / 0.4), 0, 1)
	if not on and a.a <= 0 then Shoji.drop(key) return end
	a.cf = a.cf and a.cf:Lerp(cf, 1 - math.exp(-dt * 7)) or cf -- 少し遅れて付いてくる
	local eye, body = workspace.CurrentCamera.CFrame.Position, cf.Position + Vector3.new(0, 1.0 * M, 0)
	local way = body - eye
	for i, q in a.list do
		local side, j = i % 2 * 2 - 1, (i - 1) // 2 -- 左右へ交互に、背から前へ並ぶ
		local b = side * (0.35 + j * 0.42)
		q.kick = math.max(0, (q.kick or 0) - dt * 3.4)
		local home = a.cf * CFrame.new(side * (1.75 + j * 0.80) * M, 1.15 * M + math.sin(a.t * 1.3 + i) * 0.12, (0.75 - j * 0.62) * M) * CFrame.Angles(0, b, 0)
		local u = (home.Position - eye):Dot(way) / math.max(1, way:Dot(way)) -- 視点と本人の間に入った障子は、透かす
		local cover = u > 0.05 and u < 1.05 and (home.Position - eye - way * u).Magnitude / u < 3.4 * M
		q.thin = (q.thin or 0) + ((cover and 1 or 0) - (q.thin or 0)) * math.min(1, dt * 8)
		q.s.set(home * CFrame.new((1 - ease(a.a)) * side * (1 + j) * 1.4, 0, -q.kick * 0.5), 0.90 * ease(a.a) * (1 - 0.88 * q.thin), 0.62 + 0.30 * q.kick + 0.14 * math.noise(a.t * 4, i * 7))
	end
end
function Shoji.strike(key: any, step: number, last: boolean)
	local a = live[key]
	if not a or a.hide or not a.cf then return end
	local hit = (a.cf * CFrame.new(0, 0.95 * M, -2.4 * M)).Position
	for i, q in a.list do
		if last or i % 3 == step % 3 then
			q.kick = 1
			rip(q.s.at, a.cf.LookVector, 0.5)
			reach(q.s.at, hit + a.cf.RightVector * (i - 3.5) * (last and 0.24 or 0.1) * M + Vector3.new(0, (i * 37 % 10 - 5) * 0.09, 0), (last and 1.45 or 1.15) * M, last and i * 0.012 or 0, 0.36, 0.34)
		end
	end
	Fx.sound("te_nobiru", hit, last and 0.8 or 0.45, last and 0.85 or 1.1)
	task.delay(0.38, function()
		if live[key] ~= a then return end
		Fx.motes("paper", hit, a.cf.LookVector, last and 1.4 or 0.6); Fx.card(hit, "splat", last and 7 or 4, math.random(0, 360), DARK, 0.35, 1.6, 1); Fx.card(hit, "burst", last and 7 or 4, math.random(0, 360), HOT, 0.2, 1.6, 2.4, true)
		Fx.sound("te_tsukamu", hit, last and 0.8 or 0.5)
	end)
end
function Shoji.hide(key: any, sec: number) if live[key] then live[key].hide = sec end end
function Shoji.drop(key: any)
	local a = live[key]
	if not a then return end
	for _, q in a.list do q.s.drop() end
	live[key] = nil
end
---------------------------------------------------------------- 着せ替え「裏衣」：背に浮かぶ六枚。斬ると灯りが強まり、時おり影の手が伸びる。見た目だけで、当たらない
-- 横, 高さ, 奥行き(m), 幅(m), 向き, 傾き(度)。設定画の並び（左右で同じ）
local BACK = { { 0.62, 1.52, 0.30, 0.46, 20, 2 }, { 0.36, 1.62, 0.62, 0.40, 8, -3 }, { 0.86, 1.20, 0.48, 0.46, 30, 9 } }
function Shoji.wear(): any
	local o: any = { list = {}, t = math.random() * 9, face = 1, see = 0, wait = 0, n = 0 }
	for side = -1, 1, 2 do for j, b in BACK do
		local s = pane(b[4] * M, b[4] * 2 * M)
		for k = 1, j == 2 and 1 or 2 do s.hand(0.26 + k * 0.17 + math.random() * 0.12, 0.22 + k * 0.22 + math.random() * 0.12, 330, math.random(-24, 24)) end
		table.insert(o.list, { s = s, b = b, side = side, kick = 0, v = math.random() * 9 })
	end end
	function o.step(dt: number, root: CFrame, show: number, far: number, cut: boolean, jump: boolean)
		o.t += dt
		o.cf = (jump or not o.cf) and root or o.cf:Lerp(root, 1 - math.exp(-dt * 9)) -- 少し遅れて付いてくる
		local cf: CFrame = o.cf
		for _, a in live do if a.cf and (a.cf.Position - root.Position).Magnitude < 1.5 * M then show = 0 end end -- 無双の障子が立つ間は、しまう
		if far > 130 then show = 0 end
		local cam = workspace.CurrentCamera.CFrame.Position - root.Position
		local f = math.clamp(0.5 + flat(cam):Dot(flat(root.LookVector)) * 1.6, 0, 1) -- 1: 前から見ている、0: 背中ごし
		o.face += (f - o.face) * (1 - math.exp(-dt * 6))
		o.see += (show - o.see) * (1 - math.exp(-dt * 6))
		o.wait -= dt
		if cut and o.wait <= 0 and o.see > 0.5 then
			o.wait = 0.55; o.n += 1
			local q = o.list[o.n * 5 % 6 + 1]
			for _, e in o.list do e.kick = math.max(e.kick, 0.55) end
			q.kick = 1
			if far < 70 then
				rip(q.s.at, root.LookVector, 0.35)
				reach(q.s.at, (root * CFrame.new(q.side * 0.35 * M, 0.55 * M, -1.35 * M)).Position, 0.44 * M, 0, 0.2, 0.3)
			end
		end
		local wide = 1 + 0.75 * (1 - o.face) -- 背中ごしの時は左右へ開いて、前をふさがない
		local base = 0.42 + 0.48 * o.face
		for i, q in o.list do
			local b = q.b
			q.kick = math.max(0, q.kick - dt * 2.4)
			local y = b[2] + 0.035 * math.sin(o.t * 1.2 + q.v)
			q.s.set(cf * CFrame.new(q.side * b[1] * wide * M, y * M, (b[3] - q.kick * 0.10) * M) * CFrame.Angles(0, math.rad(b[5]) * -q.side, math.rad(b[6] + 1.5 * math.sin(o.t * 0.8 + q.v)) * -q.side),
				o.see * math.min(0.95, base + 0.35 * q.kick), 0.60 + 0.32 * q.kick + 0.12 * math.noise(o.t * 3, i * 7))
		end
	end
	function o.hide(on: boolean) o.cf = nil; for _, q in o.list do for _, l in q.s.l do l.o.Parent = not on and workspace or nil end end end
	function o.drop() for _, q in o.list do q.s.drop() end end
	return o
end
---------------------------------------------------------------- 奥義「開かずの間」：四方の障子が滑ってきて閉まり、斬るたびに手の影が増え、灯りが落ち、灯った時には斬れている
function Shoji.room(mid: Vector3): any
	local o: any = { alive = true, t = 0 }
	local low = Waza.ground(mid)
	local list: { any } = {}
	local W, H, R = 2.05 * M, 4.1 * M, 3.1 * M
	for side = 0, 3 do for j = 0, 2 do
		local b = side * math.pi / 2 + math.pi / 4
		local d, r = out(b), out(b + math.pi / 2)
		table.insert(list, { s = pane(W, H, j == 1, true), d = d, r = r, x = (j - 1) * W, wait = side * 0.05 + j * 0.03, far = (j - 1 == 0 and 1 or j - 1) * (side % 2 * 2 - 1), v = math.random() })
	end end
	Fx.sound("shoji_shimaru", low, 1, 0.9)
	function o.stop() if o.alive then o.alive = false; for _, q in list do q.s.drop() end end end
	function o.hand(n: number) -- 斬るたび、手の影が映る。だんだん増える
		for k = 1, 1 + n do
			local q = list[(n * 5 + k * 7) % #list + 1]
			if #q.s.hands < 6 then q.s.hand(0.20 + math.random() * 0.6, 0.22 + math.random() * 0.56, 250 + math.random(0, 130), math.random(-35, 35)) end
		end
		Fx.sound("te_tataku", low, 0.45 + n * 0.05, 1.1 - n * 0.03)
	end
	function o.rise(_low: Vector3, yaw: number, left: number) o.fall = { at = o.t, left = left, yaw = yaw } end
	task.spawn(function()
		local open = false
		while o.alive and o.t < 9 do
			local dt = math.min(0.05, task.wait())
			if not o.alive then return end
			o.t += dt
			local lit, gap, gone = 0.86 + 0.14 * math.noise(o.t * 6, 3), 0, 0
			if o.fall then
				local u = o.t - o.fall.at
				if u < o.fall.left then lit *= 1 - ease(u / (o.fall.left * 0.45)) -- 灯りが落ちる
				else
					local v = u - o.fall.left
					lit, gap, gone = 1.0, 1 - math.exp(-v * 5), ease((v - 0.35) / 0.55)
					if not open then
						open = true
						Fx.sound("shoji_yaburu", nil, 1, 0.8)
						for i, q in list do
							local c = q.s.at
							Fx.streak(c - q.r * W * 0.62 - Vector3.new(0, 1.2, 0), c + q.r * W * 0.62 + Vector3.new(0, 1.2, 0), 1.0, i % 2 == 0 and CORE or HOT, 0.32) -- 障子を抜けた一太刀
							if i % 2 == 0 then rip(c, q.d, 1.5) end
						end
					end
					if gone >= 1 then break end
				end
			end
			local cam = workspace.CurrentCamera.CFrame.Position - mid
			for _, q in list do
				local k = ease((o.t - q.wait) / 0.30)
				local p = low + q.d * R + q.r * (q.x + (1 - k) * q.far * 2.6 * M) + Vector3.new(0, H / 2, 0)
				local front = math.clamp((cam:Dot(q.d) - R * 0.55) / (R * 0.35), 0, 1) -- 目の前をふさぐ障子は、透かす
				q.s.set(CFrame.lookAt(p, p - q.d), 0.95 * k * (1 - 0.86 * front) * (1 - gone), lit, gap * 1.5)
			end
		end
		o.stop()
	end)
	return o
end
-- 斬り開いたあと：無数の影の手が、天へ引いていく
function Shoji.away(low: Vector3, off: () -> boolean)
	for i = 1, 12 do task.delay(i * 0.03, function()
		if off() then return end
		local d = out(i * 2.4)
		local p = low + d * (0.9 + i * 0.22) * M
		reach(p, p + d * 1.2 * M + Vector3.new(0, (3.4 + i % 4 * 0.7) * M, 0), (1.3 + i % 3 * 0.3) * M, 0, 0.55, 0.7)
		if i % 2 == 0 then Fx.papers(p + Vector3.new(0, 2, 0), 8) end
	end) end
end
return Shoji
