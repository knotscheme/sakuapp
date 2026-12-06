-- ルーム：ダンジョン・難易度・ステージ・最大人数を決めて作る。みんなが「準備OK」でホストが出撃
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Dungeons = require(Shared.Config.Dungeons)
local Raid = require(Shared.Config.Raid)
local Story = require(Shared.Config.Story)

local Rooms = {}
Rooms.rooms = {} :: { [number]: any }
Rooms.of = {} :: { [Player]: any }
Rooms.onStart = function(_room) end -- 出撃（init.server が決める）
Rooms.onChange = function() end -- 一覧が変わった
Rooms.canRaid = function(_plr: Player, _diff: string?): string? -- レイドに入れないときは理由（init.server が決める）
	return nil
end
Rooms.inBattle = function(_plr: Player): boolean -- その人がいまバトルにいるか（init.server が決める）
	return false
end
Rooms.inResult = function(_plr: Player): boolean -- バトルは終わって、まだリザルトを見ている（街・ルームにもどっていない）
	return false
end
-- 出撃のときにリザルトに残っている人は、ルームから外す（放置の人がいても、もどった人だけで出撃できる）
local function dropResult(r)
	for _, p in table.clone(r.members) do
		if Rooms.inResult(p) then
			Rooms.leave(p)
		end
	end
end
-- 出撃する。失敗したら（エラー）待ちにもどして理由を返す
local function startRoom(r): string?
	local ok, er = pcall(Rooms.onStart, r)
	if ok then
		return nil
	end
	warn("[Rooms] start failed:", er)
	r.state = "wait"
	r.ready = {}
	Rooms.onFail(r)
	Rooms.onChange()
	return "出撃できませんでした（" .. string.sub(tostring(er), -80) .. "）"
end
Rooms.onFail = function(_room) end -- 出撃に失敗したとき（init.server が後かたづけ）
-- 「バトル中」なのに、もうだれもバトルにいないルームは待ちにもどす（終わりの知らせがこなかったときの保険）
local function heal(r)
	if r.state ~= "battle" then
		return
	end
	for _, p in r.members do
		if Rooms.inBattle(p) and not Rooms.inResult(p) then
			return
		end
	end
	r.state = "wait"
	r.ready = {}
end
Rooms.heal = heal
Rooms.canStory = function(_plr: Player, _ch: number, _st: number): string? -- ストーリーのステージに入れないときは理由
	return nil
end
-- レイドの戦場の手下・背景に使うダンジョン（ボスの属性と同じ）
local RAID_DUN = { Grass = 1, Fire = 2, Water = 3, Light = 4, Dark = 5 }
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
	if r.anext then
		r.anext[plr] = nil
	end
	if #r.members == 0 then
		Rooms.rooms[r.id] = nil
	elseif r.host == plr then
		r.host = r.members[1]
	end
	Rooms.onChange()
	if #r.members > 0 then
		Rooms.tryAutoNext(r)
	end
end

-- ストーリーのオート（協力）：ルームの全員が同じステージへの出撃をたのんだら、そのステージでそのまま出撃する
function Rooms.tryAutoNext(r)
	if Rooms.rooms[r.id] ~= r or r.state ~= "wait" or not r.anext or not r.story then
		return
	end
	local key
	for _, p in r.members do
		local k = r.anext[p]
		if not Rooms.inResult(p) then -- リザルトに残っている人は待たない
			if not k or (key and k ~= key) then
				return
			end
			key = k
		end
	end
	local ch, st = string.match(key or "", "^(%d+)%-(%d+)$")
	ch, st = tonumber(ch), tonumber(st)
	if not ch or not st or not Story.CH[ch] or not Story.CH[ch].st[st] then
		return
	end
	r.anext = nil
	dropResult(r)
	if Rooms.rooms[r.id] ~= r or #r.members == 0 then
		return
	end
	r.story = { ch = ch, st = st }
	r.sk = key
	r.d = Story.dun(ch, st)
	r.ready = {}
	r.state = "battle"
	if startRoom(r) then
		return
	end
	Rooms.onChange()
end

local OPS = {}

function OPS.create(plr, d, diff, stage, max)
	if typeof(d) ~= "number" or not Dungeons[d] or (diff ~= "Normal" and diff ~= "Hard") then
		return { err = "設定が変です" }
	end
	if typeof(stage) ~= "number" or stage < 1 or stage > 10 or typeof(max) ~= "number" or max < 1 or max > 6 then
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
	if r.raid then
		local why = Rooms.canRaid(plr, r.rdiff)
		if why then
			return { err = why }
		end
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

-- レイド：今日のボスに挑む。solo でなければ、同じボスの待っているルームに自動で入る（なければ6人のルームを作る）
function OPS.raid(plr, k, solo, diff)
	if typeof(k) ~= "string" or not Raid.B[k] then
		return { err = "設定が変です" }
	end
	if diff == nil then
		diff = "Normal"
	end
	if typeof(diff) ~= "string" or not Raid.DIFF[diff] then
		return { err = "設定が変です" }
	end
	if not Raid.isToday(k) then
		return { err = "今日のレイドボスではありません" }
	end
	local why = Rooms.canRaid(plr, diff)
	if why then
		return { err = why }
	end
	if not solo then
		for _, r in Rooms.rooms do
			if r.raid == k and r.rdiff == diff and r.state == "wait" and #r.members < r.max and r.max > 1 and Rooms.of[plr] ~= r then
				return OPS.join(plr, r.id)
			end
		end
	end
	Rooms.leave(plr)
	local r = { id = nextId, host = plr, d = RAID_DUN[Raid.B[k].el or "Light"] or 4, diff = "Normal", stage = 1, max = if solo then 1 else 6, members = { plr }, ready = {}, state = "wait", raid = k, rdiff = diff }
	nextId += 1
	Rooms.rooms[r.id] = r
	Rooms.of[plr] = r
	Rooms.onChange()
	return { ok = true, id = r.id }
end

-- ストーリー：章・ステージ・最大人数（1〜6）でルームを作る（作る人はそのステージが開いていること）
function OPS.story(plr, ch, st, max)
	if typeof(ch) ~= "number" or typeof(st) ~= "number" or typeof(max) ~= "number" or max < 1 or max > 6 then
		return { err = "設定が変です" }
	end
	ch, st = math.floor(ch), math.floor(st)
	local C = Story.CH[ch]
	if not C or not C.st[st] then
		return { err = "設定が変です" }
	end
	local why = Rooms.canStory(plr, ch, st)
	if why then
		return { err = why }
	end
	Rooms.leave(plr)
	local r = { id = nextId, host = plr, d = Story.dun(ch, st), diff = "Normal", stage = 1, max = math.floor(max), members = { plr }, ready = {}, state = "wait", story = { ch = ch, st = st }, sk = Story.key(ch, st) }
	nextId += 1
	Rooms.rooms[r.id] = r
	Rooms.of[plr] = r
	Rooms.onChange()
	return { ok = true, id = r.id }
end

-- 自動マッチ（ダンジョン・ストーリー）：同じ場所の、待っていて空きのあるルームに入る。なければ6人のルームを作る
-- kind="dun"：a=ダンジョン番号・b=難易度。kind="story"：a=章・b=ステージ
function OPS.match(plr, kind, a, b)
	local same
	if kind == "dun" then
		if typeof(a) ~= "number" or not Dungeons[a] or (b ~= "Normal" and b ~= "Hard") then
			return { err = "設定が変です" }
		end
		same = function(r)
			return not r.raid and not r.story and r.d == a and r.diff == b
		end
	elseif kind == "story" then
		if typeof(a) ~= "number" or typeof(b) ~= "number" or not Story.CH[a] or not Story.CH[a].st[b] then
			return { err = "設定が変です" }
		end
		local why = Rooms.canStory(plr, a, b)
		if why then
			return { err = why }
		end
		local key = Story.key(a, b)
		same = function(r)
			return r.sk == key
		end
	else
		return { err = "設定が変です" }
	end
	for _, r in Rooms.rooms do
		if same(r) and r.state == "wait" and #r.members < r.max and r.max > 1 and Rooms.of[plr] ~= r then
			return OPS.join(plr, r.id)
		end
	end
	if kind == "dun" then
		return OPS.create(plr, a, b, 1, 6)
	end
	return OPS.story(plr, a, b, 6)
end

-- ストーリーのオート（協力）：クリアのあと、ルームに残ったまま次（またはもう一度）のステージをたのむ
function OPS.autoNext(plr, ch, st)
	local r = Rooms.of[plr]
	if not r or not r.story then
		return { err = "ルームにいません" }
	end
	if typeof(ch) ~= "number" or typeof(st) ~= "number" or not Story.CH[ch] or not Story.CH[ch].st[st] then
		return { err = "設定が変です" }
	end
	local why = Rooms.canStory(plr, ch, st)
	if why then
		return { err = why }
	end
	r.anext = r.anext or {}
	r.anext[plr] = Story.key(ch, st)
	Rooms.tryAutoNext(r)
	return { ok = true }
end

function OPS.leave(plr)
	Rooms.leave(plr)
	return { ok = true }
end

function OPS.ready(plr, on)
	local r = Rooms.of[plr]
	if r then
		heal(r)
	end
	if not r or r.state ~= "wait" then
		return { err = "ルームにいません" }
	end
	if on == true and r.raid then
		local why = Rooms.canRaid(plr, r.rdiff)
		if why then
			return { err = why }
		end
	end
	r.ready[plr] = on == true or nil
	Rooms.onChange()
	return { ok = true }
end

function OPS.start(plr)
	local r = Rooms.of[plr]
	if r then
		heal(r)
	end
	if not r or r.state ~= "wait" then
		return { err = "ルームにいません" }
	end
	if r.host ~= plr then
		return { err = "ホストが出撃します" }
	end
	for _, p in r.members do
		if not r.ready[p] and not Rooms.inResult(p) then
			return { err = "全員の準備を待っています" }
		end
	end
	r.anext = nil
	dropResult(r)
	if Rooms.of[plr] ~= r then
		return { err = "ルームにいません" }
	end
	r.state = "battle"
	local er = startRoom(r)
	if er then
		return { err = er }
	end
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
	Rooms.tryAutoNext(r)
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
		heal(r)
		table.insert(list, { id = r.id, host = r.host.DisplayName, d = r.d, diff = r.diff, stage = r.stage, n = #r.members, max = r.max, st = r.state, raid = r.raid, rdiff = r.rdiff, sk = r.sk })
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
			table.insert(mem, { u = p.UserId, n = p.DisplayName, av = a and a.av, c = a and a.cls, ready = r.ready[p] == true, host = r.host == p, res = Rooms.inResult(p) or nil })
		end
		mine = { id = r.id, d = r.d, diff = r.diff, stage = r.stage, max = r.max, st = r.state, mem = mem, host = r.host.UserId, raid = r.raid, rdiff = r.rdiff, sk = r.sk }
	end
	return { list = list, mine = mine }
end

local _ = Players
return Rooms
