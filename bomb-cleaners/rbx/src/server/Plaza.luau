--!strict
-- 広場：みんなが歩ける場所。位置を中継し、練習ボム（当たるとふっとぶだけ）と的あての記録をあつかう
local Players = game:GetService("Players")

local M = {}

-- 広場の広さ（スタッド。左上が 0,0）。クライアントと同じ数字
M.W, M.H = 120, 84
local THROW_CD = 0.7 -- 投げる間かく（秒）
local THROW_MAX = 26 -- とどく距離の上限
local FLY = 0.7 -- 飛んでいる時間
local HIT_R = 4.5 -- 当たる半径
local SCORE_MAX = 60 -- 的あて30秒の点の上限（これより大きいのは受けつけない）

type Mem = { x: number, y: number, f: number, c: string, n: string, t: number, mv: boolean }
local mem: { [number]: Mem } = {}
local throwT: { [number]: number } = {}
local stT: { [number]: number } = {}
local top: { { n: string, s: number, u: number } } = {} -- 今日のこのサーバーの的あて上位
local topDay = 0

local ev: RemoteEvent
local getProf: (number) -> any
local touch: (number) -> ()
local todayFn: () -> number

local function each(fn: (Player) -> ())
	for uid in mem do
		local pl = Players:GetPlayerByUserId(uid)
		if pl then
			fn(pl)
		end
	end
end

local function topList(): { any }
	if topDay ~= todayFn() then
		topDay = todayFn()
		table.clear(top)
	end
	return top
end

local function best(uid: number): number
	local prof = getProf(uid)
	local b = prof and prof.pzb
	if b and b.d == todayFn() then
		return b.n
	end
	return 0
end

function M.leave(uid: number)
	if not mem[uid] then
		return
	end
	mem[uid] = nil
	each(function(pl)
		ev:FireClient(pl, { t = "pzOut", u = uid })
	end)
end

function M.inPlaza(uid: number): boolean
	return mem[uid] ~= nil
end

local function num(v: any, lo: number, hi: number): number?
	if type(v) ~= "number" or v ~= v then
		return nil
	end
	return math.clamp(v, lo, hi)
end

function M.msg(plr: Player, msg: any): boolean
	local t = msg.t
	if type(t) ~= "string" or t:sub(1, 2) ~= "pz" then
		return false
	end
	local uid = plr.UserId
	local now = os.clock()
	if t == "pzIn" then
		local c = if type(msg.c) == "string" and #msg.c < 40 then msg.c else "minato"
		local m: Mem = { x = M.W / 2, y = M.H * 0.62, f = 3, c = c, n = plr.DisplayName, t = now, mv = false }
		mem[uid] = m
		-- 入った人へ：いまいる人の一覧と的あての記録
		local list = {}
		for u, o in mem do
			if u ~= uid then
				table.insert(list, { u = u, x = o.x, y = o.y, f = o.f, c = o.c, n = o.n })
			end
		end
		ev:FireClient(plr, { t = "pzList", l = list, x = m.x, y = m.y, top = topList(), b = best(uid) })
		each(function(pl)
			if pl ~= plr then
				ev:FireClient(pl, { t = "pzJoin", u = uid, x = m.x, y = m.y, f = m.f, c = c, n = m.n })
			end
		end)
	elseif t == "pzOut" then
		M.leave(uid)
	elseif t == "pzMv" then
		local m = mem[uid]
		local x, y, f = num(msg.x, 0, M.W), num(msg.y, 0, M.H), num(msg.f, 1, 4)
		if m and x and y and f then
			-- 1回で動ける距離に上限（ワープ防止。ふっとびの分も入れる）
			local dt = math.max(now - m.t, 0.05)
			local d = math.sqrt((x - m.x) ^ 2 + (y - m.y) ^ 2)
			if d <= 22 * dt + 14 then
				m.x, m.y = x, y
			end
			m.f = math.floor(f)
			m.t = now
			m.mv = true
		end
	elseif t == "pzCh" then
		-- キャラや着がえを変えた
		local m = mem[uid]
		if m and type(msg.c) == "string" and #msg.c < 40 then
			m.c = msg.c
			each(function(pl)
				ev:FireClient(pl, { t = "pzCh", u = uid, c = m.c })
			end)
		end
	elseif t == "pzTh" then
		-- 練習ボムを投げる：とどく先を決めて、みんなに見せる。着地で近くの人をふっとばす
		local m = mem[uid]
		local tx, ty = num(msg.x, 0, M.W), num(msg.y, 0, M.H)
		if not (m and tx and ty) or now - (throwT[uid] or 0) < THROW_CD then
			return true
		end
		throwT[uid] = now
		local dx, dy = tx - m.x, ty - m.y
		local d = math.sqrt(dx * dx + dy * dy)
		if d > THROW_MAX then
			tx, ty = m.x + dx / d * THROW_MAX, m.y + dy / d * THROW_MAX
		end
		local fx, fy = m.x, m.y
		each(function(pl)
			ev:FireClient(pl, { t = "pzB", u = uid, x = fx, y = fy, tx = tx, ty = ty })
		end)
		task.delay(FLY, function()
			for u, o in mem do
				if u ~= uid then
					local ex, ey = o.x - tx, o.y - ty
					local dd = math.sqrt(ex * ex + ey * ey)
					if dd < HIT_R then
						local nx, ny = if dd > 0.01 then ex / dd else 0, if dd > 0.01 then ey / dd else 1
						each(function(pl)
							ev:FireClient(pl, { t = "pzHit", u = u, dx = nx, dy = ny })
						end)
					end
				end
			end
		end)
	elseif t == "pzSt" then
		-- 文字スタンプ（1.5秒に1回まで）
		local i = msg.i
		if mem[uid] and type(i) == "number" and now - (stT[uid] or 0) >= 1.5 then
			stT[uid] = now
			each(function(pl)
				ev:FireClient(pl, { t = "pzSt", u = uid, i = i })
			end)
		end
	elseif t == "pzScore" then
		-- 的あての点（30秒）。今日の自分のベストと、このサーバーの上位3人を更新
		local s = num(msg.s, 0, SCORE_MAX)
		local prof = getProf(uid)
		if not (s and prof and mem[uid]) then
			return true
		end
		s = math.floor(s)
		local d = todayFn()
		local newBest = false
		if not prof.pzb or prof.pzb.d ~= d or s > prof.pzb.n then
			prof.pzb = { d = d, n = s }
			newBest = true
			touch(uid)
		end
		local tl = topList()
		local found = false
		for _, e in tl do
			if e.u == uid then
				found = true
				if s > e.s then
					e.s = s
				end
			end
		end
		if not found then
			table.insert(tl, { n = plr.DisplayName, s = s, u = uid })
		end
		table.sort(tl, function(a, b)
			return a.s > b.s
		end)
		while #tl > 3 do
			table.remove(tl)
		end
		ev:FireClient(plr, { t = "pzRes", s = s, b = best(uid), nb = newBest })
		each(function(pl)
			ev:FireClient(pl, { t = "pzTop", top = tl })
		end)
	end
	return true
end

function M.init(remote: RemoteEvent, gp: (number) -> any, td: () -> number, tc: (number) -> ())
	ev, getProf, todayFn, touch = remote, gp, td, tc
	Players.PlayerRemoving:Connect(function(plr)
		M.leave(plr.UserId)
		throwT[plr.UserId] = nil
		stT[plr.UserId] = nil
	end)
	-- 動いた人の位置を、まとめて10回/秒で配る
	task.spawn(function()
		while true do
			task.wait(0.1)
			local list = {}
			for u, m in mem do
				if m.mv then
					m.mv = false
					table.insert(list, { u, math.floor(m.x * 10) / 10, math.floor(m.y * 10) / 10, m.f })
				end
			end
			if #list > 0 then
				each(function(pl)
					ev:FireClient(pl, { t = "pzP", l = list })
				end)
			end
		end
	end)
end

return M
