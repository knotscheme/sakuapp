-- プロローグ：はじめての人が最初に見る、約60秒の「伝説のテイマー」の最終決戦（見るだけ＋奥義ボタンを1回タップ）
-- 最強の仲間3体と始原の魔導書で黒い霧の主を追いつめる → 最後の呪いで魔導書がひび割れ、仲間は光になり、記憶が7つのかけらになって散る
-- → 暗転して、チュートリアル（草原で目が覚める）へ。サーバーには tut/pro で「見た」と覚える
-- 絵（あれば使う。なければ代わりの絵）：Prologue/castle（背景）、Prologue/boss・boss2（霧の主・呪い）、Prologue/book・book_crack（魔導書）、Prologue/shard（記憶のかけら）
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Monsters = require(ReplicatedStorage:WaitForChild("Shared").Config.Monsters)
local Skills = require(ReplicatedStorage:WaitForChild("Shared").Config.Skills)
local Sprite = require(script.Parent.Sprite)
local UI = require(script.Parent.UI)
local Fx = require(script.Parent.Fx)
local Audio = require(script.Parent.Audio)

local P = {}

-- 伝説のテイマーの仲間（{ id, 横, 足もと, 大きさ }）。奥義もこの順
P.TEAM = {
	{ "rd_gold", 300, 300, 150 },
	{ "rd_tree", 150, 250, 130 },
	{ "sr_volkaiser", 330, 470, 180 },
}
-- 奥義はしないけれど一緒に戦う仲間（数で迫力を出す）
P.SUB = {
	{ "ur_stella", 70, 360, 120 },
	{ "ur_abyss", 90, 500, 130 },
}
local FOE_TINT = Color3.fromRGB(40, 16, 60) -- 霧の手下（黒い霧にのまれたモンスターの影）
local BOSS_X, BOSS_Y = 720, 470 -- 霧の主の足もと（960×540 の枠）

local function has(n: string): boolean
	return Sprite.rectOf(n) ~= nil
end

-- 伝説のテイマーの見た目（赤いツンツン髪・キリッと顔・ナイトの軽鎧・英雄のマント・始原の魔導書）
-- 記憶をなくしたあと＝はじめの見た目（茶色の髪・見習いテイマーの緑の服・こまり顔。PlayerData の default と同じ）
local LEGEND = "1,h1,5,f2,0,knight,0,none,hero,origin"
local RESET = "1,h1,1,f3,0,apprentice,0,none,none,novice"
local function heroKey(_p): string
	return LEGEND
end

function P.play(prof)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Prologue"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local root = UI.frame({ BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), Active = true, Parent = gui })
	local stg = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(960, 540), ZIndex = 2, Parent = root })
	local sc = Instance.new("UIScale")
	sc.Parent = stg
	local function fit()
		sc.Scale = math.min(root.AbsoluteSize.Y / 540, root.AbsoluteSize.X / 960)
	end
	fit()
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	local prevBgm = Audio.current()
	Audio.bgm("boss")
	local skipped = false
	local skipBtn = UI.button({ Text = "スキップ", TextSize = 14, Size = UDim2.fromOffset(100, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), BackgroundColor3 = UI.C.edge, BackgroundTransparency = 0.3, ZIndex = 90, Parent = root }, function()
		skipped = true
	end)
	skipBtn.ZIndex = 90
	local function W(t: number)
		local t0 = os.clock()
		while os.clock() - t0 < t and not skipped do
			task.wait()
		end
	end
	local function S(n: string, v: number?)
		if not skipped then
			Audio.sfx(n, 0, v or 1.4)
		end
	end
	-- 黒い画面に語りの文字
	local function narrate(lines: { string }, each: number)
		for _, s in lines do
			if skipped then
				return
			end
			local t = UI.text({ Text = s, TextSize = 26, TextColor3 = Color3.fromRGB(235, 225, 255), TextTransparency = 1, Size = UDim2.new(1, -80, 0, 40), Position = UDim2.fromOffset(40, 250), ZIndex = 80, Parent = stg })
			UI.tween(t, 0.6, { TextTransparency = 0 })
			W(each)
			UI.tween(t, 0.4, { TextTransparency = 1 })
			W(0.45)
			t:Destroy()
		end
	end
	local function shake(px: number, t: number)
		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < t and stg.Parent do
				local k = 1 - (os.clock() - t0) / t
				stg.Position = UDim2.new(0.5, math.random(-px, px) * k, 0.5, math.random(-px, px) * k * 0.7)
				task.wait()
			end
			stg.Position = UDim2.fromScale(0.5, 0.5)
		end)
	end
	local function dmg(n: number, x: number, y: number, big: boolean?)
		local s = tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
		local d = UI.text({ Text = s, TextSize = if big then 40 else 24, TextColor3 = if big then Color3.fromRGB(255, 210, 60) else Color3.new(1, 1, 1), Size = UDim2.fromOffset(260, 44), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Rotation = math.random(-8, 8), ZIndex = 30, Parent = stg })
		UI.pop(d)
		UI.tween(d, 1.0, { Position = d.Position - UDim2.fromOffset(0, 50), TextTransparency = 1 })
		task.delay(1.05, function()
			d:Destroy()
		end)
	end

	-- 0) 語り
	W(0.6)
	narrate({ "――むかし、ひとりのテイマーがいた。", "最強の仲間と「始原の魔導書」をたずさえた、伝説のテイマー。", "世界を黒い霧でおおう「霧の主」との、最後の戦い――" }, 2.0)

	-- 1) 霧の城の決戦
	local scene = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1, Parent = stg })
	local bgImg = Sprite.new(if has("Prologue/castle") then "Prologue/castle" else "GachaBg/night")
	bgImg.Size = UDim2.fromOffset(1200, 675)
	bgImg.AnchorPoint = Vector2.new(0.5, 0.5)
	bgImg.Position = UDim2.fromOffset(480, 270)
	bgImg.ScaleType = Enum.ScaleType.Crop
	if not has("Prologue/castle") then
		bgImg.ImageColor3 = Color3.fromRGB(150, 100, 190)
	end
	bgImg.ImageTransparency = 1
	bgImg.ZIndex = 1
	bgImg.Parent = scene
	UI.tween(bgImg, 0.8, { ImageTransparency = 0 })
	-- 霧の主
	local bossKey = if has("Prologue/boss") then "Prologue/boss" else "Raid/moon"
	local _, iw, ih = Sprite.content(bossKey)
	iw, ih = math.max(iw or 1, 1), math.max(ih or 1, 1)
	local BH = 430
	local BW = math.min(BH * iw / ih, 520)
	local boss = Sprite.new(bossKey)
	boss.AnchorPoint = Vector2.new(0.5, 1)
	boss.Size = UDim2.fromOffset(BW, BW * ih / iw)
	boss.Position = UDim2.fromOffset(BOSS_X + 300, BOSS_Y)
	boss.ZIndex = 4
	boss.Parent = scene
	UI.tween(boss, 0.7, { Position = UDim2.fromOffset(BOSS_X, BOSS_Y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	-- テイマー（自分の見た目＋英雄のマント）と仲間
	local hero = Instance.new("ImageLabel")
	hero.BackgroundTransparency = 1
	hero.AnchorPoint = Vector2.new(0.5, 1)
	hero.Size = UDim2.fromOffset(120, 120)
	hero.Position = UDim2.fromOffset(-100, 430)
	hero.ZIndex = 6
	hero.Parent = scene
	Sprite.applyAvatar(hero, heroKey(prof), true, "i0")
	UI.tween(hero, 0.6, { Position = UDim2.fromOffset(200, 430) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local mons = {}
	for i, t in P.TEAM do
		local m = Sprite.new("Mon/" .. t[1], true)
		m.AnchorPoint = Vector2.new(0.5, 1)
		m.Size = UDim2.fromOffset(t[4], t[4])
		m.Position = UDim2.fromOffset(t[2] - 300, t[3])
		m.ZIndex = if t[3] > 430 then 7 else 5
		m.Parent = scene
		UI.tween(m, 0.6 + i * 0.1, { Position = UDim2.fromOffset(t[2], t[3]) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		mons[i] = m
	end
	for i, t in P.SUB do
		local m = Sprite.new("Mon/" .. t[1], true)
		m.AnchorPoint = Vector2.new(0.5, 1)
		m.Size = UDim2.fromOffset(t[4], t[4])
		m.Position = UDim2.fromOffset(t[2] - 300, t[3])
		m.ZIndex = if t[3] > 430 then 7 else 5
		m.Parent = scene
		UI.tween(m, 0.8 + i * 0.1, { Position = UDim2.fromOffset(t[2], t[3]) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		table.insert(mons, m)
	end
	local ALL = table.clone(P.TEAM)
	for _, t in P.SUB do
		table.insert(ALL, t)
	end
	-- 霧の手下：右から群れでおしよせる。ふつうの攻撃で1体ずつ、奥義でまとめて吹き飛ぶ
	local POOL = {}
	for id, mm in Monsters do
		if (mm.r == "Common" or mm.r == "Rare") and not mm.sec and Sprite.rectOf("Mon/" .. id) then
			table.insert(POOL, id)
		end
	end
	table.sort(POOL)
	local foes = {}
	local function spawnFoes(n: number)
		for _ = 1, n do
			if #POOL == 0 then
				return
			end
			local f = Sprite.new("Mon/" .. POOL[math.random(1, #POOL)], true)
			local sz = math.random(64, 92)
			local y = math.random(250, 510)
			f.AnchorPoint = Vector2.new(0.5, 1)
			f.Size = UDim2.fromOffset(sz, sz)
			f.Position = UDim2.fromOffset(1000 + math.random(0, 200), y)
			f.ImageColor3 = FOE_TINT
			f.ZIndex = if y > 430 then 7 else 5
			f.Parent = scene
			UI.tween(f, 0.9 + math.random() * 0.5, { Position = UDim2.fromOffset(math.random(430, 640), y) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			table.insert(foes, f)
		end
	end
	-- 手下を1体たおす（ダメージ数字・ふっとぶ）
	local function killFoe(f: ImageLabel, big: boolean?)
		local i = table.find(foes, f)
		if i then
			table.remove(foes, i)
		end
		local pos = f.Position
		dmg(math.random(if big then 1000000 else 80000, if big then 9999999 else 300000), pos.X.Offset, pos.Y.Offset - 80, big)
		UI.tween(f, 0.55, { Position = pos + UDim2.fromOffset(math.random(160, 320), math.random(-220, -80)), Rotation = math.random(200, 600), ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.6, function()
			f:Destroy()
		end)
	end
	spawnFoes(12)
	-- 魔導書（テイマーの頭の上で光る）
	local book = Sprite.new(if has("Prologue/book") then "Prologue/book" else "Icon/book")
	book.AnchorPoint = Vector2.new(0.5, 0.5)
	book.Size = UDim2.fromOffset(56, 56)
	book.Position = UDim2.fromOffset(200, 290)
	book.ImageTransparency = 1
	book.ZIndex = 8
	book.Parent = scene
	UI.tween(book, 0.6, { ImageTransparency = 0 })
	-- 霧の主の HP
	local hpBox = UI.frame({ BackgroundColor3 = Color3.fromRGB(20, 10, 30), BackgroundTransparency = 0.2, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(480, 16), Size = UDim2.fromOffset(560, 22), ZIndex = 20, Parent = scene })
	local hpBar = UI.frame({ BackgroundColor3 = Color3.fromRGB(190, 60, 230), Size = UDim2.fromScale(1, 1), ZIndex = 21, Parent = hpBox })
	UI.text({ Text = "黒い霧の主", TextSize = 16, TextColor3 = Color3.fromRGB(240, 220, 255), Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 24), ZIndex = 21, Parent = hpBox })
	local hp = 1
	local function hit(frac: number)
		hp = math.max(hp - frac, 0.03)
		UI.tween(hpBar, 0.3, { Size = UDim2.fromScale(hp, 1) })
		boss.ImageColor3 = Color3.fromRGB(255, 160, 160)
		task.delay(0.08, function()
			boss.ImageColor3 = Color3.new(1, 1, 1)
		end)
	end
	S("s_roar", 1.6)
	shake(10, 0.6)
	W(1.2)
	local banner = UI.text({ Text = "最終決戦 ― 霧の城", TextSize = 34, TextColor3 = Color3.fromRGB(255, 220, 120), Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 120), ZIndex = 40, Parent = stg })
	UI.pop(banner)
	W(1.3)
	banner:Destroy()

	-- 2) ふつうの攻撃（自動）
	local t0 = os.clock()
	local k = 0
	while os.clock() - t0 < 4.5 and not skipped do
		k += 1
		local i = (k - 1) % #mons + 1
		local m, t = mons[i], ALL[i]
		UI.tween(m, 0.12, { Position = UDim2.fromOffset(t[2] + 60, t[3]) })
		task.delay(0.14, function()
			UI.tween(m, 0.2, { Position = UDim2.fromOffset(t[2], t[3]) })
		end)
		S("h_tap" .. (k % 3 + 1), 1)
		-- 手下を2体ずつたおす。たまにボスにも
		for _ = 1, 2 do
			if #foes > 0 then
				killFoe(foes[math.random(1, #foes)])
			end
		end
		if k % 3 == 0 then
			dmg(math.random(120000, 480000), BOSS_X + math.random(-120, 120), 200 + math.random(-60, 80))
			hit(0.03)
		end
		if #foes < 6 then
			spawnFoes(8) -- つぎの群れ
		end
		W(0.22)
	end

	-- 3) 奥義ボタン（1回タップ。6秒で自動）
	local tapped = false
	if not skipped then
		S("u_charge")
		UI.tween(book, 0.3, { Size = UDim2.fromOffset(80, 80) })
		local ob = UI.button({ Text = "奥義！", TextSize = 34, Size = UDim2.fromOffset(220, 76), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(480, 470), BackgroundColor3 = Color3.fromRGB(230, 150, 30), ZIndex = 50, Parent = stg }, function()
			tapped = true
		end)
		ob.ZIndex = 50
		local hint = UI.text({ Text = "タップ！", TextSize = 20, TextColor3 = Color3.fromRGB(255, 240, 160), Size = UDim2.fromOffset(220, 26), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(480, 428), ZIndex = 50, Parent = stg })
		local w0 = os.clock()
		while not tapped and not skipped and os.clock() - w0 < 6 do
			local s = 1 + 0.06 * math.sin((os.clock() - w0) * 8)
			ob.Size = UDim2.fromOffset(220 * s, 76 * s)
			task.wait()
		end
		ob:Destroy()
		hint:Destroy()
	end

	-- 4) 3体の奥義
	for i, t in P.TEAM do
		if skipped then
			break
		end
		local m = Monsters[t[1]]
		local SK = Skills[t[1]]
		if m and SK and SK.ou then
			S("u_slash")
			local d = Fx.cutIn({ rar = "Ultra", el = m.el, tag = "奥義", sub = m.n, name = SK.ou.n, mon = t[1], parent = root })
			W(d)
			if skipped then
				break
			end
			local wf = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = root })
			W(0.15)
			S("u_blast")
			S("u_" .. string.lower(m.el or "light"), 1.2)
			UI.tween(wf, 0.5, { BackgroundTransparency = 1 })
			task.delay(0.55, function()
				wf:Destroy()
			end)
			local pts = { { BOSS_X - 80, 260 }, { BOSS_X + 60, 220 }, { BOSS_X, 340 }, { BOSS_X + 120, 320 }, { BOSS_X - 40, 180 } }
			local dur = Fx.ultShow(SK.sec, m.el, scene, pts, BOSS_X)
			shake(14, 0.9)
			-- 画面中の手下をまとめて吹き飛ばす
			for j, f in table.clone(foes) do
				task.delay(0.15 + j * 0.04, function()
					if f.Parent then
						killFoe(f, true)
					end
				end)
			end
			for j = 1, 4 do
				task.delay(0.2 + j * 0.18, function()
					if not skipped then
						dmg(math.random(1000000, 9999999), BOSS_X + math.random(-140, 140), 150 + math.random(0, 200), true)
						hit(0.06)
					end
				end)
			end
			W(math.min(dur, 2.4) + 0.2)
			if i < #P.TEAM then
				spawnFoes(14) -- また群れがおしよせる
				W(0.6)
			end
		end
		if i == #P.TEAM then
			W(0.4)
		end
	end

	-- 5) 最後の呪い：魔導書がひび割れ、仲間は光になり、記憶が7つのかけらになって散る
	if not skipped then
		local dark = UI.frame({ BackgroundColor3 = Color3.fromRGB(30, 0, 50), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = scene })
		UI.tween(dark, 1.0, { BackgroundTransparency = 0.35 })
		S("s_drone", 1.8)
		local say = UI.text({ Text = "「……まだだ。おまえの記憶ごと、すべて霧に沈めてやる……！」", TextSize = 22, TextColor3 = Color3.fromRGB(255, 120, 200), Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, 70), ZIndex = 40, Parent = stg })
		UI.pop(say)
		if has("Prologue/boss2") then
			Sprite.apply(boss, "Prologue/boss2")
		end
		UI.tween(boss, 1.2, { Size = boss.Size + UDim2.fromOffset(BW * 0.15, BW * 0.15 * ih / iw) })
		W(2.2)
		say:Destroy()
		local nm = UI.text({ Text = "霧の呪い", TextSize = 48, TextColor3 = Color3.fromRGB(210, 120, 255), Size = UDim2.new(1, 0, 0, 56), Position = UDim2.fromOffset(0, 130), ZIndex = 40, Parent = stg })
		UI.pop(nm)
		S("s_roar", 1.8)
		S("u_dark", 1.4)
		local wf = UI.frame({ BackgroundColor3 = Color3.fromRGB(150, 60, 220), BackgroundTransparency = 0.1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = root })
		UI.tween(wf, 0.8, { BackgroundTransparency = 1 })
		shake(18, 1.2)
		W(1.0)
		nm:Destroy()
		-- 魔導書がひび割れる
		if has("Prologue/book_crack") then
			Sprite.apply(book, "Prologue/book_crack")
		else
			book.ImageColor3 = Color3.fromRGB(110, 90, 120)
		end
		book.Rotation = -12
		shake(6, 0.4)
		W(0.8)
		-- 仲間が光になって消える
		local cry = UI.text({ Text = "「みんな……！」", TextSize = 24, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(300, 30), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(200, 300), ZIndex = 40, Parent = stg })
		UI.pop(cry)
		S("s_rise", 1.4)
		for i, m in mons do
			task.delay(i * 0.2, function()
				UI.tween(m, 1.4, { Position = m.Position - UDim2.fromOffset(0, 260), ImageTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				local p = Fx.sheetUI("hatch_rainbow", scene, m.Position.X.Offset, m.Position.Y.Offset - 70, 200, 8)
				p.play(0, (p.n or 8) - 1, 1.2, true)
			end)
		end
		W(1.8)
		cry:Destroy()
		-- 光につつまれて、伝説のテイマーの姿が消える（茶色の髪・旅人の服・こまり顔へ）
		local fl = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = root })
		UI.tween(fl, 0.7, { BackgroundTransparency = 1 })
		task.delay(0.75, function()
			fl:Destroy()
		end)
		Sprite.applyAvatar(hero, RESET, true, "i0")
		-- 記憶のかけらが7つ、飛び散る
		S("s_shower", 1.6)
		local shardKey = if has("Prologue/shard") then "Prologue/shard" else "Fx/gsky_star1"
		for i = 1, 7 do
			local s = Sprite.new(shardKey)
			s.AnchorPoint = Vector2.new(0.5, 0.5)
			s.Size = UDim2.fromOffset(36, 36)
			s.Position = UDim2.fromOffset(200, 360)
			s.ZIndex = 12
			s.Parent = scene
			local a = (i / 7) * math.pi * 2 + math.random() * 0.4
			UI.tween(s, 1.4 + math.random() * 0.4, { Position = UDim2.fromOffset(200 + math.cos(a) * 900, 360 + math.sin(a) * 600), Rotation = math.random(-360, 360) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		end
		UI.tween(book, 1.0, { ImageTransparency = 1 })
		W(1.6)
		-- 真っ白 → 暗転
		local wf2 = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 70, Parent = root })
		UI.tween(wf2, 0.8, { BackgroundTransparency = 0 })
		W(1.0)
		scene:Destroy()
		UI.tween(wf2, 1.0, { BackgroundColor3 = Color3.new(0, 0, 0) })
		W(1.1)
		narrate({ "……そして、伝説のテイマーは", "仲間も、魔導書も、自分のことさえも――すべてを忘れた。" }, 1.8)
	end
	skipBtn:Destroy()
	Audio.bgm(if prevBgm ~= "" and prevBgm ~= "boss" then prevBgm else "town")
	UI.tween(root, 0.8, { BackgroundTransparency = 1 })
	for _, c in stg:GetDescendants() do
		if c:IsA("GuiObject") then
			c.Visible = false
		end
	end
	task.wait(0.85)
	gui:Destroy()
end


-- 記憶のかけらの回想：かけらが光る → 回想の絵と文（タップで次へ）→ もどってきたもの
function P.memory(i: number)
	local Memory = require(ReplicatedStorage:WaitForChild("Shared").Config.Memory)
	local G = require(ReplicatedStorage:WaitForChild("Shared").Config.Game)
	local M = Memory.LIST[i]
	if not M then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Memory"
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local root = UI.frame({ BackgroundColor3 = Color3.fromRGB(6, 6, 16), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Active = true, Parent = gui })
	UI.tween(root, 0.5, { BackgroundTransparency = 0 })
	local stg = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(960, 540), ZIndex = 2, Parent = root })
	local sc = Instance.new("UIScale")
	sc.Parent = stg
	local function fit()
		sc.Scale = math.min(root.AbsoluteSize.Y / 540, root.AbsoluteSize.X / 960)
	end
	fit()
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	Audio.duck(true)
	-- タップで進む
	local tapped = false
	local tapBtn = Instance.new("TextButton")
	tapBtn.BackgroundTransparency = 1
	tapBtn.Text = ""
	tapBtn.Size = UDim2.fromScale(1, 1)
	tapBtn.ZIndex = 1
	tapBtn.Parent = root
	tapBtn.MouseButton1Click:Connect(function()
		tapped = true
	end)
	local function waitTap(t: number)
		tapped = false
		local t0 = os.clock()
		while not tapped and os.clock() - t0 < t do
			task.wait()
		end
	end
	task.wait(0.5)
	-- 1) かけらが光る
	Audio.sfx("s_shower", 0, 1.4)
	local shard = Sprite.new(if has("Prologue/shard") then "Prologue/shard" else "Fx/gsky_star1")
	shard.AnchorPoint = Vector2.new(0.5, 0.5)
	shard.Size = UDim2.fromOffset(20, 20)
	shard.Position = UDim2.fromOffset(480, 250)
	shard.ZIndex = 5
	shard.Parent = stg
	UI.tween(shard, 0.6, { Size = UDim2.fromOffset(150, 150), Rotation = 360 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local head = UI.text({ Text = "記憶のかけら " .. i .. " / " .. Memory.N, TextSize = 22, TextColor3 = Color3.fromRGB(170, 230, 255), Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 360), ZIndex = 5, Parent = stg })
	local ttl = UI.text({ Text = "「" .. M.t .. "」", TextSize = 34, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 392), ZIndex = 5, Parent = stg })
	UI.pop(ttl)
	waitTap(2.2)
	local wf = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), ZIndex = 40, Parent = root })
	UI.tween(wf, 0.8, { BackgroundTransparency = 1 })
	task.delay(0.85, function()
		wf:Destroy()
	end)
	shard:Destroy()
	head:Destroy()
	ttl:Destroy()
	-- 2) 回想の絵と文
	Audio.sfx("s_night", 0, 1.2)
	if M.img and has(M.img) then
		local im = Sprite.new(M.img)
		im.AnchorPoint = Vector2.new(0.5, 0)
		im.Size = UDim2.fromOffset(704, 396)
		im.Position = UDim2.fromOffset(480, 14)
		im.ImageTransparency = 1
		im.ZIndex = 3
		im.Parent = stg
		UI.tween(im, 0.8, { ImageTransparency = 0, Size = UDim2.fromOffset(720, 405) })
	else
		local im = Sprite.new(if has("Prologue/shard") then "Prologue/shard" else "Fx/gsky_star1")
		im.AnchorPoint = Vector2.new(0.5, 0.5)
		im.Size = UDim2.fromOffset(120, 120)
		im.Position = UDim2.fromOffset(480, 200)
		im.ImageTransparency = 0.3
		im.ZIndex = 3
		im.Parent = stg
	end
	local box = UI.frame({ BackgroundColor3 = Color3.fromRGB(10, 12, 30), BackgroundTransparency = 0.15, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(480, 532), Size = UDim2.fromOffset(820, 104), ZIndex = 6, Parent = stg })
	local tx = UI.text({ Text = "", TextSize = 20, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -40, 1, -30), Position = UDim2.fromOffset(20, 12), ZIndex = 7, Parent = box })
	UI.text({ Text = "タップで次へ", TextSize = 11, TextColor3 = Color3.fromRGB(150, 160, 190), AnchorPoint = Vector2.new(1, 1), Size = UDim2.fromOffset(120, 14), Position = UDim2.new(1, -10, 1, -6), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 7, Parent = box })
	for _, line in M.lines do
		-- 1文字ずつ（タップで全部出す）
		tapped = false
		local n = utf8.len(line) or #line
		for c = 1, n do
			if tapped then
				break
			end
			tx.Text = string.sub(line, 1, (utf8.offset(line, c + 1) or (#line + 1)) - 1)
			task.wait(0.04)
		end
		tx.Text = line
		waitTap(6)
	end
	-- 3) もどってきたもの
	for _, c in stg:GetChildren() do
		if c:IsA("GuiObject") then
			UI.tween(c, 0.4, { BackgroundTransparency = 1 })
			c.Visible = false
		end
	end
	local rw = M.rw
	local art, label
	if rw.mon then
		art = Sprite.new("Mon/" .. rw.mon)
		label = ((Monsters[rw.mon] and Monsters[rw.mon].n) or rw.mon) .. " がもどってきた！"
	elseif rw.book then
		art = Sprite.new("Icon/book_" .. rw.book)
		label = ((G.BOOKS[rw.book] and G.BOOKS[rw.book].n) or rw.book) .. " がもどってきた！"
	else
		art = Sprite.new("Icon/gem")
		label = "ダイヤ " .. (rw.gem or 0) .. " をもらった"
	end
	local p = Fx.sheetUI("hatch_rainbow", stg, 480, 230, 420, 3)
	p.play(0, (p.n or 8) - 1, 1.2, true)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Size = UDim2.fromOffset(30, 30)
	art.Position = UDim2.fromOffset(480, 230)
	art.ZIndex = 5
	art.Parent = stg
	UI.tween(art, 0.4, { Size = UDim2.fromOffset(240, 240) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	Audio.sfx(if rw.mon or rw.book then "u_get" else "g_res2", 0, 1.4)
	local lb = UI.text({ Text = label, TextSize = 30, TextColor3 = Color3.fromRGB(255, 225, 120), Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 380), ZIndex = 6, Parent = stg })
	UI.pop(lb)
	if rw.book and rw.gem then
		UI.text({ Text = "＋ ダイヤ " .. rw.gem, TextSize = 18, TextColor3 = Color3.fromRGB(170, 230, 255), Size = UDim2.new(1, 0, 0, 24), Position = UDim2.fromOffset(0, 422), ZIndex = 6, Parent = stg })
	end
	if rw.book then
		UI.text({ Text = "魔導書ショップで装備できるよ", TextSize = 14, TextColor3 = Color3.fromRGB(200, 200, 220), Size = UDim2.new(1, 0, 0, 20), Position = UDim2.fromOffset(0, 450), ZIndex = 6, Parent = stg })
	end
	task.wait(0.6)
	local done = false
	local ok = UI.button({ Text = "OK", TextSize = 18, Size = UDim2.fromOffset(160, 44), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromOffset(480, 530), BackgroundColor3 = UI.C.green, ZIndex = 8, Parent = stg }, function()
		done = true
	end)
	ok.ZIndex = 8
	local t0 = os.clock()
	while not done and os.clock() - t0 < 30 do
		task.wait()
	end
	Audio.duck(false)
	UI.tween(root, 0.5, { BackgroundTransparency = 1 })
	stg.Visible = false
	task.wait(0.55)
	gui:Destroy()
end


-- 全画面の土台（960×540 の枠を画面に合わせる）
local function screenRoot(name: string)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local root = UI.frame({ BackgroundColor3 = Color3.fromRGB(8, 10, 22), BackgroundTransparency = 0, Size = UDim2.fromScale(1, 1), Active = true, Parent = gui })
	local bg = Sprite.new("GachaBg/day")
	bg.Size = UDim2.fromScale(1, 1)
	bg.ScaleType = Enum.ScaleType.Crop
	bg.ImageColor3 = Color3.fromRGB(150, 160, 190)
	bg.Parent = root
	local stg = UI.frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(960, 540), ZIndex = 2, Parent = root })
	local sc = Instance.new("UIScale")
	sc.Parent = stg
	local function fit()
		sc.Scale = math.min(root.AbsoluteSize.Y / 540, root.AbsoluteSize.X / 960)
	end
	fit()
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	return gui, stg
end

local function avKey(av, weapon): string
	return table.concat({ av.skin, av.hair, av.hc, av.face, av.eye, av.outfit, av.ot, av.hat, av.cape, weapon or "novice" }, ",")
end

-- 歩いたり止まったりする大きなアバター
local function bigAvatar(parent: Instance, x: number, y: number, sz: number): (string) -> ()
	local im = Instance.new("ImageLabel")
	im.BackgroundTransparency = 1
	im.AnchorPoint = Vector2.new(0.5, 0.5)
	im.Size = UDim2.fromOffset(sz, sz)
	im.Position = UDim2.fromOffset(x, y)
	im.ZIndex = 5
	im.Parent = parent
	local key = ""
	task.spawn(function()
		local f = 0
		while im.Parent do
			f += 1
			if key ~= "" then
				Sprite.applyAvatar(im, key, false, if f % 2 == 0 then "i0" else "i1")
			end
			task.wait(0.5)
		end
	end)
	return function(k: string)
		key = k
		Sprite.applyAvatar(im, k, false, "i0")
	end
end

-- 「今のキャラで進めますか？」 → true＝このまま／false＝キャラ作成へ
function P.ask(prof): boolean
	local gui, stg = screenRoot("CharAsk")
	local set = bigAvatar(stg, 480, 230, 260)
	set(avKey(prof.av, prof.weapon))
	UI.text({ Text = "今のキャラで進めますか？", TextSize = 32, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, 24), ZIndex = 6, Parent = stg })
	UI.text({ Text = "「いいえ」で髪型・顔・色を選べるよ（この1回は無料）", TextSize = 16, TextColor3 = Color3.fromRGB(200, 215, 240), Size = UDim2.new(1, 0, 0, 22), Position = UDim2.fromOffset(0, 66), ZIndex = 6, Parent = stg })
	local ans: boolean? = nil
	local y = UI.button({ Text = "はい", TextSize = 22, Size = UDim2.fromOffset(200, 56), AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromOffset(465, 500), BackgroundColor3 = UI.C.green, ZIndex = 6, Parent = stg }, function()
		ans = true
	end)
	y.ZIndex = 6
	local n = UI.button({ Text = "いいえ（キャラ作成）", TextSize = 20, Size = UDim2.fromOffset(240, 56), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(495, 500), BackgroundColor3 = Color3.fromRGB(70, 110, 220), ZIndex = 6, Parent = stg }, function()
		ans = false
	end)
	n.ZIndex = 6
	while ans == nil do
		task.wait()
	end
	gui:Destroy()
	return ans == true
end

-- キャラ作成：髪型・顔（＜ ＞で切りかえ）、髪の色・瞳の色・肌の色（色の丸）。おまかせ・決定。決定で cfg を返す
function P.make(prof)
	local G = require(ReplicatedStorage:WaitForChild("Shared").Config.Game)
	local gui, stg = screenRoot("CharMake")
	local av = table.clone(prof.av or {})
	local function keys(t)
		local out = {}
		for k in t do
			table.insert(out, k)
		end
		table.sort(out, function(a, b)
			return (tonumber(string.sub(a, 2)) or 0) < (tonumber(string.sub(b, 2)) or 0)
		end)
		return out
	end
	local HAIRS, FACES = keys(G.HAIRS), keys(G.FACES)
	local set = bigAvatar(stg, 220, 280, 300)
	UI.text({ Text = "キャラ作成", TextSize = 30, TextColor3 = Color3.new(1, 1, 1), Size = UDim2.fromOffset(440, 40), Position = UDim2.fromOffset(0, 20), ZIndex = 6, Parent = stg })
	local panel = UI.frame({ BackgroundColor3 = Color3.fromRGB(14, 18, 40), BackgroundTransparency = 0.2, Position = UDim2.fromOffset(440, 30), Size = UDim2.fromOffset(500, 400), ZIndex = 5, Parent = stg })
	local redraw: () -> () = function() end
	local function refresh()
		set(avKey(av, prof.weapon))
		redraw()
	end
	local labels = {}
	-- ＜ 名前 ＞ の列
	local function stepRow(y: number, title: string, list: { string }, names, field: string)
		UI.text({ Text = title, TextSize = 16, TextColor3 = Color3.fromRGB(180, 200, 240), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(90, 40), Position = UDim2.fromOffset(16, y), ZIndex = 6, Parent = panel })
		local lb = UI.text({ Text = "", TextSize = 18, Size = UDim2.fromOffset(220, 40), Position = UDim2.fromOffset(160, y), ZIndex = 6, Parent = panel })
		local function mv(d: number)
			local i = table.find(list, av[field]) or 1
			av[field] = list[(i - 1 + d) % #list + 1]
			refresh()
		end
		local l = UI.button({ Text = "＜", TextSize = 20, Size = UDim2.fromOffset(48, 40), Position = UDim2.fromOffset(106, y), BackgroundColor3 = UI.C.edge, ZIndex = 6, Parent = panel }, function()
			mv(-1)
		end)
		l.ZIndex = 6
		local r = UI.button({ Text = "＞", TextSize = 20, Size = UDim2.fromOffset(48, 40), Position = UDim2.fromOffset(386, y), BackgroundColor3 = UI.C.edge, ZIndex = 6, Parent = panel }, function()
			mv(1)
		end)
		r.ZIndex = 6
		table.insert(labels, function()
			local i = table.find(list, av[field]) or 1
			lb.Text = ((names[av[field]] and names[av[field]].n) or names[av[field]] or av[field]) .. "  " .. i .. "/" .. #list
		end)
	end
	-- 色の丸の列
	local function colorRow(y: number, title: string, cols: { string }, field: string)
		UI.text({ Text = title, TextSize = 16, TextColor3 = Color3.fromRGB(180, 200, 240), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(90, 34), Position = UDim2.fromOffset(16, y), ZIndex = 6, Parent = panel })
		local rings = {}
		for i, hx in cols do
			local b = UI.button({ Text = "", Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(106 + (i - 1) * 32, y + 3), BackgroundColor3 = Color3.fromHex(hx), ZIndex = 6, Parent = panel }, function()
				av[field] = i - 1
				refresh()
			end)
			b.ZIndex = 6
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(1, 0)
			c.Parent = b
			local st = Instance.new("UIStroke")
			st.Thickness = 3
			st.Parent = b
			rings[i] = st
		end
		table.insert(labels, function()
			for i, st in rings do
				st.Color = if av[field] == i - 1 then Color3.fromRGB(255, 220, 80) else Color3.fromRGB(30, 30, 50)
				st.Thickness = if av[field] == i - 1 then 4 else 2
			end
		end)
	end
	stepRow(20, "髪型", HAIRS, G.HAIRS, "hair")
	stepRow(76, "顔", FACES, G.FACES, "face")
	colorRow(140, "髪の色", G.HAIRC, "hc")
	colorRow(196, "瞳の色", G.EYEC, "eye")
	colorRow(252, "肌の色", G.SKINS, "skin")
	UI.text({ Text = "服は街の服屋、髪型・顔はあとから美容院・整形外科でも変えられるよ", TextSize = 13, TextColor3 = Color3.fromRGB(170, 180, 210), Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 320), ZIndex = 6, Parent = panel })
	redraw = function()
		for _, f in labels do
			f()
		end
	end
	refresh()
	local done = false
	local rnd = UI.button({ Text = "おまかせ", TextSize = 18, Size = UDim2.fromOffset(160, 50), AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromOffset(680, 510), BackgroundColor3 = Color3.fromRGB(150, 90, 210), ZIndex = 6, Parent = stg }, function()
		av.hair = HAIRS[math.random(1, #HAIRS)]
		av.face = FACES[math.random(1, #FACES)]
		av.hc = math.random(0, #G.HAIRC - 1)
		av.eye = math.random(0, #G.EYEC - 1)
		av.skin = math.random(0, #G.SKINS - 1)
		refresh()
	end)
	rnd.ZIndex = 6
	local ok = UI.button({ Text = "これで決定！", TextSize = 20, Size = UDim2.fromOffset(220, 50), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(700, 510), BackgroundColor3 = UI.C.green, ZIndex = 6, Parent = stg }, function()
		done = true
	end)
	ok.ZIndex = 6
	while not done do
		task.wait()
	end
	gui:Destroy()
	return { skin = av.skin, hair = av.hair, hc = av.hc, face = av.face, eye = av.eye }
end

-- はじめの流れ：プロローグ（まだ見ていない人）→ 今のキャラで進めるか → キャラ作成。act はサーバーへの送り口
function P.opening(prof, act)
	if not prof.pro then
		P.play(prof)
		prof.pro = true
		act("tut", "proSeen")
	end
	if not prof.made then
		local cfg = nil
		if not P.ask(prof) then
			cfg = P.make(prof)
		end
		local res = act("tut", "make", cfg)
		if res and res.ok and cfg then
			for k, v in cfg do
				prof.av[k] = v
			end
		end
		prof.made = true
	end
end

return P
