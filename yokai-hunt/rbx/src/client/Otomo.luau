--!strict
-- お供：後をついて来る・仲間になる場面・連れて行く一匹を選んで、思い出の品を渡す画面
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local C, O, Well, Rules, Stage, Assets = require(Shared.Config), require(Shared.Otomo) :: any, require(Shared.Ido) :: any, require(Shared.Rules), require(Shared.Stage) :: any, require(Shared.Assets)
local M = C.M
local function wait_(n: string): any return require(script.Parent:WaitForChild(n)) end
local Hud, Fx, Ink, Type, Puppet = wait_("Hud"), wait_("Fx"), wait_("Ink"), wait_("Type"), wait_("Puppet")
local make, px, pic, at = Hud.make, Hud.px, Hud.pic, Ink.at
local me = Players.LocalPlayer
local Act = RS:WaitForChild("Net"):WaitForChild("Act")
local Otomo: any = { on = false, list = O.order }
function Otomo.name(id: string): string return O.of[id].name end
function Otomo.joined(id: string): boolean return O.split(me:GetAttribute("Tomos"))[id] == true end
local FLAT = Vector3.new(1, 0, 1)
local function xy(x: number, y: number): Vector3 return Vector3.new(-x, 0, y) * M end
local function has(id: string): boolean return RS:WaitForChild("Models"):FindFirstChild(id) ~= nil end -- まだ上げていない模型は、出さない
local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Include
local function clear(a: Vector3, b: Vector3): boolean -- 間に、壁や柱が無いか
	local map = workspace:FindFirstChild("Map")
	if not map then return true end
	rayP.FilterDescendantsInstances = { map }
	return workspace:Raycast(a, b - a, rayP) == nil
end

---------------------------------------------------------------- 一匹の体
-- 揺れる所：骨のつらなりと、遅れる強さ。front: 胸の前に下がる布
local SOFT = {
	mamedanuki = { { b = { "Tail1", "Tail2", "Tail3" }, k = 1 }, { b = { "Cape" }, k = 0.8, hang = true }, { b = { "EndL" }, k = 0.9, hang = true, front = true }, { b = { "EndR" }, k = 0.75, hang = true, front = true }, { b = { "KzKoma" }, k = 1, hang = true, front = true }, { b = { "KzOno" }, k = 0.9, hang = true }, { b = { "KzMatsu" }, k = 0.8, hang = true, front = true } },
	nekomata = { { b = { "TailA2", "TailA3", "TailA4" }, k = 0.55, up = true }, { b = { "TailB1", "TailB2", "TailB3", "TailB4" }, k = 0.8 }, { b = { "KzSuzu" }, k = 1, hang = true, front = true }, { b = { "KzMari" }, k = 0.9, hang = true, front = true } },
} :: { [string]: { any } }
local GAIT = { mamedanuki = { 1.7, 2.4 }, nekomata = { 1.95, 2.2 } } :: { [string]: { number } } -- 走り・歩きの、早送りの上限
local Pal = {}
Pal.__index = Pal
function Otomo.new(id: string, pos: Vector3, yaw: number): any
	local p = Puppet.new(id)
	local s: any = setmetatable({ id = id, p = p, pos = pos, yaw = yaw, v = 0, still = 0, crumbs = {}, look = 0, turn = 0, lastV = 0, busy = 0 }, Pal)
	p:play("idle")
	s.walkV, s.runV = Puppet.load(id, "walk").speed, Puppet.load(id, "run").speed
	local soft = {}
	for _, q in SOFT[id] or {} do
		local l = {}
		for _, n in q.b do if p.index[n] then table.insert(l, p.index[n]) end end
		if #l > 0 then table.insert(soft, { l = l, q = q, side = 0, sv = 0, lift = 0, lv = 0 }) end
	end
	p.sway = function(X: { CFrame }, dt: number)
		dt = math.min(dt, 0.05)
		local w, v = math.clamp(s.turn, -7, 7), math.clamp(s.v, 0, 5)
		for _, o in soft do
			local q = o.q
			local ts, tl = -w * 0.085 * q.k, v * (q.hang and 0.12 or 0.05) * q.k
			for _ = 1, 2 do -- ばね：遅れてついて行き、止まると行き過ぎて戻る
				local h = dt / 2
				o.sv += ((ts - o.side) * 62 - o.sv * 6.5) * h; o.side += o.sv * h
				o.lv += ((tl - o.lift) * 70 - o.lv * 6) * h; o.lift += o.lv * h
			end
			local side, lift = math.clamp(o.side, -0.6, 0.6), math.clamp(o.lift, -0.3, 0.6)
			if q.front then lift = math.max(0, -lift * 1.6) + 0.05 * math.abs(math.sin(p.time * 9)) * math.min(1, v); side = -side end -- 胸へは、めり込ませない
			local n = #o.l
			for i, b in o.l do
				local R = q.hang and CFrame.Angles(q.front and lift or -lift, 0, side) or q.up and CFrame.Angles(lift / n, 0, side / n) or CFrame.Angles(-lift / n, side / n, 0)
				local c = X[b].Position
				local T = CFrame.new(c) * R * CFrame.new(-c)
				for j = i, n do X[o.l[j]] = T * X[o.l[j]] end
			end
		end
	end
	return s
end
-- 飾り：渡した思い出の品だけを、身に着ける。gave: 飼い主の Gave
function Pal.wear(s: any, gave: any)
	if s.gave == gave then return end
	s.gave = gave
	local t = O.split(gave)
	for i, q in O.gifts(s.id) do
		local m = s.p.model:FindFirstChild("M_Kazari" .. i, true) :: any
		if m then m.Transparency, m.CastShadow = t[q.id] and 0 or 1, t[q.id] == true end
	end
end
function Pal.act(s: any, name: string, sec: number?) s.p:play(name, { fade = 0.15, restart = true }); s.busy = sec or Puppet.load(s.id, name).len; s.still = 0 end
-- 飛びかかる：いまの所から to へ弧を描いて跳び、降りる
function Pal.leap(s: any, to: Vector3)
	local d = (to - s.pos) * FLAT
	if d.Magnitude > 9 * M then s.pos = to - d.Unit * 4 * M; d = (to - s.pos) * FLAT end -- 遠い時は、近くの草むらから
	s.jump = { a = s.pos, b = s.pos + d * math.max(0, 1 - 0.5 * M / math.max(0.1, d.Magnitude)), top = math.max(0.5, (to.Y - s.pos.Y) / M * 0.8) * M, t = 0 }
	if d.Magnitude > 0.1 then s.yaw = Rules.yawTo(d.X, d.Z) end
	s.p:play("act", { fade = 0.06, restart = true, speed = 1.5 }); s.busy = 0.9
end
-- 毎コマ。g: 主の足もと、gyaw: 主の向き、gv: 主の速さ（m/s）、floor: その所の地面の高さ
function Pal.follow(s: any, dt: number, g: Vector3, gyaw: number, gv: number, floor: (Vector3) -> number, hot: boolean)
	local was = s.yaw
	s.busy -= dt
	if s.jump then
		local j = s.jump
		j.t += dt / 0.42
		local u = math.min(1, j.t)
		s.pos = j.a:Lerp(Vector3.new(j.b.X, floor(j.b), j.b.Z), u) + Vector3.new(0, math.sin(u * math.pi) * j.top, 0)
		s.v = 0
		if u >= 1 then s.jump = nil end
		s:draw(dt, was)
		return
	end
	-- 主の、斜め後ろ（視点が右に寄るので、左側）。壁の中なら、真後ろ
	local rot = CFrame.Angles(0, gyaw, 0)
	s.look -= dt
	if s.look <= 0 then
		s.look = 0.2
		local a = g + Vector3.new(0, 1.6, 0)
		s.off = Vector3.new(-1.05, 0, hot and 1.7 or 0.75)
		if not clear(a, a + rot * (s.off * M)) then s.off = Vector3.new(0, 0, 1) end
		s.free = clear(s.pos + Vector3.new(0, 1.2, 0), g + rot * (s.off * M) + Vector3.new(0, 1.2, 0))
	end
	local l = s.crumbs
	if #l == 0 or ((l[#l] - g) * FLAT).Magnitude > 0.6 * M then table.insert(l, g); if #l > 60 then table.remove(l, 1) end end
	local goal = g + rot * ((s.off or Vector3.new(0, 0, 1)) * M)
	local d = (goal - s.pos) * FLAT
	if d.Magnitude > 16 * M or s.away then s.pos = goal; d = Vector3.zero; table.clear(l); s.away = nil end -- 離れすぎたら、追いついた事にする
	local dist = d.Magnitude / M
	if not s.free and dist > 1.6 then -- 壁の向こう：主の歩いた跡を、たどる
		while #l > 1 and ((l[1] - s.pos) * FLAT).Magnitude < 0.5 * M do table.remove(l, 1) end
		if l[1] then d = (l[1] - s.pos) * FLAT end
	else while #l > 4 do table.remove(l, 1) end end
	if s.busy > 0 then s.go = false elseif dist > (s.p.name == "sit" and 2 or 1.1) then s.go = true elseif dist < 0.3 then s.go = false end
	local want = s.go and math.clamp(dist * 1.9, 0.45, math.max(1.3, gv * 1.2 + 0.4)) or 0
	s.v += (want - s.v) * math.min(1, dt * (want > s.v and 7 or 10))
	if s.v > 0.05 and d.Magnitude > 0.05 then
		local yw = Rules.yawTo(d.X, d.Z)
		local off = Rules.wrap(yw - s.yaw)
		s.yaw += off * math.min(1, dt * 9)
		s.pos += d.Unit * math.min(d.Magnitude, s.v * M * dt * math.clamp(1.3 - math.abs(off), 0.15, 1))
	elseif s.busy <= 0 then
		local to = (g - s.pos) * FLAT
		if to.Magnitude > 0.3 * M then local off = Rules.wrap((s.still > 2 and gyaw or Rules.yawTo(to.X, to.Z)) - s.yaw); if math.abs(off) > 0.5 then s.yaw += off * math.min(1, dt * 4) end end
	end
	s.pos = Vector3.new(s.pos.X, s.pos.Y + (floor(s.pos) - s.pos.Y) * math.min(1, dt * 14), s.pos.Z)
	if s.busy <= 0 then
		local k = GAIT[s.id] or { 1.8, 2 }
		if s.v > s.walkV * 2.1 then s.p:play("run", { fade = 0.18, speed = math.clamp(s.v / s.runV, 0.6, k[1]) }); s.still = 0
		elseif s.v > 0.12 then s.p:play("walk", { fade = 0.2, speed = math.clamp(s.v / s.walkV, 0.6, k[2]) }); s.still = 0
		else
			s.still += dt
			s.p:play(s.still > 7 and not hot and "sit" or "idle", { fade = s.still > 7 and 0.6 or 0.25 })
		end
	end
	s:draw(dt, was)
end
-- 握り飯。模型の物は弁当箱に入る大きさなので、差し出す間だけ、大きな物を重ねて見せる。角の丸い三つ角と、海苔
local RICE = 0.082 -- 真ん中から、角まで（m）
local function rice(): any
	local list: { any } = {}
	local function part(shape: Enum.PartType, size: Vector3, cf: CFrame, c: Color3)
		local o = make("Part", { Shape = shape, Size = Vector3.one * 0.05, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Color = c, Material = Enum.Material.Sand, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, workspace)
		table.insert(list, { o, size, cf })
	end
	local white, r, h = Color3.fromRGB(240, 234, 220), RICE * 0.40, RICE * 0.62
	local p = { Vector3.new(0, h, 0), Vector3.new(h * 0.92, -h * 0.60, 0), Vector3.new(-h * 0.92, -h * 0.60, 0) }
	for i, a in p do
		local b = p[i % 3 + 1]
		part(Enum.PartType.Ball, Vector3.one * r * 2, CFrame.new(a), white)
		part(Enum.PartType.Cylinder, Vector3.new((b - a).Magnitude, r * 2, r * 2), CFrame.fromMatrix((a + b) / 2, (b - a).Unit, Vector3.zAxis), white)
	end
	for i = -1, 1, 2 do part(Enum.PartType.Wedge, Vector3.new(r * 1.96, h * 1.6, h * 0.92), CFrame.fromMatrix(Vector3.new(i * h * 0.46, h * 0.2, 0), Vector3.zAxis * i, Vector3.yAxis, Vector3.xAxis * -i), white) end
	part(Enum.PartType.Block, Vector3.new(RICE * 0.60, RICE * 0.62, r * 2.08), CFrame.new(0, -h * 0.60 - r * 0.62 + RICE * 0.31, 0), Color3.fromRGB(26, 34, 30))
	local o: any = {}
	function o.put(cf: CFrame, k: number)
		for _, q in list do q[1].Transparency = k > 0.02 and 0 or 1; if k > 0.02 then q[1].Size = q[2] * M * k; q[1].CFrame = cf * CFrame.new(q[3].Position * M * k) * q[3].Rotation end end
	end
	function o.drop() for _, q in list do q[1]:Destroy() end end
	return o
end
function Pal.draw(s: any, dt: number, was: number?)
	s.turn += (Rules.wrap(s.yaw - (was or s.yaw)) / math.max(dt, 0.004) - s.turn) * math.min(1, dt * 18)
	s.p:update(dt, CFrame.new(s.pos) * CFrame.Angles(0, s.yaw, 0))
	if s.id ~= "mamedanuki" then return end
	local t = s.p.name == "act" and s.p.model.Parent and s.p.time or 0
	local k = math.clamp((t - 0.45) / 0.35, 0, 1) * math.clamp((1.85 - t) / 0.14, 0, 1)
	if k > 0.02 then
		s.rice = s.rice or rice()
		s.rice.put(CFrame.new(s.p:at("Nigiri").Position) * CFrame.Angles(0, s.yaw, 0) * CFrame.new(0, 0.02 * M, -0.03 * M), k)
	elseif s.rice then s.rice.drop(); s.rice = nil end
end
function Pal.unflag(s: any) if s.flag then local i = table.find(Hud.flags, s.flag); if i then table.remove(Hud.flags, i) end; s.flag.part:Destroy(); s.flag = nil end end
function Pal.destroy(s: any) s:unflag(); if s.rice then s.rice.drop() end; s.p:destroy() end

---------------------------------------------------------------- みんなのお供
local pals: { [Player]: any } = {}
local function drop(p: Player) if pals[p] then pals[p]:destroy(); pals[p] = nil end end
Players.PlayerRemoving:Connect(drop)
-- 人の体を動かした後に呼ぶ。g: 足もとの向きと所
function Otomo.follow(p: Player, g: CFrame, gv: number, dt: number, floor: (Vector3) -> number, hot: boolean)
	local id = p:GetAttribute("Tomo") or ""
	local s = pals[p]
	if s and s.id ~= id then drop(p); s = nil end
	if id == "" or not O.of[id] or not has(id) or Otomo.on and p == me then if s then s:destroy(); pals[p] = nil end return end
	local _, yaw = g:ToOrientation()
	if not s and p == me and Otomo.home[id] and Otomo.home[id].fresh then s = Otomo.home[id]; s:unflag(); s.fresh, s.busy, s.still = nil, 0, 0; pals[p] = s; Otomo.home[id] = nil end -- 仲間になった、その場所から歩き出す
	if not s then s = Otomo.new(id, g.Position - g.LookVector * 1.3 * M, yaw); pals[p] = s end
	if s.p.model.Parent == nil then s.away = true return end -- 映像の間
	s:wear(p:GetAttribute("Gave") or "")
	s:follow(dt, g.Position, yaw, gv, floor, hot)
end
function Otomo.gone(p: Player) drop(p) end
function Otomo.of(p: Player): any return pals[p] end
function Otomo.models(): { Instance } local l = {}; for _, s in pals do table.insert(l, s.p.model) end; for _, s in Otomo.home do table.insert(l, s.p.model) end; return l end
-- 狩りの場の知らせ：飛びかかる・握り飯
function Otomo.fx(p: Player, k: string, pos: Vector3?)
	local s = pals[p]
	if not s or s.p.model.Parent == nil then return end
	if k == "leap" and pos then s:leap(pos); Fx.sound("rustle", s.pos, 0.5, 1.4)
	elseif k == "heal" then
		s:act("act", 2.1)
		Fx.sound("suzu", s.pos, 0.3, 0.9)
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: any
		if r then local to = (r.Position - s.pos) * FLAT; if to.Magnitude > 0.2 then s.yaw = Rules.yawTo(to.X, to.Z) end end
		task.delay(1.3, function() if r and r.Parent then Fx.hoop(r.Position - Vector3.new(0, 2.6, 0), 1, 6, 0.5, 0.4, Color3.fromRGB(236, 214, 150)); Fx.motes("ember", r.Position, Vector3.yAxis, 1.4) end end)
		if p == me then Hud.tip("豆狸が、握り飯を差し出した"); task.delay(3, function() Hud.tip("") end) end
	end
end

---------------------------------------------------------------- 仲間になる場面（里）
local gui = make("ScreenGui", { Name = "Otomo", ResetOnSpawn = false, DisplayOrder = 6, Enabled = false, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
local wide = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 1 }, gui)
for i = 0, 1 do make("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0.12), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0 }, gui) end
local line = Type.new(gui, { size = px(20), lead = 1.5, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 0.86, 0), wide = px(560), color = Ink.PAPER, alpha = 0, z = 22 })
local skipB = make("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -px(52), 1, -px(6)), Size = UDim2.fromOffset(px(120), px(34)), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 21 }, gui)
Type.new(skipB, { ruby = false, size = px(15), anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = Ink.PAPER, z = 22 }):set(Hud.touch and "飛ばす" or "Space　飛ばす")
local sayB: any
local cur: any = nil
Otomo.home = {} :: { [string]: any } -- 里で待つ者
-- 竹皮の包み。くわえている間は頭の骨に、開いた後は足もとに置く
local BAG = 1.7 -- 遠目にも、包みと分かる大きさに
local function bundle(): any
	local list: { any } = {}
	local function part(shape: Enum.PartType, size: Vector3, cf: CFrame, c: Color3, m: Enum.Material)
		local o = make("Part", { Shape = shape, Size = size * M * BAG, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Color = c, Material = m, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, workspace)
		table.insert(list, { o, CFrame.new(cf.Position * M * BAG) * cf.Rotation })
	end
	local skin, dark, cord = Color3.fromRGB(176, 146, 92), Color3.fromRGB(112, 82, 48), Color3.fromRGB(206, 182, 128)
	part(Enum.PartType.Block, Vector3.new(0.150, 0.056, 0.082), CFrame.new(), skin, Enum.Material.Wood)
	for i = -1, 1, 2 do
		part(Enum.PartType.Cylinder, Vector3.new(0.150, 0.056, 0.056), CFrame.new(0, 0, i * 0.041), skin, Enum.Material.Wood)
		part(Enum.PartType.Block, Vector3.new(0.010, 0.060, 0.088), CFrame.new(i * 0.046, 0, 0), cord, Enum.Material.Fabric)
		part(Enum.PartType.Block, Vector3.new(0.012, 0.050, 0.124), CFrame.new(i * 0.074, 0, 0), dark, Enum.Material.Wood)
	end
	part(Enum.PartType.Ball, Vector3.one * 0.022, CFrame.new(0, 0.034, 0), cord, Enum.Material.Fabric)
	part(Enum.PartType.Block, Vector3.new(0.100, 0.008, 0.010), CFrame.new(0, 0.030, 0), cord, Enum.Material.Fabric)
	return { put = function(cf: CFrame) for _, q in list do q[1].CFrame = cf * q[2] end end, drop = function() for _, q in list do q[1]:Destroy() end end, list = list }
end
local LINES: { [string]: { any } } = {
	mamedanuki = {
		{ "門のそばに、小さな影が、座っている。" },
		{ "豆狸だ。竹皮の包みを、くわえている。" },
		{ ask = "握り飯を、そっと置く" },
		{ "弥助の、握り飯の包みだ。", go = "act" },
		{ "包みを開けて、一つを、こちらへ、押した。" },
		{ "もう一つは、自分の前に、置いた。", go = "joy" },
	},
	nekomata = {
		{ "二つ目の茶わんのそばに、猫が、座っている。" },
		{ "尾が、二本。……茶わんは、もう、空だ。" },
		{ ask = "飯を、よそう" },
		{ "湯気の向こうで、猫が、こちらを見ている。" },
		{ ask = "小夜の名を、口にする" },
		{ "「……小夜」" },
		{ "猫又の耳が、立った。", go = "joy" },
		{ "茶わんのふちを、一度だけなめて、立ち上がる。", go = "idle" },
	},
}
local function finish(skipped: boolean)
	local c = cur
	if not c then return end
	cur = nil
	line:fade(0, 0.2)
	if sayB then sayB.o:Destroy(); sayB = nil end
	if c.bag then c.bag.drop() end
	gui.Enabled, Hud.gui.Enabled = false, true
	Hud.film(false)
	Otomo.on = false
	Act:FireServer("tomo", "join", c.id)
	Otomo.met[c.id] = true
	c.s.fresh = true
	Fx.sound("suzu", nil, 0.5, 0.9)
	Hud.title(O.of[c.id].name, "お供になった", 3.5)
	if c.done then c.done(skipped) end
end
function Otomo.skip() if cur and cur.t > 0.4 then finish(true) end end
function Otomo.next() if cur then cur.push = true end end
skipB.Activated:Connect(Otomo.skip)
wide.Activated:Connect(Otomo.next)
Otomo.met = {} :: { [string]: boolean }
local function play(id: string, r: BasePart, done: ((boolean) -> ())?)
	local s = Otomo.home[id]
	if cur or not s then return end
	Otomo.on = true
	Hud.menu(nil); Hud.look(nil); Hud.film(true)
	Hud.gui.Enabled, gui.Enabled = false, true
	local to = (r.Position - s.pos) * FLAT
	local c: any = { id = id, t = 0, r = r, s = s, bag = s.bag, done = done, dir = to.Magnitude > 0.1 and to.Unit or Vector3.zAxis }
	s.bag = nil
	cur = c
	line:show(0)
	task.spawn(function()
		task.wait(0.5)
		for _, q in LINES[id] do
			if cur ~= c then return end
			c.push = false
			if q.ask then
				local ok = false
				sayB = Ink.button(q.ask, 0, 0, 250, 46, gui, function() ok = true end, Ink.RED, 18)
				sayB.o.AnchorPoint, sayB.o.Position, sayB.o.ZIndex = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.85), 23
				c.ask = function() ok = true end
				local t = 0
				while cur == c and not ok and t < 14 do t += task.wait() end
				if cur ~= c then return end
				c.ask = nil
				if sayB then sayB.o:Destroy(); sayB = nil end
				continue
			end
			if q.go then
				s:act(q.go, 60); if q.go == "act" then c.open = c.t end
				if q.go == "joy" then Fx.sound("suzu", s.pos, 0.35, 1.2) end
			end
			line:set(q[1]); line:fade(1, 0.3, 0.02)
			local t, len = 0, 1.3 + (utf8.len(q[1]) or 16) * 0.085
			while cur == c and t < len and not (c.push and t > 0.35) do t += task.wait() end
			if cur ~= c then return end
			line:fade(0, 0.2); task.wait(0.22)
		end
		if cur == c then finish(false) end
	end)
end
-- 話の途中のボタン（鍵盤・コントローラー）
function Otomo.key(use: boolean) if not cur then return end; if not use then Otomo.skip() elseif cur.ask then cur.ask() else Otomo.next() end end
-- 場面の視点。主人公の肩より前に置くので、顔は写らない
function Otomo.view(dt: number): CFrame?
	local c = cur
	if not c then return nil end
	c.t += dt
	local s, up = c.s, Vector3.yAxis
	local side = c.dir:Cross(up)
	local k = math.min(1, c.t / 9); k = k * k * (3 - 2 * k)
	local eye = s.pos + (c.dir * (1.95 - 0.35 * k) + side * (0.62 - 0.5 * k) + up * (0.72 - 0.12 * k)) * M
	local head = s.pos + up * (O.of[c.id].tall * 0.56) * M
	local map = workspace:FindFirstChild("Map")
	if map then rayP.FilterDescendantsInstances = { map }; local hit = workspace:Raycast(head, eye - head, rayP); if hit then eye = head + (hit.Position - head) * 0.88 end end
	return CFrame.lookAt(eye, head)
end
---------------------------------------------------------------- 足あと探し
local function stepOf(id: string): number return O.step(me:GetAttribute("Ato"), id) end
-- いま追っている一匹（まだ会っていない、はじめの者）
function Otomo.chase(): string?
	if me:GetAttribute("Loaded") ~= true then return nil end
	local joined, done = O.split(me:GetAttribute("Tomos")), Stage.done(me:GetAttribute("Cleared"))
	for _, id in O.order do if not joined[id] and not Otomo.met[id] and done >= O.of[id].ch and has(id) then return id end end
	return nil
end
-- 次に行く所と、目当ての言葉。まだ一つも見つけていない間は、目当ては出さない（印だけ）
function Otomo.goal(hatsu: { number }): ({ number }?, string?)
	local id = Otomo.chase()
	if not id then return nil, nil end
	local n, q = stepOf(id), O.trail[id]
	if n == 0 then return nil, nil end
	if n < #q.at then return q.at[n + 1], "小さな足あとを、たどる" end
	if n < O.steps then return hatsu, "茶屋のハツに、飯を頼む" end
	return O.of[id].spot, q.food .. "を、" .. O.of[id].name .. "に渡す"
end
local prints: { BasePart }, printKey, mark = {}, "", nil :: any
local CLAY = Color3.fromRGB(30, 22, 16)
-- 足あと一つ：足の裏と、指が四つ
local function paw(p: Vector3, yaw: number)
	local c = CFrame.new(p) * CFrame.Angles(0, yaw, 0)
	local function disc(x: number, z: number, d: number)
		table.insert(prints, make("Part", { Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.012, d, d) * M, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Color = CLAY, Material = Enum.Material.Mud, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth, CFrame = c * CFrame.new(x * M, 0, z * M) * CFrame.Angles(0, 0, math.pi / 2) }, workspace))
	end
	disc(0, 0.02, 0.085)
	for i = -1.5, 1.5 do disc(i * 0.036, -0.045 - (1.5 - math.abs(i)) * 0.018, 0.034) end
end
-- a から b へ、左右の足を交互に。len: どこまで描くか（m）
local function walkTo(a: Vector3, b: Vector3, len: number)
	local d = b - a
	local dir, side = d.Unit, d.Unit:Cross(Vector3.yAxis)
	local yaw, n = Rules.yawTo(d.X, d.Z), math.floor(math.min(len, d.Magnitude / M) / 0.5)
	for i = 0, n do paw(a + dir * i * 0.5 * M + side * (i % 2 * 2 - 1) * 0.09 * M + Vector3.new(0, 0.02 * M, 0), yaw) end
end
Otomo.ato = { 0, 0, "足あとを調べる", function()
	local id = Otomo.chase()
	if not id or Otomo.held then return end
	local n = stepOf(id) + 1
	local say = O.trail[id].say[n]
	if not say then return end
	Otomo.held = true
	Fx.sound("rustle", nil, 0.4)
	Hud.say(say, function()
		Act:FireServer("tomo", "ato", id)
		Fx.sound("suzu", nil, 0.35, 1.2)
		task.delay(0.6, function() Otomo.held = false end)
	end)
end, 1.9, nil, "調べる", function() return Otomo.atoOn == true end } :: any
function Otomo.trail(busy: boolean, hatsu: { number })
	local id = Otomo.chase()
	local n = id and stepOf(id) or 0
	local q = id and O.trail[id]
	Otomo.atoOn = q ~= nil and n < #q.at
	local key = (id or "") .. n
	if key ~= printKey then -- いまの跡のまわりと、一つ前の跡からの道。先の跡へは、少しだけ続ける
		printKey = key
		for _, o in prints do o:Destroy() end
		prints = {}
		if q then
			local to = O.of[id :: string].spot
			local pts: { Vector3 } = {}
			for i, p in q.at do pts[i] = xy(p[1], p[2]) end
			pts[#pts + 1] = xy(to[1], to[2])
			if n > 0 and n <= #q.at then walkTo(pts[n], pts[n + 1], (pts[n + 1] - pts[n]).Magnitude / M - 2) end
			if n < #q.at then walkTo(pts[n + 1], pts[n + 2], 2) end
		end
	end
	if Otomo.atoOn then
		local p = q.at[n + 1]
		Otomo.ato[1], Otomo.ato[2] = p[1], p[2]
		if not mark then mark = Hud.flag(Vector3.zero, ""); mark.mark("otomo") end
		mark.part.Position = xy(p[1], p[2]) + Vector3.new(0, 0.7 * M, 0)
	end
	local meal = q ~= nil and n == #q.at -- 跡をたどり終えたら、旗は飯を頼むハツの上へ移る
	if meal then
		if not mark then mark = Hud.flag(Vector3.zero, ""); mark.mark("otomo") end
		mark.part.Position = xy(hatsu[1], hatsu[2]) + Vector3.new(0, 2.15 * M, 0)
	end
	if mark then mark.set(not busy and (Otomo.atoOn and "小さな足あと" or meal and q.food .. "を頼む") or nil, Color3.fromRGB(255, 206, 96)) end
end
-- ハツに話しかけた時。飯を頼む番なら、その話をして true
function Otomo.feed(over: () -> ()): boolean
	local id = Otomo.chase()
	if not id or stepOf(id) ~= #O.trail[id].at then return false end
	local q = O.trail[id]
	Hud.say({ q.ask[1], q.ask[2], "「" .. q.food .. "」を、もらった。" }, function()
		Act:FireServer("tomo", "ato", id); Fx.sound("kin", nil, 0.45); Fx.haptic(false); over()
	end)
	return true
end
-- 里の毎コマ：待っている者・空き家の前の者。r: 自分の体。busy: 話や画面の途中
function Otomo.wait(dt: number, r: BasePart?, busy: boolean)
	local ok = me:GetAttribute("Loaded") == true
	local joined, now, done = O.split(me:GetAttribute("Tomos")), me:GetAttribute("Tomo") or "", Stage.done(me:GetAttribute("Cleared"))
	for _, id in O.order do
		local q = O.of[id]
		local met = joined[id] or Otomo.met[id]
		local s = Otomo.home[id]
		local want = ok and has(id) and (met and now ~= id or not met and done >= q.ch and stepOf(id) >= O.steps - 1)
		if not want and s and not s.fresh and not (cur and cur.s == s) then if s.bag then s.bag.drop() end; if pals[me] ~= s then s:destroy() end; Otomo.home[id] = nil; s = nil end
		if want and not s then
			local l = met and q.rest or q.spot
			local a = xy(l[1], l[2])
			local b = xy(l[3], l[4]) - a
			s = Otomo.new(id, a, Rules.yawTo(b.X, b.Z))
			s.homeYaw, s.p.time = s.yaw, 0
			s.p:play(met and "sit" or id == "mamedanuki" and "idle" or "sit")
			if not met and id == "mamedanuki" then s.bag = bundle() end
			Otomo.home[id] = s
		end
		if not s or s.p.model.Parent == nil then if s and s.bag then s.bag.put(CFrame.new(0, -500, 0)) end continue end
		local to = r and (r.Position - s.pos) * FLAT or Vector3.new(1e4, 0, 0)
		local far = to.Magnitude / M
		s:wear(me:GetAttribute("Gave") or "")
		local was = s.yaw
		if cur and cur.s == s then s.yaw += Rules.wrap(Rules.yawTo(cur.dir.X, cur.dir.Z) - s.yaw) * math.min(1, dt * 5)
		elseif not met then s.yaw += Rules.wrap((far < 6 and Rules.yawTo(to.X, to.Z) or s.homeYaw) - s.yaw) * math.min(1, dt * 2.5)
			if r and far < 2.7 and not busy and stepOf(id) >= O.steps then play(id, r) end
		else
			s.busy -= dt
			if s.busy <= 0 then s.p:play("sit", { fade = 0.5 }) end
		end
		if s.p.clip and not s.p.clip.loop and s.p.time > s.p.clip.len - 0.35 then s.p:play(met and "sit" or id == "nekomata" and not s.stood and "sit" or "idle", { fade = 0.4 }) end
		s.v = 0
		s:draw(dt, was)
		-- 目印：まだ会っていない者は里のどこからでも、待たせている者は、誰も連れていなければどこからでも、連れていれば近くで
		if not s.flag then s.flag = Hud.flag(s.pos, ""); s.flag.mark("otomo") end
		s.flag.part.Position = s.pos + Vector3.new(0, (q.tall + 0.35) * M, 0)
		s.flag.set(not (cur and cur.s == s) and not busy and now ~= id and (not met and (stepOf(id) >= O.steps and "お供が待っている" or far < 9 and "腹を空かせている") or (now == "" or far < 16) and "お供　" .. q.name) or nil, not met and Color3.fromRGB(255, 206, 96) or nil)
		local bag = s.bag or cur and cur.s == s and cur.bag
		if bag then
			local h = s.p:at("Head") * CFrame.new(0, -0.05 * M, -0.18 * M)
			local g = CFrame.new(s.pos) * CFrame.Angles(0, s.yaw, 0) * CFrame.new(0, 0.05 * M, -0.42 * M)
			local u = cur and cur.s == s and cur.open and math.clamp((cur.t - cur.open) / 0.5, 0, 1) or 0
			bag.put(h:Lerp(g, u * u * (3 - 2 * u)))
		end
	end
end

---------------------------------------------------------------- 選ぶ画面
local IMG, FACE = "rbxassetid://" .. tostring((Assets.img :: any).items8 or 0), "rbxassetid://" .. tostring((Assets.img :: any).otomo or 0)
local W, H = 690, 344
local shade = make("TextButton", { Name = "OtomoBook", Size = UDim2.new(1, 400, 1, 200), Position = UDim2.fromOffset(-200, -100), BackgroundColor3 = Color3.fromRGB(11, 9, 8), BackgroundTransparency = 0.1, BorderSizePixel = 0, Text = "", AutoButtonColor = false, Visible = false, ZIndex = 40 }, Hud.gui)
local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = at(W, H), BackgroundTransparency = 1, ZIndex = 41 }, shade)
local function text(o: any): any o.z = 45; return Ink.text(o, box) end
text({ size = 28, font = "b", align = 1, anchor = Vector2.new(1, 0), pos = at(196, 0) }):set("お供")
pic("thin", { Position = at(0, 42), Size = UDim2.fromOffset(px(196), px(4)), ImageColor3 = Ink.GOLD, ImageTransparency = 0.4, ZIndex = 44 }, box)
local pick = "mamedanuki"
local item: string? = nil
local draw: () -> ()
local cards: { any } = {}
-- 会える所。章を終えていれば、待っている場所を書く
local function whereTo(id: string?): string? return id and Stage.done(me:GetAttribute("Cleared")) >= O.of[id].ch and O.of[id].where or nil end
for i, w in Well.who do -- 四匹。まだ会っていない者は、影だけ
	local id = O.order[i]
	local o = make("TextButton", { Position = at((i - 1) % 2 * 100, 54 + (i - 1) // 2 * 122), Size = at(94, 114), BackgroundColor3 = Color3.fromRGB(58, 48, 40), BackgroundTransparency = 0.35, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ClipsDescendants = true, ZIndex = 43 }, box)
	local edge = make("UIStroke", { Color = Ink.GOLD, Thickness = 1.5, Transparency = 1 }, o)
	local f = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, px(2)), Size = at(90, 90), BackgroundTransparency = 1, Image = FACE, ImageRectOffset = Vector2.new((i - 1) * 256, 0), ImageRectSize = Vector2.new(256, 256), ZIndex = 44 }, o)
	local t = Ink.text({ ruby = false, size = 13, anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 1, -px(12)), z = 46 }, o)
	cards[i] = { id = id, w = w, f = f, t = t, edge = edge }
	o.Activated:Connect(function() if id and O.split(me:GetAttribute("Tomos"))[id] then pick = id; item = nil; Fx.sound("paper", nil, 0.3); draw() end end)
end
local name = text({ size = 26, font = "b", align = 0, pos = at(226, 0) })
local heart = text({ ruby = false, size = 14, align = 1, anchor = Vector2.new(1, 0), pos = at(690, 10), color = Ink.GOLD })
pic("thin", { Position = at(226, 42), Size = UDim2.fromOffset(px(464), px(4)), ImageColor3 = Ink.GOLD, ImageTransparency = 0.4, ZIndex = 44 }, box)
local bond = text({ size = 15, align = 0, wide = 460, lead = 1.5, pos = at(226, 56), color = Ink.PAPER })
local skill = text({ size = 14, align = 0, wide = 460, lead = 1.4, pos = at(226, 116), color = Ink.GOLD })
text({ ruby = false, size = 13, align = 0, pos = at(226, 150), color = Ink.DIM }):set("思い出の品")
local gifts: { any } = {}
for i = 1, 4 do
	local o = make("ImageButton", { Position = at(226 + (i - 1) * 78, 170), Size = at(70, 70), BackgroundColor3 = Color3.fromRGB(58, 48, 40), BackgroundTransparency = 0.35, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 43 }, box)
	local edge = make("UIStroke", { Color = Ink.GOLD, Thickness = 1.5, Transparency = 1 }, o)
	local p = make("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.05, 0.05), Size = UDim2.fromScale(0.9, 0.9), Image = IMG, ImageRectSize = Vector2.new(192, 192), ZIndex = 44 }, o)
	gifts[i] = { o = o, p = p, edge = edge }
	o.Activated:Connect(function() local q = O.gifts(pick)[i]; if q then item = q.id; Fx.sound("paper", nil, 0.3); draw() end end)
end
local tell = text({ size = 13, align = 0, wide = 460, lead = 1.4, pos = at(226, 250), color = Ink.DIM })
local giveB: any
giveB = Ink.button("渡す", 556, 184, 134, 44, box, function()
	local q, id = item, pick
	if not q then return end
	Act:FireServer("tomo", "give", q)
	Otomo.close()
	local s = pals[me] and pals[me].id == id and pals[me] or Otomo.home[id]
	if s then s:act("joy") end
	Fx.sound("suzu", s and s.pos or nil, 0.5, 1.1)
	Hud.say(O.memory[q] or {}, function() Hud.title("なつき", O.of[id].name .. "との思い出が、一つ戻った", 3) end)
end, Ink.RED, 17)
local withB: any
withB = Ink.button("連れて行く", 516, 296, 174, 46, box, function() Act:FireServer("tomo", "with", (me:GetAttribute("Tomo") or "") == pick and "-" or pick); Fx.sound("suzu", nil, 0.4) end, Ink.RED, 18)
Ink.button("なでる", 384, 298, 120, 42, box, function()
	local s = pals[me] and pals[me].id == pick and pals[me] or Otomo.home[pick]
	Otomo.close()
	if s then s:act("joy"); Fx.sound("suzu", s.pos, 0.35, 1.2) end
end, nil, 16)
Ink.button("戻る", 226, 298, 112, 42, box, function() Otomo.close() end, nil, 16)
for _, o in box:GetDescendants() do if o:IsA("GuiObject") and o.ZIndex < 42 then o.ZIndex = 43 end end
local function hasGift(t: { [string]: boolean }): boolean for _, q in O.gifts(pick) do if t[q.id] then return true end end return false end
function draw()
	local joined, have, gave = O.split(me:GetAttribute("Tomos")), O.split(me:GetAttribute("Ido")), O.split(me:GetAttribute("Gave"))
	local now = me:GetAttribute("Tomo") or ""
	for _, c in cards do
		local ok = c.id and joined[c.id]
		c.f.ImageColor3, c.f.ImageTransparency = ok and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), ok and 0 or 0.45
		c.t:set(ok and (now == c.id and "同行中" or c.w.name) or whereTo(c.id) or "まだ見ぬ者")
		c.t:color(ok and now == c.id and Ink.GOLD or ok and Ink.PAPER or Ink.DIM)
		c.edge.Transparency = c.id == pick and 0.1 or 1
	end
	local q = O.of[pick]
	name:set(q.name); bond:set(q.bond)
	skill:set((q.heal and "回復　" or "追撃　") .. q.skill)
	heart:set("なつき " .. O.bond(pick, me:GetAttribute("Gave")) .. " / 4")
	for i, g in gifts do
		local l = O.gifts(pick)[i]
		g.o.Visible = l ~= nil
		if not l then continue end
		local x, y = Well.pic(l.id)
		g.p.ImageRectOffset = Vector2.new(x, y)
		g.p.ImageColor3, g.p.ImageTransparency = have[l.id] and Color3.new(1, 1, 1) or Color3.new(0, 0, 0), gave[l.id] and 0 or have[l.id] and 0.15 or 0.5
		g.o.BackgroundColor3 = gave[l.id] and Color3.fromRGB(112, 84, 44) or Color3.fromRGB(58, 48, 40)
		g.edge.Transparency = item == l.id and 0.1 or 1
	end
	local l = item and Well.of[item]
	local can = l and have[l.id] and not gave[l.id]
	giveB.o.Visible = can == true
	tell:set(not l and (hasGift(have) and "井戸から上がった品を渡すと、なついて、強くなる。" or "里の井戸で、一日に一度、品が上がる。渡すと、なついて、強くなる。") or gave[l.id] and l.name .. "。もう、渡してある。" or can and l.name .. "を、渡してみようか。" or "まだ、水の底。井戸から上がるのを、待とう。")
	withB.t:set(now == pick and "里で待たせる" or "連れて行く")
end
function Otomo.open(id: string?) pick = id or pick; item = nil; draw(); shade.Visible = true; Hud.deal = true; Fx.sound("paper", nil, 0.5) end
function Otomo.close() if shade.Visible then shade.Visible = false; Hud.deal = false; Fx.sound("paper", nil, 0.4, 0.9) end end
-- 右上の札。仲間が一匹でもいれば、どこからでも開ける
local tag = Ink.tab("お供", function() if not Hud.choosing() then Otomo.open((me:GetAttribute("Tomo") or "") ~= "" and me:GetAttribute("Tomo") or nil) end end)
function Otomo.tab(on: boolean, y: number)
	local any = next(O.split(me:GetAttribute("Tomos"))) ~= nil
	tag.Visible, tag.Position = on and any and not Hud.hush, UDim2.new(1, -px(10), 0, px(y))
end
function Otomo.shown(): boolean return shade.Visible end
function Otomo.show(id: string?) item = id; draw() end
for _, k in { "Tomos", "Tomo", "Gave", "Ido" } do me:GetAttributeChangedSignal(k):Connect(function() if shade.Visible then draw() end end) end
return Otomo
