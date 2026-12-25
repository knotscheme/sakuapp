--!strict
-- 灯ノ里の画面：歩く・見回す・話す・門から出る。戦いの処理（Main）とは分けておく
local Players, RS, UIS, Run, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("RunService"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local C, Rules, V = require(Shared.Config), require(Shared.Rules), require(Shared.Village)
local M = C.M
local me = Players.LocalPlayer
local function at(x: number, y: number, z: number): Vector3 return Vector3.new(-x, z, y) * M end

return function(Hud: any, Fx: any, Puppet: any, Act: any, FxR: any, State: any)
	local cam = workspace.CurrentCamera
	local yaw, pitch = 0, math.rad(-6)
	local camPos = nil :: Vector3?
	local sprint, stick = false, Vector2.zero
	Hud.town()
	local Movie, Book = require(script.Parent:WaitForChild("Movie")), require(script.Parent:WaitForChild("Book"))
	Book.stage = function() return CFrame.new(at(0, -40, 0)) * CFrame.Angles(0, math.pi, 0) end
	Book.tab(true, 10)
	local Gear = require(script.Parent:WaitForChild("Gear"))
	local Name = require(script.Parent:WaitForChild("Name"))
	Gear.town = true
	local Trial = require(script.Parent:WaitForChild("Trial")) :: any
	Trial.stage = function() return CFrame.new(at(4.5, -52, 0)) end -- 竹が、回り込む視点を横切らない空き地
	Gear.tab(true, 50)
	local Zoom = require(script.Parent:WaitForChild("Zoom"))
	Hud.zoom = Zoom.add
	local function root(): (BasePart?, Humanoid?)
		local c = me.Character
		return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?, c and c:FindFirstChildOfClass("Humanoid")
	end

	---------------------------------------------------------------- 灯り・火花・煙・音
	for _, l in V.lights do
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows = Color3.fromRGB(255, 162, 84), l[4], l[5], false
		g.Parent = Fx.spot(at(l[1], l[2], l[3]))
	end
	local fire = Fx.spot(at(V.forge[1], V.forge[2], 1.0))
	local fireL = Instance.new("PointLight")
	fireL.Color, fireL.Range, fireL.Brightness, fireL.Parent = Color3.fromRGB(255, 112, 44), 26, 2.4, fire
	local function puff(p: BasePart, rate: number, size: number, color: Color3, a: number, life: number, up: number)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.EmissionDirection = "rbxasset://textures/particles/smoke_main.dds", rate, NumberRange.new(life * 0.7, life), NumberRange.new(up * 0.6, up), Enum.NormalId.Top
		e.Size, e.Transparency = NumberSequence.new(size * 0.5, size), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, a), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightInfluence, e.SpreadAngle, e.RotSpeed, e.Rotation = ColorSequence.new(color), 0.6, Vector2.new(14, 14), NumberRange.new(-8, 8), NumberRange.new(0, 360)
		e.Parent = p
	end
	puff(Fx.spot(at(V.forge[1] - 0.4, V.forge[2], 4.3)), 3, 9, Color3.fromRGB(120, 122, 124), 0.72, 7, 3)
	for i = 0, 6 do puff(Fx.spot(at(i % 2 * 9 - 4.5, -20 + i * 8, 0.5)), 0.7, 17, Color3.fromRGB(168, 180, 180), 0.92, 13, 0.6) end -- 低く流れる霧
	for _, x in { -1.8, 0, 1.8 } do puff(Fx.spot(at(x, V.gate[2] - 5, 1.2)), 4, 12, Color3.fromRGB(88, 96, 100), 0.45, 6, 0.8) end -- 門の外は、濃い霧
	Fx.sound("forest", nil, 0.22, 1, true)

	---------------------------------------------------------------- 里の人
	local won = me:GetAttribute("Won") == true
	local LINES: { [string]: { { string } } } = won and {
		tomori = { { "燈「……おかえり」", "燈「弥助。……そう。あの人は、そういう名だったのね」", "燈「忘れていたのは、私たちの方。あなたが、思い出させてくれた」" }, { "燈「霧は、まだ晴れない。けれど、門の灯は消さずにおくわ」" } },
		rokurota = { { "六郎太「いい音で戻ってきたな。……刃のことだ」", "六郎太「鬼の角は、しまっておけ。じきに、それで打ってやる」" }, { "六郎太「……飯は食ったか。多く炊いた。持っていけ」" } },
		hatsu = { { "ハツ「今日はね、団子の数が、合ったんだよ」", "ハツ「余らなかった。……腹いっぱい食べたら、なんだか、泣けてきてねえ」", "ハツ「変だろう。悲しくなんか、ないのにさ」" }, { "ハツ「また、おいで。あんたの分も、ちゃんと数えて作るから」" } },
	} or {
		tomori = { { "燈「起きていたのね、名無し」", "燈「霧竹の森へ入った木こりが四人、まだ帰らない」", "@tomori1", "@tomori2" }, { "燈「門は開けてあるわ。支度ができたら、行きなさい」", "@tomori3" } },
		rokurota = { { "六郎太「……刃を見せろ」", "六郎太「欠けてはいない。だが、鬼を斬るには軽い」", "六郎太「角か、鉄を持ってこい。そうしたら、打つ」" }, { "六郎太「火のそばは熱いぞ。……離れてろ」" } },
		hatsu = { { "ハツ「おや。また一つ、多く作っちまった」", "ハツ「昔からの癖でね。誰の分なのか、自分でも分からないのさ」", "ハツ「団子、持っておいき。森は冷えるよ」" }, { "ハツ「霧の中じゃ、名前を呼ばれても、返事をするんじゃないよ」" } },
	}
	local NAME = { tomori = "燈", rokurota = "六郎太", hatsu = "ハツ" }
	local folk: { [string]: any } = {}
	for n, q in V.npc :: any do
		local a, b = at(q[1], q[2], 0), at(q[3], q[4], 0)
		local home = Rules.yawTo(b.X - a.X, b.Z - a.Z)
		local p = Puppet.new(n)
		p:play(n == "rokurota" and "work" or "idle")
		folk[n] = { p = p, pos = a, home = home, yaw = home, rest = n == "rokurota" and "work" or "idle", n = 0, flag = Hud.flag(a + Vector3.new(0, (n == "rokurota" and 2.05 or 1.9) * M, 0), "") }
	end
	-- 六郎太の槌。右手に握らせる
	local hammer = {}
	local bits = RS:WaitForChild("Models"):FindFirstChild("Bits")
	for _, n in { "HammerPlank", "HammerIron" } do
		local src, b = bits and bits:FindFirstChild(n), (V.mesh :: any)[n]
		if src and b then
			local o = src:Clone() :: MeshPart
			o.Size, o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch = Vector3.new(b[5], b[7], b[6]) * M, true, false, false, false
			o.Parent = workspace
			table.insert(hammer, { o, CFrame.new(at(b[2], b[3], b[4])) })
		end
	end
	local talking: string? = nil
	local talk: (string) -> ()
	function talk(n: string)
		local f = folk[n]
		if talking == n and Hud.next() then return end
		if n == "rokurota" and f.n > 0 and not f.chat then -- 二度目からは、鍛冶場を開く
			Fx.sound("anvil", nil, 0.35)
			Hud.menu("鍛冶場", "六郎太「何を打つ」", { { "刀を打つ・鍛える", function() Gear.open("forge") end }, { "話をする", function() f.chat = true; talk(n) end }, { "やめる", function() end } })
			return
		end
		f.chat = nil
		local lines = LINES[n]
		f.n = f.n % #lines + 1
		talking = n
		f.p:play("talk", { fade = 0.3, restart = true })
		Hud.say(lines[f.n], function() if talking == n then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end end)
	end

	---------------------------------------------------------------- 門
	local function party(): ({ string }, boolean)
		local s = State:GetAttribute("Party") or ""
		local l = s == "" and {} or string.split(s, ",")
		return l, table.find(l, tostring(me.UserId)) ~= nil
	end
	local function send(what: string) Act:FireServer("gate", what) end
	local function solo() send("solo") end
	local function gate()
		local l, mine = party()
		if mine then
			Hud.menu("霧竹の森へ", "いま " .. #l .. " / " .. C.village.party .. " 人", { { "すぐに出発する", function() send("now") end }, { "もう少し待つ", function() end }, { "抜ける", function() send("leave") end } })
		else
			Hud.menu("狩りへ出る", "一章　約束　／　霧竹の森", { { "一人で行く", solo }, { #l > 0 and "仲間に加わる　" .. #l .. " / " .. C.village.party or "仲間を待つ（四人まで）", function() send("join") end }, { "やめる", function() end } })
		end
	end
	me:GetAttributeChangedSignal("Going"):Connect(function()
		if me:GetAttribute("Going") then
			Hud.menu(nil); Hud.guide(nil)
			if not won then Hud.say({ "@tomori3" }) end
			Hud.veil(0, 1.5)
		else Hud.veil(1, 0.8) end
	end)
	FxR.OnClientEvent:Connect(function(k: string, s: any, lv: any)
		if k == "forged" then Gear.forged(s, lv)
		elseif k == "tell" and typeof(s) == "string" then Hud.tip(s); task.delay(5, function() Hud.tip("") end) end
	end)

	---------------------------------------------------------------- 調べる
	local LOOK: { any } = {
		{ V.gate[1], V.gate[2], "狩りへ出る", gate, 3.4, nil, "行く" },
		{ V.board[1], V.board[2], "高札を読む", function() Hud.paper("寄合の知らせ", "鍛冶場を開いた。\n妖怪を祓って得た素材で、六郎太が刀を打つ。\n仲間と素材を集める狩りは、ただいま支度中。") end, 2, nil, "読む" },
		{ -3.9, -22.4, "提灯を数える", function() Hud.say({ "……二十九、三十。三十一。", "里の家は、三十軒と聞いた。" }) end, 1.6 },
		{ 0, 31.2, "祠に手を合わせる", function() Fx.sound("bell", nil, 0.4, 0.9); Hud.say({ "祠の中は、空だ。", "四角い石が置かれていた跡だけが、残っている。" }) end, 1.8 },
		{ -3.0, 7.6, "井戸をのぞく", function() Hud.say({ "底の水に、白い布の顔が映っている。" }) end, 1.6 },
	}
	for n, q in V.npc :: any do table.insert(LOOK, { q[1], q[2], NAME[n] .. "と話す", function() talk(n) end, n == "rokurota" and 2.6 or 2.3, n }) end
	local gateFlag = Hud.flag(at(V.gate[1], V.gate[2], 2.2), "")
	local spotted: any = nil
	Hud.press.look = function(d)
		if not d or Hud.choosing() then return end
		if Hud.reading() then Hud.paper(nil) elseif spotted then spotted[4]() end
	end

	---------------------------------------------------------------- 入力
	local USE = { [Enum.KeyCode.Q] = true, [Enum.KeyCode.E] = true, [Enum.KeyCode.F] = true, [Enum.KeyCode.DPadDown] = true, [Enum.KeyCode.ButtonX] = true, [Enum.KeyCode.ButtonA] = true } :: { [any]: boolean }
	UIS.InputBegan:Connect(function(i, used)
		if Trial.on then if i.UserInputType == Enum.UserInputType.Keyboard or i.UserInputType == Enum.UserInputType.Gamepad1 then Trial.key(i.KeyCode) end return end
		if Movie.on then if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return then Movie.skip() end return end
		if i.KeyCode == Enum.KeyCode.B and not used and not Hud.gear then Book.key() return end
		if i.KeyCode == Enum.KeyCode.C and not used and not Hud.book then Gear.key() return end
		if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then sprint = true end
		if Hud.choosing() then
			local pad = ({ [Enum.KeyCode.ButtonA] = 1, [Enum.KeyCode.ButtonX] = 2, [Enum.KeyCode.ButtonB] = 3 } :: any)[i.KeyCode]
			Hud.pick(pad or i.KeyCode.Value - Enum.KeyCode.One.Value + 1)
			return
		end
		if not used and USE[i.KeyCode] or i.KeyCode == Enum.KeyCode.ButtonA then Hud.press.look(true) end
	end)
	UIS.InputEnded:Connect(function(i) if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then sprint = false end end)
	UIS.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseMovement then if not Hud.choosing() then yaw -= i.Delta.X * 0.0042; pitch -= i.Delta.Y * 0.0035 end
		elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then stick = i.Position.Magnitude > 0.15 and Vector2.new(i.Position.X, i.Position.Y) or Vector2.zero end
	end)
	Hud.turn = function(dx: number, dy: number) yaw -= dx * 0.0072; pitch -= dy * 0.005 end
	UIS.WindowFocusReleased:Connect(function() sprint = false; stick = Vector2.zero end)

	---------------------------------------------------------------- 毎コマ
	local actors: { [Player]: any } = {}
	local function drop(p: Player)
		local a = actors[p]
		if a then a.p:destroy(); Name.drop(a); actors[p] = nil end
	end
	Players.PlayerRemoving:Connect(drop)
	local function add(p: Player, r: BasePart): any
		local a: any = { p = Puppet.new("hero"), foot = { FootL = { 0, false }, FootR = { 0, false } } }
		a.p:play("idle")
		actors[p] = a
		return a
	end
	local STRIKE = { 0.456, 1.256, 2.056 }
	local rayP = RaycastParams.new()
	rayP.FilterType = Enum.RaycastFilterType.Include
	rayP.FilterDescendantsInstances = { workspace:FindFirstChild("Map") :: Instance }
	local tone, air = Lighting:WaitForChild("Color") :: ColorCorrectionEffect, Lighting:WaitForChild("Atmosphere", 60) :: Atmosphere
	tone.TintColor, tone.Saturation = Color3.fromRGB(255, 246, 236), -0.1
	Run:BindToRenderStep("Magagari", Enum.RenderPriority.Camera.Value + 1, function(dt)
		dt = math.min(dt, 0.1)
		local r, h = root()
		-- 自分：里の道の内側だけを歩く
		if r and h then
			local dir = h.MoveDirection
			local busy = Hud.choosing() or Hud.reading() or me:GetAttribute("Going")
			h.AutoRotate = false
			h.WalkSpeed = busy and 0 or (sprint or Hud.touch) and C.player.run * M or C.player.walk * 1.6 * M
			local face = dir.Magnitude > 0.1 and not busy and Rules.yawTo(dir.X, dir.Z) or talking and Rules.yawTo(folk[talking].pos.X - r.Position.X, folk[talking].pos.Z - r.Position.Z) or nil
			if face then
				local _, cy = r.CFrame:ToOrientation()
				r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, cy + Rules.wrap(face - cy) * math.min(1, dt * 12), 0)
			end
			local x, y = -r.Position.X / M, r.Position.Z / M
			local nx, ny = Rules.keep(V, x, y, 0.35)
			if nx ~= x or ny ~= y then r.CFrame += Vector3.new(x - nx, 0, ny - y) * M end
		end
		-- みんなの体
		for _, p in Players:GetPlayers() do
			local c = p.Character
			local q = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not q then if actors[p] then drop(p) end continue end
			local a = actors[p]
			if a and a.root ~= q then drop(p); a = nil end
			if not a then a = add(p, q); a.root = q end
			a.p:wield(p:GetAttribute("Blade") or "mumei")
			Name.follow(a, p, q, false)
			local sp = q.Anchored and 0 or (q.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / M
			if sp > 2.4 then a.p:play("run", { fade = 0.2, speed = sp / 3.94 }) elseif sp > 0.2 then a.p:play("walk", { fade = 0.22, speed = sp / 1.28 }) else a.p:play("idle", { fade = 0.28 }) end
			local g = q.CFrame * CFrame.new(0, -2.8, 0)
			a.p:update(dt, g)
			for n, f in a.foot do
				local y = a.p:at(n).Position.Y - g.Position.Y
				local v = (y - f[1]) / M / math.max(dt, 0.004)
				f[1] = y
				if v < -0.45 then f[2] = true elseif f[2] and v > -0.12 then
					f[2] = false
					if sp > 0.3 then Fx.sound("step", q, p == me and (sp > 2.4 and 0.42 or 0.25) or 0.2, n == "FootL" and 1 or 0.95) end
				end
			end
		end
		-- 里の人：近づくと顔を向け、話していない時は自分の仕事に戻る
		for n, f in folk do
			local d = r and (Vector3.new(r.Position.X, f.pos.Y, r.Position.Z) - f.pos) or Vector3.new(1e4, 0, 0)
			local far = d.Magnitude / M
			local want = (talking == n or n ~= "rokurota" and far < 3.4) and Rules.yawTo(d.X, d.Z) or f.home
			f.yaw += Rules.wrap(want - f.yaw) * math.min(1, dt * 3.5)
			local was = f.p.time
			f.p:update(dt, CFrame.new(f.pos) * CFrame.Angles(0, f.yaw, 0))
			if f.p.name == "talk" and f.p.time > f.p.clip.len - 0.4 and talking == n then f.p:play("idle", { fade = 0.4 }) end
			f.flag.set(far < 9 and talking ~= n and NAME[n] or nil)
			if n == "rokurota" then
				local w = f.p:at("HandR") * CFrame.new(0, -0.075 * M, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
				for _, o in hammer do o[1].CFrame = w * o[2]; o[1].Transparency = f.p.name == "work" and 0 or 1 end
				if f.p.name == "work" and far < 30 then
					local len = f.p.clip.len
					for _, t in STRIKE do
						if was % len < t and f.p.time % len >= t then
							local hit = f.pos + CFrame.Angles(0, f.home, 0).LookVector * 0.62 * M + Vector3.new(0, 0.78 * M, 0)
							Fx.sound("anvil", hit, 0.7, 1 + math.random() * 0.05)
							if far < 14 then Fx.sparks(hit, 0.45) end
						end
					end
				end
			end
		end
		fireL.Brightness = 2.2 + 0.6 * math.noise(os.clock() * 5, 1) + 0.4 * math.noise(os.clock() * 13, 2)
		if not r then return end
		-- 近くの物
		local x, y = -r.Position.X / M, r.Position.Z / M
		local best, bd = nil, 1e9
		for _, l in LOOK do
			local d = math.sqrt((l[1] - x) ^ 2 + (l[2] - y) ^ 2)
			if d < l[5] and d / l[5] < bd then best, bd = l, d / l[5] end
		end
		if talking and (folk[talking].pos - r.Position).Magnitude > 5 * M then local f = folk[talking]; talking = nil; f.p:play(f.rest, { fade = 0.4 }); Hud.say({}) end
		spotted = best
		local busy = Hud.choosing() or me:GetAttribute("Going")
		local on = best and talking and best[6] == talking
		Hud.look(best and not busy and (on and "続きを聞く" or best[6] == "rokurota" and folk.rokurota.n > 0 and "鍛冶場を使う" or best[3]) or nil, best and (on and "次へ" or best[6] == "rokurota" and folk.rokurota.n > 0 and "打つ" or best[6] and "話す" or best[7] or "調べる"))
		local l, mine = party()
		local left = math.max(0, math.ceil((State:GetAttribute("PartyAt") or 0) - workspace:GetServerTimeNow()))
		gateFlag.set(not busy and bd > 0.9 and (#l > 0 and "狩りの門　" .. #l .. " / " .. C.village.party or "狩りの門") or nil, #l > 0 and Color3.fromRGB(255, 206, 96) or nil)
		if busy then Hud.guide(nil)
		elseif mine then Hud.guide("仲間を待っている　" .. #l .. " / " .. C.village.party, "あと " .. left .. " 秒で出発")
		elseif #l > 0 then Hud.guide("狩りの門", "仲間が集まっている　あと " .. left .. " 秒")
		elseif not won and folk.tomori.n == 0 then Hud.guide("灯ノ里", "門のそばの、燈と話す")
		else Hud.guide("灯ノ里", won and "里の人に、帰りを知らせる" or "門から、狩りへ出る") end
		-- 視点
		yaw -= stick.X * dt * 2.6
		pitch = math.clamp(pitch + stick.Y * dt * 1.8, math.rad(-50), math.rad(35))
		local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		local head = r.Position + Vector3.new(0, 2.1, 0)
		local z = Zoom.step(dt)
		local side = math.min(1, z)
		local want = head + rot * Vector3.new(1.9 * side, 1.2 * side, 11 * z)
		local ray = workspace:Raycast(head, want - head, rayP)
		if ray and ray.Instance.Name ~= "Block" then want = head + (ray.Position - head) * 0.92 end
		if want.Y < 0.8 then want = Vector3.new(want.X, 0.8, want.Z) end
		if ray and camPos and ((camPos :: Vector3) - head).Magnitude > (want - head).Magnitude + 0.5 then camPos = want end -- 壁の裏に取り残されない
		if ray and Zoom.first then want = head end
		Zoom.body(actors[me] and actors[me].p.model)
		camPos = camPos and not Zoom.first and (camPos :: Vector3).Magnitude < 1e5 and (camPos :: Vector3):Lerp(want, 1 - math.exp(-dt * 14)) or want
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 66
		cam.CFrame = CFrame.lookAt(camPos :: Vector3, want + rot.LookVector * 20)
		if UIS.MouseEnabled and not Hud.touch then
			local on = Hud.choosing()
			UIS.MouseBehavior, UIS.MouseIconEnabled = on and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter, on
		end
		if air then air.Density += (0.44 - air.Density) * math.min(1, dt) end
	end)
	Hud.veil(1, 1.8)
	task.delay(0.6, function() Hud.title("灯ノ里", won and "おかえり" or "霧の中の、最後の里", 4) end)
	while true do -- 動けるようになるまで知らせる
		local r = root()
		if r and not r.Anchored then break end
		Act:FireServer("ready")
		task.wait(0.5)
	end
end
