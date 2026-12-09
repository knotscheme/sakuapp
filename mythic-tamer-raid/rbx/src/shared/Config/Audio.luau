-- BGM と効果音（Roblox に公開されている音だけを使う）
-- ・効果音は Roblox のクライアントに最初から入っている音（rbxasset://sounds/…）。どのゲームでも必ず鳴る
-- ・BGM は Creator Store の公開オーディオの ID。場面ごとに候補を並べ、読めなかったら次の候補を試す（全部だめなら無音）
--   差しかえ方：Studio の「ツールボックス」→「オーディオ」で探す → 右クリック「アセットIDをコピー」→ 下の表の先頭に入れる
--   （作者が Roblox や APM Music の曲は、だれでも使える）
-- 季節：「xmas」＝クリスマス、「normal」＝ふだん（街の曲が変わる）
local SEASON = "xmas"

return {
	bgmVolume = 0.15,
	sfxVolume = 0.8,
	-- 管理者イベント（落とし物の雨）の街で流す曲の候補：{ 管理者画面のボタンの名前, 公開オーディオの ID }。先頭がはじめにえらばれている
	-- 管理者画面でえらぶ（「試聴（自分だけ）」で聞ける）。ここにない曲は管理者画面の「曲のID」に入れれば流せる
	partySongs = {
		{ "Euphoric Trance", 115941832347137 },
		{ "Ethereal Trance", 76280854344377 },
		{ "Trance Machine", 1844770115 },
		{ "Crab Rave", 5410086218 },
		{ "Edm Festival", 1847692872 },
		{ "Party Hype", 1847444965 },
		{ "Stadium Rave", 1846368080 },
		{ "Big Room Build", 1837663865 },
		{ "Rave!", 1840321644 },
		{ "Eurobeat", 1840321601 },
		{ "Rave Nation", 140519354431073 },
		{ "Big Room?", 107696114937133 },
		{ "Light Up Night", 102534983754242 },
		{ "Techno Rave", 125418384596720 },
		{ "J-Pop Neon", 85591947516379 },
	},
	bgm = {
		-- 街：季節で切りかえ（tools/season.py が上の SEASON を書きかえる）
		town = if SEASON == "xmas" then { 110576190791124, 9047876673, 9045862826, 5798034500 } -- クリスマス：「Jingle Bells (Epic Reimagining)」
			else { 9047876673, 9045862826, 5798034500 }, -- ふだん：明るい冒険
		battle = { 1837222909, 1837222935, 1836102180, 1837301451 }, -- ダンジョン：APM「Heroic Battle」（勇ましいオーケストラ）。読めなければ次へ
		boss = { 1837301451, 6395361059, 1837222935 }, -- ボス（WAVE 5）：APM「Epic Battle Simulator」
		xmas = { 124107170090653, 107050079518088, 79533409637944, 1837222909 }, -- 聖夜の雪原：「Christmas Battle Plan (Epic Film Score)」→「Epic Christmas Lights Rising」→「Orchestral Christmas Epic」
		-- 管理者イベント（落とし物の雨）の街：管理者画面でえらんだ1曲を、イベントのあいだくり返す（partySongs の番号＝party1..3）
		party1 = { 115941832347137, 1844770115 }, -- 「Euphoric, Uplifting Trance H」（読めなければ Trance Machine）
		party2 = { 76280854344377, 1844770115 }, -- 「Ethereal Uplifting Trance Sky」
		party3 = { 1844770115, 115941832347137 }, -- APM「Trance Machine」
		xmasBoss = { 132752951295202, 76960828114989, 1837301451 }, -- 聖夜の雪原のボス：「Christmas Tyranny (Epic Film Score)」→「Carols of Lightning」
	},
	sfx = {
		click = { "rbxasset://sounds/electronicpingshort.wav", 0.35, 1.6 }, -- { 音, 音量, 速さ }
		hit = { "rbxasset://sounds/swordslash.wav", 0.25, 1.3 },
		crit = { "rbxasset://sounds/swordlunge.wav", 0.5, 1.1 },
		skill = { "rbxasset://sounds/unsheath.wav", 0.5, 1 },
		ougi = { "rbxasset://sounds/Rocket shot.wav", 0.7, 0.8 },
		boom = { "rbxasset://sounds/collide.wav", 0.6, 0.9 },
		kill = { "rbxasset://sounds/action_jump_land.mp3", 0.45, 1.35 }, -- 倒したとき（ボタンの「ピッ」と同じ音だったので変えた）
		coin = { "rbxasset://sounds/electronicpingshort.wav", 0.4, 2.2 },
		hurt = { "rbxasset://sounds/collide.wav", 0.35, 1.4 },
		fanfare = { "rbxasset://sounds/electronicpingshort.wav", 0.6, 1.2 },
		wave = { "rbxasset://sounds/unsheath.wav", 0.6, 0.8 },
		jump = { "rbxasset://sounds/action_jump.mp3", 0.4, 1 },
		pin = { "rbxasset://sounds/electronicpingshort.wav", 1.0, 1.5 }, -- 拡声器の「ピン」（高い）
		pon = { "rbxasset://sounds/electronicpingshort.wav", 1.0, 1.12 }, -- 拡声器の「ポン」（低い）
		snowThrow = { "rbxasset://sounds/swordslash.wav", 0.35, 1.9 }, -- 雪合戦：雪玉を投げる「ヒュッ」
		snowHit = { "rbxasset://sounds/action_jump_land.mp3", 0.6, 1.25 }, -- 雪玉が当たる「ボフッ」
		snowFall = { "rbxasset://sounds/collide.wav", 0.4, 0.8 }, -- すべって転ぶ「ドテッ」
	},
}
