--!strict
-- ストーリーモード：ミュータントごとに 7 ステージ。3 と 7 を クリアすると なかまが ふえる。
-- むずかしさは「とても かんたん」。あいての つよさ（Skill）は 0〜1、小さいほど よわい。
--  Foes … { Job, Skill, Stocks, Boss, Model }（Model … ステージ7 せんようの ボスの すがた。BossConfig）   Lines … ステージ前の かいわ   Win … かったあとの ひとこと
local StoryConfig = {}

export type Line = { Who: string, Text: string }
export type Foe = { Job: string, Skill: number, Stocks: number, Boss: boolean?, Model: string? }
export type Stage = { Title: string, Stage: string, Foes: { Foe }, Lines: { Line }, Win: string }
export type Chapter = { Id: string, Title: string, Sub: string, Unlock: { [number]: string }, Stages: { Stage }, Gacha: boolean?, Own: boolean?, Bonus: { [number]: number }?, Season: number?, Job: string?, Skin: string?, Pass: number? }
-- Gacha = true … ガチャの 目玉キャラの 章。そのキャラを もっている 人だけ あそべる（Bonus … クリアで もらえる ダイヤ）
-- Own = true … 仲間の 章。その なかまを もっている 人だけ あそべる（もって いない あいだは カギつきで 見える）
-- Season = 番号 … その シーズンパスの 期間だけ あそべる 章。だれでも Job＋Skin の すがたを 借りて たたかう（Pass … はじめての クリアで もらえる パスの ポイント）
local SeasonPassConfig = require(script.Parent:WaitForChild("SeasonPassConfig"))

-- プレイヤーの ストック（たくさん）と、NPC の ダメージ（ひかえめ）
-- 超かんたん：てきは よわく（ダメージ・うごき）、よく 飛ぶ。じぶんは 飛びにくい
StoryConfig.PlayerStocks = 5
StoryConfig.FoeDamage = 0.3
StoryConfig.FoeSkill = 0.5 -- てきの うでまえに かける（小さいほど よわい）
StoryConfig.FoeStocks = 1 -- てきの ストックは この数まで
StoryConfig.FoeLaunch = 1.6 -- てきが 吹っとぶ つよさ
StoryConfig.PlayerLaunch = 0.65 -- じぶんが 吹っとぶ つよさ
StoryConfig.Time = 240
-- ほうびは ダイヤ（Robux でも 買う お金）。はじめての クリアだけ。ぜんぶ クリアで 約1130＝アバター 3体ぶん
StoryConfig.Reward = { First = 2, Unlock = 5 }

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
				Win = "本部の前に大きな石の門番がいる…",
			},
			{
				Title = "石の城門",
				Stage = "rock",
				Foes = { { Job = "rock", Skill = 0.3, Stocks = 2, Boss = true, Model = "bastion" } },
				Lines = {
					{ Who = "バスティオン", Text = "ここは通さない。ロックも このオリの中だ。" },
					{ Who = DR, Text = "よくやった、バスティオン。その実験体もつぶせ！" },
					{ Who = ME, Text = "ロックを返せ！ その門、ぶち破る！" },
				},
				Win = "ロック「…助かった。ヌルの好きにはさせん。力を貸そう」",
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
				Win = "いなずまの中から なにかが来る！",
			},
			{
				Title = "いなずまの王",
				Stage = "volt",
				Foes = { { Job = "volt", Skill = 0.3, Stocks = 2, Boss = true, Model = "tesla" } },
				Lines = {
					{ Who = "テスラ", Text = "ボルトの電気は わたしがいただいた。次は おまえの炎だ。" },
					{ Who = ME, Text = "ボルトを返せ！ 炎は雷にも負けない！" },
				},
				Win = "ボルト「助かった！ おまえ、本当に熱いな。おれも仲間に入れてくれ」",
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
				Foes = { { Job = "wind", Skill = 0.3, Stocks = 2, Boss = true, Model = "tempest" } },
				Lines = {
					{ Who = "テンペスト", Text = "この空は おれさまの巣だ。ウインドの翼も もらったぞ！" },
					{ Who = DR, Text = "テンペスト、すべてふき飛ばせ！" },
					{ Who = ME, Text = "ウインドを放せ！ あらしの中心を引きよせる！" },
				},
				Win = "ウインド「…静かな風が戻った。ありがとう。わたしも仲間よ」",
			},
		},
	},
	{
		Id = "plant",
		Title = "プラント編",
		Sub = "緑の約束",
		Own = true,
		Unlock = { [7] = "papillon" },
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "枯れた温室",
				Stage = "plant",
				Foes = { { Job = "flame", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "わたしの温室が…！ だれが花をふんだの！？" },
					{ Who = "フレイム兵", Text = "ヌルさまの命令だ。植物はぜんぶ燃やす！" },
				},
				Win = "最後の種だけは守れた。安全な土をさがそう。",
			},
			{
				Title = "ぬれた地下道",
				Stage = "slime",
				Foes = { { Job = "slime", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "スライム兵", Text = "その種、ぼくのおやつにする～！" },
					{ Who = ME, Text = "だめ！ これはみんなの未来なの！" },
				},
				Win = "冷たい風…上に氷の部屋があるみたい。",
			},
			{
				Title = "こおった花",
				Stage = "ice",
				Foes = { { Job = "ice", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "アイス", Text = "きれいな花ね。こおらせれば ずっと枯れないわ。" },
					{ Who = ME, Text = "花は生きてるから きれいなの！" },
				},
				Win = "アイス「…あたたかい花。こおらせるのは もったいないわね」",
			},
			{
				Title = "岩だらけの谷",
				Stage = "rock",
				Foes = { { Job = "rock", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ロック兵", Text = "ここは岩の谷だ。草一本 生えさせん！" },
					{ Who = ME, Text = "根っこは岩だって割れるのよ！" },
				},
				Win = "割れた岩の下に やわらかい土が見えた！",
			},
			{
				Title = "ヌルの農園",
				Stage = "lab",
				Foes = { { Job = "volt", Skill = 0.2, Stocks = 1 }, { Job = "beast", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "その種をよこせ！ 最強の植物兵器に育ててやる！" },
					{ Who = ME, Text = "この子を兵器になんか させない！" },
				},
				Win = "種が光ってる…風に乗りたがってるの？",
			},
			{
				Title = "種を運ぶ風",
				Stage = "wind",
				Foes = { { Job = "wind", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ウインド兵", Text = "種ごとふき飛ばしてやる！" },
					{ Who = ME, Text = "いいわ、遠くまで運んでもらうから！" },
				},
				Win = "夜の森に 青く光るツメあとがある…",
			},
			{
				Title = "森の主",
				Stage = "beast",
				Foes = { { Job = "plant", Skill = 0.3, Stocks = 2, Boss = true, Model = "rotwood" } },
				Lines = {
					{ Who = "ロットウッド", Text = "この森は 朽ちるだけだ。ビーストも 根の下でねむっている。" },
					{ Who = ME, Text = "森もビーストも 枯れさせない。ここに種を植えるの！" },
				},
				Win = "ビースト「…助かった。いいにおいだ。この森は いっしょに守ろう」",
			},
		},
	},
	{
		Id = "papillon",
		Title = "パピヨン編",
		Sub = "さなぎの森の約束",
		Own = true,
		Unlock = {},
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "眠らない温室",
				Stage = "papillon",
				Foes = { { Job = "plant", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "さなぎたちの光が弱いわ。だれかが夜を こわしているのね。" },
					{ Who = "プラント兵", Text = "光る粉は高く売れる。ぜんぶ集めてしまえ！" },
				},
				Win = "この子たちが羽ばたくまで、わたしが守るわ。",
			},
			{
				Title = "枯れた花の道",
				Stage = "plant",
				Foes = { { Job = "rock", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ロック兵", Text = "花なんぞ ふみつぶして進めばいい。" },
					{ Who = ME, Text = "花の痛みがわからない人に、この道は通れないわ。" },
				},
				Win = "鎌で切られたあと…。大きな虫のしわざね。",
			},
			{
				Title = "森の番人",
				Stage = "plant",
				Foes = { { Job = "plant", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "プラント", Text = "止まって！ 毒の羽を持つあなたが、森を枯らした犯人？" },
					{ Who = ME, Text = "ちがうわ。でも言葉より、剣で信じてもらいましょう。" },
				},
				Win = "プラント「うたがってごめんね。犯人は谷の奥よ」",
			},
			{
				Title = "毒霧の谷",
				Stage = "slime",
				Foes = { { Job = "slime", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "スライム兵", Text = "ぷるる、この霧はぬけられないよ！" },
					{ Who = ME, Text = "毒なら わたしのほうが くわしいの。ごめんなさいね。" },
				},
				Win = "霧がはれた。風の丘に羽音がする…。",
			},
			{
				Title = "羽をよこせ",
				Stage = "wind",
				Foes = { { Job = "wind", Skill = 0.2, Stocks = 1 }, { Job = "plant", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "その羽の毒があれば、だれも わしに逆らえぬ！" },
					{ Who = ME, Text = "これは守るための毒。あなたのような人には さわらせないわ。" },
				},
				Win = "さなぎの光が よんでいる。温室が あぶない！",
			},
			{
				Title = "月下の舞踏会",
				Stage = "shadow",
				Foes = { { Job = "shadow", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "シャドウ兵", Text = "女王がお待ちだ。招待状のない者は 帰れ。" },
					{ Who = ME, Text = "蝶に招待状は いらないわ。踊りましょう？" },
				},
				Win = "この羽音…カマキリの女王が 目をさましたのね。",
			},
			{
				Title = "鎌の女王",
				Stage = "papillon",
				Foes = { { Job = "plant", Skill = 0.3, Stocks = 2, Boss = true, Model = "mantis" } },
				Lines = {
					{ Who = "マンティス・クイーン", Text = "おいしそうな光ね。さなぎも蝶も、ぜんぶ わたしの ごちそうよ。" },
					{ Who = ME, Text = "いいえ。今夜この子たちは、空へ飛び立つの。" },
				},
				Win = "いっせいに羽がひらいた。…なんて きれいな夜。",
			},
		},
	},
	{
		Id = "rock",
		Title = "ロック編",
		Sub = "心ある岩",
		Own = true,
		Unlock = {},
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "動かない門番",
				Stage = "rock",
				Foes = { { Job = "beast", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "おれは門番。ずっとここを守ってきた…何のために？" },
					{ Who = "ビースト兵", Text = "考えるな！ 命令どおりに動け！" },
				},
				Win = "もう命令は聞かん。自分の足で歩く。",
			},
			{
				Title = "ゆれるトンネル",
				Stage = "mine",
				Foes = { { Job = "magnet", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "重い岩め、鉄のくさりで しばってやる！" },
					{ Who = ME, Text = "くさりなど 石ころと同じだ。" },
				},
				Win = "奥でバチバチと光がはじけている。",
			},
			{
				Title = "いなずまの発電所",
				Stage = "volt",
				Foes = { { Job = "volt", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "ボルト", Text = "遅いな！ その体で おれにさわれるか？" },
					{ Who = ME, Text = "遅くていい。一発当たれば十分だ。" },
				},
				Win = "ボルト「まいった、びくともしないな！ 今度かけっこしようぜ」",
			},
			{
				Title = "燃える坂道",
				Stage = "flame",
				Foes = { { Job = "flame", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "フレイム兵", Text = "岩でも とかしてやる！" },
					{ Who = ME, Text = "とけても また固まるだけだ。" },
				},
				Win = "体が熱い…だが 前より強くなった。",
			},
			{
				Title = "くずれる橋",
				Stage = "roof",
				Foes = { { Job = "ice", Skill = 0.2, Stocks = 1 }, { Job = "wind", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "こわせ！ 門番のかわりなど いくらでも作れる！" },
					{ Who = ME, Text = "おれのかわりは おれだけだ。" },
				},
				Win = "がけの上に 小さな花がさいている。",
			},
			{
				Title = "がけの花",
				Stage = "plant",
				Foes = { { Job = "plant", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "プラント兵", Text = "この花に近づくなら ツタでしばるわ！" },
					{ Who = ME, Text = "ふまない。守りに来たんだ。" },
				},
				Win = "花を守る。それが おれの仕事だ。",
			},
			{
				Title = "力くらべ",
				Stage = "magnet",
				Foes = { { Job = "magnet", Skill = 0.3, Stocks = 2, Boss = true, Model = "scrapking" } },
				Lines = {
					{ Who = "スクラップ・キング", Text = "いい岩だ！ つかまえたマグネットの磁力で くっつけてやる！" },
					{ Who = DR, Text = "スクラップ・キングよ、その岩をこなごなにしろ！" },
					{ Who = ME, Text = "おれはもう門番じゃない。仲間を守る岩だ！" },
				},
				Win = "マグネット「助けてくれて ありがとう！ きみがいてくれたら心強いよ」",
			},
		},
	},
	{
		Id = "ice",
		Title = "アイス編",
		Sub = "オーロラの空へ",
		Own = true,
		Unlock = { [7] = "mirror" },
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "冷とう室の外へ",
				Stage = "ice",
				Foes = { { Job = "slime", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "冷とう室を出たのは初めて。外は こんなに広いのね。" },
					{ Who = "スライム兵", Text = "さむいよ～！ 部屋に戻って～！" },
				},
				Win = "戻らないわ。見たいものがあるの。",
			},
			{
				Title = "雪のない町",
				Stage = "roof",
				Foes = { { Job = "flame", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "フレイム兵", Text = "氷なんか 一しゅんで水だ！" },
					{ Who = ME, Text = "なら その前に こおらせるだけよ。" },
				},
				Win = "町の明かりがきれい…もっと高い所へ。",
			},
			{
				Title = "風のおどり場",
				Stage = "wind",
				Foes = { { Job = "wind", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "ウインド", Text = "冷たい風ね。わたしの空で何をしているの？" },
					{ Who = ME, Text = "オーロラを見たいの。じゃまをしないで。" },
				},
				Win = "ウインド「オーロラなら北の空よ。追い風をあげる」",
			},
			{
				Title = "暗い森",
				Stage = "beast",
				Foes = { { Job = "beast", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ビースト兵", Text = "こおる前に かみついてやる！" },
					{ Who = ME, Text = "足もとに気をつけて。もう こおってるわよ。" },
				},
				Win = "北へ行くほど 体が軽いわ。",
			},
			{
				Title = "ヌルの冷とう庫",
				Stage = "lab",
				Foes = { { Job = "magnet", Skill = 0.2, Stocks = 1 }, { Job = "rock", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "冷とう室に戻れ！ おまえは ただの冷ぞう係だ！" },
					{ Who = ME, Text = "わたしの心まで しまっておけると思わないで。" },
				},
				Win = "Dr.ヌルは 氷の中に何かをかくしている…",
			},
			{
				Title = "氷の中の星",
				Stage = "galaxy",
				Foes = { { Job = "galaxy", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ギャラクシー兵", Text = "この星のかけらは わたさない！" },
					{ Who = ME, Text = "星は だれのものでもないわ。" },
				},
				Win = "北の空に 光のカーテンがゆれてる！",
			},
			{
				Title = "オーロラの空",
				Stage = "ice",
				Foes = { { Job = "flame", Skill = 0.3, Stocks = 2, Boss = true, Model = "meltdown" } },
				Lines = {
					{ Who = "メルトダウン", Text = "フレイムの炎で この空をとかしてやる。氷も空も どろどろだ！" },
					{ Who = ME, Text = "この空はとかさせない。フレイムも返してもらうわ。" },
				},
				Win = "フレイム「助かったよ。きれいな空だな…。おまえの氷、あったかいよ」",
			},
		},
	},
	{
		Id = "mirror",
		Title = "ミラー編",
		Sub = "鏡の国の招待状",
		Own = true,
		Unlock = {},
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "ひとり多い迷宮",
				Stage = "mirror",
				Foes = { { Job = "ice", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "鏡のなかの わたしが、わたしより先に笑った。…だれ？" },
					{ Who = "アイス兵", Text = "本物は どっちだ？ 見つける前に こおらせてやる！" },
				},
				Win = "手紙が一通。「鏡の国へ ようこそ。道化師より」",
			},
			{
				Title = "さかさまの研究所",
				Stage = "lab",
				Foes = { { Job = "shadow", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "シャドウ兵", Text = "ここでは右が左、味方が敵だ！" },
					{ Who = ME, Text = "そう。なら、あなたの攻撃も あなたに返るのね。" },
				},
				Win = "ぬすまれた鏡のかけらを見つけた。のこりは四つ。",
			},
			{
				Title = "氷の合わせ鏡",
				Stage = "ice",
				Foes = { { Job = "ice", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "アイス", Text = "鏡から出てくる にせものは、もう見あきました。あなたもですか？" },
					{ Who = ME, Text = "たしかめてみて。にせものに この盾は使えないわ。" },
				},
				Win = "アイス「失礼、本物ですね。道化師は夜の塔に入りました」",
			},
			{
				Title = "星をうつす床",
				Stage = "galaxy",
				Foes = { { Job = "volt", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "この速さが 鏡にうつるかな！？" },
					{ Who = ME, Text = "光より速いなら ほめてあげる。" },
				},
				Win = "かけらは あと二つ。…だれかが見ている。",
			},
			{
				Title = "にせもの工場",
				Stage = "mine",
				Foes = { { Job = "magnet", Skill = 0.2, Stocks = 1 }, { Job = "ice", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "鏡があれば、わしを百人に ふやせる！ すばらしい悪夢じゃろう？" },
					{ Who = ME, Text = "一人でも多すぎるわ。ぜんぶ割ってあげる。" },
				},
				Win = "最後のかけらは、道化師が持っている。",
			},
			{
				Title = "分身たちの夜会",
				Stage = "shadow",
				Foes = { { Job = "shadow", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "シャドウ兵", Text = "おまえの影も、もう道化師さまの手下だ！" },
					{ Who = ME, Text = "影も鏡も、うつすのは本当の心よ。返してもらうわ。" },
				},
				Win = "鏡のとびらが開いた。むこうで だれかが笑っている。",
			},
			{
				Title = "ひび割れた道化師",
				Stage = "mirror",
				Foes = { { Job = "mirror", Skill = 0.3, Stocks = 2, Boss = true, Model = "jester" } },
				Lines = {
					{ Who = "クラックジェスター", Text = "ようこそ！ ここでは だれもが にせもの。キミの笑顔も ボクがもらうよ！" },
					{ Who = ME, Text = "ひびだらけの笑顔ね。…いいわ、わたしが映してあげる。" },
				},
				Win = "鏡のなかの わたしが、今度は いっしょに笑った。",
			},
		},
	},
	{
		Id = "volt",
		Title = "ボルト編",
		Sub = "最速のいなずま",
		Own = true,
		Unlock = { [7] = "melody" },
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "放電開始",
				Stage = "volt",
				Foes = { { Job = "rock", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "おれが最速だ。命令なんか待ってられない！" },
					{ Who = "ロック兵", Text = "止まれ！ ここは通さん！" },
				},
				Win = "止まれって？ もう後ろにいるぜ。",
			},
			{
				Title = "停電の町",
				Stage = "roof",
				Foes = { { Job = "shadow", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "シャドウ兵", Text = "暗やみでは 速さも役に立たない。" },
					{ Who = ME, Text = "なら おれが明かりになるさ！" },
				},
				Win = "町の電気がヌルにうばわれてる。取り返すぞ！",
			},
			{
				Title = "ぐるぐる工場",
				Stage = "magnet",
				Foes = { { Job = "magnet", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "マグネット", Text = "電線を守ってるんだ。近づかないで！" },
					{ Who = ME, Text = "その電気は町のものだ。返してもらう！" },
				},
				Win = "マグネット「ぼく、だまされてたんだ…。電線をつなぐの手伝うよ！」",
			},
			{
				Title = "ぬるぬる回路",
				Stage = "slime",
				Foes = { { Job = "slime", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "スライム兵", Text = "ベトベトで すべって転んじゃえ～！" },
					{ Who = ME, Text = "転ぶ前に かけぬける！" },
				},
				Win = "次の電線は 氷の山の上か。",
			},
			{
				Title = "こおった電線",
				Stage = "ice",
				Foes = { { Job = "ice", Skill = 0.2, Stocks = 1 }, { Job = "wind", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "電気はすべて わしの機械のものだ！" },
					{ Who = ME, Text = "みんなの明かりを返せ！" },
				},
				Win = "あと一本。森の向こうだ！",
			},
			{
				Title = "森をぬけろ",
				Stage = "plant",
				Foes = { { Job = "plant", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "プラント兵", Text = "森の中では 走れないでしょ？" },
					{ Who = ME, Text = "ジグザグに走るのは いなずまの得意わざさ！" },
				},
				Win = "町に明かりが戻った！ …ん？ なにか走ってくる！",
			},
			{
				Title = "最速の勝負",
				Stage = "volt",
				Foes = { { Job = "beast", Skill = 0.3, Stocks = 2, Boss = true, Model = "rapidzero" } },
				Lines = {
					{ Who = "ラピッド・ゼロ", Text = "最速は わたし一人でいい。ビーストは もうつかまえた。" },
					{ Who = ME, Text = "じゃあ おれが追いついて、ビーストを取り返す！" },
				},
				Win = "ビースト「はぁ、はぁ…助かった！ おまえ速いな。次は おれと勝負だ！」",
			},
		},
	},
	{
		Id = "melody",
		Title = "メロディ編",
		Sub = "消えた歌声",
		Own = true,
		Unlock = {},
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "音のない朝",
				Stage = "melody",
				Foes = { { Job = "volt", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "会場のスピーカーがみんな静か。…わたしの歌まで消えかけてる！" },
					{ Who = "ボルト兵", Text = "音はぜんぶ吸い取った！ ライブは中止だ！" },
				},
				Win = "ライブは今夜。ぜったい中止になんかしない！",
			},
			{
				Title = "さびれた地下スタジオ",
				Stage = "lab",
				Foes = { { Job = "magnet", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "テープもマイクも、磁石でぜんぶ いただきだ！" },
					{ Who = ME, Text = "そのマイク、わたしの初めての相棒なの。返して！" },
				},
				Win = "マイクは無事。ノイズは屋上から聞こえる。",
			},
			{
				Title = "屋上セッション",
				Stage = "roof",
				Foes = { { Job = "volt", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "ボルト", Text = "待ってたぜ！ おまえのテンポ、オレに見せてみな！" },
					{ Who = ME, Text = "いいわ、セッションね。最後まで ついてきて！" },
				},
				Win = "ボルト「最高だ！ ノイズの出どころは発電所のほうだぜ」",
			},
			{
				Title = "ビートをぬすむ者",
				Stage = "volt",
				Foes = { { Job = "magnet", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "町の鼓動を集めて、ノイズキングさまに ささげるのだ！" },
					{ Who = ME, Text = "鼓動は だれかにあげるものじゃない。自分で鳴らすものよ。" },
				},
				Win = "ノイズキング…それが歌をけした犯人ね。",
			},
			{
				Title = "ヌルのリミックス",
				Stage = "magnet",
				Foes = { { Job = "volt", Skill = 0.2, Stocks = 1 }, { Job = "beast", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "歌などむだな音じゃ。わしの雑音で 世界を そめてやる！" },
					{ Who = ME, Text = "むだな音なんて ひとつもない。ぜんぶ曲になるんだから！" },
				},
				Win = "みんなの声が少しずつ もどってきてる！",
			},
			{
				Title = "前夜祭の乱入者",
				Stage = "flame",
				Foes = { { Job = "flame", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "フレイム兵", Text = "ステージごと もやして、静かな夜にしてやる！" },
					{ Who = ME, Text = "いい照明ね。ちょうど赤がほしかったの！" },
				},
				Win = "リハーサルは終わり。さあ、本番よ。",
			},
			{
				Title = "雑音の王",
				Stage = "melody",
				Foes = { { Job = "melody", Skill = 0.3, Stocks = 2, Boss = true, Model = "noiseking" } },
				Lines = {
					{ Who = "ノイズキング", Text = "ザザ…歌ハ イラナイ。世界ハ 雑音ダケデ イイ…！" },
					{ Who = ME, Text = "じゃあ聞いて。あなたの雑音ごと、最高の一曲にしてあげる！" },
				},
				Win = "アンコールの声がやまない。…みんな、ありがとう！",
			},
		},
	},
	{
		Id = "slime",
		Title = "スライム編",
		Sub = "ぷるぷる大冒険",
		Own = true,
		Unlock = {},
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "タンクの外",
				Stage = "slime",
				Foes = { { Job = "magnet", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "わあ、外だ！ ぼく、友だちをさがしに行く！" },
					{ Who = "マグネ兵", Text = "スライムがにげたぞ！ つかまえろ！" },
				},
				Win = "つかまらないよ～。ぼく、のびるもん！",
			},
			{
				Title = "すべるろうか",
				Stage = "lab",
				Foes = { { Job = "volt", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "ビリビリさせてやる！" },
					{ Who = ME, Text = "くすぐったい！ ねえ、友だちになろうよ！" },
				},
				Win = "行っちゃった…。次は だれに会えるかな？",
			},
			{
				Title = "がんこな岩",
				Stage = "rock",
				Foes = { { Job = "rock", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "ロック", Text = "ぷよぷよしたやつだ。おれに何の用だ？" },
					{ Who = ME, Text = "友だちになりたいの！ だめなら勝負だ～！" },
				},
				Win = "ロック「…おもしろいやつだ。友だちか。悪くない」",
			},
			{
				Title = "熱い道",
				Stage = "flame",
				Foes = { { Job = "flame", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "フレイム兵", Text = "じょう発させてやる！" },
					{ Who = ME, Text = "あちち！ のびて よけちゃえ～！" },
				},
				Win = "すずしい所で ひと休みしたいなあ。",
			},
			{
				Title = "わるいさそい",
				Stage = "mine",
				Foes = { { Job = "ice", Skill = 0.2, Stocks = 1 }, { Job = "plant", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "友だちがほしいか？ 戻れば いくらでも作ってやるぞ。" },
					{ Who = ME, Text = "友だちは 作ってもらうものじゃないよ！" },
				},
				Win = "ぼく、自分で見つけるんだ！",
			},
			{
				Title = "ひとりの影",
				Stage = "shadow",
				Foes = { { Job = "shadow", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "シャドウ兵", Text = "友だちなど いらない。影は いつも一人だ。" },
					{ Who = ME, Text = "じゃあ ぼくが となりにいるね！" },
				},
				Win = "空の上から だれかが見てる…さみしそう。",
			},
			{
				Title = "空の友だち",
				Stage = "wind",
				Foes = { { Job = "volt", Skill = 0.3, Stocks = 2, Boss = true, Model = "mistral" } },
				Lines = {
					{ Who = "ミストラル", Text = "ウインドは雲の中だ。この空には だれも入れない。" },
					{ Who = ME, Text = "平気だよ！ ぼく、のびて助けに行くから！" },
				},
				Win = "ウインド「見つけてくれたのね…。ありがとう。友だちになりましょう」",
			},
		},
	},
	{
		Id = "wind",
		Title = "ウインド編",
		Sub = "自由の空",
		Own = true,
		Unlock = {},
		Bonus = { [3] = 5, [7] = 10 },
		Stages = {
			{
				Title = "静かな朝",
				Stage = "wind",
				Foes = { { Job = "plant", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "あらしを起こすのは もう終わり。自由に飛びたい。" },
					{ Who = "プラント兵", Text = "にがさない！ ツタで地面につないであげる！" },
				},
				Win = "空に くさりは とどかないわ。",
			},
			{
				Title = "とざされた空",
				Stage = "roof",
				Foes = { { Job = "volt", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "空はヌルさまのものだ。飛行禁止！" },
					{ Who = ME, Text = "空は だれのものでもないわ。" },
				},
				Win = "雲の下から 熱い風がのぼってくる。",
			},
			{
				Title = "熱い風",
				Stage = "flame",
				Foes = { { Job = "flame", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "フレイム", Text = "この風、炎が大きくなりすぎる！ 止めてくれ！" },
					{ Who = ME, Text = "なら 勝負で しずめてあげる！" },
				},
				Win = "フレイム「ふう、落ち着いた。いい風だな、ありがとう！」",
			},
			{
				Title = "鉄のおり",
				Stage = "magnet",
				Foes = { { Job = "magnet", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "鉄の羽なら 引きよせほうだいだ！" },
					{ Who = ME, Text = "羽ばたきの強さを 見くびらないで。" },
				},
				Win = "羽が少し重い…でも まだ飛べる。",
			},
			{
				Title = "あらし計画",
				Stage = "volt",
				Foes = { { Job = "ice", Skill = 0.2, Stocks = 1 }, { Job = "slime", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "もう一度あらしを起こせ！ 町をふき飛ばすのだ！" },
					{ Who = ME, Text = "この羽は だれかを守るために使うわ。" },
				},
				Win = "計画は止めた。もっと高く、雲の上へ！",
			},
			{
				Title = "雲の上の岩",
				Stage = "rock",
				Foes = { { Job = "rock", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ロック兵", Text = "落ちろ！ 空より地面が一番だ！" },
					{ Who = ME, Text = "一度飛んでみたら？ 景色が変わるわよ。" },
				},
				Win = "雲の向こうが 星でいっぱい！",
			},
			{
				Title = "星の高さまで",
				Stage = "galaxy",
				Foes = { { Job = "galaxy", Skill = 0.3, Stocks = 2, Boss = true, Model = "astral" } },
				Lines = {
					{ Who = "アストラル", Text = "ギャラクシーは 星のオリの中だ。ここから先へは飛ばさない。" },
					{ Who = ME, Text = "わたしは飛ぶわ。この空に 終わりはないもの！" },
				},
				Win = "ギャラクシー「助けてくれてありがとう！ 今度は いっしょに星まで飛ぼう」",
			},
		},
	},
	{
		Id = "galaxy",
		Title = "ギャラクシー編",
		Sub = "星くずの目ざめ",
		Gacha = true,
		Unlock = {},
		Bonus = { [3] = 8, [7] = 15 },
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
				Win = "影の中から 月の騎士が現れた！",
			},
			{
				Title = "星と影",
				Stage = "shadow",
				Foes = { { Job = "shadow", Skill = 0.3, Stocks = 2, Boss = true, Model = "eclipse" } },
				Lines = {
					{ Who = "エクリプス", Text = "月が光をのみこむ。シャドウも もう わたしの影の中だ。" },
					{ Who = ME, Text = "月食は いつか終わる。シャドウを返してもらう！" },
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
		Bonus = { [3] = 8, [7] = 15 },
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
				Win = "星の光の前に、ヌルが待っている。",
			},
			{
				Title = "最後の実験",
				Stage = "galaxy",
				Foes = { { Job = "magnet", Skill = 0.3, Stocks = 2, Boss = true, Model = "nullomega" } },
				Lines = {
					{ Who = "ヌル・オメガ", Text = "よく来たな、No.0。ギャラクシーの星の力で わたしは完成した！" },
					{ Who = ME, Text = "終わりだ、ヌル。影の力、見せてやる。" },
				},
				Win = "ギャラクシー「すごい…！ 助けてくれてありがとう。きみがいれば もう こわくない！」",
			},
		},
	},
	{
		Id = "chrono",
		Title = "クロノ編",
		Sub = "止まった時計",
		Gacha = true,
		Unlock = {},
		Bonus = { [3] = 8, [7] = 15 },
		Stages = {
			{
				Title = "8時59分",
				Stage = "chrono",
				Foes = { { Job = "flame", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "町じゅうの時計が止まっている。…動けるのは わたしだけか。" },
					{ Who = "フレイム兵", Text = "なぜ動ける！？ 時間を止める実験は かんぺきなはずだ！" },
				},
				Win = "実験…？ やはりヌルのしわざか。",
			},
			{
				Title = "くり返すろうか",
				Stage = "lab",
				Foes = { { Job = "magnet", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "ここを通るのは もう3回目だぞ！ なんど来ても同じだ！" },
					{ Who = ME, Text = "時間が輪になっているのか。なら、輪を切るまでだ。" },
				},
				Win = "輪が切れた。遠くから太鼓の音がする…",
			},
			{
				Title = "赤い月の鬼",
				Stage = "oni",
				Foes = { { Job = "oni", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "オニ", Text = "オレの山で時間を止めたのは おまえか！ 祭りが始められねえ！" },
					{ Who = ME, Text = "ちがう。わたしは 時間を動かしに来たのだ。" },
				},
				Win = "オニ「なんだ、いいやつじゃねえか！ 悪いのは時計塔だ。行ってこい！」",
			},
			{
				Title = "さびた歯車",
				Stage = "mine",
				Foes = { { Job = "rock", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ロック兵", Text = "この歯車は わたさない！ ヌルさまの時計の部品だ！" },
					{ Who = ME, Text = "もとは みんなの町の時計だ。返してもらう。" },
				},
				Win = "歯車は取りもどした。あと一つ、足りない。",
			},
			{
				Title = "まき戻し計画",
				Stage = "volt",
				Foes = { { Job = "ice", Skill = 0.2, Stocks = 1 }, { Job = "volt", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "時間をまき戻せば、わしの負けは ぜんぶ なかったことになる！" },
					{ Who = ME, Text = "負けた時間も、大事な時間だ。消させはしない。" },
				},
				Win = "最後の歯車がそろった。塔へ急ごう。",
			},
			{
				Title = "真夜中の影",
				Stage = "shadow",
				Foes = { { Job = "shadow", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "シャドウ兵", Text = "針が12時をさせば 朝は二度と来ない。" },
					{ Who = ME, Text = "あと1分ある。わたしには じゅうぶんだ。" },
				},
				Win = "時計塔のとびらが開いた。鐘が鳴っている…！",
			},
			{
				Title = "時計塔の王",
				Stage = "chrono",
				Foes = { { Job = "chrono", Skill = 0.3, Stocks = 2, Boss = true, Model = "timebell" } },
				Lines = {
					{ Who = "タイムベル", Text = "ゴーン…。ワレハ 時ヲ シバル 鐘。スベテノ時間ハ ココデ止マル。" },
					{ Who = ME, Text = "時計は 進むためにある。もう一度 動いてもらうぞ！" },
				},
				Win = "9時の鐘が鳴った。町の朝が、やっと始まる。",
			},
		},
	},
	{
		Id = "oni",
		Title = "オニ編",
		Sub = "ぬすまれた大太鼓",
		Gacha = true,
		Unlock = {},
		Bonus = { [3] = 8, [7] = 15 },
		Stages = {
			{
				Title = "祭りの夜",
				Stage = "oni",
				Foes = { { Job = "slime", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "祭りの大太鼓がねえ！ どこのどいつが持っていきやがった！" },
					{ Who = "スライム兵", Text = "ぷるぷる…し、知らないよ！ 糸なんて見てないもん！" },
				},
				Win = "糸…？ 山のふもとまで続いてるぞ。",
			},
			{
				Title = "ふもとの岩門",
				Stage = "rock",
				Foes = { { Job = "rock", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ロック兵", Text = "ここは通さない！ おれの岩は だれにも割れないぞ！" },
					{ Who = ME, Text = "岩か！ ちょうど肩をならしたかったところだ！" },
				},
				Win = "ガハハ！ いい音で割れたな！",
			},
			{
				Title = "時計の旅人",
				Stage = "chrono",
				Foes = { { Job = "chrono", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "クロノ", Text = "とまれ。この先は 時間がみだれている。力まかせでは進めない。" },
					{ Who = ME, Text = "うるせえ！ 祭りは今夜なんだ。力ずくで通る！" },
				},
				Win = "クロノ「…その勢い、気に入った。糸は氷の滝へ続いている」",
			},
			{
				Title = "こおった滝",
				Stage = "ice",
				Foes = { { Job = "ice", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "アイス兵", Text = "ここで こおって、祭りが終わるまで 待っていなさい。" },
					{ Who = ME, Text = "さむくねえ！ オレの体は 怒りで もえてるんだ！" },
				},
				Win = "滝のうらに 山ほどの糸だ。こいつは でかい。",
			},
			{
				Title = "ヌルの取り引き",
				Stage = "flame",
				Foes = { { Job = "flame", Skill = 0.2, Stocks = 1 }, { Job = "wind", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "あの太鼓の音は 山をゆらす。兵器にすれば 世界はわしのものだ！" },
					{ Who = ME, Text = "太鼓はな、みんなで笑うために たたくんだよ！" },
				},
				Win = "太鼓は森の巣の中か。待ってろよ！",
			},
			{
				Title = "糸の森",
				Stage = "plant",
				Foes = { { Job = "plant", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "プラント兵", Text = "森は糸だらけ。だれも帰れないのよ。" },
					{ Who = ME, Text = "なら 森ごと 助けてやる。どいてな！" },
				},
				Win = "糸の先は…オレの山のてっぺんじゃねえか！",
			},
			{
				Title = "大蜘蛛のうたげ",
				Stage = "oni",
				Foes = { { Job = "beast", Skill = 0.3, Stocks = 2, Boss = true, Model = "tsuchigumo" } },
				Lines = {
					{ Who = "ツチグモ", Text = "ククク…太鼓の音にさそわれて、うまそうな鬼がかかったねぇ。" },
					{ Who = ME, Text = "食えるもんなら 食ってみろ！ 太鼓は返してもらうぜ！" },
				},
				Win = "ドーン！ 太鼓が鳴った！ さあ、みんなで祭りだ！",
			},
		},
	},
	{
		Id = "moon",
		Title = "月影の章",
		Sub = "ぬすまれた満月",
		Season = 1,
		Job = "shadow",
		Skin = "moon",
		Pass = 60,
		Unlock = {},
		Bonus = { [3] = 8, [5] = 15 },
		Stages = {
			{
				Title = "月のない夜",
				Stage = "shadow",
				Foes = { { Job = "beast", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "…夜空から満月が消えた。このにおい、黒狐の一族か。" },
					{ Who = "ビースト兵", Text = "グルル…九尾さまの命令だ。ここから先へは行かせない！" },
				},
				Win = "目の中に青い火…あやつられていたのか。火のあとを追うぞ。",
			},
			{
				Title = "狐火の山道",
				Stage = "oni",
				Foes = { { Job = "flame", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "フレイム兵", Text = "青い火が見えるか？ 見た者は、もう山から帰れない！" },
					{ Who = ME, Text = "火は明るいほど、影をくっきり見せてくれる。" },
				},
				Win = "火は竹林の奥へ続いている。わなだろうな。…行くか。",
			},
			{
				Title = "まぼろしの竹林",
				Stage = "plant",
				Foes = { { Job = "shadow", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "シャドウ", Text = "おれは、おまえだ。月のない夜に、忍はいらない。" },
					{ Who = ME, Text = "狐の化かしか。ならば自分をこえていくだけだ。" },
				},
				Win = "シャドウ「…目がさめた。すまない。満月は城のてっぺんだ、急げ」",
			},
			{
				Title = "黒狐の城",
				Stage = "shadow",
				Foes = { { Job = "volt", Skill = 0.2, Stocks = 1 }, { Job = "ice", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "アイス兵", Text = "九尾さまは月の力で千年の眠りからさめた。もうおそい！" },
					{ Who = ME, Text = "二人がかりか。では、こちらも本気の刀をぬこう。" },
				},
				Win = "この上が天守…月の光がもれている。",
			},
			{
				Title = "九尾の黒狐",
				Stage = "moon",
				Foes = { { Job = "flame", Skill = 0.3, Stocks = 2, Boss = true, Model = "kyubi" } },
				Lines = {
					{ Who = "九尾の黒狐", Text = "ようこそ、白い狐よ。この満月をのみこめば、夜は永遠にわらわのもの。" },
					{ Who = ME, Text = "月はみんなの夜道を照らす光だ。返してもらうぞ、九尾！" },
				},
				Win = "満月が空へもどっていく。…きれいな夜だ。",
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

-- その 章で つかう ミュータント
function StoryConfig.job(id: any): string
	local c = StoryConfig.get(id)
	return c and c.Job or id
end

-- この 章を あそべるか（owned … もっている ミュータント）。シーズンの 章は 期間の あいだ だれでも
function StoryConfig.canPlay(c: Chapter?, owned: any, t: number?): boolean
	if not c then
		return false
	end
	if c.Season then
		local s = SeasonPassConfig.season(t or os.time())
		return s ~= nil and s.Id == c.Season
	end
	return not (c.Gacha or c.Own) or (owned ~= nil and owned[c.Id] == true)
end

function StoryConfig.stage(id: any, n: any): Stage?
	local c = StoryConfig.get(id)
	if not c or typeof(n) ~= "number" then
		return nil
	end
	return c.Stages[n]
end

return StoryConfig
