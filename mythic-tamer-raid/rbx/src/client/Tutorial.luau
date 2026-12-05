-- はじめての人のチュートリアル（精霊ルミナが案内）。
-- ゲームの1周（出撃→たまご→孵す→編成→強化→デイリー）を、本物のボタンを押しながら1回まわす。
-- 押してほしいボタンのまわりだけ明るく残して👆で指し、ルミナの吹き出しで1〜2行の説明。
-- 暗いところは押せる（Active にしない）ので、迷っても先へ進めなくなることはない。
-- 進み（profile.tut）はサーバーに覚えてもらい、入り直したら近いところから続ける。99＝おわり
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UI)
local Sprite = require(script.Parent.Sprite)

local T = {}
T.active = false

-- まとめ（ルーチン）。最後のカードと「遊び方」で使う
T.ROUTINE = {
	{ "flag", "出撃して放置", "戦いは自動。コイン・たまご・経験値が手に入る" },
	{ "Misc/egg_gold", "たまごを孵化器へ", "温めると仲間が生まれる（ダイヤですぐ孵すこともできる）" },
	{ "paw", "編成・強化", "強い子をチームに入れて、もっと奥へ。10WAVEごとのボスを倒そう" },
	{ "gift", "毎日：デイリークエスト", "毎日かわるおつかいでダイヤ。メインクエストもすすめよう" },
	{ "ticket_shinryu", "ダイヤでイベントガチャ", "ダイヤがたまったら、期間限定のモンスターをねらおう" },
}
T.REWARD = "ダイヤ300 ＋ 神竜祭チケット1枚"

local env -- init から：{ root, scale, prof, scene, panel, wave, hatchBusy, act, target, toast, confirm }
local layer: Frame? = nil
local dims = {}
local ring: Frame? = nil
local finger: TextLabel? = nil
local bubble: Frame? = nil
local bubbleText: TextLabel? = nil
local nextBtn: TextButton? = nil
local tapped = false

local function luminaFace(parent: Instance, size: number, key: string?)
	local k = "Icon/" .. (key or "lumina")
	local ok, _, w = pcall(Sprite.content, k)
	if ok and w and w > 0 then
		local s = Sprite.new(k)
		s.Size = UDim2.fromOffset(size, size)
		s.Parent = parent
		return s
	end
	-- 絵がまだないとき：光の玉
	local c = UI.frame({ BackgroundColor3 = Color3.fromRGB(190, 255, 170), Size = UDim2.fromOffset(size * 0.8, size * 0.8), Position = UDim2.fromOffset(size * 0.1, size * 0.1), Parent = parent })
	UI.corner(c, 999)
	UI.stroke(c, Color3.fromRGB(255, 255, 255), 2, 0.2)
	UI.text({ Text = "✦", TextSize = math.floor(size * 0.45), TextColor3 = Color3.fromRGB(60, 140, 60), Size = UDim2.fromScale(1, 1), Parent = c })
	return c
end

local function build()
	layer = UI.frame({ Name = "Tutorial", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 60, Parent = env.root })
	for i = 1, 4 do
		dims[i] = UI.frame({ BackgroundColor3 = Color3.fromRGB(6, 6, 16), BackgroundTransparency = 0.45, Visible = false, Parent = layer })
	end
	ring = UI.frame({ BackgroundTransparency = 1, Visible = false, Parent = layer })
	UI.corner(ring :: Frame, 10)
	UI.stroke(ring :: Frame, Color3.fromRGB(255, 226, 90), 3, 0)
	finger = UI.text({ Text = "👆", TextSize = 34, Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0), Visible = false, Parent = layer })
	local b = UI.frame({ BackgroundColor3 = Color3.fromRGB(16, 22, 48), BackgroundTransparency = 0.05, AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(470, 84), Visible = false, Parent = layer })
	bubble = b
	UI.corner(b, 12)
	UI.stroke(b, Color3.fromRGB(150, 230, 130), 2.5, 0)
	local face = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(8, 10), Parent = b })
	luminaFace(face, 64)
	UI.text({ Text = "ルミナ", TextSize = 12, TextColor3 = Color3.fromRGB(150, 230, 130), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(100, 14), Position = UDim2.fromOffset(80, 6), Parent = b })
	bubbleText = UI.text({ Text = "", TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -170, 1, -26), Position = UDim2.fromOffset(80, 22), Parent = b })
	nextBtn = UI.button({ Text = "つぎへ", TextSize = 14, Size = UDim2.fromOffset(76, 32), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -8), BackgroundColor3 = UI.C.green, Visible = false, Parent = b }, function()
		tapped = true
	end)
	UI.button({ Text = "スキップ", TextSize = 11, Size = UDim2.fromOffset(64, 22), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), BackgroundColor3 = Color3.fromRGB(70, 76, 100), Parent = b }, function()
		env.confirm("チュートリアルをスキップしますか？", "最後まで進めると " .. T.REWARD .. " がもらえます。スキップするともらえません。", "スキップ", function()
			local res = env.act("tut", "skip")
			if res and res.err then
				env.toast(res.err)
				return
			end
			T.stop()
		end, { kind = "red" })
	end)
end

-- 押してほしいボタンのまわりに穴をあける（tg が nil なら暗くしない）
local function hole(tg: GuiObject?)
	if not (layer and ring and finger) then
		return
	end
	if not (tg and tg.Parent and tg.AbsoluteSize.X > 0) then
		for _, d in dims do
			d.Visible = false
		end
		ring.Visible = false
		finger.Visible = false
		return
	end
	local k = env.scale()
	local o = layer.AbsolutePosition
	local p = (tg.AbsolutePosition - o) / k
	local s = tg.AbsoluteSize / k
	local pad = 6
	local x0, y0, x1, y1 = p.X - pad, p.Y - pad, p.X + s.X + pad, p.Y + s.Y + pad
	local L = layer.AbsoluteSize / k
	local big = 4000
	local rects = {
		{ -big, -big, L.X + 2 * big, y0 + big }, -- 上
		{ -big, y1, L.X + 2 * big, big }, -- 下
		{ -big, y0, x0 + big, y1 - y0 }, -- 左
		{ x1, y0, L.X - x1 + big, y1 - y0 }, -- 右
	}
	for i, r in rects do
		local d = dims[i]
		d.Position = UDim2.fromOffset(r[1], r[2])
		d.Size = UDim2.fromOffset(math.max(0, r[3]), math.max(0, r[4]))
		d.Visible = true
	end
	ring.Position = UDim2.fromOffset(x0, y0)
	ring.Size = UDim2.fromOffset(x1 - x0, y1 - y0)
	ring.Visible = true
	-- 👆：ボタンが画面の下の方なら上から、上の方なら下から指す
	local below = y1 < L.Y * 0.5
	local bob = math.sin(os.clock() * 6) * 6
	finger.Rotation = if below then 0 else 180
	finger.Position = UDim2.fromOffset((x0 + x1) / 2, if below then y1 + 2 + bob else y0 - 42 - bob)
	finger.Visible = true
end

local function say(text: string?, where: string?, tap: boolean?)
	if not (bubble and bubbleText and nextBtn and layer) then
		return
	end
	if not text then
		bubble.Visible = false
		return
	end
	bubbleText.Text = text
	nextBtn.Visible = tap == true
	local L = layer.AbsoluteSize / env.scale()
	local w = math.min(470, L.X - 20)
	bubble.Size = UDim2.fromOffset(w, 84)
	if where == "top" or where == "btop" then
		-- top＝窓の上の帯あたり／btop＝戦いの WAVE の板の下
		bubble.AnchorPoint = Vector2.new(0.5, 0)
		bubble.Position = UDim2.new(0.5, 0, 0, if where == "btop" then 72 else 4)
	elseif where == "bbot" then
		-- 戦い：下のまん中（左の自分の札と右のアイテムのあいだ）に小さめに
		bubble.Size = UDim2.fromOffset(math.min(400, w), 84)
		bubble.AnchorPoint = Vector2.new(0.5, 1)
		bubble.Position = UDim2.new(0.5, 20, 1, -8)
	elseif where == "center" then
		bubble.AnchorPoint = Vector2.new(0.5, 0.5)
		bubble.Position = UDim2.fromScale(0.5, 0.5)
	elseif where == "left" then
		bubble.AnchorPoint = Vector2.new(0, 1)
		bubble.Position = UDim2.new(0, 10, 1, -10)
	else
		bubble.AnchorPoint = Vector2.new(0.5, 1)
		bubble.Position = UDim2.new(0.5, 0, 1, -84)
	end
	if not bubble.Visible then
		bubble.Visible = true
		UI.pop(bubble)
	end
end

-- 最後のまとめカード（遊び方でも使う）。onOk があれば報酬ボタンを出す
function T.card(parent: Instance, onOk: (() -> ())?)
	local shade = UI.frame({ BackgroundColor3 = Color3.fromRGB(6, 6, 16), BackgroundTransparency = 0.35, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 800, 1, 800), Active = true, ZIndex = 70, Parent = parent })
	local box = UI.frame({ BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 360), Parent = shade })
	UI.grad(box, UI.C.win, UI.C.win2)
	UI.corner(box, 10)
	UI.stroke(box, Color3.fromRGB(150, 230, 130), 3, 0)
	local face = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(12, 8), Parent = box })
	luminaFace(face, 56, "lumina_face")
	UI.text({ Text = "毎日のすすめかた", TextSize = 22, TextColor3 = UI.C.gold, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(300, 28), Position = UDim2.fromOffset(76, 12), Parent = box })
	UI.text({ Text = "この5つをくり返して、黒い霧をはらっていこう！", TextSize = 12, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(400, 16), Position = UDim2.fromOffset(76, 42), Parent = box })
	for i, r in T.ROUTINE do
		local y = 72 + (i - 1) * 46
		local row = UI.frame({ BackgroundColor3 = UI.C.card, BackgroundTransparency = 0.2, Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, y), Parent = box })
		UI.corner(row, 8)
		UI.text({ Text = tostring(i), TextSize = 18, TextColor3 = UI.C.gold, Size = UDim2.fromOffset(24, 42), Position = UDim2.fromOffset(4, 0), Parent = row })
		local ic = Sprite.new(if string.find(r[1], "/") then r[1] else "Icon/" .. r[1])
		ic.Size = UDim2.fromOffset(30, 30)
		ic.Position = UDim2.fromOffset(28, 6)
		ic.Parent = row
		UI.text({ Text = r[2], TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(200, 18), Position = UDim2.fromOffset(66, 3), Parent = row })
		UI.text({ Text = r[3], TextSize = 11, TextColor3 = UI.C.sub, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -72, 0, 16), Position = UDim2.fromOffset(66, 22), Parent = row })
	end
	local ok = UI.button({ Text = if onOk then "報酬を受け取る（" .. T.REWARD .. "）" else "とじる", TextSize = 14, Size = UDim2.fromOffset(if onOk then 360 else 140, 38), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), BackgroundColor3 = if onOk then Color3.fromRGB(230, 170, 40) else UI.C.green, Parent = box }, function()
		shade:Destroy()
		if onOk then
			onOk()
		end
	end)
	ok.ZIndex = 2
	-- 小さい画面では縮める
	local sc = Instance.new("UIScale")
	sc.Scale = math.min(1, (parent :: any).AbsoluteSize.Y / env.scale() / 380)
	sc.Parent = box
	return shade
end

-- ステップ。say＝吹き出し、tg＝指すボタン、at＝吹き出しの場所、done＝進む条件、back＝ひとつ前へもどる条件
local h0 = 0
local calm: number? = nil
local STEPS = {
	{ say = "目が覚めた？ わたしは草原の精霊ルミナ。\n世界に広がる「黒い霧」を、いっしょにはらってほしいの！", tap = true, at = "center" },
	{ say = "まずは仲間のモンスターといっしょに、ダンジョンへ出かけてみよう！", tap = true, at = "center" },
	{ say = "右下の「出撃」を押してね！", tg = "gate", at = "left", done = function()
		return env.panel() == "gate" or env.scene() == "battle"
	end },
	{ say = "「始まりの緑風草原」をえらんで「ルームを作成」→「出撃」！\nひとりでも大丈夫だよ", at = "top", done = function()
		return env.scene() == "battle"
	end, back = function()
		return env.scene() == "town" and env.panel() == nil
	end },
	{ say = "戦いは自動！ 仲間は奥義も自分で出すよ。\n左下の「魔導書」が100%になったらタップして秘術！ WAVE 3 をめざそう", at = "bbot", battle = true, done = function()
		return env.wave() >= 3 or env.scene() == "town"
	end },
	{ say = "いい調子！ 右上の「街へ戻る」で街に帰ろう。\nここまでのコイン・経験値はちゃんともらえるよ", at = "bbot", battle = true, done = function()
		return env.scene() == "town"
	end },
	{ done = function()
		-- リザルトの窓が出て、閉じられるまで待つ（出るまで少し間があるので、2.5秒ずっと何も出ていなければ進む）
		if env.scene() == "town" and env.panel() == nil then
			calm = calm or os.clock()
			return os.clock() - calm > 2.5
		end
		calm = nil
		return false
	end },
	{ say = "おみやげに「銀のたまご」を見つけたよ！\n「たまご」を開いてみよう", tg = "eggs", at = "bottom", enter = function()
		task.wait(0.4) -- 進みの保存とぶつからないように
		local res = env.act("tut", "egg")
		if res and res.err then
			task.wait(0.6)
			env.act("tut", "egg")
		end
	end, done = function()
		return env.panel() == "eggs"
	end },
	{ say = "銀のたまごの「温める」を押して、孵化器に入れよう！\nそのあと今回だけ「無料で孵す」ですぐ生まれるよ", at = "top", enter = function()
		local p = env.prof()
		h0 = (p and p.st and p.st.hatch) or 0
	end, done = function()
		local p = env.prof()
		return p ~= nil and (((p.st and p.st.hatch) or 0) > h0 or env.hatchBusy())
	end, back = function()
		return env.panel() ~= "eggs" and not env.hatchBusy()
	end },
	{ done = function()
		return not env.hatchBusy() and env.panel() == nil
	end },
	{ say = "新しい仲間が生まれたね！\n「編成」でチームに入れてあげよう", tg = "status", at = "left", done = function()
		return env.panel() == "status"
	end },
	{ say = "「おすすめ編成」を押すと、強い子が自動でチームに入るよ。\nできたら右上の×で閉じよう", at = "bottom", done = function()
		return env.panel() ~= "status"
	end },
	{ say = "「強化」ではコインを使って、テイマーをもっと強くできるよ", tg = "upgrade", at = "left", done = function()
		return env.panel() == "upgrade"
	end },
	{ say = "攻撃力や、放置でもらえるコインを強化できるよ。\nコインがたまったらここに来てね！（×で閉じる）", at = "bottom", done = function()
		return env.panel() ~= "upgrade"
	end },
	{ say = "左上の札はデイリークエスト。毎日かわるおつかいで、ダイヤがもらえるよ！\n押してみて", tg = "daily", at = "bottom", done = function()
		return env.panel() == "event"
	end },
	{ say = "メインクエストは、わたしとの冒険のお話。\n終わったら「受け取る」で報酬をもらおう！（×で閉じる）", at = "bottom", done = function()
		return env.panel() ~= "event"
	end },
	{ card = true },
}

local loopCon: RBXScriptConnection? = nil
function T.stop()
	T.active = false
	if loopCon then
		loopCon:Disconnect()
		loopCon = nil
	end
	if layer then
		layer:Destroy()
		layer = nil
	end
	dims = {}
end

function T.init(e)
	env = e
end

function T.start()
	if T.active or not env then
		return
	end
	local p = env.prof()
	if not p or p.tut == 99 then
		return
	end
	T.active = true
	build()
	-- 入り直し：保存した場所から。戦いの途中やたまごの途中だったら、その手前から
	local i = math.clamp((p.tut or 0) + 1, 1, #STEPS)
	if i >= 4 and i <= 7 then
		i = 3
	elseif i == 9 or i == 10 then
		i = 8
	end
	local entered = 0
	local cardShown = false
	loopCon = RunService.Heartbeat:Connect(function()
		if not T.active then
			return
		end
		local st = STEPS[i]
		if not st then
			T.stop()
			return
		end
		if entered ~= i then
			entered = i
			tapped = false
			if st.tg and env.scene() == "town" then -- 区切りのステップだけ覚えてもらう
				task.spawn(env.act, "tut", "step", i - 1)
			end
			if st.enter then
				task.spawn(st.enter)
			end
		end
		if st.card then
			hole(nil)
			say(nil)
			if not cardShown then
				cardShown = true
				T.card(layer :: Frame, function()
					local res = env.act("tut", "done")
					if res and res.ok then
						env.toast("チュートリアルクリア！ " .. (res.msg or T.REWARD) .. " を受け取りました")
					end
					T.stop()
				end)
			end
			return
		end
		-- ほかの窓（確認・孵化の演出）が出ているあいだは、指と吹き出しを引っこめる
		local busy = env.hatchBusy() or env.confirmOpen()
		local tg = if st.tg and not busy and env.panel() == nil then env.target(st.tg) else nil
		hole(tg)
		say(if busy then nil else st.say, st.at, st.tap)
		if st.tap then
			if tapped then
				i += 1
			end
		elseif st.back and st.back() then
			i -= 1
		elseif st.done and st.done() then
			i += 1
		end
	end)
end

local _ = Players
return T
