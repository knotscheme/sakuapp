-- お知らせ・ダイヤショップ・ガチャの設定（コードの中身はサーバーだけ：ServerScriptService の Codes）
return {
	-- 新しいバージョンを出したら VERSION を上げて NOTES を書きかえる（入ったときに1回だけお知らせが出る）
	VERSION = "1.1.0",
	NOTES = {
		"🎄 クリスマス限定「ミッドナイトガチャ」登場！（12月26日まで）",
		"💎 ダイヤショップをオープン",
		"🎁 コード入力（イベント → コード入力）",
		"✨ 技・奥義のエフェクトを描きおこしに一新",
		"🥚 たまごの孵化演出を一新",
	},
	-- ダイヤのパック：id＝Creator Hub で作った「開発者製品」の番号（0 のあいだは「準備中」）、rb＝その値段（Robux・表示用）
	GEM_PACKS = {
		{ id = 3739499222, gems = 100, bonus = 0, rb = 25 },
		{ id = 3739499595, gems = 500, bonus = 50, rb = 120 },
		{ id = 3739499742, gems = 1000, bonus = 200, rb = 240 },
		{ id = 3739500051, gems = 2000, bonus = 500, rb = 480 },
		{ id = 3739500451, gems = 5000, bonus = 1500, rb = 1150 },
		{ id = 3739500652, gems = 10000, bonus = 4000, rb = 2300, best = true },
	},
	-- ミッドナイトガチャ（クリスマス限定）。p＝確率（%）。10回はミシック以上が1体確定。最後の3体はシークレット
	GACHA = {
		key = "xmas",
		bg = "GachaBg/bg", -- ガチャの背景（tools/xmas_items.py）
		name = "ミッドナイトガチャ",
		period = "12月26日 23:59 まで",
		cost = 200,
		cost10 = 2000,
		pool = {
			{ id = "xm_noel", p = 3 },
			{ id = "xm_reindeer", p = 8 },
			{ id = "xm_mimic", p = 8 },
			{ id = "xm_candle", p = 39.75 },
			{ id = "xm_tree", p = 39.75 },
			{ id = "xm_lilith", p = 0.5 },
			{ id = "xm_nocturne", p = 0.5 },
			{ id = "xm_phoenix", p = 0.5 },
		},
	},
}
