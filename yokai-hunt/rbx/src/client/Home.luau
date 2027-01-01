--!strict
-- 陽子編のホーム「霧の校舎の宿直室」。里と同じサーバーの、遠い所に建つ。里の祠と、校舎の裏の祠がつながる
-- 自分がどちらにいるかは、立っている場所だけで決まる（落ちて里へ戻された時も、迷わない）
local RS, Players, Lighting = game:GetService("ReplicatedStorage"), game:GetService("Players"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local C, Rules, Set, Stage = require(Shared.Config), require(Shared.Rules), require(Shared.Set) :: any, require(Shared.Stage)
local M = C.M
local me = Players.LocalPlayer
local Home = { on = false, live = false, look = {} :: { any }, far = 300 }
function Home.newest(): number local n = Stage.yo1; for _, k in Stage.yoko do if Stage.open(k, me:GetAttribute("Cleared"), me:GetAttribute("Admin")) then n = k end end; return n end -- 開いている、いちばん新しい陽子編の章
function Home.may(): boolean return Home.live and Stage.open(Stage.yo1, me:GetAttribute("Cleared"), me:GetAttribute("Admin")) end
function Home.sense(_r: BasePart?): boolean return false end -- 里と校舎を行き来した時だけ true
function Home.step(_dt: number, _away: boolean, _busy: boolean, _near: boolean) end
function Home.go(_there: boolean) end
function Home.floor(_v: Vector3): number return 0 end
function Home.keep(x: number, y: number, _m: number): (number, number) return x, y end
if not (C :: any).yo1 then return Home end
local function komori(Fx: any) -- ラジオの子守唄（三章の後）
	local K = require(game:GetService("ReplicatedStorage").Shared.Kyoku) :: any
	local A = require(game:GetService("ReplicatedStorage").Shared.Assets) :: any
	local pf = A.sounds and A.sounds.pf and "pf" or "suzu"
	task.spawn(function() for _, q in K.UTA do if q[1] > 0 then Fx.sound(pf, nil, pf == "pf" and 0.3 or 0.12, K.TAKASA[q[1]] * 0.75) end; task.wait(q[2] * 0.5) end end)
end

local D = require(Shared.Stage22) :: any
local PT = D.pt
Home.live = true
Home.gate = PT.to
local function at(x: number, y: number, z: number): Vector3 return Vector3.new(-x, z, y) * M end
-- 歩ける所。壁や棚は当たりで止まるので、ここは大きく囲むだけ
Home.path = { clear = { { 0, 396, 5 } }, corr = { { 3.6, 396, 3.6, 420, 6.4 }, { 0, 431.6, 0, 433, 7.4 } } }
Home.solid = D.solid
function Home.keep(x: number, y: number, m: number): (number, number) return Rules.keep(Home.path, x, y, m) end
function Home.floor(v: Vector3): number -- 畳の間は、一段高い
	local x, y = -v.X / M, v.Z / M
	return x > 4.7 and x < 9.1 and y > 400 and y < 404.5 and 0.34 * M or 0
end
function Home.wood(v: Vector3): boolean return v.Z / M < 424.3 end

---------------------------------------------------------------- 空気。校舎にいる間だけ、夜にする
local NIGHT = 22
local day: any = nil
local function sky(on: boolean)
	local air = Lighting:FindFirstChildOfClass("Atmosphere") :: any
	local tone = Lighting:FindFirstChild("Color") :: any
	if not air or on == (day ~= nil) then return end
	if on then
		day = { air = {}, sky = {} }
		for _, k in { "Density", "Offset", "Color", "Decay", "Glare", "Haze" } do day.air[k] = air[k] end
		for _, k in { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient" } do day.sky[k] = (Lighting :: any)[k] end
		Set.sky(air, Lighting, NIGHT)
		if tone then day.con = tone.Contrast; tone.Contrast = 0.03 end -- 濃さを強めたままだと、夜は暗い所が真っ黒に潰れる
	else
		if tone and day.con then tone.Contrast = day.con end
		for k, v in day.air do air[k] = v end
		for k, v in day.sky do (Lighting :: any)[k] = v end
		day = nil
	end
end

function Home.start(x: any) -- { Hud, Fx, puff, gate, irai, Gear, Tome, Book }
	local Hud, Fx = x.Hud, x.Fx
	local stove: PointLight
	for i, l in D.light do
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows = i == 1 and Color3.fromRGB(255, 120, 52) or Color3.fromRGB(255, 186, 112), l[4] * 1.8, l[5] * 1.25, false
		g.Parent = Fx.spot(at(l[1], l[2], l[3]))
		if i == 1 then stove = g end
	end
	x.puff(Fx.spot(at(PT.yuge[1], PT.yuge[2], PT.yuge[3])), 2.4, 1.0, Color3.fromRGB(222, 220, 214), 0.84, 1.8, 0.8) -- やかんの湯気
	-- 自分の周りの、淡い月明かり。どこに立っても、足元と自分の姿が見えるように
	local moon = Fx.spot(at(0, 430, 2.6))
	do
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = Color3.fromRGB(196, 210, 236), 26, 0.7, false, moon
	end
	local flag = Hud.flag(at(PT.to[1], PT.to[2], 2.2), "")
	flag.mark("kutsu")
	local moving = false
	function Home.go(there: boolean)
		if moving or there and not Home.may() then return end
		moving = true
		Fx.sound("bell", nil, 0.4, 0.9)
		Hud.veil(0, 0.7)
		task.delay(0.8, function()
			local c = me.Character
			local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r and not me:GetAttribute("Going") then
				r.CFrame = CFrame.new(there and at(0, 430.8, 0) or at(0, 28.6, 0)) * CFrame.new(0, 2.9, 0)
				r.AssemblyLinearVelocity = Vector3.zero
			end
			task.wait(0.3)
			moving = false
			if me:GetAttribute("Going") then return end
			Hud.veil(1, 0.9)
			task.wait(0.5)
			if there then Hud.title("霧の校舎", "灯りのつく、宿直室", 4) else Hud.title("灯ノ里", "霧の中の、最後の里", 4) end
		end)
	end
	-- 放送。声の主は、まだ分からない
	local SAY = {
		{ "……放送室から、お知らせします。", "下校の時刻を、過ぎました。", "まだ、残っている人は、宿直室へ。灯りを、つけてあります。" },
		{ "……放送室から、お知らせします。", "落とし物を、預かっています。", "名前が、書いてありません。心当たりのある人は、思い出してください。" },
		{ "……放送室から、お知らせします。", "廊下を、走らないでください。", "名前を呼ばれても、返事を、しないでください。" },
	}
	-- 二章を終えると：名前の無い下駄箱に、片方の上履きが戻り、札の跡が浮く。放送も一つ増える
	local GETA = { -3.5, 395.74, "下駄箱を見る", function() Hud.say({ "名前の無い所に、片方の上履きが、戻っている。", "札の跡が、うっすらと、浮いている。まだ、読めない。", "だれかが、ここを、使っていた。……わたしの、場所？" }) end, 0, nil, "見る" }
	local function after()
		if GETA[5] ~= 0 or not table.find(string.split(me:GetAttribute("Cleared") or "", ","), "yo2") then return end
		GETA[5] = 1.2
		table.insert(SAY, 1, { "……放送室から、お知らせします。", "上履きが、片方、戻りました。", "下駄箱を、見てください。……これで、十三人です。" })
		local m = Instance.new("Model")
		m.Name = "Uwabaki1"
		local function piece(x: number, z: number, w: number, y: number, h: number, col: Color3, round: boolean?) -- x: 棚から手前へ。中は暗い板なので、かかとだけが見える
			local o = Instance.new("Part")
			o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch, o.CastShadow = true, false, false, false, false
			o.Size, o.Color, o.Material, o.Position = Vector3.new(x, h, y) * M, col, Enum.Material.Fabric, at(-4.2 + w, 395.7375, z)
			if round then
				local b = Instance.new("SpecialMesh")
				b.MeshType, b.Parent = Enum.MeshType.Sphere, o
			end
			o.Parent = m
		end
		piece(0.13, 0.917, 0.215, 0.082, 0.022, Color3.fromRGB(176, 162, 134)) -- ゴム底
		piece(0.17, 0.957, 0.195, 0.078, 0.105, Color3.fromRGB(214, 206, 188), true) -- かかと
		piece(0.05, 1.006, 0.215, 0.044, 0.012, Color3.fromRGB(40, 34, 30), true) -- 履き口
		piece(0.006, 1.245, 0.212, 0.10, 0.045, Color3.fromRGB(150, 122, 88)) -- 札の跡
		piece(0.007, 1.247, 0.2125, 0.008, 0.028, Color3.fromRGB(96, 78, 58)) -- 読めない墨
		m.Parent = workspace
	end
	local n = 0
	local function call()
		n = n % #SAY + 1
		Fx.sound("suzu", at(PT.hoso[1], PT.hoso[2], PT.hoso[3]), 0.5, 0.7)
		Hud.say(SAY[n])
	end
	local heard = false
	local wait = 0
	Home.look = {
		{ PT.to[1], PT.to[2], "狩りへ出る", x.gate, 2.6, nil, "行く" },
		{ PT.kaji[1], PT.kaji[2], "作業台を使う", function() Fx.sound("anvil", nil, 0.35); x.Gear.open("forge") end, 1.7, nil, "打つ" },
		{ PT.sugata[1], PT.sugata[2], "姿見の前に立つ", function() Fx.sound("rustle", nil, 0.5); x.Gear.dress() end, 1.4, nil, "見る" },
		{ PT.kei[1], PT.kei[2], "依頼板を見る", x.irai, 1.5, nil, "見る" },
		{ PT.fumi[1], PT.fumi[2], "書き物を読む", function() x.Tome.open(true) end, 1.4, nil, "読む" },
		{ PT.zukan[1], PT.zukan[2], "図鑑を見る", function() x.Book.back = nil; x.Book.open(true) end, 1.7, nil, "見る" },
		{ PT.radio[1] - 0.9, PT.radio[2], "ラジオに耳をすます", function() if table.find(string.split(me:GetAttribute("Cleared") or "", ","), "yo3") then komori(Fx); Hud.say({ "ざあ、という音の奥で、だれかが、子守唄を歌っている。", "……名を呼ぶ所だけ、今日も、音が無い。" }) return end; Hud.say({ "ざあ、という音の奥で、誰かが、天気の話をしている。", "……明日も、霧。" }) end, 1.3, nil, "聞く" },
		{ PT.hoso[1] + 0.5, PT.hoso[2] + 1.4, "放送を聞く", call, 1.3, nil, "聞く" },
		GETA,
		{ PT.hokora[1], PT.hokora[2], "祠に手を合わせる", function() Hud.menu("校舎の裏の祠", "石の奥から、里の灯りの匂いがする", { { "灯ノ里へ行く", function() Home.go(false) end }, { "やめる", function() end } }) end, 2.2 },
	}
	after()
	me:GetAttributeChangedSignal("Cleared"):Connect(after)
	function Home.sense(r: BasePart?): boolean
		if not r then return false end
		local on = r.Position.Z / M > Home.far
		if on == Home.on then return false end
		Home.on = on
		wait = 0
		return true
	end
	function Home.step(dt: number, away: boolean, busy: boolean, near: boolean)
		sky(Home.on and not away)
		flag.set(Home.on and not busy and not near and "昇降口　狩りへ" or nil)
		if not Home.on then return end
		local c = me.Character
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		if r then moon.CFrame = CFrame.new(r.Position + Vector3.new(0, 5, 0)) end
		stove.Brightness = 0.9 + 0.35 * math.noise(os.clock() * 4, 3) + 0.2 * math.noise(os.clock() * 11, 5)
		if not heard and not busy and not Hud.talking() then
			wait += dt
			if wait > 5 then heard = true; call() end -- 来るたびではなく、その日の初めの一度だけ
		end
	end
end
return Home
