--!strict
-- みんなで巨大コイン落とし！ の 数字をまとめた場所（サーバーとクライアントの両方で読む）
-- ※ 賭けごとにしないため：コインは「落とすのはタダ」。お金（Robux）でコインや確率は売らない。
local Cfg = {}

-- 台の大きさ（スタッド）。手前(+Z)にプレイヤー。手前から奥の押し台へ 飛ばし、手前のふちから 受け皿へ 落ちる
Cfg.Y0 = 12 -- 下の台の 上面の高さ
Cfg.W = 56 -- 台の内側の はば
Cfg.FRONT = 20 -- 下の台の 手前のふち（ここから落ちたら 回収）
Cfg.BACK_WALL = -12 -- 押し台の上にある 奥の壁の 前の面
Cfg.PUSH_H = 4 -- 押し台の 高さ
Cfg.PUSH_D = 24 -- 押し台の 奥行き
Cfg.PUSH_FRONT_IN = -4 -- 引いたときの 押し台の前の面
Cfg.PUSH_STROKE = 8 -- 押す長さ
Cfg.PUSH_SPEED = 5 -- 押す速さ（スタッド/秒）
-- 手前の 発射台から 奥へ 山なりに 飛ばして、押し台の上に 落とす
Cfg.DROP_Z = -8 -- 落ちる 奥行き（押し台の上）
Cfg.LAUNCH_Y = 15.5 -- 発射口の 高さ
Cfg.LAUNCH_Z = 23 -- 発射口の 奥行き（受け皿の 上）
Cfg.FLIGHT = 0.85 -- 飛ぶ 時間（秒）
Cfg.WALL_TOP = 30 -- 奥の壁（背面パネル）の 高さ

Cfg.COIN_D = 3.2 -- コインの 直径
Cfg.COIN_T = 0.6 -- コインの 厚み
Cfg.MAX_COINS = 220 -- 台の上の 最大数（こえたら 一番古いのを その場で 回収）
Cfg.START_COINS = 150 -- サーバー開始時に 台に 並べておく数

-- 回収の分け方：落とした人 70% / 残り 30% は その場の みんなで 山分け
Cfg.OWN_SHARE = 0.7

-- 大なだれゲージ（いっぱいで 大なだれタイム）
Cfg.GAUGE_MAX = 100
Cfg.FEVER_TIME = 15
Cfg.FEVER_MUL = 2
Cfg.FEVER_RAIN = 30 -- 大なだれで 空から ふる コインの数
Cfg.FEVER_NUGGETS = 3 -- 大なだれで ふる 金のかたまり

-- 特別なコイン（落とすたびの 抽選。賭けではなく 景品の 出かた）
Cfg.KIND = {
	coin = { mul = 1, gauge = 1 },
	bar = { mul = 10, gauge = 5, chance = 0.03 }, -- 金の延べ棒
	orb = { mul = 3, gauge = 15, chance = 0.006, everyone = 20 }, -- にじ玉：みんなに ボーナス
	nugget = { mul = 25, gauge = 0 }, -- 大なだれで ふる 金のかたまり
}

-- 強化
Cfg.UP = {
	dr = { name = "らくらく発射", base = 40, grow = 1.55, max = 40 },
	cv = { name = "コインみがき", base = 70, grow = 1.7, max = 60 },
	au = { name = "自動発射マシン", base = 250, grow = 2.1, max = 12 },
}

function Cfg.cost(k: string, lv: number): number
	local u = Cfg.UP[k]
	return math.floor(u.base * u.grow ^ lv + 0.5)
end

-- 手で落とす 間かく（秒）
function Cfg.cooldown(dr: number): number
	return math.max(0.16, 0.55 * 0.94 ^ dr)
end

-- 1回で 落とす枚数
function Cfg.perShot(dr: number): number
	return 1 + dr // 8
end

-- 自動発射の 間かく（0 は なし）
function Cfg.autoEvery(au: number): number
	if au <= 0 then
		return 0
	end
	return math.max(0.35, 2.6 * 0.82 ^ (au - 1))
end

-- コイン1枚の 価値
function Cfg.value(cv: number, rb: number): number
	return (1 + cv) * (1 + 0.5 * rb)
end

-- 転生に必要な 合計かせぎ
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
