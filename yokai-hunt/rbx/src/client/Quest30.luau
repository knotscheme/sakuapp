--!strict
-- 序章「白い着物」。刀を拾う → 斬る → 溜め → 避ける → 見切る → 奥義 → 白紙の提灯 → 祠。覚える事は、一度に一つ
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Stage = require(Shared.Config), require(Shared.Stage)
local Props, Type = require(script.Parent:WaitForChild("Props")), require(script.Parent:WaitForChild("Type")) :: any
local After = require(script.Parent:WaitForChild("After")) :: any
local Dash = require(script.Parent:WaitForChild("Dash"))
local M = C.M
local rgb = Color3.fromRGB
return function(X: any): any
	local Act, Hud, Fx, State, st, phase = X.Act, X.Hud, X.Fx, X.State, X.st, X.phase
	local D = Stage.data
	local pt = D.pt
	local T = Hud.touch
	local get = function(k: string): any return State:GetAttribute(k) end
	local look = function(id: string) Act:FireServer("look", id) end
	local Q: any = { LOOK = {}, air = 0.38, tint = Color3.new(0.94, 0.99, 1) }
	local function add(name: string, word: string, p: { number }, go: () -> (), when: () -> boolean) table.insert(Q.LOOK, { p[1], p[2], name, go, when, word }) end
	local function tip(s: string, sec: number) Hud.tip(s); task.delay(sec, function() Hud.tip("") end) end
	Hud.exitWord("飛ばす")

	-------------------------------------------------- 落ちている刀
	local katana: { any } = {}
	do
		local o = Props.at(pt.katana[1], pt.katana[2], 0.06)
		local base = CFrame.new(o) * CFrame.Angles(0, 0.9, 0)
		local function bit(size: Vector3, off: CFrame, color: Color3, mat: any)
			local p = Fx.spot(o) :: any
			p.Shape, p.Size, p.Color, p.Material, p.Transparency, p.CFrame = Enum.PartType.Cylinder, size * M, color, mat, 0, base * off
			table.insert(katana, p)
		end
		bit(Vector3.new(0.72, 0.040, 0.040), CFrame.new(0, 0, 0), rgb(22, 20, 24), Enum.Material.SmoothPlastic) -- 鞘
		bit(Vector3.new(0.05, 0.044, 0.044), CFrame.new(-0.35 * M, 0, 0), rgb(120, 100, 62), Enum.Material.Metal) -- 鐺
		bit(Vector3.new(0.012, 0.078, 0.078), CFrame.new(0.368 * M, 0, 0), rgb(92, 82, 60), Enum.Material.Metal) -- 鍔
		bit(Vector3.new(0.25, 0.034, 0.034), CFrame.new(0.50 * M, 0, 0), rgb(52, 48, 52), Enum.Material.Fabric) -- 柄
		local g = Instance.new("PointLight"); g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = rgb(255, 214, 150), 8, 1.2, false, katana[1]
	end
	local flag = Hud.flag(Props.at(pt.katana[1], pt.katana[2], 0.9), "")
	add("刀を拾う", "拾う", pt.katana, function() look("katana") end, function() return get("Step") == "start" end)
	local hidden = false
	local function suude(on: boolean) -- 拾うまでは、腰にも刀が無い
		st.suude = on
		for _, p in katana do p.Transparency = on and 0 or 1 end
		local l = katana[1]:FindFirstChildOfClass("PointLight"); if l then l.Enabled = on end
		local a = X.mine()
		if not a or not on and not hidden then return end
		hidden = on
		local u = a.puppet
		for _, p in u.model:GetDescendants() do if p:IsA("BasePart") and (string.find(p.Name, "^M_Weapon") or string.find(p.Name, "^M_Saya")) then p.Transparency = (on or u.blade ~= nil and u.blade ~= "mumei") and 1 or 0 end end
		for _, q in u.arms or {} do q[1].Transparency = on and 1 or 0 end
	end

	-------------------------------------------------- かがり火
	do
		local o = Fx.spot(Props.at(pt.akari[1], pt.akari[2], 1.16))
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.EmissionDirection = "rbxasset://textures/particles/fire_main.dds", 24, NumberRange.new(0.35, 0.75), NumberRange.new(2.2, 4.2), Enum.NormalId.Top
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(0.35, 1.3), NumberSequenceKeypoint.new(1, 0.2) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightEmission, e.LightInfluence, e.SpreadAngle, e.Parent = ColorSequence.new(rgb(255, 196, 120), rgb(236, 84, 28)), 0.8, 0, Vector2.new(12, 12), o
		local s = Fx.sound("fire", o, 0.5, 1, true)
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 6, 60
	end

	-------------------------------------------------- 六つの提灯。名のある五つは火が消え、白紙の一つだけが灯る
	local hi: { any } = {}
	for i, q in D.hi do
		local c = Props.at(q[1], D.hiY, D.hiZ - 0.36)
		local body: any = nil
		for _, p in X.map:GetChildren() do if p.Name == "LampGlow" and (p.Position - c).Magnitude < 0.45 * M then body = p end end
		local on = q[2] == ""
		if body and not on then body.Material, body.Color = Enum.Material.SmoothPlastic, rgb(112, 104, 92) end -- 火の消えた紙
		local l
		if on then l = Instance.new("PointLight"); l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = rgb(255, 176, 96), 16, 1.6, false, Fx.spot(c) end
		if not on then -- 紙に書いた、縦の名
			local p = Fx.spot(c) :: any
			p.Size, p.CFrame = Vector3.new(0.26, 0.40, 0.01) * M, CFrame.lookAt(Props.at(q[1], D.hiY - 0.19, D.hiZ - 0.36), Props.at(q[1], D.hiY - 3, D.hiZ - 0.36))
			local g = Instance.new("SurfaceGui")
			g.Face, g.SizingMode, g.CanvasSize, g.LightInfluence, g.Brightness, g.Parent = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(130, 200), 0.3, 1, p
			for k, ch in string.split(({ "弥,助", "円,慶", "小,夜", "", "お,絹", "志,乃" })[i], ",") do
				Type.new(g, { ruby = false, font = "b", ink = true, size = 78, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, k * 0.44 - 0.16), color = rgb(20, 14, 12), z = 2 }):set(ch)
			end
		end
		local h = Fx.spot(c) :: any -- 軒から下げる紐
		h.Shape, h.Size, h.Color, h.Material, h.Transparency, h.CFrame = Enum.PartType.Cylinder, Vector3.new(1.72, 0.022, 0.022) * M, rgb(48, 40, 34), Enum.Material.Fabric, 0, CFrame.new(Props.at(q[1], D.hiY, D.hiZ + 0.84)) * CFrame.Angles(0, 0, math.pi / 2)
		hi[i] = { body, l }
		add(on and "白紙の提灯に触れる" or "名のある提灯に触れる", "触れる", pt["hi" .. i], function() look("hi" .. i) end, function() return get("Step") == "hi" end)
	end

	-------------------------------------------------- 語り
	local STEP: { [string]: { string } } = {
		kakeru = { "手に、なじむ。……なぜ、知っている。" },
		mizu = { "傷が、痛む。……腰に、水がある。" },
		mure = { "霧が、濃くなる。……囲まれた。" },
		hi = { "霧が、静かになった。", "門に、提灯が、六つ。" },
		hokora = { "提灯の火が、門の奥を、照らした。" },
		taoreru = { "足が、もう、動かない。" },
	}
	function Q.step(s: string)
		if STEP[s] then Hud.say(STEP[s]) end
		if s == "mure" then Fx.sound("musou", nil, 0.4, 0.8)
		elseif s == "taoreru" then
			Fx.sound("bell", nil, 0.4, 0.5); Fx.sound("rustle", nil, 0.6, 0.7)
			task.delay(2.4, function() if get("Step") == "taoreru" then Hud.veil(0, 2.2) end end)
		end
	end
	local open = 0
	function Q.event(k: string, a: any, b: any)
		if k == "jo_mou" then
			if a == "heavy" then tip(T and "もう一体。今度は「斬」を長く押し、光ったら離す" or "もう一体。今度は左クリックを長く押し、光ったら離す", 4)
			else tip(T and "まだ来る。光っている「奥義」を押す" or "まだ来る。E で、奥義を放つ", 4) end
		elseif k == "jo_dekita" then
			if b then local w = ({ kake = { "風になる", "" }, dodge = { "避けた", "" }, parry = { "見切った", "いまだ、斬り込め" }, drink = { "傷が消えた", "" } } :: any)[a]; Hud.title(w[1], w[2], 1.3); Fx.sound("parry", nil, 0.35, 1.3) end
		elseif k == "jo_hi" then
			if b then Fx.sound("bell", nil, 0.8, 0.8); Fx.sound("creak", nil, 0.5, 0.7); open = 1; Hud.say({ "何も、書かれていない。……わたしと、同じだ。" })
			else Fx.sound("rustle", nil, 0.5, 0.8); Hud.say({ "「" .. D.hi[a][2] .. "」。……この名では、ない。" }) end
		end
	end
	function Q.warp(_c: any) end
	function Q.open()
		Hud.hush = true
		After.play(function() Hud.hush = false; Hud.title("白い着物", "序章　霧の竹林", 3) end, After.MEZAME)
	end
	function Q.win() end

	-------------------------------------------------- 覚える事を、いつも一つだけ
	local GUIDE: { [string]: { string } } = {
		kakeru = { "駆ける", T and "歩きながら、「避」を長く押す" or "歩きながら、Space を長く押す" },
		mizu = { "水を飲む", T and "「水」を押して、傷を癒やす" or "R を押して、水を飲み、傷を癒やす" },
		kiru = { "斬る", T and "「斬」を続けて押す。三太刀目が、いちばん重い" or "左クリックを続けて押す。三太刀目が、いちばん重い" },
		tame = { "溜め斬り", T and "「斬」を長く押して溜め、光ったら離す" or "左クリックを長く押して溜め、光ったら離す" },
		yoke = { "避ける", T and "敵が跳びかかる時に、「避」を押す" or "敵が跳びかかる時に、Space を押す" },
		mikiri = { "見切る", T and "敵が金色に光ったら、「見切」を押す" or "敵が金色に光ったら、F を押す" },
		mure = { "奥義", T and "気が満ちた。「奥義」を押す" or "気が満ちた。E を押す" },
	}
	local function guide(s: string): boolean
		local g = GUIDE[s]
		if g then Hud.guide(g[1], g[2]) end
		return g ~= nil
	end
	function Q.foe(_m: any) if not guide(get("Step") or "") then Hud.guide(nil) end end
	function Q.head(s: string)
		if guide(s) then return end
		if s == "start" then Hud.guide("霧の中", T and "左の指で歩き、灯りの方へ" or "W A S D で歩き、灯りの方へ")
		elseif s == "hi" then Hud.guide("名のない提灯", os.clock() - (st.stepAt or 0) > 15 and "火の灯った、白紙の提灯に触れる" or "自分の提灯は、どれか")
		elseif s == "hokora" then Hud.guide("祠", "門をくぐり、奥へ")
		else Hud.guide(nil) end
	end
	local kakeAt: number? = nil
	local PAD: { [string]: string } = { kakeru = "dodge", mizu = "drink" } -- 教えている間、押すボタンを金に光らせる（ほかの段は、合図が光らせる）
	local lit: any = nil
	local function terasu(s: string?)
		local b = Hud.pad and PAD[s or ""] and Hud.pad[PAD[s or ""]] or nil
		if lit and lit ~= b then lit.ring.ImageColor3, lit.glow.ImageTransparency = lit.was, 1 end
		if b and lit ~= b then b.was = b.ring.ImageColor3 end
		lit = b
		if b then local u = 0.5 + 0.5 * math.sin(os.clock() * 5); b.ring.ImageColor3, b.glow.ImageColor3, b.glow.ImageTransparency = rgb(255, 206, 96), rgb(255, 206, 96), 0.25 + 0.4 * u end
	end
	function Q.frame()
		local s = get("Step")
		flag.set(s == "start" and phase() == "path" and not After.on and "刀" or nil)
		suude(s == "start")
		terasu(s)
		if s == "kakeru" and Dash.on and not After.on then -- 半秒、駆け続けたら覚えた事にする
			kakeAt = kakeAt or os.clock()
			if os.clock() - kakeAt > 0.5 then kakeAt = os.clock() + 1; look("kake") end
		else kakeAt = nil end
		if open > 0 then -- 白紙の火が、明るくなる
			open = math.min(3, open + 0.05)
			local l = hi[D.shiro][2]
			if l then l.Range, l.Brightness = 16 + open * 6, 1.6 + open end
		end
		local slow = get("Yuru") == true -- 敵の動きがゆっくりになっている間は、色も引く
		Q.sat, Q.tint = slow and -0.55 or -0.22, slow and Color3.new(0.88, 0.95, 1) or Color3.new(0.94, 0.99, 1)
	end
	function Q.tick(_r: BasePart, _dt: number) end
	function Q.reset() open = 0 end
	Props.lights(); (Props :: any).lamps()
	return Q
end
