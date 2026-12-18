--!strict
-- 寿司の飛び方。決まった手順で 1/60 秒ずつ進めるので、サーバーとクライアントで同じ結果になる
local Cfg = require(script.Parent:WaitForChild("Cfg"))

local F = {}
F.DT = 1 / 60

export type State = {
	x: number,
	y: number,
	vx: number,
	vy: number,
	frame: number,
	used: number,
	was: number,
	last: number,
	bounced: { [number]: boolean },
	done: boolean,
	perfect: boolean,
	gateX: number,
	gateHit: boolean,
	pick: number,
	ni: number,
	gotI: { [number]: boolean },
	ym: number,
}

-- ゲージの止まった位置（0〜1）から強さ。真ん中ほど強い
function F.quality(g: number): (number, boolean)
	local off = math.abs(math.clamp(g, 0, 1) - 0.5) * 2
	if off < Cfg.PERFECT_ZONE then
		return 1.06, true
	end
	return 1 - off * 0.55, false
end

function F.new(arm: number, was: number, g: number, gateX: number?, ym: number?, wind: number?): State
	local q, perf = F.quality(g)
	local v = (Cfg.V0 + arm * Cfg.V_ARM) * q
	local a = math.rad(Cfg.ANGLE)
	return {
		x = Cfg.LAUNCH.X,
		y = Cfg.LAUNCH.Y,
		vx = v * math.cos(a) * Cfg.XS * (wind or 1), -- 追い風タイムは 前へ 強く
		vy = v * math.sin(a),
		frame = 0,
		used = 0,
		was = 1 + was,
		last = -999,
		bounced = {},
		done = false,
		perfect = perf,
		gateX = gateX or math.huge,
		gateHit = false,
		pick = 0,
		ni = 1,
		gotI = {},
		ym = ym or 1,
	}
end

-- 1 フレーム進める。tap：わさびを使おうとした。返り値：わさびを使えたか、跳ねたかさの番号
function F.step(s: State, tap: boolean): (boolean, number?, number?)
	if s.done then
		return false, nil, nil
	end
	s.frame += 1
	local usedW = false
	if tap and s.used < s.was and s.frame - s.last >= Cfg.TAP_GAP then
		s.used += 1
		s.last = s.frame
		s.vx += Cfg.WASABI_VX * s.ym * Cfg.XS
		s.vy = math.max(s.vy, 0) + Cfg.WASABI_VY * s.ym
		usedW = true
	end
	s.vy -= Cfg.G * F.DT
	s.vx *= (1 - Cfg.DRAG * F.DT)
	local nx = s.x + s.vx * F.DT
	local ny = s.y + s.vy * F.DT
	local hit: number? = nil
	if s.vy < 0 and s.y >= Cfg.BOUNCE_H and ny < Cfg.BOUNCE_H then
		for i, b in Cfg.BOUNCERS do
			if not s.bounced[i] and math.abs(nx - b) <= Cfg.BOUNCE_R * Cfg.XS then
				s.bounced[i] = true
				ny = Cfg.BOUNCE_H
				s.vy = math.abs(s.vy) * Cfg.BOUNCE_K + Cfg.BOUNCE_UP
				s.vx *= Cfg.BOUNCE_VX
				hit = i
				break
			end
		end
	end
	-- まだ開けていないゲート：ぶつかって落ちる
	if nx >= s.gateX - 1 then
		nx = s.gateX - 1
		s.vx = -math.abs(s.vx) * 0.12
		s.gateHit = true
	end
	-- 金の皿をとる（通りすぎた皿はとばす）
	local got: number? = nil
	local R = Cfg.ITEM_R
	while Cfg.ITEMS[s.ni] and Cfg.ITEMS[s.ni].X < math.min(s.x, nx) - R do
		s.ni += 1
	end
	local k = s.ni
	while Cfg.ITEMS[k] and Cfg.ITEMS[k].X <= math.max(s.x, nx) + R do
		local it = Cfg.ITEMS[k]
		if not s.gotI[k] and math.abs(it.Y - ny) <= R then
			s.gotI[k] = true
			s.pick += 1
			got = k
			break
		end
		k += 1
	end
	s.x, s.y = nx, ny
	if s.y <= Cfg.GROUND_Y or s.frame >= Cfg.MAX_FRAMES then
		s.y = Cfg.GROUND_Y
		s.done = true
	end
	return usedW, hit, got
end

export type Result = { dist: number, x: number, cust: number?, near: boolean, catchPerfect: boolean, perfect: boolean, frames: number, picks: number }

-- 着地のあと：きょりとキャッチしたお客さん
function F.finish(s: State): Result
	local cust: number? = nil
	local best = math.huge
	for i, cx in Cfg.CUST_X do
		local d = math.abs(cx - s.x)
		if d < best then
			best, cust = d, i
		end
		if cx > s.x + 40 then
			break
		end
	end
	-- お客さんは並んでいない：どこに落ちても、その場所のお客さんが歩いてきて食べる
	-- （cust はその場所のお客さんの番号。near は金のお客さんの すぐそばに落ちたか）
	return {
		dist = math.max(0, s.x - Cfg.LAUNCH.X),
		x = s.x,
		cust = cust,
		near = best <= Cfg.CATCH_R,
		catchPerfect = s.perfect,
		perfect = s.perfect,
		frames = s.frame,
		picks = s.pick,
	}
end

-- 最初から最後まで（サーバーの確認用）。taps：わさびを使ったフレームの番号
function F.sim(arm: number, was: number, g: number, taps: { number }, gateX: number?, ym: number?, wind: number?): Result
	local s = F.new(arm, was, g, gateX, ym, wind)
	local set: { [number]: boolean } = {}
	for _, f in taps do
		set[f] = true
	end
	while not s.done do
		F.step(s, set[s.frame + 1] == true)
	end
	return F.finish(s)
end

-- コイン
function F.coins(r: Result): (number, number)
	local dc = math.floor(r.dist * Cfg.DIST_COIN)
	local pay = 0
	if r.cust then
		local a = Cfg.areaAt(Cfg.CUST_X[r.cust])
		pay = a.pay * (if r.catchPerfect then 2 else 1)
	end
	local m = 1 + math.min(r.picks or 0, Cfg.ITEM_MAX) * Cfg.ITEM_BONUS
	return math.floor(dc * m), math.floor(pay * m)
end

return F
