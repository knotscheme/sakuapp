-- ルーム：ダンジョン・難易度・ステージ・最大人数を決めて作る。みんなが「準備OK」でホストが出撃
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dungeons = require(Shared.Config.Dungeons)

local Rooms = {}
Rooms.rooms = {} :: { [number]: any }
Rooms.of = {} :: { [Player]: any }
Rooms.onStart = function(_room) end -- 出撃（init.server が決める）
Rooms.onChange = function() end -- 一覧が変わった
local nextId = 1

function Rooms.leave(plr: Player)
	local r = Rooms.of[plr]
	if not r then
		return
	end
	Rooms.of[plr] = nil
	local i = table.find(r.members, plr)
	if i then
		table.remove(r.members, i)
	end
	r.ready[plr] = nil
	if #r.members == 0 then
		Rooms.rooms[r.id] = nil
	elseif r.host == plr then
		r.host = r.members[1]
	end
	Rooms.onChange()
end

local OPS = {}

function OPS.create(plr, d, diff, stage, max)
	if typeof(d) ~= "number" or not Dungeons[d] or (diff ~= "Normal" and diff ~= "Hard") then
		return { err = "設定が変です" }
	end
	if typeof(stage) ~= "number" or stage < 1 or stage > 10 or typeof(max) ~= "number" or max < 1 or max > 4 then
		return { err = "設定が変です" }
	end
	Rooms.leave(plr)
	local r = { id = nextId, host = plr, d = d, diff = diff, stage = math.floor(stage), max = math.floor(max), members = { plr }, ready = {}, state = "wait" }
	nextId += 1
	Rooms.rooms[r.id] = r
	Rooms.of[plr] = r
	Rooms.onChange()
	return { ok = true, id = r.id }
end

function OPS.join(plr, id)
	local r = Rooms.rooms[id]
	if not r then
		return { err = "ルームがありません" }
	end
	if r.state ~= "wait" then
		return { err = "バトル中です" }
	end
	if #r.members >= r.max then
		return { err = "満員です" }
	end
	if Rooms.of[plr] == r then
		return { ok = true }
	end
	Rooms.leave(plr)
	table.insert(r.members, plr)
	Rooms.of[plr] = r
	Rooms.onChange()
	return { ok = true }
end

function OPS.leave(plr)
	Rooms.leave(plr)
	return { ok = true }
end

function OPS.ready(plr, on)
	local r = Rooms.of[plr]
	if not r or r.state ~= "wait" then
		return { err = "ルームにいません" }
	end
	r.ready[plr] = on == true or nil
	Rooms.onChange()
	return { ok = true }
end

function OPS.start(plr)
	local r = Rooms.of[plr]
	if not r or r.state ~= "wait" then
		return { err = "ルームにいません" }
	end
	if r.host ~= plr then
		return { err = "ホストが出撃します" }
	end
	for _, p in r.members do
		if not r.ready[p] then
			return { err = "全員の準備を待っています" }
		end
	end
	r.state = "battle"
	Rooms.onStart(r)
	Rooms.onChange()
	return { ok = true }
end

-- 出撃したバトルが終わって全員が抜けたら、ルームは待ちにもどる
function Rooms.battleEnded(r)
	if Rooms.rooms[r.id] ~= r then
		return
	end
	r.state = "wait"
	r.ready = {}
	Rooms.onChange()
end

function Rooms.op(plr: Player, op: string, ...)
	local f = OPS[op]
	if not f then
		return { err = "?" }
	end
	return f(plr, ...)
end

-- クライアントに送る形
function Rooms.view(plr: Player, avOf)
	local list = {}
	for _, r in Rooms.rooms do
		table.insert(list, { id = r.id, host = r.host.DisplayName, d = r.d, diff = r.diff, stage = r.stage, n = #r.members, max = r.max, st = r.state })
	end
	table.sort(list, function(a, b)
		return a.id < b.id
	end)
	local mine = nil
	local r = Rooms.of[plr]
	if r then
		local mem = {}
		for _, p in r.members do
			local a = avOf(p)
			table.insert(mem, { u = p.UserId, n = p.DisplayName, av = a and a.av, c = a and a.cls, ready = r.ready[p] == true, host = r.host == p })
		end
		mine = { id = r.id, d = r.d, diff = r.diff, stage = r.stage, max = r.max, st = r.state, mem = mem, host = r.host.UserId }
	end
	return { list = list, mine = mine }
end

local _ = Players
return Rooms
