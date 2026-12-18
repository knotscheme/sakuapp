-- 孵化の演出：3回タップするごとに足元の魔法陣ができていき、たまごが光をためる → 光になって弾ける → 光の中から生まれる。ひび割れは使わない（描きおこしの連番 hatch_*）。レア度で派手さが変わる
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Monsters = require(ReplicatedStorage:WaitForChild("Shared").Config.Monsters)
local Skills = require(ReplicatedStorage:WaitForChild("Shared").Config.Skills)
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
-- ウルトラレア（シークレットふくむ）：そのキャラの奥義を豪快に見せる。
-- カットイン（シャキーン）→ 影の敵が5体 → ため（地鳴り）→ 一瞬止まって真っ白 → 大爆発＋属性の音・画面ゆれ・ダメージ数字・敵がふっとぶ → キャラがズームで「GET!!」
-- 背景は夜空に属性の色。持っていたキャラ（NEW でない）はスキップできる
local ELTINT = { Fire = Color3.fromRGB(255, 120, 90), Water = Color3.fromRGB(90, 150, 255), Grass = Color3.fromRGB(110, 220, 120), Light = Color3.fromRGB(255, 225, 130), Dark = Color3.fromRGB(170, 100, 255) }
local SHADOWS = nil
local function ultReveal(x, bg: Frame, scale: number)
	local m = Monsters[x.id]
	local SK = Skills[x.id]
	if not m or not SK or not SK.ou then
		return
	end
	if not SHADOWS then
		SHADOWS = {}
		for id, mm in Monsters do
			if mm.r == "Common" and not mm.sec and Sprite.rectOf("Mon/" .. id) then
				table.insert(SHADOWS, id)
			end
		end
		table.sort(SHADOWS)
	end
	local tint = ELTINT[m.el or ""] or ELTINT.Light
	local lay = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = bg })
	local nb = Sprite.new("GachaBg/night")
	nb.Size = UDim2.fromScale(1, 1)
	nb.ScaleType = Enum.ScaleType.Crop
	nb.ImageColor3 = tint
	nb.ImageTransparency = 0.25
	nb.ZIndex = 40
	nb.Parent = lay
	local stg = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(720, 400), ZIndex = 41, Parent = lay })
	local sk = Instance.new("UIScale")
	sk.Scale = scale
	sk.Parent = stg
	local skipped = false
	if not x.new then
		local b = UI.button({ Text = "スキップ", TextSize = 16, Size = UDim2.fromOffset(120, 40), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -16, 1, -16), BackgroundColor3 = UI.C.edge, ZIndex = 70, Parent = lay }, function()
			skipped = true
		end)
		b.ZIndex = 70
	end
	local function hold(t: number)
		local t0 = os.clock()
		while os.clock() - t0 < t and not skipped and lay.Parent do
			task.wait()
		end
	end
	-- 1) カットイン
	Audio.sfx("u_slash", nil, 1.4)
	local d = Fx.cutIn({ rar = "Ultra", el = m.el, tag = "奥義", sub = m.n, name = SK.ou.n, mon = x.id, shiny = x.shiny, parent = lay })
	task.delay(math.max(0, d - 1.3), function()
		if not skipped and lay.Parent then
			Audio.sfx("u_charge", nil, 1.4)
		end
	end)
	hold(d)
	if not skipped then
		-- 2) 左にキャラ、右に影の敵が5体
		local im = Sprite.new("Mon/" .. x.id, true, x.shiny) -- 右の敵を向く
		im.AnchorPoint = Vector2.new(0.5, 1)
		im.Size = UDim2.fromOffset(190, 190)
		im.Position = UDim2.fromOffset(-120, 330)
		im.ZIndex = 5
		im.Parent = stg
		UI.tween(im, 0.25, { Position = UDim2.fromOffset(150, 330) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local pts = { { 430, 250 }, { 560, 230 }, { 480, 330 }, { 630, 320 }, { 540, 170 } }
		local foes = {}
		for i, p in pts do
			local id = if #SHADOWS > 0 then SHADOWS[(i * 7) % #SHADOWS + 1] else x.id
			local f = Sprite.new("Mon/" .. id, true)
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Size = UDim2.fromOffset(90, 90)
			f.Position = UDim2.fromOffset(p[1] + 300, p[2])
			f.ImageColor3 = Color3.fromRGB(25, 12, 40)
			f.ZIndex = 4
			f.Parent = stg
			UI.tween(f, 0.3, { Position = UDim2.fromOffset(p[1], p[2]) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			foes[i] = f
		end
		hold(0.6)
	end
	if not skipped then
		-- 3) 一瞬止まって真っ白 → 大爆発
		local wf = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = lay })
		hold(0.18)
		Audio.sfx("u_blast", nil, 1.4)
		Audio.sfx("u_" .. string.lower(m.el or "light"))
		UI.tween(wf, 0.5, { BackgroundTransparency = 1 })
		task.delay(0.55, function()
			wf:Destroy()
		end)
		local t = Fx.ultShow(SK.sec, m.el, stg, { { 430, 250 }, { 560, 230 }, { 480, 330 }, { 630, 320 }, { 540, 170 } }, 530)
		local nm = UI.text({ Text = SK.ou.n, TextSize = 36, TextColor3 = Color3.fromRGB(255, 226, 120), Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 18), ZIndex = 20, Parent = stg })
		UI.pop(nm)
		-- 画面ゆれ
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 0.9 and stg.Parent do
				local k = 1 - (os.clock() - t0) / 0.9
				stg.Position = UDim2.new(0.5, math.random(-14, 14) * k, 0.5, math.random(-10, 10) * k)
				task.wait()
			end
			stg.Position = UDim2.fromScale(0.5, 0.5)
		end)
		-- ダメージ数字と、ふっとぶ敵
		for i, f in stg:GetChildren() do
			if f:IsA("ImageLabel") and f.ImageColor3 == Color3.fromRGB(25, 12, 40) then
				task.delay(0.25 + i * 0.07, function()
					if not f.Parent then
						return
					end
					local n = math.random(600000, 999999)
					local dn = UI.text({ Text = string.format("%d,%03d", n // 1000, n % 1000), TextSize = 30, TextColor3 = Color3.fromRGB(255, 200, 60), Size = UDim2.fromOffset(200, 36), AnchorPoint = Vector2.new(0.5, 0.5), Position = f.Position - UDim2.fromOffset(0, 50), Rotation = math.random(-8, 8), ZIndex = 25, Parent = stg })
					UI.pop(dn)
					UI.tween(dn, 1.0, { Position = dn.Position - UDim2.fromOffset(0, 40), TextTransparency = 1 })
					UI.tween(f, 0.6, { Position = f.Position + UDim2.fromOffset(math.random(120, 260), math.random(-160, -60)), Rotation = math.random(200, 540), ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
				end)
			end
		end
		task.delay(1.1, function()
			if not skipped and lay.Parent then
				Audio.sfx("u_ring", nil, 1.4)
			end
		end)
		hold(t + 0.3)
		nm:Destroy()
	end
	if not skipped then
		-- 4) キャラがズームで寄って「GET!!」
		for _, c in stg:GetChildren() do
			if c:IsA("ImageLabel") or c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		Fx.sheetUI("hatch_rainbow", stg, 360, 190, 560, 3).play(0, 8, 1.2, true)
		local big = Sprite.new("Mon/" .. x.id, false, x.shiny)
		big.AnchorPoint = Vector2.new(0.5, 0.5)
		big.Size = UDim2.fromOffset(40, 40)
		big.Position = UDim2.fromOffset(360, 190)
		big.ZIndex = 6
		big.Parent = stg
		UI.tween(big, 0.35, { Size = UDim2.fromOffset(300, 300) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		Audio.sfx("u_get", nil, 1.4)
		task.wait(0.3)
		local st = UI.text({ Text = "GET!!", TextSize = 64, TextColor3 = Color3.fromRGB(255, 220, 80), Rotation = -12, Size = UDim2.fromOffset(300, 70), Position = UDim2.fromOffset(450, 40), ZIndex = 20, Parent = stg })
		UI.pop(st)
		local nm = UI.text({ Text = m.n, TextSize = 30, TextColor3 = tint, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 346), ZIndex = 20, Parent = stg })
		UI.pop(nm)
		hold(1.6)
	end
	lay:Destroy()
end

-- ガチャのはじめの空：結果で空が変わる（青空＝レアまで／夜＝エピック／夜＋流れ星＝レジェンド／金の流れ星＝ミシック／流星群＝ウルトラ以上）
-- たまに特別な演出：夕焼け→夜・虹（エピック）、サンタのそり（ミシック・クリスマス）、鳳凰（ウルトラ）、神竜（ウルトラ・神竜祭）、日食（シークレット確定）
-- 絵：GachaBg/day・sunset・night、Fx/gsky_*（鳥・鳳凰・流れ星。竜・そり・虹・月は絵があるときだけ）
local function skyIntro(bg: Frame, stage: Frame, r: number, sec: boolean, kind: string?, W: (number) -> ())
	local cur: ImageLabel? = nil
	local function S(n: string)
		Audio.sfx(n, 0, 1.6)
	end
	local function setSky(name: string, t: number)
		if name == "day" then
			S("s_day")
		elseif name == "night" then
			S("s_night")
		end
		local s = Sprite.new("GachaBg/" .. name)
		s.Size = UDim2.fromScale(1, 1)
		s.ScaleType = Enum.ScaleType.Crop
		s.ImageTransparency = 1
		s.ZIndex = 0
		s.Parent = bg
		UI.tween(s, t, { ImageTransparency = 0 })
		local old = cur
		cur = s
		if old then
			task.delay(t + 0.05, function()
				old:Destroy()
			end)
		end
	end
	local function has(n: string): boolean
		return Sprite.rectOf("Fx/" .. n) ~= nil
	end
	local function img(n: string, w: number, h: number, x: number, y: number, z: number?): ImageLabel
		local im = Sprite.new("Fx/" .. n)
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Size = UDim2.fromOffset(w, h)
		im.Position = UDim2.fromOffset(x, y)
		im.ZIndex = z or 2
		im.Parent = stage
		return im
	end
	-- はばたき（コマを順に切りかえ）しながら左から右へ
	local function flyer(base: string, nf: number, w: number, h: number, y: number, dur: number, z: number?, wob: number?): ImageLabel
		local im = img(base .. "1", w, h, -160, y, z)
		UI.tween(im, dur, { Position = UDim2.fromOffset(880, y - (wob or 0)) }, Enum.EasingStyle.Linear)
		task.spawn(function()
			local i = 0
			while im.Parent do
				i = i % nf + 1
				Sprite.apply(im, "Fx/" .. base .. i)
				task.wait(0.11)
			end
		end)
		task.delay(dur + 0.05, function()
			im:Destroy()
		end)
		return im
	end
	-- 遠くから小さく現れ、うねりながら大きくなってこちらへ向かい、画面の手前を通りすぎる（竜・サンタ）
	local function approach(base: string, nf: number, w: number, h: number, dur: number, wave: number, trail: Color3?, from: Vector2?, mid: Vector2?, to: Vector2?)
		local a = from or Vector2.new(90, 80)
		local b2, c = mid or Vector2.new(330, 120), to or Vector2.new(900, 420)
		local back = if c.X < a.X then 1 else -1 -- 後ろ（軌跡を残す側）
		local im = img(base .. "1", w * 0.2, h * 0.2, a.X, a.Y, 3)
		local t0 = os.clock()
		task.spawn(function()
			local i, last = 0, 0
			while im.Parent do
				local p = math.min(1, (os.clock() - t0) / dur)
				-- 左上の遠く → 真ん中 → 右下の手前（3点のなめらかな曲線）
				local pos = a:Lerp(b2, p):Lerp(b2:Lerp(c, p), p)
				local k = 0.2 + 2.0 * p ^ 2.2
				pos += Vector2.new(0, math.sin(p * math.pi * 3) * wave * k)
				im.Position = UDim2.fromOffset(pos.X, pos.Y)
				im.Size = UDim2.fromOffset(w * k, h * k)
				im.ZIndex = if p > 0.6 then 12 else 3
				if os.clock() - last > 0.12 then
					last = os.clock()
					i = i % nf + 1
					Sprite.apply(im, "Fx/" .. base .. i)
					if trail then
						local q = img("gfx_spark", 18 * k, 18 * k, pos.X + back * w * k * 0.35, pos.Y, 2)
						q.ImageColor3 = trail
						UI.tween(q, 0.8, { Position = q.Position + UDim2.fromOffset(0, 30 * k), ImageTransparency = 1 })
						task.delay(0.85, function()
							q:Destroy()
						end)
					end
				end
				if p >= 1 then
					break
				end
				task.wait()
			end
			im:Destroy()
		end)
	end
	local function birds(blue: boolean)
		S("s_birds")
		for i = 1, 6 do
			local k = if i % 2 == 0 then "gsky_white" else "gsky_sparrow"
			task.delay(i * 0.12, function()
				if stage.Parent then
					flyer(k, 3, 40, 34, 60 + (i * 37) % 140, 1.8 + (i % 3) * 0.2, 2, 30)
				end
			end)
		end
		if blue then
			task.delay(1.0, function()
				if not stage.Parent then
					return
				end
				local b = flyer("gsky_blue", 3, 60, 42, 120, 1.6, 3, 20)
				S("g_card2")
				-- きらきらを落としていく
				task.spawn(function()
					while b.Parent do
						local p = img("gfx_spark", 12, 12, b.Position.X.Offset - 20, b.Position.Y.Offset, 2)
						p.ImageColor3 = Color3.fromRGB(150, 210, 255)
						UI.tween(p, 0.6, { Position = p.Position + UDim2.fromOffset(0, 30), ImageTransparency = 1 })
						task.delay(0.65, function()
							p:Destroy()
						end)
						task.wait(0.08)
					end
				end)
			end)
		end
	end
	-- 流れ星（頭が左下・尾が右上の絵。右上から左下へ流れる）
	local function star(i: number, x: number, y: number, sz: number, dur: number, col: Color3?)
		S("s_whoosh")
		local s = img("gsky_star" .. i, sz, sz, x, y, 2)
		if col then
			s.ImageColor3 = col
		end
		UI.tween(s, dur, { Position = UDim2.fromOffset(x - sz * 1.6, y + sz * 1.3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(dur * 0.7, function()
			UI.tween(s, dur * 0.3, { ImageTransparency = 1 })
		end)
		task.delay(dur + 0.05, function()
			s:Destroy()
		end)
		return s
	end
	local function shower()
		S("s_shower")
		S("g_secret")
		for k = 1, 16 do
			task.delay(k * 0.09, function()
				if stage.Parent then
					star(1 + k % 3, math.random(250, 900), math.random(-80, 120), math.random(70, 150), math.random(6, 10) / 10)
				end
			end)
		end
		W(1.9)
	end
	local function twinkle(n: number)
		for _ = 1, n do
			local p = img("gfx_spark", 18, 18, math.random(40, 680), math.random(20, 200), 2)
			p.ImageTransparency = 1
			p.ImageColor3 = Color3.fromRGB(255, 250, 220)
			UI.tween(p, 0.4, { ImageTransparency = 0 })
			task.delay(0.5, function()
				UI.tween(p, 0.5, { ImageTransparency = 1 })
				task.delay(0.55, function()
					p:Destroy()
				end)
			end)
			W(0.09)
		end
	end
	-- 冥界祭：空が赤くそまり、赤い月がのぼって、コウモリの群れが横切る
	local function meikaiSky(big: boolean)
		setSky("night", 0.3)
		local tint = UI.frame({ BackgroundColor3 = Color3.fromRGB(120, 0, 20), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = bg })
		UI.tween(tint, 0.8, { BackgroundTransparency = 0.55 })
		local mo = img("gsky_bmoon", 190, 190, 380, 120, 2)
		mo.ImageTransparency = 1
		S("u_dark")
		UI.tween(mo, 0.9, { ImageTransparency = 0 })
		W(0.8)
		S("s_drone")
		for i = 1, (if big then 9 else 6) do
			task.delay(i * 0.12, function()
				if stage.Parent then
					local sz = 50 + (i * 23) % 50
					flyer("gsky_bat", 3, sz, sz, 90 + (i * 47) % 260, 1.4 + (i % 3) * 0.3, if i % 3 == 0 then 12 else 3, 30)
				end
			end)
		end
		W(1.6)
		if big then
			S("u_blast")
			UI.tween(mo, 0.4, { Size = UDim2.fromOffset(260, 260) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local fl = UI.frame({ BackgroundColor3 = Color3.fromRGB(200, 20, 40), BackgroundTransparency = 0.3, Size = UDim2.fromScale(1, 1), ZIndex = 15, Parent = bg })
			UI.tween(fl, 0.5, { BackgroundTransparency = 1 })
			task.delay(0.55, function()
				fl:Destroy()
			end)
			W(0.7)
		end
		UI.tween(mo, 0.5, { ImageTransparency = 1 })
		UI.tween(tint, 0.5, { BackgroundTransparency = 1 })
		task.delay(0.55, function()
			mo:Destroy()
			tint:Destroy()
		end)
	end
	-- おとぎの国：かぼちゃの馬車がキラキラを残して右から左へ空を走る
	local function otogiSky(day: boolean)
		if day then
			setSky("day", 0.3)
			W(0.4)
		end
		S("s_bells")
		local y = 190
		local ca = img("gsky_pump1", 260, 143, 900, y, 4)
		local t0, DUR = os.clock(), 2.4
		task.spawn(function()
			local last = 0
			while ca.Parent do
				local p = math.min(1, (os.clock() - t0) / DUR)
				local x = 900 - 1180 * p
				local yy = y - math.sin(p * math.pi) * 60 + math.sin(p * math.pi * 6) * 6
				ca.Position = UDim2.fromOffset(x, yy)
				ca.Rotation = math.sin(p * math.pi * 6) * 3
				if os.clock() - last > 0.04 then
					last = os.clock()
					local q = img("gfx_spark", math.random(12, 26), 0, x + math.random(100, 180), yy + math.random(-30, 40), 3)
					q.Size = UDim2.fromOffset(q.Size.X.Offset, q.Size.X.Offset)
					q.ImageColor3 = if math.random() < 0.5 then Color3.fromRGB(255, 220, 120) else Color3.fromRGB(255, 170, 220)
					UI.tween(q, 0.9, { Position = q.Position + UDim2.fromOffset(math.random(0, 30), math.random(20, 50)), ImageTransparency = 1 })
					task.delay(0.95, function()
						q:Destroy()
					end)
				end
				if p >= 1 then
					break
				end
				task.wait()
			end
			ca:Destroy()
		end)
		W(DUR)
	end
	local roll = math.random()
	if sec then
		-- シークレット確定：夜空の月が欠けて日食 → 金色の光 → 流星群
		setSky("night", 0.3)
		W(0.5)
		if has("gsky_moon") and has("gsky_eclipse") then
			local mo = img("gsky_moon", 150, 150, 360, 110, 2)
			mo.ImageTransparency = 1
			UI.tween(mo, 0.5, { ImageTransparency = 0 })
			W(0.8)
			local ec = img("gsky_eclipse", 190, 190, 360, 110, 3)
			ec.ImageTransparency = 1
			S("u_dark")
			S("s_drone")
			UI.tween(ec, 1.0, { ImageTransparency = 0 })
			UI.tween(mo, 1.0, { ImageTransparency = 1 })
			W(1.1)
			S("u_ring")
			UI.tween(ec, 0.4, { Size = UDim2.fromOffset(240, 240) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			W(0.6)
			task.delay(2.0, function()
				UI.tween(ec, 0.4, { ImageTransparency = 1 })
				task.delay(0.45, function()
					ec:Destroy()
					mo:Destroy()
				end)
			end)
		end
		shower()
	elseif r >= 5 then
		if kind == "shinryu" and has("gsky_rise") and roll < 0.35 then
			-- 神竜祭：暗やみ → 竜の目のアップ（閉じている）→ カッと開く → 雲の下から竜が天へ昇り、光の柱 → 流星群
			setSky("night", 0.3)
			local dark = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 16, Parent = bg })
			S("u_charge")
			local function eyeImg(n: string): ImageLabel
				local e = Sprite.new("GachaBg/" .. n)
				e.AnchorPoint = Vector2.new(0.5, 0.5)
				e.Position = UDim2.fromScale(0.5, 0.5)
				e.Size = UDim2.fromScale(1, 1)
				e.ScaleType = Enum.ScaleType.Crop
				e.ZIndex = 17
				e.Parent = bg
				return e
			end
			S("s_heart")
			local ec = eyeImg("eye_c")
			ec.ImageTransparency = 1
			UI.tween(ec, 0.8, { ImageTransparency = 0, Size = UDim2.fromScale(1.08, 1.08) })
			W(1.3)
			-- カッ
			local eo = eyeImg("eye_o")
			eo.Size = ec.Size
			ec:Destroy()
			S("u_blast")
			S("s_roar")
			local fl = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 220, 120), BackgroundTransparency = 0.2, Size = UDim2.fromScale(1, 1), ZIndex = 18, Parent = bg })
			UI.tween(fl, 0.4, { BackgroundTransparency = 1 })
			task.spawn(function()
				local t0 = os.clock()
				while eo.Parent and os.clock() - t0 < 0.7 do
					eo.Position = UDim2.new(0.5, math.random(-10, 10), 0.5, math.random(-8, 8))
					task.wait(0.03)
				end
				eo.Position = UDim2.fromScale(0.5, 0.5)
			end)
			UI.tween(eo, 0.9, { Size = UDim2.fromScale(1.3, 1.3) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			W(0.9)
			UI.tween(eo, 0.3, { ImageTransparency = 1 })
			UI.tween(dark, 0.3, { BackgroundTransparency = 1 })
			task.delay(0.35, function()
				eo:Destroy()
				fl:Destroy()
				dark:Destroy()
			end)
			-- 雲の下から天へ昇る
			local front = {}
			if has("gsky_cloud3") then
				for i = 1, 4 do
					local cl = img("gsky_cloud" .. (i % 3 + 1), 360, 190, -40 + i * 200, 400 + (i % 2) * 20, 13)
					table.insert(front, cl)
				end
			end
			local ri = img("gsky_rise", 270, 900, 360, 900, 4)
			S("s_rise")
			UI.tween(ri, 1.4, { Position = UDim2.fromOffset(380, -700) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.spawn(function()
				while ri.Parent and ri.Position.Y.Offset > -650 do
					local q = img("gfx_spark", math.random(14, 30), math.random(14, 30), ri.Position.X.Offset + math.random(-110, 110), ri.Position.Y.Offset + math.random(0, 400), 3)
					q.ImageColor3 = Color3.fromRGB(255, 220, 120)
					UI.tween(q, 0.8, { Position = q.Position + UDim2.fromOffset(0, 60), ImageTransparency = 1 })
					task.delay(0.85, function()
						q:Destroy()
					end)
					task.wait(0.03)
				end
				ri:Destroy()
			end)
			W(1.2)
			-- 光の柱
			local pl = img("gfx_pillar", 160, 0, 380, 440, 5)
			pl.AnchorPoint = Vector2.new(0.5, 1)
			pl.ImageColor3 = Color3.fromRGB(255, 225, 130)
			UI.tween(pl, 0.4, { Size = UDim2.fromOffset(220, 700) })
			S("u_ring")
			W(0.7)
			UI.tween(pl, 0.6, { ImageTransparency = 1 })
			for _, cl in front do
				UI.tween(cl, 0.6, { Position = cl.Position + UDim2.fromOffset(0, 200), ImageTransparency = 1 })
			end
			task.delay(0.65, function()
				pl:Destroy()
				for _, cl in front do
					cl:Destroy()
				end
			end)
			shower()
		elseif kind == "shinryu" and has("gsky_dragon1") and roll < 0.55 then
			-- 神竜祭：神竜が雲の間を泳ぐ → 咆哮 → 流星群
			setSky("night", 0.3)
			W(0.4)
			S("u_charge")
			-- 雲が流れる（奥の雲はゆっくり・手前の雲は大きく速く）。竜は雲の間をくぐる
			if has("gsky_cloud1") then
				for i = 1, 7 do
					local front = i % 3 == 0
					local sz = if front then 1.6 else 0.6 + (i % 3) * 0.2
					local cl = img("gsky_cloud" .. (i % 3 + 1), 200 * sz, 106 * sz, 820 + (i * 97) % 300, 60 + (i * 53) % 260, if front then 13 else 2)
					cl.ImageTransparency = if front then 0.05 else 0.25
					UI.tween(cl, if front then 1.6 else 3.2, { Position = cl.Position - UDim2.fromOffset(if front then 1400 else 1100, 0) }, Enum.EasingStyle.Linear)
					task.delay(3.3, function()
						cl:Destroy()
					end)
				end
			end
			-- 神竜：コマを切りかえず、1枚の絵をなめらかに大きくうねらせて雲の奥を横切る。まわりに金の光の粒・遠くで稲光
			S("s_roar")
			local useLong = has("gsky_long")
			local dr = img(if useLong then "gsky_long" else "gsky_dragon2", if useLong then 760 else 560, if useLong then 252 else 256, -360, 230, 3)
			local t0 = os.clock()
			local DUR = 2.4
			task.spawn(function()
				local last = 0
				while dr.Parent do
					local p = math.min(1, (os.clock() - t0) / DUR)
					local e = p * p * (3 - 2 * p)
					local x = -360 + 1440 * e
					local y = 230 - 90 * math.sin(p * math.pi) + math.sin(p * math.pi * 4) * 14
					dr.Position = UDim2.fromOffset(x, y)
					dr.Rotation = math.cos(p * math.pi * 4) * 5 - math.cos(p * math.pi) * 8
					if os.clock() - last > 0.03 then
						last = os.clock()
						local q = img("gfx_spark", math.random(14, 30), 0, x - math.random(120, 260), y + math.random(-50, 50), 2)
						q.Size = UDim2.fromOffset(q.Size.X.Offset, q.Size.X.Offset)
						q.ImageColor3 = Color3.fromRGB(255, 215 + math.random(0, 40), 120)
						UI.tween(q, 0.9, { Position = q.Position + UDim2.fromOffset(-30, math.random(10, 40)), ImageTransparency = 1 })
						task.delay(0.95, function()
							q:Destroy()
						end)
					end
					if p >= 1 then
						break
					end
					task.wait()
				end
				dr:Destroy()
			end)
			-- 遠くで稲光
			for i = 1, 3 do
				task.delay(0.3 + i * 0.5, function()
					if not stage.Parent then
						return
					end
					local bt = img("gfx_bolt", 90, 150, math.random(80, 640), 80, 1)
					bt.ImageColor3 = Color3.fromRGB(255, 240, 190)
					bt.ImageTransparency = 0.2
					local fl = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 245, 210), BackgroundTransparency = 0.7, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = bg })
					UI.tween(fl, 0.25, { BackgroundTransparency = 1 })
					UI.tween(bt, 0.3, { ImageTransparency = 1 })
					task.delay(0.35, function()
						fl:Destroy()
						bt:Destroy()
					end)
				end)
			end
			W(DUR)
			-- 金の光の輪がはじけて流星群へ
			local rg = img("gfx_ring", 60, 38, 360, 200, 14)
			rg.ImageColor3 = Color3.fromRGB(255, 220, 120)
			UI.tween(rg, 0.6, { Size = UDim2.fromOffset(900, 570), ImageTransparency = 1 })
			task.delay(0.65, function()
				rg:Destroy()
			end)
			S("u_blast")
			local fl = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 240, 200), BackgroundTransparency = 0.1, Size = UDim2.fromScale(1, 1), ZIndex = 15, Parent = bg })
			UI.tween(fl, 0.5, { BackgroundTransparency = 1 })
			task.delay(0.55, function()
				fl:Destroy()
			end)
			W(1.3)
			shower()
		elseif kind == "meikai" and has("gsky_bmoon") and has("gsky_bat1") and roll < 0.6 then
			meikaiSky(true)
			shower()
		elseif kind == "otogi" and has("gsky_pump1") and roll < 0.6 then
			otogiSky(true)
			setSky("sunset", 0.6)
			W(0.6)
			setSky("night", 0.6)
			W(0.5)
			shower()
		elseif roll < 0.3 then
			-- 鳳凰：青空 → 鳥が逃げる → 鳳凰が炎をまとって横切る → 空が燃えて夜 → 流星群
			setSky("day", 0.3)
			W(0.3)
			for i = 1, 6 do
				local b = img(if i % 2 == 0 then "gsky_white1" else "gsky_sparrow1", 40, 34, 200 + i * 50, 120 + (i * 31) % 90, 2)
				UI.tween(b, 0.7, { Position = UDim2.fromOffset(-120 - i * 20, -60) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				task.delay(0.75, function()
					b:Destroy()
				end)
			end
			W(0.6)
			S("u_fire")
			S("s_cry")
			local ph = flyer("gsky_phoenix", 3, 210, 150, 170, 2.0, 3, 40)
			task.spawn(function()
				while ph.Parent do
					local p = img("gfx_spark", 26, 26, ph.Position.X.Offset - 70, ph.Position.Y.Offset + 20, 2)
					p.ImageColor3 = Color3.fromRGB(255, 140 + math.random(0, 80), 40)
					UI.tween(p, 0.7, { Position = p.Position + UDim2.fromOffset(math.random(-20, 0), math.random(10, 40)), ImageTransparency = 1, Size = UDim2.fromOffset(8, 8) })
					task.delay(0.75, function()
						p:Destroy()
					end)
					task.wait(0.04)
				end
			end)
			W(1.0)
			setSky("sunset", 0.6)
			W(0.8)
			setSky("night", 0.6)
			W(0.6)
			shower()
		else
			setSky("night", 0.3)
			W(0.4)
			shower()
		end
	elseif r == 4 then
		setSky("night", 0.3)
		W(0.5)
		if kind == "meikai" and has("gsky_bmoon") and has("gsky_bat1") and roll < 0.5 then
			meikaiSky(false)
		elseif kind == "otogi" and has("gsky_pump1") and roll < 0.5 then
			otogiSky(false)
		elseif kind == "xmas" and has("gsky_moon") and has("gsky_sleigh1") and roll < 0.4 then
			-- クリスマス：満月の前をサンタのそりが横切る
			local mo = img("gsky_moon", 170, 170, 470, 110, 2)
			mo.ImageTransparency = 1
			UI.tween(mo, 0.5, { ImageTransparency = 0 })
			W(0.5)
			S("s_bells")
			if has("gsky_sleighf1") then
				-- 斜め前向きのそり：月から左下の手前へ向かってくる
				approach("gsky_sleighf", 2, 300, 218, 2.6, 8, Color3.fromRGB(255, 240, 180), Vector2.new(470, 110), Vector2.new(400, 170), Vector2.new(-220, 440))
			else
				approach("gsky_sleigh", 2, 300, 80, 2.6, 6, Color3.fromRGB(255, 240, 180), Vector2.new(470, 110))
			end
			W(2.6)
			UI.tween(mo, 0.4, { ImageTransparency = 1 })
			task.delay(0.45, function()
				mo:Destroy()
			end)
		elseif roll < 0.35 then
			-- 白い流れ星が途中で金色に変わる
			local s = star(3, 700, 0, 150, 1.4)
			S("u_ring")
			W(0.6)
			UI.tween(s, 0.3, { ImageColor3 = Color3.fromRGB(255, 205, 80), Size = UDim2.fromOffset(200, 200) })
			local fl = UI.frame({ BackgroundColor3 = Color3.fromRGB(255, 220, 120), BackgroundTransparency = 0.2, Size = UDim2.fromScale(1, 1), ZIndex = 15, Parent = bg })
			UI.tween(fl, 0.3, { BackgroundTransparency = 1 })
			task.delay(0.35, function()
				fl:Destroy()
			end)
			W(0.9)
		else
			local s = star(3, 700, 0, 190, 1.4, Color3.fromRGB(255, 210, 90))
			S("u_ring")
			task.spawn(function()
				while s.Parent do
					local p = img("gfx_spark", 14, 14, s.Position.X.Offset - 50, s.Position.Y.Offset + 40, 2)
					p.ImageColor3 = Color3.fromRGB(255, 215, 90)
					UI.tween(p, 0.8, { Position = p.Position + UDim2.fromOffset(0, 50), ImageTransparency = 1 })
					task.delay(0.85, function()
						p:Destroy()
					end)
					task.wait(0.05)
				end
			end)
			W(1.5)
		end
	elseif r == 3 then
		-- 夜空…少し静かになってから流れ星
		setSky("night", 0.3)
		W(0.9)
		star(2, 680, 10, 140, 1.2)
		S("u_ring")
		W(1.2)
	elseif r == 2 then
		if roll < 0.25 then
			-- 青空 → 鳥 → 夕焼け → 夜
			setSky("day", 0.3)
			birds(false)
			W(1.2)
			setSky("sunset", 0.7)
			W(0.8)
			setSky("night", 0.7)
			twinkle(6)
		elseif roll < 0.5 and has("gsky_rainbow") then
			-- 青空に大きな虹
			setSky("day", 0.3)
			W(0.4)
			local rb = img("gsky_rainbow", 520, 300, 360, 180, 1)
			rb.ImageTransparency = 1
			S("u_light")
			UI.tween(rb, 1.0, { ImageTransparency = 0.1 })
			W(1.6)
			UI.tween(rb, 0.5, { ImageTransparency = 1 })
			task.delay(0.55, function()
				rb:Destroy()
			end)
		else
			setSky("night", 0.3)
			W(0.3)
			twinkle(8)
		end
		W(0.3)
	else
		setSky("day", 0.3)
		birds(r == 1)
		W(if r == 1 then 1.9 else 1.3)
	end
	-- 箱の演出のあいだは空を少し暗くして箱を目立たせる
	if cur then
		UI.tween(cur, 0.4, { ImageColor3 = Color3.fromRGB(150, 150, 170) })
	end
end

function Hatch.gacha(list, done: (() -> ())?, kind: string?)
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
	-- 右上の「スキップ」：演出を早送りして結果へ（NEW のウルトラレアの奥義だけは見せる）
	local skip = false
	local function W(t: number)
		local t0 = os.clock()
		while os.clock() - t0 < t and not skip do
			task.wait()
		end
	end
	local skipBtn = UI.button({ Text = "スキップ", TextSize = 15, Size = UDim2.fromOffset(110, 38), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), BackgroundColor3 = UI.C.edge, ZIndex = 35, Parent = bg }, function()
		skip = true
	end)
	skipBtn.ZIndex = 35
	local function flash(t: number, col: Color3?)
		local f = UI.frame({ BackgroundColor3 = col or Color3.new(1, 1, 1), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 15, Parent = bg })
		UI.tween(f, t, { BackgroundTransparency = 1 })
		task.delay(t + 0.05, function()
			f:Destroy()
		end)
	end
	-- レア度の段階 r：0 コモン / 1 レア / 2 エピック / 3 レジェンド / 4 ミシック / 5 ウルトラ・シークレット
	local R6 = { Common = 0, Rare = 1, Epic = 2, Legendary = 3, Mythic = 4, Ultra = 5 }
	local r, bestId = 0, list[1] and list[1].id
	for _, x in list do
		local m = Monsters[x.id]
		local v = if m and m.sec then 5 else (R6[m and m.r or "Common"] or 0)
		if v > r or (v == r and bestId == nil) then
			r, bestId = v, x.id
		end
	end
	if r == 0 and list[1] then
		bestId = list[1].id
	end
	Audio.duck(true)
	skyIntro(bg, stage, r, sec, kind, W)
	-- 季節の粒（クリスマス：雪、神竜祭：金の粒）
	local snow = kind == "xmas"
	task.spawn(function()
		while bg.Parent do
			local p = Sprite.new("Fx/gfx_spark")
			local s = math.random(10, 22)
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Size = UDim2.fromOffset(s, s)
			p.ImageColor3 = if snow then Color3.fromRGB(235, 245, 255) else Color3.fromRGB(255, 214, 90)
			p.ImageTransparency = 0.25
			p.Position = UDim2.fromOffset(math.random(-20, 740), -20)
			p.ZIndex = 1
			p.Parent = stage
			UI.tween(p, math.random(30, 50) / 10, { Position = p.Position + UDim2.fromOffset(math.random(-60, 60), 460), Rotation = math.random(-180, 180), ImageTransparency = 1 }, Enum.EasingStyle.Linear)
			task.delay(5.2, function()
				p:Destroy()
			end)
			task.wait(0.12)
		end
	end)
	-- 箱の色：銀（〜エピック）・金（レジェンド）・虹（ミシック以上）。いいのが出るときだけ時々「昇格」：1つ下の色から始まって途中で変わる
	local BOX = { "silver", "gold", "rainbow" }
	local boxLv = if r >= 4 then 3 elseif r == 3 then 2 else 1
	local promo = boxLv >= 2 and math.random() < 0.25
	local curLv = if promo then boxLv - 1 else boxLv
	local gift = Sprite.new("Fx/gbox_" .. BOX[curLv])
	gift.AnchorPoint = Vector2.new(0.5, 0.5)
	gift.Size = UDim2.fromOffset(140, 154)
	gift.Position = UDim2.fromOffset(360, -120)
	gift.ZIndex = 4
	gift.Parent = stage
	local circ = Fx.sheetUI("hatch_circle", stage, 360, 262, 300, 2, true)
	Audio.sfx("g_drop", nil, 1.4)
	if r >= 3 then
		-- いい箱はゆっくり降りてくる
		UI.tween(gift, 1.0, { Position = UDim2.fromOffset(360, 190) }, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
		W(1.0)
	else
		UI.tween(gift, 0.45, { Position = UDim2.fromOffset(360, 190) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		W(0.45)
		UI.tween(gift, 0.15, { Size = UDim2.fromOffset(160, 126) })
		W(0.15)
		UI.tween(gift, 0.2, { Size = UDim2.fromOffset(140, 154) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	end
	circ.play(0, 6, 0.7)
	local function shake(n: number, amp: number)
		for i = 1, n do
			gift.Rotation = (if i % 2 == 0 then -1 else 1) * (amp + i * 8 / n)
			W(0.06)
		end
		gift.Rotation = 0
	end
	local function fxImg(name: string, w: number, h: number, x: number, y: number, z: number, col: Color3?)
		local im = Sprite.new("Fx/" .. name)
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Size = UDim2.fromOffset(w, h)
		im.Position = UDim2.fromOffset(x, y)
		im.ZIndex = z
		if col then
			im.ImageColor3 = col
		end
		im.Parent = stage
		return im
	end
	local function fade(im: GuiObject, t: number)
		UI.tween(im, t, { ImageTransparency = 1 })
		task.delay(t + 0.05, function()
			im:Destroy()
		end)
	end
	Audio.sfx(if r >= 3 then "g_charge_big" else "g_charge")
	shake(if r >= 3 then 16 else 8, 3)
	-- 昇格：一度止まって…ひびが入り、光って上の色の箱に変わる
	if promo then
		W(0.5)
		gift.Image = ""
		Sprite.apply(gift, "Fx/gbox_" .. BOX[curLv] .. "_c")
		Audio.sfx("g_charge_big", nil, 1.4)
		shake(10, 5)
		flash(0.35, if boxLv == 3 then Color3.fromRGB(255, 160, 255) else Color3.fromRGB(255, 220, 100))
		curLv = boxLv
		Sprite.apply(gift, "Fx/gbox_" .. BOX[curLv])
		UI.tween(gift, 0.12, { Size = UDim2.fromOffset(176, 194) })
		W(0.12)
		UI.tween(gift, 0.25, { Size = UDim2.fromOffset(140, 154) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local up = UI.text({ Text = "昇格！", TextSize = 38, TextColor3 = Color3.fromRGB(255, 230, 120), Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, 40), ZIndex = 20, Parent = stage })
		UI.pop(up)
		task.delay(0.9, function()
			up:Destroy()
		end)
		W(0.6)
	end
	-- カットイン：黒い帯が走り、いちばんいいモンスターが横切る
	local function cutIn(txt: string, col: Color3)
		local band = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(2000, 0), Position = UDim2.fromOffset(360, 190), ZIndex = 18, Parent = stage })
		UI.stroke(band, col, 3, 0)
		UI.tween(band, 0.15, { Size = UDim2.fromOffset(2000, 130) })
		local mon = Sprite.new("Mon/" .. tostring(bestId))
		mon.AnchorPoint = Vector2.new(0.5, 0.5)
		mon.Size = UDim2.fromOffset(150, 150)
		mon.Position = UDim2.fromOffset(900, 190)
		mon.ImageColor3 = Color3.new(0, 0, 0)
		mon.ZIndex = 19
		mon.Parent = stage
		local t = UI.text({ Text = txt, TextSize = 40, TextColor3 = col, Size = UDim2.fromOffset(400, 50), Position = UDim2.fromOffset(-400, 166), ZIndex = 20, Parent = stage })
		UI.tween(mon, 0.35, { Position = UDim2.fromOffset(470, 190) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		UI.tween(t, 0.35, { Position = UDim2.fromOffset(60, 166) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		Audio.sfx("g_secret", nil, 1.4)
		W(1.0)
		UI.tween(mon, 0.2, { Position = UDim2.fromOffset(-200, 190) })
		UI.tween(t, 0.2, { Position = UDim2.fromOffset(900, 166) })
		UI.tween(band, 0.2, { Size = UDim2.fromOffset(2000, 0) })
		W(0.22)
		band:Destroy()
		mon:Destroy()
		t:Destroy()
	end
	if r == 1 then
		-- レア：青い輪が広がる
		local rg = fxImg("gfx_ring", 60, 38, 360, 240, 3, Color3.fromRGB(120, 190, 255))
		UI.tween(rg, 0.5, { Size = UDim2.fromOffset(360, 230) })
		fade(rg, 0.6)
		W(0.3)
	elseif r == 2 then
		-- エピック：紫のいなずま×3、箱にひび
		for i = 1, 3 do
			local b = fxImg("gfx_bolt", 90, 150, 360 + (i - 2) * 70, 110, 6, Color3.fromRGB(210, 140, 255))
			b.Rotation = (i - 2) * 12
			flash(0.15, Color3.fromRGB(170, 90, 255))
			Audio.sfx("g_charge", nil, 1.4)
			fade(b, 0.35)
			if i == 3 then
				Sprite.apply(gift, "Fx/gbox_" .. BOX[curLv] .. "_c")
			end
			shake(3, 6)
			W(0.2)
		end
	elseif r == 3 then
		-- レジェンド：金の光の柱 → 扉がひらく
		local pl = fxImg("gfx_pillar", 120, 0, 360, 200, 3, Color3.fromRGB(255, 220, 110))
		pl.AnchorPoint = Vector2.new(0.5, 1)
		pl.Position = UDim2.fromOffset(360, 270)
		UI.tween(pl, 0.5, { Size = UDim2.fromOffset(150, 420) })
		Audio.sfx("g_charge_big", nil, 1.4)
		W(0.6)
		local dr = fxImg("gfx_door", 0, 260, 360, 170, 5)
		gift.Visible = false
		UI.tween(dr, 0.45, { Size = UDim2.fromOffset(176, 260) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		W(0.7)
		UI.tween(dr, 0.35, { Size = UDim2.fromOffset(330, 280) })
		fade(dr, 0.4)
		fade(pl, 0.8)
	elseif r >= 4 then
		-- ミシック以上：暗転 → 魔法陣 → 虹の羽 → カットイン
		local dim = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = bg })
		UI.tween(dim, 0.4, { BackgroundTransparency = 0.25 })
		local cs = if r >= 5 then 440 else 340
		local ci = fxImg("gfx_circle", 40, 40, 360, 190, 3, if r >= 5 then spCol else nil)
		UI.tween(ci, 0.6, { Size = UDim2.fromOffset(cs, cs), Rotation = 180 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.spawn(function()
			while ci.Parent do
				ci.Rotation += 1.5
				task.wait()
			end
		end)
		if r >= 5 then
			Audio.sfx("g_secret", nil, 1.4)
			Fx.sheetUI("secret_omen", stage, 360, 190, 420, 3).play(0, 8, 1.7, true)
		end
		for i = 1, 10 do
			local f = fxImg("gfx_feather", 40, 40, math.random(120, 600), -30, 7, Color3.fromHSV(i / 10, 0.45, 1))
			UI.tween(f, 1.6, { Position = f.Position + UDim2.fromOffset(math.random(-60, 60), 330), Rotation = math.random(-90, 90) }, Enum.EasingStyle.Sine)
			fade(f, 1.7)
			W(0.06)
		end
		shake(12, 6)
		cutIn(if r >= 5 then (if sec then "SECRET!!" else "ULTRA!!") else "MYTHIC!!", if r >= 5 then spCol else Color3.fromRGB(255, 140, 240))
		if r >= 5 then
			-- 大きな名前
			local mm = Monsters[bestId]
			local t = UI.text({ Text = if sec then "★ シークレット ★" else "★ ウルトラレア ★", TextSize = 46, TextColor3 = if sec then Color3.fromRGB(255, 246, 192) else Color3.fromRGB(255, 220, 220), Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 20), ZIndex = 20, Parent = stage })
			local st = Instance.new("UIStroke")
			st.Color = if sec then Color3.fromRGB(255, 138, 58) else Color3.fromRGB(200, 20, 60)
			st.Thickness = 3
			st.Parent = t
			UI.pop(t)
			local big = UI.text({ Text = if mm then mm.n else "", TextSize = 34, TextColor3 = spCol, Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 78), ZIndex = 20, Parent = stage })
			UI.pop(big)
			W(0.9)
			for _, o in { t, big } do
				UI.tween(o, 0.3, { TextTransparency = 1 })
				for _, c in o:GetChildren() do
					if c:IsA("UIStroke") then
						UI.tween(c, 0.3, { Transparency = 1 })
					end
				end
				task.delay(0.35, function()
					o:Destroy()
				end)
			end
		end
		fade(ci, 0.6)
		task.delay(0.6, function()
			UI.tween(dim, 0.4, { BackgroundTransparency = 1 })
			task.delay(0.45, function()
				dim:Destroy()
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
		skipBtn:Destroy()
		local ok = UI.button({ Text = "OK", Size = UDim2.fromOffset(170, 46), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(360, y), BackgroundColor3 = UI.C.green, ZIndex = 30, Parent = stage }, function()
			Audio.duck(false)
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
		if r >= 3 then
			-- レジェンド以上：まずシルエット → 色がつく
			img.ImageColor3 = Color3.new(0, 0, 0)
			UI.tween(img, 0.5, { Size = UDim2.fromOffset(sz, sz) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			W(0.9)
			flash(0.3)
			UI.tween(img, 0.3, { ImageColor3 = Color3.new(1, 1, 1) })
			W(0.3)
		else
			UI.tween(img, 0.5, { Size = UDim2.fromOffset(sz, sz) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			W(0.4)
		end
		local nm = UI.text({ Text = m.n, TextSize = 26, TextColor3 = if m.sec then SECC else (UI.RARITY[rar] or Color3.new(1, 1, 1)), Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 286), ZIndex = 8, Parent = stage })
		UI.pop(nm)
		resSfx(RTIER[rar] or 0, sp1)
		UI.text({ Text = (if m.sec then "★シークレット★" elseif rar == "Ultra" then "★ウルトラレア★" else (RNAME[rar] or rar)) .. (if x.shiny then "　色違い！" else "") .. (if x.new then "　NEW!" else ""), TextSize = 15, Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 318), ZIndex = 8, Parent = stage })
		if STAMP[rar] then
			local st = UI.text({ Text = if m.sec then "SECRET!!" elseif rar == "Ultra" then "ULTRA!!" else STAMP[rar], TextSize = 40, TextColor3 = if m.sec then SECC else UI.RARITY[rar], Rotation = -12, Size = UDim2.fromOffset(300, 46), Position = UDim2.fromOffset(440, 10), ZIndex = 9, Parent = stage })
			UI.pop(st)
		end
		W(0.4)
		if sp1 and (x.new or not skip) then
			ultReveal(x, bg, sk.Scale)
		end
		fin(344)
	else
		-- 10回：小さな箱が10コ並び、1つずつ開いてカードになる。箱の色でレア度がわかる（金・虹はときどき昇格）
		local boxes = {}
		for i, x in list do
			local m = Monsters[x.id] or { n = x.id, r = "Common" }
			local v = if m.sec then 5 else (R6[m.r or "Common"] or 0)
			local lv = if v >= 4 then 3 elseif v == 3 then 2 else 1
			local pr = lv >= 2 and math.random() < 0.25
			local col, row = (i - 1) % 5, (i - 1) // 5
			local cx, cy = 360 + (col - 2) * 136, 96 + row * 150
			local b = Sprite.new("Fx/gbox_" .. BOX[if pr then lv - 1 else lv])
			b.AnchorPoint = Vector2.new(0.5, 0.5)
			b.Size = UDim2.fromOffset(84, 92)
			b.Position = UDim2.fromOffset(cx, -80)
			b.ZIndex = 4
			b.Parent = stage
			UI.tween(b, if skip then 0.01 else 0.3, { Position = UDim2.fromOffset(cx, cy) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			if i % 3 == 1 and not skip then
				Audio.sfx("g_drop", nil, 1.4)
			end
			boxes[i] = { b = b, lv = lv, pr = pr, cx = cx, cy = cy }
			W(0.06)
		end
		W(0.4)
		for i, x in list do
			local B = boxes[i]
			local m = Monsters[x.id] or { n = x.id, r = "Common" }
			local rar = m.r or "Common"
			local cx, cy = B.cx, B.cy
			if not skip and B.lv >= 2 then
				-- いい箱：ぷるぷる → （昇格）→ 光
				for k = 1, 6 do
					B.b.Rotation = (if k % 2 == 0 then -1 else 1) * (4 + k)
					W(0.05)
				end
				B.b.Rotation = 0
				if B.pr then
					Sprite.apply(B.b, "Fx/gbox_" .. BOX[B.lv - 1] .. "_c")
					Audio.sfx("g_charge_big", nil, 1.4)
					W(0.35)
					flash(0.25, if B.lv == 3 then Color3.fromRGB(255, 160, 255) else Color3.fromRGB(255, 220, 100))
					Sprite.apply(B.b, "Fx/gbox_" .. BOX[B.lv])
					local up = UI.text({ Text = "昇格！", TextSize = 22, TextColor3 = Color3.fromRGB(255, 230, 120), Size = UDim2.fromOffset(120, 26), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(cx, cy - 50), ZIndex = 20, Parent = stage })
					UI.pop(up)
					task.delay(0.7, function()
						up:Destroy()
					end)
					W(0.4)
				end
				if B.lv == 3 then
					local rg = fxImg("gfx_ring", 30, 20, cx, cy + 30, 3, Color3.fromRGB(255, 170, 250))
					UI.tween(rg, 0.4, { Size = UDim2.fromOffset(220, 140) })
					fade(rg, 0.5)
				else
					local pl = fxImg("gfx_pillar", 80, 0, cx, cy + 46, 3, Color3.fromRGB(255, 220, 110))
					pl.AnchorPoint = Vector2.new(0.5, 1)
					UI.tween(pl, 0.3, { Size = UDim2.fromOffset(90, 260) })
					fade(pl, 0.6)
				end
				W(0.25)
			end
			B.b:Destroy()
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
			local ct = RTIER[rar] or 0
			if skip and not spc then
				continue
			end
			UI.pop(c)
			Audio.sfx("g_card" .. (if spc then 4 else math.min(4, ct + 1)), 0)
			if spc then
				Fx.sheetUI("secret_burst", stage, cx, cy, 300, 3).play(0, 8, 1.4, true)
				flash(0.3, if m.sec then SECC else URC)
			else
				Fx.sheetUI(if ct >= 3 then "hatch_rainbow" else "hatch_burst", stage, cx, cy, if ct >= 3 then 220 else 150, 6).play(0, 8, 0.6, true)
			end
			W(if spc then 0.7 elseif ct >= 3 then 0.35 else 0.12)
			if spc and (x.new or not skip) then
				ultReveal(x, bg, sk.Scale)
			end
		end
		W(0.15)
		resSfx(best, special)
		fin(330)
	end
end

return Hatch
