-- レイド：曜日ごとの超大型ボスを、最大6人で倒す（日本時間で曜日・日付を決める）
-- 絵は Raid/<key>（上半身・幅500）。土曜は今週の5体から選べる（金曜の黄金竜はのぞく）
local Raid = {}

Raid.B = {
	sun = { n = "太陽の神獣ソルレオン", el = "Light", mat = "太陽のたてがみ", day = "日" },
	moon = { n = "月蝕の魔竜エクリプス", el = "Dark", mat = "月蝕のウロコ", day = "月" },
	lava = { n = "溶岩の巨人ヴォルカノス", el = "Fire", mat = "溶岩のコア", day = "火" },
	sea = { n = "深海の大海獣リヴァイアス", el = "Water", mat = "深海のヒレ", day = "水" },
	tree = { n = "森の古代樹ユグドラ", el = "Grass", mat = "古代樹の芽", day = "木" },
	gold = { n = "黄金竜ファフニール", el = nil, mat = "黄金のウロコ", day = "金", coin = 3 },
}
Raid.ORDER = { "sun", "moon", "lava", "sea", "tree", "gold" }
-- os.date の wday：1＝日曜 … 7＝土曜
Raid.DAYS = { "sun", "moon", "lava", "sea", "tree", "gold" }

Raid.MAX = 3 -- 1日に報酬をもらえる回数
Raid.TIME = 180 -- 制限時間（秒）
Raid.COUNT = 0.1 -- これ以上削ったら1回と数える（すぐ全滅・回線落ちは数えない）
-- クリアの報酬（失敗は削った割合×0.7）
Raid.REW = { gems = 150, coins = 20000, medals = 10, exp = 400, first = 500 }

-- 難易度：hp＝ボスのHP倍率、dm＝攻撃の強さ、rew＝報酬の倍率、mats＝素材の数、egg＝最低のたまご、first＝はじめてのクリアのダイヤ
-- ハードは最高WAVE30以上、ヘルはどれかのボスをハードでクリアすると解放。ヘルは毎回HP満タン（前回の続きはなし）
Raid.DIFF = {
	Normal = { n = "ノーマル", hp = 1, dm = 1, rew = 1, mats = { 2, 4 }, egg = "gold", eggStage = 10, first = 500, soul = 0.05, col = "#9aa0b8" },
	Hard = { n = "ハード", hp = 2.5, dm = 1.3, rew = 2, mats = { 3, 5 }, egg = "gold", eggStage = 14, first = 1000, soul = 0.08, col = "#ff8a6a", need = "最高WAVE 30 で解放" },
	Hell = { n = "ヘル", hp = 6, dm = 1.6, rew = 3.5, mats = { 4, 6 }, egg = "red", eggStage = 18, first = 2000, soul = 0.15, col = "#c060ff", need = "どれかのボスをハードでクリアで解放", reset = true },
}
Raid.DORDER = { "Normal", "Hard", "Hell" }
-- 残りHP・はじめてのクリアを覚えるキー（ノーマルはボスの名前だけ。前からのセーブと同じ）
function Raid.key(k: string, diff: string?): string
	if not diff or diff == "Normal" then
		return k
	end
	return k .. ":" .. diff
end

-- 回数の追加：ダイヤで1回ずつ（1日 max 回まで）
Raid.BUY = { gems = 50, max = 3 }

-- メダル交換所。lim＝月に交換できる数（nil は無制限）。mat＝ボス素材（どのボスか選ぶ）
Raid.SHOP = {
	{ id = "egg_gold", n = "金のたまご", ic = "Misc/egg_gold", egg = "gold", cost = 60, lim = 5 },
	{ id = "egg_red", n = "赤のたまご", ic = "Misc/egg_red", egg = "red", cost = 150, lim = 2 },
	{ id = "tix", n = "神竜祭チケット", ic = "Icon/ticket_shinryu", tix = "shinryu", cost = 40, lim = 5 },
	{ id = "gems", n = "ダイヤ×100", ic = "Icon/gem", gems = 100, cost = 50, lim = 4 },
	{ id = "bait", n = "黄金の秘薬×3", ic = "Icon/bait_super", bait = "super", qty = 3, cost = 10 },
	{ id = "coin", n = "コイン×50,000", ic = "Icon/coin", coins = 50000, cost = 15 },
	{ id = "mat", n = "ボス素材×1（選べる）", ic = "Icon/medal_raid", mat = true, cost = 8 },
	{ id = "book", n = "レイド限定の本（選べる）", ic = "Icon/book_raid_sun", book = true, cost = 150, mats = 15 },
	{ id = "chr", n = "レイド限定キャラ（選べる）", ic = "Mon/rd_sun", chr = true, cost = 300, mats = 30, souls = 1 },
}
-- レイド限定の本：G.BOOKS の "raid_<ボス>"。メダル交換所で メダル150＋そのボスの素材15 と交換（1冊ずつ）
function Raid.bookKey(k: string): string
	return "raid_" .. k
end
-- レイド限定キャラ：Monsters の "rd_<ボス>"。メダル300＋素材30＋ボスの魂1 と交換（1人1体）
function Raid.chrKey(k: string): string
	return "rd_" .. k
end
-- 限界突破：ボスの魂1＋素材10 でランク+1（ランク1→6 まで。ランクごとに攻撃力×1.25）
Raid.LB = { max = 6, souls = 1, mats = 10 }

-- 貢献ポイント（ランキング「レイド貢献」）：削ったHPのうち自分の分×1000×難易度の報酬倍率、クリアで＋50×報酬倍率
Raid.PT = { per = 1000, clear = 50 }

-- 日本時間の曜日（1〜7）と日付（"2026-12-05"）
function Raid.today(t: number?): (number, string)
	local d = os.date("!*t", (t or os.time()) + 9 * 3600)
	return d.wday, string.format("%04d-%02d-%02d", d.year, d.month, d.day)
end

-- 今日戦えるボス（土曜は5体から選ぶ）
function Raid.todayList(t: number?): { string }
	local wd = Raid.today(t)
	if wd == 7 then
		return { "sun", "moon", "lava", "sea", "tree" }
	end
	return { Raid.DAYS[wd] }
end

function Raid.isToday(k: string, t: number?): boolean
	return table.find(Raid.todayList(t), k) ~= nil
end

-- セーブデータの d.raid（日付が変わったら回数と残りHPをリセット）
-- { day, n＝今日の挑戦回数, hp＝{ [key]＝残りHPの割合 }, first＝{ [key]＝true }, medals, mat＝{ [key]＝個数 } }
function Raid.fix(d, t: number?)
	local r = d.raid
	if type(r) ~= "table" then
		r = { n = 0, hp = {}, first = {}, medals = 0, mat = {} }
		d.raid = r
	end
	r.hp = r.hp or {}
	r.first = r.first or {}
	r.mat = r.mat or {}
	r.medals = r.medals or 0
	r.soul = r.soul or {} -- ボスの魂（限定キャラの交換に使う）
	local _, day = Raid.today(t)
	if r.day ~= day then
		r.day = day
		r.n = 0
		r.bought = 0
		r.hp = {}
	end
	r.bought = r.bought or 0
	-- 交換所の月の上限（月が変わったら数えなおす）
	local m = string.sub(day, 1, 7)
	if type(r.shop) ~= "table" or r.shop.m ~= m then
		r.shop = { m = m, c = {} }
	end
	return r
end

-- 今日あと何回挑めるか
function Raid.left(r): number
	return math.max(0, Raid.MAX + (r.bought or 0) - (r.n or 0))
end

-- その難易度に挑めるか（できないときは理由）。bestW＝最高WAVE
function Raid.unlocked(r, diff: string, bestW: number): string?
	if diff == "Hard" and bestW < 30 then
		return Raid.DIFF.Hard.need
	end
	if diff == "Hell" then
		for kk in r.first or {} do
			if string.find(kk, ":Hard$") or string.find(kk, ":Hell$") then
				return nil
			end
		end
		return Raid.DIFF.Hell.need
	end
	return nil
end

-- 弱点：このボスに強い属性（黄金竜は弱点なし）
function Raid.weak(k: string, BEAT): string?
	local el = Raid.B[k] and Raid.B[k].el
	if not el then
		return nil
	end
	for a, b in BEAT do
		if b == el then
			return a
		end
	end
	return nil
end

return Raid
