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
	local _, day = Raid.today(t)
	if r.day ~= day then
		r.day = day
		r.n = 0
		r.hp = {}
	end
	return r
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
