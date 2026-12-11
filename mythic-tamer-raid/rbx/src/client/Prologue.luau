-- プロローグ：はじめての人が最初に見る、約60秒の「伝説のテイマー」の最終決戦（見るだけ＋奥義ボタンを1回タップ）
-- 最強の仲間3体と始原の魔導書で黒い霧の主を追いつめる → 最後の呪いで魔導書がひび割れ、仲間は光になり、記憶が10のかけらになって散る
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

-- 見た目のキー（服屋と同じならび）：自分の顔・髪・服のまま、英雄のマントと魔導書
local function heroKey(p): string
	local av = (p and p.av) or {}
	return table.concat({ av.skin or 0, av.hair or "h1", av.hc or 0, av.face or "f1", av.eye or 0, av.outfit or "apprentice", av.ot or 0, av.hat or "none", "hero", "sage" }, ",")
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

	-- 5) 最後の呪い：魔導書がひび割れ、仲間は光になり、記憶が10のかけらになって散る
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
		-- 記憶のかけらが10こ、飛び散る
		S("s_shower", 1.6)
		local shardKey = if has("Prologue/shard") then "Prologue/shard" else "Fx/gsky_star1"
		for i = 1, 10 do
			local s = Sprite.new(shardKey)
			s.AnchorPoint = Vector2.new(0.5, 0.5)
			s.Size = UDim2.fromOffset(36, 36)
			s.Position = UDim2.fromOffset(200, 360)
			s.ZIndex = 12
			s.Parent = scene
			local a = (i / 10) * math.pi * 2 + math.random() * 0.4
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

return P
