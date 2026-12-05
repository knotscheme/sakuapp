-- 孵化の演出：3回タップするごとに足元の魔法陣ができていき、たまごが光をためる → 光になって弾ける → 光の中から生まれる。ひび割れは使わない（描きおこしの連番 hatch_*）。レア度で派手さが変わる
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Monsters = require(ReplicatedStorage:WaitForChild("Shared").Config.Monsters)
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)

local Hatch = {}
local RANK_TIER = { white = 0, silver = 0, gold = 1, red = 1, pink = 2, rainbow = 3 }
local RANK_COL = {
	white = Color3.fromRGB(240, 240, 235),
	silver = Color3.fromRGB(200, 215, 235),
	gold = Color3.fromRGB(255, 205, 70),
	red = Color3.fromRGB(255, 90, 80),
	pink = Color3.fromRGB(255, 130, 200),
	rainbow = Color3.fromRGB(150, 255, 230),
}
Hatch.RANK_COL = RANK_COL

local hatchGui = Instance.new("ScreenGui")
hatchGui.Name = "Hatch"
hatchGui.IgnoreGuiInset = true
hatchGui.ScreenInsets = Enum.ScreenInsets.None
hatchGui.ResetOnSpawn = false
hatchGui.DisplayOrder = 20
hatchGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
hatchGui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local RTIER = { Common = 0, Rare = 0, Epic = 1, Legendary = 2, Mythic = 3, Ultra = 4 }
local STAMP = { Legendary = "LEGEND!", Mythic = "MYTHIC!!", Ultra = "ULTRA!!!" }
-- 結果のジングル：レア度の段階（0〜4）→ 音
local function resSfx(tier: number, sec: boolean?)
	Audio.sfx(if sec or tier >= 3 then "g_res4" elseif tier == 2 then "g_res3" elseif tier == 1 then "g_res2" else "g_res1")
end
local RNAME = { Common = "コモン", Rare = "レア", Epic = "エピック", Legendary = "レジェンド", Mythic = "ミシック", Ultra = "ウルトラ" }

-- 孵化・ガチャの演出が出ているか（チュートリアルが待つため）
function Hatch.busy(): boolean
	return #hatchGui:GetChildren() > 0
end

function Hatch.show(rank: string, res)
	local mon = Monsters[res.id] or { n = res.id, r = "Common" }
	local rar = mon.r or "Common"
	local tier = RTIER[rar] or 0
	local eggTier = RANK_TIER[rank] or 0
	local glow = RANK_COL[rank] or Color3.new(1, 1, 1)
	local rcol = UI.RARITY[rar] or Color3.new(1, 1, 1)

	local bg = UI.frame({ BackgroundColor3 = Color3.fromRGB(8, 10, 20), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = hatchGui })
	UI.tween(bg, 0.3, { BackgroundTransparency = 0.15 })
	local scaleK = math.clamp(bg.AbsoluteSize.Y / 420, 0.6, 2)
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 400), Parent = bg })
	local sk = Instance.new("UIScale")
	sk.Scale = scaleK
	sk.Parent = stage

	-- 後ろの光
	-- やわらかい光：大きさのちがう丸を薄く重ねる（1枚だと平たい白い円に見える）
	local aura = UI.frame({ BackgroundColor3 = glow, BackgroundTransparency = 0.93, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(180, 180), Parent = stage })
	UI.corner(aura, 999)
	local rings = { aura }
	for i, k in { 0.72, 0.46 } do
		local r = UI.frame({ BackgroundColor3 = glow, BackgroundTransparency = 0.9 - i * 0.02, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(k, k), Parent = aura })
		UI.corner(r, 999)
		table.insert(rings, r)
	end
	UI.tween(aura, 1.2, { Size = UDim2.fromOffset(220, 220) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

	local egg = Sprite.new("Misc/egg_" .. rank)
	egg.Size = UDim2.fromOffset(112, 128)
	egg.AnchorPoint = Vector2.new(0.5, 0.5)
	egg.Position = UDim2.fromScale(0.5, 0.45)
	egg.ZIndex = 3
	egg.Parent = stage
	local hint = UI.text({ Text = "タップして光をためよう！ 0/3", TextSize = 18, Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromScale(0, 0.78), Parent = stage })

	-- 足元の魔法陣（たまごの下）と、後ろで回る光の輪
	local circ = Fx.sheetUI("hatch_circle", stage, 200, 262, 270, 2, true)
	local auraS = Fx.sheetUI("hatch_aura", stage, 200, 180, 330, 1)
	auraS.keepAlpha = true
	auraS.loop(1.4)
	local auraOn = false
	if eggTier >= 2 then
		task.delay(0.5, function()
			auraOn = true
		end)
	end
	task.spawn(function()
		-- 濃さはここで少しずつ変える
		local a = 1
		while auraS.l.Parent do
			local want = if auraOn then 0.15 else 1
			a += (want - a) * 0.08
			auraS.l.ImageTransparency = a
			task.wait()
		end
	end)
	-- たまごが光をためる（白い光を重ねて、タップごとに強く）
	local eggGlow = egg:Clone()
	eggGlow.ImageColor3 = Color3.new(1, 1, 1)
	eggGlow.ImageTransparency = 1
	eggGlow.Size = UDim2.fromScale(1, 1)
	eggGlow.Position = UDim2.fromScale(0.5, 0.5)
	eggGlow.ZIndex = 4
	eggGlow.Parent = egg
	local taps = 0
	local busy = false
	local tapBtn = Instance.new("TextButton")
	tapBtn.Text = ""
	tapBtn.BackgroundTransparency = 1
	tapBtn.Size = UDim2.fromScale(1, 1)
	tapBtn.ZIndex = 20
	tapBtn.Parent = bg

	local function flash(alpha: number, t: number, col: Color3?)
		local f = UI.frame({ BackgroundColor3 = col or Color3.new(1, 1, 1), BackgroundTransparency = 1 - alpha, Size = UDim2.fromScale(1, 1), ZIndex = 15, Parent = bg })
		UI.tween(f, t, { BackgroundTransparency = 1 })
		task.delay(t + 0.05, function()
			f:Destroy()
		end)
	end
	local function shakeStage(amp: number, n: number)
		task.spawn(function()
			for i = 1, n do
				stage.Position = UDim2.new(0.5, math.random(-amp, amp), 0.5, math.random(-amp, amp))
				task.wait(0.03)
			end
			stage.Position = UDim2.fromScale(0.5, 0.5)
		end)
	end

	local function reveal()
		hint.Visible = false
		-- 魔法陣から光の柱 → たまごが光になって弾ける
		circ.play(4, 6, 0.3)
		UI.tween(egg, 0.3, { Size = UDim2.fromOffset(126, 144) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		UI.tween(eggGlow, 0.3, { ImageTransparency = 0, ImageColor3 = Color3.new(1, 1, 1) })
		task.wait(0.3)
		Audio.sfx(if tier >= 2 or rank == "rainbow" then "g_burst_big" else "g_burst")
		flash(0.8, 0.5 + tier * 0.12)
		shakeStage(4 + tier * 3, 8 + tier * 4)
		egg:Destroy()
		circ.play(6, 8, 0.5, true)
		local big3 = tier >= 2 or rank == "rainbow"
		Fx.sheetUI(if big3 then "hatch_rainbow" else "hatch_burst", stage, 200, 180, if big3 then 460 else 400, 6).play(0, 8, if big3 then 0.9 else 0.72, true)
		if tier >= 3 then
			Fx.sheetUI("hatch_burst", stage, 200, 180, 360, 6).play(0, 8, 0.7, true)
		end
		-- 後ろの光の輪（レア度が高いほど濃く・速く）
		auraOn = true
		auraS.l.Size = UDim2.fromOffset(330 + tier * 14, 330 + tier * 14)
		if tier >= 3 then
			auraS.loop(1.0)
			task.spawn(function()
				local h0 = 0
				while auraS.l.Parent do
					h0 = (h0 + 0.004) % 1
					auraS.l.ImageColor3 = Color3.fromHSV(h0, 0.35, 1)
					task.wait()
				end
			end)
		end
		for _, r in rings do
			r.BackgroundColor3 = rcol
		end
		-- モンスター
		local m = Sprite.new("Mon/" .. res.id, false, res.shiny)
		m.AnchorPoint = Vector2.new(0.5, 0.5)
		m.Position = UDim2.fromScale(0.5, 0.45)
		m.Size = UDim2.fromOffset(10, 10)
		m.ZIndex = 5
		m.Parent = stage
		local big = if mon.boss then 200 else 144
		UI.tween(m, 0.5, { Size = UDim2.fromOffset(big, big) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.wait(0.35)
		local nm = UI.text({ Text = mon.n, TextSize = 26, TextColor3 = rcol, Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromScale(0, 0.68), ZIndex = 8, Parent = stage })
		UI.pop(nm)
		resSfx(tier, mon.sec ~= nil)
		local tags = RNAME[rar] or rar
		if res.shiny then
			tags ..= "　色違い！"
		end
		if res.new then
			tags ..= "　NEW!"
		end
		UI.text({ Text = tags, TextSize = 16, TextColor3 = UI.C.text, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromScale(0, 0.77), ZIndex = 8, Parent = stage })
		if STAMP[rar] then
			local st = UI.text({ Text = STAMP[rar], TextSize = 44, TextColor3 = rcol, Rotation = -12, Size = UDim2.new(1, 0, 0, 50), Position = UDim2.fromScale(0, 0.05), ZIndex = 9, Parent = stage })
			local ss = Instance.new("UIScale")
			ss.Scale = 3
			ss.Parent = st
			UI.tween(ss, 0.35, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			task.delay(0.3, function()
				shakeStage(6 + tier * 2, 10)
			end)
		end
		task.wait(0.6)
		local ok = UI.button({ Text = "やったね！", Size = UDim2.fromOffset(170, 46), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.86), BackgroundColor3 = UI.C.green, ZIndex = 30 }, function()
			bg:Destroy()
		end)
		ok.Parent = stage
		tapBtn:Destroy()
	end

	tapBtn.Activated:Connect(function()
		if busy or taps >= 3 then
			return
		end
		taps += 1
		Audio.sfx("h_tap" .. taps)
		hint.Text = "タップして光をためよう！ " .. taps .. "/3"
		circ.play(({ 0, 2, 3 })[taps], ({ 2, 3, 4 })[taps], 0.22)
		UI.tween(eggGlow, 0.25, { ImageTransparency = 1 - taps * 0.2, ImageColor3 = rcol })
		-- 揺れ
		busy = true
		task.spawn(function()
			for i = 1, 6 do
				egg.Rotation = (if i % 2 == 0 then -1 else 1) * (6 + taps * 3 + eggTier * 2) * (1 - i / 7)
				task.wait(0.035)
			end
			egg.Rotation = 0
			busy = false
		end)
		flash(0.15 + taps * 0.1, 0.25, glow)
		UI.tween(aura, 0.3, { Size = UDim2.fromOffset(200 + taps * 30, 200 + taps * 30), BackgroundTransparency = 0.75 - taps * 0.1 })
		if taps >= 3 then
			busy = true
			task.delay(0.3, reveal)
		end
	end)
end

-- ウルトラレア・シークレットのカード：枠が虹色〜金色にぐるぐる光り、うしろに後光、まわりに星がまたたく（神々しく）
local function holyCard(c: Frame, stage: Frame, cx: number, cy: number, isSec: boolean)
	local RS = game:GetService("RunService")
	-- 後光：カードより大きい光の板が、ふわっと明るくなったり暗くなったりする
	local halo = {}
	for i, ex in { 26, 14 } do
		local h = UI.frame({ BackgroundColor3 = if isSec then Color3.fromRGB(255, 226, 120) else Color3.fromRGB(255, 240, 200), BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(124 + ex, 138 + ex), Position = UDim2.fromOffset(cx, cy), ZIndex = 3, Parent = stage })
		UI.corner(h, 14 + i * 2)
		halo[i] = h
	end
	-- 光の筋（うしろでゆっくり回る）
	local rays = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(230, 230), Position = UDim2.fromOffset(cx, cy), ZIndex = 2, Parent = stage })
	for k = 0, 5 do
		local r = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 244, 200), BackgroundTransparency = 0.72, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 230), Position = UDim2.fromScale(0.5, 0.5), Rotation = k * 30, ZIndex = 2, Parent = rays })
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = r
	end
	-- 枠：太い光の線に、虹色（シークレットは金と白）のグラデーションを回す
	local st = c:FindFirstChildOfClass("UIStroke")
	if st then
		st.Color = Color3.new(1, 1, 1)
		st.Thickness = 5
		local g = Instance.new("UIGradient")
		g.Color = if isSec
			then ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 80)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 240)), ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 214, 80)) })
			else ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 220, 110)),
				ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 120, 200)),
				ColorSequenceKeypoint.new(0.6, Color3.fromRGB(140, 220, 255)),
				ColorSequenceKeypoint.new(0.8, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 220, 110)),
			})
		g.Parent = st
		-- カードの中も、上から光がさす
		local bgG = Instance.new("UIGradient")
		bgG.Rotation = 90
		bgG.Color = if isSec
			then ColorSequence.new(Color3.fromRGB(190, 140, 40), Color3.fromRGB(80, 50, 10))
			else ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 150)), ColorSequenceKeypoint.new(0.35, Color3.fromRGB(160, 40, 90)), ColorSequenceKeypoint.new(1, Color3.fromRGB(50, 14, 60)) })
		c.BackgroundColor3 = Color3.new(1, 1, 1)
		bgG.Parent = c
		-- 星のきらめき
		local stars = {}
		for k = 1, 7 do
			-- 「✦」の文字は端末のフォントにないと四角になるので、細い光の十字で描く
			local L = 10 + (k % 3) * 5
			local s = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(L, L), Position = UDim2.fromOffset(cx + math.random(-74, 74), cy + math.random(-82, 82)), ZIndex = 7, Parent = stage })
			local bars = {}
			for j, sz in { UDim2.new(1, 0, 0, 2), UDim2.new(0, 2, 1, 0) } do
				local b = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 250, 220), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = sz, ZIndex = 7, Parent = s })
				UI.corner(b, 1)
				local gr = Instance.new("UIGradient")
				gr.Rotation = if j == 1 then 0 else 90
				gr.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) })
				gr.Parent = b
				bars[j] = b
			end
			stars[k] = { s = s, bars = bars, ph = math.random() * 6.28 }
		end
		local t0 = os.clock()
		local conn
		conn = RS.RenderStepped:Connect(function()
			if not c.Parent then
				conn:Disconnect()
				return
			end
			local t = os.clock() - t0
			g.Rotation = (t * 160) % 360
			rays.Rotation = t * 18
			for i, h in halo do
				h.BackgroundTransparency = 0.55 + 0.3 * (0.5 + 0.5 * math.sin(t * 3 + i))
			end
			for _, s in stars do
				local v = 0.5 + 0.5 * math.sin(t * 4 + s.ph)
				for _, b in s.bars do
					b.BackgroundTransparency = 1 - v
				end
				s.s.Rotation = t * 60 + s.ph * 30
			end
		end)
	end
end

-- ガチャの演出：プレゼントが落ちてきて光り、弾けてモンスターが出る。10回はカードが順に並ぶ
local SECC = Color3.fromRGB(255, 224, 102) -- シークレットの金色
function Hatch.gacha(list, done: (() -> ())?)
	local best, sec, ur = 0, false, false
	for _, x in list do
		local m = Monsters[x.id]
		best = math.max(best, RTIER[m and m.r or "Common"] or 0)
		sec = sec or (m ~= nil and m.sec ~= nil)
		ur = ur or (m ~= nil and m.sec == nil and m.r == "Ultra")
	end
	-- ウルトラレアもシークレットと同じくらい派手に（色と文字だけちがう）
	local URC = Color3.fromRGB(255, 90, 90)
	local special = sec or ur
	local spCol = if sec then SECC else URC
	local bg = UI.frame({ BackgroundColor3 = Color3.fromRGB(6, 5, 18), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = hatchGui })
	UI.tween(bg, 0.3, { BackgroundTransparency = 0.05 })
	local stage = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(720, 400), Parent = bg })
	local sk = Instance.new("UIScale")
	sk.Scale = math.clamp(math.min(bg.AbsoluteSize.Y / 420, bg.AbsoluteSize.X / 740), 0.5, 2)
	sk.Parent = stage
	local function flash(t: number, col: Color3?)
		local f = UI.frame({ BackgroundColor3 = col or Color3.new(1, 1, 1), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 15, Parent = bg })
		UI.tween(f, t, { BackgroundTransparency = 1 })
		task.delay(t + 0.05, function()
			f:Destroy()
		end)
	end
	-- プレゼントが落ちてくる
	local gift = Sprite.new("Icon/gift")
	gift.AnchorPoint = Vector2.new(0.5, 0.5)
	gift.Size = UDim2.fromOffset(110, 110)
	gift.Position = UDim2.fromOffset(360, -120)
	gift.ZIndex = 4
	gift.Parent = stage
	local circ = Fx.sheetUI("hatch_circle", stage, 360, 262, 300, 2, true)
	Audio.sfx("g_drop")
	UI.tween(gift, 0.45, { Position = UDim2.fromOffset(360, 190) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.45)
	UI.tween(gift, 0.15, { Size = UDim2.fromOffset(130, 90) })
	task.wait(0.15)
	UI.tween(gift, 0.2, { Size = UDim2.fromOffset(110, 110) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	circ.play(0, 6, 0.7)
	-- ぶるぶる震えて光る（いいのが出るときは長めにためる）
	local bigCharge = best >= 2 or sec
	Audio.sfx(if bigCharge then "g_charge_big" else "g_charge")
	local nShake = if bigCharge then 20 else 10
	for i = 1, nShake do
		gift.Rotation = (if i % 2 == 0 then -1 else 1) * (4 + i * 10 / nShake)
		gift.ImageColor3 = Color3.new(1, 1, 1):Lerp(UI.RARITY[(({ [0] = "Rare", "Epic", "Legendary", "Mythic", "Ultra" })[best]) or "Rare"] or Color3.new(1, 1, 1), i / (nShake * 1.4))
		task.wait(0.06)
	end
	if special then
		-- シークレット・ウルトラレア：画面が暗くなり、時計の魔法陣がプレゼントを包む →「★ シークレット ★」「★ ウルトラレア ★」
		local dim = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = bg })
		UI.tween(dim, 0.4, { BackgroundTransparency = 0.35 })
		gift.ImageColor3 = spCol
		Audio.sfx("g_secret")
		Fx.sheetUI("secret_omen", stage, 360, 190, 420, 3).play(0, 8, 1.7, true)
		task.wait(1.0)
		flash(0.25, spCol)
		task.delay(1.2, function()
			UI.tween(dim, 0.4, { BackgroundTransparency = 1 })
			task.delay(0.45, function()
				dim:Destroy()
			end)
		end)
		local t = UI.text({ Text = if sec then "★ シークレット ★" else "★ ウルトラレア ★", TextSize = 46, TextColor3 = if sec then Color3.fromRGB(255, 246, 192) else Color3.fromRGB(255, 220, 220), Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 20), ZIndex = 20, Parent = stage })
		local st = Instance.new("UIStroke")
		st.Color = if sec then Color3.fromRGB(255, 138, 58) else Color3.fromRGB(200, 20, 60)
		st.Thickness = 3
		st.Parent = t
		UI.pop(t)
		for i = 1, 14 do
			gift.Rotation = (if i % 2 == 0 then -1 else 1) * (6 + i)
			task.wait(0.05)
		end
		task.delay(0.6, function()
			-- UI.text が最初からつける黒い縁取りも消す（残ると黒い文字に見える）。消えたら文字ごと捨てる
			UI.tween(t, 0.3, { TextTransparency = 1 })
			for _, c in t:GetChildren() do
				if c:IsA("UIStroke") then
					UI.tween(c, 0.3, { Transparency = 1 })
				end
			end
			task.delay(0.35, function()
				t:Destroy()
			end)
		end)
	end
	gift:Destroy()
	circ.play(6, 8, 0.4, true)
	Audio.sfx(if best >= 2 or special then "g_burst_big" else "g_burst")
	flash(0.5, if best >= 4 then Color3.fromRGB(255, 216, 74) else nil)
	Fx.sheetUI(if best >= 3 then "hatch_rainbow" else "hatch_burst", stage, 360, 180, if best >= 3 then 520 else 430, 6).play(0, 8, 0.85, true)
	if best >= 4 then
		Fx.sheetUI("hatch_burst", stage, 360, 180, 400, 6).play(0, 8, 0.7, true)
	end
	local function fin(y: number)
		local ok = UI.button({ Text = "OK", Size = UDim2.fromOffset(170, 46), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(360, y), BackgroundColor3 = UI.C.green, ZIndex = 30, Parent = stage }, function()
			bg:Destroy()
			if done then
				done()
			end
		end)
		UI.pop(ok)
	end
	if #list == 1 then
		local x = list[1]
		local m = Monsters[x.id] or { n = x.id, r = "Common" }
		local rar = m.r or "Common"
		local sp1 = m.sec ~= nil or rar == "Ultra"
		if sp1 then
			-- シークレット・ウルトラレア：モンスターの後ろで光がはじけて、リボンの輪が広がる
			Fx.sheetUI("secret_burst", stage, 360, 170, 560, 4).play(0, 8, 1.8, true)
		end
		local aura = Fx.sheetUI("hatch_aura", stage, 360, 170, 360, 1)
		aura.loop(if best >= 3 then 1.0 else 1.4)
		local img = Sprite.new("Mon/" .. x.id, false, x.shiny)
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromOffset(360, 170)
		img.Size = UDim2.fromOffset(10, 10)
		img.ZIndex = 5
		img.Parent = stage
		local _, w = Sprite.content("Mon/" .. x.id)
		local sz = math.clamp((w or 64) * 1.9, 140, 230)
		UI.tween(img, 0.5, { Size = UDim2.fromOffset(sz, sz) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.wait(0.4)
		local nm = UI.text({ Text = m.n, TextSize = 26, TextColor3 = if m.sec then SECC else (UI.RARITY[rar] or Color3.new(1, 1, 1)), Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 286), ZIndex = 8, Parent = stage })
		UI.pop(nm)
		resSfx(RTIER[rar] or 0, sp1)
		UI.text({ Text = (if m.sec then "★シークレット★" elseif rar == "Ultra" then "★ウルトラレア★" else (RNAME[rar] or rar)) .. (if x.shiny then "　色違い！" else "") .. (if x.new then "　NEW!" else ""), TextSize = 15, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 318), ZIndex = 8, Parent = stage })
		if STAMP[rar] then
			local st = UI.text({ Text = if m.sec then "SECRET!!" elseif rar == "Ultra" then "ULTRA!!" else STAMP[rar], TextSize = 40, TextColor3 = if m.sec then SECC else UI.RARITY[rar], Rotation = -12, Size = UDim2.fromOffset(300, 46), Position = UDim2.fromOffset(440, 10), ZIndex = 9, Parent = stage })
			UI.pop(st)
		end
		task.wait(0.4)
		fin(344)
	else
		-- 10回：5×2のカード
		for i, x in list do
			local m = Monsters[x.id] or { n = x.id, r = "Common" }
			local rar = m.r or "Common"
			local col, row = (i - 1) % 5, (i - 1) // 5
			local cx, cy = 360 + (col - 2) * 136, 96 + row * 150
			local c = UI.frame({ BackgroundColor3 = Color3.fromRGB(36, 28, 84), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(124, 138), Position = UDim2.fromOffset(cx, cy), ZIndex = 4, Parent = stage })
			UI.corner(c, 10)
			local isUR = not m.sec and rar == "Ultra"
			local spc = m.sec ~= nil or isUR
			UI.stroke(c, if m.sec then SECC elseif isUR then URC else (UI.RARITY[rar] or UI.C.edge), if spc then 4 elseif (RTIER[rar] or 0) >= 3 then 3 else 1.5, 0)
			if m.sec then
				c.BackgroundColor3 = Color3.fromRGB(106, 74, 16)
			elseif isUR then
				c.BackgroundColor3 = Color3.fromRGB(110, 20, 40)
			end
			if spc then
				holyCard(c, stage, cx, cy, m.sec ~= nil)
			end
			local im = Sprite.new("Mon/" .. x.id, false, x.shiny)
			im.AnchorPoint = Vector2.new(0.5, 0.5)
			im.Size = UDim2.fromOffset(76, 76)
			im.Position = UDim2.new(0.5, 0, 0, 46)
			im.ZIndex = 5
			im.Parent = c
			UI.text({ Text = m.n, TextSize = 11, Size = UDim2.new(1, -4, 0, 14), Position = UDim2.fromOffset(2, 90), ZIndex = 5, Parent = c })
			UI.text({ Text = (if m.sec then "★シークレット" elseif isUR then "★ウルトラレア" else (RNAME[rar] or rar)) .. (if x.new then " NEW" else ""), TextSize = 11, TextColor3 = if m.sec then SECC elseif isUR then Color3.fromRGB(255, 200, 200) else (UI.RARITY[rar] or UI.C.sub), Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 110), ZIndex = 5, Parent = c })
			UI.pop(c)
			local ct = RTIER[rar] or 0
			Audio.sfx("g_card" .. (if spc then 4 else math.min(4, ct + 1)), 0)
			if spc then
				Fx.sheetUI("secret_burst", stage, cx, cy, 300, 3).play(0, 8, 1.4, true)
				flash(0.3, if m.sec then SECC else URC)
			else
				Fx.sheetUI(if (RTIER[rar] or 0) >= 3 then "hatch_rainbow" else "hatch_burst", stage, cx, cy, if (RTIER[rar] or 0) >= 3 then 220 else 150, 6).play(0, 8, 0.6, true)
			end
			task.wait(if spc then 0.7 elseif ct >= 3 then 0.35 else 0.12)
		end
		task.wait(0.15)
		resSfx(best, special)
		fin(330)
	end
end

return Hatch
