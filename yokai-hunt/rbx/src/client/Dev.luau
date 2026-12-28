--!strict
-- 里の西の奥、開発者の家。本人と、刀掛けの「結灯」、コミュニティに入った人への贈り物
local RS, Players = game:GetService("ReplicatedStorage"), game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Tween = game:GetService("TweenService")
local Forge, Assets = require(Shared.Forge), require(Shared.Assets)
local function wait_(n: string): any return require(script.Parent:WaitForChild(n)) end
local Ink, Toro = wait_("Ink"), wait_("Toro")
local C, Swords = require(Shared.Config), require(Shared.Swords) :: any
local M = C.M
local me = Players.LocalPlayer
local RACK = { -16.3, -13.4, 128 } -- tools/village_dev.py の刀掛け
local LINES = {
	{ "開発者「この里の灯りは、一つずつ、手で点けました」", "開発者「だから、消えると、すぐに分かるんです」" },
	{ "開発者「鬼は、はじめ、もっと小さかったんですよ」", "開発者「見上げるくらいが、いちばん怖い。……そうでしょう」" },
	{ "開発者「おかしな所を見つけたら、教えてください」", "開発者「直すのが、わたしの仕事です。昼でも、夜でも」" },
	{ "開発者「霧の先に、まだ、書いていない道があります」", "開発者「……書き終えるまで、待っていてください」" },
}
return function(X: any): any
	local at, Hud, Fx, Puppet, Act = X.at, X.Hud, X.Fx, X.Puppet, X.Act
	local Q: any = { n = 0 }
	-- 模型がまだ届いていない時は、出さない
	function Q.make(): any
		local p = Puppet.new("hero", nil, "kaihatsu")
		p:wield("pc")
		local play = p.play
		p.play = function(self: any, n: string, o: any?) play(self, n == "talk" and "idle" or n, o) end -- 話す時は、パソコンを閉じて抱える
		return p
	end
	-- 刀掛けの結灯。鞘に納めて掛けておく。もう持っている人には、空の刀掛け
	local laid: { any } = {}
	local KAKE = CFrame.new(at(RACK[1], RACK[2], 0)) * CFrame.Angles(0, math.rad(RACK[3]), 0)
	local REST = KAKE * CFrame.fromMatrix(Vector3.new(0, 1.045 * M, 0), -Vector3.yAxis, Vector3.new(-1, 0, 0), -Vector3.zAxis) * CFrame.new(Vector3.new(-0.02, -0.20, 0) * M)
	local function lay()
		local rack = RS:WaitForChild("Models"):FindFirstChild("Swords")
		local has = me:GetAttribute("Gift") == true
		if has and (Q.asking or Q.on) then return end -- 受け取る場面で使う。終わったら、消す
		for _, o in laid do o.o:Destroy() end
		laid = {}
		if has or not rack then return end
		for _, n in { "Blade", "Hilt", "Sheath" } do
			local s, b = rack:FindFirstChild("yuibi_" .. n), Swords.yuibi and Swords.yuibi[n]
			if not s or not b then continue end
			local o = s:Clone() :: any
			local off = CFrame.new(Vector3.new(-b[1], b[3], b[2]) * M)
			o.CFrame = REST * off
			o.Parent = workspace
			table.insert(laid, { o = o, off = off, case = n == "Sheath" })
		end
	end
	lay()
	me:GetAttributeChangedSignal("Gift"):Connect(lay)
	-- 返事が来るまで、刀掛けの刀を残しておく
	local function ask() Q.asking = true; Act:FireServer("gift"); local n = os.clock(); Q.sent = n; task.delay(10, function() if Q.asking and Q.sent == n then Q.asking = false; lay() end end) end
	-- サーバーの返事。need: まだ入っていない → その場で参加の窓を出し、入ったら続けて受け取る
	function Q.reply(k: string)
		Q.asking = false; lay()
		if k == "fail" then Hud.tip("いまは確かめられない。少し待ってから、もう一度"); task.delay(5, function() Hud.tip("") end) return end
		Hud.say({ "開発者「この刀は、仲間になってくれた人に、渡しています」", "開発者「コミュニティに入ったら、もう一度、声を掛けてください」" }, function()
			local ok, r = pcall(function() return (game:GetService("GroupService") :: any):PromptJoinAsync(C.group) end)
			if ok and (r == (Enum :: any).GroupMembershipStatus.Joined or r == (Enum :: any).GroupMembershipStatus.AlreadyMember) then task.wait(0.5); ask() end
		end)
	end
	function Q.talk(f: any, over: () -> ())
		local menu: { any } = { { "話をする", function()
			Q.n = Q.n % #LINES + 1
			Hud.say(LINES[Q.n], over)
		end }, { "やめる", over } }
		if me:GetAttribute("Gift") ~= true then table.insert(menu, 1, { "結灯を受け取る", function() over(); ask() end }) end
		Fx.sound("rustle", nil, 0.4)
		Hud.menu("開発者", me:GetAttribute("Gift") and "開発者「その刀、似合っていますよ」" or "コミュニティに入った人へ、刀を一本", menu)
	end
	---------------------------------------------------------------- 受け取る場面：灯籠がともり、刀が浮いて、鞘から抜ける → 大きな姿と名
	local gui: any, line: any, cur: any = nil, nil, nil
	local def = Forge.swords.yuibi
	local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
	local npc = require(Shared.Village).npc.kaihatsu
	local MID = (REST * CFrame.new(0, 0.18 * M, 0)).Position
	local LONG = REST.UpVector -- 刃の向き
	local FRONT = KAKE.LookVector * (KAKE.LookVector:Dot(at(npc[1], npc[2], 0) - KAKE.Position) < 0 and -1 or 1)
	local LAMPS = { { 0.95, 0.55, 1.1 }, { -0.95, 0.40, 1.55 }, { 0.55, 0.95, 1.95 }, { -0.60, 0.90, 2.3 }, { 0.05, 1.10, 2.65 } } -- 横、高さ（m）、ともる秒
	local OUT = 0.34 -- 抜ける長さ（m）
	local BEND = Vector3.new(2.509, -0.015, 0) * M -- 鞘の反りの、円の中心
	local function close()
		local c = cur
		if not c then return end
		cur = nil
		for _, l in c.lamps do l.stop() end
		for _, q in c.hidden do if q[2] and q[1] then q[1].Parent = q[2] end end
		gui:Destroy(); gui = nil
		Hud.gui.Enabled = true
		Hud.film(false)
		Q.on = false
		lay()
		Hud.tip("腰に差した。付け替えは、右上の「身支度」で"); task.delay(5, function() Hud.tip("") end)
	end
	-- 二幕：地を暗くして、刀の姿と名を大きく
	local function show(c: any)
		if c.shown then return end
		c.shown = true
		line:set("")
		local px, at2 = Hud.px, Ink.at
		local make, pic, img = Hud.make, Hud.pic, Assets.img :: any
		local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 8, 7), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 30 }, gui)
		local white = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 226, 170), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 40 }, gui)
		f.BackgroundTransparency = 0.12
		Tween:Create(white, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
		local glow = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = at2(1700, 900), ImageColor3 = Color3.fromRGB(255, 150, 60), ImageTransparency = 0.86, ZIndex = 31 }, f)
		local lamps = {}
		for i = 1, 7 do -- 昇っていく灯籠
			local s = 30 + i % 3 * 16
			lamps[i] = { o = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = at2(s, s), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(img.fx_toro or 0), ImageTransparency = 1, ZIndex = 32 }, f), x = 0.06 + (i * 0.37) % 0.88, v = 0.07 + i % 3 * 0.02, p = (i * 0.29) % 1 }
		end
		local blade = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = at2(560, 224), BackgroundTransparency = 1, Image = "rbxassetid://" .. tostring(img.sword_yuibi or 0), ScaleType = Enum.ScaleType.Fit, ZIndex = 33 }, f)
		local top = Ink.text({ ruby = false, size = 16, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.62, 0), color = Ink.GOLD, z = 34, alpha = 0 }, f):set("開発者から、刀を受け取った")
		local name = Ink.text({ size = 50, font = "b", anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.62, px(28)), z = 34, alpha = 0 }, f):set(def.name)
		local say = Ink.text({ size = 15, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.62, px(90)), z = 34, alpha = 0 }, f):set(def.line)
		local power = Ink.text({ size = 13, anchor = Vector2.new(0.5, 0), pos = UDim2.new(0.5, 0, 0.62, px(118)), color = Ink.DIM, z = 34, alpha = 0 }, f):set(def.trait)
		Fx.sound("kin", nil, 0.8); Fx.sound("bell", nil, 0.55, 0.8); Fx.haptic(true)
		c.t2 = 0
		c.tick = function(dt: number)
			c.t2 += dt
			local k = 1 - (1 - math.clamp(c.t2 / 1.1, 0, 1)) ^ 3
			blade.Size, blade.Rotation = at2(560 * (1.22 - 0.22 * k), 224 * (1.22 - 0.22 * k)), -5 * (1 - k)
			glow.ImageTransparency = 0.86 + 0.03 * math.noise(c.t2 * 1.7, 3)
			for i, q in lamps do
				local u = (q.p + c.t2 * q.v) % 1
				q.o.Position = UDim2.fromScale(q.x + math.sin(c.t2 * 0.8 + i) * 0.012, 1.06 - u * 1.12)
				q.o.ImageTransparency = 1 - 0.6 * math.sin(u * math.pi) * math.min(1, c.t2 / 1.2)
			end
		end
		task.delay(0.5, function() if cur == c then top:fade(1, 0.4); name:fade(1, 0.5, 0.12); Fx.sound("suzu", nil, 0.5, 0.8) end end)
		task.delay(1.3, function() if cur == c then say:fade(1, 0.7, 0.02); power:fade(1, 0.9) end end)
		task.delay(1.8, function()
			if cur ~= c then return end
			local b = Ink.button("腰に差す", 0, 0, 170, 46, f, function() Fx.sound("sheathe", nil, 0.7); close() end, Ink.RED, 18)
			b.o.AnchorPoint, b.o.Position = Vector2.new(1, 1), UDim2.new(1, -px(30), 1, -px(22))
			for _, o in b.o:GetDescendants() do if o:IsA("GuiObject") then o.ZIndex += 30 end end
			b.o.ZIndex = 35
			c.ready = true
		end)
	end
	function Q.got()
		Q.asking = false
		if Q.on then return end
		Q.on = true
		Hud.menu(nil); Hud.look(nil); Hud.film(true); Hud.gui.Enabled = false
		gui = Hud.make("ScreenGui", { Name = "Gift", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets = Enum.ScreenInsets.None, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, Hud.gui.Parent)
		local wide = Hud.make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, ZIndex = 1 }, gui)
		wide.Activated:Connect(function() Q.next() end)
		for i = 0, 1 do Hud.make("Frame", { AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0.12), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 2 }, gui) end
		line = Ink.text({ size = 20, lead = 1.5, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 0.85, 0), wide = 560, z = 22, alpha = 0 }, gui)
		local c: any = { t = 0, lamps = {}, lit = 0, hidden = {} }
		for _, m in Q.hide and Q.hide() or {} do table.insert(c.hidden, { m, m.Parent }); m.Parent = nil end
		cur = c
		Fx.sound("furin", MID, 0.5)
		line:set("開発者「約束の、一本です」"); line:fade(1, 0.4, 0.03)
		task.delay(2.4, function() if cur == c and not c.shown then line:fade(0, 0.2); task.wait(0.25); if cur == c and not c.shown then line:set("開発者「灯りを、頼みます」"); line:fade(1, 0.4, 0.03) end end end)
	end
	function Q.next() local c = cur; if not c then return end; if c.ready then close() elseif c.t > 0.5 then show(c) end end
	-- 毎コマ：視点と、刀の動き。場面の外では nil
	function Q.view(dt: number): CFrame?
		local c = cur
		if not c then return nil end
		c.t += dt
		local t = c.t
		local up = ease((t - 1.5) / 2.0)
		local out = ease((t - 3.5) / 0.7)
		local rise = CFrame.new(Vector3.yAxis * (0.26 * up + 0.012 * math.sin(t * 2)) * M + FRONT * 0.18 * up * M) * CFrame.new(MID) * CFrame.fromAxisAngle(FRONT, math.rad(14) * up) * CFrame.new(-MID)
		local slip = CFrame.new(BEND) * CFrame.Angles(0, 0, OUT * out / 2.509) * CFrame.new(-BEND) -- 反りに沿って抜く
		for _, q in laid do q.o.CFrame = rise * REST * (q.case and CFrame.identity or slip) * q.off end
		while c.lit < #LAMPS and t > LAMPS[c.lit + 1][3] do
			c.lit += 1
			local l = LAMPS[c.lit]
			local p = MID + (LONG * l[1] + Vector3.yAxis * l[2] - FRONT * 0.25) * M
			table.insert(c.lamps, Toro.light(p, 1.1, 60)); Fx.sound("hi_tomoru", p, 0.5, 0.9 + c.lit * 0.06)
		end
		if t > 3.5 and not c.drawn then c.drawn = true; Fx.sound("draw", nil, 0.8, 0.9); Fx.haptic(false) end
		if t > 4.1 and not c.flash then c.flash = true; Fx.card(rise * (MID - LONG * 0.12 * M), "glint", 3.2, 20, Color3.fromRGB(255, 240, 208), 0.5, 1.6, 3) end
		if t > 4.5 then show(c) end
		if c.tick then c.tick(dt) end
		local k = ease(t / 4.4)
		local look = MID + Vector3.yAxis * (0.10 + 0.24 * k) * M
		return CFrame.lookAt(MID + (FRONT * (2.7 - 0.8 * k) + LONG * (0.55 - 0.45 * k) + Vector3.yAxis * (0.75 - 0.25 * k)) * M, look)
	end
	Q.look = { RACK[1], RACK[2], "刀掛けを見る", function()
		Hud.say(me:GetAttribute("Gift") and { "空の刀掛けだ。", "灯りの跡だけが、うっすらと残っている。" } or { "「結灯」。鍔の格子の奥で、小さな灯りが揺れている。", "開発者に声を掛ければ、もらえるらしい。" })
	end, 1.7, nil, "見る" }
	return Q
end
