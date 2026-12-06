-- ストーリーモード（docs/STORY_MODE.md）。左から右へ進むベルトスクロール。戦い方はダンジョンと同じ
-- 1画面＝横 SW。画面の敵を全部倒すと「GO →」で次の画面へ。最後の画面（ステージ7はボス）を片づけるとクリア
-- scr：画面ごとの敵 { n＝雑魚の数, el＝中ボス（大きい雑魚）の id のリスト, both＝左右からはさみうち, boss＝章のボス }
-- talk：ステージの前の会話 { 絵, 名前, 文 }。絵は "lumina"（ルミナ）か "Mon/<id>"。after：ボスを倒したあとの会話
-- time：★3 のタイム（秒）。rw：初回クリアの報酬（coin・gem・egg）。L：敵の強さ（ダンジョンの WAVE と同じ目安）
local S = {}

S.SW = 800 -- 1画面の横の長さ（ワールドのピクセル）
S.X0 = -768 -- 1画面目の左はし（ダンジョンの地面の左はし）
S.Y0, S.Y1 = -170, 210 -- 歩ける帯（上下）
S.CONT = { 30, 50, 80 } -- コンティニューのダイヤ（3回目からは80）
S.CONT_T = 15 -- コンティニューを待つ秒数
S.PICK_T = 12 -- 画面クリアのバフのカードをえらぶ秒数（時間切れはランダム）

-- 画面クリアでくばるバフのカード（3枚からえらぶ。ステージのあいだ続き、同じカードはかさなる）
-- k：atk＝攻撃、spd＝攻撃の速さ、crit＝クリティカル率、dr＝受けるダメージ減、hp＝最大HP、heal＝HP全回復、gauge＝魔導書ゲージ
S.CARDS = {
	{ id = "atk", n = "攻撃アップ", d = "仲間の攻撃 +20%", k = "atk", v = 0.2, i = "Icon/sword", c = Color3.fromRGB(235, 95, 80) },
	{ id = "spd", n = "はやわざ", d = "攻撃の速さ +15%", k = "spd", v = 0.15, i = "Icon/paw", c = Color3.fromRGB(240, 170, 60) },
	{ id = "crit", n = "急所ねらい", d = "クリティカル率 +10%", k = "crit", v = 0.1, i = "Icon/glint", c = Color3.fromRGB(250, 215, 80) },
	{ id = "dr", n = "鉄の守り", d = "受けるダメージ -15%", k = "dr", v = 0.15, i = "Icon/shield", c = Color3.fromRGB(110, 150, 230) },
	{ id = "hp", n = "たくましさ", d = "最大HP +20%", k = "hp", v = 0.2, i = "Icon/crown", c = Color3.fromRGB(110, 200, 110) },
	{ id = "heal", n = "いやしの泉", d = "HPを全回復", k = "heal", v = 1, i = "Icon/fountain", c = Color3.fromRGB(90, 200, 210) },
	{ id = "gauge", n = "ひらめき", d = "魔導書ゲージ +50", k = "gauge", v = 50, i = "Icon/book", c = Color3.fromRGB(180, 120, 230) },
}
S.CARDI = {}
for _, c in S.CARDS do
	S.CARDI[c.id] = c
end

-- ちがうカードを3枚くばる
function S.deal(rng): { string }
	local ids = {}
	for _, c in S.CARDS do
		table.insert(ids, c.id)
	end
	local out = {}
	for _ = 1, 3 do
		local j = rng:NextInteger(1, #ids)
		table.insert(out, table.remove(ids, j))
	end
	return out
end

S.CH = {
	{
		n = "第1章 緑風の目覚め",
		d = 1, -- ダンジョンの番号（地面・敵の素材）
		st = {
			{
				n = "旅立ちの朝",
					goal = "草原に出て、霧にのまれた子たちを静めよう", -- 会話のあととバトル中に出す目的
				L = 1,
				time = 90,
				scr = { { n = 5 }, { n = 7 }, { n = 9 } },
				rw = { gem = 50, coin = 2000 },
				talk = {
					{ "lumina", "ルミナ", "……ねえ、起きて。目が覚めた？" },
					{ "lumina", "ルミナ", "わたしは草原の精霊ルミナ。あなたをずっと待っていたの。" },
					{ "lumina", "ルミナ", "世界のあちこちに「黒い霧」が広がって、モンスターたちが我を忘れて暴れているの。" },
					{ "lumina", "ルミナ", "あなたはテイマー。モンスターと心を通わせられる人。……お願い、力を貸して！" },
					{ "lumina", "ルミナ", "まずは草原へ出てみよう。右へ進んで、霧にのまれた子たちを静めてあげて！" },
				},
			},
			{
				n = "草原の小道",
					goal = "小道を進んで、宝箱も見つけよう", -- 会話のあととバトル中に出す目的
				L = 2,
				time = 100,
				scr = { { n = 7 }, { n = 9 }, { n = 11 } },
				chests = { { -500, 120 }, { 640, -120 }, { 1500, 150 } },
				rw = { gem = 50, egg = "silver" },
				talk = {
					{ "lumina", "ルミナ", "見て、道ばたに宝箱があるよ。旅のテイマーが落としていったのかな。" },
					{ "lumina", "ルミナ", "近くを通ると開けられるよ。役に立つものが入っているかも！" },
					{ "Mon/rabbit_Grass", "リーフラビット", "キュ……キュウウッ！！" },
					{ "lumina", "ルミナ", "この子たちも霧のせいで怖がってるだけ。やさしく静めてあげよう。" },
				},
			},
			{
				n = "霧の中の影",
					goal = "道をふさぐ大きな影（リーフタートル）を静めよう", -- 会話のあととバトル中に出す目的
				L = 3.5,
				time = 130,
				scr = { { n = 8 }, { n = 9 }, { n = 10 }, { n = 8, el = { "turtle_Grass" } } },
				rw = { gem = 80, coin = 3000 },
				talk = {
					{ "lumina", "ルミナ", "霧がだんだん濃くなってきた……。足もとに気をつけて。" },
					{ "lumina", "ルミナ", "……奥に大きな影が見える。道をふさいでいるみたい。" },
					{ "Mon/turtle_Grass", "リーフタートル", "グォォ……ここは……とおさぬ……" },
					{ "lumina", "ルミナ", "霧に心をうばわれてる！ 大きい子は手ごわいよ、仲間と力を合わせて！" },
				},
			},
			{
				n = "ざわめく森",
					goal = "群れのリーダー（リーフウルフ）を静めよう", -- 会話のあととバトル中に出す目的
				L = 5,
				time = 140,
				scr = { { n = 9 }, { n = 10 }, { n = 11, el = { "wolf_Grass" } }, { n = 12 } },
				chests = { { 900, 140 } },
				rw = { gem = 80, egg = "silver" },
				talk = {
					{ "lumina", "ルミナ", "……聞こえる？ 森の奥から、大きな足音が近づいてくる。" },
					{ "Mon/wolf_Grass", "リーフウルフ", "ウォォォーン！！" },
					{ "lumina", "ルミナ", "森の群れのリーダーだ！ あの子が仲間を呼んでいるみたい。" },
					{ "lumina", "ルミナ", "リーダーを静めれば、群れもきっと落ち着くはず！" },
				},
			},
			{
				n = "はさみうち",
					goal = "左右からの敵に囲まれても生きのびよう", -- 会話のあととバトル中に出す目的
				L = 6.5,
				time = 160,
				scr = { { n = 10, both = true }, { n = 12, both = true }, { n = 12, both = true }, { n = 12, both = true, el = { "imp_Grass" } } },
				rw = { gem = 100, coin = 5000 },
				talk = {
					{ "lumina", "ルミナ", "まって、うしろからも気配が……！" },
					{ "lumina", "ルミナ", "囲まれてる！ 右からも左からも来るよ！" },
					{ "Mon/imp_Grass", "リーフインプ", "ケケケ……霧のお方のために、ここで止まってもらうよ！" },
					{ "lumina", "ルミナ", "「霧のお方」……？ 霧をあやつっている誰かがいるの……？" },
				},
			},
			{
				n = "森の番人たち",
					goal = "霧にのまれた番人たちを助けよう", -- 会話のあととバトル中に出す目的
				L = 8,
				time = 170,
				scr = { { n = 12 }, { n = 12, el = { "golem_Grass" } }, { n = 14, both = true }, { n = 12, el = { "griffin_Grass", "bear_Grass" } } },
				chests = { { 300, -130 }, { 1900, 150 } },
				rw = { gem = 100, egg = "gold" },
				talk = {
					{ "lumina", "ルミナ", "この先は森の守り主、エルダー・トレントさまの住む場所。" },
					{ "lumina", "ルミナ", "でも……森を守る番人たちまで、霧にのまれてしまっている。" },
					{ "Mon/griffin_Grass", "リーフグリフォン", "キィィィッ！！" },
					{ "lumina", "ルミナ", "番人たちを助けて、トレントさまのところへ急ごう！" },
				},
			},
			{
				n = "森の守り主",
					goal = "エルダー・トレントの目を覚まそう", -- 会話のあととバトル中に出す目的
				L = 10,
				time = 200,
				scr = { { n = 12 }, { n = 14, both = true, el = { "wolf_Grass" } }, { n = 14, el = { "golem_Grass" } }, { n = 12, boss = true } },
				rw = { gem = 200, egg = "gold", coin = 10000 },
				talk = {
					{ "lumina", "ルミナ", "ここが森のいちばん奥……。なんて濃い霧……！" },
					{ "Mon/treant", "エルダー・トレント", "……去れ……人の子よ……森は……霧とともに眠るのだ……" },
					{ "lumina", "ルミナ", "トレントさま！ 黒い霧にのまれてる！" },
					{ "lumina", "ルミナ", "お願い、目を覚まさせてあげて！ これがこの森の最後の戦いだよ！" },
				},
				after = {
					{ "Mon/treant", "エルダー・トレント", "……う……む……。わしは……何を……" },
					{ "lumina", "ルミナ", "トレントさま！ よかった、霧が晴れたんだね！" },
					{ "Mon/treant", "エルダー・トレント", "若きテイマーよ、礼を言う。そなたのおかげで森は救われた。" },
					{ "Mon/treant", "エルダー・トレント", "だが……霧は南の火山からも立ちのぼっておる。霧をあやつる「主」がいるようじゃ。" },
					{ "lumina", "ルミナ", "霧の主……。行こう、次は火山だよ！（第1章 おしまい）" },
				},
			},
		},
		-- 章の★の合計で受け取る報酬
		chest = {
			{ need = 10, rw = { gem = 100 } },
			{ need = 15, rw = { egg = "gold", coin = 10000 } },
			{ need = 21, rw = { gem = 300, egg = "red" } },
		},
	},
}

-- 実績：条件を満たすと「達成」。実績の画面で受け取るとダイヤと称号がもらえる
-- kind：clear:<ステージ>＝そのステージをクリア、stars:<章>＝章の★の合計、nodown:<ステージ>＝だれも倒れずにクリア、
--       speed＝決めた秒数以内でクリア、coop＝ほかの人とクリアした回数、clears＝クリアの合計、cont＝コンティニューの回数、elite＝中ボスを倒した数
S.ACH = {
	{ id = "first", n = "物語のはじまり", d = "1-1 をクリアする", kind = "clear:1-1", goal = 1, gem = 50, title = "旅立ちのテイマー" },
	{ id = "elite", n = "大物ハンター", d = "中ボスを10体たおす", kind = "elite", goal = 10, gem = 100, title = "大物ハンター" },
	{ id = "cont", n = "あきらめない心", d = "コンティニューで立ち上がる", kind = "cont", goal = 1, gem = 30, title = "不屈のテイマー" },
	{ id = "speed", n = "スピードスター", d = "どこかのステージを60秒以内にクリア", kind = "speed", goal = 60, gem = 100, title = "スピードスター" },
	{ id = "ch1", n = "緑風の英雄", d = "1-7 をクリアする", kind = "clear:1-7", goal = 1, gem = 200, title = "緑風の英雄" },
	{ id = "nodown1", n = "無傷の守り手", d = "だれも倒れずに 1-7 をクリア", kind = "nodown:1-7", goal = 1, gem = 150, title = "無傷の守り手" },
	{ id = "star1", n = "緑風の覇者", d = "第1章を全部★3にする（★21）", kind = "stars:1", goal = 21, gem = 300, title = "緑風の覇者" },
	{ id = "coop", n = "仲間とともに", d = "ほかの人と一緒にストーリーを10回クリア", kind = "coop", goal = 10, gem = 150, title = "絆のテイマー" },
	{ id = "clears", n = "歴戦の旅人", d = "ストーリーを合計30回クリア", kind = "clears", goal = 30, gem = 150, title = "歴戦の旅人" },
}
S.ACHI = {}
for _, a in S.ACH do
	S.ACHI[a.id] = a
end

function S.key(ch: number, st: number): string
	return ch .. "-" .. st
end

-- 1つのステージの横の長さ
function S.len(stage): number
	return #stage.scr * S.SW
end

-- セーブデータの形をそろえる
function S.fix(d)
	local s = d.story
	if type(s) ~= "table" then
		s = {}
		d.story = s
	end
	s.st = s.st or {} -- ["1-3"] = ★の数
	s.read = s.read or {} -- ["1-3"] = true（読んだお話。"1-7a" はボスのあと）
	s.chest = s.chest or {} -- [章] = 受け取った段階
	s.ach = s.ach or {} -- [id] = 2（受け取った）
	s.cnt = s.cnt or {} -- 実績用の数
	return s
end

function S.stars(s, ch: number): number
	local n = 0
	local C = S.CH[ch]
	for i = 1, (C and #C.st or 0) do
		n += s.st[S.key(ch, i)] or 0
	end
	return n
end

-- そのステージに挑めるか（前のステージをクリアしている）
function S.open(s, ch: number, st: number): boolean
	if not S.CH[ch] or not S.CH[ch].st[st] then
		return false
	end
	if st == 1 then
		return ch == 1 or (s.st[S.key(ch - 1, #S.CH[ch - 1].st)] or 0) > 0
	end
	return (s.st[S.key(ch, st - 1)] or 0) > 0
end

-- 次に遊ぶステージ（開いていて、まだクリアしていない最初）。全部クリア済みなら nil
function S.next(s): (number?, number?)
	for ch, C in S.CH do
		for i in C.st do
			if S.open(s, ch, i) and (s.st[S.key(ch, i)] or 0) == 0 then
				return ch, i
			end
		end
	end
	return nil, nil
end

-- 実績の進み（今の数, 目標）
function S.prog(s, a): (number, number)
	local k, arg = string.match(a.kind, "^(%w+):?(.*)$")
	if k == "clear" then
		return if (s.st[arg] or 0) > 0 then 1 else 0, 1
	elseif k == "nodown" then
		return if (s.cnt["nd" .. arg] or 0) > 0 then 1 else 0, 1
	elseif k == "stars" then
		return S.stars(s, tonumber(arg) or 1), a.goal
	elseif k == "speed" then
		local b = s.cnt.best
		return if b and b <= a.goal then 1 else 0, 1
	end
	return s.cnt[k] or 0, a.goal
end

function S.done(s, a): boolean
	local v, g = S.prog(s, a)
	return v >= g
end

function S.title(id: string?): string?
	local a = id and S.ACHI[id]
	return a and a.title
end

return S
