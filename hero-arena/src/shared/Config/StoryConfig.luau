--!strict
-- ストーリーモード：ミュータントごとに 7 ステージ。3 と 7 を クリアすると なかまが ふえる。
-- むずかしさは「とても かんたん」。あいての つよさ（Skill）は 0〜1、小さいほど よわい。
--  Foes … { Job, Skill, Stocks, Boss }   Lines … ステージ前の かいわ   Win … かったあとの ひとこと
local StoryConfig = {}

export type Line = { Who: string, Text: string }
export type Foe = { Job: string, Skill: number, Stocks: number, Boss: boolean? }
export type Stage = { Title: string, Stage: string, Foes: { Foe }, Lines: { Line }, Win: string }
export type Chapter = { Id: string, Title: string, Sub: string, Unlock: { [number]: string }, Stages: { Stage }, Gacha: boolean?, Bonus: { [number]: number }? }
-- Gacha = true … ガチャの 目玉キャラの 章。そのキャラを もっている 人だけ あそべる（Bonus … クリアで もらえる コイン）

-- プレイヤーの ストック（たくさん）と、NPC の ダメージ（ひかえめ）
-- 超かんたん：てきは よわく（ダメージ・うごき）、よく 飛ぶ。じぶんは 飛びにくい
StoryConfig.PlayerStocks = 5
StoryConfig.FoeDamage = 0.3
StoryConfig.FoeSkill = 0.5 -- てきの うでまえに かける（小さいほど よわい）
StoryConfig.FoeStocks = 1 -- てきの ストックは この数まで
StoryConfig.FoeLaunch = 1.6 -- てきが 吹っとぶ つよさ
StoryConfig.PlayerLaunch = 0.65 -- じぶんが 吹っとぶ つよさ
StoryConfig.Time = 240
StoryConfig.Reward = { First = 25, Unlock = 80 }

local ME = "あなた"
local DR = "Dr.ヌル"

StoryConfig.List = {
	{
		Id = "beast",
		Title = "ビースト編",
		Sub = "野生の目ざめ",
		Unlock = { [3] = "plant", [7] = "rock" },
		Stages = {
			{
				Title = "目ざめ",
				Stage = "lab",
				Foes = { { Job = "flame", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "…ここはどこだ？ 手からツメがのびてる！？" },
					{ Who = DR, Text = "ほう、ビースト実験体が目をさましたか。警びのミュータントよ、つかまえろ！" },
				},
				Win = "この力…にげるなら今だ！",
			},
			{
				Title = "研究所のろうか",
				Stage = "lab",
				Foes = { { Job = "magnet", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "待て！ ここから先へは行かせない！" },
					{ Who = ME, Text = "どいてくれ。きみと戦う理由はないんだ！" },
				},
				Win = "出口はこの先の温室だ！",
			},
			{
				Title = "ガラスの温室",
				Stage = "plant",
				Foes = { { Job = "plant", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "プラント", Text = "だれ？ わたしのツタにさわったら許さないから！" },
					{ Who = ME, Text = "落ち着いて！ ぼくもここからにげたいだけなんだ！" },
				},
				Win = "プラント「…あなた、悪い人じゃないのね。いっしょに行くわ！」",
			},
			{
				Title = "夜のビルの上",
				Stage = "roof",
				Foes = { { Job = "volt", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "Dr.ヌルさまの命令だ。にがさないぞ！" },
					{ Who = "プラント", Text = "速い相手よ！ よく見て！" },
				},
				Win = "街の下にひみつの道があるみたい。",
			},
			{
				Title = "地下の通路",
				Stage = "slime",
				Foes = { { Job = "ice", Skill = 0.2, Stocks = 1 }, { Job = "slime", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "二人でかかれ！ 実験体を取り返すのだ！" },
					{ Who = ME, Text = "二人でも負けない！" },
				},
				Win = "ずっと奥からゴゴゴ…と音がする。",
			},
			{
				Title = "風の塔",
				Stage = "wind",
				Foes = { { Job = "wind", Skill = 0.25, Stocks = 2 } },
				Lines = {
					{ Who = "ウインド兵", Text = "この先はヌル研究所の本部だ。ふき飛ばしてやる！" },
					{ Who = ME, Text = "おれのツメは風より速い！" },
				},
				Win = "本部の前に大きな岩の門番がいる…",
			},
			{
				Title = "岩の門番",
				Stage = "rock",
				Foes = { { Job = "rock", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "ロック", Text = "ここを通りたければ、おれをたおしていけ。" },
					{ Who = DR, Text = "ロックよ、その実験体をつぶせ！" },
					{ Who = ME, Text = "きみもあやつられているんだろ？ 目をさませ！" },
				},
				Win = "ロック「…目がさめた。ヌルの好きにはさせん。力を貸そう」",
			},
		},
	},
	{
		Id = "flame",
		Title = "フレイム編",
		Sub = "炎の反ぎゃく",
		Unlock = { [3] = "ice", [7] = "volt" },
		Stages = {
			{
				Title = "燃える実験室",
				Stage = "flame",
				Foes = { { Job = "beast", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "熱い…体が燃えてる！ でも苦しくない！" },
					{ Who = DR, Text = "フレイム実験体が暴走した！ しずめろ！" },
				},
				Win = "この炎でヌルの計画を燃やしてやる！",
			},
			{
				Title = "けむりの中",
				Stage = "slime",
				Foes = { { Job = "slime", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "スライム兵", Text = "ベトベトで炎を消してやる～！" },
					{ Who = ME, Text = "やってみろ！" },
				},
				Win = "冷たい風がふいてくる…冷とう室だ。",
			},
			{
				Title = "冷とう室",
				Stage = "ice",
				Foes = { { Job = "ice", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "アイス", Text = "炎の子？ ここはわたしの部屋。とけるのはあなたよ。" },
					{ Who = ME, Text = "氷と炎、勝負だ！" },
				},
				Win = "アイス「熱い人ね…きらいじゃないわ。わたしも手を貸す」",
			},
			{
				Title = "火花の屋上",
				Stage = "roof",
				Foes = { { Job = "magnet", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "にげてもむだだ。引きよせてやる！" },
					{ Who = "アイス", Text = "引きよせられたら すぐ攻撃よ！" },
				},
				Win = "空にいなずまが走った…",
			},
			{
				Title = "打ち捨てられた工場",
				Stage = "magnet",
				Foes = { { Job = "plant", Skill = 0.2, Stocks = 1 }, { Job = "wind", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "二人がかりでおさえこめ！" },
					{ Who = ME, Text = "まとめて燃やしてやる！" },
				},
				Win = "工場の屋上からビリビリ音がする。",
			},
			{
				Title = "雷雲の中",
				Stage = "wind",
				Foes = { { Job = "rock", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ロック兵", Text = "重い一発をくらえ！" },
					{ Who = ME, Text = "おそい おそい！" },
				},
				Win = "いなずまの中から だれかが来る！",
			},
			{
				Title = "いなずまの王",
				Stage = "volt",
				Foes = { { Job = "volt", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "ボルト", Text = "おれはヌル研究所 最速のミュータント。ついてこられるか？" },
					{ Who = ME, Text = "炎は雷にも負けない！" },
				},
				Win = "ボルト「…負けたよ。おまえ、本当に速いな。おれも仲間に入れてくれ」",
			},
		},
	},
	{
		Id = "magnet",
		Title = "マグネット編",
		Sub = "磁界の決意",
		Unlock = { [3] = "slime", [7] = "wind" },
		Stages = {
			{
				Title = "磁力の目ざめ",
				Stage = "magnet",
				Foes = { { Job = "rock", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "鉄が全部 手にすいついてくる…！" },
					{ Who = DR, Text = "マグネット実験体、おとなしくケースに戻れ！" },
				},
				Win = "引きよせて、はじき飛ばす…これがぼくの力！",
			},
			{
				Title = "ベルトコンベア",
				Stage = "magnet",
				Foes = { { Job = "volt", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "電気で磁力をくるわせてやる！" },
					{ Who = ME, Text = "くるうのは そっちだ！" },
				},
				Win = "ゆかがぬるぬるしている…？",
			},
			{
				Title = "ぬるぬるタンク",
				Stage = "slime",
				Foes = { { Job = "slime", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "スライム", Text = "ぷるるん！ ここはぼくのタンクだよ。帰って帰って～！" },
					{ Who = ME, Text = "きみもここに とじこめられているの？" },
				},
				Win = "スライム「やっと外に出られる！ ぼくもいっしょに行く～！」",
			},
			{
				Title = "ネオンの屋上",
				Stage = "roof",
				Foes = { { Job = "beast", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ビースト兵", Text = "ツメでひっかいてやる！" },
					{ Who = "スライム", Text = "近づいてきたら はじき飛ばそ～！" },
				},
				Win = "どこかで風がうなっている…",
			},
			{
				Title = "こわれた発電所",
				Stage = "volt",
				Foes = { { Job = "flame", Skill = 0.2, Stocks = 1 }, { Job = "ice", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "炎と氷のコンビだ。のがれられまい！" },
					{ Who = ME, Text = "二人とも引きよせて まとめてはじく！" },
				},
				Win = "上へ…あらしの中心へ向かおう。",
			},
			{
				Title = "あらしの前",
				Stage = "plant",
				Foes = { { Job = "plant", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "プラント兵", Text = "ツタでつかまえてあげる！" },
					{ Who = ME, Text = "引っぱり合いなら負けない！" },
				},
				Win = "空がうずをまいている！",
			},
			{
				Title = "テンペスト",
				Stage = "wind",
				Foes = { { Job = "wind", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "ウインド", Text = "このあらしは わたしが起こしている。磁力で止められる？" },
					{ Who = DR, Text = "ウインド、すべてふき飛ばせ！" },
					{ Who = ME, Text = "あらしの中心を引きよせる！" },
				},
				Win = "ウインド「…静かな風が戻った。ありがとう。わたしも仲間よ」",
			},
		},
	},
	{
		Id = "galaxy",
		Title = "ギャラクシー編",
		Sub = "星くずの目ざめ",
		Gacha = true,
		Unlock = {},
		Bonus = { [3] = 60, [7] = 150 },
		Stages = {
			{
				Title = "星を呼ぶ実験",
				Stage = "galaxy",
				Foes = { { Job = "magnet", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "体の中で星が回ってる…これがぼくの変異？" },
					{ Who = DR, Text = "宇宙の力をやどした実験体か。すばらしい！ はなすな、マグネ兵！" },
				},
				Win = "この力なら どこへでも飛んでいける！",
			},
			{
				Title = "無重力ブロック",
				Stage = "galaxy",
				Foes = { { Job = "wind", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ウィンド兵", Text = "ふわふわ浮いても 風でふき飛ばしてやる！" },
					{ Who = ME, Text = "風より速く空をかけるさ！" },
				},
				Win = "上の階で星の光がもれてる…",
			},
			{
				Title = "天体ドーム",
				Stage = "ice",
				Foes = { { Job = "ice", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "アイス", Text = "ここは星を見る部屋。勝手に入る子は こおらせるわ。" },
					{ Who = ME, Text = "ぼくも星が好きなんだ。戦いたくないけど…！" },
				},
				Win = "アイス「星が好きな人に悪い人はいないわね。道をあけるわ」",
			},
			{
				Title = "いん石の雨",
				Stage = "rock",
				Foes = { { Job = "rock", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ロック兵", Text = "いん石なんか おれの岩ではじき返す！" },
					{ Who = ME, Text = "なら もっと大きい星を落とそうか！" },
				},
				Win = "ドームの下に ひみつのゲートがある…",
			},
			{
				Title = "宇宙ゲート",
				Stage = "galaxy",
				Foes = { { Job = "volt", Skill = 0.2, Stocks = 1 }, { Job = "slime", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "ゲートを開けば宇宙の力はわしのもの。じゃまさせるな！" },
					{ Who = ME, Text = "その力は だれのものでもない！" },
				},
				Win = "ゲートの先から冷たい影がのびてくる…",
			},
			{
				Title = "まっくらな回ろう",
				Stage = "beast",
				Foes = { { Job = "beast", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ビースト兵", Text = "くらやみは おれのなわばりだ！" },
					{ Who = ME, Text = "星の光で照らしてやる！" },
				},
				Win = "影の中から もう一人の★5が現れた！",
			},
			{
				Title = "星と影",
				Stage = "shadow",
				Foes = { { Job = "shadow", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "シャドウ", Text = "光のミュータントか。おまえがいると おれの影がうすくなる。" },
					{ Who = ME, Text = "光と影は いっしょにあるものさ。勝負だ！" },
				},
				Win = "シャドウ「…いい光だ。ヌルを止めるまで、となりで見ていてやる」",
			},
		},
	},
	{
		Id = "shadow",
		Title = "シャドウ編",
		Sub = "影の真実",
		Gacha = true,
		Unlock = {},
		Bonus = { [3] = 60, [7] = 150 },
		Stages = {
			{
				Title = "影から生まれた",
				Stage = "lab",
				Foes = { { Job = "slime", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "…おれの影が、勝手に動く。" },
					{ Who = DR, Text = "影の実験体がにげたぞ！ ライトをつけろ！" },
				},
				Win = "ライトなどいらない。影が道を教えてくれる。",
			},
			{
				Title = "真夜中のろうか",
				Stage = "shadow",
				Foes = { { Job = "volt", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "電気で照らせば影なんか消えるぜ！" },
					{ Who = ME, Text = "光が強いほど影もこくなる。" },
				},
				Win = "記録室に おれのひみつがある…",
			},
			{
				Title = "記録室",
				Stage = "mine",
				Foes = { { Job = "plant", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "プラント", Text = "ここのファイルは わたしが守ってるの。帰って！" },
					{ Who = ME, Text = "おれがだれなのか、知るまでは帰れない。" },
				},
				Win = "プラント「…あなたも忘れさせられたのね。いっしょに調べましょ」",
			},
			{
				Title = "消されたファイル",
				Stage = "magnet",
				Foes = { { Job = "magnet", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "ファイルはわたさない！ 引きよせて とじこめる！" },
					{ Who = ME, Text = "影はつかめないぞ。" },
				},
				Win = "ファイルには「実験体 No.0」…おれは最初のミュータントだった。",
			},
			{
				Title = "影の町",
				Stage = "shadow",
				Foes = { { Job = "flame", Skill = 0.2, Stocks = 1 }, { Job = "ice", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "No.0め、思い出したか。もう一度ねむらせてやる！" },
					{ Who = ME, Text = "もう だれにも あやつられない。" },
				},
				Win = "夜空に星が一つ、こちらへ落ちてくる…",
			},
			{
				Title = "あらしの屋上",
				Stage = "wind",
				Foes = { { Job = "wind", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ウィンド兵", Text = "影ごとふき飛ばしてやる！" },
					{ Who = ME, Text = "影は風では消えない。" },
				},
				Win = "星の光をまとったミュータントが待っている。",
			},
			{
				Title = "影と星",
				Stage = "galaxy",
				Foes = { { Job = "galaxy", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "ギャラクシー", Text = "きみがNo.0？ ヌルの計画を知ってるなら、ぼくに力を見せて！" },
					{ Who = ME, Text = "いいだろう。影の力、見せてやる。" },
				},
				Win = "ギャラクシー「すごい…！ きみといっしょならヌルに勝てる。行こう！」",
			},
		},
	},
}

local byId: { [string]: any } = {}
for _, c in StoryConfig.List do
	byId[c.Id] = c
end

function StoryConfig.get(id: any): Chapter?
	if typeof(id) ~= "string" then
		return nil
	end
	return byId[id]
end

function StoryConfig.stage(id: any, n: any): Stage?
	local c = StoryConfig.get(id)
	if not c or typeof(n) ~= "number" then
		return nil
	end
	return c.Stages[n]
end

return StoryConfig
