-- ラウンジのクレーンゲーム（画面の下に出す台の中）。アームが左右に動く →「おろす」→ 下にあった景品をつかむ
-- 取れるかどうかはサーバー（server/Home.luau の crane）。取れたぬいぐるみはマイルームの持ち物に入る
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local L = require(RS:WaitForChild("Shared").Config.Lounge)
local HC = require(RS:WaitForChild("Shared").Config.Home)
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)
local Audio = require(script.Parent.Audio)

local M = {}
local S: any = {}

-- 台の中の大きさ（crane_bg の絵：340×247）
local CW, CH = 340, 247
local TOP = 40 -- アームのつり具の高さ
local HOME_X = 42 -- 景品口の上（はじめの場所）
local X0, X1 = 96, 318 -- アームが動く左右
local FLOOR = CH - 14 -- 景品の足もと

local function img(name: string, w: number, h: number, parent: Instance, z: number): ImageLabel
	local l = Sprite.new(name)
	l.ResampleMode = Enum.ResamplerMode.Default
	l.Size = UDim2.fromOffset(w, h)
	l.ZIndex = z
	l.Parent = parent
	return l
end

local function tw(o: Instance, t: number, props, style)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

function M.isOpen(): boolean
	return S.f ~= nil
end

function M.close()
	S.run = false
	if S.f then
		S.f:Destroy()
		S.f = nil
	end
end

-- アームの場所（cx＝まん中 x、cy＝アームの上の y）を絵にあてる
local function place()
	S.top.Position = UDim2.fromOffset(S.cx, 18)
	S.cable.Position = UDim2.fromOffset(S.cx, 30)
	S.cable.Size = UDim2.fromOffset(2, math.max(0, S.cy - 30))
	S.claw.Position = UDim2.fromOffset(S.cx, S.cy)
	if S.hold then
		S.hold.Position = UDim2.fromOffset(S.cx, S.cy + 70)
	end
end

-- cx・cy を t 秒でなめらかに動かす（つかんだ景品もいっしょ）
local function moveTo(nx: number?, ny: number?, t: number)
	local sx, sy = S.cx, S.cy
	nx, ny = nx or sx, ny or sy
	local t0 = os.clock()
	while S.f do
		local a = math.min(1, (os.clock() - t0) / t)
		a = a * a * (3 - 2 * a)
		S.cx, S.cy = sx + (nx - sx) * a, sy + (ny - sy) * a
		place()
		if a >= 1 then
			break
		end
		task.wait()
	end
end

-- 景品をならべる（毎回ばらばら）
local function fill()
	for _, p in S.pz or {} do
		p.l:Destroy()
	end
	S.pz = {}
	local list = table.clone(L.PRIZES)
	for i = #list, 2, -1 do
		local j = math.random(1, i)
		list[i], list[j] = list[j], list[i]
	end
	local step = (X1 - X0) / (#list - 1)
	for i, v in list do
		local x = X0 + (i - 1) * step
		local back = i % 2 == 0
		local h = if back then 40 else 46
		local y = FLOOR - (if back then 16 else 0)
		local l = img("Home/" .. v.k, h, h, S.case, if back then 3 else 4)
		l.ScaleType = Enum.ScaleType.Fit
		l.AnchorPoint = Vector2.new(0.5, 1)
		l.Position = UDim2.fromOffset(x, y)
		table.insert(S.pz, { k = v.k, x = x, y = y, l = l, rare = v.rare })
	end
end

local function setBtn(text: string, kind: string, price: boolean)
	if S.btn then
		S.btn:Destroy()
	end
	S.btn = UI.btn(S.f, { text = text, kind = kind, ts = 16, price = if price then { "coin", L.CRANE_COST } else nil, size = UDim2.fromOffset(200, 44), pos = UDim2.new(0.5, 0, 1, -12), anchor = Vector2.new(0.5, 1) }, function()
		S.onBtn()
	end)
	S.btn.ZIndex = 52
end

local function sparkle(x: number, y: number)
	for i = 1, 8 do
		local sp = UI.text({ Text = "+", TextSize = 16, TextColor3 = Color3.fromHSV(i / 8, 0.5, 1), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(x, y), ZIndex = 8, Parent = S.case })
		local a = i / 8 * math.pi * 2
		tw(sp, 0.8, { Position = UDim2.fromOffset(x + math.cos(a) * 50, y + math.sin(a) * 50), TextTransparency = 1 })
		task.delay(0.85, function()
			sp:Destroy()
		end)
	end
end

-- 1回あそぶ：アームが左右に動きはじめる
local function start()
	local ctx = S.ctx
	local prof = ctx.prof()
	if prof and (prof.coins or 0) < L.CRANE_COST then
		ctx.toast("コインが足りません")
		return
	end
	S.state = "swing"
	S.dir = 1
	setBtn("おろす", "green", false)
	task.spawn(function()
		moveTo(X0, nil, 0.5)
		local last = os.clock()
		while S.f and S.state == "swing" do
			local now = os.clock()
			S.cx += S.dir * 120 * (now - last)
			last = now
			if S.cx > X1 then
				S.cx, S.dir = X1, -1
			elseif S.cx < X0 then
				S.cx, S.dir = X0, 1
			end
			place()
			task.wait()
		end
	end)
end

-- おろす → つかむ → 上げる → 取れたら景品口へ
local function drop()
	local ctx = S.ctx
	S.state = "drop"
	if S.btn then
		S.btn:Destroy()
		S.btn = nil
	end
	-- アームの下の景品（いちばん近いもの）
	local tgt, best = nil, 18
	for _, p in S.pz do
		local d = math.abs(p.x - S.cx)
		if d < best then
			tgt, best = p, d
		end
	end
	local res = nil
	local done = false
	task.spawn(function()
		res = ctx.act("home", "crane", tgt and tgt.k or "")
		done = true
	end)
	Audio.sfx("pin")
	local downY = if tgt then tgt.y - 70 - 8 else FLOOR - 70
	moveTo(nil, downY, 0.8)
	local t0 = os.clock()
	while not done and os.clock() - t0 < 6 and S.f do
		task.wait()
	end
	if not S.f then
		return
	end
	Sprite.apply(S.claw, "Lounge/claw_c")
	task.wait(0.3)
	if not res or not res.ok then
		-- コインが足りない・遠いなど：もどす
		Sprite.apply(S.claw, "Lounge/claw_o")
		moveTo(nil, TOP, 0.6)
		moveTo(HOME_X, nil, 0.5)
		S.state = "idle"
		setBtn("あそぶ", "gold", true)
		return
	end
	if res.win and tgt then
		-- つかんだ：アームといっしょに上がって景品口へ
		S.hold = tgt.l
		tgt.l.ZIndex = 7
		for i, p in S.pz do
			if p == tgt then
				table.remove(S.pz, i)
				break
			end
		end
		moveTo(nil, TOP, 0.9)
		moveTo(HOME_X, nil, 0.9)
		Sprite.apply(S.claw, "Lounge/claw_o")
		local l = S.hold
		S.hold = nil
		tw(l, 0.4, { Position = UDim2.fromOffset(HOME_X, CH + 20) }, Enum.EasingStyle.Quad)
		task.wait(0.4)
		l:Destroy()
		Audio.sfx("coin")
		local c = HC.ITEMS[res.k]
		local nm = c and c.n or "ぬいぐるみ"
		if tgt.rare then
			sparkle(HOME_X, CH - 40)
		end
		if res.full then
			ctx.toast(nm .. " をゲット！ もう持てないので、コイン +" .. tostring(L.CRANE_COST * 2), "Icon/coin")
		else
			ctx.toast(nm .. " をゲット！ マイルームの持ち物に入りました", "Icon/coin")
		end
		if #S.pz <= 4 then
			fill()
		end
	else
		-- はずれ：少し持ち上がって落ちる
		if tgt then
			local l = tgt.l
			S.hold = l
			moveTo(nil, downY - 30, 0.5)
			S.hold = nil
			Sprite.apply(S.claw, "Lounge/claw_o")
			tw(l, 0.5, { Position = UDim2.fromOffset(tgt.x, tgt.y) }, Enum.EasingStyle.Bounce)
		else
			Sprite.apply(S.claw, "Lounge/claw_o")
		end
		moveTo(nil, TOP, 0.7)
		moveTo(HOME_X, nil, 0.6)
		ctx.toast("ざんねん！ もう一回？")
	end
	if not S.f then
		return
	end
	S.state = "idle"
	setBtn("あそぶ", "gold", true)
end

function M.open(ctx)
	M.close()
	S.ctx = ctx
	local f = UI.frame({ Name = "LoungeCrane", BackgroundColor3 = Color3.fromRGB(40, 22, 40), BackgroundTransparency = 0.05, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.fromOffset(CW + 24, CH + 110), ZIndex = 50, Parent = ctx.townHud })
	UI.corner(f, 10)
	UI.stroke(f, UI.C.gold, 3, 0)
	S.f = f
	UI.text({ Text = "クレーンゲーム", TextSize = 15, TextColor3 = UI.C.gold, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 6), ZIndex = 52, Parent = f })
	UI.text({ Text = "取れたぬいぐるみは、マイルームにかざれます", TextSize = 10, TextColor3 = Color3.fromRGB(255, 220, 235), Size = UDim2.new(1, 0, 0, 14), Position = UDim2.fromOffset(0, 26), ZIndex = 52, Parent = f })
	UI.button({ Text = "×", TextSize = 20, BackgroundColor3 = Color3.fromRGB(226, 64, 64), Size = UDim2.fromOffset(36, 32), Position = UDim2.new(1, -42, 0, 6), ZIndex = 53, Parent = f }, M.close)
	local case = img("Lounge/crane_bg", CW, CH, f, 51)
	case.Position = UDim2.fromOffset(12, 44)
	case.ClipsDescendants = true
	S.case = case
	-- 景品口（左下）
	local ch = img("Lounge/chute", 64, 64, case, 6)
	ch.AnchorPoint = Vector2.new(0.5, 1)
	ch.Position = UDim2.fromOffset(HOME_X, CH - 6)
	-- レール・つり具・ひも・アーム
	UI.frame({ BackgroundColor3 = Color3.fromRGB(170, 176, 190), Size = UDim2.new(1, -16, 0, 4), Position = UDim2.fromOffset(8, 16), ZIndex = 8, Parent = case })
	S.top = img("Lounge/claw_top", 30, 30, case, 9)
	S.top.AnchorPoint = Vector2.new(0.5, 0)
	S.cable = UI.frame({ BackgroundColor3 = Color3.fromRGB(150, 156, 170), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 8, Parent = case })
	S.claw = img("Lounge/claw_o", 52, 72, case, 8)
	S.claw.ScaleType = Enum.ScaleType.Fit
	S.claw.AnchorPoint = Vector2.new(0.5, 0)
	S.cx, S.cy = HOME_X, TOP
	S.hold = nil
	S.state = "idle"
	fill()
	place()
	S.onBtn = function()
		if S.state == "idle" then
			start()
		elseif S.state == "swing" then
			task.spawn(drop)
		end
	end
	setBtn("あそぶ", "gold", true)
end

return M
