--!strict
-- 正月の討伐「大獅子」。雪の参道を上り、雲の上の山頂で。獅子が弱るほど夜が明け、祓うと初日が昇る
local RS, Lighting, Tween = game:GetService("ReplicatedStorage"), game:GetService("Lighting"), game:GetService("TweenService")
local Shared = RS:WaitForChild("Shared")
local C, Stage, Assets = require(Shared.Config), require(Shared.Stage), require(Shared.Assets)
local Props = require(script.Parent:WaitForChild("Props"))
local M = C.M
local rgb = Color3.fromRGB
-- 夜明けの段。{ 進み, 時刻, 明るさ, 部屋の光, 外の光, 霧の色, 影の色, 霧の濃さ, 画面の色 }
local SKY: { any } = {
	{ 0.00, 4.60, 2.2, rgb(81, 93, 127), rgb(136, 158, 214), rgb(92, 108, 140), rgb(34, 42, 66), 0.30, rgb(222, 232, 255) },
	{ 0.35, 5.35, 2.2, rgb(93, 96, 132), rgb(162, 165, 216), rgb(120, 118, 152), rgb(66, 52, 82), 0.30, rgb(232, 232, 252) },
	{ 0.65, 5.80, 2.4, rgb(111, 97, 113), rgb(192, 165, 184), rgb(178, 138, 136), rgb(136, 74, 66), 0.29, rgb(250, 236, 236) },
	{ 0.85, 6.02, 2.5, rgb(125, 103, 98), rgb(211, 173, 154), rgb(222, 164, 124), rgb(196, 96, 58), 0.20, rgb(255, 240, 226) },
	{ 1.00, 6.35, 3.0, rgb(136, 116, 101), rgb(225, 189, 155), rgb(250, 206, 150), rgb(232, 134, 74), 0.06, rgb(255, 244, 226) },
}
return function(X: any): any
	local Hud, Fx, State, st, phase = X.Hud, X.Fx, X.State, X.st, X.phase
	local pt = Stage.data.pt
	local get = function(k: string): any return State:GetAttribute(k) end
	local Q: any = { LOOK = {}, air = SKY[1][8], tint = SKY[1][9] }
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: any
	local sky = Lighting:FindFirstChildOfClass("Sky") or Instance.new("Sky")
	sky.SunAngularSize, sky.MoonAngularSize, sky.StarCount, sky.Parent = 0, 0, 2600, Lighting -- 陽は、鳥居の真ん中へ自分で昇らせる

	-------------------------------------------------- 初日：大鳥居の向こう、雲の海から
	local FAR = 300
	local function disc(name: string, size: number, z: number, tall: number?): (Part, any)
		local o = Fx.spot(Vector3.zero)
		local b = Instance.new("BillboardGui")
		b.Size, b.LightInfluence, b.AlwaysOnTop, b.MaxDistance, b.Brightness = UDim2.fromScale(size, tall or size), 0, false, 0, 1.6
		b.Parent = o
		local i = Instance.new("ImageLabel")
		i.Size, i.BackgroundTransparency, i.Image, i.ImageTransparency, i.ZIndex, i.Parent = UDim2.fromScale(1, 1), 1, "rbxassetid://" .. tostring((Assets.img :: any)[name] or 0), 1, z, b
		return o, i
	end
	local halo, haloI = disc("fx_hinode_halo", 200 * M, 1)
	local sun, sunI = disc("fx_hinode", 52 * M, 2)
	local glow, glowI = disc("fx_asayake", 760 * M, 0, 250 * M) -- 空いちめんの朝焼け
	local dawn, want, boost = 0, 0, 0 -- いまの明るさ, 向かう先, 祓った後の昇り
	local function paint(d: number)
		local a, b = SKY[1], SKY[1]
		for i = 1, #SKY - 1 do if d >= SKY[i][1] then a, b = SKY[i], SKY[i + 1] end end
		local u = math.clamp((d - a[1]) / math.max(0.001, b[1] - a[1]), 0, 1)
		local mix = function(i: number): any return type(a[i]) == "number" and a[i] + (b[i] - a[i]) * u or a[i]:Lerp(b[i], u) end
		Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = mix(2), mix(3), mix(4), mix(5)
		if air then air.Color, air.Decay = mix(6), mix(7) end
		Q.air, Q.tint = mix(8), mix(9)
		sky.StarCount = math.floor(2600 * math.clamp(1 - d / 0.6, 0, 1))
		-- 陽の高さ：雲の下から、祓うと鳥居の笠木の下まで
		local top = Stage.h(0)
		local z = top - 34 + 20 * d + 45 * boost
		sun.Position, halo.Position, glow.Position = Props.at(0, FAR, z), Props.at(0, FAR + 6, z), Props.at(0, FAR + 14, top - 14 + 10 * d + 12 * boost)
		sunI.ImageTransparency = 1 - math.clamp((d - 0.86) / 0.1, 0, 1) -- 陽そのものは、祓ってから
		haloI.ImageTransparency = 1 - math.clamp((d - 0.4) / 0.5, 0, 1) * (0.45 + 0.5 * boost)
		glowI.ImageTransparency = 1 - math.clamp((d - 0.15) / 0.7, 0, 1) * 0.9
		Q.sat = -0.22 + 0.3 * math.clamp((d - 0.5) / 0.5, 0, 1)
	end

	-------------------------------------------------- 降る雪
	local cloud = Fx.spot(Vector3.zero)
	cloud.Size = Vector3.new(90, 1, 90)
	local snow = Instance.new("ParticleEmitter")
	snow.Texture, snow.Rate, snow.Lifetime, snow.Speed = "rbxasset://textures/particles/sparkles_main.dds", Hud.touch and 45 or 90, NumberRange.new(5, 7), NumberRange.new(5, 8)
	snow.EmissionDirection, snow.SpreadAngle, snow.Acceleration, snow.Drag = Enum.NormalId.Bottom, Vector2.new(25, 25), Vector3.new(1.5, 0, -1), 0.1
	snow.Size, snow.Transparency, snow.LightEmission, snow.LightInfluence = NumberSequence.new(0.22, 0.14), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.25), NumberSequenceKeypoint.new(0.85, 0.35), NumberSequenceKeypoint.new(1, 1) }), 0.1, 0.8
	snow.Color, snow.RotSpeed, snow.Parent = ColorSequence.new(rgb(236, 242, 252)), NumberRange.new(-60, 60), cloud
	local wind = Fx.sound("wind_low", nil, 0.16, 0.9, true)

	-------------------------------------------------- 途中の言葉
	function Q.warp(_c: any) end
	function Q.step(_s: string) end
	function Q.event(_k: string) end
	function Q.open()
		task.delay(5, function() if phase() == "path" and get("Step") == "start" then Hud.tip("雪の参道の、先に。山が、ひとつ動いた") end end)
		task.delay(10, function() Hud.tip("") end)
	end
	function Q.head(s: string)
		if s == "start" then Hud.guide("雪の参道", "石段を上り、山頂へ向かう") else Hud.guide(nil) end
	end
	function Q.goal(_x: number, y: number): { number }?
		if get("Step") ~= "start" then return nil end
		return y < -56 and { pt.gate[1], pt.gate[2] } or { pt.top[1], pt.top[2] }
	end
	-- 向き合っている間：いま何を斬るか。慣れたら（二度倒したら）出さない
	local told, was = 0, false
	function Q.foe(m: any)
		local on = X.Mobs.lion.felled(m)
		if was and not on then told += 1 end
		was = on
		if told >= 2 then Hud.guide(nil)
		elseif on then Hud.guide("いまだ", "下りてきた顔を斬る")
		else Hud.guide("大獅子", "脚を斬り、体勢を崩す。倒れた顔に、深く入る") end
	end

	-------------------------------------------------- 毎コマ
	local lastAt = os.clock()
	local raged, lit = false, false
	function Q.frame()
		local dt = math.min(0.1, os.clock() - lastAt)
		lastAt = os.clock()
		local over = phase() == "win"
		for _, m in X.Mobs.list do
			if m.def.giant then
				local k = 1 - m.hp / math.max(1, m.o:GetAttribute("Max") or 1)
				want = math.max(want, 0.86 * k)
				if m.o:GetAttribute("Rage") and not raged then raged = true; Hud.title("夜明けが近い", "獅子が、荒れ狂う", 2.6) end
				if m.def.breath == nil and m.ray and not lit then -- 初めての光線の時だけ、避け方を教える
					lit = true
					Hud.tip("口に光が集まっている。横へ走るか、懐へ飛びこめ"); task.delay(4, function() Hud.tip("") end)
				end
			end
		end
		if over then want = 1; boost = math.min(1, boost + dt / 6) end
		dawn += (want - dawn) * math.min(1, dt * (over and 0.8 or 0.5))
		paint(dawn)
		local c = workspace.CurrentCamera.CFrame
		cloud.CFrame = CFrame.new(c.Position + Vector3.new(0, 26, 0) + c.LookVector * Vector3.new(1, 0, 1) * 22)
		snow.Rate = (Hud.touch and 45 or 90) * (1 - 0.8 * dawn)
	end
	function Q.tick(_r: BasePart, _dt: number) wind.Volume = 0.16 end

	-------------------------------------------------- 祓い終えて：初日の出
	local at0: number? = nil
	function Q.win()
		at0 = os.clock()
		Hud.quiet(true)
		Hud.scene(true)
		if air then air.Density = 0.1 end
		Fx.sound("sho", nil, 0.7)
		task.delay(4.6, function() Hud.title("初日の出", "厄は、祓われた", 3) end) -- 先に、陽だけを見せる
		task.wait(9)
		Hud.quiet(false)
		task.delay(1.4, Hud.scene, false)
	end
	-- 山頂から、大鳥居と陽を見る
	function Q.shot(_dt: number): CFrame?
		if not at0 or phase() ~= "win" then return nil end
		local u = math.clamp((os.clock() - at0) / 9, 0, 1)
		u = u * u * (3 - 2 * u)
		local h = Stage.h(0)
		return CFrame.lookAt(Props.at(-1.2 + 1.2 * u, 6 + 4 * u, h + 2.2 + 1.6 * u), Props.at(0, 60, h + 13 + 5 * u))
	end
	function Q.reset() dawn, want, boost, at0, raged, was, told = 0, 0, 0, nil, false, false, 0; paint(0) end
	Props.lights()
	paint(0)
	local _ = st, Tween
	return Q
end
