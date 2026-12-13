-- マイルーム：同じ部屋にいる人どうしで、場所・向き・座っている所を見せあう（このサーバーの中だけ）
-- 部屋＝部屋の主の UserId（自分の部屋・見学中の部屋・オフラインの部屋の写しも同じキー）
-- →クライアント（RoomSync）："join" info ／ "pos" uid st ／ "leave" uid ／ "lay" h（主が模様替えした）
local Players = game:GetService("Players")

local M = {}
M.MAX = 8 -- 1つの部屋に入れる人数
M.remote = nil :: RemoteEvent?
M.info = function(_plr: Player): any
	return nil
end

local roomOf: { [Player]: number } = {}
local stOf: { [Player]: any } = {}
local lastPos: { [Player]: number } = {}

local function send(p: Player, ...)
	if M.remote then
		(M.remote :: RemoteEvent):FireClient(p, ...)
	end
end

local function others(plr: Player, room: number): { Player }
	local list = {}
	for p, r in roomOf do
		if r == room and p ~= plr and p.Parent then
			table.insert(list, p)
		end
	end
	return list
end

-- 同じ部屋にいるほかの人（スタンプを送る相手）
function M.peers(plr: Player): { Player }
	local room = roomOf[plr]
	return if room then others(plr, room) else {}
end

function M.count(room: number): number
	local n = 0
	for p, r in roomOf do
		if r == room and p.Parent then
			n += 1
		end
	end
	return n
end

function M.leave(plr: Player)
	local room = roomOf[plr]
	if not room then
		return
	end
	roomOf[plr], stOf[plr], lastPos[plr] = nil, nil, nil
	for _, p in others(plr, room) do
		send(p, "leave", plr.UserId)
	end
end

-- 部屋に入る：いまいる人の一覧を返す（入る人へ）。ほかの人へは "join"
function M.enter(plr: Player, room: number): { any }
	M.leave(plr)
	roomOf[plr] = room
	local me = M.info(plr)
	local list = {}
	for _, p in others(plr, room) do
		local inf = M.info(p)
		if inf then
			inf.st = stOf[p]
			table.insert(list, inf)
		end
		if me then
			send(p, "join", me)
		end
	end
	return list
end

-- 場所など（クライアントから）。数字をたしかめて、同じ部屋の人へ
function M.pos(plr: Player, t: any)
	local room = roomOf[plr]
	if not room or type(t) ~= "table" then
		return
	end
	local now = os.clock()
	if lastPos[plr] and now - lastPos[plr] < 0.05 then
		return
	end
	lastPos[plr] = now
	local x, y = tonumber(t.x), tonumber(t.y)
	if not x or not y or x ~= x or y ~= y then
		return
	end
	local st = { x = math.clamp(x, 0, 1000), y = math.clamp(y, 0, 400), f = t.f == true, m = t.m == true }
	local si = tonumber(t.si)
	if si and si >= 1 and si <= 100 and si % 1 == 0 then
		st.si = si
		st.sa = if t.sa == "lie" or t.sa == "bath" then t.sa else "sit"
		st.sx = math.clamp(tonumber(t.sx) or 0, -60, 60)
	end
	if t.h == "coffee" or t.h == "juice" then
		st.h = t.h -- 手に持っているのみもの
		st.d = t.d == true
	end
	stOf[plr] = st
	for _, p in others(plr, room) do
		send(p, "pos", plr.UserId, st)
	end
end

-- 着替えた：同じ部屋の人へ入りなおしと同じ "join" を送る（新しい見た目・いまの場所つき）
function M.reav(plr: Player)
	local room = roomOf[plr]
	local me = room and M.info(plr)
	if not me then
		return
	end
	me.st = stOf[plr]
	for _, p in others(plr, room) do
		send(p, "join", me)
	end
end

-- 家電を使った・つけた／消した：同じ部屋の人へ（i＝家具の番号、on＝つけた・消した。ないときはその場で使った）
local lastFx: { [Player]: number } = {}
local lastNote: { [Player]: number } = {}
function M.fx(plr: Player, t: any)
	local room = roomOf[plr]
	local i = tonumber(t.fx)
	if not room or not i or i < 1 or i > 200 or i % 1 ~= 0 then
		return
	end
	local now = os.clock()
	-- ピアノ・オルガン：おした鍵盤（音符）。速くひけるように別に数える
	local note = tonumber(t.note)
	if note then
		if note < 1 or note > 30 or note % 1 ~= 0 or (lastNote[plr] and now - lastNote[plr] < 0.08) then
			return
		end
		lastNote[plr] = now
		for _, p in others(plr, room) do
			send(p, "fx", plr.UserId, { i = i, note = note })
		end
		return
	end
	if lastFx[plr] and now - lastFx[plr] < 0.2 then
		return
	end
	lastFx[plr] = now
	local e = { i = i }
	local ch = tonumber(t.ch)
	if ch then
		if room ~= plr.UserId or ch < 0 or ch > 50 or ch % 1 ~= 0 then
			return -- チャンネルも部屋の主だけ
		end
		e.ch = ch
	elseif type(t.on) == "boolean" then
		if room ~= plr.UserId then
			return -- つける・消すは部屋の主だけ
		end
		e.on = t.on
	end
	for _, p in others(plr, room) do
		send(p, "fx", plr.UserId, e)
	end
end

-- 部屋の主が模様替えした：中にいる人へ新しい部屋を送る
function M.lay(owner: Player, h)
	for _, p in others(owner, owner.UserId) do
		send(p, "lay", { lv = h.lv, wall = h.wall, floor = h.floor, bgm = h.bgm, it = h.it, wi = h.wi, likes = h.likes or 0 })
	end
end

Players.PlayerRemoving:Connect(function(plr)
	M.leave(plr)
	lastFx[plr] = nil
	lastNote[plr] = nil
end)

return M
