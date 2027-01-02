--!strict
-- 音・火花・土煙・墨・画面の揺れ
local RS, Tween, Debris, SoundService = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("Debris"), game:GetService("SoundService")
local Shared = RS:WaitForChild("Shared")
local Assets = require(Shared.Assets)
local Voice = require(Shared.Voice)
local Stage = require(Shared.Stage)
local Fx = { shake = 0, kick = Vector3.zero }
local holder = Instance.new("Folder")
holder.Name = "Fx"
holder.Parent = workspace
local img = function(n: string): string return "rbxassetid://" .. tostring((Assets.img :: any)[n] or 0) end
local PAPER = img("p_paper")
local SMOKE, SPARK, LEAF, HIT, SLASH = img("p_smoke"), img("p_spark"), img("p_leaf"), img("fx_hit"), img("fx_slash")
local Bank = require(script.Parent:WaitForChild("Sounds")) :: any
-- 音はまとめて、竹林のわずかな響きと、頭を抑える処理を通す
local group = Instance.new("SoundGroup")
group.Name, group.Volume, group.Parent = "World", 1, SoundService
do
	local v = Instance.new("ReverbSoundEffect")
	v.DecayTime, v.Density, v.Diffusion, v.DryLevel, v.WetLevel, v.Parent = 1.5, 0.7, 0.9, 0, -19, group
	local c = Instance.new("CompressorSoundEffect")
	c.Threshold, c.Ratio, c.Attack, c.Release, c.GainMakeup, c.Parent = -14, 4, 0.004, 0.12, 2, group
end
-- 背景の音（流れ続ける風・火・曲）と、台詞の声は、別のまとまりにする。声は、頭を抑える処理や響きに埋もれさせない
local bed = Instance.new("SoundGroup")
bed.Name, bed.Volume, bed.Parent = "Bed", 1, group
local speech = Instance.new("SoundGroup")
speech.Name, speech.Volume, speech.Parent = "Voice", 1.2, SoundService
do
	local e = Instance.new("EqualizerSoundEffect") -- 低い音を少し引き、言葉の聞き取れる高さを足す
	e.LowGain, e.MidGain, e.HighGain, e.Priority, e.Parent = -3, 2, 2.5, 0, speech
	local c = Instance.new("CompressorSoundEffect")
	c.Threshold, c.Ratio, c.Attack, c.Release, c.GainMakeup, c.Priority, c.Parent = -16, 3, 0.005, 0.15, 4, 1, speech
end
Fx.speech = speech
local full, till, low, going = 1, 0, 0, false
local function level() group.Volume, bed.Volume = full * (1 - 0.45 * low), 1 - 0.7 * low end
function Fx.volume(v: number) full = v; speech.Volume = 1.2 * v; level() end
-- 声が続く間（秒）、ほかの音を下げる。0 なら、すぐ戻す
function Fx.talk(sec: number)
	till = sec > 0 and math.max(till, os.clock() + sec) or 0
	if going then return end
	going = true
	task.spawn(function()
		repeat
			local dt = task.wait()
			local want = os.clock() < till and 1 or 0
			low += math.clamp(want - low, -dt / 0.8, dt / 0.2) -- すばやく下げて、ゆっくり戻す
			level()
		until want == 0 and low <= 0
		going = false
	end)
end
local FEATHER, CROW, FOXFIRE = img("p_feather"), img("fx_crow"), img("fx_foxfire")
local rng = Random.new()

local function one(id: any, host: Instance, vol: number, pitch: number, loop: boolean?): Sound
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(type(id) == "number" and id or (Assets.snd :: any)[id] or 0)
	s.Volume, s.PlaybackSpeed, s.Looped, s.SoundGroup = vol, pitch, loop or false, loop and bed or group
	s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 14, 190
	s.Parent = host
	s:Play()
	return s
end
-- 足元の音：里は土、杉寺のお堂と木こりの家は板、ほかは落ち葉と濡れた土
function Fx.floor(p: Vector3): string
	local x, y = -p.X / 3.2, p.Z / 3.2
	if Stage.n == 1 then return x < -30.6 and y < -56 and y > -68 and "step_wood" or "step" end
	if Stage.n == 2 then return y > -62 and "step_wood" or "step" end
	if Stage.n == 4 then return y > -70 and "step_wood" or "step" end
	if Stage.n == 5 then return y > 84.8 and "step_snow" or y > -88 and "step_wood" or "step" end
	if Stage.n == 6 then return y > -60 and y < 17.6 and "step_wood" or "step" end
	if Stage.n == 8 then return (y > -204.2 and y < -193 or y > -172 and y < -120 or y > -76) and "step_wood" or "step" end
	if Stage.n == Stage.raid then return "step_snow" end
	return "step_dirt"
end
local lastPick: { [any]: number } = {}
-- name は Sounds の重ね方。無ければ自作の音をそのまま鳴らす
function Fx.sound(name: string, at: any?, vol: number?, pitch: number?, loop: boolean?): Sound
	local host: Instance = SoundService
	if typeof(at) == "Vector3" then host = Fx.spot(at, 9) elseif typeof(at) == "Instance" then host = at end
	local v, k = vol or 0.8, pitch or 1
	local bank = not loop and (Bank[name] or Bank[name .. "_"])
	if not bank then
		local s = one(name, host, v, k, loop)
		if not loop then Debris:AddItem(s, 9) end
		return s
	end
	local first: Sound
	for i, l in bank do
		local list = l[1]
		local n = rng:NextInteger(1, #list)
		if #list > 1 and lastPick[l] == n then n = n % #list + 1 end -- 同じ音を続けて鳴らさない
		lastPick[l] = n
		local function go()
			local s = one(list[n], host, v * l[2], k * rng:NextNumber(l[3], l[4]))
			Debris:AddItem(s, 9)
			return s
		end
		if l[5] then task.delay(l[5], go) else local s = go(); first = first or s end
	end
	return first
end
-- 台詞の声。at があればその場所から聞こえる
function Fx.voice(n: string, at: any?)
	if not (Assets.snd :: any)["vo_" .. n] then return end
	if Fx.under then Fx.under() end
	local s = one("vo_" .. n, typeof(at) == "Vector3" and Fx.spot(at, 12) or SoundService, (Voice[n] and Voice[n][3] or 1), 1)
	s.RollOffMinDistance = 45
	s.SoundGroup = speech
	Fx.talk((Voice[n] and Voice[n][2] or 5) + 0.3)
	Debris:AddItem(s, 12)
end
-- 嘆きの声。大事な所だけで鳴らし、重ねない。far = 霧の奥から（at があればその方向）
local cry: any = nil
function Fx.under() -- 台詞の間は、下がる
	if cry and cry.Parent then game:GetService("TweenService"):Create(cry, TweenInfo.new(0.5), { Volume = math.min(cry.Volume, 0.22) }):Play() end
end
function Fx.hush(sec: number?)
	local c = cry
	cry = nil
	if not c then return end
	local t = game:GetService("TweenService"):Create(c, TweenInfo.new(sec or 1.5), { Volume = 0 })
	t:Play()
	Debris:AddItem(c, (sec or 1.5) + 0.2)
end
function Fx.wail(vol: number, far: boolean?, at: Vector3?): Sound?
	if cry and cry.Parent and cry.IsPlaying then if far then return nil end; Fx.hush(0.6) end
	local s = one(far and "wail_far" or "wail", at and Fx.spot(at, 14) or SoundService, vol, 1)
	s.RollOffMinDistance = 60
	cry = s
	Debris:AddItem(s, 14)
	return s
end
-- 初めて鳴らす時に遅れないよう、先に取り寄せる
function Fx.preload(): { Instance }
	local seen, out = {}, {}
	for _, bank in Bank do for _, l in bank do for _, id in l[1] do if not seen[id] then
		seen[id] = true
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. tostring(type(id) == "number" and id or (Assets.snd :: any)[id] or 0)
		table.insert(out, s)
	end end end end
	for _, n in { "wail", "wail_far" } do
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. tostring((Assets.snd :: any)[n] or 0)
		table.insert(out, s)
	end
	for n in Voice do
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. tostring((Assets.snd :: any)["vo_" .. n] or 0)
		table.insert(out, s)
	end
	return out
end
function Fx.spot(p: Vector3, life: number?): Part
	local o = Instance.new("Part")
	o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.Transparency, o.Size, o.Position, o.CastShadow = true, false, false, false, 1, Vector3.one * 0.2, p, false
	o.Parent = holder
	if life then Debris:AddItem(o, life) end
	return o
end
-- 石灯籠の中の火：格子の間から見える、小さな炎。k: 灯籠の大きさ。消すのは、親（返す部品）ごと
function Fx.hibukuro(p: Vector3, k: number): Part
	local o = Fx.spot(p)
	local f = Instance.new("Part") -- 火袋の中を明るく満たす芯
	f.Shape, f.Anchored, f.CanCollide, f.CanQuery, f.CanTouch, f.CastShadow = Enum.PartType.Ball, true, false, false, false, false
	f.Size, f.Position, f.Material, f.Color, f.Transparency = Vector3.one * 0.62 * k, p, Enum.Material.Neon, Color3.fromRGB(255, 150, 62), 0.15
	f.Parent = o
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed, e.EmissionDirection = "rbxasset://textures/particles/fire_main.dds", 7, NumberRange.new(0.4, 0.7), NumberRange.new(0.3, 0.6), Enum.NormalId.Top
	e.Size, e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7 * k), NumberSequenceKeypoint.new(1, 0.15 * k) }), NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.4, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Color, e.LightEmission, e.LightInfluence, e.Rotation, e.LockedToPart = ColorSequence.new(Color3.fromRGB(255, 214, 140), Color3.fromRGB(244, 110, 40)), 1, 0, NumberRange.new(-20, 20), true
	e.Parent = o
	return o
end
-- 宙に浮く絵を一枚。at, cell: 絵の中の切り出し, size: 大きさ(stud。横縦), lamp: 灯りの届く先（無ければ灯らない）。set(所, 明るさ, 傾き, 大きさの倍)
function Fx.pic(name: string, at: Vector2, cell: Vector2, size: Vector2, bright: number, lamp: number?, color: Color3?): any
	local o = Fx.spot(Vector3.new(0, -500, 0))
	local g, i = Instance.new("BillboardGui"), Instance.new("ImageLabel")
	g.Size, g.LightInfluence, g.Brightness, g.MaxDistance = UDim2.fromScale(size.X, size.Y), 0, bright, 500
	i.AnchorPoint, i.Position, i.BackgroundTransparency, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 1, UDim2.fromScale(1, 1)
	i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageTransparency = "rbxassetid://" .. tostring((Assets.img :: any)[name] or 0), at, cell, 1
	i.Parent, g.Adornee, g.Parent = g, o, o
	local l: PointLight? = nil
	if lamp then
		local q = Instance.new("PointLight")
		q.Color, q.Range, q.Brightness, q.Shadows, q.Parent = color or Color3.fromRGB(255, 160, 80), lamp, 0, false, o
		l = q
	end
	local s: any = { o = o, g = g, i = i, l = l, at = Vector3.zero, up = 0, cell = cell }
	function s.set(p: Vector3, a: number, tilt: number?, k: number?)
		s.at = p
		o.Position, i.ImageTransparency, i.Rotation = p, 1 - math.clamp(a, 0, 1), tilt or 0
		if k then g.Size = UDim2.fromScale(size.X * k, size.Y * k) end
		if s.up ~= 0 then g.StudsOffsetWorldSpace = Vector3.new(0, s.up * size.Y * (k or 1), 0) end -- 絵の芯を p に合わせる
		if l then l.Brightness = 1.6 * a end
	end
	function s.frame(n: number) n = math.floor(n) % 16; i.ImageRectOffset = Vector2.new(n % 4 * cell.X, n // 4 * cell.Y) end -- 4×4 のコマ
	function s.drop() o:Destroy() end
	return s
end
local seq = function(...): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function burst(p: Vector3, n: number, o: { [string]: any })
	local s = Fx.spot(p, 5)
	local e = Instance.new("ParticleEmitter")
	e.Rate, e.Enabled = 0, false
	for k, v in o do (e :: any)[k] = v end
	if o.Texture == SMOKE then e.FlipbookLayout, e.FlipbookMode = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot end
	e.Parent = s
	e:Emit(n)
end
function Fx.sparks(p: Vector3, k: number?)
	k = k or 1
	burst(p, 34 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.18, 0.55), Speed = NumberRange.new(14, 46), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -70, 0), Drag = 3, Size = seq(0, 1.5, 0.4, 0.9, 1, 0.1), Color = ColorSequence.new(Color3.fromRGB(255, 236, 190), Color3.fromRGB(255, 120, 30)), LightEmission = 1, Brightness = 6, Orientation = Enum.ParticleOrientation.VelocityParallel })
	local s = Fx.spot(p, 0.4)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 190, 110), 22, 7 * k
	l.Parent = s
	Tween:Create(l, TweenInfo.new(0.28), { Brightness = 0 }):Play()
end
-- 血は描かない。斬った所から墨と黒い霧、火の粉が散る
function Fx.ink(p: Vector3, dir: Vector3, k: number?)
	k = k or 1
	burst(p, 16 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.35, 0.9), Speed = NumberRange.new(4, 20), SpreadAngle = Vector2.new(70, 70), Drag = 5, Acceleration = Vector3.new(0, 5, 0) + dir * 12, Size = seq(0, 1.2, 0.4, 3 * k, 1, 4.6 * k), Transparency = seq(0, 0.1, 0.6, 0.35, 1, 0.8), Color = ColorSequence.new(Color3.fromRGB(10, 9, 12)), LightInfluence = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90) })
	burst(p, 9 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.4, 1.1), Speed = NumberRange.new(5, 16), SpreadAngle = Vector2.new(180, 180), Drag = 2, Acceleration = Vector3.new(0, 6, 0), Size = seq(0, 0.7, 1, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 110, 40)), LightEmission = 1, Brightness = 3 })
end
function Fx.dust(p: Vector3, k: number?)
	k = k or 1
	burst(p + Vector3.new(0, 0.3, 0), 18 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.8, 2.0), Speed = NumberRange.new(6 * k, 20 * k), SpreadAngle = Vector2.new(82, 82), Drag = 4, Acceleration = Vector3.new(0, 1.5, 0), Size = seq(0, 2.2, 1, 9 * k), Transparency = seq(0, 0.35, 0.4, 0.6, 1, 0.9), Color = ColorSequence.new(Color3.fromRGB(96, 88, 76)), LightInfluence = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40) })
end
local function bit(name: string): BasePart?
	local m = RS:FindFirstChild("Models")
	local b = m and m:FindFirstChild("Bits")
	local s = b and b:FindFirstChild(name)
	return s and s:Clone() :: BasePart
end
function Fx.rocks(p: Vector3, n: number, k: number)
	for _ = 1, n do
		local r = bit("RockB") or Fx.spot(p)
		local a, s = rng:NextNumber(0, 6.28), rng:NextNumber(0.25, 0.8) * k
		r.Anchored, r.CanCollide, r.CollisionGroup, r.Size, r.Transparency = false, true, "Default", Vector3.new(1.2, 1, 0.8) * s, 0
		r.CFrame = CFrame.new(p + Vector3.new(math.cos(a), 0.8, math.sin(a)) * rng:NextNumber(0.5, 2.5)) * CFrame.Angles(a, a * 2, 0)
		r.Parent = holder
		r.AssemblyLinearVelocity = Vector3.new(math.cos(a) * 14, rng:NextNumber(16, 38), math.sin(a) * 14) * k
		r.AssemblyAngularVelocity = rng:NextUnitVector() * 12
		Debris:AddItem(r, 2.6)
	end
end
-- 地割れ：走る裂け目に沿って、岩がせり上がり、沈む
function Fx.fissure(p: Vector3, dir: Vector3, len: number, speed: number)
	task.spawn(function()
		local side = dir:Cross(Vector3.yAxis)
		for d = 1.5, len, 2.1 do
			local q = p + dir * d + side * rng:NextNumber(-0.7, 0.7)
			local r = bit("RockB") or Fx.spot(q)
			r.Anchored, r.CanCollide, r.Size, r.Transparency = true, false, Vector3.new(rng:NextNumber(1.2, 2.2), rng:NextNumber(2, 3.8), rng:NextNumber(1, 2)), 0
			local cf = CFrame.new(q) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6), rng:NextNumber(-0.5, 0.5))
			r.CFrame = cf - Vector3.new(0, 2.6, 0)
			r.Parent = holder
			Tween:Create(r, TweenInfo.new(0.10, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
			task.delay(0.9, function() Tween:Create(r, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = cf - Vector3.new(0, 4, 0) }):Play() end)
			Debris:AddItem(r, 1.9)
			Fx.dust(q, 0.6)
			task.wait(2.1 / speed)
		end
	end)
end
-- 岩の爪が一本、地から突き上がる。lean: 先の傾く向き（大きいほど倒れる）, h: 高さ(stud), k: 太さの割合
function Fx.claw(p: Vector3, lean: Vector3, h: number, k: number, sec: number)
	local o = bit("Claw") or bit("RockB") or Fx.spot(p)
	o.Anchored, o.CanCollide, o.CanQuery, o.CastShadow, o.Transparency = true, false, false, false, 0
	o.Size = Vector3.new(0.321 * k, 1, 0.545 * (0.5 + 0.5 * k)) * h
	local f = Vector3.new(lean.X, 0, lean.Z)
	local cf = CFrame.lookAt(p, p + (f.Magnitude > 0.01 and f.Unit or Vector3.new(0, 0, -1))) * CFrame.Angles(-math.min(0.9, f.Magnitude * 0.7), 0, 0) * CFrame.new(0, 0.38 * h, -0.07 * h)
	local low = cf * CFrame.new(0, -1.02 * h, 0)
	o.CFrame = low
	o.Parent = holder
	Tween:Create(o, TweenInfo.new(0.09, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
	task.delay(sec, function() if o.Parent then Tween:Create(o, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = low }):Play() end end)
	Debris:AddItem(o, sec + 0.5)
	Fx.dust(p, 0.5)
end
-- 地から生える肋骨。p: 根元, inward: 先の向く方, h: 高さ(stud), k: 太さの割合。set(倒れる角, せり上がり 0〜1)
function Fx.rib(p: Vector3, inward: Vector3, h: number, k: number): any
	local o = bit("Rib") or bit("Claw") or Fx.spot(p)
	o.Anchored, o.CanCollide, o.CanQuery, o.CastShadow, o.Transparency = true, false, false, false, 0
	o.Size = Vector3.new(0.137 * k, 1.13, 0.609) * h
	local base = CFrame.lookAt(p, p + Vector3.new(inward.X, 0, inward.Z))
	local r: any = { o = o }
	function r.set(lean: number, up: number) o.CFrame = base * CFrame.new(0, -1.05 * h * (1 - up), 0) * CFrame.Angles(-lean, 0, 0) * CFrame.new(0, 0.437 * h, -0.19 * h) end
	r.set(0, 0)
	o.Parent = holder
	Debris:AddItem(o, 14)
	return r
end
function Fx.ring(p: Vector3, r: number, sec: number)
	for i = 1, 20 do
		local a = i / 20 * 6.283
		local v = Vector3.new(math.cos(a), 0, math.sin(a))
		task.delay(sec * 0.25, Fx.dust, p + v * r * 0.35, 0.5)
		task.delay(sec * 0.7, Fx.dust, p + v * r * 0.75, 0.6)
	end
end
-- 祓いの後：紙の人形になって舞い上がる
function Fx.papers(p: Vector3, n: number)
	for i = 1, n do
		task.delay(i * 0.018, function()
			local h = bit("Hito0") or Fx.spot(p)
			local a, r = rng:NextNumber(0, 6.28), rng:NextNumber(0.3, 3.4)
			h.Anchored, h.CanCollide, h.Transparency = true, false, 0
			h.Size *= rng:NextNumber(1.1, 2.2)
			local cf = CFrame.new(p + Vector3.new(math.cos(a) * r, rng:NextNumber(0.5, 9), math.sin(a) * r)) * CFrame.Angles(a, a * 3, a * 2)
			h.CFrame = cf
			h.Parent = holder
			local t = rng:NextNumber(3.5, 7)
			Tween:Create(h, TweenInfo.new(t, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { CFrame = cf * CFrame.Angles(a * 2, a * 4, a) + Vector3.new(math.cos(a + 1) * 12, rng:NextNumber(14, 34), math.sin(a + 1) * 12), Transparency = 1 }):Play()
			Debris:AddItem(h, t)
		end)
	end
end
function Fx.trail(len: number, color: Color3, life: number): any
	local p = Fx.spot(Vector3.zero)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Parent, b.Parent = p, p
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1, t.Lifetime, t.MinLength, t.LightInfluence, t.LightEmission = a, b, life, 0.05, 0.4, 0.3
	t.Color, t.Transparency, t.Enabled, t.FaceCamera = ColorSequence.new(color), seq(0, 0.45, 1, 1), false, false
	t.Parent = p
	return { part = p, a = a, b = b, trail = t }
end
function Fx.edge(t: any, a: Vector3, b: Vector3, on: boolean) -- 軌跡を、刃の根元と先へ合わせる
	t.part.CFrame = CFrame.new(a)
	t.b.Position = b - a
	t.trail.Enabled = on
end
-- 一枚の絵を、その場にかざす
local QUAD = { burst = Vector2.new(0, 0), ring = Vector2.new(512, 0), splat = Vector2.new(0, 512), glint = Vector2.new(512, 512) }
local function board(p: Vector3, size: number, life: number, bright: number, top: boolean?): BillboardGui
	local g = Instance.new("BillboardGui")
	g.Size, g.LightInfluence, g.Brightness, g.ClipsDescendants, g.AlwaysOnTop = UDim2.fromScale(size, size), 0, bright, false, top or false
	g.Parent = Fx.spot(p, life)
	return g
end
function Fx.card(p: Vector3, what: string, size: number, rot: number, color: Color3, sec: number, grow: number?, bright: number?, top: boolean?)
	local g = board(p, size * math.max(1, grow or 1), sec + 0.2, bright or 2.4, top)
	local i = Instance.new("ImageLabel")
	local k = 1 / math.max(1, grow or 1)
	i.BackgroundTransparency, i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageColor3 = 1, HIT, (QUAD :: any)[what], Vector2.new(512, 512), color
	i.AnchorPoint, i.Position, i.Rotation, i.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), rot, UDim2.fromScale(k, k)
	i.Parent = g
	Tween:Create(i, TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.fromScale(k * (grow or 1), k * (grow or 1)) }):Play()
	Tween:Create(i, TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { ImageTransparency = 1 }):Play()
end
function Fx.leaves(p: Vector3, dir: Vector3, n: number)
	burst(p, n, { Texture = LEAF, Lifetime = NumberRange.new(0.6, 1.5), Speed = NumberRange.new(4, 17), SpreadAngle = Vector2.new(75, 75), Drag = 2.4, Acceleration = Vector3.new(0, -9, 0) + dir * 16, Size = seq(0, 0.75, 0.8, 0.7, 1, 0), LightInfluence = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-420, 420) })
end
-- 当たり：閃き、墨のしぶき、火の粉、輪
function Fx.impact(p: Vector3, dir: Vector3, k: number, hot: Color3)
	Fx.card(p, "burst", 4.6 * k, rng:NextNumber(0, 360), hot, 0.13 + 0.05 * k, 1.5, 4, true)
	Fx.card(p, "glint", 9 * k, rng:NextNumber(-35, 35), Color3.new(1, 1, 1), 0.16, 1.2, 3, true)
	Fx.card(p + dir * 0.6, "splat", 4.2 * k, math.deg(math.atan2(-dir.Y, dir.X)) + rng:NextNumber(-30, 30), Color3.fromRGB(8, 6, 8), 0.42, 1.7, 1)
	if k > 1.15 then Fx.card(p, "ring", 5 * k, 0, hot, 0.3, 2.4, 1.6) end
	Fx.sparks(p, 0.45 * k)
	Fx.ink(p, dir, k)
end
-- 斬撃：墨の筆跡の上を、刃の光が走り抜ける
-- cf: 中心と向き, tilt: 傾き(度) 0=横 90=縦, r: 大きさ, w: 厚み, back: 右から左へ走る
function Fx.slash(cf: CFrame, tilt: number, r: number, w: number, color: Color3, sec: number, back: boolean?, ink: Color3?, core: Color3?, tex: string?)
	if tex and Fx.paint and string.sub(tex, 1, 7) == "fx_ken_" then Fx.paint(cf, string.sub(tex, 8), tilt, r, sec, back) return end -- 伝説の刀は、色つきの絵のまま
	local pic = tex and img(tex) or SLASH
	local g = board(cf.Position + cf.LookVector * 0.9, r * 2.1, sec + 0.5, 2.6)
	local hold = Instance.new("Frame")
	hold.BackgroundTransparency, hold.Size, hold.AnchorPoint, hold.Position, hold.Rotation = 1, UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), -tilt
	hold.Parent = g
	local tall = 0.5 * math.clamp(0.42 + w * 0.09, 0.45, 0.95)
	local function layer(y: number, c: Color3, a: number, k: number, z: number): any
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Image, i.ImageRectOffset, i.ImageRectSize, i.ImageColor3, i.ImageTransparency, i.ZIndex = 1, pic, Vector2.new(back and 1024 or 0, y), Vector2.new(back and -1024 or 1024, 512), c, a, z
		i.AnchorPoint, i.Position, i.Size = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.5 + tall * 0.35), UDim2.fromScale(k, tall * k)
		i.Parent = hold
		local u = Instance.new("UIGradient")
		u.Transparency = NumberSequence.new(1)
		u.Parent = i
		return u
	end
	local L = { { layer(512, ink or Color3.fromRGB(9, 8, 11), 0.12, 1.0, 1), 1.7 }, { layer(0, color, 0.25, 1.05, 2), 1.15 }, { layer(0, core or Color3.new(1, 1, 1), tex and 0.35 or 0, 1.0, 3), 0.85 } }
	task.spawn(function()
		local t = 0
		while t < sec * 1.8 do
			t += task.wait()
			local head = (t / (sec * 0.38)) * 1.25
			for _, l in L do
				local gone = math.max(0, (t - sec * 0.3 * l[2]) / (sec * 0.75 * l[2]))
				local k = {}
				for i = 0, 10 do
					local u = i / 10
					local s = back and 1 - u or u
					local v = s > head and 1 or math.clamp((s - head + 0.12) / 0.12, 0, 1) * 0.4 + math.clamp(gone * 1.7 - s * 0.7, 0, 1)
					k[i + 1] = NumberSequenceKeypoint.new(u, math.clamp(v, 0, 1))
				end
				l[1].Transparency = NumberSequence.new(k)
			end
		end
		g:Destroy()
	end)
end
-- 刀ごとの散り物。paper=紙片 soot=煤 rain=油紙と雨粒 wind=葉と風 ember=火の粉と土
function Fx.motes(kind: string?, p: Vector3, dir: Vector3, k: number)
	if kind == "paper" or kind == "rain" then
		local oil = kind == "rain"
		burst(p, 9 * k, { Texture = PAPER, Lifetime = NumberRange.new(0.7, 1.7), Speed = NumberRange.new(5, 19), SpreadAngle = Vector2.new(70, 70), Drag = 3.2, Acceleration = Vector3.new(0, oil and -13 or -3.5, 0) + dir * 9, Size = seq(0, oil and 0.7 or 0.55, 0.75, oil and 0.6 or 0.5, 1, 0), Transparency = seq(0, 0, 0.7, 0.1, 1, 1), LightInfluence = 0.7, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-520, 520), Color = ColorSequence.new(oil and Color3.fromRGB(196, 92, 40) or Color3.fromRGB(240, 236, 226), oil and Color3.fromRGB(84, 34, 18) or Color3.fromRGB(176, 180, 184)) })
		if oil then burst(p + Vector3.new(0, 7, 0), 16 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(1, 5), SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -120, 0), Size = seq(0, 1.1, 1, 0.8), Transparency = seq(0, 0.35, 1, 1), LightInfluence = 0.3, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(176, 196, 206)) }) end
	elseif kind == "soot" then
		burst(p, 9 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(2, 9), SpreadAngle = Vector2.new(60, 60), Drag = 3, Acceleration = dir * 7, Size = seq(0, 0.8, 1, 3.4 * k), Transparency = seq(0, 0.25, 0.5, 0.45, 1, 1), LightInfluence = 0.4, Color = ColorSequence.new(Color3.fromRGB(20, 12, 13), Color3.fromRGB(58, 14, 14)) })
	elseif kind == "wind" then
		Fx.leaves(p, dir, 6 * k)
		burst(p, 8 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.16, 0.34), Speed = NumberRange.new(24, 52), SpreadAngle = Vector2.new(46, 46), Drag = 2, Acceleration = dir * 40, Size = seq(0, 0.2, 0.4, 1.5, 1, 0), Transparency = seq(0, 0.5, 1, 1), LightEmission = 0.8, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(190, 230, 255)) })
	elseif kind == "ash" then -- 燃え残りの灰。青白く、ゆっくり昇って消える
		burst(p, 7 * k, { Texture = PAPER, Lifetime = NumberRange.new(1.0, 2.2), Speed = NumberRange.new(0.6, 2.6), SpreadAngle = Vector2.new(180, 180), Drag = 1.2, Acceleration = Vector3.new(0, 2.2, 0), Size = seq(0, 0.05, 0.3, 0.16, 1, 0), Transparency = seq(0, 0.2, 0.7, 0.4, 1, 1), LightEmission = 0.5, LightInfluence = 0.2, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Color = ColorSequence.new(Color3.fromRGB(214, 232, 240), Color3.fromRGB(110, 128, 138)) })
	elseif kind == "ember" then
		Fx.sparks(p, 0.35 * k)
		burst(p, 9 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(4, 15), SpreadAngle = Vector2.new(180, 180), Drag = 1.6, Acceleration = Vector3.new(0, 7, 0), Size = seq(0, 0.6, 1, 0), LightEmission = 1, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 120, 40), Color3.fromRGB(120, 12, 8)) })
	elseif kind == "feather" then -- 黒い羽。大きく散って、揺れながら落ちる
		burst(p, 7 * k, { Texture = FEATHER, Lifetime = NumberRange.new(0.9, 2.3), Speed = NumberRange.new(5, 20), SpreadAngle = Vector2.new(75, 75), Drag = 3.4, Acceleration = Vector3.new(0, -5, 0) + dir * 9, Size = seq(0, 1.5, 0.75, 1.3, 1, 0.9), Transparency = seq(0, 0, 0.7, 0.05, 1, 1), LightInfluence = 0.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-210, 210), Color = ColorSequence.new(Color3.fromRGB(64, 54, 92), Color3.fromRGB(22, 19, 34)) })
		burst(p, 5 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.2, 0.45), Speed = NumberRange.new(14, 34), SpreadAngle = Vector2.new(60, 60), Drag = 3, Acceleration = dir * 20, Size = seq(0, 0.2, 0.4, 0.9, 1, 0), LightEmission = 0.9, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(172, 136, 255)) })
	elseif kind == "gale" then -- 山の風。土煙と落ち葉と、白い筋
		Fx.leaves(p, dir, 5 * k)
		burst(p, 5 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.4, 0.95), Speed = NumberRange.new(9, 26), SpreadAngle = Vector2.new(50, 50), Drag = 3, Acceleration = dir * 30 + Vector3.new(0, 5, 0), Size = seq(0, 0.8, 1, 4.6), Transparency = seq(0, 0.5, 0.5, 0.7, 1, 1), LightInfluence = 0.7, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-180, 180), Color = ColorSequence.new(Color3.fromRGB(190, 172, 134), Color3.fromRGB(92, 82, 64)) })
		burst(p, 6 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.18, 0.36), Speed = NumberRange.new(26, 60), SpreadAngle = Vector2.new(40, 40), Drag = 2, Acceleration = dir * 46, Size = seq(0, 0.3, 0.4, 1.8, 1, 0), Transparency = seq(0, 0.4, 1, 1), LightEmission = 0.6, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 232, 186)) })
	elseif kind == "water" then -- 飛沫。弧を描いて落ちる
		burst(p, 20 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.35, 0.85), Speed = NumberRange.new(8, 30), SpreadAngle = Vector2.new(62, 62), Drag = 0.8, Acceleration = Vector3.new(0, -62, 0) + dir * 16, Size = seq(0, 0.6, 1, 0.12), Transparency = seq(0, 0.1, 0.8, 0.35, 1, 1), LightEmission = 0.45, LightInfluence = 0.35, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(222, 255, 248), Color3.fromRGB(96, 196, 186)) })
		burst(p, 4 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(3, 12), SpreadAngle = Vector2.new(70, 70), Drag = 3, Size = seq(0, 0.9, 1, 3.8), Transparency = seq(0, 0.55, 1, 1), LightInfluence = 0.6, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(Color3.fromRGB(190, 228, 222)) })
	elseif kind == "foxfire" then -- 青白い狐火。揺れながら昇って、ほどける
		burst(p, 6 * k, { Texture = FOXFIRE, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookStartRandom = true, Lifetime = NumberRange.new(0.35, 0.85), Speed = NumberRange.new(3, 13), SpreadAngle = Vector2.new(75, 75), Drag = 2.6, Acceleration = Vector3.new(0, 7, 0) + dir * 5, Size = seq(0, 0.5, 0.25, 1.3, 1, 0.2), Transparency = seq(0, 0.15, 0.6, 0.35, 1, 1), LightEmission = 0.9, LightInfluence = 0 })
		burst(p, 7 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.4, 1.0), Speed = NumberRange.new(5, 17), SpreadAngle = Vector2.new(180, 180), Drag = 1.8, Acceleration = Vector3.new(0, 6, 0), Size = seq(0, 0.45, 1, 0), LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(226, 252, 255), Color3.fromRGB(90, 190, 240)) })
	elseif kind == "silk" then -- 切れた白い糸が、ゆっくり舞い落ちる。赤い火花がまじる
		burst(p, 9 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.7, 1.6), Speed = NumberRange.new(4, 16), SpreadAngle = Vector2.new(180, 180), Drag = 3.4, Acceleration = Vector3.new(0, -5, 0) + dir * 5, Size = seq(0, 0.7, 0.6, 0.6, 1, 0), Squash = seq(0, 2.6, 1, 2.6), Transparency = seq(0, 0.1, 0.7, 0.35, 1, 1), LightEmission = 0.55, LightInfluence = 0.1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Color = ColorSequence.new(Color3.fromRGB(250, 246, 240)) })
		burst(p, 6 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(6, 20), SpreadAngle = Vector2.new(180, 180), Drag = 2.2, Size = seq(0, 0.42, 1, 0), LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(255, 150, 120), Color3.fromRGB(220, 24, 24)) })
	elseif kind == "hana" then -- 凍った花びらが回りながら落ち、氷の粒が光る
		burst(p, 6 * k, { Texture = img("p_hanabira"), Lifetime = NumberRange.new(0.7, 1.6), Speed = NumberRange.new(5, 17), SpreadAngle = Vector2.new(180, 180), Drag = 2.8, Acceleration = Vector3.new(0, -9, 0) + dir * 8, Size = seq(0, 0.5, 0.15, 0.62, 0.8, 0.55, 1, 0.2), Transparency = seq(0, 0, 0.8, 0.1, 1, 1), LightEmission = 0, LightInfluence = 0.5, Brightness = 1.3, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260) })
		burst(p, 9 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.3, 0.8), Speed = NumberRange.new(9, 28), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Acceleration = Vector3.new(0, -22, 0) + dir * 9, Size = seq(0, 0.5, 0.6, 0.3, 1, 0), LightEmission = 0.9, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(240, 250, 255), Color3.fromRGB(150, 204, 246)) })
	elseif kind == "venom" then -- 糸を引いて滴る毒
		burst(p, 12 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.5, 1.15), Speed = NumberRange.new(5, 19), SpreadAngle = Vector2.new(80, 80), Drag = 1.2, Acceleration = Vector3.new(0, -30, 0) + dir * 8, Size = seq(0, 0.85, 0.6, 0.6, 1, 0.1), Transparency = seq(0, 0, 0.8, 0.2, 1, 1), LightEmission = 0.8, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(214, 255, 96), Color3.fromRGB(84, 132, 24)) })
		burst(p, 4 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.6, 1.3), Speed = NumberRange.new(2, 8), SpreadAngle = Vector2.new(180, 180), Drag = 2, Size = seq(0, 0.8, 1, 3.6), Transparency = seq(0, 0.35, 0.5, 0.55, 1, 1), LightInfluence = 0.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Color = ColorSequence.new(Color3.fromRGB(124, 158, 46), Color3.fromRGB(30, 26, 38)) })
	end
end
-- 広がる輪。水の波紋・風の輪・蜘蛛の糸。turn: 傾き（無ければ水平）
function Fx.hoop(p: Vector3, r0: number, r1: number, sec: number, w: number, color: Color3, turn: CFrame?, dark: boolean?)
	local h = Fx.spot(p, sec + 0.2)
	h.CFrame = CFrame.new(p) * (turn or CFrame.identity)
	local side = CFrame.Angles(0, -math.pi / 2, 0)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.CFrame, b.CFrame = CFrame.new(r0, 0, 0) * side, CFrame.new(-r0, 0, 0) * side
	a.Parent, b.Parent = h, h
	local t = TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for s = -1, 1, 2 do
		local m = Instance.new("Beam")
		m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments, m.Width0, m.Width1 = a, b, true, 26, w, w
		m.CurveSize0, m.CurveSize1 = s * r0 * 4 / 3, -s * r0 * 4 / 3
		m.LightEmission, m.LightInfluence, m.Color, m.Transparency, m.Parent = dark and 0 or 0.9, 0, ColorSequence.new(color), NumberSequence.new(0.1), h
		Tween:Create(m, t, { CurveSize0 = s * r1 * 4 / 3, CurveSize1 = -s * r1 * 4 / 3, Width0 = 0, Width1 = 0 }):Play()
	end
	Tween:Create(a, t, { Position = Vector3.new(r1, 0, 0) }):Play()
	Tween:Create(b, t, { Position = Vector3.new(-r1, 0, 0) }):Play()
end
-- 突き：一直線に伸びる水の筋と、突き抜けた波紋
function Fx.thrust(a: Vector3, dir: Vector3, len: number, w: number, hot: Color3, core: Color3, ink: Color3)
	local b = a + dir * len
	Fx.streak(a - dir * 1.5, b + dir * 1.5, w * 1.9, ink, 0.3, true)
	Fx.streak(a - dir, b + dir * 2.5, w * 1.2, hot, 0.26); Fx.streak(a, b + dir * 3.5, w * 0.45, core, 0.2)
	for i = 1, 3 do task.delay(i * 0.035, function() local p = a + dir * len * (0.25 + i * 0.27); Fx.hoop(p, 0.25, 1.0 + i * 0.55, 0.3, 0.16, i == 3 and core or hot, CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(math.pi / 2, 0, 0)) end) end
end
-- 鴉：一羽ずつ羽ばたいて飛び去る影
local birds: { any } = {}
local function fly(p: Vector3, v: Vector3, size: number, life: number)
	if #birds > 46 then return end
	local g = board(p, size, life + 0.1, 1)
	g.LightInfluence = 0.25
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency, i.Image, i.ImageColor3, i.Size, i.ImageTransparency = 1, CROW, Color3.fromRGB(15, 12, 22), UDim2.fromScale(1, 1), 1
	i.Parent = g
	table.insert(birds, { host = g.Parent, i = i, p = p, v = v, t = 0, life = life, off = rng:NextNumber(0, 16), rate = rng:NextNumber(26, 36), sway = rng:NextNumber(-1, 1) })
	if #birds > 1 then return end
	task.spawn(function()
		while #birds > 0 do
			local dt = math.min(task.wait(), 0.1)
			local right = workspace.CurrentCamera.CFrame.RightVector
			for n = #birds, 1, -1 do
				local b = birds[n]
				b.t += dt
				if b.t > b.life or not b.i.Parent then table.remove(birds, n) continue end
				b.v += (Vector3.new(0, 7, 0) + b.v:Cross(Vector3.yAxis) * b.sway) * dt
				b.p += b.v * dt
				b.host.Position = b.p
				local f = math.floor(b.off + b.t * b.rate) % 16
				local left = b.v:Dot(right) < 0
				b.i.ImageRectOffset, b.i.ImageRectSize = Vector2.new(f % 4 * 256 + (left and 256 or 0), f // 4 * 256), Vector2.new(left and -256 or 256, 256)
				b.i.Rotation = math.clamp(b.v.Y / math.max(6, b.v.Magnitude) * 40, -35, 35) * (left and 1 or -1)
				b.i.ImageTransparency = math.max(1 - b.t / 0.08, (b.t - b.life * 0.6) / (b.life * 0.4), 0)
			end
		end
	end)
end
-- dir があればその向きへ、無ければ四方へ
function Fx.crows(p: Vector3, n: number, dir: Vector3?, k: number?)
	for i = 1, n do
		local a = i / n * 6.283 + rng:NextNumber(-0.4, 0.4)
		local out = Vector3.new(math.cos(a), rng:NextNumber(0.1, 0.7), math.sin(a))
		fly(p + out * rng:NextNumber(0.3, 1.6), (dir and dir * 1.6 + out * 0.6 or out) * rng:NextNumber(16, 30) * (k or 1), rng:NextNumber(3.0, 4.8), rng:NextNumber(0.7, 1.25))
	end
end
-- 節のある脚：腰から膝へ、膝から地へ突き立つ
function Fx.leg(hub: Vector3, foot: Vector3, w: number, hot: Color3, ink: Color3, sec: number)
	local out = (foot - hub) * Vector3.new(1, 0, 1)
	local knee = hub + out * 0.62 + Vector3.new(0, math.max(2.5, (hub.Y - foot.Y) * 0.45), 0)
	Fx.streak(hub, knee, w * 1.5, ink, sec, true); Fx.streak(knee, foot, w * 1.3, ink, sec, true)
	Fx.streak(hub, knee, w * 0.35, hot, sec * 0.9); Fx.streak(knee, foot, w * 0.45, hot, sec * 0.9)
	Fx.motes("venom", foot, Vector3.yAxis, 0.35)
end
-- 地に張る蜘蛛の巣
function Fx.web(p: Vector3, r: number, hot: Color3, sec: number)
	local at = function(i: number, d: number): Vector3 local a = i / 8 * 6.283 + 0.2; return p + Vector3.new(math.cos(a) * d, 0.25, math.sin(a) * d) end
	for i = 1, 8 do Fx.streak(p + Vector3.new(0, 0.25, 0), at(i, r * 1.1), 0.22, hot, sec) end
	for k = 1, 4 do task.delay(k * 0.04, function() for i = 1, 8 do local d = r * k / 4; local a, b = at(i, d), at(i + 1, d); local m = (a + b) / 2 + (p - (a + b) / 2) * 0.14; Fx.streak(a, m, 0.13, hot, sec); Fx.streak(m, b, 0.13, hot, sec) end end) end
end
-- 竜巻：土煙と葉が、渦を巻いて昇る
function Fx.twister(p: Vector3, r: number, h: number, color: Color3, sec: number)
	task.spawn(function()
		for i = 0, 26 do
			local u = i / 26
			for s = 0, 1 do
				local a, b = i * 0.8 + s * math.pi, i * 0.8 + s * math.pi + 1.1
				local d = r * (0.35 + 0.75 * u)
				local q, z = p + Vector3.new(math.cos(a) * d, h * u, math.sin(a) * d), p + Vector3.new(math.cos(b) * d, h * u + 0.8, math.sin(b) * d)
				Fx.streak(q, z, 0.5 + 0.5 * u, color, 0.34)
				if i % 2 == s then Fx.motes("gale", q, (z - q).Unit, 0.5) end
			end
			task.wait(sec / 26)
		end
	end)
end
-- 地割れから噴き上がる火。根元は明るく、上へいくほど墨になる
function Fx.geyser(p: Vector3, k: number, hot: Color3, deep: Color3)
	burst(p, 15, { Texture = SMOKE, Lifetime = NumberRange.new(0.3, 0.75), Speed = NumberRange.new(14 * k, 34 * k), SpreadAngle = Vector2.new(9, 9), EmissionDirection = Enum.NormalId.Top, Drag = 2.4, Acceleration = Vector3.new(0, 10, 0), Size = seq(0, 0.7 * k, 0.4, 2.3 * k, 1, 3.4 * k), Transparency = seq(0, 0.05, 0.45, 0.35, 1, 1), LightEmission = 0.85, LightInfluence = 0, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Color = ColorSequence.new(hot, deep) })
	burst(p, 9, { Texture = SPARK, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(18 * k, 46 * k), SpreadAngle = Vector2.new(16, 16), EmissionDirection = Enum.NormalId.Top, Drag = 1.6, Acceleration = Vector3.new(0, -34, 0), Size = seq(0, 0.32, 1, 0), LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(hot, deep) })
	burst(p, 6, { Texture = SMOKE, Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(6 * k, 15 * k), SpreadAngle = Vector2.new(14, 14), EmissionDirection = Enum.NormalId.Top, Drag = 1.8, Size = seq(0, 1.2 * k, 1, 4.6 * k), Transparency = seq(0, 0.6, 0.4, 0.55, 1, 1), LightEmission = 0, LightInfluence = 0.4, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(deep, Color3.new(0, 0, 0)) })
end
-- 突風：白い筋と葉が、地を這って走り抜ける
function Fx.gust(p: Vector3, dir: Vector3, len: number, speed: number)
	task.spawn(function()
		local side = dir:Cross(Vector3.yAxis)
		for d = 1.5, len, 3.4 do
			local q = p + dir * d + side * rng:NextNumber(-0.8, 0.8)
			Fx.streak(q - dir * 5 + Vector3.new(0, rng:NextNumber(-1.2, 1.6), 0), q + dir * 4, 0.34, Color3.fromRGB(214, 224, 222), 0.24)
			Fx.streak(q - dir * 3 + side * 1.2, q + dir * 5 + side * 0.6, 0.2, Color3.fromRGB(170, 186, 188), 0.3)
			burst(q - Vector3.new(0, 1.6, 0), 4, { Texture = SMOKE, Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(60, 60), Drag = 3, Acceleration = dir * 26 + Vector3.new(0, 6, 0), Size = seq(0, 1.4, 1, 5), Transparency = seq(0, 0.55, 1, 1), LightInfluence = 0.8, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160), Color = ColorSequence.new(Color3.fromRGB(150, 156, 152)) })
			Fx.leaves(q, dir, 3)
			task.wait(3.4 / speed)
		end
	end)
end
-- 音の波：地面を走る、薄い輪
function Fx.wave(p: Vector3, r: number, sec: number)
	for i = 1, 14 do
		local a = i / 14 * 6.283
		local v = Vector3.new(math.cos(a), 0, math.sin(a))
		for k = 1, 3 do task.delay(sec * k / 3, function() Fx.streak(p + v * r * k / 3 + Vector3.new(0, 0.5, 0) - v:Cross(Vector3.yAxis) * r * k * 0.07, p + v * r * k / 3 + Vector3.new(0, 0.5, 0) + v:Cross(Vector3.yAxis) * r * k * 0.07, 0.16, Color3.fromRGB(206, 184, 130), 0.3) end) end
	end
end
-- 水しぶき：柱が立ち、粒が落ちる
function Fx.splash(p: Vector3, k: number)
	burst(p, 26 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.45, 0.95), Speed = NumberRange.new(10 * k, 30 * k), SpreadAngle = Vector2.new(48, 48), EmissionDirection = Enum.NormalId.Top, Drag = 0.6, Acceleration = Vector3.new(0, -64, 0), Size = seq(0, 0.5, 1, 0.12), Transparency = seq(0, 0.25, 0.8, 0.5, 1, 1), LightInfluence = 0.7, LightEmission = 0.1, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(196, 212, 210)) })
	burst(p, 7 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(5 * k, 15 * k), SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Top, Drag = 3, Acceleration = Vector3.new(0, -12, 0), Size = seq(0, 1.2, 1, 4.2 * k), Transparency = seq(0, 0.45, 1, 1), LightInfluence = 0.9, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(Color3.fromRGB(176, 192, 190)) })
end
-- 地を走る水。広い物は、せり上がった海の壁になる。len・w・speed は stud
function Fx.surge(p: Vector3, dir: Vector3, len: number, speed: number, w: number)
	local big = w > 4
	local sec = len / speed
	if big then
		for i = 1, 3 do -- 三枚の水の背を、少しずつ遅らせて重ねる
			local q = Instance.new("Part")
			q.Shape, q.Material, q.Color, q.Transparency = Enum.PartType.Cylinder, Enum.Material.Glass, i == 1 and Color3.fromRGB(58, 86, 92) or Color3.fromRGB(26, 44, 52), 0.25 + 0.12 * i
			q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
			local h = w * (0.95 - 0.16 * i)
			local face = CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(0, 0, 0)
			q.Size = Vector3.new(w * 2, h, h)
			q.CFrame = face + p - dir * (i * 1.6) - Vector3.new(0, h * 0.6, 0)
			q.Parent = holder
			Debris:AddItem(q, sec + 1)
			Tween:Create(q, TweenInfo.new(sec, Enum.EasingStyle.Linear), { CFrame = face + p + dir * (len - i * 1.6) - Vector3.new(0, h * 0.12, 0) }):Play()
			task.delay(sec, function() Tween:Create(q, TweenInfo.new(0.6), { Transparency = 1, CFrame = face + p + dir * (len + 3) - Vector3.new(0, h, 0) }):Play() end)
		end
	end
	task.spawn(function()
		local side = dir:Cross(Vector3.yAxis)
		local step = big and 3.6 or 2.6
		for d = 1.2, len, step do
			if big then for k = -1, 1 do Fx.splash(p + dir * d + side * w * 0.72 * k + Vector3.new(0, w * 0.35, 0), 0.8) end
			else Fx.splash(p + dir * d + Vector3.new(0, 0.6, 0), 0.5); Fx.streak(p + dir * (d - 2) + Vector3.new(0, 1.8, 0), p + dir * (d + 2.4) + Vector3.new(0, 1.3, 0), 0.5, Color3.fromRGB(176, 204, 206), 0.2) end
			task.wait(step / speed)
		end
	end)
end
-- 潮渦：warn 秒かけて口が開き、hold 秒、噛み続ける
function Fx.whirl(p: Vector3, r: number, warn: number, hold: number)
	local sea = Color3.fromRGB(150, 186, 190)
	for i = 0, math.floor(warn / 0.22) do -- 外から内へ、縮んでいく輪
		task.delay(i * 0.22, Fx.hoop, p + Vector3.new(0, 0.35, 0), r * 1.05, r * 0.25, 0.5, 0.35, sea)
	end
	task.spawn(function()
		local t0, a = os.clock(), 0
		while os.clock() - t0 < warn + hold do
			local u = math.min(1, (os.clock() - t0) / warn)
			a += 0.55
			for k = 0, 2 do
				local b = a + k * 2.094
				local q = p + Vector3.new(math.cos(b), 0.15, math.sin(b)) * r * (0.35 + 0.55 * u)
				local n = p + Vector3.new(math.cos(b + 0.7), 0.15, math.sin(b + 0.7)) * r * (0.28 + 0.5 * u)
				Fx.streak(q, n, 0.35, sea, 0.3)
				if u >= 1 then Fx.splash(q, 0.55) end
			end
			task.wait(0.09)
		end
	end)
end
-- 毒の霧。濁った緑が、向きに沿って流れる
local VENOM, VDEEP = Color3.fromRGB(112, 128, 52), Color3.fromRGB(30, 34, 20)
function Fx.spray(p: Vector3, dir: Vector3, k: number)
	burst(p, 5, { Texture = SMOKE, Lifetime = NumberRange.new(0.5, 1.0), Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(180, 180), Drag = 1.4, Acceleration = dir * 62 * k, Size = seq(0, 0.8, 1, 5.2 * k), Transparency = seq(0, 0.25, 0.6, 0.5, 1, 1), LightInfluence = 0.7, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Color = ColorSequence.new(VENOM, VDEEP) })
	burst(p, 5, { Texture = SPARK, Lifetime = NumberRange.new(0.4, 0.9), Speed = NumberRange.new(4, 10), SpreadAngle = Vector2.new(60, 60), Drag = 0.8, Acceleration = dir * 56 * k - Vector3.new(0, 18, 0), Size = seq(0, 0.45, 1, 0.1), LightInfluence = 0.5, Color = ColorSequence.new(VENOM) })
end
function Fx.venom(p: Vector3, r: number, sec: number) -- 地に溜まって、煙る
	for i = 0, math.floor(sec / 0.16) do
		task.delay(i * 0.16, function()
			local a, d = rng:NextNumber(0, 6.28), r * math.sqrt(rng:NextNumber())
			burst(p + Vector3.new(math.cos(a) * d, 0.3, math.sin(a) * d), 4, { Texture = SMOKE, Lifetime = NumberRange.new(0.7, 1.3), Speed = NumberRange.new(1, 4), SpreadAngle = Vector2.new(50, 50), EmissionDirection = Enum.NormalId.Top, Drag = 1.5, Size = seq(0, 1, 1, 4.4), Transparency = seq(0, 0.35, 1, 1), LightInfluence = 0.7, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(VENOM, VDEEP) })
		end)
	end
end
-- 地から噴き上がる泥
function Fx.mudhand(p: Vector3, r: number)
	Fx.sound("splash", p, 0.9, 0.7)
	for i = 1, 7 do
		local a = i / 7 * 6.283
		burst(p + Vector3.new(math.cos(a) * r * 0.6, 0.1, math.sin(a) * r * 0.6), 9, { Texture = SMOKE, Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(9, 22), SpreadAngle = Vector2.new(10, 10), EmissionDirection = Enum.NormalId.Top, Drag = 2, Acceleration = Vector3.new(0, -44, 0), Size = seq(0, 0.7, 1, 1.9), Transparency = seq(0, 0.05, 0.7, 0.2, 1, 1), LightInfluence = 1, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(Color3.fromRGB(58, 48, 36), Color3.fromRGB(26, 22, 18)) })
	end
end
-- 藁しべ。軽く跳ね、回りながら落ちる
function Fx.straw(p: Vector3, k: number)
	burst(p, 14 * k, { Texture = LEAF, Lifetime = NumberRange.new(0.6, 1.3), Speed = NumberRange.new(6, 20), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Acceleration = Vector3.new(0, -26, 0), Size = seq(0, 0.34, 0.8, 0.3, 1, 0), Squash = NumberSequence.new(1.6), Transparency = seq(0, 0, 0.8, 0.1, 1, 1), LightInfluence = 1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-420, 420), Color = ColorSequence.new(Color3.fromRGB(206, 178, 118), Color3.fromRGB(150, 122, 76)) })
end
-- 赤い糸が、斬り口から刀へ吸い込まれる。to: いまの刀の位置を返す
function Fx.drain(p: Vector3, to: () -> Vector3, n: number)
	local h = Fx.spot(Vector3.zero, 0.8)
	h.CFrame = CFrame.identity
	local L = {}
	for i = 1, n do
		local a, b, m = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.Parent, b.Parent = h, h
		m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments, m.Width0, m.Width1 = a, b, true, 14, 0.14, 0.05
		m.Color, m.LightInfluence, m.LightEmission, m.Transparency = ColorSequence.new(Color3.fromRGB(206, 18, 26), Color3.fromRGB(70, 4, 10)), 0, 0.4, NumberSequence.new(0.05)
		m.CurveSize0, m.CurveSize1, m.Parent = rng:NextNumber(-7, 7), rng:NextNumber(-7, 7), h
		a.CFrame = CFrame.new(p + rng:NextUnitVector() * 0.8) * CFrame.Angles(0, 0, rng:NextNumber(0, 6.28))
		b.CFrame = a.CFrame
		L[i] = { a, b, m, rng:NextNumber(0, 0.12) }
	end
	task.spawn(function()
		local t = 0
		while t < 0.62 and h.Parent do
			t += task.wait()
			local q = to()
			for _, l in L do
				local u, v = math.clamp((t - l[4]) / 0.2, 0, 1), math.clamp((t - l[4] - 0.16) / 0.3, 0, 1)
				local o = l[1].CFrame.Rotation
				l[2].CFrame = o + p:Lerp(q, u)
				l[1].CFrame = o + p:Lerp(q, v * v)
			end
		end
		h:Destroy()
	end)
end
-- 溜め：光の粒が刀へ集まり、足元の葉が浮く。段が上がるほど明るく、音は高くなる
local HEAT = { [0] = Color3.fromRGB(190, 205, 215), Color3.fromRGB(255, 246, 226), Color3.fromRGB(255, 196, 92), Color3.fromRGB(255, 96, 48) }
Fx.heat = HEAT
function Fx.charge(): any
	local p = Fx.spot(Vector3.zero)
	p.Size = Vector3.new(11, 7, 11)
	local e, f = Instance.new("ParticleEmitter"), Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed, e.LightEmission, e.Brightness, e.LightInfluence = SPARK, 40, NumberRange.new(0.28, 0.4), NumberRange.new(13, 19), 1, 4, 0
	e.Shape, e.ShapeInOut, e.ShapeStyle, e.Orientation = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeInOut.Inward, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleOrientation.VelocityParallel
	e.Size, e.Transparency = seq(0, 0.2, 0.7, 1.1, 1, 0), seq(0, 1, 0.3, 0.2, 1, 0)
	f.Texture, f.Rate, f.Lifetime, f.Speed, f.Acceleration, f.LightInfluence, f.Rotation, f.RotSpeed = LEAF, 9, NumberRange.new(0.8, 1.4), NumberRange.new(0, 1), Vector3.new(0, 7, 0), 1, NumberRange.new(0, 360), NumberRange.new(-200, 200)
	f.Size, f.Shape, f.ShapeStyle = seq(0, 0.6, 1, 0), Enum.ParticleEmitterShape.Cylinder, Enum.ParticleEmitterShapeStyle.Volume
	e.Parent, f.Parent = p, p
	local at = Instance.new("Attachment")
	at.Parent = p
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Parent = 15, 0, at
	local s = Fx.sound("charge", p, 0, 0.8, true)
	local o: any = { part = p, alive = true, e = e, f = f, l = l }
	function o.set(pos: Vector3, tip: Vector3, v: number, lv: number)
		p.Position = pos
		at.Position = tip - pos
		e.Color, e.Rate = ColorSequence.new(HEAT[lv]), 35 + 55 * v + 25 * lv
		f.Rate = 6 + 10 * lv
		l.Color, l.Brightness = HEAT[lv], 0.6 + 1.6 * v + lv * 1.2
		s.Volume, s.PlaybackSpeed = 0.18 + 0.4 * v, 0.75 + 0.75 * v
	end
	function o.stop()
		if not o.alive then return end
		o.alive = false
		e.Enabled, f.Enabled = false, false
		s:Stop()
		Tween:Create(l, TweenInfo.new(0.12), { Brightness = 0 }):Play()
		Debris:AddItem(p, 1.5)
	end
	return o
end
-- 斬り口に走る、まっすぐな光
function Fx.streak(a: Vector3, b: Vector3, w: number, color: Color3, sec: number, dark: boolean?)
	local p = Fx.spot(Vector3.zero, sec + 0.2)
	p.CFrame = CFrame.identity
	local at = {}
	for i, q in { a, a:Lerp(b, 0.5), b } do at[i] = Instance.new("Attachment"); at[i].Position = q; at[i].Parent = p end
	for i = 1, 2 do
		local m = Instance.new("Beam")
		m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments = at[i], at[i + 1], true, 1
		m.LightEmission, m.LightInfluence, m.Color, m.Transparency = dark and 0 or 1, 0, ColorSequence.new(color), NumberSequence.new(0.05)
		m.Width0, m.Width1 = i == 1 and 0 or w, i == 1 and w or 0
		m.Parent = p
		Tween:Create(m, TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Width0 = 0, Width1 = 0 }):Play()
	end
end
-- 張りつめた糸。端まで同じ細さで残り、最後にふっと消える
function Fx.string(a: Vector3, b: Vector3, w: number, color: Color3, sec: number)
	local p = Fx.spot(Vector3.zero, sec + 0.2)
	p.CFrame = CFrame.identity
	local u, v = Instance.new("Attachment"), Instance.new("Attachment")
	u.Position, v.Position, u.Parent, v.Parent = a, a, p, p
	local m = Instance.new("Beam")
	m.Attachment0, m.Attachment1, m.FaceCamera, m.Segments, m.Width0, m.Width1 = u, v, true, 1, w, w
	m.LightEmission, m.LightInfluence, m.Color, m.Transparency, m.Parent = 0.9, 0, ColorSequence.new(color), NumberSequence.new(0.08), p
	Tween:Create(v, TweenInfo.new(math.min(0.09, sec * 0.4), Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = b }):Play()
	Tween:Create(m, TweenInfo.new(sec, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Width0 = 0, Width1 = 0 }):Play()
end
-- 無双の間、体から立ちのぼる気
function Fx.aura(host: BasePart, color: Color3?, deep: Color3?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.FlipbookLayout, e.FlipbookMode = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
	e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = SMOKE, 26, NumberRange.new(0.4, 0.9), NumberRange.new(3, 9), Vector2.new(18, 18)
	e.Color, e.LightEmission, e.LightInfluence = ColorSequence.new(color or Color3.fromRGB(255, 96, 60), deep or Color3.fromRGB(120, 10, 10)), 0.9, 0
	e.Size, e.Transparency = seq(0, 2, 1, 4.5), seq(0, 1, 0.2, 0.6, 1, 0.9)
	e.Parent = host
	return e
end
-- 舞い上がる火の粉。host の広さから湧く
function Fx.embers(host: BasePart, color: Color3, rate: number): ParticleEmitter
	local s = Instance.new("ParticleEmitter")
	s.Texture, s.Rate, s.Lifetime, s.Speed, s.SpreadAngle = SPARK, rate, NumberRange.new(0.8, 1.8), NumberRange.new(3, 9), Vector2.new(35, 35)
	s.Color, s.LightEmission, s.LightInfluence, s.Brightness = ColorSequence.new(color), 1, 0, 3
	s.Size, s.Acceleration, s.Drag, s.Orientation = seq(0, 0.45, 1, 0), Vector3.new(0, 5, 0), 1, Enum.ParticleOrientation.VelocityParallel
	s.Parent = host
	return s
end
-- 静かに舞い落ちる雪。host の広さから湧く
function Fx.snow(host: BasePart, size: Vector3, rate: number): ParticleEmitter
	host.Size = size
	local s = Instance.new("ParticleEmitter")
	s.Texture, s.Rate, s.Lifetime, s.Speed, s.EmissionDirection, s.SpreadAngle = SPARK, rate, NumberRange.new(5, 8), NumberRange.new(2.4, 4.6), Enum.NormalId.Bottom, Vector2.new(24, 24)
	s.Color, s.LightEmission, s.LightInfluence, s.Brightness = ColorSequence.new(Color3.fromRGB(232, 240, 248)), 0.35, 0.4, 1.2
	s.Size, s.Transparency, s.Acceleration, s.Shape, s.ShapeStyle = seq(0, 0.13, 0.5, 0.17, 1, 0.1), seq(0, 1, 0.1, 0.15, 0.85, 0.25, 1, 1), Vector3.new(0.35, -0.2, 0.2), Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	s.Parent = host
	return s
end
-- 吐き出す炎。芯は明るい黄、外は朱、先は煤になって消える
function Fx.flame(p: Vector3, dir: Vector3, k: number)
	burst(p, 6, { Texture = SMOKE, Lifetime = NumberRange.new(0.28, 0.6), Speed = NumberRange.new(1, 5), SpreadAngle = Vector2.new(180, 180), Drag = 1.6, Acceleration = dir * 74 * k + Vector3.new(0, 6, 0), Size = seq(0, 0.6 * k, 0.6, 2.7 * k, 1, 3.6 * k), Transparency = seq(0, 0.1, 0.5, 0.35, 1, 1), LightEmission = 0.95, LightInfluence = 0, Brightness = 2.2, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 226, 150)), ColorSequenceKeypoint.new(0.3, Color3.fromRGB(255, 128, 44)), ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 26, 10)) }) })
	burst(p, 5, { Texture = SPARK, Lifetime = NumberRange.new(0.35, 0.8), Speed = NumberRange.new(3, 12), SpreadAngle = Vector2.new(60, 60), Drag = 1, Acceleration = dir * 60 * k + Vector3.new(0, 8, 0), Size = seq(0, 0.4, 1, 0), LightEmission = 1, LightInfluence = 0, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 190, 90)) })
end
-- 地に残って燃える、わだちの火
function Fx.scorch(p: Vector3, k: number)
	burst(p + Vector3.new(0, 0.2, 0), 7, { Texture = SMOKE, Lifetime = NumberRange.new(0.45, 1.0), Speed = NumberRange.new(3 * k, 9 * k), SpreadAngle = Vector2.new(16, 16), EmissionDirection = Enum.NormalId.Top, Drag = 2, Size = seq(0, 1.4 * k, 0.3, 1.9 * k, 1, 0.3), Transparency = seq(0, 0.15, 0.6, 0.35, 1, 1), LightEmission = 0.95, LightInfluence = 0, Brightness = 2, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 130)), ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 110, 36)), ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 20, 8)) }) })
	burst(p, 4, { Texture = SPARK, Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(5, 15), SpreadAngle = Vector2.new(40, 40), EmissionDirection = Enum.NormalId.Top, Drag = 1.4, Size = seq(0, 0.4, 1, 0), LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(255, 170, 76)) })
end
-- 氷の花：地から、透きとおる結晶が束になって突き出し、割れて散る
local ICE, ICEHOT = Color3.fromRGB(176, 214, 240), Color3.fromRGB(226, 244, 255)
function Fx.bloom(p: Vector3, k: number, sec: number?)
	sec = sec or 0.9
	for i = 1, 5 do
		local r = bit("RockB") or Fx.spot(p)
		for _, o in r:GetChildren() do o:Destroy() end
		local a = i / 5 * 6.283 + rng:NextNumber(-0.4, 0.4)
		local h = (i == 1 and 4.4 or rng:NextNumber(2.2, 3.4)) * k
		r.Anchored, r.CanCollide, r.CastShadow, r.Material, r.Color, r.Transparency, r.Reflectance = true, false, false, Enum.Material.Glass, i % 2 == 0 and ICE or ICEHOT, 0.28, 0.08
		r.Size = Vector3.new(0.62 * k, h, 0.5 * k)
		local lean = i == 1 and rng:NextNumber(-0.12, 0.12) or rng:NextNumber(0.35, 0.62)
		local cf = CFrame.new(p) * CFrame.Angles(0, a, 0) * CFrame.Angles(lean, 0, 0) * CFrame.new(0, h * 0.36, 0)
		r.CFrame = cf * CFrame.new(0, -h, 0)
		r.Parent = holder
		Tween:Create(r, TweenInfo.new(0.09 + i * 0.012, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = cf }):Play()
		task.delay(sec :: number, function() Tween:Create(r, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1, Size = Vector3.new(0.1, h * 0.9, 0.1) }):Play() end)
		Debris:AddItem(r, (sec :: number) + 0.4)
	end
	local g = Fx.spot(p + Vector3.new(0, 1, 0), 0.7)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = ICE, 13 * k, 2.6, g
	Tween:Create(l, TweenInfo.new(0.6), { Brightness = 0 }):Play()
	Fx.chill(p + Vector3.new(0, 0.8, 0), k)
end
-- 宙に咲く氷の椿。sec のあと、ひとりでに消える。stop(true) で砕け散る
function Fx.hana(p: Vector3, size: number, rot: number, sec: number): any
	local g = board(p, size * 1.35, sec + 0.4, 1.15)
	local o: any = { at = p, on = true }
	local function pic(id: string, k: number, clear: number): ImageLabel
		local i = Instance.new("ImageLabel")
		i.BackgroundTransparency, i.Image, i.AnchorPoint, i.Position, i.ImageTransparency = 1, id, Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), clear
		i.Size, i.Rotation, i.Parent = UDim2.fromScale(0.08, 0.08), rot - 70, g
		Tween:Create(i, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromScale(k, k), Rotation = rot }):Play()
		return i
	end
	local halo = pic(HIT, 1, 0.55)
	halo.ImageRectOffset, halo.ImageRectSize, halo.ImageColor3, halo.ZIndex = QUAD.burst, Vector2.new(512, 512), ICE, 0
	local a = pic(img("fx_hana"), 0.72, 0)
	Fx.chill(p, 0.25 + size * 0.05)
	function o.stop(crash: boolean?)
		if not o.on then return end
		o.on = false
		if not g.Parent then return end
		local t = TweenInfo.new(crash and 0.12 or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Tween:Create(halo, t, { ImageTransparency = 1 }):Play()
		Tween:Create(a, t, { ImageTransparency = 1, Size = UDim2.fromScale(crash and 0.98 or 0.6, crash and 0.98 or 0.6) }):Play()
		if crash then Fx.motes("hana", p, Vector3.yAxis * 0.4, 0.45 + size * 0.09) end
		Debris:AddItem(g.Parent, 0.35)
	end
	task.delay(sec, o.stop)
	return o
end
-- 冷気と、細かな氷の粒
function Fx.chill(p: Vector3, k: number, dir: Vector3?)
	burst(p, 5 * k, { Texture = SMOKE, Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Acceleration = (dir or Vector3.zero) * 12 + Vector3.new(0, -2, 0), Size = seq(0, 0.7 * k, 1, 3.4 * k), Transparency = seq(0, 0.55, 0.5, 0.75, 1, 1), LightEmission = 0.35, LightInfluence = 0.5, Rotation = NumberRange.new(0, 360), Color = ColorSequence.new(ICEHOT, ICE) })
	burst(p, 9 * k, { Texture = SPARK, Lifetime = NumberRange.new(0.4, 1.1), Speed = NumberRange.new(5, 18), SpreadAngle = Vector2.new(180, 180), Drag = 2.4, Acceleration = (dir or Vector3.zero) * 9 + Vector3.new(0, -12, 0), Size = seq(0, 0.34, 0.6, 0.24, 1, 0), LightEmission = 0.8, LightInfluence = 0.1, Color = ColorSequence.new(ICEHOT, ICE) })
end
-- 地を走る霜の筋。通った所に、氷の花が咲いていく
function Fx.frost(p: Vector3, dir: Vector3, len: number, speed: number, k: number)
	task.spawn(function()
		local side = dir:Cross(Vector3.yAxis)
		for d = 2.2, len, 2.6 do
			Fx.bloom(p + dir * d + side * rng:NextNumber(-0.4, 0.4), k * (0.6 + 0.4 * d / len), 0.55)
			Fx.sound("kin", p + dir * d, 0.12, 1.5 + rng:NextNumber(0, 0.4))
			task.wait(2.6 / speed)
		end
	end)
end
-- 妖怪の最期：青い炎に包まれ、足元から燃えて消える。points: 炎の立つ所を返す
function Fx.burn(model: Instance, points: () -> { Vector3 }, size: number, sec: number)
	local blue, deep = Color3.fromRGB(120, 196, 255), Color3.fromRGB(28, 60, 214)
	local g = Instance.new("Highlight")
	g.FillColor, g.FillTransparency, g.OutlineColor, g.OutlineTransparency, g.DepthMode = Color3.fromRGB(120, 180, 255), 1, Color3.fromRGB(176, 226, 255), 1, Enum.HighlightDepthMode.Occluded
	g.Parent = model
	Tween:Create(g, TweenInfo.new(0.3), { FillTransparency = 0.82, OutlineTransparency = 0.35 }):Play() -- 濃く塗ると、暗い所で青いベタ塗りに見える
	local fires = {}
	for i, q in points() do
		local p = Fx.spot(q, sec + 2)
		p.Size = Vector3.one * size
		local e = Instance.new("ParticleEmitter")
		e.FlipbookLayout, e.FlipbookMode = Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = SMOKE, 34, NumberRange.new(0.45, 0.95), NumberRange.new(3 * size, 7 * size), Vector2.new(14, 14)
		e.Color, e.LightEmission, e.LightInfluence, e.Brightness = ColorSequence.new(blue, deep), 1, 0, 3
		e.Size, e.Transparency = seq(0, 1.3 * size, 0.3, 1.9 * size, 1, 0.3), seq(0, 0.7, 0.2, 0.15, 1, 1)
		e.Acceleration, e.Rotation, e.EmissionDirection = Vector3.new(0, 7, 0), NumberRange.new(-25, 25), Enum.NormalId.Top
		e.Parent = p
		local s = Instance.new("ParticleEmitter") -- 舞い上がる火の粉
		s.Texture, s.Rate, s.Lifetime, s.Speed, s.SpreadAngle = SPARK, 12, NumberRange.new(0.8, 1.9), NumberRange.new(4, 11), Vector2.new(35, 35)
		s.Color, s.LightEmission, s.LightInfluence, s.Brightness = ColorSequence.new(blue), 1, 0, 4
		s.Size, s.Acceleration, s.Drag, s.Orientation = seq(0, 0.5, 1, 0), Vector3.new(0, 5, 0), 1, Enum.ParticleOrientation.VelocityParallel
		s.Parent = p
		fires[i] = { p, e, s }
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = Color3.fromRGB(96, 160, 255), 13 + 7 * size, 0, fires[1][1]
	Tween:Create(l, TweenInfo.new(0.3), { Brightness = 4 }):Play()
	Fx.sound("soul", fires[1][1], 0.8, size > 1.5 and 0.75 or 1.1)
	local bits: { any } = {}
	for _, p in model:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then table.insert(bits, p) end end
	task.spawn(function()
		local t = 0
		while t < sec and model.Parent do
			t += task.wait()
			local u = math.clamp((t / sec - 0.42) / 0.5, 0, 1)
			for i, q in points() do if fires[i] then fires[i][1].Position = q end end
			for _, p in bits do p.Transparency = u end
			if u > 0 then g.FillTransparency, g.OutlineTransparency = 0.82 + 0.18 * u, 0.35 + 0.65 * u end
		end
		for _, p in bits do p.Transparency = 1; for _, o in p:GetChildren() do if o:IsA("SurfaceAppearance") then o.Parent = nil end end end
		for _, f in fires do f[2].Enabled, f[3].Enabled = false, false end
		Tween:Create(l, TweenInfo.new(0.6), { Brightness = 0 }):Play()
		g:Destroy()
	end)
end
Fx.zoom = 0
-- 画面の重い傾き（度）。縦, 横, 回り。すぐに戻る
Fx.tilt = Vector3.zero
function Fx.kick(x: number, y: number, z: number) Fx.tilt += Vector3.new(x, y, z) end
-- スマホや手元の機器を震わせる
local pulse: { [boolean]: any } = {}
function Fx.haptic(big: boolean)
	pcall(function()
		if not pulse[big] then
			local h = Instance.new("HapticEffect") :: any
			h.Type = big and (Enum :: any).HapticEffectType.GameplayExplosion or (Enum :: any).HapticEffectType.GameplayCollision
			h.Parent = workspace
			pulse[big] = h
		end
		pulse[big]:Play()
	end)
end
function Fx.hit(k: number) Fx.shake = math.max(Fx.shake, k); Fx.zoom = math.max(Fx.zoom, k * 4.5) end
return Fx
