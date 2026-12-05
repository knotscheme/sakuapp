-- お知らせ・ダイヤショップ・ガチャの設定（コードの中身はサーバーだけ：ServerScriptService の Codes）
local Monsters = require(script.Parent.Monsters)
local Shop = {
	-- 新しいバージョンを出したら VERSION を上げて NOTES を書きかえる（入ったときに1回だけお知らせが出る）
	VERSION = "1.3.0",
	NOTES = {
		{ ic = "Icon/fountain", t = "噴水ルーレット登場！噴水に近づいて「回す」。1回100コイン・10分ごとに10回まで。1%で限定モンスター「噴水の歌姫ルリア」" },
		{ ic = "Icon/ticket_shinryu", t = "新イベントガチャ「神竜祭」登場！目玉は天焔皇竜ヴォルカイザーと竜姫アリシア" },
		{ ic = "Icon/tree", t = "ミッドナイトガチャも引きつづき開催中（ガチャ画面の上のタブで切りかえ）" },
		{ ic = "Icon/book", t = "ステータス・編成画面をリニューアル（おすすめ編成・くわしいステータス）" },
		{ ic = "Icon/eggs", t = "ふつうの敵もたまごを落とすように。ボスはレアなたまごが出やすい" },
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
	-- イベントガチャ（ガチャ画面の上のタブで切りかえ）。p＝確率（%）。ORDER の順にタブが並ぶ
	-- key＝チケットの種類（d.tickets[key]）、ticket＝チケットのアイコン、min＝10回で確定するレア度（4＝ミシック以上）
	-- banner＝左のバナーに出すモンスター { プールの番号, 横(0〜1), 下の位置(0〜1), 大きさ倍率 }（前のものほど手前）
	ORDER = { "shinryu", "xmas" },
	GACHAS = {
		xmas = {
			key = "xmas",
			tab = "ミッドナイト",
			tag = "クリスマス限定",
			tagCol = "#ff6a6a",
			ticket = "Icon/ticket_xmas",
			bg = "GachaBg/bg", -- ガチャの背景（tools/xmas_items.py）
			name = "ミッドナイトガチャ",
			period = "12月26日 23:59 まで",
			cost = 200,
			cost10 = 2000,
			min = 4,
			pick = { 1 },
			banner = { { 1, 0.46, 0.98, 1.7 }, { 4, 0.32, 0.88, 1.3 }, { 5, 0.62, 0.88, 1.3 }, { 2, 0.14, 0.97, 1.3 }, { 3, 0.74, 0.96, 1.3 } },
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
		-- 神竜祭：目玉2体（各1%）＋限定3体＋既存のウルトラレア（合計3%）＋既存のレジェンド・ミシック（のこり。レジェンドはミシックの2倍出やすい）
		shinryu = {
			key = "shinryu",
			tab = "神竜祭",
			tag = "期間限定イベント",
			tagCol = "#ffb03a",
			ticket = "Icon/ticket_shinryu",
			bg = "GachaBg/shinryu", -- 空の神殿（assets/raw/gacha_shinryu_bg.jpg）
			name = "神竜祭",
			period = "1月12日 23:59 まで",
			cost = 200,
			cost10 = 2000,
			min = 4,
			pick = { 1, 2 },
			-- 目玉の2体を真ん中に大きく。限定は両はしに小さめ（ゴーレムは奥）
			banner = { { 1, 0.36, 1.0, 2 }, { 2, 0.64, 1.0, 2 }, { 3, 0.1, 0.99, 1.05 }, { 4, 0.9, 0.97, 1.1 }, { 5, 0.18, 0.78, 0.8 } },
			dim = 0.58, -- 背景を暗めにして、モンスターを目立たせる
			gold = true, -- タイトルを金色に
			newTag = true, -- 目玉の頭の上に「NEW」
			pool = {
				{ id = "sr_volkaiser", p = 1 },
				{ id = "sr_alicia", p = 1 },
				{ id = "sr_draco", p = 3 },
				{ id = "sr_wyvern", p = 3 },
				{ id = "sr_golem", p = 6 },
			},
			fillUltra = 3, -- 既存のウルトラレア（ur_）に合計 3%
			fill = true, -- のこりを既存のレジェンド・ミシックに
		},
	},
}

-- 神竜祭などの「既存のモンスター」の枠を、Monsters から作って pool のうしろに足す
local FUSION_ONLY = { chimera = true, unicorn = true }
for _, G in Shop.GACHAS do
	if G.fill or G.fillUltra then
		local used = 0
		for _, x in G.pool do
			used += x.p
		end
		G.nPick = #G.pool -- ここまでがイベントの目玉・限定（バナー・一覧の上に出す）
		local ur, lm = {}, {}
		for id, m in Monsters do
			if not (m.xm or m.boss or m.foe or m.sec or FUSION_ONLY[id]) then
				if m.r == "Ultra" then
					table.insert(ur, id)
				elseif G.fill and (m.r == "Legendary" or m.r == "Mythic") then
					table.insert(lm, id)
				end
			end
		end
		local byNo = function(a, b)
			return (Monsters[a].no or 0) < (Monsters[b].no or 0)
		end
		table.sort(ur, byNo)
		table.sort(lm, byNo)
		local pu = G.fillUltra or 0
		for _, id in ur do
			table.insert(G.pool, { id = id, p = math.floor(pu / #ur * 1000 + 0.5) / 1000 })
		end
		used += pu
		local w = 0
		for _, id in lm do
			w += if Monsters[id].r == "Legendary" then 2 else 1
		end
		for _, id in lm do
			local k = if Monsters[id].r == "Legendary" then 2 else 1
			table.insert(G.pool, { id = id, p = math.floor((100 - used) * k / w * 1000 + 0.5) / 1000 })
		end
	end
end
Shop.GACHA = Shop.GACHAS.xmas -- 古い呼び方（ミッドナイトガチャ）
return Shop
