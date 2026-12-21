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
StoryConfig.PlayerStocks = 4
StoryConfig.FoeDamage = 0.55
StoryConfig.Time = 240
StoryConfig.Reward = { First = 25, Unlock = 80 }

local ME = "あなた"
local DR = "Dr.ヌル"

StoryConfig.List = {
	{
		Id = "beast",
		Title = "ビースト編",
		Sub = "やせいの めざめ",
		Unlock = { [3] = "plant", [7] = "rock" },
		Stages = {
			{
				Title = "めざめ",
				Stage = "lab",
				Foes = { { Job = "flame", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "…ここは どこだ？ 手から ツメが のびてる！？" },
					{ Who = DR, Text = "ほう、ビースト実験体が 目を さましたか。けいびの ミュータントよ、つかまえろ！" },
				},
				Win = "この 力…にげるなら いまだ！",
			},
			{
				Title = "研究所の ろうか",
				Stage = "lab",
				Foes = { { Job = "magnet", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "まて！ ここから 先へは 行かせない！" },
					{ Who = ME, Text = "どいてくれ。きみと たたかう 理由は ないんだ！" },
				},
				Win = "出口は この 先の 温室だ！",
			},
			{
				Title = "ガラスの 温室",
				Stage = "lab",
				Foes = { { Job = "plant", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "プラント", Text = "だれ？ わたしの ツタに さわったら ゆるさないから！" },
					{ Who = ME, Text = "おちついて！ ぼくも ここから にげたいだけなんだ！" },
				},
				Win = "プラント「…あなた、わるい人じゃ ないのね。いっしょに 行くわ！」",
			},
			{
				Title = "夜の ビルの 上",
				Stage = "roof",
				Foes = { { Job = "volt", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "Dr.ヌルさまの めいれいだ。にがさないぞ！" },
					{ Who = "プラント", Text = "はやい あいてよ！ よく 見て！" },
				},
				Win = "街の 下に ひみつの 道が あるみたい。",
			},
			{
				Title = "ちかの 通路",
				Stage = "mine",
				Foes = { { Job = "ice", Skill = 0.2, Stocks = 1 }, { Job = "slime", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "ふたりで かかれ！ 実験体を とりかえすのだ！" },
					{ Who = ME, Text = "ふたりでも まけない！" },
				},
				Win = "ずっと 奥から ゴゴゴ…と 音が する。",
			},
			{
				Title = "かぜの 塔",
				Stage = "roof",
				Foes = { { Job = "wind", Skill = 0.25, Stocks = 2 } },
				Lines = {
					{ Who = "ウインド兵", Text = "この 先は ヌル研究所の 本部だ。ふきとばしてやる！" },
					{ Who = ME, Text = "おれの ツメは かぜより 速い！" },
				},
				Win = "本部の まえに 大きな 岩の 門番が いる…",
			},
			{
				Title = "岩の 門番",
				Stage = "mine",
				Foes = { { Job = "rock", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "ロック", Text = "ここを 通りたければ、おれを たおして いけ。" },
					{ Who = DR, Text = "ロックよ、その 実験体を つぶせ！" },
					{ Who = ME, Text = "きみも あやつられて いるんだろ？ 目を さませ！" },
				},
				Win = "ロック「…目が さめた。ヌルの 好きには させん。力を かそう」",
			},
		},
	},
	{
		Id = "flame",
		Title = "フレイム編",
		Sub = "ほのおの はんぎゃく",
		Unlock = { [3] = "ice", [7] = "volt" },
		Stages = {
			{
				Title = "もえる 実験室",
				Stage = "lab",
				Foes = { { Job = "beast", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "あつい…体が もえてる！ でも くるしくない！" },
					{ Who = DR, Text = "フレイム実験体が ぼうそうした！ しずめろ！" },
				},
				Win = "この ほのおで ヌルの 計画を もやしてやる！",
			},
			{
				Title = "けむりの 中",
				Stage = "lab",
				Foes = { { Job = "slime", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "スライム兵", Text = "ベトベトで ほのおを けしてやる～！" },
					{ Who = ME, Text = "やってみろ！" },
				},
				Win = "つめたい 風が ふいてくる…れいとう室だ。",
			},
			{
				Title = "れいとう室",
				Stage = "mine",
				Foes = { { Job = "ice", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "アイス", Text = "ほのおの 子？ ここは わたしの へや。とけるのは あなたよ。" },
					{ Who = ME, Text = "こおりと ほのお、しょうぶだ！" },
				},
				Win = "アイス「あつい 人ね…きらいじゃ ないわ。わたしも 手を かす」",
			},
			{
				Title = "火花の 屋上",
				Stage = "roof",
				Foes = { { Job = "magnet", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "にげても むだだ。ひきよせて やる！" },
					{ Who = "アイス", Text = "ひきよせられたら すぐ こうげきよ！" },
				},
				Win = "空に いなずまが 走った…",
			},
			{
				Title = "うちすてられた 工場",
				Stage = "mine",
				Foes = { { Job = "plant", Skill = 0.2, Stocks = 1 }, { Job = "wind", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "ふたりがかりで おさえこめ！" },
					{ Who = ME, Text = "まとめて もやして やる！" },
				},
				Win = "工場の 屋上から ビリビリ 音が する。",
			},
			{
				Title = "らいうんの 中",
				Stage = "roof",
				Foes = { { Job = "rock", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ロック兵", Text = "おもい 一発を くらえ！" },
					{ Who = ME, Text = "おそい おそい！" },
				},
				Win = "いなずまの 中から だれかが 来る！",
			},
			{
				Title = "いなずまの 王",
				Stage = "roof",
				Foes = { { Job = "volt", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "ボルト", Text = "おれは ヌル研究所 さいそくの ミュータント。ついて こられるか？" },
					{ Who = ME, Text = "ほのおは かみなりにも まけない！" },
				},
				Win = "ボルト「…まけたよ。おまえ、本当に 速いな。おれも なかまに 入れてくれ」",
			},
		},
	},
	{
		Id = "magnet",
		Title = "マグネット編",
		Sub = "じかいの けつい",
		Unlock = { [3] = "slime", [7] = "wind" },
		Stages = {
			{
				Title = "じりょくの めざめ",
				Stage = "lab",
				Foes = { { Job = "rock", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "鉄が ぜんぶ 手に すいついてくる…！" },
					{ Who = DR, Text = "マグネット実験体、おとなしく ケースに もどれ！" },
				},
				Win = "引きよせて、はじきとばす…これが ぼくの 力！",
			},
			{
				Title = "ベルトコンベア",
				Stage = "mine",
				Foes = { { Job = "volt", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "でんきで じりょくを くるわせてやる！" },
					{ Who = ME, Text = "くるうのは そっちだ！" },
				},
				Win = "ゆかが ぬるぬる している…？",
			},
			{
				Title = "ぬるぬる タンク",
				Stage = "lab",
				Foes = { { Job = "slime", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "スライム", Text = "ぷるるん！ ここは ぼくの タンクだよ。かえって かえって～！" },
					{ Who = ME, Text = "きみも ここに とじこめられて いるの？" },
				},
				Win = "スライム「やっと 外に 出られる！ ぼくも いっしょに 行く～！」",
			},
			{
				Title = "ネオンの 屋上",
				Stage = "roof",
				Foes = { { Job = "beast", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ビースト兵", Text = "ツメで ひっかいて やる！" },
					{ Who = "スライム", Text = "ちかづいて きたら はじきとばそ～！" },
				},
				Win = "どこかで 風が うなっている…",
			},
			{
				Title = "こわれた 発電所",
				Stage = "mine",
				Foes = { { Job = "flame", Skill = 0.2, Stocks = 1 }, { Job = "ice", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "ほのおと こおりの コンビだ。のがれられまい！" },
					{ Who = ME, Text = "ふたりとも 引きよせて まとめて はじく！" },
				},
				Win = "上へ…あらしの 中心へ むかおう。",
			},
			{
				Title = "あらしの まえ",
				Stage = "roof",
				Foes = { { Job = "plant", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "プラント兵", Text = "ツタで つかまえて あげる！" },
					{ Who = ME, Text = "引っぱりあいなら まけない！" },
				},
				Win = "空が うずを まいている！",
			},
			{
				Title = "テンペスト",
				Stage = "roof",
				Foes = { { Job = "wind", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "ウインド", Text = "この あらしは わたしが おこしている。じりょくで とめられる？" },
					{ Who = DR, Text = "ウインド、すべて ふきとばせ！" },
					{ Who = ME, Text = "あらしの 中心を 引きよせる！" },
				},
				Win = "ウインド「…しずかな 風が もどった。ありがとう。わたしも なかまよ」",
			},
		},
	},
	{
		Id = "galaxy",
		Title = "ギャラクシー編",
		Sub = "星くずの めざめ",
		Gacha = true,
		Unlock = {},
		Bonus = { [3] = 60, [7] = 150 },
		Stages = {
			{
				Title = "星を よぶ 実験",
				Stage = "lab",
				Foes = { { Job = "magnet", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "体の 中で 星が まわってる…これが ぼくの 変異？" },
					{ Who = DR, Text = "うちゅうの 力を やどした 実験体か。すばらしい！ はなすな、マグネ兵！" },
				},
				Win = "この 力なら どこへでも とんで いける！",
			},
			{
				Title = "むじゅうりょく ブロック",
				Stage = "lab",
				Foes = { { Job = "wind", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ウィンド兵", Text = "ふわふわ 浮いても 風で ふきとばして やる！" },
					{ Who = ME, Text = "風より 速く 空を かけるさ！" },
				},
				Win = "上の 階で 星の 光が もれてる…",
			},
			{
				Title = "天体ドーム",
				Stage = "roof",
				Foes = { { Job = "ice", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "アイス", Text = "ここは 星を 見る へや。かってに 入る 子は こおらせるわ。" },
					{ Who = ME, Text = "ぼくも 星が すきなんだ。たたかいたく ないけど…！" },
				},
				Win = "アイス「星が すきな 人に わるい人は いないわね。道を あけるわ」",
			},
			{
				Title = "いん石の 雨",
				Stage = "roof",
				Foes = { { Job = "rock", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "ロック兵", Text = "いん石なんか おれの 岩で はじき かえす！" },
					{ Who = ME, Text = "なら もっと 大きい 星を おとそうか！" },
				},
				Win = "ドームの 下に ひみつの ゲートが ある…",
			},
			{
				Title = "うちゅうゲート",
				Stage = "mine",
				Foes = { { Job = "volt", Skill = 0.2, Stocks = 1 }, { Job = "slime", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "ゲートを ひらけば うちゅうの 力は わしの もの。じゃまさせるな！" },
					{ Who = ME, Text = "その 力は だれの ものでも ない！" },
				},
				Win = "ゲートの 先から つめたい かげが のびて くる…",
			},
			{
				Title = "まっくらな 回ろう",
				Stage = "mine",
				Foes = { { Job = "beast", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ビースト兵", Text = "くらやみは おれの なわばりだ！" },
					{ Who = ME, Text = "星の 光で てらして やる！" },
				},
				Win = "かげの 中から もう ひとりの ★5 が あらわれた！",
			},
			{
				Title = "星と かげ",
				Stage = "roof",
				Foes = { { Job = "shadow", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "シャドウ", Text = "光の ミュータントか。おまえが いると おれの かげが うすくなる。" },
					{ Who = ME, Text = "光と かげは いっしょに あるものさ。しょうぶだ！" },
				},
				Win = "シャドウ「…いい 光だ。ヌルを とめるまで、となりで 見ていてやる」",
			},
		},
	},
	{
		Id = "shadow",
		Title = "シャドウ編",
		Sub = "かげの しんじつ",
		Gacha = true,
		Unlock = {},
		Bonus = { [3] = 60, [7] = 150 },
		Stages = {
			{
				Title = "かげから 生まれた",
				Stage = "lab",
				Foes = { { Job = "slime", Skill = 0.12, Stocks = 1 } },
				Lines = {
					{ Who = ME, Text = "…おれの かげが、かってに うごく。" },
					{ Who = DR, Text = "かげの 実験体が にげたぞ！ ライトを つけろ！" },
				},
				Win = "ライトなど いらない。かげが 道を おしえて くれる。",
			},
			{
				Title = "まよなかの ろうか",
				Stage = "lab",
				Foes = { { Job = "volt", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = "ボルト兵", Text = "でんきで てらせば かげなんか きえるぜ！" },
					{ Who = ME, Text = "光が つよいほど かげも こくなる。" },
				},
				Win = "記録室に おれの ひみつが ある…",
			},
			{
				Title = "きろく室",
				Stage = "mine",
				Foes = { { Job = "plant", Skill = 0.18, Stocks = 1, Boss = true } },
				Lines = {
					{ Who = "プラント", Text = "ここの ファイルは わたしが まもってるの。かえって！" },
					{ Who = ME, Text = "おれが だれなのか、しるまでは かえれない。" },
				},
				Win = "プラント「…あなたも わすれさせられたのね。いっしょに しらべましょ」",
			},
			{
				Title = "けされた ファイル",
				Stage = "mine",
				Foes = { { Job = "magnet", Skill = 0.2, Stocks = 1 } },
				Lines = {
					{ Who = "マグネ兵", Text = "ファイルは わたさない！ ひきよせて とじこめる！" },
					{ Who = ME, Text = "かげは つかめないぞ。" },
				},
				Win = "ファイルには「実験体 No.0」…おれは さいしょの ミュータントだった。",
			},
			{
				Title = "かげの 町",
				Stage = "roof",
				Foes = { { Job = "flame", Skill = 0.2, Stocks = 1 }, { Job = "ice", Skill = 0.15, Stocks = 1 } },
				Lines = {
					{ Who = DR, Text = "No.0 め、思い出したか。もう いちど ねむらせて やる！" },
					{ Who = ME, Text = "もう だれにも あやつられない。" },
				},
				Win = "夜空に 星が ひとつ、こちらへ おちて くる…",
			},
			{
				Title = "あらしの 屋上",
				Stage = "roof",
				Foes = { { Job = "wind", Skill = 0.22, Stocks = 2 } },
				Lines = {
					{ Who = "ウィンド兵", Text = "かげごと ふきとばして やる！" },
					{ Who = ME, Text = "かげは 風では きえない。" },
				},
				Win = "星の 光を まとった ミュータントが まっている。",
			},
			{
				Title = "かげと 星",
				Stage = "roof",
				Foes = { { Job = "galaxy", Skill = 0.3, Stocks = 2, Boss = true } },
				Lines = {
					{ Who = "ギャラクシー", Text = "きみが No.0？ ヌルの 計画を しってるなら、ぼくに 力を 見せて！" },
					{ Who = ME, Text = "いいだろう。かげの 力、見せて やる。" },
				},
				Win = "ギャラクシー「すごい…！ きみと いっしょなら ヌルに かてる。行こう！」",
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
