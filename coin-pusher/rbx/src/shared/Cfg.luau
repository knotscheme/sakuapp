--!strict
-- 小人になって 巨大コイン落とし！ の 数字をまとめた場所（サーバーとクライアントの両方で読む）
-- プレイヤーは 台の上に 立つ 小人。車くらいの コインを 「ドンッ！」で 手前の ふちへ 押し出す
-- ※ 賭けごとにしない：コインは 空から タダで 降ってくる。お金（Robux）で コインや 確率は 売らない
local Cfg = {}

-- 台の大きさ（スタッド）。奥(-Z)に 押し台と スタート台、手前(+Z)の ふちから 受け皿へ 落ちる
Cfg.Y0 = 20 -- 下の台の 上面の高さ
Cfg.W = 140 -- 台の内側の はば
Cfg.FRONT = 60 -- 下の台の 手前のふち（ここから落ちたら 回収）
Cfg.BACK_WALL = -40 -- 押し台の上にある 奥の壁の 前の面
Cfg.PUSH_H = 8 -- 押し台の 高さ
Cfg.PUSH_D = 84 -- 押し台の 奥行き
Cfg.PUSH_FRONT_IN = -10 -- 引いたときの 押し台の前の面
Cfg.PUSH_STROKE = 24 -- 押す長さ
Cfg.PUSH_SPEED = 6 -- 押す速さ（スタッド/秒）
Cfg.WALL_TOP = 96 -- 奥の壁（背面パネル）の 高さ
Cfg.GLASS_H = 46 -- 左右の ガラスの 高さ（台の上から）
Cfg.BALCONY_Y = 44 -- スタート台の 高さ（壁から 出っぱる）
Cfg.BALCONY_D = 10 -- スタート台の 出っぱり

Cfg.COIN_D = 12 -- コインの 直径（車くらい）
Cfg.COIN_T = 2.4 -- コインの 厚み
Cfg.COIN_DENS = 0.7
Cfg.MAX_COINS = 140 -- 台の上の 最大数（こえたら 一番古いのを その場で 回収）
Cfg.START_COINS = 95 -- サーバー開始時に 台に 並べておく数
Cfg.DROP_EVERY = 1.6 -- 空から 降ってくる 間かく（1人のとき）
Cfg.DROP_PER_PLAYER = 0.12 -- 1人 ふえるごとに 間かくを 何秒 ちぢめるか

-- 回収の分け方：さいごに 押した人 60% / 残りは その場の みんなで 山分け
Cfg.OWN_SHARE = 0.6
Cfg.TOUCH_KEEP = 12 -- 押してから 何秒まで 自分の手柄に なるか

-- 大なだれゲージ（いっぱいで 大なだれタイム）
Cfg.GAUGE_MAX = 100
Cfg.FEVER_TIME = 15
Cfg.FEVER_MUL = 2
Cfg.FEVER_RAIN = 34 -- 大なだれで 空から ふる コインの数
Cfg.FEVER_NUGGETS = 3 -- 大なだれで ふる 金のかたまり

-- 特別なもの（空から 降るときの 出かた。賭けではなく 景品の 出かた）
Cfg.KIND = {
	coin = { mul = 1, gauge = 1 },
	bar = { mul = 10, gauge = 5, chance = 0.04 }, -- 金の延べ棒
	orb = { mul = 3, gauge = 15, chance = 0.012, everyone = 25 }, -- にじ玉：みんなに ボーナス
	nugget = { mul = 25, gauge = 0 }, -- 大なだれで ふる 金のかたまり
	chest = { mul = 120, gauge = 25 }, -- 巨大な 宝箱（みんなで 押す）
}
Cfg.CHEST_EVERY = 150 -- 宝箱が 出る 間かく（秒）

-- ドンッ！（衝撃波で 前の コインを 押す）
function Cfg.pushCooldown(lv: number): number
	return math.max(0.45, 1.3 * 0.93 ^ lv)
end
function Cfg.pushPower(lv: number): number
	return 38 + lv * 4
end
function Cfg.pushRange(lv: number): number
	return 16 + lv * 1.5
end
function Cfg.walkSpeed(lv: number): number
	return 18 + lv * 1.2
end

-- 強化
Cfg.UP = {
	pw = { name = "ドンッ！の強さ", base = 40, grow = 1.55, max = 30 },
	rg = { name = "ドンッ！の広さ", base = 60, grow = 1.6, max = 20 },
	sp = { name = "足の速さ", base = 80, grow = 1.75, max = 15 },
	cv = { name = "コインみがき", base = 70, grow = 1.7, max = 60 },
}

function Cfg.cost(k: string, lv: number): number
	local u = Cfg.UP[k]
	return math.floor(u.base * u.grow ^ lv + 0.5)
end

-- コイン1枚の 価値
function Cfg.value(cv: number, rb: number): number
	return (1 + cv) * (1 + 0.5 * rb)
end

-- 転生に必要な コイン
function Cfg.rebirthNeed(rb: number): number
	return 20000 * (rb + 1) ^ 2
end

-- 3けたごとに カンマ
function Cfg.fmt(n: number): string
	n = math.floor(n)
	if n >= 1e12 then
		return string.format("%.2f兆", n / 1e12)
	elseif n >= 1e8 then
		return string.format("%.2f億", n / 1e8)
	end
	local s = tostring(n)
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return out
end

return Cfg
