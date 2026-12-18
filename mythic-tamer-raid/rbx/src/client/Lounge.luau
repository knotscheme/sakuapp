-- 館のラウンジ（街のワールドの右の外。Config/Lounge）：背景・家具・受付の机・エレベーター・水槽の魚・ピアノ・自販機・ソファ
-- 街の絵を作るとき（buildGround）に build、毎フレーム update。動き・お互いの姿は街と同じしくみ（サーバーが位置を送る）
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local L = require(RS:WaitForChild("Shared").Config.Lounge)
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)
local Audio = require(script.Parent.Audio)
local Crane = require(script.Parent.Crane)

local M = {}
local S: any = { fish = {} }
local visitList: (any, any?) -> ()

local function spr(name: string): (ImageLabel, number, number)
	local l = Sprite.new("Lounge/" .. name)
	local ok, _, w, h = pcall(Sprite.content, "Lounge/" .. name)
	if not ok or not w or w == 0 then
		w, h = 60, 60
	end
	l.Size = UDim2.fromOffset(w, h)
	return l, w, h
end

-- ピアノの音（合成したピアノの音。Config/SfxSprite の p_*）
local function playNote(k: number)
	local n = L.NOTES[k]
	if n then
		Audio.sfx(n, 0, 0.8)
	end
end

local function noteColor(k: number): Color3
	return Color3.fromHSV(((k - 1) / 13 + 0.92) % 1, 0.5, 1)
end

-- いま画面に見えている縦の範囲（ワールドの y）。上のメニュー・下の鍵盤にかくれる所はのぞく
local function viewY(): (number, number)
	local a = S.actors
	local map = a and a.Parent
	local view = map and map.Parent
	if not view or not view:IsA("GuiObject") then
		return -1e6, 1e6
	end
	local sc = map:FindFirstChildOfClass("UIScale")
	local s = if sc then sc.Scale else 1
	local vy, vh = view.AbsolutePosition.Y, view.AbsoluteSize.Y
	local botPad = if S.keys and S.keys.Parent then S.keys.AbsoluteSize.Y + 24 else 40
	local function w(y)
		return (y - map.AbsolutePosition.Y) / s
	end
	return w(vy + 76), w(vy + vh - botPad)
end
-- 演出の y を、上へ rise だけ動いても見える所におさめる
local function fitY(y: number, rise: number): number
	local top, bot = viewY()
	if top + rise > bot then
		return bot
	end
	return math.clamp(y, top + rise, bot)
end

-- ピアノの上に音符（白い音符の絵に、音の高さの色をつける）が、ゆれながら浮かんで消える。ピアノがその色にふわっと光る
local PIANO_TOP = Vector2.new(L.PIANO[1] + 4, 400)
local NOTE_IMG = { "note1", "note1", "note2", "note4" }
local function floatNote(k: number)
	local a = S.actors
	if not a or not a.Parent then
		return
	end
	local col = noteColor(k)
	local x0 = PIANO_TOP.X + math.random(-46, 46)
	local y0 = fitY(PIANO_TOP.Y - (k - 1) * 2, 96)
	local g = spr(if math.random() < 0.06 then "clef" else NOTE_IMG[math.random(1, #NOTE_IMG)])
	g.AnchorPoint = Vector2.new(0.5, 1)
	g.Position = UDim2.fromOffset(x0, y0)
	g.ImageColor3 = col
	g.ZIndex = 4000
	g.Parent = a
	local dx = math.random(-18, 18)
	g.Rotation = -12
	TweenService:Create(g, TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x0 + dx, y0 - 84) }):Play()
	TweenService:Create(g, TweenInfo.new(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 12 }):Play()
	task.delay(0.9, function()
		if g.Parent then
			TweenService:Create(g, TweenInfo.new(0.7), { ImageTransparency = 1 }):Play()
		end
	end)
	task.delay(1.65, function()
		g:Destroy()
	end)
	-- 出たところにキラッ（白い4つ角の星）と、小さな丸がいくつか
	local sp = spr("spark")
	sp.AnchorPoint = Vector2.new(0.5, 0.5)
	sp.Position = UDim2.fromOffset(x0, y0 - 10)
	sp.ZIndex = 4001
	sp.Parent = a
	TweenService:Create(sp, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1, Rotation = 90, Size = UDim2.fromOffset(28, 28) }):Play()
	task.delay(0.5, function()
		sp:Destroy()
	end)
	for i = 1, 2 do
		local d = spr("dot")
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Size = UDim2.fromOffset(6, 6)
		d.ImageColor3 = col
		d.Position = UDim2.fromOffset(x0, y0 - 8)
		d.ZIndex = 4001
		d.Parent = a
		local ang = math.random() * math.pi * 2
		TweenService:Create(d, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x0 + math.cos(ang) * 22, y0 - 8 + math.sin(ang) * 16 - 10), ImageTransparency = 1 }):Play()
		task.delay(0.65 + i * 0, function()
			d:Destroy()
		end)
	end
	-- ピアノが光る
	local gl = Sprite.new("Misc/glow")
	gl.AnchorPoint = Vector2.new(0.5, 0.5)
	gl.Size = UDim2.fromOffset(150, 90)
	gl.Position = UDim2.fromOffset(PIANO_TOP.X, PIANO_TOP.Y + 30)
	gl.ImageColor3 = col
	gl.ImageTransparency = 0.6
	gl.ZIndex = 3999
	gl.Parent = a
	TweenService:Create(gl, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1, Size = UDim2.fromOffset(190, 116) }):Play()
	task.delay(0.65, function()
		gl:Destroy()
	end)
end

-- 自販機から缶が「ガコン」と出て、上にふわっと浮かんで消える（レインボー・ゴールドはキラキラ）
local function dropCan(res)
	local a = S.actors
	if not a or not a.Parent then
		return
	end
	local x, y = L.VEND[1], L.VEND[2]
	local P = math.clamp(fitY(y - 190, 70), -1e6, y - 60) -- 缶が浮かぶ高さ（画面の中）
	local c = spr("can_" .. tostring(res.id or "milk"))
	c.AnchorPoint = Vector2.new(0.5, 1)
	c.Size = UDim2.fromOffset(24, 43)
	c.Position = UDim2.fromOffset(x + 14, y - 50)
	c.ZIndex = 4000
	c.Parent = a
	local rare = res.id == "rainbow" or res.id == "gold"
	TweenService:Create(c, TweenInfo.new(0.35, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x + 14, y - 22) }):Play()
	task.delay(0.6, function()
		if not c.Parent then
			return
		end
		TweenService:Create(c, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(48, 86), Position = UDim2.fromOffset(x, P) }):Play()
		local t = UI.text({ Text = tostring(res.n or ""), TextSize = 13, TextColor3 = rare and Color3.fromRGB(255, 224, 110) or Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(160, 18), Position = UDim2.fromOffset(x, P + 4), ZIndex = 4001, Parent = a })
		if rare then
			for i = 1, 8 do
				local sp = UI.text({ Text = "+", TextSize = 16, TextColor3 = Color3.fromHSV(i / 8, res.id == "rainbow" and 0.6 or 0.1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(x, P - 40), ZIndex = 4002, Parent = a })
				local ang = i / 8 * math.pi * 2
				TweenService:Create(sp, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(x + math.cos(ang) * 60, P - 40 + math.sin(ang) * 60), TextTransparency = 1 }):Play()
				task.delay(1, function()
					sp:Destroy()
				end)
			end
		end
		task.delay(1.8, function()
			TweenService:Create(c, TweenInfo.new(0.5), { ImageTransparency = 1, Position = UDim2.fromOffset(x, P - 30) }):Play()
			TweenService:Create(t, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			task.delay(0.55, function()
				c:Destroy()
				t:Destroy()
			end)
		end)
	end)
end

-- ほかの人がひいた音（サーバーから）
function M.note(_uid: number, k: number)
	k = tonumber(k) or 0
	if k >= 1 and k <= #L.NOTES then
		playNote(k)
		floatNote(k)
	end
end

local function bubble(x: number, y: number, txt: string)
	y = fitY(y, 50)
	local b = UI.text({ Text = txt, TextSize = 9, TextWrapped = true, TextColor3 = Color3.fromRGB(42, 36, 64), BackgroundTransparency = 0, BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(160, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(x, y), ZIndex = 4000, Parent = S.actors })
	UI.pad(b, 6, 4)
	UI.corner(b, 5)
	UI.stroke(b, Color3.fromRGB(6, 8, 15), 2, 0)
	UI.pop(b)
	task.delay(3.8, function()
		b:Destroy()
	end)
end

-- ピアノの鍵盤（画面の下）
local function closePiano()
	if S.keys then
		S.keys:Destroy()
		S.keys = nil
	end
end
-- opt（マイルームのピアノ・オルガン）：parent＝出す所、title＝上の文字、onKey(k)＝鍵盤をおしたとき（音符を出す・同じ部屋へ送る）
local function openPiano(opt: any?)
	closePiano()
	local ctx = S.ctx
	local KW, KG = 40, 2 -- 白鍵の幅・すきま
	local W = 8 * (KW + KG) - KG
	-- 本体：黒いつやのある板に金のふち
	local f = UI.frame({ Name = "LoungePiano", BackgroundColor3 = Color3.fromRGB(26, 22, 30), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(W + 24, 130), ZIndex = 50, Parent = if opt then opt.parent else ctx.townHud })
	UI.corner(f, 10)
	UI.stroke(f, Color3.fromRGB(214, 170, 82), 3, 0)
	local gr = Instance.new("UIGradient")
	gr.Color = ColorSequence.new(Color3.fromRGB(70, 62, 78), Color3.fromRGB(18, 14, 22))
	gr.Rotation = 90
	gr.Parent = f
	S.keys = f
	UI.text({ Text = if opt and opt.title then opt.title else "PIANO", TextSize = 11, TextColor3 = Color3.fromRGB(230, 192, 110), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(80, 14), Position = UDim2.new(0.5, 0, 0, 6), ZIndex = 51, Parent = f })
	-- 鍵盤の奥の赤いフェルト
	local felt = UI.frame({ BackgroundColor3 = Color3.fromRGB(150, 30, 44), Size = UDim2.fromOffset(W + 4, 4), Position = UDim2.fromOffset(10, 22), ZIndex = 51, Parent = f })
	local _ = felt
	local function press(b: GuiObject, k: number, base: Color3, y: number)
		playNote(k)
		if opt then
			opt.onKey(k)
		else
			floatNote(k)
		end
		b.BackgroundColor3 = noteColor(k)
		b.Position = UDim2.fromOffset(b.Position.X.Offset, y + 3)
		TweenService:Create(b, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundColor3 = base, Position = UDim2.fromOffset(b.Position.X.Offset, y) }):Play()
		if not opt then
			task.spawn(function()
				pcall(ctx.invoke, "home", "piano", k)
			end)
		end
	end
	local function key(k: number, x: number, w: number, h: number, black: boolean)
		local base = if black then Color3.fromRGB(28, 24, 32) else Color3.fromRGB(252, 250, 242)
		local y = 26
		local b = Instance.new("TextButton")
		b.Text = if black then "" else L.NOTE_NAMES[k]
		b.Font = UI.FONT
		b.TextSize = 11
		b.TextColor3 = Color3.fromRGB(120, 110, 130)
		b.TextYAlignment = Enum.TextYAlignment.Bottom
		b.BackgroundColor3 = base
		b.AutoButtonColor = false
		b.BorderSizePixel = 0
		b.Size = UDim2.fromOffset(w, h)
		b.Position = UDim2.fromOffset(x, y)
		b.ZIndex = if black then 53 else 52
		b.Parent = f
		UI.corner(b, 3)
		UI.stroke(b, Color3.fromRGB(8, 6, 12), if black then 1.5 else 2, 0)
		local pd = Instance.new("UIPadding")
		pd.PaddingBottom = UDim.new(0, 6)
		pd.Parent = b
		-- 白鍵の下の影・黒鍵のつや
		local sh = UI.frame({ BackgroundColor3 = if black then Color3.fromRGB(90, 84, 100) else Color3.fromRGB(214, 208, 196), BorderSizePixel = 0, Size = if black then UDim2.new(1, -8, 0, 3) else UDim2.new(1, 0, 0, 5), Position = if black then UDim2.fromOffset(4, 4) else UDim2.new(0, 0, 1, -5), ZIndex = b.ZIndex, Parent = b })
		local _ = sh
		b.Activated:Connect(function()
			press(b, k, base, y)
		end)
	end
	local wi = 0
	for k = 1, #L.NOTES do
		if not L.BLACK[k] then
			key(k, 12 + wi * (KW + KG), KW, 96, false)
			wi += 1
		end
	end
	wi = 0
	for k = 1, #L.NOTES do
		if L.BLACK[k] then
			key(k, 12 + wi * (KW + KG) - 13, 24, 58, true)
		else
			wi += 1
		end
	end
	UI.button({ Text = "×", TextSize = 18, BackgroundColor3 = Color3.fromRGB(226, 64, 64), AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(34, 30), Position = UDim2.new(1, 6, 0, -14), ZIndex = 55, Parent = f }, closePiano)
end

local function elevatorTo(ctx)
	local e = S.elev
	if not e or S.riding then
		return
	end
	S.riding = true
	Sprite.apply(e, "Lounge/elev_o")
	Audio.sfx("pin")
	task.delay(0.6, function()
		ctx.openHome()
		task.delay(0.8, function()
			if e.Parent then
				Sprite.apply(e, "Lounge/elev_c")
			end
			S.riding = false
		end)
	end)
end

-- 噴水：コインを投げると、ポチャン → ねがいごとのことば（コインはへらない）
local WISH = {
	"今日はいいことがありそう！",
	"レアなモンスターに出会えるかも！",
	"お友だちと遊ぶと運気アップ！",
	"クレーンゲームが取れる予感…！",
	"がんばったぶん、きっと強くなれる！",
	"ラッキーカラーはピンク！",
	"だいじょうぶ、あしたはもっといい日！",
}
local function wish()
	local a = S.actors
	if not a or not a.Parent or S.wishing then
		return
	end
	S.wishing = true
	local me = S.me
	local sx, sy = if me then me.x else L.FOUNT[1], if me then me.y - 60 else L.FOUNT[2] - 60
	local tx, ty = L.FOUNT[1] + math.random(-22, 22), L.FOUNT[2] - 72
	local c = Sprite.new("Icon/coin")
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(16, 16)
	c.Position = UDim2.fromOffset(sx, sy)
	c.ZIndex = 4600
	c.Parent = a
	Audio.sfx("coin")
	task.spawn(function()
		local t0 = os.clock()
		while true do
			local k = math.min(1, (os.clock() - t0) / 0.6)
			c.Position = UDim2.fromOffset(sx + (tx - sx) * k, sy + (ty - sy) * k - math.sin(k * math.pi) * 70)
			c.Rotation = k * 720
			if k >= 1 then
				break
			end
			task.wait()
		end
		c:Destroy()
		-- ポチャン（しぶき）
		for i = 1, 6 do
			local d = UI.text({ Text = "o", TextSize = 8, TextColor3 = Color3.fromRGB(200, 236, 255), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(tx, ty), ZIndex = 4600, Parent = a })
			local ang = math.pi + i / 7 * math.pi
			TweenService:Create(d, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(tx + math.cos(ang) * 24, ty + math.sin(ang) * 22), TextTransparency = 1 }):Play()
			task.delay(0.55, function()
				d:Destroy()
			end)
		end
		Audio.sfx("pin")
		task.wait(0.4)
		bubble(L.FOUNT[1], L.FOUNT[2] - 190, WISH[math.random(1, #WISH)])
		task.wait(1.5)
		S.wishing = false
	end)
end

-- 記念撮影：カメラが光って画面がまっしろ →「パシャ！」
local function photo(ctx)
	if S.shooting then
		return
	end
	S.shooting = true
	local a = S.actors
	local cx, cy = 0, 0
	for _, it in L.ITEMS do
		if it.k == "camera" then
			cx, cy = it.x, it.y
		end
	end
	local t = UI.text({ Text = "3", TextSize = 22, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(60, 26), Position = UDim2.fromOffset(L.PHOTO[1], L.PHOTO[2] - 110), ZIndex = 4600, Parent = a })
	UI.stroke(t, Color3.new(0, 0, 0), 2, 0)
	task.spawn(function()
		for _, n in { "3", "2", "1" } do
			t.Text = n
			Audio.sfx("pin")
			task.wait(0.6)
		end
		t.Text = "パシャ！"
		Audio.sfx("coin")
		-- カメラのフラッシュ
		local g = Sprite.new("Misc/glow")
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Size = UDim2.fromOffset(160, 160)
		g.Position = UDim2.fromOffset(cx - 12, cy - 88)
		g.ZIndex = 4600
		g.Parent = a
		TweenService:Create(g, TweenInfo.new(0.6), { ImageTransparency = 1, Size = UDim2.fromOffset(260, 260) }):Play()
		-- 画面がまっしろに光る
		local w = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 200, Parent = ctx.townHud })
		TweenService:Create(w, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play()
		task.wait(0.8)
		w:Destroy()
		g:Destroy()
		t:Destroy()
		ctx.toast("いい写真が撮れました！ スクリーンショットで残してね")
		S.shooting = false
	end)
end

-- カフェ：店員が言って、カウンターにラテかケーキが出てくる（しばらくすると消える）
local function cafeOrder()
	local a = S.actors
	if not a or not a.Parent then
		return
	end
	local cake = math.random() < 0.4
	bubble(L.BARISTA[1], L.BARISTA[2] - 80, if cake then "いちごのショートケーキです。どうぞ！" else "カフェラテです。ごゆっくり！")
	local x = L.CAFE[1] - 60 - math.random(0, 90)
	local l = spr(if cake then "cake" else "latte")
	l.AnchorPoint = Vector2.new(0.5, 1)
	l.Position = UDim2.fromOffset(x, 482)
	l.ZIndex = 2000 + 561
	l.ImageTransparency = 1
	l.Parent = a
	TweenService:Create(l, TweenInfo.new(0.4), { ImageTransparency = 0 }):Play()
	-- ラテの湯気
	local steam = {}
	if not cake then
		for i = 1, 3 do
			local sm = UI.text({ Text = "~", TextSize = 12, TextColor3 = Color3.fromRGB(255, 255, 255), TextTransparency = 0.3, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(x - 6 + i * 3, 466), ZIndex = 2000 + 562, Parent = a })
			TweenService:Create(sm, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, -1, false, i * 0.4), { Position = UDim2.fromOffset(x - 6 + i * 3, 446), TextTransparency = 1 }):Play()
			table.insert(steam, sm)
		end
	end
	-- 食べる・飲む：3口で なくなる（頭の上に「もぐもぐ」、さいごに「おいしい！」とキラキラ）
	local gone = false
	local hit
	local function remove()
		if gone then
			return
		end
		gone = true
		local hs = S.ctx and S.ctx.hits
		if hs then
			local i = table.find(hs, hit)
			if i then
				table.remove(hs, i)
			end
		end
		for _, sm in steam do
			sm:Destroy()
		end
	end
	local bites = 0
	local w0, h0 = l.Size.X.Offset, l.Size.Y.Offset
	hit = { p = Vector2.new(x, 586), lbl = if cake then "食べる" else "飲む", who = if cake then "ショートケーキ" else "カフェラテ", ic = "Icon/talk", my = -150, far = 60, fn = function()
		if gone or S.eating then
			return
		end
		S.eating = true
		local me = S.me
		local hx, hy = if me then me.x else x, if me then me.y - 96 else 480
		local word = if cake then "もぐもぐ" else "ごくごく"
		local t = UI.text({ Text = word, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(80, 16), Position = UDim2.fromOffset(hx, hy), ZIndex = 4600, Parent = a })
		UI.stroke(t, Color3.fromRGB(60, 30, 20), 2, 0)
		TweenService:Create(t, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 1, true), { Position = UDim2.fromOffset(hx, hy - 6) }):Play()
		Audio.sfx("pin")
		bites += 1
		local k = 1 - bites / 3
		TweenService:Create(l, TweenInfo.new(0.3), { Size = UDim2.fromOffset(math.max(1, w0 * (0.4 + 0.6 * k)), math.max(1, h0 * (0.4 + 0.6 * k))) }):Play()
		task.delay(0.6, function()
			t:Destroy()
			S.eating = false
			if bites >= 3 then
				-- 食べ終わり
				remove()
				TweenService:Create(l, TweenInfo.new(0.3), { ImageTransparency = 1 }):Play()
				task.delay(0.35, function()
					l:Destroy()
				end)
				local ok = UI.text({ Text = "おいしい！", TextSize = 13, TextColor3 = Color3.fromRGB(255, 200, 220), AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(90, 18), Position = UDim2.fromOffset(hx, hy), ZIndex = 4600, Parent = a })
				UI.stroke(ok, Color3.fromRGB(90, 30, 50), 2, 0)
				for i = 1, 5 do
					local hrt = UI.text({ Text = "+", TextSize = 12 + i % 3 * 3, TextColor3 = Color3.fromRGB(255, 120, 160), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(hx + (i - 3) * 12, hy + 4), ZIndex = 4600, Parent = a })
					TweenService:Create(hrt, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.fromOffset(hx + (i - 3) * 18, hy - 40 - i * 4), TextTransparency = 1 }):Play()
					task.delay(1.15, function()
						hrt:Destroy()
					end)
				end
				TweenService:Create(ok, TweenInfo.new(1.2), { Position = UDim2.fromOffset(hx, hy - 24), TextTransparency = 1 }):Play()
				task.delay(1.25, function()
					ok:Destroy()
				end)
			end
		end)
	end }
	if S.ctx and S.ctx.hits then
		table.insert(S.ctx.hits, hit)
	end
	-- しばらく手をつけないと下げる
	task.delay(40, function()
		if gone then
			return
		end
		remove()
		if l.Parent then
			TweenService:Create(l, TweenInfo.new(0.5), { ImageTransparency = 1 }):Play()
		end
		task.wait(0.55)
		l:Destroy()
	end)
end

-- 受付：見学できるお部屋の一覧（このサーバーにいる人 → フレンド（ほかのサーバー・オフライン）。それぞれいいねの多い順）
-- opt（部屋の中から開くとき）：cur＝いまいる部屋の人（一覧に出さない）、home＝自分の部屋へもどる（nil なら自分の部屋にいるのでボタンなし）、go＝その人の部屋へ
visitList = function(ctx, opt)
	local res = ctx.act("home", "visits")
	if not res or not res.ok then
		return
	end
	local list = {}
	for _, v in res.list or {} do
		if not (opt and v.u == opt.cur) then
			table.insert(list, v)
		end
	end
	local _, body = ctx.open(if opt then "おへやめぐり" else "受付", 440, 400)
	if not opt or opt.home then
		-- 自分のお部屋へ（エレベーターに乗るのと同じ）
		UI.btn(body, { text = if opt then "自分のお部屋へもどる" else "自分のお部屋へ行く", kind = "gold", ts = 15, size = UDim2.new(1, -10, 0, 40), pos = UDim2.fromOffset(0, 0) }, function()
			ctx.close()
			if opt then
				opt.home()
				return
			end
			closePiano()
			elevatorTo(S.ctx or ctx)
		end)
	end
	local top = if opt and not opt.home then -48 else 0
	UI.text({ Text = "お部屋のいいねランキング（見学できるお部屋）", TextSize = 13, TextColor3 = Color3.fromRGB(255, 214, 120), TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(4, 48 + top), Size = UDim2.new(1, -8, 0, 18), Parent = body })
	if #list == 0 then
		UI.text({ Text = "見学できる部屋がありません\n（このサーバーにいる人と、部屋を作ったことのあるフレンドの部屋を見学できます）", TextSize = 14, TextWrapped = true, Position = UDim2.fromOffset(0, 70 + top), Size = UDim2.new(1, 0, 1, -70 - top), Parent = body })
		return
	end
	table.sort(list, function(a, b)
		return (tonumber(a.likes) or 0) > (tonumber(b.likes) or 0)
	end)
	local sf = UI.scroll(body, UDim2.new(1, 0, 1, -70 - top))
	sf.Position = UDim2.fromOffset(0, 70 + top)
	UI.vlist(sf, 6)
	for i, v in list do
		-- ランキング表の形：順位（1〜3位はメダル）・アバターの顔・名前・いいね・見学ボタン
		local row = UI.frame({ BackgroundColor3 = if i <= 3 then Color3.fromRGB(52, 40, 70) else Color3.fromRGB(30, 26, 48), BackgroundTransparency = 0.1, Size = UDim2.new(1, -10, 0, 56), LayoutOrder = i, Parent = sf })
		UI.corner(row, 8)
		if i <= 3 then
			UI.stroke(row, ({ Color3.fromRGB(255, 206, 84), Color3.fromRGB(200, 210, 225), Color3.fromRGB(214, 140, 84) })[i], 1.5, 0.2)
			local md = Sprite.new("Icon/medal_" .. i)
			md.Size = UDim2.fromOffset(30, 30)
			md.AnchorPoint = Vector2.new(0.5, 0.5)
			md.Position = UDim2.new(0, 22, 0.5, 0)
			md.Parent = row
		else
			UI.text({ Text = tostring(i), TextSize = 16, TextColor3 = Color3.fromRGB(200, 190, 230), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 22, 0.5, 0), Size = UDim2.fromOffset(36, 24), Parent = row })
		end
		local face = Instance.new("ImageLabel")
		face.BackgroundColor3 = Color3.fromRGB(70, 62, 100)
		face.BorderSizePixel = 0
		face.Size = UDim2.fromOffset(44, 44)
		face.AnchorPoint = Vector2.new(0, 0.5)
		face.Position = UDim2.new(0, 42, 0.5, 0)
		face.Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(v.u) .. "&w=150&h=150"
		face.Parent = row
		UI.corner(face, 999)
		UI.text({ Text = tostring(v.n), TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(94, 7), Size = UDim2.new(1, -214, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
		local sub = UI.frame({ BackgroundTransparency = 1, Position = UDim2.fromOffset(94, 30), Size = UDim2.new(1, -214, 0, 18), Parent = row })
		UI.hlist(sub, 4)
		local ht = Sprite.new("Icon/room_heart")
		ht.Size = UDim2.fromOffset(16, 16)
		ht.LayoutOrder = 1
		ht.Parent = sub
		UI.text({ Text = tostring(v.likes) .. "　" .. (if v.off then "フレンド" else "このサーバー") .. (if (v.ppl or 0) > 0 then "・いま " .. v.ppl .. "人" else ""), TextSize = 11, TextColor3 = Color3.fromRGB(255, 214, 120), TextXAlignment = Enum.TextXAlignment.Left, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 2, Parent = sub })
		UI.btn(row, { text = "見学する", kind = "gold", ts = 14, size = UDim2.fromOffset(100, 38), pos = UDim2.new(1, -8, 0.5, 0), anchor = Vector2.new(1, 0.5) }, function()
			ctx.close()
			if opt then
				opt.go(v.u, v.n)
				return
			end
			closePiano()
			Crane.close()
			ctx.visitHome(v.u, v.n)
		end)
	end
end

-- マイルームから使う：鍵盤を出す・しまう、音を鳴らす、音符の色
M.openPiano = function(opt)
	openPiano(opt)
end
M.closePiano = function()
	closePiano()
end
M.pianoOpen = function(): boolean
	return S.keys ~= nil and S.keys.Parent ~= nil
end
M.playNote = playNote
M.noteColor = noteColor
M.NOTES = #L.NOTES

M.visitList = function(ctx, opt)
	visitList(ctx, opt)
end

-- 街の絵を作るときに呼ぶ。ctx = homeCtx に ground・actors・hits・invoke・openHome を足したもの
function M.build(ctx)
	S.ctx = ctx
	S.actors = ctx.actors
	for _, o in S.objs or {} do
		o:Destroy()
	end
	S.objs = {}
	S.fish = {}
	closePiano()
	local function keep(o)
		table.insert(S.objs, o)
		return o
	end
	-- 背景（640×378 の8枚）
	for j = 0, 1 do
		for i = 0, 3 do
			local l = Sprite.new("Lounge/bg_" .. i .. "_" .. j)
			l.Size = UDim2.fromOffset(640, 378)
			l.Position = UDim2.fromOffset(L.X0 + i * 640, j * 378)
			l.Parent = ctx.ground
			keep(l)
		end
	end
	-- 家具（足もとの y で人と重ねる）
	for _, it in L.ITEMS do
		local l = spr(it.k)
		l.AnchorPoint = Vector2.new(0.5, 1)
		l.Position = UDim2.fromOffset(it.x, it.y)
		-- 立てない四角（足もとの 2 ドット上まで）のすぐ手前に立った人が、家具のうしろにかくれないように少し奥へ
		l.ZIndex = 2000 + it.y - (if it.wall or it.nob then 0 else 6)
		l.Parent = ctx.actors
		keep(l)
		if it.k == "fire" then
			-- だんろの火：ゆらめく光
			local g = Sprite.new("Misc/glow")
			g.AnchorPoint = Vector2.new(0.5, 0.5)
			g.Size = UDim2.fromOffset(170, 120)
			g.Position = UDim2.fromOffset(it.x, it.y - 40)
			g.ImageColor3 = Color3.fromRGB(255, 170, 80)
			g.ImageTransparency = 0.45
			g.ZIndex = 2000 + it.y + 1
			g.Parent = ctx.actors
			keep(g)
			TweenService:Create(g, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.65, Size = UDim2.fromOffset(150, 106) }):Play()
		elseif it.k == "fount_a" then
			S.fount = l
		elseif it.k == "aquarium" then
			-- 水槽の中（ラウンジにいる人のペットのミニ版が泳ぐ）
			local t = L.TANK
			local w = UI.frame({ Name = "Tank", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(t[1], t[2]), Size = UDim2.fromOffset(t[3] - t[1], t[4] - t[2]), ZIndex = 2000 + it.y + 1, Parent = ctx.actors })
			keep(w)
			S.tank = w
		end
	end
	-- エレベーター（壁ぎわ）
	local e = spr("elev_c")
	e.AnchorPoint = Vector2.new(0.5, 1)
	e.Position = UDim2.fromOffset(L.ELEV[1], L.ELEV[2])
	e.ZIndex = 2000 + L.ELEV[2]
	e.Parent = ctx.actors
	S.elev = keep(e)
	-- 受付の机（背景と同じ絵）：受付の人の手前にかさねる
	local dk = spr("desk")
	dk.Position = UDim2.fromOffset(L.X0 + 1084, 258)
	dk.ZIndex = 2000 + 356 -- 机の手前（y=362）に立った人が机のうしろにかくれないように
	dk.Parent = ctx.actors
	keep(dk)
	-- 赤じゅうたん（床の上・人の下）
	local cp = spr("carpet")
	cp.AnchorPoint = Vector2.new(0.5, 1)
	cp.Position = UDim2.fromOffset(L.CARPET[1], L.CARPET[2])
	cp.ZIndex = 2
	cp.Parent = ctx.ground
	keep(cp)
	-- 窓：日本の昼（6〜18時）は青空、夜は夜景
	local hr = os.date("!*t", os.time() + 9 * 3600).hour
	S.winName = if hr >= 6 and hr < 18 then "win_day" else "win_night"
	S.wins = {}
	for _, w in L.WINDOWS do
		local l = spr(S.winName)
		l.AnchorPoint = Vector2.new(0.5, 1)
		l.Position = UDim2.fromOffset(w[1], w[2])
		l.ZIndex = 2000 + 100
		l.Parent = ctx.actors
		table.insert(S.wins, keep(l))
	end
	-- ロープの柵・看板（足もとで人と重ねる）
	for _, r in L.ROPES do
		local l = spr("rope")
		l.AnchorPoint = Vector2.new(0.5, 1)
		l.Position = UDim2.fromOffset(r[1], r[2])
		l.ZIndex = 2000 + r[2]
		if r[3] then
			Sprite.apply(l, "Lounge/rope", true)
		end
		l.Parent = ctx.actors
		keep(l)
	end
	local sg = spr("sign")
	sg.AnchorPoint = Vector2.new(0.5, 1)
	sg.Position = UDim2.fromOffset(L.SIGN[1], L.SIGN[2])
	sg.ZIndex = 2000 + L.SIGN[2]
	sg.Parent = ctx.actors
	keep(sg)
	keep(UI.text({ Text = "LOUNGE", TextSize = 8, TextColor3 = Color3.fromRGB(110, 70, 20), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(50, 14), Position = UDim2.fromOffset(L.SIGN[1], L.SIGN[2] - 69), ZIndex = 2000 + L.SIGN[2] + 1, Parent = ctx.actors }))
	-- シャンデリア（天井から。人より手前）：やわらかい光がゆれる
	S.chands = {}
	for _, x in L.CHANDS do
		local g = Sprite.new("Misc/glow")
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Size = UDim2.fromOffset(220, 160)
		g.Position = UDim2.fromOffset(x, 120)
		g.ImageColor3 = Color3.fromRGB(255, 214, 140)
		g.ImageTransparency = 0.55
		g.ZIndex = 4500
		g.Parent = ctx.actors
		keep(g)
		TweenService:Create(g, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.72, Size = UDim2.fromOffset(200, 146) }):Play()
		local l = spr("chand")
		l.AnchorPoint = Vector2.new(0.5, 0)
		l.Position = UDim2.fromOffset(x, 0)
		l.ZIndex = 4501
		l.Parent = ctx.actors
		table.insert(S.chands, keep(l))
	end
	S.twinkle = 0
	-- 記念撮影のライト（やわらかく光る）
	for _, o in { { L.PHOTO[1] - 61, 347 }, { L.PHOTO[1] + 48, 335 } } do
		local g = Sprite.new("Misc/glow")
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Size = UDim2.fromOffset(50, 44)
		g.Position = UDim2.fromOffset(o[1], o[2])
		g.ImageColor3 = Color3.fromRGB(255, 236, 170)
		g.ImageTransparency = 0.5
		g.ZIndex = 2000 + 431
		g.Parent = ctx.actors
		keep(g)
		TweenService:Create(g, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.7 }):Play()
	end
	-- クレーンゲームの台（ライトが点滅）
	S.cranes = {}
	for _, x in L.CRANES do
		local cr = spr("crane_a")
		cr.AnchorPoint = Vector2.new(0.5, 1)
		cr.Position = UDim2.fromOffset(x, L.CRANE_Y)
		cr.ZIndex = 2000 + L.CRANE_Y
		cr.Parent = ctx.actors
		table.insert(S.cranes, keep(cr))
	end
	S.blink = 0
	Crane.close()
	-- タップ・近くで押すボタン
	local hits = ctx.hits
	table.insert(hits, { p = Vector2.new(L.PHOTO[1], L.PHOTO[2]), lbl = "撮る", who = "記念撮影", ic = "Icon/talk", my = -120, far = 50, fn = function()
		photo(ctx)
	end })
	table.insert(hits, { p = Vector2.new(L.FOUNT[1], L.FOUNT[2]), lbl = "投げる", who = "噴水（コインを投げてねがいごと）", ic = "Icon/coin", my = -190, far = 70, fn = function()
		wish()
	end })
	table.insert(hits, { p = Vector2.new(L.CAFE[1], L.CAFE[2]), lbl = "注文", who = "カフェ", ic = "Icon/talk", my = -150, far = 60, fn = function()
		cafeOrder()
	end })
	for _, x in L.CRANES do
		table.insert(hits, { p = Vector2.new(x, L.CRANE_Y + 24), lbl = "あそぶ", who = "クレーンゲーム（1回 " .. L.CRANE_COST .. "コイン）", ic = "Icon/coin", my = -160, far = 50, fn = function()
			if Crane.isOpen() then
				Crane.close()
			else
				closePiano()
				Crane.open(ctx)
			end
		end })
	end
	table.insert(hits, { p = Vector2.new(L.EXIT[1], L.EXIT[2]), lbl = "出る", who = "館の入口", ic = "Icon/talk", my = -60, far = 70, fn = function()
		closePiano()
		task.spawn(function()
			pcall(ctx.invoke, "home", "exit")
		end)
	end })
	table.insert(hits, { p = Vector2.new(L.DESK[1], L.DESK[2]), lbl = "話す", who = "受付のメアリ", ic = "Icon/talk", my = -150, far = 80, fn = function()
		bubble(L.RECEP[1], L.RECEP[2] - 80, "いらっしゃいませ！ご自分のお部屋へご案内しますね。お友だちのお部屋の見学もできますよ。")
		visitList(ctx)
	end })
	table.insert(hits, { p = Vector2.new(L.ELEV_FRONT[1], L.ELEV_FRONT[2]), lbl = "乗る", who = "エレベーター", ic = "Icon/talk", my = -230, far = 70, fn = function()
		closePiano()
		elevatorTo(ctx)
	end })
	for i, st in L.SEATS do
		table.insert(hits, { p = Vector2.new(st[1], st[2]), lbl = "座る", who = st[4] or (if i <= 3 then "ソファ" else "ひじかけいす"), ic = "Icon/talk", my = -90, far = 34, fn = function()
			task.spawn(function()
				local ok, res = pcall(ctx.invoke, "home", "sit", i)
				if ok and res and res.err and res.err ~= "?" then
					ctx.toast(res.err)
				end
			end)
		end })
	end
	table.insert(hits, { p = Vector2.new(L.PIANO[1], L.PIANO[2]), lbl = "ひく", who = "ピアノ", ic = "Icon/talk", my = -180, far = 70, fn = function()
		if S.keys then
			closePiano()
		else
			openPiano()
		end
	end })
	table.insert(hits, { p = Vector2.new(L.VEND[1], L.VEND[2]), lbl = "買う", who = "自販機（1日1本無料）", ic = "Icon/coin", my = -150, far = 70, fn = function()
		local res = ctx.act("home", "vend")
		if res and res.ok then
			Audio.sfx("coin")
			dropCan(res)
			ctx.toast(tostring(res.n) .. " が出てきた！ コイン +" .. tostring(res.coins), "Icon/coin")
		end
	end })
end

-- 毎フレーム：水槽の魚（ラウンジにいる人の先頭のペット）・ピアノから離れたら鍵盤を閉じる
M.BARISTA = L.BARISTA

function M.update(_dt: number, st, me)
	S.me = me
	if S.keys and (not me or (Vector2.new(me.x, me.y) - Vector2.new(L.PIANO[1], L.PIANO[2])).Magnitude > 170) then
		closePiano()
	end
	if Crane.isOpen() and (not me or (Vector2.new(me.x, me.y) - Vector2.new(L.CRANE_FRONT[1], L.CRANE_FRONT[2])).Magnitude > 170) then
		Crane.close()
	end
	-- 噴水の水（2コマ）
	local fo = S.fount
	if fo and fo.Parent then
		S.fountT = (S.fountT or 0) + _dt
		if S.fountT > 0.28 then
			S.fountT = 0
			S.fountB = not S.fountB
			Sprite.apply(fo, if S.fountB then "Lounge/fount_b" else "Lounge/fount_a")
		end
	end
	-- クレーンの台のライト・シャンデリアのきらめき
	if S.cranes then
		S.blink += _dt
		if S.blink > 0.45 then
			S.blink = 0
			S.blinkB = not S.blinkB
			for i, cr in S.cranes do
				if cr.Parent then
					-- 2台は交互に光る
					Sprite.apply(cr, if S.blinkB == (i % 2 == 0) then "Lounge/crane_b" else "Lounge/crane_a")
				end
			end
		end
	end
	if S.chands and S.actors and S.actors.Parent then
		S.twinkle += _dt
		if S.twinkle > 0.35 then
			S.twinkle = 0
			local c = S.chands[math.random(1, #S.chands)]
			if c and c.Parent then
				local p = c.Position
				local sp = UI.text({ Text = "+", TextSize = math.random(8, 13), TextColor3 = Color3.fromRGB(255, 246, 200), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(p.X.Offset + math.random(-52, 52), math.random(80, 180)), ZIndex = 4502, Parent = S.actors })
				TweenService:Create(sp, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { TextTransparency = 1, Rotation = 45 }):Play()
				task.delay(0.75, function()
					sp:Destroy()
				end)
			end
		end
	end
	local tank = S.tank
	if not tank or not tank.Parent then
		return
	end
	local want = {}
	if st and st.scene == "town" then
		for _, p in st.pl do
			if p.pet and L.inLounge(p.x) then
				want[p.u] = p.pet
			end
		end
	end
	for u, f in S.fish do
		if want[u] ~= f.k then
			f.img:Destroy()
			S.fish[u] = nil
		end
	end
	local t = L.TANK
	local tw, th = t[3] - t[1], t[4] - t[2]
	for u, k in want do
		local f = S.fish[u]
		if not f then
			local img = Sprite.new("Mon/" .. k, true)
			local ok, _, w, h = pcall(Sprite.content, "Mon/" .. k)
			local sc = 0.42
			w, h = (if ok and w and w > 0 then w else 40) * sc, (if ok and h and h > 0 then h else 40) * sc
			img.Size = UDim2.fromOffset(w, h)
			img.AnchorPoint = Vector2.new(0.5, 0.5)
			img.ImageColor3 = Color3.fromRGB(190, 225, 255)
			img.ImageTransparency = 0.1
			img.ZIndex = 2
			img.Parent = tank
			f = { img = img, k = k, ph = math.random() * 10, sp = 0.25 + math.random() * 0.2, y = 0.25 + math.random() * 0.5, flip = false }
			S.fish[u] = f
		end
		-- 左右に行ったり来たり（ふわふわ上下）
		local c = os.clock() * f.sp + f.ph
		local x = (math.sin(c) * 0.5 + 0.5) * (tw - 30) + 15
		local y = f.y * th + math.sin(c * 3.1) * 6
		local right = math.cos(c) > 0
		if right ~= f.flip then
			f.flip = right
			Sprite.apply(f.img, "Mon/" .. k, not right)
			f.img.ImageColor3 = Color3.fromRGB(190, 225, 255)
		end
		f.img.Position = UDim2.fromOffset(x, y)
	end
end

function M.inLounge(x: number): boolean
	return L.inLounge(x)
end
M.BOUNDS = L.BOUNDS
M.RECEP = L.RECEP
M.FLOOR = L.FLOOR

return M
