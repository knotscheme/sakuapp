--!strict
-- 盤面と移動の共通ルール（サーバーとクライアントの両方で使う）
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local M = {}

M.EMPTY = 0
M.WALL = 1 -- 外壁・壊せないブロック
M.BOX = 2 -- 壊せる箱

M.DIRS = {
	{ 1, 0 },
	{ -1, 0 },
	{ 0, 1 },
	{ 0, -1 },
}

function M.key(x: number, y: number): number
	return y * 100 + x
end

function M.round(v: number): number
	return math.floor(v + 0.5)
end

-- 盤面を作る。grid[x][y]（x は 0..W+1、y は 0..H+1。0 と W+1/H+1 は外壁）
function M.generate(rng: Random?): { { number } }
	local r = rng or Random.new()
	local B = Config.Board
	local W, H = B.W, B.H
	local g: { { number } } = {}
	for x = 0, W + 1 do
		g[x] = {}
		for y = 0, H + 1 do
			if x == 0 or y == 0 or x == W + 1 or y == H + 1 then
				g[x][y] = M.WALL
			elseif x % 2 == 0 and y % 2 == 0 then
				g[x][y] = M.WALL
			else
				g[x][y] = M.EMPTY
			end
		end
	end
	-- 初期位置のまわり：爆弾から逃げられる L 字の空きを必ず残す
	local keep: { [number]: boolean } = {}
	for _, s in B.SPAWNS do
		local sx, sy = s[1], s[2]
		keep[M.key(sx, sy)] = true
		-- 横に2マス・縦に2マス（盤面の内側へ）
		local hx = if sx <= W / 2 then 1 else -1
		local vy = if sy <= H / 2 then 1 else -1
		for i = 1, 2 do
			if g[sx + hx * i] and g[sx + hx * i][sy] == M.EMPTY then
				keep[M.key(sx + hx * i, sy)] = true
			end
			local yy = sy + vy * i
			if yy >= 1 and yy <= H and g[sx][yy] == M.EMPTY then
				keep[M.key(sx, yy)] = true
			end
		end
		-- 真ん中の列（上下どちらにも行ける所）は上下1マスずつ
		if sy > 1 and sy < H then
			keep[M.key(sx, sy - 1)] = true
			keep[M.key(sx, sy + 1)] = true
		end
	end
	for x = 1, W do
		for y = 1, H do
			if g[x][y] == M.EMPTY and not keep[M.key(x, y)] and r:NextNumber() < B.BOX_RATE then
				g[x][y] = M.BOX
			end
		end
	end
	return g
end

-- 移動を1回すすめる。blocked(cx, cy) が true のマスには入らない。
-- (x, y) はマス座標（小数）。キャラはいつも「横の通路」か「縦の通路」の上にいる。
-- 曲がり角では、通路の中心から少しずれていても自動で合わせる。
local function stepAxis(a: number, b: number, d: number, s: number, blocked: (number, number) -> boolean): (number, number)
	-- a＝進む向きの座標、b＝横の座標。blocked は (a, b) の順で聞く
	local ca, cb = M.round(a), M.round(b)
	local off = b - cb
	if math.abs(off) > 1e-4 then
		-- 通路の中心からずれている：近い方の通路へよせてから進む
		local target: number? = nil
		if not blocked(ca + d, cb) then
			target = cb
		else
			local other = cb + (if off > 0 then 1 else -1)
			if 1 - math.abs(off) <= Config.Rule.CORNER and not blocked(ca + d, other) then
				target = other
			end
		end
		if not target then
			return a, b
		end
		local need = target - b
		local mv = math.min(s, math.abs(need))
		b += mv * (if need > 0 then 1 else -1)
		s -= mv
		if math.abs(target - b) > 1e-4 then
			return a, b
		end
		b = target
		cb = target
		if s <= 0 then
			return a, b
		end
	end
	local na = a + d * s
	if blocked(ca + d, cb) then
		-- 先がふさがっている：今のマスの中心まで
		if d > 0 then
			na = math.min(na, math.max(a, ca))
		else
			na = math.max(na, math.min(a, ca))
		end
	end
	return na, b
end

function M.step(x: number, y: number, dx: number, dy: number, s: number, blocked: (number, number) -> boolean): (number, number)
	if dx ~= 0 then
		return stepAxis(x, y, dx, s, blocked)
	elseif dy ~= 0 then
		local ny, nx = stepAxis(y, x, dy, s, function(a, b)
			return blocked(b, a)
		end)
		return nx, ny
	end
	return x, y
end

-- (x, y) にいるキャラが重なっているマス（1〜4マス）
function M.cellsAt(x: number, y: number): { { number } }
	local out = {}
	local x0, x1 = math.floor(x + 1e-4), math.ceil(x - 1e-4)
	local y0, y1 = math.floor(y + 1e-4), math.ceil(y - 1e-4)
	for cx = x0, x1 do
		for cy = y0, y1 do
			table.insert(out, { cx, cy })
		end
	end
	return out
end

-- 爆弾 (bx, by) とキャラ (x, y) が重なっているか
function M.overlaps(x: number, y: number, bx: number, by: number): boolean
	return math.abs(x - bx) < 0.999 and math.abs(y - by) < 0.999
end

return M
