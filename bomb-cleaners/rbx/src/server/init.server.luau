--!strict
-- BOMB CLEANERS サーバー
-- フェーズ1：盤面・移動の検証・爆弾・爆風・箱・ダメージ
-- フェーズ2：HP・スキルゲージ・必殺技・ソウル・箱の再出現・時限アイテム
-- フェーズ3：CPU・3v3・撃破・再出現・勝敗（試合時間・夜明け）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(RS:WaitForChild("Config"))
local Grid = require(RS:WaitForChild("Shared"):WaitForChild("Grid"))
local Stats = require(RS:WaitForChild("Shared"):WaitForChild("Stats"))
local Data = require(script:WaitForChild("Data"))
local Board = require(script:WaitForChild("Board"))
local Plaza = require(script:WaitForChild("Plaza"))
local vipOf: (number) -> boolean = function()
	return false
end
local TPS = game:GetService("TeleportService")

-- ストーリー用のサーバーか（予約サーバー＝ストーリー。ふつうの公開サーバー＝対戦）
local STORY_MODE = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
local story = { idx = 0, cleared = false, who = "minato", n = 1, lead = 0, go = {} :: { [number]: boolean }, goT = 0, diff = 1 } -- n：みんなで来た人数、lead：募集した人
local storyJoin: (Player) -> () = function() end
local startStory: () -> () = function() end
local storyEnd: (boolean) -> () = function() end
-- 協力レイド（レイド用サーバーのときだけ raid が入る）
local coop: { raid: any, n: number, first: number, reinfT: number, started: boolean, bossMax: number, reinfN: number, bossId: number } = { raid = nil, n = 1, first = 0, reinfT = 0, started = false, bossMax = 1, reinfN = 0, bossId = 0 }
local startCoop: () -> () = function() end
local coopEnd: (boolean) -> () = function() end
-- 出発したストーリー（途中参加できるように、予約サーバーの鍵をこの対戦サーバーで覚えておく）
local storyRuns: { [number]: { code: string, stage: string, who: string, d: number, n: number, ends: number } } = {}
local runSeq = 0
local coopQ: { [string]: { uids: { number }, t0: number, kind: string?, stage: string?, who: string?, lead: number? } } = {} -- 対戦サーバーでの募集（レイド：r1…、ストーリー：s:1-1…）
local RAID_BY_ID: { [string]: any } = {}
for _, r in Config.Coop.Raids do
	RAID_BY_ID[r.id] = r
end
local R, G, MT = Config.Rule, Config.Gauge, Config.Match
local W, H = Config.Board.W, Config.Board.H

-- 通信
local ev = Instance.new("RemoteEvent")
ev.Name = "BC"
ev.Parent = RS
local posEv = Instance.new("UnreliableRemoteEvent")
posEv.Name = "BCPos"
posEv.Parent = RS
local stateEv = Instance.new("UnreliableRemoteEvent")
stateEv.Name = "BCState"
stateEv.Parent = RS

type P = {
	id: number, -- 人は UserId、CPU はマイナス
	plr: Player?, -- CPU は nil
	slot: number,
	team: number,
	char: number,
	x: number,
	y: number,
	f: number, -- 向き（1右 2左 3下 4上）
	hp: number,
	inv: number, -- 無敵の残り秒
	down: number, -- 気絶の残り秒（0＝ふつう）
	last: number,
	pass: { [number]: boolean }, -- すり抜けてよい爆弾（置いた時に重なっていた）
	bombs: number,
	lastFix: number,
	gauge: number,
	buffs: { [string]: number },
	stk: { [string]: number }, -- 重ねた数
	xb: number, -- ボム数アップを拾った数（死んだら0）
	fastT: number,
	bd: any, -- 強化ボードの効果（Stats.board）
	dashT: number?, -- うさぎの足（この時刻まで速い）
	guardUsed: boolean?, -- ロイヤルガードを使った
	ai: any, -- CPU の考え
	lv: number, -- キャラの Lv（CPU は 1）
	sp: string, -- 必殺技
	ko: number, -- この試合で倒した数
	earn: number, -- この試合のお宝コイン
	ek: string?, -- ストーリーの敵（Config.Enemies のキー）
	mhp: number?, -- 体力の上書き（レイドのボス）
	boss: boolean?, -- レイドのボス
	deadT: number?, -- 気絶した時刻（レイドの手下を片付ける）
	skin: string?, -- 着ているスキンの絵の名前（なければ普通の絵）
	bsk: string?, -- つけているボムの着せかえ（なければいつものボム）
	ougiT: number?, -- 奥義の発動待ち（この時刻まで）
	rdy: boolean?, -- チーム画面で準備OK
}
type Bomb = { x: number, y: number, owner: number, team: number, t: number, len: number, sk: string?, big: boolean? }

local grid: { { number } } = Grid.generate()
local bombs: { [number]: Bomb } = {}
local blasts: { [number]: { t: number, owners: { number }, teams: { number } } } = {}
local items: { [number]: string } = {}
local soulWarn: { [number]: number } = {}
local ents: { [number]: P } = {} -- 盤面にいる全員（人とCPU）
local rng = Random.new()
local soulT, boxT, rainT = 0, 0, 0

-- 試合
local match: any = { phase = "wait", t = 0, ko = { 0, 0 }, rings = 0, id = 0, rule = 1, ruleSeq = 0, koEnd = false, cd = nil, lobby0 = 0, leader = nil }
-- チーム画面の人のフレンドで、まだホームにいる人（この人たちが来るまでカウントしない）
local lobbyWait: { Player } = {}
local friendCache: { [string]: boolean } = {}
-- 試合の途中で抜けた人の状態（同じ試合に戻ったら続きから）
type Away = { mid: number, slot: number, char: number, hp: number, gauge: number, ko: number, earn: number, xb: number }
local away: { [number]: Away } = {}
local swapReq: { [number]: { from: number, t: number } } = {} -- チーム画面の入れかえのお願い（相手の uid → お願いした人）
local cpuSeq = 0

local function now(): number
	return os.clock()
end

local function fire(p: P, msg: any)
	if p.plr then
		ev:FireClient(p.plr, msg)
	end
end

local function itemList()
	local out = {}
	for k, kind in items do
		table.insert(out, { k % 100, k // 100, kind })
	end
	return out
end

local function snapshot()
	local bl = {}
	for _, b in bombs do
		table.insert(bl, { b.x, b.y, math.max(0, b.t - now()), b.sk or "", b.big == true })
	end
	-- 盤面は文字列で送る（0 始まりの表はそのまま送れないため）。行ごと、y＝0..H+1、x＝0..W+1
	local rows = {}
	for y = 0, H + 1 do
		local r = {}
		for x = 0, W + 1 do
			r[#r + 1] = tostring(grid[x][y])
		end
		rows[#rows + 1] = table.concat(r)
	end
	local warn = {}
	for k in soulWarn do
		table.insert(warn, { k % 100, k // 100 })
	end
	local th = if coop.raid then coop.raid.ch elseif STORY_MODE and Config.Story[story.idx] then Config.Story[story.idx].ch or 1 else 1
	return { t = "init", grid = table.concat(rows), bombs = bl, items = itemList(), warn = warn, theme = th }
end

local function sendBuffs(p: P)
	local b = {}
	for k, v in p.buffs do
		if v > 0 then
			b[k] = v
		end
	end
	fire(p, { t = "buffs", b = b, xb = p.xb, s = p.stk, bsp = p.bd.spd or 0, dash = math.max(0, (p.dashT or 0) - now()) })
end

-- 強さ（ストーリーの敵は Config.Enemies の値）
local function enemyOf(p: P): any
	return p.ek and Config.Enemies[p.ek]
end
local function pSpeed(p: P): number
	local e = enemyOf(p)
	return if e then e.speed * Config.StoryEase.SPEED else Stats.speed(p.char, p.lv) + (p.bd.spd or 0)
end
local function pBlast(p: P): number
	local e = enemyOf(p)
	return if e then math.max(0, e.blast - Config.StoryEase.BLAST) else Stats.blast(p.char, p.lv) + (p.bd.blast or 0)
end
local function pFuse(p: P): number
	if p.ek then
		return R.FUSE
	end
	return math.max(1, Stats.fuse(p.char, p.lv) - (p.bd.fuse or 0) - (if p.bd.sp == "quick" then 0.2 else 0))
end
local function pItem(p: P): number
	return if p.ek then 1 else Stats.itemRate(p.char, p.lv) + (p.bd.irate or 0)
end
local function pMaxHp(p: P): number
	if p.mhp then
		return p.mhp
	end
	local rl = Config.Rules[match.rule]
	if not STORY_MODE and rl and rl.hp then
		return rl.hp -- 一撃ルール
	end
	local e = enemyOf(p)
	if e then
		-- みんなで遊ぶストーリーは、人数に合わせて敵の体力を増やす
		local m = if STORY_MODE and not coop.raid then 1 + Config.Coop.HP_PER_PLAYER * (math.max(1, story.n) - 1) else 1
		return math.max(1, math.ceil(e.hp * Config.StoryEase.HP * m))
	end
	return Stats.maxHp(p.lv) + (p.bd.hp or 0) + (if STORY_MODE then Config.StoryEase.PLAYER_HP else 0)
end

local function speedMul(p: P): number
	local m = pSpeed(p)
	if (p.buffs.speed or 0) > 0 then
		local it = Config.Items.speed
		m *= it.mul + it.mulStk * math.max(0, (p.stk.speed or 1) - 1)
	end
	if (p.dashT or 0) > now() then
		m *= 1.3 -- うさぎの足
	end
	return m
end
local function maxBombs(p: P): number
	return R.MAX_BOMBS + p.xb + (p.bd.bomb or 0)
end
local function blastLen(p: P): number
	local it = Config.Items.fire
	return R.BLAST_LEN + pBlast(p) + (if (p.buffs.fire or 0) > 0 then it.add + it.addStk * math.max(0, (p.stk.fire or 1) - 1) else 0)
end

local function addGauge(p: P, n: number)
	if n > 0 then
		n *= 1 + (p.bd.gauge or 0)
	end
	p.gauge = math.min(G.MAX, p.gauge + n)
end

-- 夜明けで残っている範囲か
local function inside(x: number, y: number): boolean
	local r = match.rings
	return x > r and y > r and x <= W - r and y <= H - r
end

-- (x, y) にいちばん近い、立てるマス（壁・箱・爆弾のない、夜明けの内側）
local function nearestFree(x: number, y: number): (number, number)
	local best, bd = nil, math.huge
	for cx = 1, W do
		for cy = 1, H do
			if grid[cx][cy] == Grid.EMPTY and inside(cx, cy) and not bombs[Grid.key(cx, cy)] then
				local d = math.abs(cx - x) + math.abs(cy - y)
				if d < bd then
					best, bd = { cx, cy }, d
				end
			end
		end
	end
	if best then
		return best[1], best[2]
	end
	return x, y
end

local function spawnAt(p: P)
	local s = Config.Board.SPAWNS[p.slot]
	p.x, p.y = nearestFree(s[1], s[2])
	p.f = if s[1] <= W / 2 then 1 else 2
	p.pass = {}
	p.last = now()
	if p.ai then
		p.ai.dir = 0
		p.ai.think = 0
	end
	fire(p, { t = "warp", x = p.x, y = p.y, f = p.f })
end

local function newEnt(id: number, plr: Player?, slot: number, char: number): P
	return {
		id = id,
		plr = plr,
		slot = slot,
		team = if slot <= MT.TEAM_SIZE then 1 else 2,
		char = char,
		x = 0,
		y = 0,
		f = 1,
		hp = R.HP,
		lv = 1,
		sp = "burst",
		ko = 0,
		earn = 0,
		inv = 0,
		down = 0,
		last = now(),
		pass = {},
		bombs = 0,
		lastFix = 0,
		gauge = 0,
		buffs = {},
		stk = {},
		xb = 0,
		fastT = 0,
		bd = {},
		ai = if plr then nil else { think = 0, dir = 0, mode = "", react = 0 },
	}
end

-- チーム内で使っていないキャラ
local function freeChar(team: number, want: number?): number
	local used = {}
	for _, p in ents do
		if p.team == team then
			used[p.char] = true
		end
	end
	if want and not used[want] then
		return want
	end
	for i = 1, #Config.Characters do
		if not used[i] then
			return i
		end
	end
	return 1
end

-- 3v3 にそろえる：人が入る所の CPU をどかし、空いた所を CPU でうめる
local function fillTeams()
	local bySlot: { [number]: P } = {}
	for _, p in ents do
		bySlot[p.slot] = p
	end
	for slot = 1, MT.TEAM_SIZE * 2 do
		if not bySlot[slot] then
			cpuSeq += 1
			local team = if slot <= MT.TEAM_SIZE then 1 else 2
			local p = newEnt(-cpuSeq, nil, slot, 1)
			p.char = freeChar(team, nil)
			ents[p.id] = p
			bySlot[slot] = p
			if match.phase ~= "wait" then
				spawnAt(p)
			end
		end
	end
end

local function humanCount(): number
	local n = 0
	for _, p in ents do
		if p.plr then
			n += 1
		end
	end
	return n
end

-- チームの人数（人だけ）
local function humansIn(team: number): number
	local n = 0
	for _, p in ents do
		if p.plr and p.team == team then
			n += 1
		end
	end
	return n
end

-- そのチームで CPU がいるスロット（なければ空きスロット）
local function cpuSlot(team: number): number?
	local taken: { [number]: P } = {}
	for _, p in ents do
		taken[p.slot] = p
	end
	local s0 = if team == 1 then 1 else MT.TEAM_SIZE + 1
	for s = s0, s0 + MT.TEAM_SIZE - 1 do
		local q = taken[s]
		if not q or not q.plr then
			return s
		end
	end
	return nil
end

-- 人にキャラを決める：ほしいキャラを同じチームの CPU が使っていれば、CPU と取りかえる
local function giveChar(p: P, want: number)
	p.char = 0 -- 自分の今のキャラは数えない
	for _, q in ents do
		if q ~= p and q.team == p.team and q.char == want then
			if q.plr then
				p.char = freeChar(p.team, nil)
				return
			end
			q.char = 0 -- このあと空いているキャラにする
			break
		end
	end
	p.char = want
	-- 念のため：チーム内の重なりを直す
	local used = {}
	for _, q in ents do
		if q.team == p.team and q ~= p then
			if used[q.char] or q.char == p.char or q.char == 0 then
				q.char = freeChar(q.team, nil)
			end
			used[q.char] = true
		end
	end
end

-- 使いたいキャラ（セーブデータの選択）
local function wantChar(p: P): number
	local prof = p.plr and Data.get(p.id)
	if STORY_MODE and not coop.raid then
		local w = Stats.charIndex(story.who) or 1 -- そのキャラの編
		if story.n <= 1 or p.id == story.lead then
			return w
		end
		-- いっしょに来た人は自分のキャラ（主人公とはかぶらないように）
		local c = prof and Stats.charIndex(prof.sel)
		if c and c ~= w then
			return c
		end
		for i, ch in Config.Characters do
			if i ~= w and prof and prof.own[ch.id] then
				return i
			end
		end
		return if w == 1 then 2 else 1
	end
	return (prof and Stats.charIndex(prof.sel)) or Config.PLAYER_CHAR
end

-- セーブデータの Lv・必殺技を反映（CPU は Lv1・スターバースト）
local SKIN_BY_ID: { [string]: any } = {}
for _, sk in Config.Skins do
	SKIN_BY_ID[sk.id] = sk
end
local BOMB_SKIN: { [string]: any } = {}
for _, b in Config.BombSkins do
	BOMB_SKIN[b.id] = b
end
local function applyProfile(p: P)
	p.lv, p.sp, p.skin, p.bsk = 1, "burst", nil, nil
	p.bd, p.dashT = {}, nil
	local prof = p.plr and Data.get(p.id)
	if prof then
		local c = Config.Characters[p.char]
		if c and prof.own[c.id] then
			p.lv = prof.lv[c.id] or 1
			p.bd = Stats.board(c.id, prof.bn[c.id], not STORY_MODE, prof.bf[c.id])
			local sk = SKIN_BY_ID[prof.sk[c.id] or ""]
			if sk and prof.sku[sk.id] and sk.char == c.id then
				p.skin = sk.spr
			end
		end
		p.sp = prof.sp
		if prof.bs ~= "" and prof.bsu[prof.bs] and BOMB_SKIN[prof.bs] then
			p.bsk = prof.bs
		end
	end
end

local function youMsg(p: P)
	fire(p, { t = "you", char = p.char, team = p.team, lv = p.lv, maxHp = pMaxHp(p), sp = p.sp })
end

local lobbyInfo: () -> () = function() end

-- 人をどこに入れるか：人の少ないチームへ（同じなら左）。そこの CPU と入れかわる
local function addHuman(plr: Player)
	-- 同じ試合に戻ってきた：元の枠に、抜けたときの状態で戻す
	local aw = away[plr.UserId]
	away[plr.UserId] = nil
	if aw and aw.mid == match.id and (match.phase == "ready" or match.phase == "play") then
		local free = true
		for _, q in ents do
			if q.slot == aw.slot and q.plr then
				free = false -- ほかの人が入っている
			end
		end
		if free then
			for id, q in ents do
				if q.slot == aw.slot then
					ents[id] = nil
				end
			end
			local p = newEnt(plr.UserId, plr, aw.slot, 0)
			ents[p.id] = p
			giveChar(p, aw.char)
			applyProfile(p)
			p.hp = if aw.hp > 0 then math.min(aw.hp, pMaxHp(p)) else pMaxHp(p)
			p.gauge, p.ko, p.earn, p.xb = aw.gauge, aw.ko, aw.earn, aw.xb
			ev:FireClient(plr, snapshot())
			youMsg(p)
			spawnAt(p)
			sendBuffs(p)
			fillTeams()
			ev:FireClient(plr, { t = "toast", text = "試合に戻りました（続きから）" })
			return
		end
	end
	local team = if humansIn(2) < humansIn(1) then 2 else 1
	local slot = cpuSlot(team) or cpuSlot(if team == 1 then 2 else 1)
	if not slot then
		return -- 6人いっぱい（見るだけ）
	end
	for id, q in ents do
		if q.slot == slot then
			ents[id] = nil -- CPU と入れかわる
		end
	end
	local p = newEnt(plr.UserId, plr, slot, 0)
	ents[p.id] = p
	giveChar(p, wantChar(p))
	applyProfile(p)
	p.hp = pMaxHp(p)
	ev:FireClient(plr, snapshot())
	youMsg(p)
	if match.phase ~= "wait" then
		spawnAt(p)
	end
	fillTeams()
	if match.phase == "lobby" then
		match.cd = nil -- 新しい人が来たらカウントはやり直し
		lobbyInfo()
	end
end

-- 試合の前に：人の数が2人以上ちがえば、多いほうから少ないほうへ1人ずつ移す
local function balanceTeams()
	if STORY_MODE then
		return
	end
	for _ = 1, MT.TEAM_SIZE do
		local a, b = humansIn(1), humansIn(2)
		if math.abs(a - b) < 2 then
			break
		end
		local from = if a > b then 1 else 2
		local to = if from == 1 then 2 else 1
		local slot = cpuSlot(to)
		if not slot then
			break
		end
		local mover: P? = nil
		for _, p in ents do
			if p.plr and p.team == from then
				mover = p -- 最後に見つかった人
			end
		end
		if not mover then
			break
		end
		for id, q in ents do
			if q.slot == slot then
				ents[id] = nil
			end
		end
		mover.slot = slot
		mover.team = to
		giveChar(mover, wantChar(mover))
		fillTeams()
	end
end

-- チーム画面：6枠の様子を全員に配る
lobbyInfo = function()
	local slots = {}
	for _, p in ents do
		local c = Config.Characters[p.char]
		slots[p.slot] = {
			c = if c then c.id else "minato",
			n = if p.plr then p.plr.DisplayName else "",
			uid = if p.plr then p.id else 0,
			r = p.rdy == true,
			lv = p.lv,
		}
	end
	-- リーダー：いちばん先にチーム画面に来た人（いなくなったら次の人）
	if not (match.leader and ents[match.leader] and ents[match.leader].plr) then
		match.leader = nil
		for _, p in ents do
			if p.plr then
				match.leader = p.id
				break
			end
		end
	end
	local waitNames = {}
	for _, w in lobbyWait do
		table.insert(waitNames, w.DisplayName)
	end
	ev:FireAllClients({
		t = "lobby",
		sec = if match.cd then math.max(0, math.ceil(match.cd)) else -1,
		auto = math.max(0, math.ceil(MT.LOBBY_AUTO - (now() - match.lobby0))),
		wait = waitNames,
		leader = match.leader or 0,
		slots = slots,
		rule = match.rule,
	})
end
local function enterLobby()
	match.phase = "lobby"
	match.t = MT.LOBBY
	match.cd = nil
	match.forced = false
	match.lobby0 = now()
	match.leader = nil
	-- ルールは試合ごとに順番に変える
	match.ruleSeq += 1
	match.rule = (match.ruleSeq - 1) % #Config.Rules + 1
	for _, p in ents do
		p.rdy = false
		if p.plr then
			giveChar(p, wantChar(p))
			applyProfile(p)
		end
	end
	fillTeams()
	lobbyInfo()
end
-- 空いている（CPU の）枠へ移る
local function moveSlot(p: P, slot: number)
	if slot < 1 or slot > MT.TEAM_SIZE * 2 or slot == p.slot then
		return
	end
	for _, q in ents do
		if q.slot == slot and q.plr then
			return -- 人がいる
		end
	end
	for id, q in ents do
		if q.slot == slot then
			ents[id] = nil
		end
	end
	p.slot = slot
	p.team = if slot <= MT.TEAM_SIZE then 1 else 2
	p.rdy = false
	giveChar(p, wantChar(p))
	applyProfile(p)
	p.hp = pMaxHp(p)
	fillTeams()
	youMsg(p)
end

-- デイリー：日本時間の日付（通し番号）
local function today(): number
	return math.floor((os.time() + Config.Daily.TZ) / 86400)
end
local function dailyFix(prof: Data.Profile)
	local d = today()
	if prof.dm.day ~= d then
		prof.dm = { day = d, c = {}, got = {} }
	end
end
-- ミッションを数える（人だけ）
local function mCount(uid: number, id: string, n: number)
	local prof = Data.get(uid)
	if prof then
		dailyFix(prof)
		prof.dm.c[id] = (prof.dm.c[id] or 0) + n
		prof.ac[id] = (prof.ac[id] or 0) + n -- 実績もずっと数える
		if (id == "ko" or id == "win") and not STORY_MODE then
			-- 週間ランキング（対戦だけ）
			local w = Board.week()
			if prof.wk.w ~= w then
				prof.wk = { w = w, ko = 0, win = 0 }
			end
			prof.wk[id] += n
			Board.set(uid, w, prof.wk.ko, prof.wk.win)
		end
		Data.touch(uid)
	end
end

-- リーダーランクの経験値。上がったらコインとお知らせ
local function addXp(plr: Player, n: number)
	local prof = Data.get(plr.UserId)
	if not prof or n <= 0 then
		return
	end
	local RK = Config.Rank
	prof.rk.xp += n
	local got = 0
	while prof.rk.lv < RK.MAX do
		local need = RK.NEED_BASE + (prof.rk.lv - 1) * RK.NEED_STEP
		if prof.rk.xp < need then
			break
		end
		prof.rk.xp -= need
		prof.rk.lv += 1
		got += RK.REWARD * prof.rk.lv
		prof.dia = (prof.dia or 0) + RK.DIA
	end
	if got > 0 then
		prof.coins += got
		ev:FireClient(plr, { t = "rankUp", lv = prof.rk.lv, coins = got })
	end
	Data.touch(plr.UserId)
end

-- 入った人はまずホーム画面（対戦ボタンで試合に入る）
-- 仲間の開放：決まった編のステージをクリアしていたら仲間にする。新しく仲間になったキャラの名前を返す
local function checkUnlocks(prof: any): { string }
	local got = {}
	for _, c in Config.Characters do
		local u = c.unlock
		if u and u.who and not prof.own[c.id] then
			local key = if u.who == "minato" then u.stage else u.who .. ":" .. u.stage
			if prof.st[key] then
				prof.own[c.id] = true
				prof.lv[c.id] = prof.lv[c.id] or 1
				table.insert(got, c.name .. "が仲間になった！")
			end
		end
	end
	for _, sk in Config.Skins do
		local u = sk.unlock
		if u and not prof.sku[sk.id] then
			local key = if u.who == "minato" then u.stage else u.who .. ":" .. u.stage
			if prof.st[key] then
				prof.sku[sk.id] = true
				prof.sk[sk.char] = sk.id -- 手に入れたらすぐ着る
				table.insert(got, "スキン「" .. sk.name .. "」を手に入れた！（キャラ画面で着がえ）")
			end
		end
	end
	return got
end
-- 管理者（ゲームの持ち主）：服のスキンを全部使える
local ownerCache: { [number]: boolean } = {}
local function isOwner(plr: Player): boolean
	local v = ownerCache[plr.UserId]
	if v ~= nil then
		return v
	end
	if game:GetService("RunService"):IsStudio() then
		v = true
	elseif game.CreatorType == Enum.CreatorType.User then
		v = plr.UserId == game.CreatorId
	else
		local ok, rk = pcall(function()
			return plr:GetRankInGroup(game.CreatorId)
		end)
		v = ok and rk >= 255
	end
	ownerCache[plr.UserId] = v
	return v
end
-- 有料ランダムアイテム（ダイヤで引くガチャ）が使えない地域か（ロブロックスの方針）
local payBlock: { [number]: boolean } = {}
local function paidRandomBlocked(plr: Player): boolean
	local v = payBlock[plr.UserId]
	if v == nil then
		local ok, info = pcall(function()
			return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(plr)
		end)
		v = (not ok) or (info and info.ArePaidRandomItemsRestricted == true) or false
		payBlock[plr.UserId] = v
	end
	return v :: boolean
end
local function sendData(plr: Player)
	local prof = Data.get(plr.UserId)
	if prof then
		dailyFix(prof)
		if isOwner(plr) then
			prof.sku = prof.sku or {}
			for _, sk in Config.Skins do
				prof.sku[sk.id] = true
			end
		end
		if #checkUnlocks(prof) > 0 then
			Data.touch(plr.UserId)
		end
		ev:FireClient(plr, { t = "data", d = prof, inMatch = ents[plr.UserId] ~= nil, today = today(), pr = paidRandomBlocked(plr) })
	end
end
local function onJoin(plr: Player)
	Data.load(plr)
	if STORY_MODE then
		if plr.Parent then
			storyJoin(plr)
		end
		return
	end
	if plr.Parent then
		ev:FireClient(plr, snapshot())
		sendData(plr)
	end
end
Players.PlayerAdded:Connect(onJoin)
for _, plr in Players:GetPlayers() do
	task.spawn(onJoin, plr)
end
local function leaveMatch(uid: number)
	local p = ents[uid]
	if p and p.plr and not STORY_MODE and (match.phase == "ready" or match.phase == "play") then
		away[uid] = { mid = match.id, slot = p.slot, char = p.char, hp = if p.down > 0 then 0 else p.hp, gauge = p.gauge, ko = p.ko, earn = p.earn, xb = if p.down > 0 then 0 else p.xb }
	end
	if ents[uid] then
		ents[uid] = nil
		if match.phase ~= "wait" and not STORY_MODE then
			fillTeams()
			if match.phase == "lobby" then
				lobbyInfo()
			end
		end
	end
end
Players.PlayerRemoving:Connect(function(plr)
	leaveMatch(plr.UserId)
	task.spawn(Board.flush, plr.UserId)
	Data.drop(plr.UserId)
end)

-- このキャラにとって、そのマスに入れないか
-- 爆弾は、今その爆弾と少しでも重なっていれば通れる（置いた所・置かれた所から必ず出られる）
local function blockedFor(p: P, cx: number, cy: number): boolean
	local col = grid[cx]
	local v = col and col[cy]
	if v == nil or v ~= Grid.EMPTY then
		return true
	end
	local k = Grid.key(cx, cy)
	return bombs[k] ~= nil and not p.pass[k] and not Grid.overlaps(p.x, p.y, cx, cy)
end

-- クライアントから届いた位置を確かめる
posEv.OnServerEvent:Connect(function(plr, x: any, y: any, f: any)
	local p = ents[plr.UserId]
	if not p or type(x) ~= "number" or type(y) ~= "number" or x ~= x or y ~= y then
		return
	end
	if p.down > 0 or match.phase ~= "play" then
		return
	end
	local t = now()
	local dt = math.min(t - p.last, 0.5)
	p.last = t
	local ok = true
	local mul = speedMul(p)
	if p.fastT > 0 then
		mul = math.max(mul, pSpeed(p) * (Config.Items.speed.mul + Config.Items.speed.mulStk * 2))
	end
	local allow = R.SPEED * mul * dt * Config.Net.SLACK + Config.Net.SLACK_ADD
	if math.abs(x - p.x) + math.abs(y - p.y) > allow then
		ok = false
	end
	if ok and math.min(math.abs(x - Grid.round(x)), math.abs(y - Grid.round(y))) > 0.05 then
		ok = false
	end
	if ok then
		for _, c in Grid.cellsAt(x, y) do
			if blockedFor(p, c[1], c[2]) then
				ok = false
				break
			end
		end
	end
	if ok then
		p.x, p.y = x, y
		if type(f) == "number" and f >= 1 and f <= 4 then
			p.f = math.floor(f)
		end
	elseif t - p.lastFix > 0.2 then
		p.lastFix = t
		ev:FireClient(plr, { t = "warp", x = p.x, y = p.y, f = p.f })
	end
end)

local hurt: (P, P?) -> ()
local ougiBy: P? = nil -- いま奥義でダメージを与えている人（奥義での撃破を数える）

-- 爆発（誘爆もまとめて）
local function explode(first: number)
	local queue = { first }
	local cells: { { number } } = {}
	local boxes: { { number } } = {}
	local drops: { { any } } = {}
	local blown: { { number } } = {}
	local treasures: { { any } } = {}
	local t = now()
	local function addBlast(cx: number, cy: number, b: Bomb)
		local k = Grid.key(cx, cy)
		local e = blasts[k]
		if not e or e.t < t then
			e = { t = t + R.BLAST_TIME, owners = {}, teams = {} }
			blasts[k] = e
		end
		e.t = t + R.BLAST_TIME
		table.insert(e.owners, b.owner)
		table.insert(e.teams, b.team)
		table.insert(cells, { cx, cy, b.sk or "" })
	end
	while #queue > 0 do
		local k = table.remove(queue, 1) :: number
		local b = bombs[k]
		if b then
			bombs[k] = nil
			table.insert(blown, { b.x, b.y })
			local op = ents[b.owner]
			if op then
				op.bombs = math.max(0, op.bombs - 1)
			end
			for _, q in ents do
				q.pass[k] = nil
			end
			addBlast(b.x, b.y, b)
			-- 1マスに爆風を広げる（箱で止まるときは true）
			local function hitCell(cx: number, cy: number, v: number): boolean
				addBlast(cx, cy, b)
				if v == Grid.BOX then
					grid[cx][cy] = Grid.EMPTY
					table.insert(boxes, { cx, cy })
					local rate = 1
					if op and op.plr then
						mCount(op.id, "box", 1)
					end
					if op then
						addGauge(op, if op.bd.sp == "boxGauge" then G.BOX * 2 else G.BOX)
						rate = pItem(op) * (if op.bd.sp == "luckyBox" then 1.5 else 1)
						-- お宝（コイン。勝敗には関係しない）
						local prof = op.plr and Data.get(op.id)
						if prof and rng:NextNumber() < Config.Coins.TREASURE_RATE then
							local sum = 0
							for _, tr in Config.Coins.TREASURE do
								sum += tr.w
							end
							local r2 = rng:NextNumber() * sum
							for _, tr in Config.Coins.TREASURE do
								r2 -= tr.w
								if r2 < 0 then
									prof.coins += tr.n
									op.earn += tr.n
									Data.touch(op.id)
									table.insert(treasures, { cx, cy, tr.kind, tr.n, op.id })
									break
								end
							end
						end
					end
					local r = rng:NextNumber()
					for _, id in Config.ITEM_ORDER do
						r -= Config.Items[id].rate * rate
						if r < 0 then
							items[Grid.key(cx, cy)] = id
							table.insert(drops, { cx, cy, id })
							break
						end
					end
					return true -- 箱で止まる
				end
				local k2 = Grid.key(cx, cy)
				if bombs[k2] then
					table.insert(queue, k2) -- 誘爆
				end
				return false
			end
			if b.big then
				-- スターのボム：まわり 5×5（壁のマスはとばす）
				for ox = -2, 2 do
					for oy = -2, 2 do
						if ox ~= 0 or oy ~= 0 then
							local cx, cy = b.x + ox, b.y + oy
							local col = grid[cx]
							local v = col and col[cy]
							if v ~= nil and v ~= Grid.WALL then
								hitCell(cx, cy, v)
							end
						end
					end
				end
			else
				local pierce = if op and op.bd.sp == "pierce" then 1 else 0 -- つらぬく爆風：箱を1つ通りぬける
				for _, d in Grid.DIRS do
					local left = pierce
					for i = 1, b.len do
						local cx, cy = b.x + d[1] * i, b.y + d[2] * i
						local col = grid[cx]
						local v = col and col[cy]
						if v == nil or v == Grid.WALL then
							break
						end
						if hitCell(cx, cy, v) then
							if left <= 0 then
								break
							end
							left -= 1
						end
					end
				end
			end
		end
	end
	ev:FireAllClients({ t = "boom", bombs = blown, cells = cells, boxes = boxes, drops = drops, treasures = treasures, dur = R.BLAST_TIME })
end

hurt = function(p: P, by: P?)
	if p.down > 0 or match.phase ~= "play" then
		return
	end
	-- ロイヤルガード（クイーンセレナ）：試合ごとに最初の1回はダメージなし
	if p.bd.sp == "royalGuard" and not p.guardUsed then
		p.guardUsed = true
		p.inv = R.HIT_INVULN
		ev:FireAllClients({ t = "guard", uid = p.id })
		return
	end
	p.hp -= 1
	p.inv = (if STORY_MODE and p.plr then Config.StoryEase.INVULN else R.HIT_INVULN) + (p.bd.inv or 0)
	addGauge(p, G.HURT)
	if by and by ~= p and by.team ~= p.team then
		addGauge(by, G.HIT)
	end
	if p.hp <= 0 then
		-- 気絶（目を回す）→ 3秒後に再出現。相手チームの撃破数 +1。時限アイテムは解除
		p.down = MT.RESPAWN
		p.buffs = {}
		p.stk = {}
		p.xb = 0
		sendBuffs(p)
		local other = if p.team == 1 then 2 else 1
		match.ko[other] += 1
		local rl = Config.Rules[match.rule]
		if not STORY_MODE and rl and rl.KO and match.ko[other] >= rl.KO then
			match.koEnd = true -- 先取ルール：ここで試合終了
		end
		if by and by.team ~= p.team then
			by.ko += 1
			if by.plr then
				mCount(by.id, "ko", 1)
				if ougiBy == by then
					mCount(by.id, "ougiko", 1)
				end
			end
		end
		ev:FireAllClients({ t = "down", uid = p.id, by = if by then by.id else nil })
	end
	ev:FireAllClients({ t = "hit", uid = p.id, hp = p.hp })
end

local TDIR = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } -- 向き 1右 2左 3下 4上

-- ボムが着地・停止できるマスか（床・中・ボムなし）
local function bombFree(x: number, y: number): boolean
	local col = grid[x]
	return col ~= nil and col[y] == Grid.EMPTY and inside(x, y) and not bombs[Grid.key(x, y)]
end

-- 置いてあるボムを別のマスへ動かす（手ぶくろ・キック）。arc：投げ（放物線）
local function moveBomb(k: number, tx: number, ty: number, dur: number, arc: boolean)
	local b = bombs[k]
	if not b then
		return
	end
	local fx, fy = b.x, b.y
	bombs[k] = nil
	for _, q in ents do
		q.pass[k] = nil
	end
	b.x, b.y = tx, ty
	local nk = Grid.key(tx, ty)
	bombs[nk] = b
	-- 着くまでに爆発しないように、少しだけ延ばす
	b.t = math.max(b.t, now() + dur + 0.4)
	for _, q in ents do
		if Grid.overlaps(q.x, q.y, tx, ty) then
			q.pass[nk] = true
		end
	end
	ev:FireAllClients({ t = "bmove", fx = fx, fy = fy, tx = tx, ty = ty, dur = dur, arc = arc, fuse = b.t - now() })
end

-- 手ぶくろ：足元か、向いている前のマスのボムを dist マス先へ（壁をこえる。だめなら、もっと先へ）
local function throwBomb(p: P): boolean
	local d = TDIR[p.f] or TDIR[1]
	local cx, cy = Grid.round(p.x), Grid.round(p.y)
	local k = Grid.key(cx, cy)
	if not bombs[k] then
		k = Grid.key(cx + d[1], cy + d[2])
		if not bombs[k] then
			return false
		end
	end
	local b = bombs[k]
	for i = Config.Items.glove.dist, math.max(W, H) do
		local x, y = b.x + d[1] * i, b.y + d[2] * i
		if not grid[x] or grid[x][y] == nil then
			break
		end
		if bombFree(x, y) then
			moveBomb(k, x, y, 0.35, true)
			return true
		end
	end
	return false
end

-- キック：となりのボムを向こうへ転がす（何かに当たる手前で止まる）
local function kickBomb(p: P, bx: number, by: number)
	if (p.buffs.kick or 0) <= 0 or p.down > 0 or match.phase ~= "play" then
		return
	end
	local k = Grid.key(bx, by)
	if not bombs[k] then
		return
	end
	local cx, cy = Grid.round(p.x), Grid.round(p.y)
	local dx, dy = bx - cx, by - cy
	if math.abs(dx) + math.abs(dy) ~= 1 then
		return
	end
	local occ: { [number]: boolean } = {}
	for _, q in ents do
		if q.down <= 0 then
			for _, c in Grid.cellsAt(q.x, q.y) do
				occ[Grid.key(c[1], c[2])] = true
			end
		end
	end
	local tx, ty = bx, by
	for _ = 1, math.max(W, H) do
		local x, y = tx + dx, ty + dy
		if not bombFree(x, y) or occ[Grid.key(x, y)] or items[Grid.key(x, y)] then
			break
		end
		tx, ty = x, y
	end
	if tx ~= bx or ty ~= by then
		moveBomb(k, tx, ty, (math.abs(tx - bx) + math.abs(ty - by)) / 10, false)
	end
end

-- ax, ay：人が画面で立っている位置（サーバーの位置から近ければこちらのマスに置く）
local function placeBomb(p: P, ax: number?, ay: number?): boolean
	if p.down > 0 or match.phase ~= "play" then
		return false
	end
	-- 手ぶくろ：近くにボムがあれば投げる
	if (p.buffs.glove or 0) > 0 and throwBomb(p) then
		return true
	end
	if p.bombs >= maxBombs(p) then
		return false
	end
	local cx, cy = Grid.round(p.x), Grid.round(p.y)
	if ax and ay and math.abs(ax - p.x) + math.abs(ay - p.y) <= 1.0 then
		local bx, by = Grid.round(ax), Grid.round(ay)
		local col = grid[bx]
		if col and col[by] == Grid.EMPTY then
			cx, cy = bx, by
		end
	end
	local fromX, fromY = cx, cy
	local big = (p.buffs.star or 0) > 0
	if big then
		-- スター：大きいボムを5マス先へ投げる（だめなら手前のマス。どこもだめなら足元）
		local d = TDIR[p.f] or TDIR[1]
		for i = Config.Items.star.dist, 1, -1 do
			local x, y = fromX + d[1] * i, fromY + d[2] * i
			if bombFree(x, y) then
				cx, cy = x, y
				break
			end
		end
	end
	local k = Grid.key(cx, cy)
	if bombs[k] or grid[cx][cy] ~= Grid.EMPTY then
		return false
	end
	local fuse = pFuse(p) + (if big and (cx ~= fromX or cy ~= fromY) then 0.35 else 0)
	bombs[k] = { x = cx, y = cy, owner = p.id, team = p.team, t = now() + fuse, len = blastLen(p), sk = p.bsk, big = if big then true else nil }
	p.bombs += 1
	for _, q in ents do
		if Grid.overlaps(q.x, q.y, cx, cy) then
			q.pass[k] = true -- 置いた時に重なっていた人は離れるまでOK
		end
	end
	ev:FireAllClients({ t = "bomb", x = cx, y = cy, fuse = fuse, uid = p.id, sk = p.bsk, big = big, fx = fromX, fy = fromY })
	if p.bd.sp == "bombDash" then
		-- 夜のはや足（カイト）：ボムを置くと少しのあいだ速い
		p.dashT = math.max(p.dashT or 0, now() + 1.5)
		if p.plr then
			sendBuffs(p)
			local mid = match.id
			task.delay(1.6, function()
				if match.id == mid and p.plr then
					sendBuffs(p)
				end
			end)
		end
	end
	return true
end

local SP_BY_ID: { [string]: any } = {}
for _, sp in Config.Specials do
	SP_BY_ID[sp.id] = sp
end
local FDIR = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

local function doOugi(p: P): boolean
	local cx, cy = Grid.round(p.x), Grid.round(p.y)
	local function canHit(q: P): boolean
		return q ~= p and q.team ~= p.team and q.down <= 0 and q.inv <= 0
	end
	-- マスの集合に入っている敵にダメージ
	-- dmg：1人あたりのダメージ（強化ボードで2になることがある）。noInv：無敵中でも当てる（往復の戻り）
	local function hitCells(hitSet: { [number]: boolean }, dmg: number?, noInv: boolean?)
		ougiBy = p
		for _, q in ents do
			if canHit(q) or (noInv and q ~= p and q.team ~= p.team and q.down <= 0) then
				for _, c in Grid.cellsAt(q.x, q.y) do
					if hitSet[Grid.key(c[1], c[2])] then
						for _ = 1, dmg or 1 do
							hurt(q, p)
						end
						break
					end
				end
			end
		end
		ougiBy = nil
	end
	local bo1, bo2 = p.bd.o1 == true, p.bd.o2 == true -- 強化ボードの奥義マス
	local ch = if p.ek then nil else Config.Characters[p.char]
	local oid = if ch and Config.Ougi[ch.id] then ch.id else ""
	local function blocked(x: number, y: number): boolean
		local col = grid[x]
		return not col or col[y] == nil or col[y] ~= Grid.EMPTY or bombs[Grid.key(x, y)] ~= nil or not inside(x, y)
	end

	if oid == "minato" then
		-- スターダッシュ：向いている方へ突進（壁・箱・爆弾の手前で止まる）
		local d = FDIR[p.f] or FDIR[1]
		local cells = { { cx, cy } }
		local hitSet: { [number]: boolean } = { [Grid.key(cx, cy)] = true }
		local ex, ey = cx, cy
		for i = 1, (if bo1 then 7 else Config.Ougi.minato.LEN) do
			local x, y = cx + d[1] * i, cy + d[2] * i
			if blocked(x, y) then
				break
			end
			ex, ey = x, y
			table.insert(cells, { x, y })
			hitSet[Grid.key(x, y)] = true
		end
		p.x, p.y = ex, ey
		p.pass = {}
		p.last = now()
		p.inv = math.max(p.inv, if bo2 then 1.6 else 0.6)
		ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, cells = cells, x = ex, y = ey, f = p.f })
		if p.plr then
			fire(p, { t = "warp", x = ex, y = ey, f = p.f })
		end
		hitCells(hitSet)
		return true
	elseif oid == "chloe" then
		-- 蒼の十字：上下左右、盤面の端まで（壁も箱もつきぬける）
		local cells = { { cx, cy } }
		local hitSet: { [number]: boolean } = { [Grid.key(cx, cy)] = true }
		local wd = if bo2 then 1 else 0 -- ワイド十字：幅3マス
		for _, d in FDIR do
			for i = 1, math.max(W, H) do
				local x, y = cx + d[1] * i, cy + d[2] * i
				if x < 1 or y < 1 or x > W or y > H then
					break
				end
				for w = -wd, wd do
					local x2, y2 = x + d[2] * w, y + d[1] * w
					if x2 >= 1 and y2 >= 1 and x2 <= W and y2 <= H and not hitSet[Grid.key(x2, y2)] then
						table.insert(cells, { x2, y2 })
						hitSet[Grid.key(x2, y2)] = true
					end
				end
			end
		end
		ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, cells = cells, x = cx, y = cy })
		hitCells(hitSet, if bo1 then 2 else 1)
		return true
	elseif oid == "rin" then
		-- メカボム・カーニバル：敵の近くにばらまいて、少しあとに十字1マスで爆発
		local O0 = Config.Ougi.rin
		local O = { N = if bo1 then 9 else O0.N, DELAY = if bo2 then 0.6 else O0.DELAY }
		local picks: { { number } } = {}
		local used: { [number]: boolean } = {}
		local function add(x: number, y: number)
			local k = Grid.key(x, y)
			local col = grid[x]
			if #picks < O.N and not used[k] and col and col[y] == Grid.EMPTY and inside(x, y) then
				used[k] = true
				table.insert(picks, { x, y })
			end
		end
		local foes = {}
		for _, q in ents do
			if canHit(q) then
				table.insert(foes, q)
			end
		end
		for _, q in foes do
			add(Grid.round(q.x), Grid.round(q.y))
		end
		for _ = 1, 40 do
			if #picks >= O.N then
				break
			end
			local q = foes[rng:NextInteger(1, math.max(#foes, 1))]
			local bx, by = cx, cy
			if q then
				bx, by = Grid.round(q.x), Grid.round(q.y)
			end
			add(bx + rng:NextInteger(-2, 2), by + rng:NextInteger(-2, 2))
		end
		ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, cells = picks, x = cx, y = cy, delay = O.DELAY })
		local mid = match.id
		task.delay(O.DELAY, function()
			if match.id ~= mid or match.phase ~= "play" then
				return
			end
			local cells: { { number } } = {}
			local hitSet: { [number]: boolean } = {}
			for _, c in picks do
				local k = Grid.key(c[1], c[2])
				if not hitSet[k] then
					hitSet[k] = true
					table.insert(cells, { c[1], c[2] })
				end
				for _, d in FDIR do
					local x, y = c[1] + d[1], c[2] + d[2]
					local col = grid[x]
					local k2 = Grid.key(x, y)
					if col and col[y] == Grid.EMPTY and not hitSet[k2] then
						hitSet[k2] = true
						table.insert(cells, { x, y })
					end
				end
			end
			ev:FireAllClients({ t = "boom", bombs = {}, cells = cells, boxes = {}, drops = {}, treasures = {}, dur = R.BLAST_TIME, tint = "rin" })
			hitCells(hitSet)
		end)
		return true
	elseif oid == "hanachan" or oid == "sanen" then
		-- ピンクヒョウ・ダッシュ（SANEN はうさぎ。中身は同じ）：向いている方へ盤面の端まで（壁も箱もこえる）。幅3マス
		local d = FDIR[p.f] or FDIR[1]
		local cells = { { cx, cy } }
		local hitSet: { [number]: boolean } = {}
		local px, py = d[2], d[1] -- 横の向き
		local wd = if bo2 then 2 else 1 -- ワイド：幅5マス
		local ex, ey = cx, cy
		for i = 0, math.max(W, H) do
			local x, y = cx + d[1] * i, cy + d[2] * i
			if x < 1 or y < 1 or x > W or y > H then
				break
			end
			ex, ey = x, y
			if i > 0 then
				table.insert(cells, { x, y })
			end
			for w = -wd, wd do
				hitSet[Grid.key(x + px * w, y + py * w)] = true
			end
		end
		-- おみやげダッシュ（はなちん）：通り道の空いたマスにアイテムを3個まで
		if bo1 and oid == "hanachan" then
			local free = {}
			for _, c in cells do
				local col = grid[c[1]]
				local k = Grid.key(c[1], c[2])
				if col and col[c[2]] == Grid.EMPTY and not items[k] and not bombs[k] and inside(c[1], c[2]) then
					table.insert(free, c)
				end
			end
			local drops = {}
			for _ = 1, 3 do
				if #free == 0 then
					break
				end
				local c = table.remove(free, rng:NextInteger(1, #free))
				local list = {}
				for _, id in Config.ITEM_ORDER do
					if id ~= "soul" then
						table.insert(list, id)
					end
				end
				local id = list[rng:NextInteger(1, #list)]
				items[Grid.key(c[1], c[2])] = id
				table.insert(drops, { c[1], c[2], id })
			end
			if #drops > 0 then
				local mid = match.id
				task.delay(0.5, function()
					if match.id == mid then
						for _, dp in drops do
							if items[Grid.key(dp[1], dp[2])] == dp[3] then
								ev:FireAllClients({ t = "item", x = dp[1], y = dp[2], kind = dp[3] })
							end
						end
					end
				end)
			end
		end
		-- うさぎの往復（SANEN）：はしから戻ってきて、もう一度当たる
		if bo1 and oid == "sanen" then
			local mid = match.id
			local back = ({ 2, 1, 4, 3 })[p.f] or 2
			task.delay(0.7, function()
				if match.id ~= mid or match.phase ~= "play" then
					return
				end
				local bcells = {}
				for i = #cells, 1, -1 do
					table.insert(bcells, cells[i])
				end
				ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, cells = bcells, x = ex, y = ey, f = back, hits = {} })
				hitCells(hitSet, 1, true)
			end)
		end
		local hits = {}
		for _, q in ents do
			if canHit(q) then
				for _, c in Grid.cellsAt(q.x, q.y) do
					if hitSet[Grid.key(c[1], c[2])] then
						table.insert(hits, { q.x, q.y })
						break
					end
				end
			end
		end
		ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, cells = cells, x = cx, y = cy, f = p.f, hits = hits })
		hitCells(hitSet)
		return true
	elseif oid == "surao" then
		-- ファイアシュート：向いている方へボールが飛ぶ。壁・箱・敵で止まって 3×3 爆発
		local d = FDIR[p.f] or FDIR[1]
		local enemyAt: { [number]: boolean } = {}
		for _, q in ents do
			if canHit(q) then
				for _, c in Grid.cellsAt(q.x, q.y) do
					enemyAt[Grid.key(c[1], c[2])] = true
				end
			end
		end
		local ex, ey = cx, cy
		local thru = if bo2 then 2 else 0 -- スルーパス：敵を2人までつらぬく
		local hitSet: { [number]: boolean } = {}
		for i = 1, math.max(W, H) do
			local x, y = cx + d[1] * i, cy + d[2] * i
			local col = grid[x]
			if not col or col[y] == nil or col[y] ~= Grid.EMPTY or not inside(x, y) then
				break
			end
			ex, ey = x, y
			if enemyAt[Grid.key(x, y)] then
				if thru <= 0 then
					break
				end
				thru -= 1
				hitSet[Grid.key(x, y)] = true
			end
		end
		local cells: { { number } } = {}
		local rr = if bo1 then 2 else 1 -- ビッグバン：5×5
		for ox = -rr, rr do
			for oy = -rr, rr do
				hitSet[Grid.key(ex + ox, ey + oy)] = true
				local col = grid[ex + ox]
				if col and col[ey + oy] == Grid.EMPTY then
					table.insert(cells, { ex + ox, ey + oy })
				end
			end
		end
		local dist = math.abs(ex - cx) + math.abs(ey - cy)
		local fly = math.clamp(dist * 0.05, 0.15, 0.6)
		ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, x = cx, y = cy, ex = ex, ey = ey, f = p.f, fly = fly, cells = cells })
		local mid = match.id
		task.delay(fly, function()
			if match.id ~= mid or match.phase ~= "play" then
				return
			end
			hitCells(hitSet)
		end)
		return true
	elseif oid == "kaito" then
		-- ナイトデリバリー：向いている方へ自転車で走りぬけ、通り道に配達ボックスを置く。少しあとに十字に爆発
		local O = Config.Ougi.kaito
		local d = FDIR[p.f] or FDIR[1]
		local path: { { number } } = {}
		local free: { { number } } = {}
		for i = 1, math.max(W, H) do
			local x, y = cx + d[1] * i, cy + d[2] * i
			if x < 1 or y < 1 or x > W or y > H then
				break
			end
			table.insert(path, { x, y })
			local col = grid[x]
			if col and col[y] == Grid.EMPTY and inside(x, y) then
				table.insert(free, { x, y })
			end
		end
		local nBox = if bo2 then O.N + 2 else O.N
		local len = O.LEN + (if bo1 then 1 else 0)
		local drops: { { number } } = {}
		if #free > 0 then
			for j = 1, math.min(nBox, #free) do
				local idx = math.clamp(math.floor(#free * j / (math.min(nBox, #free) + 1) + 0.5), 1, #free)
				local c = free[idx]
				local dup = false
				for _, o in drops do
					if o[1] == c[1] and o[2] == c[2] then
						dup = true
					end
				end
				if not dup then
					table.insert(drops, c)
				end
			end
		end
		ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, cells = path, drops = drops, x = cx, y = cy, dx = d[1], dy = d[2], delay = O.DELAY })
		local mid = match.id
		task.delay(O.DELAY, function()
			if match.id ~= mid or match.phase ~= "play" then
				return
			end
			local cells: { { any } } = {}
			local hitSet: { [number]: boolean } = {}
			local function addC(x: number, y: number)
				local k = Grid.key(x, y)
				if not hitSet[k] then
					hitSet[k] = true
					table.insert(cells, { x, y, "parcel" })
				end
			end
			for _, c in drops do
				addC(c[1], c[2])
				for _, dd in FDIR do
					for i = 1, len do
						local x, y = c[1] + dd[1] * i, c[2] + dd[2] * i
						local col = grid[x]
						if not col or col[y] ~= Grid.EMPTY then
							break
						end
						addC(x, y)
					end
				end
			end
			if #cells > 0 then
				ev:FireAllClients({ t = "boom", bombs = drops, cells = cells, boxes = {}, drops = {}, treasures = {}, dur = R.BLAST_TIME })
				hitCells(hitSet)
			end
		end)
		return true
	elseif oid == "nqserena" then
		-- ミッドナイト・クラウン：敵全員の足元に影 → 少しあとに王冠が落ちる（動けばよけられる）
		local wait = if bo2 then 0.6 else Config.Ougi.nqserena.DELAY
		local rr = if bo1 then 1 else 0
		local marks: { { number } } = {}
		local hitSet: { [number]: boolean } = {}
		for _, q in ents do
			if canHit(q) then
				local mx, my = Grid.round(q.x), Grid.round(q.y)
				table.insert(marks, { mx, my })
				for ox = -rr, rr do
					for oy = -rr, rr do
						hitSet[Grid.key(mx + ox, my + oy)] = true
					end
				end
			end
		end
		ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, cells = marks, x = cx, y = cy, delay = wait, r = rr })
		local mid = match.id
		task.delay(wait, function()
			if match.id ~= mid or match.phase ~= "play" then
				return
			end
			hitCells(hitSet)
		end)
		return true
	elseif oid == "serena" then
		-- ゴールデンフィナーレ：まわり5×5の敵にダメージ、箱はこわれてアイテム確定
		local rad = Config.Ougi.serena.R + (if bo1 then 1 else 0)
		if bo2 then
			p.inv = math.max(p.inv, 2)
		end
		local hitSet: { [number]: boolean } = {}
		local boxes: { { number } } = {}
		local drops: { { any } } = {}
		local cells: { { number } } = {}
		for x = cx - rad, cx + rad do
			for y = cy - rad, cy + rad do
				local col = grid[x]
				if col and col[y] ~= nil and col[y] ~= Grid.WALL then
					hitSet[Grid.key(x, y)] = true
					table.insert(cells, { x, y })
					if col[y] == Grid.BOX then
						col[y] = Grid.EMPTY
						table.insert(boxes, { x, y })
						local id = Config.ITEM_ORDER[rng:NextInteger(1, #Config.ITEM_ORDER)]
						items[Grid.key(x, y)] = id
						table.insert(drops, { x, y, id })
					end
				end
			end
		end
		ev:FireAllClients({ t = "ougi", k = oid, uid = p.id, cells = cells, x = cx, y = cy, r = rad, boxes = boxes, drops = drops })
		hitCells(hitSet)
		return true
	end
	-- それ以外（ストーリーの敵など）：スターバースト
	local rad = Config.Special.RADIUS
	ev:FireAllClients({ t = "burst", x = cx, y = cy, r = rad, uid = p.id })
	for _, q in ents do
		if canHit(q) then
			if math.abs(Grid.round(q.x) - cx) <= rad and math.abs(Grid.round(q.y) - cy) <= rad then
				for _ = 1, Config.Special.DAMAGE do
					hurt(q, p)
				end
			end
		end
	end
	return true
end

-- 奥義：ゲージを使って、カットインのあいだ少し待ってから発動（そのあいだは無敵）
local function special(p: P): boolean
	if p.down > 0 or match.phase ~= "play" or p.gauge < G.MAX or (p.ougiT or 0) > now() then
		return false
	end
	p.gauge = 0
	if p.plr then
		mCount(p.id, "ougi", 1)
	end
	if p.bd.sp == "ougiDash" then
		p.dashT = now() + Config.OUGI_WAIT + 4
		task.delay(Config.OUGI_WAIT + 4.1, function()
			if p.plr then
				sendBuffs(p)
			end
		end)
		if p.plr then
			sendBuffs(p)
		end
	end
	local wait = Config.OUGI_WAIT
	p.ougiT = now() + wait
	p.inv = math.max(p.inv, wait + 0.2)
	local ch = if p.ek then nil else Config.Characters[p.char]
	ev:FireAllClients({ t = "ougiStart", uid = p.id, k = if ch and Config.Ougi[ch.id] then ch.id else "", team = p.team, sk = p.skin })
	local mid = match.id
	task.delay(wait, function()
		if match.id ~= mid or match.phase ~= "play" or ents[p.id] ~= p or p.down > 0 then
			return
		end
		doOugi(p)
	end)
	return true
end

------------------------------------------------------------------
-- ストーリー
------------------------------------------------------------------
local function storyIndex(id: string): number?
	for i, st in Config.Story do
		if st.id == id then
			return i
		end
	end
	return nil
end
-- 記録のキー（ミナトは "1-1"、ほかは "chloe:1-1"）
local function skey(who: string, id: string): string
	return if who == "minato" then id else who .. ":" .. id
end
-- そのステージに入れるか（そのキャラが仲間で、最初のステージか、ひとつ前をクリア済み）
local function storyOpen(prof: Data.Profile, who: string, idx: number): boolean
	if not prof.own[who] then
		return false
	end
	return idx == 1 or prof.st[skey(who, Config.Story[idx - 1].id)] ~= nil
end
-- 今のステージを全員に知らせる（クライアントは出撃前の会話を出す）
local function storyAnnounce()
	local st = Config.Story[story.idx]
	story.go = {}
	story.goT = 0
	for _, plr in Players:GetPlayers() do
		ev:FireClient(plr, { t = "mode", story = true, stage = st.id, who = story.who })
	end
end
storyJoin = function(plr: Player)
	local prof = Data.get(plr.UserId)
	local jd = plr:GetJoinData()
	local td = jd and jd.TeleportData
	if type(td) == "table" and td.mode == "coop" and type(td.raid) == "string" and RAID_BY_ID[td.raid] then
		-- 協力レイド：仲間がそろうか時間がたったら始める
		if not coop.raid then
			coop.raid = RAID_BY_ID[td.raid]
			coop.n = math.clamp(if type(td.n) == "number" then math.floor(td.n) else 1, 1, Config.Coop.MAX)
			coop.first = now()
		end
		if not ents[plr.UserId] then
			local slot = 1
			for _, q in ents do
				if q.plr then
					slot += 1
				end
			end
			local p = newEnt(plr.UserId, plr, math.min(slot, MT.TEAM_SIZE), 1)
			ents[p.id] = p
			-- 途中から：同じ枠の味方 CPU と入れかわる
			for id, q in ents do
				if not q.plr and q.team == 1 and q.slot == p.slot then
					ents[id] = nil
				end
			end
			giveChar(p, wantChar(p))
			applyProfile(p)
			p.hp = pMaxHp(p)
			if match.phase ~= "wait" then
				spawnAt(p)
			end
		end
		ev:FireClient(plr, snapshot())
		sendData(plr)
		ev:FireClient(plr, { t = "mode", story = true, coop = coop.raid.id, stage = "", who = "minato", n = coop.n, boss = coop.bossId })
		return
	end
	local idx = (type(td) == "table" and type(td.stage) == "string" and storyIndex(td.stage)) or 1
	local who = if type(td) == "table" and type(td.who) == "string" and Stats.charIndex(td.who) then td.who else "minato"
	local group = type(td) == "table" and type(td.n) == "number" and td.n > 1 and type(td.lead) == "number"
	if not group then
		if prof and not prof.own[who] then
			who = "minato"
		end
		while idx > 1 and not (prof and storyOpen(prof, who, idx)) do
			idx -= 1
		end
	end
	if story.idx == 0 then
		story.idx = idx
		story.who = who
		story.diff = if type(td) == "table" and type(td.d) == "number" and Config.StoryDiff[math.floor(td.d)] then math.floor(td.d) else 1
		if group then
			-- みんなで遊ぶ（募集した人の編・ステージ。対戦サーバーで確認ずみ）
			story.n = math.clamp(math.floor(td.n), 1, Config.Coop.MAX)
			story.lead = td.lead
		end
	end
	if not ents[plr.UserId] then
		local slot = 1
		for _, q in ents do
			if q.plr then
				slot += 1
			end
		end
		if slot > Config.Coop.MAX then
			-- 満員：対戦サーバーへもどす
			ev:FireClient(plr, { t = "toast", text = "満員だったので、もどります" })
			task.spawn(function()
				pcall(function()
					TPS:TeleportAsync(game.PlaceId, { plr })
				end)
			end)
			return
		end
		local p = newEnt(plr.UserId, plr, math.min(slot, MT.TEAM_SIZE), 1)
		ents[p.id] = p
		-- 途中から：同じ枠の味方 CPU と入れかわる
		for id, q in ents do
			if not q.plr and q.team == 1 and q.slot == p.slot and id ~= p.id then
				ents[id] = nil
			end
		end
		giveChar(p, wantChar(p))
		applyProfile(p)
		p.hp = pMaxHp(p)
		if match.phase == "play" or match.phase == "ready" then
			-- 戦いの最中：仲間のそばに出る
			local ally: P? = nil
			for _, q in ents do
				if q.plr and q.id ~= p.id and q.team == 1 then
					ally = q
					break
				end
			end
			if ally then
				p.x, p.y = nearestFree(ally.x, ally.y)
				p.f = ally.f
				p.pass = {}
				p.last = now()
				fire(p, { t = "warp", x = p.x, y = p.y, f = p.f })
			else
				spawnAt(p)
			end
			story.n = math.max(story.n, humanCount())
		end
	end
	ev:FireClient(plr, snapshot())
	sendData(plr)
	ev:FireClient(plr, { t = "mode", story = true, stage = Config.Story[story.idx].id, who = story.who, late = match.phase == "play" or match.phase == "ready" })
end

-- ホーム画面からの操作（雇う・強化・選ぶ・技の解放・対戦へ・ホームへ）
local function bestTier(prof: Data.Profile): number
	local t = 1
	for id in prof.own do
		t = math.max(t, Stats.tier(prof.lv[id] or 1))
	end
	return t
end
-- レイドに入れるか：どれかのキャラでその章のボス（need）をクリア済み
local function raidOpen(prof: Data.Profile, r: any): boolean
	if not r.need then
		return true
	end
	for _, ch in Config.Characters do
		if prof.st[skey(ch.id, r.need)] ~= nil then
			return true
		end
	end
	return false
end
-- 募集中の人に、人数と残り時間を知らせる
local function coopInfo()
	for rid, q in coopQ do
		for i = #q.uids, 1, -1 do
			if not Players:GetPlayerByUserId(q.uids[i]) then
				table.remove(q.uids, i)
			end
		end
		local sec = math.max(0, math.ceil(Config.Coop.QUEUE_WAIT - (now() - q.t0)))
		for _, u in q.uids do
			local pl = Players:GetPlayerByUserId(u)
			if pl then
				ev:FireClient(pl, { t = "coopQ", r = rid, n = #q.uids, sec = sec, stage = q.stage, who = q.who, d = q.d })
			end
		end
	end
end
-- 募集から抜ける（ストーリーの募集を始めた人が抜けたら、その募集はおしまい）
local function qLeave(uid: number)
	for key, q in coopQ do
		local i = table.find(q.uids, uid)
		if i then
			table.remove(q.uids, i)
			if q.kind == "story" and q.lead == uid then
				coopQ[key] = nil
				for _, u in q.uids do
					local pl = Players:GetPlayerByUserId(u)
					if pl then
						ev:FireClient(pl, { t = "coopQ", r = "" })
						ev:FireClient(pl, { t = "toast", text = "募集した人が抜けたので、募集は終わりました" })
					end
				end
			end
		end
	end
end
-- 募集中のストーリーの一覧を全員に（だれでも参加できる）
local sQsEmpty = true
local function storyQs()
	local list = {}
	for _, q in coopQ do
		if q.kind == "story" and #q.uids > 0 and #q.uids < Config.Coop.MAX then
			table.insert(list, { k = q.key, stage = q.stage, who = q.who, d = q.d or 1, n = #q.uids, sec = math.max(0, math.ceil(Config.Coop.QUEUE_WAIT - (now() - q.t0))) })
		end
	end
	for id, run in storyRuns do
		if now() > run.ends then
			storyRuns[id] = nil
		elseif run.n < Config.Coop.MAX then
			table.insert(list, { run = id, k = "run" .. id, stage = run.stage, who = run.who, d = run.d, n = run.n })
		end
	end
	if #list > 0 or not sQsEmpty then
		ev:FireAllClients({ t = "sQs", list = list })
	end
	sQsEmpty = #list == 0
end
-- 3人そろうか時間がたったら、みんなでレイド用のサーバーへ
if not STORY_MODE then
	task.spawn(function()
		while true do
			task.wait(1)
			coopInfo()
			storyQs()
			for rid, q in coopQ do
				if #q.uids > 0 and (#q.uids >= Config.Coop.MAX or now() - q.t0 >= Config.Coop.QUEUE_WAIT) then
					coopQ[rid] = nil
					local list = {}
					for _, u in q.uids do
						local pl = Players:GetPlayerByUserId(u)
						if pl then
							leaveMatch(u)
							task.spawn(Data.save, u)
							table.insert(list, pl)
						end
					end
					if #list > 0 then
						for _, pl in list do
							ev:FireClient(pl, { t = "coopQ", r = rid, n = #list, sec = 0, go = true, stage = q.stage })
						end
						task.spawn(function()
							local opt = Instance.new("TeleportOptions")
							local code: string? = nil
							if q.kind == "story" then
								pcall(function()
									code = TPS:ReserveServer(game.PlaceId)
								end)
							end
							if code then
								opt.ReservedServerAccessCode = code
								runSeq += 1
								local si = storyIndex(q.stage or "") or 1
								storyRuns[runSeq] = { code = code, stage = q.stage or "", who = q.who or "minato", d = q.d or 1, n = #list, ends = now() + Config.Story[si].time + 60 }
							else
								opt.ShouldReserveServer = true
							end
							if q.kind == "story" then
								opt:SetTeleportData({ mode = "story", stage = q.stage, who = q.who, n = #list, lead = q.lead, d = q.d or 1 })
							else
								opt:SetTeleportData({ mode = "coop", raid = rid, n = #list })
							end
							local okT = pcall(function()
								TPS:TeleportAsync(game.PlaceId, list, opt)
							end)
							if not okT then
								for _, pl in list do
									ev:FireClient(pl, { t = "coopQ", r = "" })
									ev:FireClient(pl, { t = "toast", text = "移動できませんでした。もう一度ためしてください" })
								end
							end
						end)
					end
				end
			end
		end
	end)
end

-- ガチャ：1回ぶん引く（天井・かぶりの変換もここ）。結果 { id, name, rare, got（実際にもらったもの） }
local GA = Config.Gacha
local GA_BY: { [string]: any } = {}
for _, g in GA.POOL do
	GA_BY[g.id] = g
end
local function gachaGive(prof: Data.Profile, g: any): string
	if g.kind == "char" then
		if prof.own[g.id] then
			prof.bp[g.id] = (prof.bp[g.id] or Config.Upg.START_PT) + GA.DUP_PT
			return "持っているので 強化ポイント +" .. GA.DUP_PT
		end
		prof.own[g.id] = true
		prof.lv[g.id] = prof.lv[g.id] or 1
		prof.bp[g.id] = prof.bp[g.id] or Config.Upg.START_PT
		prof.bn[g.id] = prof.bn[g.id] or {}
		return "仲間になった！"
	elseif g.kind == "bomb" then
		if prof.bsu[g.id] then
			prof.coins += GA.DUP_COINS
			return "持っているので " .. GA.DUP_COINS .. "コイン"
		end
		prof.bsu[g.id] = true
		return "手に入れた！"
	elseif g.kind == "coins" then
		prof.coins += g.n
		return "+" .. g.n .. "コイン"
	elseif g.kind == "bpt" then
		local c = if prof.own[prof.sel] then prof.sel else "minato"
		prof.bp[c] = (prof.bp[c] or Config.Upg.START_PT) + g.n
		local ci = Stats.charIndex(c)
		return (if ci then Config.Characters[ci].name else c) .. "に +" .. g.n
	end
	return ""
end
local function gachaRoll(prof: Data.Profile, minRare: number?, jpMul: number?): any
	prof.gp = (prof.gp or 0) + 1
	prof.gm = (prof.gm or 0) + 1
	local pick: any = nil
	if prof.gp >= GA.PITY then
		pick = GA.POOL[1] -- 天井：大当たり
	else
		-- minRare：10回目の保証（このレア度以上の中から、まだ出ないものはのぞいて引く）
		local function ok(g: any): boolean
			return not minRare or (g.rare >= minRare and not g.soon)
		end
		local function wt(g: any): number
			return if g.rare >= 4 and jpMul then g.w * jpMul else g.w
		end
		local sum = 0
		for _, g in GA.POOL do
			if ok(g) then
				sum += wt(g)
			end
		end
		local r = rng:NextNumber() * sum
		for _, g in GA.POOL do
			if ok(g) then
				r -= wt(g)
				if r < 0 then
					pick = g
					break
				end
			end
		end
		pick = pick or GA.POOL[#GA.POOL]
		if pick.soon then
			pick = GA_BY[GA.SOON_TO]
		end
	end
	if pick.rare >= 4 then
		prof.gp = 0
	end
	prof.gh = prof.gh or {}
	table.insert(prof.gh, 1, { id = pick.id, r = pick.rare })
	while #prof.gh > GA.HIST do
		table.remove(prof.gh)
	end
	return { id = pick.id, name = pick.name, rare = pick.rare, got = gachaGive(prof, pick) }
end

local function lobby(plr: Player, msg: any): boolean
	local uid = plr.UserId
	local prof = Data.get(uid)
	if not prof then
		return false
	end
	local c = if type(msg.c) == "string" then msg.c else ""
	local ci = Stats.charIndex(c)
	local ch = ci and Config.Characters[ci]
	if msg.t == "gacha" then
		local n = if msg.n == 10 then 10 else 1
		local minR, jpMul = nil, nil
		if msg.pay == "free" then
			-- 1日1回の無料
			if not GA.FREE_DAILY or prof.gf == today() then
				ev:FireClient(plr, { t = "toast", text = "今日の無料はもう引きました" })
				return true
			end
			prof.gf = today()
			n = 1
		elseif msg.pay == "step" then
			-- ステップアップ（ダイヤ）
			if paidRandomBlocked(plr) then
				ev:FireClient(plr, { t = "toast", text = "この地域ではダイヤでガチャは引けません（チケットは使えます）" })
				return true
			end
			local su = math.clamp(prof.su or 1, 1, #GA.STEP)
			local st = GA.STEP[su]
			if (prof.dia or 0) < st.cost then
				ev:FireClient(plr, { t = "toast", text = "ダイヤが足りません" })
				return true
			end
			prof.dia -= st.cost
			prof.su = su % #GA.STEP + 1
			n, minR, jpMul = 10, st.minRare, st.jpMul
		elseif msg.pay == "dia" then
			if paidRandomBlocked(plr) then
				ev:FireClient(plr, { t = "toast", text = "この地域ではダイヤでガチャは引けません（チケットは使えます）" })
				return true
			end
			local cost = if n == 10 then GA.DIA10 else GA.DIA1
			if (prof.dia or 0) < cost then
				ev:FireClient(plr, { t = "toast", text = "ダイヤが足りません" })
				return true
			end
			prof.dia -= cost
		else
			local cost = if n == 10 then GA.TK10 else GA.TK1
			if (prof.gt or 0) < cost then
				ev:FireClient(plr, { t = "toast", text = "チケットが足りません" })
				return true
			end
			prof.gt -= cost
		end
		local list = {}
		for i = 1, n do
			local best = 0
			for _, it in list do
				best = math.max(best, it.rare)
			end
			local need = math.max(if n == 10 then GA.TEN_RARE else 0, minR or 0)
			table.insert(list, gachaRoll(prof, if n == 10 and i == 10 and best < need then need else nil, jpMul))
		end
		Data.touch(uid)
		ev:FireClient(plr, { t = "gachaRes", list = list })
		sendData(plr)
		task.spawn(Data.save, uid)
		return true
	elseif msg.t == "gachaEx" then
		-- メダル交換
		local ex = nil
		for _, e in GA.MEDAL_EX do
			if e.id == msg.id then
				ex = e
			end
		end
		local g = ex and GA_BY[ex.id]
		if not g or g.soon then
			return true
		end
		local have = (g.kind == "char" and prof.own[g.id]) or (g.kind == "bomb" and prof.bsu[g.id])
		if have then
			ev:FireClient(plr, { t = "toast", text = "もう持っています" })
			return true
		end
		if (prof.gm or 0) < ex.cost then
			ev:FireClient(plr, { t = "toast", text = "メダルが足りません" })
			return true
		end
		prof.gm -= ex.cost
		gachaGive(prof, g)
		Data.touch(uid)
		ev:FireClient(plr, { t = "gachaRes", list = { { id = g.id, name = g.name, rare = g.rare, got = "交換した！" } }, ex = true })
		sendData(plr)
		task.spawn(Data.save, uid)
		return true
	elseif msg.t == "bdOpen" then
		-- 強化ボード：となりのマスを、ポイントで開ける
		local id = if type(msg.n) == "number" then math.floor(msg.n) else 0
		local L = Stats.bNodes(c)
		local nd = L[id]
		prof.bn[c] = prof.bn[c] or {}
		local pt = prof.bp[c] or Config.Upg.START_PT
		local lv = prof.lv[c] or 1
		if ch and prof.own[c] and nd and id > 1 and not prof.bn[c][tostring(id)] and Stats.bOpen(c, prof.bn[c], id) and lv >= nd.lv and pt >= nd.cost then
			prof.bp[c] = pt - nd.cost
			prof.bn[c][tostring(id)] = true
			if (nd.k == "o1" or nd.k == "o2") and not prof.bf[c] then
				prof.bf[c] = nd.k
			end
			Data.touch(uid)
		end
	elseif msg.t == "up" then
		local lv = prof.lv[c] or 1
		local cost = Config.Progress.UP_COST[lv]
		if ch and prof.own[c] and lv < Config.Progress.MAX_LV and cost and prof.coins >= cost then
			prof.coins -= cost
			prof.lv[c] = lv + 1
			Data.touch(uid)
		end
	elseif msg.t == "skin" then
		-- 着がえ：k がスキンID（"" なら普通の服）
		local k = msg.k
		local sk = if type(k) == "string" then SKIN_BY_ID[k] else nil
		if ch and prof.own[c] then
			if k == "" then
				prof.sk[c] = nil
				Data.touch(uid)
			elseif sk and sk.char == c and prof.sku[sk.id] then
				prof.sk[c] = sk.id
				Data.touch(uid)
			end
			local e = ents[uid]
			if e and Config.Characters[e.char] and Config.Characters[e.char].id == c then
				applyProfile(e)
			end
		end
	elseif msg.t == "buyBomb" then
		-- ボムの着せかえを買う（買ったらすぐつける）
		local b = if type(msg.k) == "string" then BOMB_SKIN[msg.k] else nil
		if b and not b.code and not b.gacha and not prof.bsu[b.id] and prof.coins >= b.price then
			prof.coins -= b.price
			prof.bsu[b.id] = true
			prof.bs = b.id
			Data.touch(uid)
			local e = ents[uid]
			if e then
				applyProfile(e)
			end
		end
	elseif msg.t == "bombSkin" then
		-- つけるボムを変える（"" ならいつものボム）
		local k = msg.k
		if k == "" or (type(k) == "string" and prof.bsu[k]) then
			prof.bs = k
			Data.touch(uid)
			local e = ents[uid]
			if e then
				applyProfile(e)
			end
		end
	elseif msg.t == "sel" then
		if ch and prof.own[c] then
			prof.sel = c
			Data.touch(uid)
		end
	elseif msg.t == "unlock" then
		local sp = SP_BY_ID[c]
		if sp and not prof.spu[c] and bestTier(prof) >= sp.tier and prof.coins >= sp.cost then
			prof.coins -= sp.cost
			prof.spu[c] = true
			Data.touch(uid)
		end
	elseif msg.t == "sp" then
		if prof.spu[c] then
			prof.sp = c
			Data.touch(uid)
		end
	elseif msg.t == "play" then
		if not ents[uid] and not STORY_MODE then
			addHuman(plr)
		end
	elseif msg.t == "testCoins" then
		-- テスト用：ゲームの持ち主だけ +5000
		if game.CreatorType == Enum.CreatorType.User and uid == game.CreatorId then
			prof.coins += 5000
			prof.dia = (prof.dia or 0) + 3000
			prof.gt = (prof.gt or 0) + 10
			Data.touch(uid)
		end
	elseif msg.t == "mclaim" then
		-- ミッションの報酬を受け取る
		dailyFix(prof)
		for _, m in Config.Daily.missions(today()) do
			if m.id == c and not prof.dm.got[c] and (prof.dm.c[m.key] or 0) >= m.n then
				prof.dm.got[c] = true
				prof.coins += m.coins
				local nGot = 0
				for _ in prof.dm.got do
					nGot += 1
				end
				if nGot == Config.Daily.COUNT then
					prof.gt = (prof.gt or 0) + Config.Daily.ALL_TK -- 全部クリア：ガチャチケット
				end
				Data.touch(uid)
			end
		end
	elseif msg.t == "aclaim" then
		-- 実績の報酬を受け取る
		for _, a in Config.Achievements do
			if a.id == c and not prof.ag[c] then
				local have = 0
				if a.key == "stars" then
					for _, rec in prof.st do
						have += rec.s or 1
					end
				elseif a.key == "hire" then
					for _ in prof.own do
						have += 1
					end
				else
					have = prof.ac[a.key] or 0
				end
				if have >= a.n then
					prof.ag[c] = true
					prof.coins += a.coins
					prof.dia = (prof.dia or 0) + (a.dia or 0)
					Data.touch(uid)
				end
			end
		end
	elseif msg.t == "cfg" then
		if type(msg.b) == "number" and type(msg.s) == "number" then
			prof.cfg = { b = math.clamp(math.floor(msg.b), 0, 10), s = math.clamp(math.floor(msg.s), 0, 10) }
			Data.touch(uid)
		end
		return true
	elseif msg.t == "board" then
		-- ランキングを見る（読みこみに時間がかかることがあるので別に）
		task.spawn(function()
			local b = Board.get()
			local w = Board.week()
			local my = if prof.wk.w == w then prof.wk else { ko = 0, win = 0 }
			ev:FireClient(plr, { t = "board", ko = b.ko, win = b.win, my = { ko = my.ko, win = my.win } })
		end)
		return true
	elseif msg.t == "tutReset" then
		prof.tut = false
		Data.touch(uid)
	elseif msg.t == "tutDone" then
		prof.tut = true
		Data.touch(uid)
	elseif msg.t == "code" then
		-- プレゼントコード（1人1回。大文字・小文字・空白は気にしない）
		local raw = if type(msg.code) == "string" then msg.code else ""
		local cd = string.upper((string.gsub(string.sub(raw, 1, 40), "%s", "")))
		local def = Config.Codes[cd]
		if cd == "" or not def then
			ev:FireClient(plr, { t = "codeRes", ok = false, text = "そのコードは使えません" })
		elseif prof.cd[cd] then
			ev:FireClient(plr, { t = "codeRes", ok = false, text = "このコードはもう使いました" })
		else
			prof.cd[cd] = true
			local got = {}
			if def.coins then
				prof.coins += def.coins
				table.insert(got, def.coins .. "コイン")
			end
			if def.char and Stats.charIndex(def.char) and not prof.own[def.char] then
				prof.own[def.char] = true
				prof.lv[def.char] = prof.lv[def.char] or 1
				table.insert(got, Config.Characters[Stats.charIndex(def.char) :: number].name .. "が仲間に")
			end
			if def.bomb and BOMB_SKIN[def.bomb] and not prof.bsu[def.bomb] then
				prof.bsu[def.bomb] = true
				table.insert(got, BOMB_SKIN[def.bomb].name)
			end
			Data.touch(uid)
			ev:FireClient(plr, { t = "codeRes", ok = true, text = if #got > 0 then table.concat(got, "・") .. "！" else "受け取りました" })
		end
	elseif msg.t == "login" then
		-- ログインボーナス（1日1回。7日でひとまわり）
		local d = today()
		if prof.lb.day ~= d then
			local n = prof.lb.n % #Config.Daily.LOGIN + 1
			prof.lb = { day = d, n = n }
			prof.coins += Config.Daily.LOGIN[n] * (if vipOf(uid) then 2 else 1)
			prof.dia = (prof.dia or 0) + (Config.Daily.LOGIN_DIA[n] or 0)
			prof.gt = (prof.gt or 0) + (Config.Daily.LOGIN_TK[n] or 0)
			Data.touch(uid)
		end
	elseif msg.t == "slot" then
		if match.phase == "lobby" and match.cd ~= nil then
			ev:FireClient(plr, { t = "toast", text = "カウント中です。準備OKを解除すると変えられます" })
			return true
		end
		local p = ents[uid]
		if p and match.phase == "lobby" and type(msg.s) == "number" then
			local s2 = math.floor(msg.s)
			local q: P? = nil
			for _, e in ents do
				if e.slot == s2 and e.plr and e ~= p then
					q = e
				end
			end
			if q then
				-- 人がいる枠：入れかえをお願いする（相手が OK したら交代）
				swapReq[q.id] = { from = uid, t = now() }
				fire(q, { t = "swapAsk", from = uid, n = plr.DisplayName })
				fire(p, { t = "toast", text = "入れかえをお願いしました" })
			else
				moveSlot(p, s2)
				lobbyInfo()
			end
		end
		return true
	elseif msg.t == "swapOk" or msg.t == "swapNo" then
		if msg.t == "swapOk" and match.phase == "lobby" and match.cd ~= nil then
			ev:FireClient(plr, { t = "toast", text = "カウント中です。準備OKを解除すると変えられます" })
			return true
		end
		local rq = swapReq[uid]
		swapReq[uid] = nil
		local p = ents[uid]
		local q = rq and ents[rq.from]
		if not (rq and p and q and q.plr and match.phase == "lobby" and now() - rq.t < 20) then
			return true
		end
		if msg.t == "swapNo" then
			fire(q, { t = "toast", text = "入れかえは見送られました" })
			return true
		end
		p.slot, q.slot = q.slot, p.slot
		for _, e in { p, q } do
			e.team = if e.slot <= MT.TEAM_SIZE then 1 else 2
			e.rdy = false
		end
		for _, e in { p, q } do
			giveChar(e, wantChar(e))
			applyProfile(e)
			e.hp = pMaxHp(e)
			youMsg(e)
		end
		fillTeams()
		fire(q, { t = "toast", text = "入れかえました" })
		fire(p, { t = "toast", text = "入れかえました" })
		lobbyInfo()
		return true
	elseif msg.t == "pick" then
		if match.phase == "lobby" and match.cd ~= nil then
			ev:FireClient(plr, { t = "toast", text = "カウント中です。準備OKを解除すると変えられます" })
			return true
		end
		-- チーム画面でキャラを変える（同じチームの人が使っているキャラは不可）
		local p = ents[uid]
		if p and match.phase == "lobby" and ch and ci and prof.own[c] then
			local taken = false
			for _, q in ents do
				if q ~= p and q.plr and q.team == p.team and q.char == ci then
					taken = true
				end
			end
			if taken then
				ev:FireClient(plr, { t = "toast", text = "同じチームの仲間が使っています" })
			else
				prof.sel = c
				Data.touch(uid)
				giveChar(p, ci)
				applyProfile(p)
				p.hp = pMaxHp(p)
				p.rdy = false
				youMsg(p)
				lobbyInfo()
			end
		end
	elseif msg.t == "forceStart" then
		-- リーダーの強制スタート（準備中の人やホームのフレンドを待たない）
		if match.phase == "lobby" and uid == match.leader then
			match.forced = true
			match.cd = MT.FORCE_CD
			for _, q in ents do
				if q.plr then
					fire(q, { t = "toast", text = "リーダーがスタートしました" })
				end
			end
			lobbyInfo()
		end
		return true
	elseif msg.t == "rdy" then
		-- 準備OKはカウント中でも外せる（外すとカウントが止まる）。強制スタートのときだけロック
		if match.phase == "lobby" and match.cd ~= nil and match.forced then
			ev:FireClient(plr, { t = "toast", text = "強制スタート中は変えられません" })
			return true
		end
		local p = ents[uid]
		if p and match.phase == "lobby" then
			p.rdy = not p.rdy
			lobbyInfo()
		end
		return true
	elseif msg.t == "home" then
		leaveMatch(uid)
		Data.save(uid)
		if STORY_MODE then
			-- ストーリーから対戦用のサーバーへ戻る
			task.spawn(function()
				pcall(function()
					TPS:TeleportAsync(game.PlaceId, { plr })
				end)
			end)
		end
	elseif msg.t == "story" then
		-- ストーリーへ：自分専用のサーバーを作って移動
		local idx = storyIndex(c)
		local who = if type(msg.w) == "string" and Stats.charIndex(msg.w) and not Config.Characters[Stats.charIndex(msg.w) :: number].noStory then msg.w else "minato"
		if not STORY_MODE and idx and storyOpen(prof, who, idx) then
			leaveMatch(uid)
			Data.save(uid)
			task.spawn(function()
				local opt = Instance.new("TeleportOptions")
				opt.ShouldReserveServer = true
				local d = if type(msg.d) == "number" and Config.StoryDiff[math.floor(msg.d)] then math.floor(msg.d) else 1
				opt:SetTeleportData({ mode = "story", stage = c, who = who, d = d })
				local okT = pcall(function()
					TPS:TeleportAsync(game.PlaceId, { plr }, opt)
				end)
				if not okT then
					ev:FireClient(plr, { t = "toast", text = "移動できませんでした。もう一度ためしてください" })
				end
			end)
		end
	elseif (msg.t == "storyGo" or msg.t == "storyRetry") and coop.raid then
		-- レイド：もう一度（全員でやり直し）
		if match.phase == "result" then
			startCoop()
		end
	elseif msg.t == "coopQ" then
		-- レイドの仲間募集に入る
		local r = if type(msg.r) == "string" then RAID_BY_ID[msg.r] else nil
		if not STORY_MODE and r and raidOpen(prof, r) then
			qLeave(uid)
			local q = coopQ[r.id]
			if not q or #q.uids == 0 then
				q = { uids = {}, t0 = now() }
				coopQ[r.id] = q
			end
			table.insert(q.uids, uid)
			coopInfo()
		end
	elseif msg.t == "coopCancel" then
		qLeave(uid)
		ev:FireClient(plr, { t = "coopQ", r = "" })
		coopInfo()
	elseif msg.t == "storyRun" then
		-- プレイ中のストーリーに途中から参加
		local id = if type(msg.id) == "number" then msg.id else 0
		local run = storyRuns[id]
		if STORY_MODE or not run then
			return true
		end
		if now() > run.ends or run.n >= Config.Coop.MAX then
			ev:FireClient(plr, { t = "toast", text = "その募集はもう入れません" })
			return true
		end
		run.n += 1
		qLeave(uid)
		leaveMatch(uid)
		Data.save(uid)
		storyQs()
		ev:FireClient(plr, { t = "coopQ", r = "s:run", n = run.n, sec = 0, go = true, stage = run.stage, who = run.who })
		task.spawn(function()
			local opt = Instance.new("TeleportOptions")
			opt.ReservedServerAccessCode = run.code
			opt:SetTeleportData({ mode = "story", stage = run.stage, who = run.who, n = 2, lead = 0, d = run.d, late = true })
			local okT = pcall(function()
				TPS:TeleportAsync(game.PlaceId, { plr }, opt)
			end)
			if not okT then
				run.n -= 1
				ev:FireClient(plr, { t = "coopQ", r = "" })
				ev:FireClient(plr, { t = "toast", text = "移動できませんでした。もう一度ためしてください" })
			end
		end)
	elseif msg.t == "storyQ" then
		-- ストーリーをみんなで：同じキャラの編・ステージ・難しさの募集があれば入る、なければ募集を始める
		local idx = storyIndex(c)
		if not STORY_MODE and idx then
			local who = if type(msg.w) == "string" and Stats.charIndex(msg.w) and not Config.Characters[Stats.charIndex(msg.w) :: number].noStory then msg.w else "minato"
			local d = if type(msg.d) == "number" and Config.StoryDiff[math.floor(msg.d)] then math.floor(msg.d) else 1
			local key = "s:" .. who .. ":" .. c .. ":" .. d
			local q = coopQ[key]
			if q and table.find(q.uids, uid) then
				return true
			end
			local ok = false
			if q and #q.uids > 0 then
				-- 人の募集に参加：だれでも入れる（そのキャラを持っていればクリアが記録される）
				ok = #q.uids < Config.Coop.MAX
				if ok then
					qLeave(uid)
					table.insert(q.uids, uid)
				else
					ev:FireClient(plr, { t = "toast", text = "その募集はもう満員です" })
				end
			else
				ok = storyOpen(prof, who, idx)
				if ok then
					qLeave(uid)
					coopQ[key] = { key = key, uids = { uid }, t0 = now(), kind = "story", stage = c, who = who, lead = uid, d = d }
				else
					ev:FireClient(plr, { t = "toast", text = "まだ遊べないステージです" })
				end
			end
			coopInfo()
			storyQs()
		end
	elseif msg.t == "storyGo" or msg.t == "storyRetry" then
		if STORY_MODE and (match.phase == "wait" or match.phase == "result") then
			if msg.t == "storyRetry" then
				story.cleared = false
				match.phase = "wait"
				storyAnnounce()
			elseif match.phase == "wait" then
				-- 会話を読み終えた。みんなが読み終えたら始める
				story.go[uid] = true
				if story.goT == 0 then
					story.goT = now()
				end
				if story.n > 1 then
					ev:FireClient(plr, { t = "toast", text = "仲間の準備を待っています…" })
				end
			end
		end
	elseif msg.t == "storyNext" then
		if STORY_MODE and not coop.raid and match.phase == "result" and story.cleared and Config.Story[story.idx + 1] then
			story.idx += 1
			story.cleared = false
			match.phase = "wait"
			storyAnnounce()
		end
	else
		return false
	end
	sendData(plr)
	return true
end

-- ショップ：VIP パス（ゲームパス）とコイン（開発者製品）
do
	local MPS = game:GetService("MarketplaceService")
	local vip: { [number]: boolean } = {}
	vipOf = function(uid: number): boolean
		return vip[uid] == true
	end
	local function setVip(plr: Player)
		vip[plr.UserId] = true
		plr:SetAttribute("BC_VIP", true)
	end
	local function checkVip(plr: Player)
		local id = Config.Shop.VIP.id
		if id == 0 then
			return
		end
		local ok, own = pcall(function()
			return MPS:UserOwnsGamePassAsync(plr.UserId, id)
		end)
		if ok and own then
			setVip(plr)
		end
	end
	Players.PlayerAdded:Connect(checkVip)
	for _, plr in Players:GetPlayers() do
		task.spawn(checkVip, plr)
	end
	Players.PlayerRemoving:Connect(function(plr)
		vip[plr.UserId] = nil
	end)
	MPS.PromptGamePassPurchaseFinished:Connect(function(plr, passId, bought)
		if bought and passId == Config.Shop.VIP.id and passId ~= 0 then
			setVip(plr)
			ev:FireClient(plr, { t = "toast", text = "VIP パスを手に入れました！" })
			sendData(plr)
		end
	end)
	MPS.ProcessReceipt = function(info)
		local plr = Players:GetPlayerByUserId(info.PlayerId)
		local prof = Data.get(info.PlayerId)
		if not plr or not prof then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		for _, r0 in prof.rc do
			if r0 == info.PurchaseId then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		local add = 0
		for _, pk in Config.Shop.PACKS do
			if pk.id ~= 0 and pk.id == info.ProductId then
				add = pk.coins + pk.bonus
			end
		end
		local addDia = 0
		for _, pk in Config.Shop.DIA_PACKS do
			if pk.id ~= 0 and pk.id == info.ProductId then
				addDia = pk.dia + pk.bonus
			end
		end
		if addDia > 0 then
			prof.dia = (prof.dia or 0) + addDia
			table.insert(prof.rc, info.PurchaseId)
			while #prof.rc > 50 do
				table.remove(prof.rc, 1)
			end
			Data.touch(info.PlayerId)
			if not Data.save(info.PlayerId) then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			ev:FireClient(plr, { t = "toast", text = "ダイヤ +" .. addDia .. "　ありがとうございます！" })
			sendData(plr)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local st = Config.Shop.STARTER
		if st.id ~= 0 and st.id == info.ProductId then
			add = st.coins
			prof.sb = true
		end
		if add <= 0 then
			warn("[BC] 知らない開発者製品：", info.ProductId)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		prof.coins += add
		table.insert(prof.rc, info.PurchaseId)
		while #prof.rc > 50 do
			table.remove(prof.rc, 1)
		end
		Data.touch(info.PlayerId)
		-- すぐ保存（買ったコインが消えないように）。失敗したら Roblox があとでもう一度呼ぶ（レシートは記録ずみなので二重にはならない）
		if not Data.save(info.PlayerId) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		ev:FireClient(plr, { t = "toast", text = "コイン +" .. add .. "　ありがとうございます！" })
		sendData(plr)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

local stampT: { [number]: number } = {}
Plaza.init(ev, Data.get, today, Data.touch)
ev.OnServerEvent:Connect(function(plr, msg: any)
	if type(msg) ~= "table" then
		return
	end
	if Plaza.msg(plr, msg) then
		return
	end
	if msg.t == "stamp" then
		-- 文字スタンプ（1.5秒に1回まで）
		local i = msg.i
		if type(i) == "number" and Config.Stamps[i] and ents[plr.UserId] and now() - (stampT[plr.UserId] or 0) >= 1.5 then
			stampT[plr.UserId] = now()
			ev:FireAllClients({ t = "stamp", uid = plr.UserId, i = i })
		end
		return
	end
	if lobby(plr, msg) then
		return
	end
	local p = ents[plr.UserId]
	if not p then
		return
	end
	if msg.t == "bomb" then
		local ax, ay = msg.x, msg.y
		if type(ax) ~= "number" or type(ay) ~= "number" or ax ~= ax or ay ~= ay then
			ax, ay = nil, nil
		end
		placeBomb(p, ax, ay)
	elseif msg.t == "kick" then
		if type(msg.x) == "number" and type(msg.y) == "number" then
			kickBomb(p, math.floor(msg.x), math.floor(msg.y))
		end
	elseif msg.t == "special" then
		special(p)
	end
end)

------------------------------------------------------------------
-- CPU（ふつう）
------------------------------------------------------------------
-- 危ないマス：爆風が来るまでの秒数（今の爆風は 0）
local function dangerMap(extra: Bomb?): { [number]: number }
	local t = now()
	local d: { [number]: number } = {}
	local list: { Bomb } = {}
	for _, b in bombs do
		table.insert(list, b)
	end
	if extra then
		table.insert(list, extra)
	end
	-- 誘爆：爆風が届く爆弾は、早いほうの時刻にそろえる（2回まわせば十分）
	local when: { [Bomb]: number } = {}
	for _, b in list do
		when[b] = b.t - t
	end
	local function cellsOf(b: Bomb): { number }
		local out = { Grid.key(b.x, b.y) }
		if b.big then
			for ox = -2, 2 do
				for oy = -2, 2 do
					local col = grid[b.x + ox]
					local v = col and col[b.y + oy]
					if v ~= nil and v ~= Grid.WALL then
						table.insert(out, Grid.key(b.x + ox, b.y + oy))
					end
				end
			end
			return out
		end
		for _, dd in Grid.DIRS do
			for i = 1, b.len do
				local cx, cy = b.x + dd[1] * i, b.y + dd[2] * i
				local col = grid[cx]
				local v = col and col[cy]
				if v == nil or v == Grid.WALL then
					break
				end
				table.insert(out, Grid.key(cx, cy))
				if v == Grid.BOX then
					break
				end
			end
		end
		return out
	end
	local cellsBy: { [Bomb]: { number } } = {}
	for _, b in list do
		cellsBy[b] = cellsOf(b)
	end
	for _ = 1, 2 do
		for _, b in list do
			for _, k in cellsBy[b] do
				for _, b2 in list do
					if b2 ~= b and Grid.key(b2.x, b2.y) == k and when[b] < when[b2] then
						when[b2] = when[b]
					end
				end
			end
		end
	end
	for _, b in list do
		for _, k in cellsBy[b] do
			local w = math.max(0, when[b])
			if d[k] == nil or w < d[k] then
				d[k] = w
			end
		end
	end
	for k, e in blasts do
		if e.t > t then
			d[k] = 0
		end
	end
	return d
end

-- マス単位の道さがし。ok(k, dist) が true のマスだけ通る
local function bfs(p: P, ok: (number, number) -> boolean): ({ [number]: number }, { [number]: number })
	local sx, sy = Grid.round(p.x), Grid.round(p.y)
	local s = Grid.key(sx, sy)
	local dist: { [number]: number } = { [s] = 0 }
	local from: { [number]: number } = {}
	local q = { s }
	local head = 1
	while head <= #q do
		local k = q[head]
		head += 1
		local x, y = k % 100, k // 100
		for _, d in Grid.DIRS do
			local nx, ny = x + d[1], y + d[2]
			local nk = Grid.key(nx, ny)
			if dist[nk] == nil and not blockedFor(p, nx, ny) and ok(nk, dist[k] + 1) then
				dist[nk] = dist[k] + 1
				from[nk] = k
				table.insert(q, nk)
			end
		end
	end
	return dist, from
end

-- 目的のマスへの最初の一歩
local function firstStep(from: { [number]: number }, start: number, goal: number): number?
	local k = goal
	local guard = 0
	while from[k] and from[k] ~= start and guard < 400 do
		k = from[k]
		guard += 1
	end
	if from[k] == start then
		return k
	end
	return nil
end

local function enemyNear(p: P, range: number): P?
	local best, bd = nil, math.huge
	for _, q in ents do
		if q.team ~= p.team and q.down <= 0 then
			local d = math.abs(q.x - p.x) + math.abs(q.y - p.y)
			if d < bd and d <= range then
				best, bd = q, d
			end
		end
	end
	return best
end

-- ここに置いたら、敵か箱に届くか
local function bombUseful(p: P, cx: number, cy: number): boolean
	local len = blastLen(p)
	for _, d in Grid.DIRS do
		for i = 1, len do
			local x, y = cx + d[1] * i, cy + d[2] * i
			local col = grid[x]
			local v = col and col[y]
			if v == nil or v == Grid.WALL then
				break
			end
			if v == Grid.BOX then
				return true
			end
			for _, q in ents do
				if q.team ~= p.team and q.down <= 0 and Grid.round(q.x) == x and Grid.round(q.y) == y then
					return true
				end
			end
		end
	end
	return false
end

-- 安全な所へ逃げる道（なければ nil）
local function escapeStep(p: P, danger: { [number]: number }): (number?, boolean)
	local speed = R.SPEED * speedMul(p)
	local start = Grid.key(Grid.round(p.x), Grid.round(p.y))
	local margin = Config.Cpu.SAFE_MARGIN
	local dist, from = bfs(p, function(k, dd)
		local dt = danger[k]
		return dt == nil or dt > dd / speed + margin
	end)
	local best, bd = nil, math.huge
	for k, dd in dist do
		if danger[k] == nil and dd < bd then
			best, bd = k, dd
		end
	end
	if not best then
		return nil, false
	end
	if best == start then
		return start, true
	end
	return firstStep(from, start, best), true
end

local function cpuThink(p: P)
	local ai = p.ai
	local cx, cy = Grid.round(p.x), Grid.round(p.y)
	local start = Grid.key(cx, cy)
	local danger = dangerMap(nil)
	-- 必殺技：範囲に敵がいれば
	if p.gauge >= G.MAX and not (STORY_MODE and p.ek and Config.StoryEase.NO_ENEMY_OUGI) then
		local n = 0
		for _, q in ents do
			if q.team ~= p.team and q.down <= 0 and q.inv <= 0 then
				local qx, qy = Grid.round(q.x), Grid.round(q.y)
				local ch = if p.ek then nil else Config.Characters[p.char]
				local oid = if ch then ch.id else ""
				local hit
				if oid == "chloe" then
					hit = qx == cx or qy == cy
				elseif oid == "rin" or oid == "nqserena" then
					hit = true
				elseif oid == "surao" then
					local d = FDIR[p.f] or FDIR[1]
					local dx, dy = qx - cx, qy - cy
					hit = (d[1] ~= 0 and math.abs(dy) <= 1 and dx * d[1] > 0 and math.abs(dx) <= 8) or (d[2] ~= 0 and math.abs(dx) <= 1 and dy * d[2] > 0 and math.abs(dy) <= 8)
				elseif oid == "kaito" then
					local d = FDIR[p.f] or FDIR[1]
					local dx, dy = qx - cx, qy - cy
					hit = (d[1] ~= 0 and math.abs(dy) <= 2 and dx * d[1] > 0) or (d[2] ~= 0 and math.abs(dx) <= 2 and dy * d[2] > 0)
				elseif oid == "hanachan" or oid == "sanen" then
					local d = FDIR[p.f] or FDIR[1]
					local dx, dy = qx - cx, qy - cy
					hit = (d[1] ~= 0 and math.abs(dy) <= 1 and dx * d[1] >= 0) or (d[2] ~= 0 and math.abs(dx) <= 1 and dy * d[2] >= 0)
				elseif oid == "minato" then
					local d = FDIR[p.f] or FDIR[1]
					local dx, dy = qx - cx, qy - cy
					hit = (d[1] ~= 0 and dy == 0 and dx * d[1] > 0 and math.abs(dx) <= Config.Ougi.minato.LEN) or (d[2] ~= 0 and dx == 0 and dy * d[2] > 0 and math.abs(dy) <= Config.Ougi.minato.LEN)
				else
					hit = math.abs(qx - cx) <= Config.Special.RADIUS and math.abs(qy - cy) <= Config.Special.RADIUS
				end
				if hit then
					n += 1
				end
			end
		end
		if n >= Config.Cpu.SPECIAL_MIN then
			special(p)
		end
	end
	-- 1) 危ない所にいる：逃げる
	if danger[start] ~= nil then
		local step = escapeStep(p, danger)
		ai.goal = step
		ai.mode = "escape"
		return
	end
	-- 2) 置けば箱か敵に届き、逃げ道もある：置く
	if p.bombs < maxBombs(p) and not bombs[start] and bombUseful(p, cx, cy) then
		local fake: Bomb = { x = cx, y = cy, owner = p.id, team = p.team, t = now() + pFuse(p), len = blastLen(p) }
		local d2 = dangerMap(fake)
		-- 置いたあとの自分の爆弾はすり抜けられる
		p.pass[start] = true
		bombs[start] = fake
		local _, ok = escapeStep(p, d2)
		bombs[start] = nil
		p.pass[start] = nil
		if ok then
			placeBomb(p)
			ai.mode = "escape"
			ai.goal = nil
			ai.think = 0 -- すぐ逃げる
			return
		end
	end
	-- 3) どこへ行くか（危ないマスは通らない）
	local dist, from = bfs(p, function(k)
		return danger[k] == nil
	end)
	local goal = nil
	-- アイテム・ソウルが近ければ取りに行く
	local bd = Config.Cpu.PICKUP_RANGE + 1
	for k in items do
		local d = dist[k]
		if d and d < bd then
			goal, bd = k, d
		end
	end
	-- 敵が近ければ、置けば届く所へ
	if not goal then
		local e = enemyNear(p, 8)
		if e then
			local ek = Grid.key(Grid.round(e.x), Grid.round(e.y))
			local best, bdd = nil, math.huge
			for k, d in dist do
				local x, y = k % 100, k // 100
				if (x == ek % 100 or y == ek // 100) and math.abs(x - ek % 100) + math.abs(y - ek // 100) <= blastLen(p) and d < bdd then
					best, bdd = k, d
				end
			end
			goal = best
		end
	end
	-- 箱のとなりへ
	if not goal then
		local best, bdd = nil, math.huge
		for k, d in dist do
			local x, y = k % 100, k // 100
			for _, dd in Grid.DIRS do
				local col = grid[x + dd[1]]
				if col and col[y + dd[2]] == Grid.BOX and d < bdd then
					best, bdd = k, d
				end
			end
		end
		goal = best
	end
	-- なにもない：ぶらぶら
	if not goal then
		local keys = {}
		for k in dist do
			table.insert(keys, k)
		end
		if #keys > 0 then
			goal = keys[rng:NextInteger(1, #keys)]
		end
	end
	ai.mode = "go"
	if goal and goal ~= start then
		ai.goal = firstStep(from, start, goal)
	else
		ai.goal = nil
	end
end

local function cpuMove(p: P, dt: number)
	local ai = p.ai
	ai.think -= dt
	if ai.think <= 0 then
		local react = if p.ek then Config.Enemies[p.ek].react + Config.StoryEase.REACT else Config.Cpu.REACT
		ai.think = Config.Cpu.THINK + rng:NextNumber() * react
		cpuThink(p)
	end
	local g = ai.goal
	if not g then
		-- マスの中心にそろえる
		local cx, cy = Grid.round(p.x), Grid.round(p.y)
		g = Grid.key(cx, cy)
	end
	local gx, gy = g % 100, g // 100
	local dx, dy = gx - p.x, gy - p.y
	if math.abs(dx) < 0.02 and math.abs(dy) < 0.02 then
		p.x, p.y = gx, gy
		if ai.goal == g then
			ai.goal = nil
			ai.think = 0 -- 着いたらすぐ次を考える
		end
		return
	end
	local mx, my = 0, 0
	-- 横の通路にいる（y がそろっている）なら横から、そうでなければ縦から
	if math.abs(dx) >= 0.02 and math.abs(p.y - Grid.round(p.y)) < 0.02 then
		mx = if dx > 0 then 1 else -1
	elseif math.abs(dy) >= 0.02 then
		my = if dy > 0 then 1 else -1
	else
		mx = if dx > 0 then 1 else -1
	end
	local s = math.min(R.SPEED * speedMul(p) * dt, math.abs(dx) + math.abs(dy))
	local nx, ny = Grid.step(p.x, p.y, mx, my, s, function(a, b)
		return blockedFor(p, a, b)
	end)
	-- 行きすぎない
	if mx ~= 0 and (gx - p.x) * (gx - nx) < 0 then
		nx = gx
	end
	if my ~= 0 and (gy - p.y) * (gy - ny) < 0 then
		ny = gy
	end
	if nx == p.x and ny == p.y then
		ai.goal = nil
		ai.think = 0
	end
	p.x, p.y = nx, ny
	p.f = if mx > 0 then 1 elseif mx < 0 then 2 elseif my > 0 then 3 else 4
end

------------------------------------------------------------------
-- 試合の流れ
------------------------------------------------------------------
local function newBoard()
	match.rings = 0
	grid = Grid.generate(rng)
	bombs, blasts, items, soulWarn = {}, {}, {}, {}
	soulT, boxT, rainT = 0, 0, 0
end

local function startMatch()
	match.id += 1
	away = {}
	if STORY_MODE then
		balanceTeams()
	end
	newBoard()
	match.phase = "ready"
	match.t = MT.READY
	match.ko = { 0, 0 }
	match.koEnd = false
	if STORY_MODE then
		match.rule = 1
	end
	if STORY_MODE then
		for _, p in ents do
			if p.plr then
				giveChar(p, wantChar(p))
			end
		end
	end
	ev:FireAllClients(snapshot())
	for _, p in ents do
		p.ko = 0
		applyProfile(p)
		p.hp = pMaxHp(p)
		p.inv = 0
		p.down = 0
		p.bombs = 0
		p.gauge = p.bd.gstart or 0
		p.guardUsed = nil
		p.buffs = {}
		p.stk = {}
		p.xb = 0
		p.earn = 0
		if p.plr then
			sendBuffs(p)
			youMsg(p)
		end
		spawnAt(p)
	end
	ev:FireAllClients({ t = "ready", sec = MT.READY, rule = match.rule })
end

local function endMatch()
	match.phase = "result"
	match.t = MT.RESULT
	-- 撃破数 → 同じなら残りHPの合計 → それも同じなら引き分け
	local hp = { 0, 0 }
	for _, p in ents do
		hp[p.team] += if p.down > 0 then 0 else math.max(0, p.hp)
	end
	local win = 0
	if match.ko[1] ~= match.ko[2] then
		win = if match.ko[1] > match.ko[2] then 1 else 2
	elseif hp[1] ~= hp[2] then
		win = if hp[1] > hp[2] then 1 else 2
	end
	-- 結果画面用：全員の撃破数と MVP（撃破がいちばん多い人。同じなら勝ったチーム、残りHP）
	local list = {}
	local mvp, mvpScore = nil, -1
	for _, p in ents do
		local ch = Config.Characters[p.char]
		local cid = if ch then ch.id else "minato"
		table.insert(list, { uid = p.id, team = p.team, slot = p.slot, c = cid, n = if p.plr then p.plr.DisplayName else (if ch then ch.name else ""), ko = p.ko, cpu = p.plr == nil })
		local sc = p.ko * 100 + (if p.team == win then 10 else 0) + (if p.down > 0 then 0 else math.max(0, p.hp))
		if sc > mvpScore then
			mvp, mvpScore = p.id, sc
		end
	end
	table.sort(list, function(a, b)
		return a.slot < b.slot
	end)
	ev:FireAllClients({ t = "result", win = win, ko = match.ko, hp = hp, list = list, mvp = mvp })
	-- コイン
	local CO = Config.Coins
	for _, p in ents do
		local prof = p.plr and Data.get(p.id)
		if prof and p.plr then
			local base = if win == 0 then CO.DRAW elseif win == p.team then CO.WIN else CO.LOSE
			local vipM = if vipOf(p.id) then Config.Shop.VIP_MUL else 1
			local n = math.floor((base + p.ko * CO.KO) * vipM)
			prof.coins += n
			local bc = Config.Characters[p.char]
			local bpt = if win == 0 then Config.Upg.PT_DRAW elseif win == p.team then Config.Upg.PT_WIN else Config.Upg.PT_LOSE
			if bc and prof.own[bc.id] then
				prof.bp[bc.id] = (prof.bp[bc.id] or Config.Upg.START_PT) + bpt
			end
			Data.touch(p.id)
			mCount(p.id, "play", 1)
			if win == p.team then
				mCount(p.id, "win", 1)
			end
			addXp(p.plr, Config.Rank.MATCH + (if win == p.team then Config.Rank.WIN else 0) + p.ko * Config.Rank.KO)
			fire(p, { t = "reward", base = base, ko = p.ko, koCoins = p.ko * CO.KO, treasure = p.earn, total = n + p.earn, vip = vipM > 1, bpt = if bc and prof.own[bc.id] then bpt else 0 })
			sendData(p.plr)
			task.spawn(Data.save, p.id)
		end
	end
end

-- ストーリー：敵を並べて始める（味方の CPU は入れない）
startStory = function()
	local st = Config.Story[story.idx]
	story.cleared = false
	for id, p in ents do
		if not p.plr then
			ents[id] = nil
		end
	end
	local slot = 0
	for _, p in ents do
		slot += 1
		p.slot, p.team, p.char = math.min(slot, MT.TEAM_SIZE), 1, wantChar(p)
	end
	local nEn = (Config.StoryDiff[story.diff] or Config.StoryDiff[1]).n
	for i, ek in st.enemies do
		if i > nEn then
			break -- 難しさで敵の数を変える（前から順に。章ボスは1番目）
		end
		cpuSeq += 1
		local e = newEnt(-cpuSeq, nil, MT.TEAM_SIZE + i, 1 + i)
		e.ek = ek
		ents[e.id] = e
	end
	startMatch()
end

-- ストーリーの結果：クリアなら報酬と記録
storyEnd = function(clear: boolean)
	local st = Config.Story[story.idx]
	local left = math.max(0, match.t)
	match.phase = "result"
	match.t = math.huge
	story.cleared = clear
	local used = math.floor(math.floor(st.time * Config.StoryEase.TIME) - left)
	local SC = Config.StoryScore
	local nxt = Config.Story[story.idx + 1]
	for _, p in ents do
		local prof = p.plr and Data.get(p.id)
		if prof and p.plr then
			local hpLeft = if p.down > 0 then 0 else math.max(0, p.hp)
			local hpBonus, timeBonus = hpLeft * SC.HP, math.floor(left) * SC.SEC
			local score = if clear then SC.BASE + hpBonus + timeBonus else 0
			local key = skey(story.who, st.id)
			local prev = prof.st[key]
			-- 記録が付くのは、このステージがもう遊べる人だけ（ついていっただけの人はコインのみ）
			local rec = storyOpen(prof, story.who, story.idx) or (story.n > 1 and prof.own[story.who] == true)
			local first = clear and rec and prev == nil
			local coins = if not clear then 0 elseif first then st.coins else st.again
			coins = math.floor(coins * (Config.StoryDiff[story.diff] or Config.StoryDiff[1]).coin)
			if vipOf(p.id) then
				coins = math.floor(coins * Config.Shop.VIP_MUL)
			end
			-- 星：★1 クリア / ★2 ノーダメージ / ★3 制限時間の半分以内
			local stars = 0
			local starGain = {}
			if clear and rec then
				stars = 1 + (if hpLeft >= pMaxHp(p) then 1 else 0) + (if used <= st.time * 0.5 then 1 else 0)
				prof.st[key] = {
					best = math.max(if prev then prev.best else 0, score),
					time = if prev and prev.time > 0 then math.min(prev.time, used) else used,
					s = math.max(if prev then prev.s or 1 else 0, stars),
				}
				local total = 0
				for _, st2 in Config.Story do
					local rec = prof.st[skey(story.who, st2.id)]
					total += if rec then rec.s or 1 else 0
				end
				for _, rw in Config.StoryStars.REWARDS do
					local rk = story.who .. ":" .. rw.n
					if total >= rw.n and not prof.sr[rk] then
						prof.sr[rk] = true
						coins += rw.coins
						table.insert(starGain, { n = rw.n, coins = rw.coins })
					end
				end
			end
			prof.coins += coins
			local bpt = 0
			local bc = Config.Characters[p.char]
			if clear and bc and prof.own[bc.id] then
				bpt = if first then Config.Upg.PT_STORY_FIRST else Config.Upg.PT_STORY
				prof.bp[bc.id] = (prof.bp[bc.id] or Config.Upg.START_PT) + bpt
			end
			Data.touch(p.id)
			if clear then
				mCount(p.id, "story", 1)
			end
			addXp(p.plr, (if clear then Config.Rank.STORY_CLEAR else Config.Rank.STORY_FAIL) + p.ko * Config.Rank.KO)
			fire(p, {
				t = "storyResult",
				clear = clear,
				stage = st.id,
				time = used,
				hpBonus = hpBonus,
				timeBonus = timeBonus,
				score = score,
				best = if prof.st[key] then prof.st[key].best else 0,
				who = story.who,
				coins = coins,
				treasure = p.earn,
				first = first,
				stars = stars,
				starGain = starGain,
				bpt = bpt,
				unlocked = if clear then checkUnlocks(prof) else nil,
				nxt = if clear and nxt then nxt.id else nil,
				norec = not rec,
			})
			sendData(p.plr)
			task.spawn(Data.save, p.id)
		end
	end
end

-- 協力レイド：人＋味方CPUで3人、相手はボスと手下2体
startCoop = function()
	local r = coop.raid
	local C = Config.Coop
	coop.started = true
	coop.reinfT = 0
	coop.reinfN = 0
	for id, p in ents do
		if not p.plr then
			ents[id] = nil
		end
	end
	local slot = 0
	for _, p in ents do
		slot += 1
		p.slot, p.team, p.mhp, p.boss, p.deadT = math.min(slot, MT.TEAM_SIZE), 1, nil, nil, nil
	end
	local humans = slot
	for s2 = slot + 1, MT.TEAM_SIZE do
		cpuSeq += 1
		local a = newEnt(-cpuSeq, nil, s2, 1)
		a.char = freeChar(1, nil)
		ents[a.id] = a
	end
	cpuSeq += 1
	local b = newEnt(-cpuSeq, nil, MT.TEAM_SIZE + 1, 2)
	b.ek = r.boss
	b.boss = true
	local base = math.max(1, math.ceil(Config.Enemies[r.boss].hp * Config.StoryEase.HP))
	b.mhp = math.ceil(base * C.HP_MUL * (1 + C.HP_PER_PLAYER * (math.max(1, humans) - 1)))
	coop.bossMax = b.mhp :: number
	coop.bossId = b.id
	ents[b.id] = b
	for i, ek in r.mobs do
		cpuSeq += 1
		local m = newEnt(-cpuSeq, nil, MT.TEAM_SIZE + 1 + i, 2 + i)
		m.ek = ek
		ents[m.id] = m
	end
	startMatch()
	ev:FireAllClients({ t = "coopBoss", uid = b.id, raid = r.id })
end

-- レイドの結果：成功なら報酬、失敗でもボスに与えたダメージ分を少し
coopEnd = function(clear: boolean)
	local r = coop.raid
	local C = Config.Coop
	match.phase = "result"
	match.t = math.huge
	local boss = ents[coop.bossId]
	local dmg = 0
	if boss then
		dmg = if boss.down > 0 then 1 else 1 - math.max(0, boss.hp) / coop.bossMax
	end
	for _, p in ents do
		local prof = p.plr and Data.get(p.id)
		if prof and p.plr then
			local base = if clear then r.coins else math.floor(r.coins * C.FAIL_RATE * dmg)
			local koC = p.ko * C.KO_COINS
			local coins = base + koC
			local vip = vipOf(p.id)
			if vip then
				coins = math.floor(coins * Config.Shop.VIP_MUL)
			end
			prof.coins += coins
			Data.touch(p.id)
			addXp(p.plr, (if clear then Config.Rank.STORY_CLEAR else Config.Rank.STORY_FAIL) + p.ko * Config.Rank.KO)
			fire(p, { t = "coopResult", clear = clear, raid = r.id, coins = coins, base = base, ko = p.ko, koCoins = koC, treasure = p.earn, vip = vip, dmg = math.floor(dmg * 100) })
			sendData(p.plr)
			task.spawn(Data.save, p.id)
		end
	end
end

-- 夜明け：外周から1周ずつ壁にする
local function dawnRing()
	match.rings += 1
	local r = match.rings
	local add = {}
	for x = 1, W do
		for y = 1, H do
			if (x == r or y == r or x == W + 1 - r or y == H + 1 - r) and x >= r and y >= r and x <= W + 1 - r and y <= H + 1 - r then
				if grid[x][y] ~= Grid.WALL then
					grid[x][y] = Grid.WALL
					local k = Grid.key(x, y)
					items[k] = nil
					soulWarn[k] = nil
					if bombs[k] then
						local b = bombs[k]
						bombs[k] = nil
						local op = ents[b.owner]
						if op then
							op.bombs = math.max(0, op.bombs - 1)
						end
					end
					table.insert(add, { x, y })
				end
			end
		end
	end
	ev:FireAllClients({ t = "dawn", ring = r, add = add })
	-- 壁になったマスの人は内側へ移して 1 ダメージ
	for _, p in ents do
		local caught = false
		for _, c in Grid.cellsAt(p.x, p.y) do
			if grid[c[1]][c[2]] == Grid.WALL then
				caught = true
			end
		end
		if caught then
			p.x, p.y = nearestFree(Grid.round(p.x), Grid.round(p.y))
			p.pass = {}
			fire(p, { t = "warp", x = p.x, y = p.y, f = p.f })
			if p.down <= 0 then
				p.inv = 0
				for _ = 1, MT.DAWN_DAMAGE do
					hurt(p, nil)
				end
			end
		end
	end
end

-- 何もないマス（箱・爆弾・アイテム・ソウル・予告・爆風がなく、人と重なっていない）
local function freeCells(nearOK: boolean): { { number } }
	local occ: { [number]: boolean } = {}
	for _, p in ents do
		local px, py = Grid.round(p.x), Grid.round(p.y)
		local r = if nearOK then 0 else 1
		for dx = -r, r do
			for dy = -r, r do
				occ[Grid.key(px + dx, py + dy)] = true
			end
		end
		for _, c in Grid.cellsAt(p.x, p.y) do
			occ[Grid.key(c[1], c[2])] = true
		end
	end
	local out = {}
	local t = now()
	for x = 1, W do
		for y = 1, H do
			local k = Grid.key(x, y)
			if grid[x][y] == Grid.EMPTY and inside(x, y) and not occ[k] and not bombs[k] and not items[k] and not soulWarn[k] and not (blasts[k] and blasts[k].t > t) then
				table.insert(out, { x, y })
			end
		end
	end
	return out
end

local function countSouls(): number
	local n = 0
	for _, kind in items do
		if kind == "soul" then
			n += 1
		end
	end
	for _ in soulWarn do
		n += 1
	end
	return n
end

local sendT = 0
local lobbyT = 0

-- ホームにいるフレンドを調べる（2秒ごと。フレンドかどうかは覚えておく）
if not STORY_MODE then
	task.spawn(function()
		while true do
			task.wait(2)
			local list: { Player } = {}
			if match.phase == "lobby" then
				for _, other in Players:GetPlayers() do
					if not ents[other.UserId] then
						local fr = false
						for _, p in ents do
							if p.plr then
								local a, b = math.min(p.id, other.UserId), math.max(p.id, other.UserId)
								local key = a .. ":" .. b
								if friendCache[key] == nil then
									local ok, v = pcall(function()
										return (p.plr :: Player):IsFriendsWith(other.UserId)
									end)
									if ok then
										friendCache[key] = v == true
									end
								end
								if friendCache[key] then
									fr = true
									break
								end
							end
						end
						if fr then
							table.insert(list, other)
						end
					end
				end
			end
			local changed = #list ~= #lobbyWait
			lobbyWait = list
			if changed and match.phase == "lobby" then
				lobbyInfo()
			end
		end
	end)
end
RunService.Heartbeat:Connect(function(dt)
	local t = now()
	-- 試合の時間
	if match.phase == "wait" then
		if humanCount() > 0 and not STORY_MODE then
			enterLobby()
		elseif STORY_MODE and not coop.raid and story.goT > 0 then
			local all = true
			for _, p in ents do
				if p.plr and not story.go[p.id] then
					all = false
				end
			end
			if (all and humanCount() >= story.n) or t - story.goT >= Config.Coop.JOIN_WAIT + 10 then
				story.go = {}
				story.goT = 0
				startStory()
			end
		elseif coop.raid and not coop.started and humanCount() > 0 and (humanCount() >= coop.n or t - coop.first >= Config.Coop.JOIN_WAIT) then
			startCoop()
		end
	elseif match.phase == "lobby" then
		match.t -= dt
		local n, ok = 0, true
		for _, p in ents do
			if p.plr then
				n += 1
				if not p.rdy then
					ok = false
				end
			end
		end
		if n == 0 then
			match.phase = "wait"
			for id, p in ents do
				if not p.plr then
					ents[id] = nil
				end
			end
		elseif match.cd and match.cd <= 0 or now() - match.lobby0 >= MT.LOBBY_AUTO then
			match.cd = nil
			startMatch()
		else
			-- 全員が準備OK、待っているフレンドもいない → カウント開始。だれかが外れたら止める
			if ok and #lobbyWait == 0 then
				if not match.cd then
					match.cd = if n == 1 then MT.START_CD_SOLO else MT.START_CD
					lobbyInfo()
				end
			elseif match.cd and not match.forced then
				match.cd = nil
				lobbyInfo()
			end
			if match.cd then
				match.cd -= dt
			end
			lobbyT += dt
			if lobbyT >= 1 then
				lobbyT = 0
				lobbyInfo()
			end
		end
	elseif match.phase == "ready" then
		match.t -= dt
		if match.t <= 0 then
			match.phase = "play"
			match.t = if coop.raid then Config.Coop.TIME elseif STORY_MODE then math.floor(Config.Story[story.idx].time * Config.StoryEase.TIME) else MT.TIME
			ev:FireAllClients({ t = "go" })
		end
	elseif match.phase == "play" then
		match.t -= dt
		local left = match.t
		local due = 0
		if left <= MT.DAWN_AT and (not STORY_MODE or (not coop.raid and Config.Story[story.idx].dawn)) then
			due = math.min(MT.DAWN_RINGS, 1 + math.floor((MT.DAWN_AT - left) / MT.DAWN_EVERY))
		end
		while match.rings < due do
			dawnRing()
		end
		if coop.raid then
			-- レイド：ボスを倒せば成功、時間切れで失敗。手下は増援で出てくる
			local bossDown, mobs = false, 0
			for id, p in ents do
				if p.boss then
					bossDown = p.down > 0
				elseif p.team == 2 then
					if p.down > 0 then
						p.deadT = p.deadT or t
						if t - (p.deadT :: number) > 2.5 then
							ents[id] = nil
						end
					else
						mobs += 1
					end
				end
			end
			if humanCount() == 0 then
				match.phase = "wait"
				coop.started = false
				coop.first = t
			elseif bossDown then
				coopEnd(true)
			elseif left <= 0 then
				coopEnd(false)
			else
				coop.reinfT += dt
				if coop.reinfT >= Config.Coop.REINF_EVERY then
					coop.reinfT = 0
					if mobs < Config.Coop.REINF_MAX then
						coop.reinfN += 1
						cpuSeq += 1
						local list = coop.raid.mobs
						local e = newEnt(-cpuSeq, nil, MT.TEAM_SIZE + 2 + coop.reinfN % 2, 2)
						e.ek = list[rng:NextInteger(1, #list)]
						ents[e.id] = e
						applyProfile(e)
						e.hp = pMaxHp(e)
						e.inv = R.RESPAWN_INVULN
						spawnAt(e)
					end
				end
			end
		elseif STORY_MODE then
			-- 敵が全員気絶でクリア、自分たちが全員気絶か時間切れで失敗
			local aliveE, aliveP, anyP = 0, 0, false
			for _, p in ents do
				if p.team == 2 then
					if p.down <= 0 then
						aliveE += 1
					end
				elseif p.plr then
					anyP = true
					if p.down <= 0 then
						aliveP += 1
					end
				end
			end
			if aliveE == 0 then
				storyEnd(true)
			elseif (anyP and aliveP == 0) or left <= 0 then
				storyEnd(false)
			end
		elseif left <= 0 or match.koEnd then
			endMatch()
		end
	elseif match.phase == "result" then
		match.t -= dt
		if match.t <= 0 then
			if humanCount() > 0 and not STORY_MODE then
				enterLobby()
			elseif humanCount() > 0 then
				startMatch()
			else
				match.phase = "wait"
				for id, p in ents do
					if not p.plr then
						ents[id] = nil
					end
				end
			end
		end
	end
	if match.phase == "play" then
		-- 導火線
		for k, b in bombs do
			if t >= b.t or (blasts[k] and blasts[k].t > t) then
				explode(k)
			end
		end
		for k, e in blasts do
			if e.t <= t then
				blasts[k] = nil
			end
		end
		-- ソウル
		soulT += dt
		if soulT >= Config.Soul.EVERY then
			soulT = 0
			if countSouls() < Config.Soul.MAX then
				local list = freeCells(true)
				if #list > 0 then
					local c = list[rng:NextInteger(1, #list)]
					soulWarn[Grid.key(c[1], c[2])] = t + Config.Soul.WARN
					ev:FireAllClients({ t = "soulWarn", x = c[1], y = c[2], dur = Config.Soul.WARN })
				end
			end
		end
		for k, at in soulWarn do
			if t >= at then
				soulWarn[k] = nil
				local x, y = k % 100, k // 100
				if grid[x][y] == Grid.EMPTY and not items[k] and not bombs[k] then
					items[k] = "soul"
					ev:FireAllClients({ t = "item", x = x, y = y, kind = "soul" })
				else
					ev:FireAllClients({ t = "take", x = x, y = y })
				end
			end
		end
		-- 箱がひとつもないときは、ときどき床にアイテム
		rainT += dt
		if rainT >= Config.ItemRain.EVERY then
			rainT = 0
			local anyBox = false
			for x = 1, W do
				for y = 1, H do
					if grid[x][y] == Grid.BOX then
						anyBox = true
						break
					end
				end
				if anyBox then
					break
				end
			end
			if not anyBox and rng:NextNumber() < Config.ItemRain.CHANCE then
				local list = freeCells(true)
				if #list > 0 then
					local c = list[rng:NextInteger(1, #list)]
					local sum = 0
					for _, id in Config.ITEM_ORDER do
						sum += Config.Items[id].rate
					end
					local r = rng:NextNumber() * sum
					for _, id in Config.ITEM_ORDER do
						r -= Config.Items[id].rate
						if r < 0 then
							items[Grid.key(c[1], c[2])] = id
							ev:FireAllClients({ t = "item", x = c[1], y = c[2], kind = id })
							break
						end
					end
				end
			end
		end
		-- 箱の再出現
		boxT += dt
		if boxT >= Config.BoxRespawn.EVERY then
			boxT = 0
			local list = freeCells(false)
			local add = {}
			for _ = 1, math.min(Config.BoxRespawn.COUNT, #list) do
				local i = rng:NextInteger(1, #list)
				local c = table.remove(list, i) :: { number }
				grid[c[1]][c[2]] = Grid.BOX
				table.insert(add, c)
			end
			if #add > 0 then
				ev:FireAllClients({ t = "boxes", add = add })
			end
		end
		-- 一人ずつ
		for _, p in ents do
			if p.down > 0 then
				p.down -= dt
				if p.down <= 0 and STORY_MODE and not (coop.raid and p.team == 1) then
					p.down = 0.001 -- ストーリーは再出現しない
				elseif p.down <= 0 then
					p.down = 0
					p.hp = pMaxHp(p)
					p.inv = R.RESPAWN_INVULN + (if p.bd.sp == "respawn" then 1.5 else 0)
					spawnAt(p)
					ev:FireAllClients({ t = "hit", uid = p.id, hp = p.hp })
				end
			else
				if p.ai then
					cpuMove(p, dt)
				end
				if p.inv > 0 then
					p.inv = math.max(0, p.inv - dt)
				end
				addGauge(p, G.PER_SEC * dt)
				local ended = false
				for id, left in p.buffs do
					left -= dt
					if left <= 0 then
						p.buffs[id] = nil
						p.stk[id] = nil
						ended = true
						if id == "speed" then
							p.fastT = 0.6
						end
					else
						p.buffs[id] = left
					end
				end
				if ended then
					sendBuffs(p)
				end
				if p.fastT > 0 then
					p.fastT = math.max(0, p.fastT - dt)
				end
				for k in p.pass do
					if not bombs[k] or not Grid.overlaps(p.x, p.y, k % 100, k // 100) then
						p.pass[k] = nil
					end
				end
				-- 拾う
				local ck = Grid.key(Grid.round(p.x), Grid.round(p.y))
				local it = items[ck]
				if it then
					items[ck] = nil
					if it == "soul" then
						addGauge(p, G.SOUL)
					elseif it == "bomb" then
						-- ボム数アップは試合中ずっと（気絶で0に戻る）
						p.xb = math.min(p.xb + Config.Items.bomb.add, Config.Items.bomb.max)
						sendBuffs(p)
					else
						-- 時間を足す（上乗せ）。効果も stack まで重なる
						local cfg = Config.Items[it]
						p.buffs[it] = math.min((p.buffs[it] or 0) + cfg.time + (p.bd.item or 0), Config.ITEM_MAX_TIME)
						p.stk[it] = math.min((p.stk[it] or 0) + 1, cfg.stack or 1)
						sendBuffs(p)
					end
					if p.bd.sp == "itemGauge" and it ~= "soul" then
						addGauge(p, 15)
					end
					ev:FireAllClients({ t = "take", x = ck % 100, y = ck // 100, uid = p.id, kind = it })
				end
				-- 爆風（自分の爆風は当たる・味方の爆風は当たらない）
				if p.inv <= 0 then
					local e = blasts[ck]
					if e and e.t > t then
						for i, o in e.owners do
							if (o == p.id and not (STORY_MODE and p.plr and Config.StoryEase.NO_SELF)) or e.teams[i] ~= p.team then
								hurt(p, ents[o])
								break
							end
						end
					end
				end
			end
		end
	end
	-- 位置と試合の様子を配る
	sendT += dt
	if sendT >= 1 / Config.Net.SEND_HZ then
		sendT = 0
		local list = {}
		for _, p in ents do
			table.insert(list, {
				p.id,
				p.x,
				p.y,
				p.f,
				p.hp,
				if p.inv > 0 then 1 else 0,
				if p.down > 0 then 1 else 0,
				math.floor(p.gauge),
				p.team,
				p.char,
				pMaxHp(p),
				p.ek or false,
				p.skin or false,
			})
		end
		stateEv:FireAllClients(list, { match.phase, math.max(0, math.ceil(match.t)), match.ko[1], match.ko[2] })
	end
end)
