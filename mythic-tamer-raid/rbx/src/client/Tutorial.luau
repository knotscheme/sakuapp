-- はじめての人のチュートリアル（精霊ルミナが案内）。
-- ゲームの1周（ストーリー1-1→たまご→孵す→編成→強化→デイリー）を、本物のボタンを押しながら1回まわす。
-- 画面は暗くしない。押してほしいボタンのとなりに、ルミナの小さなふきだし（1〜2行）と👆、ボタンのまわりに光るわく。
-- ふきだしはボタンのある画面（ScreenGui）にそのまま置くので、窓の中のボタンでも戦いのボタンでも指せる。
-- ほかの窓（おかえり・確認・孵化の演出）が出ているあいだは、ふきだしを引っこめて邪魔しない。
-- 進み（profile.tut）はサーバーに覚えてもらい、入り直したら近いところから続ける。99＝おわり
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UI)
local Sprite = require(script.Parent.Sprite)

local T = {}
T.active = false

-- まとめ（ルーチン）。最後のカードと「遊び方」で使う
T.ROUTINE = {
	{ "Misc/storygate", "ストーリーを進める", "街の下の「ストーリーの門」から。★3（だれも倒れず・時間内）をめざそう" },
	{ "flag", "ダンジョンで放置かせぎ", "「出撃」のダンジョンは終わりなし。コイン・たまご・経験値がたまる" },
	{ "Misc/egg_gold", "たまご → 編成・強化", "孵化器で仲間を生んで、強い子をチームへ。コインで強化" },
	{ "Misc/raidgate", "レイドに挑戦", "街の右の「レイドの門」。1日の回数でボス戦、メダルで交換" },
	{ "gift", "デイリークエスト・ガチャ", "毎日のおつかいでダイヤ。たまったらイベントガチャ" },
}
T.REWARD = "ダイヤ300 ＋ 神竜祭チケット1枚"

-- env（init から）：root, scale, prof, scene, panel, wave, hatchBusy, confirmOpen, act, find, toast, confirm
local env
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
	UI.text({ Text = "★", TextSize = math.floor(size * 0.45), TextColor3 = Color3.fromRGB(60, 140, 60), Size = UDim2.fromScale(1, 1), Parent = c })
	return c
end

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
		ic.ScaleType = Enum.ScaleType.Fit -- 門の絵は横長なので、つぶさない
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

-- ふきだし（ボタンのとなり）。tip・ring・finger はボタンと同じ ScreenGui の直下に置く（座標をそろえるため）
local tip: Frame? = nil
local tipText: TextLabel? = nil
local ring: Frame? = nil
local finger: ImageLabel? = nil
local intro: Frame? = nil

local function askSkip()
	env.confirm("チュートリアルをスキップしますか？", "最後まで進めると " .. T.REWARD .. " がもらえます。スキップするともらえません。", "スキップ", function()
		local res = env.act("tut", "skip")
		task.spawn(env.act, "funnel", 10)
		if res and res.err then
			env.toast(res.err)
			return
		end
		T.stop()
	end, { kind = "red" })
end

local function buildTip()
	local t = UI.frame({ Name = "TutTip", BackgroundColor3 = Color3.fromRGB(16, 22, 48), Size = UDim2.fromOffset(260, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 100, Visible = false })
	tip = t
	UI.corner(t, 10)
	UI.stroke(t, Color3.fromRGB(150, 230, 130), 2.5, 0)
	UI.pad(t, 6, 6, 8, 6)
	local sc = Instance.new("UIScale")
	sc.Parent = t
	local face = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(34, 34), ZIndex = 101, Parent = t })
	luminaFace(face, 34)
	tipText = UI.text({ Text = "", TextSize = 13, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, -56, 0, 34), Position = UDim2.fromOffset(40, 0), ZIndex = 101, Parent = t })
	-- 右上の小さな×：スキップ
	local x = UI.button({ Text = "×", TextSize = 13, Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, -4), BackgroundColor3 = Color3.fromRGB(70, 76, 100), ZIndex = 102, Parent = t }, askSkip)
	UI.corner(x, 9)
	local r = UI.frame({ Name = "TutRing", BackgroundTransparency = 1, ZIndex = 99, Visible = false })
	ring = r
	UI.corner(r, 10)
	UI.stroke(r, Color3.fromRGB(255, 226, 90), 3, 0)
	local fg = Sprite.new("Icon/hand")
	fg.Name = "TutFinger"
	fg.Size = UDim2.fromOffset(36, 36)
	fg.AnchorPoint = Vector2.new(0.5, 0.5)
	fg.ZIndex = 101
	fg.Visible = false
	finger = fg
end

local function hideTip()
	for _, g in { tip, ring, finger } do
		if g then
			g.Visible = false
		end
	end
end

-- tg のとなりにふきだしを出す
local function showTip(tg: GuiObject, text: string)
	if not (tip and ring and finger and tipText) then
		return
	end
	local gui = tg:FindFirstAncestorOfClass("ScreenGui")
	if not gui then
		hideTip()
		return
	end
	for _, g in { tip, ring, finger } do
		if g.Parent ~= gui then
			g.Parent = gui
		end
		g.Visible = true
	end
	local k = env.scale()
	tip:FindFirstChildOfClass("UIScale").Scale = k
	finger.Size = UDim2.fromOffset(36 * k, 36 * k)
	tipText.Text = text
	local p, s = tg.AbsolutePosition, tg.AbsoluteSize
	local G = gui.AbsoluteSize
	local pad = 4 * k
	ring.Position = UDim2.fromOffset(p.X - pad, p.Y - pad)
	ring.Size = UDim2.fromOffset(s.X + pad * 2, s.Y + pad * 2)
	local st = ring:FindFirstChildOfClass("UIStroke")
	if st then
		st.Transparency = 0.15 + 0.35 * (0.5 + 0.5 * math.sin(os.clock() * 6))
	end
	local cx = p.X + s.X / 2
	local bob = math.sin(os.clock() * 6) * 5 * k
	local hw = 130 * k
	local tx = math.clamp(cx, hw + 6, G.X - hw - 6)
	if p.Y + s.Y / 2 > G.Y * 0.5 then
		-- ボタンが下の方：上にふきだし、👇
		finger.Rotation = 180
		finger.Position = UDim2.fromOffset(cx, p.Y - 18 * k - bob)
		tip.AnchorPoint = Vector2.new(0.5, 1)
		tip.Position = UDim2.fromOffset(tx, p.Y - 36 * k)
	else
		finger.Rotation = 0
		finger.Position = UDim2.fromOffset(cx, p.Y + s.Y + 18 * k + bob)
		tip.AnchorPoint = Vector2.new(0.5, 0)
		tip.Position = UDim2.fromOffset(tx, p.Y + s.Y + 36 * k)
	end
end

-- はじめのあいさつ（まん中の小さなカード。押すまで待つ）。noSkip＝スキップのボタンを出さない（あとからの案内）
local function showIntro(lines: string, onNext: () -> (), noSkip: boolean?)
	local box = UI.frame({ BackgroundColor3 = Color3.fromRGB(16, 22, 48), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 150), ZIndex = 70, Parent = env.root })
	intro = box
	UI.corner(box, 12)
	UI.stroke(box, Color3.fromRGB(150, 230, 130), 3, 0)
	local face = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(10, 14), Parent = box })
	luminaFace(face, 84)
	UI.text({ Text = "ルミナ", TextSize = 13, TextColor3 = Color3.fromRGB(150, 230, 130), TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(100, 16), Position = UDim2.fromOffset(104, 10), Parent = box })
	UI.text({ Text = lines, TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.new(1, -116, 0, 70), Position = UDim2.fromOffset(104, 30), Parent = box })
	UI.btn(box, { text = "つぎへ", kind = "green", ts = 14, size = UDim2.fromOffset(100, 32), anchor = Vector2.new(1, 1), pos = UDim2.new(1, -10, 1, -10) }, function()
		box:Destroy()
		if intro == box then
			intro = nil
		end
		onNext()
	end)
	if not noSkip then
		UI.btn(box, { text = "スキップ", kind = "gray", ts = 11, size = UDim2.fromOffset(74, 26), anchor = Vector2.new(0, 1), pos = UDim2.new(0, 10, 1, -12) }, askSkip)
	end
	UI.pop(box)
end

-- ステップ
--  intro＝まん中のカード／tg＝指すボタン（名前。"hud:出撃" は街のボタン。表なら上から順に、見つかったもの）
--  say＝ふきだし（関数なら tg を受けて文を返す）／inPanel＝この窓が開いているときだけ出す（nil＝窓なし）
--  battle＝戦いの画面で出す／done＝進む／back＝ひとつ前へ
local h0 = 0
local calm: number? = nil
local STEPS = {
	{ intro = "……ねえ、起きて。わたしは草原の精霊ルミナ。\n草原でたおれていたあなたを、このスライムがずっと守っていたの。\n……何も覚えていない？ 飛び散った「記憶のかけら」を、いっしょにさがそう！" },
	{ tg = "tut_sq", say = "ここを押すとストーリーへ！（街の下の「ストーリーの門」からも行けるよ）", done = function()
		return env.panel() == "story" or env.panel() == "room" or env.talking() or env.scene() == "battle"
	end },
	{ tg = "btn:ルームを作成（1人まで）", inPanel = "story", say = "「1-1 旅立ちの朝」をえらんで「ルームを作成」！ ひとりで行こう", done = function()
		return env.panel() == "room" or env.talking() or env.scene() == "battle"
	end, back = function()
		return env.scene() == "town" and env.panel() == nil and not env.talking()
	end },
	{ done = function()
		-- 出発前の会話（タップで進む・スキップもできる）が終わるのを待つ
		return env.panel() == "room" or env.scene() == "battle"
	end, back = function()
		return env.scene() == "town" and env.panel() == nil and not env.talking()
	end },
	{ tg = { "btn:出撃！", "btn:準備する" }, inPanel = "room", say = function(b)
		return if b.Name == "btn:準備する" then "「準備する」を押して…" else "「出撃！」でスタート！"
	end, done = function()
		return env.scene() == "battle"
	end, back = function()
		return env.scene() == "town" and env.panel() == nil and not env.talking()
	end },
	{ tg = "tut_spell", battle = true, say = "戦いは自動！ 画面を押すとその場所へ動けるよ。ここが100%になったらタップで秘術！", done = function()
		return env.pick() ~= nil or env.scene() == "town"
	end },
	{ tg = { "tut_card2", "tut_card1" }, battle = true, say = "画面クリア！ バフのカードを1枚えらぼう。えらぶと次の画面へ進むよ", done = function()
		local pk = env.pick()
		return (pk ~= nil and pk.c ~= nil) or env.scene() == "town"
	end },
	{ tg = "tut_spell", battle = true, say = "敵をぜんぶたおすと次の画面へ！ この先のステージでは、ボスの前に警告が出るよ", done = function()
		return env.scene() == "town"
	end },
	{ done = function()
		-- リザルトの窓が出て、閉じられるまで待つ（出るまで少し間があるので、2.5秒ずっと何も出ていなければ進む）
		if env.scene() == "town" and env.panel() == nil and not env.talking() then
			calm = calm or os.clock()
			return os.clock() - calm > 2.5
		end
		calm = nil
		return false
	end },
	{ tg = "hud:たまご", save = true, say = "はじめてのクリアのお祝いに「銀のたまご」！「たまご」を開こう", enter = function()
		task.wait(0.4) -- 進みの保存とぶつからないように
		local res = env.act("tut", "egg")
		if res and res.err then
			task.wait(0.6)
			env.act("tut", "egg")
		end
	end, done = function()
		return env.panel() == "eggs"
	end },
	{ tg = "tut_warm", inPanel = "eggs", say = function(b)
		return if string.find(b.Text, "無料") then "「無料で孵す」ですぐ生まれるよ！（今回だけ）" else "「温める」で孵化器に入れよう！"
	end, enter = function()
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
	{ tg = "hud:編成", save = true, say = "新しい仲間が生まれたね！「編成」でチームに入れよう", done = function()
		return env.panel() == "status"
	end },
	{ tg = "btn:おすすめ編成", inPanel = "status", say = "「おすすめ編成」で、強い子が自動でチームに入るよ", done = function()
		return T.flag.reco == true or env.panel() ~= "status"
	end },
	{ tg = "tut_close", inPanel = "status", say = "できたね！ ×で閉じよう", done = function()
		return env.panel() ~= "status"
	end },
	{ tg = "hud:強化", save = true, say = "「強化」ではコインでもっと強くなれるよ", done = function()
		return env.panel() == "upgrade"
	end },
	{ tg = "tut_close", inPanel = "upgrade", say = "攻撃力や、放置でもらえるコインを強化できるよ。見たら×で閉じよう", done = function()
		return env.panel() ~= "upgrade"
	end },
	{ tg = "hud:daily", save = true, say = "デイリークエストは毎日かわるおつかい。クリアでダイヤ！ 押してみて", done = function()
		return env.panel() == "event"
	end },
	{ tg = "tut_close", inPanel = "event", say = "サブクエストは冒険のお話。終わったら「受け取る」で報酬！ 見たら×で閉じよう", done = function()
		return env.panel() ~= "event"
	end },
	{ card = true },
}
T.flag = {}

local loopCon: RBXScriptConnection? = nil
function T.stop()
	T.active = false
	if loopCon then
		loopCon:Disconnect()
		loopCon = nil
	end
	for _, g in { tip, ring, finger, intro } do
		if g then
			g:Destroy()
		end
	end
	tip, ring, finger, intro = nil, nil, nil, nil
end

-- あとからの案内（チュートリアルのあと、遊べるようになった時に一度だけ。見たかどうかは profile.hints にサーバーが覚える）
local Story = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Story)
local Eggs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Eggs)
local function stars(p, key: string): number
	local s = Story.fix({ story = p.story })
	return (s.st and s.st[key]) or 0
end
T.HINTS = {
	{ "autoS", function(p)
		return stars(p, "1-2") > 0
	end, "バトル中は、右下の「AUTO」ボタンで自動で戦えるよ！\n敵に近づく・カードえらび・魔導書・エサも自動。押すと出る設定で、やることをえらべるよ。\nストーリーは「クリア後」を「次へ進む」にすると、放っておいてもどんどん進むよ。" },
	{ "dun", function(p)
		return stars(p, "1-3") > 0
	end, "「出撃」のダンジョンは、終わりのない戦い！\n放っておいても戦い続けるから、コイン・たまご・経験値をためるのにぴったりだよ。\n10WAVEごとにボスも出るよ！" },
	{ "raid", function(p)
		return stars(p, "1-7") > 0
	end, "第1章クリアおめでとう！ 街の右の「レイドの門」が開いたよ。\n1日に挑める回数が決まった、強いボスとの戦い。\nもらえるメダルは、門のそばのギルの店で交換できるよ！" },
	{ "auto", function(p)
		return type(p.auto) == "table" and p.auto.on == true
	end, "オートの設定で「ストーリーのクリア後」を「次へ進む」にすると、\nクリアしたら自動で次のステージへ進むよ。\n仲間といるときは、ホストの行き先にみんなで合わせて進むよ（リザルトで自分だけ変えることもできるよ）" },
	{ "coop", function(_p)
		return env.coop()
	end, "だれかといっしょに戦うと「協力フィーバー」で攻撃力アップ！\n「みんなで挑む（自動マッチ）」で、同じステージの人と組めるよ。" },
	{ "box", function(p)
		return (p.up and #(p.mons or {}) >= (p.up.box or 30)) or #(p.eggs or {}) >= Eggs.cap(p)
	end, "モンスターかたまごが、いっぱいになったよ！\n「強化」のモンスターBOX・たまごBOXで、持てる数をふやせるよ。\nいらない子やたまごは、売ってコインにもできるよ。" },
}
local hintBusy = false
local hintT = 0
local hintBox: Frame? = nil
local townT = 0 -- 街にもどった時刻（もどってすぐ＝オートの次の出撃待ちのときは出さない）
local lastSc = ""
local function hintStep()
	if not env then
		return
	end
	local sc = env.scene()
	if sc ~= lastSc then
		lastSc = sc
		if sc == "town" then
			townT = os.clock()
		end
	end
	-- 出ているヒントは、街から出たら（バトルが始まったら）しまう。「つぎへ」を押すまでは見たことにしないので、あとでまた出る
	if hintBusy and hintBox and (sc ~= "town" or env.panel() ~= nil or env.talking()) then
		hintBox:Destroy()
		if intro == hintBox then
			intro = nil
		end
		hintBox = nil
		hintBusy = false
		hintT = os.clock() + 3
		return
	end
	if hintBusy or T.active or os.clock() - hintT < 1 then
		return
	end
	hintT = os.clock()
	local p = env.prof()
	if not p or p.tut ~= 99 or sc ~= "town" or os.clock() - townT < 5 or env.panel() ~= nil or env.talking() or env.confirmOpen() or env.hatchBusy() then
		return
	end
	local seen = p.hints or {}
	for _, h in T.HINTS do
		if not seen[h[1]] and h[2](p) then
			hintBusy = true
			showIntro(h[3], function()
				-- 「つぎへ」で見たことにする（サーバーにも記録）
				seen[h[1]] = true
				p.hints = seen
				task.spawn(env.act, "tut", "hint", h[1])
				intro = nil
				hintBox = nil
				hintBusy = false
				hintT = os.clock() + 2 -- 続けて出すときは少しあける
			end, true)
			hintBox = intro
			return
		end
	end
end

-- 前から遊んでいる人のはじめの流れ（プロローグ・キャラ作成）と、記憶のかけらの回想（章ボスでもどったら街で）
local memBusy = false
function T.memWatch()
	if memBusy or not env then
		return
	end
	memBusy = true
	task.spawn(function()
		for _ = 1, 1200 do
			if env.scene() == "town" and env.panel() == nil and not env.talking() and not env.confirmOpen() and not env.hatchBusy() then
				break
			end
			task.wait(0.5)
		end
		task.wait(1)
		local p = env.prof()
		if p and env.scene() == "town" then
			local PR = require(script.Parent.Prologue)
			-- 前から遊んでいる人も：プロローグ → 今のキャラで進めるか／キャラ作成
			PR.opening(p, env.act)
			local i = p.memNew
			if i then
				PR.memory(i)
				p.memNew = nil
				env.act("tut", "mem")
			end
		end
		memBusy = false
	end)
end

function T.init(e)
	env = e
	RunService.Heartbeat:Connect(hintStep)
end

local function findTg(tg)
	if typeof(tg) == "table" then
		for _, n in tg do
			local b = env.find(n)
			if b then
				return b
			end
		end
		return nil
	end
	return env.find(tg)
end

-- チュートリアルの段階 → はじめての人の流れ（サーバーの FUNNEL）の番号
local FUN = { [1] = 3, [3] = 4, [4] = 5, [7] = 6, [9] = 7, [12] = 8, [14] = 9 }
function T.start()
	if T.active or not env then
		return
	end
	local p = env.prof()
	if p and p.tut ~= 99 then
		task.spawn(env.act, "funnel", 2) -- 読み込み完了
	end
	if not p or p.tut == 99 then
		return
	end
	-- はじめての人：まずプロローグ（伝説のテイマーの最終決戦）→ 今のキャラで進めるか／キャラ作成
	if (p.tut or 0) == 0 and (not p.pro or not p.made) then
		T.active = true
		require(script.Parent.Prologue).opening(p, env.act)
		T.active = false
		T.start()
		return
	end
	T.active = true
	T.flag = {}
	buildTip()
	-- 入り直し：保存した場所から。戦いの途中やたまごの途中だったら、その手前から
	local i = math.clamp((p.tut or 0) + 1, 1, #STEPS)
	if i >= 3 and i <= 9 then
		i = 2
	elseif i == 11 or i == 12 then
		i = 10
	end
	local entered = 0
	local waiting = false -- intro・カードを出しているあいだ
	local lastFind, tgCache = 0, nil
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
			tgCache, lastFind = nil, 0
			if (st.save or i == 2) and env.scene() == "town" then
				task.spawn(env.act, "tut", "step", i - 1) -- 区切りだけ覚えてもらう
			end
			if FUN[i] then
				task.spawn(env.act, "funnel", FUN[i])
			end
			if st.enter then
				task.spawn(st.enter)
			end
		end
		if waiting then
			return
		end
		if st.intro then
			hideTip()
			if env.scene() == "town" and env.panel() == nil and not env.confirmOpen() then
				waiting = true
				showIntro(st.intro, function()
					waiting = false
					i += 1
				end)
			end
			return
		end
		if st.card then
			hideTip()
			waiting = true
			T.card(env.root, function()
				local res = env.act("tut", "done")
				task.spawn(env.act, "funnel", 10)
				if res and res.ok then
					env.toast("チュートリアルクリア！ " .. (res.msg or T.REWARD) .. " を受け取りました")
				end
				T.stop()
			end)
			return
		end
		-- 出すか：ほかの窓や演出が出ていない／このステップの画面と窓のとき
		local show = st.tg ~= nil and not env.hatchBusy() and not env.confirmOpen() and not env.talking()
		if st.battle then
			show = show and env.scene() == "battle" and env.panel() == nil
		else
			show = show and env.scene() == "town" and env.panel() == st.inPanel
		end
		if show then
			-- 探すのは 0.25 秒ごと（毎フレームは重い）
			if os.clock() - lastFind > 0.25 or not (tgCache and tgCache.Parent) then
				lastFind = os.clock()
				tgCache = findTg(st.tg)
			end
			local tg = tgCache
			if tg and tg.AbsoluteSize.X > 0 then
				showTip(tg, if typeof(st.say) == "function" then st.say(tg) else st.say)
			else
				hideTip()
			end
		else
			hideTip()
		end
		if st.back and st.back() then
			i -= 1
		elseif st.done and st.done() then
			i += 1
		end
	end)
end

-- 序章（プロローグ）のバトルの案内。サーバーが止めて待っているあいだ、ボタンを指す
local proCon: RBXScriptConnection? = nil
local proCard: GuiObject? = nil
local PRO_TXT = {
	ougi = { "Ougi", "奥義ゲージが満タン！\n光っている奥義ボタンをタップしよう" },
	spell = { "tut_spell", "魔導書がたまった！\n魔導書ボタンをタップで、仲間がパワーアップ" },
}
function T.proGuide(kind: string)
	if proCon then
		proCon:Disconnect()
		proCon = nil
	end
	if proCard then
		proCard:Destroy()
		proCard = nil
	end
	hideTip()
	if kind == "move" then
		-- 止めない案内：数秒だけ上に出す
		local box = UI.frame({ BackgroundColor3 = Color3.fromRGB(16, 22, 48), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 120), Size = UDim2.fromOffset(400, 70), ZIndex = 70, Parent = env.root })
		proCard = box
		UI.corner(box, 10)
		UI.stroke(box, Color3.fromRGB(150, 230, 130), 2.5, 0)
		local face = UI.frame({ BackgroundTransparency = 1, Size = UDim2.fromOffset(50, 50), Position = UDim2.fromOffset(10, 10), Parent = box })
		luminaFace(face, 50)
		UI.text({ Text = "仲間は近くの敵を自動でこうげき！\n画面をおすと、その場所へ移動できるよ", TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, -80, 1, -10), Position = UDim2.fromOffset(70, 5), ZIndex = 71, Parent = box })
		task.delay(6, function()
			if proCard == box then
				box:Destroy()
				proCard = nil
			end
		end)
		return
	end
	local d = PRO_TXT[kind]
	if not d then
		return
	end
	if not tip then
		buildTip()
	end
	proCon = RunService.Heartbeat:Connect(function()
		local b = env.find(d[1])
		if b then
			showTip(b, d[2])
		else
			hideTip()
		end
	end)
end

return T
