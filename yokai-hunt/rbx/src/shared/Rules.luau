--!strict
-- 戦いの計算。画面も通信も使わないので、単体で検査できる（tests/rules.luau）
local Rules = {}

export type Plan = { id: number, clip: string, t0: number, s: number, x: number, z: number, yaw0: number, yaw1: number, lock: number, v: number?, dur: number?, hold: { number }?, attack: string?, rage: boolean? }

function Rules.wrap(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end
function Rules.yawTo(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end
function Rules.dir(yaw: number): (number, number)
	return -math.sin(yaw), -math.cos(yaw)
end
-- 動きの中の時刻（膝をついて止まっている間などは進めない）
function Rules.clipTime(p: any, now: number): number
	local e = math.max(0, now - p.t0) * p.s
	local h = p.hold
	if h and e > h[1] then
		e = math.max(h[1], e - h[2])
	end
	return e
end
function Rules.yaw(p: any, e: number): number
	local u = p.lock > 0 and math.clamp(e / p.lock, 0, 1) or 1
	return p.yaw0 + Rules.wrap(p.yaw1 - p.yaw0) * u * u * (3 - 2 * u)
end
-- 動きに含まれる前進（m）を読む
function Rules.root(m: any, e: number): (number, number)
	local n = m.n
	local f = math.clamp(e * 30, 0, n - 1)
	local i = math.min(math.floor(f), n - 2)
	local u, r = f - i, m.root
	return r[i * 2 + 1] * (1 - u) + r[i * 2 + 3] * u, r[i * 2 + 2] * (1 - u) + r[i * 2 + 4] * u
end
-- ボスの位置(stud)と向き。サーバーも各画面も同じ式で求めるので、ずれない
function Rules.pose(p: any, now: number, m: any, M: number): (number, number, number, number)
	local e = Rules.clipTime(p, now)
	local yaw = Rules.yaw(p, e)
	local w = p.wall -- 壁を回る：{ 中心x, 中心y, 半径, 角度, 角の速さ, 高さ }（m・ラジアン）
	if w then
		local a = w[4] + w[5] * math.max(0, now - p.t0)
		return -(w[1] + w[3] * math.cos(a)) * M, (w[2] + w[3] * math.sin(a)) * M, yaw, e
	end
	if p.v then
		local t = math.clamp(now - p.t0 - (p.delay or 0), 0, p.dur or 1e9)
		local dx, dz = Rules.dir(p.yaw1)
		return p.x + dx * p.v * t * M, p.z + dz * p.v * t * M, yaw, e
	end
	local rx, rz = Rules.root(m, e)
	local k = p.k or 1 -- 大きな体は、足の運びも大きい
	rx, rz = rx * k, rz * k
	local c, s = math.cos(p.yaw1), math.sin(p.yaw1)
	return p.x + (rx * c + rz * s) * M, p.z + (-rx * s + rz * c) * M, yaw, e
end
-- 線分どうしの最短距離
function Rules.segDist(a: any, b: any, c: any, d: any): (number, any)
	local u, v, w = b - a, d - c, a - c
	local A, B, C, D, E = u:Dot(u), u:Dot(v), v:Dot(v), u:Dot(w), v:Dot(w)
	local den = A * C - B * B
	local s = den > 1e-6 and math.clamp((B * E - C * D) / den, 0, 1) or 0
	local t = C > 1e-9 and math.clamp((B * s + E) / C, 0, 1) or 0
	s = A > 1e-9 and math.clamp((B * t - D) / A, 0, 1) or 0
	local p = a + u * s
	return (p - (c + v * t)).Magnitude, p
end
-- 金棒の付け根と先（その動きの始点から見た m）
-- 大きな鬼は、金棒を振る間、前へ体を倒して打つ（足元を軸に傾ける角度）。a: C.attacks の技, e: 技の中の秒
function Rules.lean(a: any, e: number): number
	if not a or not a.lean then return 0 end
	local h = a.hits[1]
	local u = math.clamp(e < h.from and (e - h.from + 0.42) / 0.34 or (h.to + 0.45 - e) / 0.42, 0, 1)
	return a.lean * u * u * (3 - 2 * u)
end
function Rules.blade(b: any, e: number, a: any?): (number, number, number, number, number, number)
	if a and a.lean then
		local x1, y1, z1, x2, y2, z2 = Rules.blade(b, e)
		local t = Rules.lean(a, e)
		local c, s = math.cos(t), math.sin(t)
		return x1, y1 * c + z1 * s, z1 * c - y1 * s, x2, y2 * c + z2 * s, z2 * c - y2 * s
	end
	local f = math.clamp(e * 30, 0, #b - 1)
	local i = math.min(math.floor(f), #b - 2)
	local u, p, q = f - i, b[i + 1], b[i + 2]
	local g = function(k: number) return p[k] * (1 - u) + q[k] * u end
	return g(1), g(2), g(3), g(4), g(5), g(6)
end
-- 地割れの向き
function Rules.lineYaw(yaw: number, i: number, n: number, spread: number): number
	return yaw + math.rad(spread) * (i - (n + 1) / 2)
end
-- 攻撃の中心（stud）。at: 体の前へずらす, spot: 狙いを付けた時に相手がいた所
function Rules.center(h: any, p: any, x: number, z: number, yaw: number, M: number): (number, number)
	if h.kind == "spot" and p.tx then return p.tx, p.tz end
	if h.at then local dx, dz = Rules.dir(yaw); return x + dx * h.at * M, z + dz * h.at * M end
	return x, z
end
-- 口からの光線。左から右へ薙ぐ間の、光の向き（ラジアン。左が正）と、地に着く所までの距離(m)
function Rules.beamAt(h: any, e: number): number
	local u = math.clamp((e - h.t0) / (h.t1 - h.t0), 0, 1)
	return math.rad(h.a0 + (h.a1 - h.a0) * u)
end
function Rules.beamLen(h: any, p: any, M: number): number
	local d = p.tx and math.sqrt((p.tx - p.x) ^ 2 + (p.tz - p.z) ^ 2) / M or 20
	return math.clamp(d, h.near, h.far)
end
-- 光が身の丈まで下りてくるのは、着く所の手前だけ。その内側は、下をくぐれる
function Rules.beamLow(len: number): number return 12.9 + (len - 12.9) * 0.6 end
-- 広がる攻撃が、いま当たるか（m。dx,dz は攻撃の中心から見た位置）
function Rules.areaHit(h: any, e: number, dx: number, dz: number, yaw: number, len: number?): boolean
	local d, t = math.sqrt(dx * dx + dz * dz), e - h.from
	if t < 0 or e > h.to then return false end
	if h.kind == "circle" or h.kind == "body" or h.kind == "push" or h.kind == "spot" then return d < h.r end
	if h.kind == "arc" then
		local lx, lz = Rules.dir(yaw)
		return d < 0.6 or d < h.r and (dx * lx + dz * lz) / d > math.cos(math.rad(h.ang))
	end
	if h.kind == "beam" then
		local lx, lz = Rules.dir(yaw + Rules.beamAt(h, e))
		local along, side = dx * lx + dz * lz, math.abs(dx * lz - dz * lx)
		local l = len or 20
		return side < h.r and along > Rules.beamLow(l) and along < l + 2.4
	end
	if h.kind == "ring" then
		local front = 0.8 + t * h.speed
		return d < math.min(h.r, front) and d > front - 1.6
	end
	if h.kind == "lines" then
		local front = math.min(h.len, t * h.speed)
		for i = 1, h.n do
			local lx, lz = Rules.dir(Rules.lineYaw(yaw, i, h.n, h.spread))
			local along, side = dx * lx + dz * lz, math.abs(dx * lz - dz * lx)
			if side < h.width and along > math.max(0.3, front - 2.4) and along < front then return true end
		end
	end
	return false
end
-- 押してから当たるまでの秒数で、見切り・受け・失敗を分ける
function Rules.guard(since: number, window: number, late: number): string
	if since < 0 then return "none" end
	return since <= window and "parry" or since <= late and "block" or "none"
end
-- 戦いの評。早さ・見切り・受けた傷を、それぞれ 0〜2 で見る。倒れると下がる
function Rules.rank(sec: number, parry: number, hurt: number, fell: number): string
	local n = (sec <= 120 and 2 or sec <= 210 and 1 or 0) + (parry >= 6 and 2 or parry >= 3 and 1 or 0) + (hurt <= 2 and 2 or hurt <= 6 and 1 or 0) - 2 * fell
	return n >= 6 and "極" or n >= 4 and "秀" or n >= 2 and "良" or "了"
end
function Rules.damage(C: any, base: number, musou: any, weak: boolean): number -- musou: 無双の倍率。無ければ false
	return math.floor(base * (tonumber(musou) or musou and C.musou.dmg or 1) * (weak and C.boss.weak or 1) + 0.5)
end
-- 太刀の緩急：引いて、一拍こらえ、一気に走り、重さに引かれて残る。t は動きの中の時刻、返すのは速さの倍率
function Rules.pace(s: any, t: number): number
	if t < s.from * 0.55 then return 1.05 end
	if t < s.from - 0.035 then return 0.5 end
	if t < s.to - 0.05 then return 1.7 end
	return math.clamp(0.5 + (t - s.to) * 1.6, 0.5, 0.95)
end
-- 溜めた秒数 → 段（0〜3）
function Rules.level(C: any, t: number): number
	local n = 0
	for i, v in C.charge.at do if t >= v then n = i end end
	return n
end
function Rules.bossHp(C: any, n: number): number
	return math.floor(C.boss.hp * (1 + C.boss.perPlayer * (math.max(1, n) - 1)))
end
-- 次の手を選ぶ。c: d=距離(m) front=正面からの角度(rad) rage nearHouse last=直前の手 roll=0〜1
function Rules.choose(c: any): string
	if c.nearHouse then -- 家の方へは金棒を振らない。近づかれたら踏み鳴らし、離れれば吼えて遠ざける
		return c.d < 3.6 and "stomp" or c.stare > 3 and "roar" or "stare"
	end
	local w = {}
	if c.d < 3.4 then
		w.sweep, w.slam, w.stomp = 5, 4, c.d < 2.2 and 4 or 1.5
	elseif c.d < 4.6 then
		w.sweep, w.slam = 5, 4
	elseif c.d < 6.5 then
		w.approach, w.charge = 6, 1
	else
		w.approach, w.charge = 3, c.rage and 6 or 3.5
	end
	if c.last and w[c.last] then w[c.last] *= 0.35 end
	local names, sum = {}, 0
	for _, n in { "sweep", "slam", "stomp", "approach", "charge" } do
		if w[n] then sum += w[n]; table.insert(names, n) end
	end
	local r = c.roll * sum
	for _, n in names do
		r -= w[n]
		if r <= 0 then return n end
	end
	return names[#names]
end
-- 一章の道の内側か（m。負=内側、0=縁）。x, y は制作時の座標
function Rules.edge(P: any, x: number, y: number): number
	local d = 1e9
	for _, c in P.clear do d = math.min(d, math.sqrt((x - c[1]) ^ 2 + (y - c[2]) ^ 2) - c[3]) end
	for _, c in P.corr do
		local ux, uy = c[3] - c[1], c[4] - c[2]
		local t = math.clamp(((x - c[1]) * ux + (y - c[2]) * uy) / (ux * ux + uy * uy), 0, 1)
		d = math.min(d, math.sqrt((x - c[1] - ux * t) ^ 2 + (y - c[2] - uy * t) ^ 2) - c[5])
	end
	return d
end
-- はみ出していたら、内側へ戻した位置を返す
function Rules.keep(P: any, x: number, y: number, m: number): (number, number)
	for _ = 1, 4 do
		local d = Rules.edge(P, x, y)
		if d <= -m then break end
		local gx, gy = Rules.edge(P, x + 0.02, y) - Rules.edge(P, x - 0.02, y), Rules.edge(P, x, y + 0.02) - Rules.edge(P, x, y - 0.02)
		local g = math.sqrt(gx * gx + gy * gy)
		if g < 1e-6 then break end
		x, y = x - gx / g * (d + m), y - gy / g * (d + m)
	end
	return x, y
end
-- 霧でふさがれた所の手前へ戻す。side: 道の幅（これより横にいる時は効かない）, low: これより手前では効かない
function Rules.gate(P: any, step: string?, x: number, y: number): (number, number)
	for _, g in P.gates do
		if g.on[step] and (not g.from or y > g.from) and (not g.side or math.abs(x - g.x) < g.side) then
			if g.ax == "y+" then y = math.min(y, g.lim) elseif g.ax == "y-" then y = math.max(y, g.lim) elseif g.ax == "x+" then x = math.min(x, g.lim) else x = math.max(x, g.lim) end
		end
	end
	return x, y
end
return Rules
