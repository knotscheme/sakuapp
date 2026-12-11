-- お知らせ・ダイヤショップ・ガチャの設定（コードの中身はサーバーだけ：ServerScriptService の Codes）
local Monsters = require(script.Parent.Monsters)
local Shop = {
	-- 新しいバージョンを出したら VERSION を上げて NOTES を書きかえる（入ったときに1回だけお知らせが出る）
	VERSION = "1.5.1",
	NOTES = {
		{ ic = "Icon/pass_vip", t = "ショップ登場！街の右上の「ショップ」から。ダイヤ・お得パック・ゲームパス（VIP・孵化スピード2倍・ラッキー）" },
		{ ic = "Icon/pack_xmas26", t = "12月31日まで「クリスマス限定パック」：このパックだけの色違いの聖夜竜ノエル" },
		{ ic = "Icon/ticket_any", t = "新しい「共通ガチャチケット」：どのガチャでも使える。クエストや実績の大きな報酬がこのチケットに" },
		{ ic = "Icon/gem", t = "ガチャに天井！ 引いた回数がガチャポイントになり、100ポイントで目玉と交換できる" },
		{ ic = "Icon/ticket_meikai", t = "新ガチャ「冥界祭」：冥王ハデス・地獄の番犬ケルベロスが登場！（闇属性）" },
		{ ic = "Icon/ticket_otogi", t = "新ガチャ「おとぎの国」：ワンダーアリス・硝子靴の姫シンデレラが登場！（光属性）" },
		{ ic = "Icon/book_origin", t = "伝説のテイマーの物語：プロローグ・キャラ作成・記憶のかけら（章ボスで7つ集めると始原の魔導書）" },
		{ ic = "Icon/fountain", t = "噴水ルーレット・神竜祭・ミッドナイトガチャも開催中" },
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
	ORDER = { "shinryu", "meikai", "otogi", "xmas" },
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
		-- 冥界祭（闇）：目玉2体（各1%）＋限定3体＋既存の闇のウルトラ（合計3%）＋既存の闇のレジェンド・ミシック（のこり）
		meikai = {
			key = "meikai",
			tab = "冥界祭",
			tag = "期間限定イベント",
			tagCol = "#a86aff",
			ticket = "Icon/ticket_meikai",
			bg = "GachaBg/meikai", -- 冥界の門（assets/raw/meikai/bg.png）
			name = "冥界祭",
			period = "1月31日 23:59 まで",
			cost = 200,
			cost10 = 2000,
			min = 4,
			pick = { 1, 2 },
			banner = { { 1, 0.36, 1.0, 2 }, { 2, 0.64, 1.0, 2 }, { 3, 0.1, 0.99, 1.05 }, { 4, 0.9, 0.97, 1.1 }, { 5, 0.18, 0.78, 0.8 } },
			dim = 0.5,
			gold = true,
			newTag = true,
			el = "Dark", -- 既存のモンスターはこの属性だけ
			pool = {
				{ id = "mk_hades", p = 1 },
				{ id = "mk_cerberus", p = 1 },
				{ id = "mk_reaper", p = 3 },
				{ id = "mk_skull", p = 3 },
				{ id = "mk_charon", p = 6 },
			},
			fillUltra = 3,
			fill = true,
		},
		-- おとぎの国（光）：同じしくみ
		otogi = {
			key = "otogi",
			tab = "おとぎの国",
			tag = "期間限定イベント",
			tagCol = "#ff8ac8",
			ticket = "Icon/ticket_otogi",
			bg = "GachaBg/otogi", -- 絵本の城（assets/raw/otogi/bg.jpg）
			name = "おとぎの国",
			period = "1月31日 23:59 まで",
			cost = 200,
			cost10 = 2000,
			min = 4,
			pick = { 1, 2 },
			banner = { { 1, 0.42, 1.04, 2.7, 345 }, { 2, 0.72, 0.99, 1.3 }, { 3, 0.1, 0.99, 1.05 }, { 4, 0.91, 0.97, 1.0 }, { 5, 0.18, 0.78, 0.8 } }, -- アリスが主役：まん中に大きく（5番目＝大きさの上限）
			dim = 0.4,
			gold = true,
			newTag = true,
			el = "Light",
			pool = {
				{ id = "og_alice", p = 1 },
				{ id = "og_cinderella", p = 1 },
				{ id = "og_rabbit", p = 3 },
				{ id = "og_cheshire", p = 3 },
				{ id = "og_pumpkin", p = 6 },
			},
			fillUltra = 3,
			fill = true,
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
			if not (m.xm or m.boss or m.foe or m.sec or FUSION_ONLY[id]) and (not G.el or m.el == G.el) then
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
Shop.PITY = 100 -- 天井：このガチャを100回引くと、目玉（pick）から1体えらんで交換できる（ポイントはガチャごと）
Shop.GACHA = Shop.GACHAS.xmas -- 古い呼び方（ミッドナイトガチャ）

-- ゲームパス（一度買うとずっと効く）：id＝Creator Hub で作った「パス」の番号（0 のあいだは「準備中」）、rb＝値段（表示用）
Shop.PASSES = {
	{ key = "vip", id = 2109775961, rb = 399, n = "VIP", ic = "Icon/pass_vip", col = "#ffd84a", d = { "バトルのコインと経験値が2倍", "放置報酬が2倍、ためられる時間が+12時間", "名前の横にVIPマーク" } },
	{ key = "hatch", id = 2109811991, rb = 249, n = "孵化スピード2倍", ic = "Icon/pass_hatch", col = "#7fe0a0", d = { "孵化器が2つ増える（3つ → 5つ）", "たまごが半分の時間で孵る（虹 6時間 → 3時間）" } },
	{ key = "luck", id = 2109632078, rb = 199, n = "ラッキー", ic = "Icon/pass_luck", col = "#8fc8ff", d = { "色違いが出る確率が2倍（ガチャ・たまご・噴水）", "ふつうの敵がたまごを落とす確率が2倍" } },
}
-- お得パック：pass＝ゲームパスとして売る（1人1回。持っていて未受け取りなら中身を渡す）、なければ開発者製品。once＝1人1回まで、till＝日本時間のこの日まで売る（なければずっと）
-- 中身：gems・any（共通チケット）・tix（{ 種類 = 枚数 }）・eggs（{ ランク, 個数 }）・mon（{ id, shiny }：このパックだけの限定）
Shop.PACKS = {
	{
		key = "starter",
		id = 2111553045,
		pass = true,
		rb = 99,
		n = "スターターパック",
		tag = "1回だけ",
		once = true,
		gems = 1000,
		any = 5,
		eggs = { { "rainbow", 1 } },
		ic = "Icon/pack_starter",
	},
	{
		key = "xmas26",
		id = 2110913050,
		pass = true,
		rb = 499,
		n = "クリスマス限定パック",
		tag = "12月31日まで・1回だけ",
		once = true,
		till = "2026-12-31",
		gems = 3000,
		any = 10,
		eggs = { { "rainbow", 2 } },
		mon = { id = "xm_noel", shiny = true },
		ic = "Icon/pack_xmas26",
	},
}
-- 中身の文字の並び（「ダイヤ1,000」「共通チケット×5」…）
function Shop.packLines(p): { string }
	local t = {}
	if p.mon then
		table.insert(t, "限定：色違いの" .. ((Monsters[p.mon.id] and Monsters[p.mon.id].n) or p.mon.id))
	end
	if p.gems then
		table.insert(t, "ダイヤ" .. p.gems)
	end
	if p.any then
		table.insert(t, "共通ガチャチケット×" .. p.any)
	end
	local EN = { white = "白", silver = "銀", gold = "金", red = "赤", pink = "ピンク", rainbow = "虹" }
	for _, e in p.eggs or {} do
		table.insert(t, (EN[e[1]] or e[1]) .. "のたまご×" .. e[2])
	end
	return t
end
-- お得度：中身（ダイヤ＋チケット1枚＝ダイヤ200）を、いちばんお得なダイヤパックの値段で買った場合と比べて何倍か（たまご・限定モンスターは数えない）
function Shop.packValue(p): number
	local rate = 0
	for _, g in Shop.GEM_PACKS do
		rate = math.max(rate, (g.gems + g.bonus) / g.rb)
	end
	local v = (p.gems or 0) + (p.any or 0) * 200
	for _, n in p.tix or {} do
		v += n * 200
	end
	if rate <= 0 or (p.rb or 0) <= 0 then
		return 0
	end
	return math.floor(v / (p.rb * rate) * 10) / 10
end
-- いま売っているか（期限）。日本時間の日付で比べる
function Shop.packOpen(p): boolean
	if not p.till then
		return true
	end
	return (os.date("!%Y-%m-%d", os.time() + 9 * 3600) :: string) <= p.till
end

function Shop.has(d, key: string): boolean
	return d ~= nil and type(d.pass) == "table" and d.pass[key] == true
end
-- コミュニティ（グループ）の参加特典：参加していれば1人1回
Shop.GROUP = { id = 465557994, gems = 300, any = 1, eggs = { { "rainbow", 1 } } }

return Shop
