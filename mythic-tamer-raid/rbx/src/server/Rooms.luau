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
		if Rooms.inResult(p) or (r.team and not r.team[p]) then
			Rooms.leave(p)
		end
	end
	r.team = nil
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
	if r.plan then
		r.plan.k[plr] = nil
		r.plan.s[plr] = nil
		r.plan.ex[plr] = nil
	end
	if r.team then
		r.team[plr] = nil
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
	heal(r) -- リザルトに残っている人がいても「待ち」にもどす
	if Rooms.rooms[r.id] ~= r or r.state ~= "wait" or not r.anext or not r.story then
		return
	end
	local key
	for _, p in r.members do
		local k = r.anext[p]
		-- チームで行き先が決まったら、チームの人だけを待つ（リザルトから戻ってくる途中でも待つ）。決まっていなければ、リザルトに残っている人は待たない
		local wait = if r.team then r.team[p] == true else not Rooms.inResult(p)
		if wait then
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

-- ストーリーの協力：クリア（失敗）のあと、だれがどの行き先（次へ／くり返す／ぬける）にしているかをそろえる。
-- r.plan = { k = { [plr] = "2-1" or false }, s = { [plr] = "next"|"repeat"|"stop"|"off" }, dl = 出撃する時刻, t0, ask = ホストのお願い }
-- 全員（ぬける人以外）がそろったら6秒後、そろわないときは最長30秒で、多い行き先の人たちが一緒に出撃。ほかの人はそれぞれの設定で
local PLAN_GO, PLAN_WAIT, PLAN_MAX = 6, 15, 30
Rooms.onPlan = function(_plr: Player, _key: string | false, _team: boolean) end -- 決まった行き先を知らせる（init.server が決める）
local function parseKey(key)
	local ch, st = string.match(type(key) == "string" and key or "", "^(%d+)%-(%d+)$")
	ch, st = tonumber(ch), tonumber(st)
	if ch and st and Story.CH[ch] and Story.CH[ch].st[st] then
		return ch, st
	end
	return nil, nil
end
-- その人の行き先：自分で選んでいない人（オートがオフの人もふくむ）はホストの行き先に合わせる。そのステージがまだ開いていなければ自分の設定
local function eff(r, p)
	local P = r.plan
	if p ~= r.host and not P.ex[p] then
		local hk = P.k[r.host]
		if hk then
			local ch, st = parseKey(hk)
			if ch and Rooms.canStory(p, ch, st) == nil then
				return hk
			end
		end
	end
	return P.k[p] or false
end
local function planSettled(r): boolean
	local key
	for _, p in r.members do
		local k = eff(r, p)
		if k then
			if key and k ~= key then
				return false
			end
			key = k
		end
	end
	return key ~= nil
end
local function planTime(r)
	local P = r.plan
	local now = os.clock()
	if planSettled(r) then
		P.dl = math.min(P.dl, now + PLAN_GO)
	else
		P.dl = math.min(math.max(P.dl, now + 8), P.t0 + PLAN_MAX)
	end
end
function Rooms.planStart(r, ch: number, st: number, clear: boolean, profOf)
	if Rooms.rooms[r.id] ~= r or not r.story or #r.members < 1 then
		return
	end
	local P = { k = {}, s = {}, ex = {}, t0 = os.clock(), dl = os.clock() + PLAN_WAIT }
	for _, p in r.members do
		local d = profOf(p)
		local A = d and d.auto
		if type(A) == "table" and A.on and (A.af == "next" or A.af == "repeat") then
			local nc, ns = ch, st
			if A.af == "next" and clear then
				nc, ns = Story.after(ch, st)
			end
			P.k[p] = if nc and Rooms.canStory(p, nc, ns) == nil then Story.key(nc, ns) else false
			P.s[p] = A.af
		else
			P.k[p] = false
			P.s[p] = if type(A) == "table" and A.on then "stop" else "off"
		end
	end
	r.plan = P
	if planSettled(r) then
		P.dl = os.clock() + PLAN_GO
	end
	Rooms.onChange()
end
-- 決める：いちばん多い行き先（同じ数ならホストの行き先、なければ番号の小さい方）
local function planResolve(r)
	local P = r.plan
	local E = {}
	for _, p in r.members do
		E[p] = eff(r, p)
	end
	r.plan = nil
	local cnt = {}
	for _, p in r.members do
		local k = E[p]
		if k then
			cnt[k] = (cnt[k] or 0) + 1
		end
	end
	local keys = {}
	for k in cnt do
		table.insert(keys, k)
	end
	table.sort(keys)
	local best, bn = nil, 0
	for _, k in keys do
		if cnt[k] > bn or (cnt[k] == bn and E[r.host] == k) then
			best, bn = k, cnt[k]
		end
	end
	local team = {}
	for _, p in r.members do
		if best and E[p] == best then
			team[p] = true
		end
	end
	r.team = if best then team else nil
	r.teamT = os.clock() + 12 -- チームの人が12秒たっても戻らなければ、そろった人だけで出撃
	r.anext = nil
	for _, p in table.clone(r.members) do
		Rooms.onPlan(p, E[p] or false, team[p] == true)
	end
	Rooms.onChange()
end
function Rooms.tick()
	local now = os.clock()
	for _, r in Rooms.rooms do
		-- チームで入り直したルーム：全員そろうか25秒たったら出撃
		if r.party and r.state == "wait" and (#r.members >= r.party.n or now - r.party.t > 25) then
			r.party = nil
			for _, p in r.members do
				r.ready[p] = true
			end
			r.anext = nil
			dropResult(r)
			if Rooms.rooms[r.id] == r and #r.members > 0 then
				r.state = "battle"
				if not startRoom(r) then
					Rooms.onChange()
				end
			end
		end
		if r.plan and now >= r.plan.dl then
			planResolve(r)
		elseif r.team and r.teamT and now >= r.teamT then
			-- 戻ってこない人（スマホがスリープなど）はチームから外す。1人でも戻っていれば出撃
			r.teamT = nil
			local any = false
			for p in r.team do
				if r.anext and r.anext[p] then
					any = true
				end
			end
			if any then
				for p in table.clone(r.team) do
					if not (r.anext and r.anext[p]) then
						r.team[p] = nil
					end
				end
				Rooms.tryAutoNext(r)
			else
				r.team = nil
			end
		end
	end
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

-- チームのオート：自分の行き先を変える（key＝"2-1"、false＝今回はぬける）
function OPS.plan(plr, key)
	local r = Rooms.of[plr]
	if not r or not r.plan then
		return { err = "いまは変えられません" }
	end
	if key ~= false then
		local ch, st = parseKey(key)
		if not ch then
			return { err = "設定が変です" }
		end
		local why = Rooms.canStory(plr, ch, st)
		if why then
			return { err = why }
		end
	end
	r.plan.k[plr] = key
	r.plan.ex[plr] = true -- 自分で選んだ（ホストに合わせない）
	planTime(r)
	Rooms.onChange()
	return { ok = true }
end
-- ホスト：「みんな、これに合わせて」（ほかの人には「合わせる／ぬける」の確認が出る）
function OPS.planAsk(plr, key)
	local r = Rooms.of[plr]
	if not r or not r.plan or r.host ~= plr or not parseKey(key) then
		return { err = "いまはできません" }
	end
	r.plan.ask = key
	r.plan.k[plr] = key
	r.plan.dl = math.min(math.max(r.plan.dl, os.clock() + 10), r.plan.t0 + PLAN_MAX)
	Rooms.onChange()
	return { ok = true }
end

-- チームで入り直した（rs＝d.resume の続き）：ホストはルームを作り、ほかの人はホストのルームに入る。そろったら Rooms.tick が出撃
function OPS.party(plr, rs)
	if type(rs) ~= "table" or type(rs.pt) ~= "table" or typeof(rs.pt.h) ~= "number" or typeof(rs.pt.n) ~= "number" then
		return { err = "設定が変です" }
	end
	local h, n = rs.pt.h, math.clamp(math.floor(rs.pt.n), 1, 6)
	if plr.UserId == h then
		local res
		local ch, st = parseKey(rs.s)
		if ch then
			res = OPS.story(plr, ch, st, 6)
		elseif typeof(rs.d) == "number" then
			res = OPS.create(plr, rs.d, rs.diff, 1, 6)
		else
			return { err = "設定が変です" }
		end
		local r = Rooms.of[plr]
		if res and res.ok and r then
			r.party = { n = n, t = os.clock() }
			r.ready[plr] = true
			if not ch and typeof(rs.w) == "number" then
				r.pw = rs.w
			end
			Rooms.onChange()
		end
		return res
	end
	for _, r in Rooms.rooms do
		if r.party and r.host and r.host.UserId == h and r.state == "wait" then
			local res = OPS.join(plr, r.id)
			if res and res.ok then
				r.ready[plr] = true
				Rooms.onChange()
			end
			return res
		end
	end
	return { wait = true } -- ホストがまだ着いていない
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

-- 序章（プロローグ）：ひとりで、すぐに出撃する
function Rooms.prologue(plr: Player): string?
	Rooms.leave(plr)
	local r = { id = nextId, host = plr, d = Story.PRO.d, diff = "Normal", stage = 1, max = 1, members = { plr }, ready = {}, state = "battle", story = { pro = true }, sk = "P" }
	nextId += 1
	Rooms.rooms[r.id] = r
	Rooms.of[plr] = r
	local er = startRoom(r)
	Rooms.onChange()
	return er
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
			table.insert(mem, { u = p.UserId, n = p.DisplayName, av = a and a.av, c = a and a.cls, ready = r.ready[p] == true, host = r.host == p, res = Rooms.inResult(p) or nil, pk = if r.plan then eff(r, p) else nil, ps = if r.plan then r.plan.s[p] else nil, fh = if r.plan and p ~= r.host and not r.plan.ex[p] and r.plan.k[r.host] and eff(r, p) == r.plan.k[r.host] then true else nil })
		end
		mine = { id = r.id, d = r.d, diff = r.diff, stage = r.stage, max = r.max, st = r.state, mem = mem, host = r.host.UserId, raid = r.raid, rdiff = r.rdiff, sk = r.sk, pl = if r.plan then { dl = math.max(0, math.ceil(r.plan.dl - os.clock())), ask = r.plan.ask, ok = planSettled(r) } else nil }
	end
	return { list = list, mine = mine }
end

local _ = Players
return Rooms
