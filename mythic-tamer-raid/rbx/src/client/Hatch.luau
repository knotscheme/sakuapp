-- 孵化の演出：3回タップするごとに足元の魔法陣ができていき、たまごが光をためる → 光になって弾ける → 光の中から生まれる。ひび割れは使わない（描きおこしの連番 hatch_*）。レア度で派手さが変わる
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Monsters = require(ReplicatedStorage:WaitForChild("Shared").Config.Monsters)
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)
local Fx = require(script.Parent.Fx)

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
local RNAME = { Common = "コモン", Rare = "レア", Epic = "エピック", Legendary = "レジェンド", Mythic = "ミシック", Ultra = "ウルトラ" }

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
		local tags = RNAME[rar] or rar
		if res.shiny then
			tags ..= "　✨色違い！"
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

return Hatch
