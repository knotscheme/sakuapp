--!strict
-- 開発者のパソコンの技：打ち込んだ所から世界の絵が壊れ、敵がビビッドな色に割れてずれる
-- 横縞・四角い欠け・文字・色ずれ。どれも短く出して、すぐ消す（敵の予備動作を隠さない）
local RS, Tween, Run = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("RunService")
local M = require(RS:WaitForChild("Shared").Config).M
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local G = {}
local rgb = Color3.fromRGB
local CYAN, PINK, LIME, YELLOW, BLUE = rgb(0, 240, 255), rgb(255, 20, 170), rgb(110, 255, 40), rgb(255, 232, 0), rgb(70, 70, 255)
local VIVID = { CYAN, PINK, LIME, YELLOW, BLUE }
G.vivid = VIVID
local WORDS = { "NULL", "0x00", "ERR", "01", "10", "{ }", "NaN", "////", "404", ">>_" }
local rng = Random.new()
local function hue(): Color3 return VIVID[rng:NextInteger(1, #VIVID)] end

-- 四角い欠け：宙に出て、かくかくと動き、消える。部品は使い回す
local pool: { Part }, live: { any } = {}, {}
local function cube(p: Vector3, size: Vector3, color: Color3, v: Vector3, sec: number)
	if #live > 150 then return end
	local o = table.remove(pool)
	if not o then
		o = Instance.new("Part")
		o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.CastShadow, o.Material, o.Name = true, false, false, false, false, Enum.Material.Neon, "Bit"
	end
	local q = o :: Part
	q.Size, q.Color, q.Transparency, q.CFrame, q.Parent = size, color, 0, CFrame.new(p), workspace
	table.insert(live, { o = q, p = p, v = v, t = 0, sec = sec, size = size, step = 0 })
end
Run.Heartbeat:Connect(function(dt)
	for i = #live, 1, -1 do
		local s = live[i]
		s.t += dt
		if s.t >= s.sec then
			s.o.Parent = nil
			table.insert(pool, s.o); table.remove(live, i)
			continue
		end
		local n = math.floor(s.t * 24) -- なめらかには動かさない。一秒に24回だけ、跳ぶ
		if n ~= s.step then
			s.step = n
			local u = s.t / s.sec
			s.o.Size = s.size * (1 - u * u)
			s.o.CFrame = CFrame.new(s.p + s.v * s.t + Vector3.new(rng:NextNumber(-0.35, 0.35), 0, rng:NextNumber(-0.35, 0.35)))
			s.o.Transparency = rng:NextNumber() < 0.16 and 1 or 0
			if rng:NextNumber() < 0.14 then s.o.Color = hue() end
		end
	end
end)
-- 横縞：画面に平行な帯が、左右へずれて走る
local function bars(p: Vector3, wide: number, high: number, n: number, sec: number)
	local cam = workspace.CurrentCamera.CFrame
	for i = 1, n do
		local y = (i - 0.5) / n - 0.5
		local w = wide * rng:NextNumber(0.35, 1)
		local c = p + cam.UpVector * y * high + cam.RightVector * rng:NextNumber(-0.3, 0.3) * wide - cam.LookVector * 1.2
		Fx.string(c - cam.RightVector * w / 2, c + cam.RightVector * w / 2, high / n * rng:NextNumber(0.25, 0.8), VIVID[i % #VIVID + 1], sec * rng:NextNumber(0.6, 1))
	end
end
local function word(p: Vector3, size: number, sec: number)
	local o = Fx.spot(p, sec + 0.2)
	local g, t = Instance.new("BillboardGui"), Instance.new("TextLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance, g.AlwaysOnTop = UDim2.fromScale(size * 3, size), 0, 2.4, 140, true
	t.BackgroundTransparency, t.Size, t.Font, t.TextScaled, t.TextColor3, t.Text = 1, UDim2.fromScale(1, 1), Enum.Font.Code, true, hue(), WORDS[rng:NextInteger(1, #WORDS)]
	t.Parent, g.Parent = g, o
	Tween:Create(t, TweenInfo.new(sec, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
end
function G.bits(p: Vector3, k: number, dir: Vector3?)
	for _ = 1, math.floor(7 * k + 2) do
		local z = rng:NextNumber(0.12, 0.5) * math.min(1.8, 0.7 + k * 0.3)
		local v = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 1), rng:NextNumber(-1, 1)) * 7 * math.sqrt(k) + (dir or Vector3.zero) * 9
		cube(p + v * 0.06, Vector3.new(z * rng:NextNumber(0.8, 3), z, z), hue(), v, rng:NextNumber(0.25, 0.6))
	end
end
-- 打ち込み：画面から、壊れた絵の帯が前へ走る。r: 体, far: 届き(m), k: 強さ
function G.send(r: any, far: number, k: number)
	local f, side = r.CFrame.LookVector, r.CFrame.RightVector
	local from = r.Position + f * 2.6 + Vector3.new(0, 0.6, 0)
	Fx.sound("glitch", r, 0.55 + 0.2 * k, k > 1.2 and 0.8 or 1)
	Fx.card(from, "ring", 3.4 * k, 0, CYAN, 0.2, 2, 2.2, true)
	for i = 1, 6 do task.delay(i * 0.014, function()
		local c = from + f * (far * M * i / 6)
		local w = (1.2 + i * 0.75) * k
		for j = -1, 1 do
			local y = Vector3.new(0, j * 0.55 * k + rng:NextNumber(-0.3, 0.3), 0)
			local x = side * rng:NextNumber(-0.7, 0.7)
			Fx.string(c + y + x - side * w, c + y + x + side * w, rng:NextNumber(0.12, 0.42) * k, VIVID[(i + j) % #VIVID + 1], 0.16 + i * 0.012)
		end
		if i % 2 == 0 then G.bits(c, 0.35 * k, f) end
	end) end
end
-- 当たった所：色がずれ、縞が走り、四角く欠ける
function G.hit(p: Vector3, big: boolean)
	local k = big and 1.6 or 0.9
	local cam = workspace.CurrentCamera.CFrame
	bars(p, 7 * k, 5 * k, big and 9 or 6, big and 0.34 or 0.24)
	G.bits(p, big and 2.4 or 1.1)
	for i, c in { CYAN, PINK, YELLOW } do Fx.card(p + cam.RightVector * (i - 2) * 0.8, "burst", 6 * k, 0, c, 0.16, 1.5, 2.6, true) end -- 版ずれ
	word(p + cam.RightVector * rng:NextNumber(-2, 2) + Vector3.new(0, rng:NextNumber(0.5, 2.5), 0), big and 1.5 or 1, 0.45)
	Fx.sound("glitch", p, big and 0.9 or 0.6, big and 0.72 or 1.15)
end
-- 体が割れる：骨の高さごとに横へずれ、ビビッドな色が次々に差す。p: 人形（Puppet）
function G.body(p: any, sec: number, k: number?)
	local was = p.glitch
	p.glitch = { left = math.max(sec, was and was.left or 0), k = math.max(k or 1, was and was.k or 0), off = was and was.off or {}, at = 0 }
	if was then return end
	local h = Instance.new("Highlight")
	h.DepthMode, h.FillTransparency, h.OutlineTransparency, h.Parent = Enum.HighlightDepthMode.Occluded, 0.45, 0, p.model
	task.spawn(function()
		local n = 0
		while p.glitch and p.model.Parent do
			n += 1
			h.FillColor, h.OutlineColor = VIVID[n % #VIVID + 1], VIVID[(n + 2) % #VIVID + 1]
			h.FillTransparency = n % 3 == 0 and 0.92 or 0.42
			task.wait(0.045)
		end
		h:Destroy()
	end)
end
-- 溜まったバグが一度に落ちる。n: 溜まっていた数
function G.crash(p: Vector3, n: number, mine: boolean)
	local k = 0.7 + n * 0.12
	Fx.sound("glitch", p, 1, 0.55); Fx.sound("cut_heavy", p, 0.8, 1.1); Fx.sound("break", p, 0.5, 1.4)
	for i = 0, 2 do task.delay(i * 0.06, function() bars(p, 13 * k, 9 * k, 10, 0.3); G.bits(p, 1.6 * k); word(p + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(0, 4), rng:NextNumber(-4, 4)), 2, 0.6) end) end
	for i, c in { CYAN, PINK, LIME } do Fx.card(p + Vector3.new((i - 2) * 1.2, 0, 0), "ring", 7 * k, 0, c, 0.36, 2.6, 2.4, true) end
	Fx.hoop(p - Vector3.new(0, 1.0 * M, 0), 1, 13 * k, 0.4, 0.7, PINK)
	if mine then Fx.hit(math.min(1.5, 0.6 + n * 0.1)) end
end
-- 地に走る格子。ロボットの足元と、奥義の始まり
function G.grid(low: Vector3, r: number, sec: number)
	for i = -4, 4 do task.delay(math.abs(i) * 0.03, function()
		local d = i / 4 * r
		local w = math.sqrt(math.max(0, r * r - d * d)) + 0.5
		Fx.string(low + Vector3.new(-w, 0.25, d), low + Vector3.new(w, 0.25, d), 0.14, i % 2 == 0 and CYAN or PINK, sec)
		Fx.string(low + Vector3.new(d, 0.25, -w), low + Vector3.new(d, 0.25, w), 0.14, i % 2 == 0 and CYAN or BLUE, sec)
	end) end
end
G.word, G.bars = word, bars
return G
