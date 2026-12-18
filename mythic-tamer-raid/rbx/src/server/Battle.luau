-- 協力バトル（サーバーが全部決める）。ルームごとに1つ。試作の battleStep と同じルール
--  ・テイマー（プレイヤー）は攻撃しない。歩く・敵をタップして狙わせる・魔導書（秘術）・餌・モンスター交代
--  ・マップに出るモンスターは編成の1体目だけ（控えは攻撃力の20%を足す）。通常攻撃5回で技、技5回で奥義
--  ・敵はテイマーだけをねらう。協力フィーバー（ゲージ100で20秒 攻撃×3）
--  ・ウェーブ4回＋ボス。ボスはHP 70/40/15% で大技チャージ → 5秒で一定ダメージを入れるとブレイク
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Monsters = require(Shared.Config.Monsters)
local Skills = require(Shared.Config.Skills)
-- 奥義の前に本人が現れる演出があるキャラ（client/Fx の PRE と同じ）
-- 値＝ダメージが届くまでの秒数（カットイン2.4＋登場2.3＋大技が当たるまで）と、敵ごとのずらし
local PREU = { og_alice = { 5.5, 0.05 }, mk_hades = { 5.5, 0.05 }, sr_volkaiser = { 5.25, 0.12 }, og_cinderella = { 5.5, 0.05 }, mk_cerberus = { 5.5, 0.05 } }
local Dungeons = require(Shared.Config.Dungeons)
local G = require(Shared.Config.Game)
local F = require(Shared.Formulas)
local Eggs = require(Shared.Config.Eggs)
local Daily = require(Shared.Config.Daily)
local Raid = require(Shared.Config.Raid)
local Story = require(Shared.Config.Story)
local MonAt = (require(Shared.Sprites.Atlas) :: any).at.Mon or {} -- モンスターの絵の大きさ（主人に重ならない位置にするため）

local Battle = {}
Battle.__index = Battle
Battle.onFinish = function(_plr: Player, _res) end
-- 管理者イベントのバフ：[種類] = 終わる時刻（os.time）。exp・st（攻撃とHP）・coin
Battle.buff = {} :: { [string]: number }
function Battle.bm(k: string): number
	return if (Battle.buff[k] or 0) > os.time() then 2 else 1
end
Battle.speedMul = function(_plr: Player): number
	return 1
end
Battle.send = function(_plr: Player, _st) end
Battle.onEnd = function(_b) end -- バトルが終わって全員が抜けたとき
Battle.of = {} :: { [Player]: any }
local list = {}

local MX0, MX1, MY0, MY1 = -740, 740, -470, 490
local rng = Random.new()

local function clampPos(x: number, y: number): (number, number)
	return math.clamp(x, MX0, MX1), math.clamp(y, MY0, MY1)
end
-- レイド：テイマーが動ける床（ボスは奥の y=30 から上半身を出す）
local RX0, RX1, RY0, RY1 = -620, 620, 70, 250
local BOSS_Y = 30
local function clampRaid(x: number, y: number): (number, number)
	return math.clamp(x, RX0, RX1), math.clamp(y, RY0, RY1)
end
-- ストーリー：今の画面の中だけ（敵は画面の外から入ってくるので少し広め）。ほかはふつうのダンジョンの広さ
function Battle:clamp(x: number, y: number): (number, number)
	if self.story then
		return math.clamp(x, self.bx0 - 140, self.bx1 + 140), math.clamp(y, Story.Y0 - 20, Story.Y1 + 20)
	end
	return clampPos(x, y)
end
local function hyp(dx: number, dy: number): number
	return math.sqrt(dx * dx + dy * dy)
end
local function norm(dx: number, dy: number): (number, number)
	local d = hyp(dx, dy)
	if d < 1e-6 then
		return 0, 0
	end
	return dx / d, dy / d
end
local function avKey(av, weapon): string
	return table.concat({ av.skin, av.hair, av.hc, av.face, av.eye, av.outfit, av.ot, av.hat, av.cape, weapon }, ",")
end
Battle.avKey = avKey
-- そのプレイヤーの最高WAVE（全ダンジョン・難易度の中でいちばん深いもの）。頭の上に出す
local function bestWave(d): number
	local b = 0
	for _, v in (d and d.best) or {} do
		if typeof(v) == "number" and v > b then
			b = v
		end
	end
	return b
end
Battle.bestWave = bestWave

function Battle:fx(kind: string, x: number, y: number, a: any?, b: any?, c: any?)
	-- nil が途中にあると、リモートで送ったときに配列がくずれるので false にする
	local function v(z)
		if z == nil then
			return false
		end
		return z
	end
	table.insert(self.fxl, { kind, math.floor(x), math.floor(y), v(a), v(b), v(c) })
end

-- members: { { plr=Player, prof=セーブデータ } }, cfg: { d=ダンジョン番号, diff }
-- エンドレス：WAVE 1 から始まり、10WAVEごとにボス。全員が倒れたら終わり（クリアはない）
function Battle.new(members, cfg)
	local d = Dungeons[cfg.d] or Dungeons[1]
	local self = setmetatable({
		d = d,
		di = cfg.d,
		diff = cfg.diff,
		t = 0, -- 経過時間（制限時間はない）
		waveT = 0,
		bossN = 0,
		lvM = 1,
		votes = {}, -- WAVEスキップのチェック（[Player]=true）
		speed = 1, -- 全員チェックで2：敵の出現間隔と次のWAVEまでの時間だけが速くなる
		elapsed = 0,
		wave = 0,
		allies = {},
		order = {},
		mons = {},
		en = {},
		shots = {},
		fever = 0,
		feverT = 0,
		shieldT = 0,
		invT = 0, -- 無敵（ヒイラギの奥義）
		coinT = 0, -- コイン倍（ノクターンの奥義）
		coinM = 1,
		critT = 0,
		coins = 0,
		exp = 0,
		over = false,
		between = 1.5,
		queue = {},
		spawnT = 0,
		spawnGap = 0.3,
		nextId = 1,
		fxl = {},
		acc = 0,
		chests = {},
		xm = d.xm == 1, -- クリスマス限定ダンジョン：ボスでチケット3枚・プレゼントが降ってくる
		gifts = {},
		giftT = 15 + rng:NextNumber() * 10,
		giftId = 1,
		n = #members,
		room = cfg.room,
		raid = cfg.raid, -- レイドのボス（Raid.B のキー）。nil ならふつうのダンジョン
		story = cfg.story, -- ストーリー { ch, st }。nil ならふつうのダンジョン
	}, Battle)
	local sst = nil
	if self.story then
		sst = if self.story.pro then Story.PRO else Story.CH[self.story.ch].st[self.story.st]
		self.sst = sst
		self.xm = false
	end
	for _, c in (if sst then sst.chests or {} else d.chests) do
		table.insert(self.chests, { x = c[1], y = c[2], open = false })
	end
	-- ストーリー：画面ごとにランダムで宝箱（1画面に1個、ときどき2個）。中身はダンジョンと同じ。位置は snapshot の chp で送る
	if sst and not sst.pro then
		for i = 1, #sst.scr do
			local x0 = Story.X0 + (i - 1) * Story.SW
			for _ = 1, if rng:NextNumber() < 0.4 then 2 else 1 do
				table.insert(self.chests, { x = math.floor(x0 + 140 + rng:NextNumber() * (Story.SW - 280)), y = math.floor(Story.Y0 + 40 + rng:NextNumber() * (Story.Y1 - Story.Y0 - 50)), open = false })
			end
		end
		local t = {}
		for _, c in self.chests do
			table.insert(t, c.x .. "," .. c.y)
		end
		self.chp = table.concat(t, ";")
	end
	local PP = { { -28, -10 }, { 28, -10 }, { -28, 30 }, { 28, 30 }, { -84, 10 }, { 84, 10 } }
	local ppk = if #members >= 5 then 1.6 else 1 -- 5〜6人は出発の位置を広げて重ならないように
	local MO = { { 62, 8 }, { -62, 8 }, { 0, 36 }, { 80, 30 } }
	for i, mem in members do
		local prof = mem.prof
		local party = {}
		for _, uid in prof.party do
			for _, m in prof.mons do
				if m.uid == uid and Monsters[m.id] then
					table.insert(party, m)
				end
			end
		end
		-- HP＝レベルのHP＋連れているモンスターの強さ。敵の攻撃は bhp（レベルのHP）を基準にする（最大HPの割合だと、HPを上げても倒れやすさが変わらない）
		if sst and sst.pro then
			-- 序章：伝説のころの仲間（Lv最大）
			party = {}
			for j, id in Story.PRO_PARTY do
				table.insert(party, { uid = -j, id = id, lv = 50, rank = 5 })
			end
		end
		local hp, bhp = F.heroHp(prof.lv, party, prof.cls, Battle.bm("st"), prof.up.hp) -- 管理者イベントのステータス2倍・強化の体力
		if sst and sst.pro then
			hp *= 10
		end
		local al = {
			plr = mem.plr,
			prof = prof,
			name = mem.plr.DisplayName,
			x = PP[i][1] * ppk + (if sst then Story.X0 + 190 else 0), -- ストーリーは左はしから
			y = PP[i][2] * ppk + (if cfg.raid then 170 else 0), -- レイドは手前の床から
			hp = hp,
			mhp = hp,
			bhp = bhp,
			gauge = 0,
			cls = prof.cls,
			book = if sst and sst.pro then "origin" else prof.weapon,
			rev = 0,
			itemCD = 0,
			dmg = 0,
			party = party,
			lead = 1,
			swT = -9,
			slot = i,
			av = if sst and sst.pro then Story.PRO_AV else avKey(prof.av, prof.weapon),
			upAtk = prof.up.atk,
			udr = F.defUp(prof.up.def), -- 強化の防御：受けるダメージを減らす割合
			ucrit = F.critUp(prof.up.crit), -- 強化の会心
			uou = F.ougiUp(prof.up.ougi), -- 強化の奥義
			eggs = {},
			bc = 0, -- プレゼントのコイン（クラスの倍率はかけない）
			gems = 0,
			tix = 0, -- ガチャのチケット
		}
		al.tx, al.ty = al.x, al.y
		self.allies[mem.plr] = al
		table.insert(self.order, al)
		if #party > 0 then
			local mo = MO[(i - 1) % #MO + 1]
			local m1 = self:addMon(al, 1, al.x + mo[1], al.y + mo[2], mo)
			if sst and sst.pro then
				-- 序章：3体いっしょに戦う。奥義はすぐたまるように
				m1.nw = 4
				for j = 2, #party do
					local o = MO[j]
					self:addMon(al, j, al.x + o[1], al.y + o[2], o).nw = 4
				end
			end
		end
		Battle.of[mem.plr] = self
	end
	local dps = 0
	for _, m in self.mons do
		dps += m.atkV * m.bspd / 1.1
	end
	dps *= 1.6
	local _ = dps
	local ref = if self.raid then F.RBASE else (F.DBASE[self.d.id] or 100)
	self.base = ref * (0.5 + 0.5 * #self.order) * (if self.diff == "Hard" then 1.5 else 1)
	-- 序章：最初から強い仲間（Lv50）なので、ふつうの敵だと通常攻撃だけで消えて技が見えない。
	-- 仲間の1発の強さに合わせて、技を何回か当てて倒れるくらいにする
	if self.story and self.story.pro and #self.mons > 0 then
		local atk = 0
		for _, m in self.mons do
			atk += m.atkV
		end
		atk /= #self.mons
		self.base = math.max(self.base, atk * 18 * 14 / 30) -- フィーバー・弱点・会心・技の倍率でまとめて10倍以上出るので、雑魚でも通常攻撃の18発ぶん
	end
	table.insert(list, self)
	if self.raid then
		self.rdiff = if cfg.rdiff and Raid.DIFF[cfg.rdiff] then cfg.rdiff else "Normal"
		self.rd = Raid.DIFF[self.rdiff]
		self:raidStart(tonumber(cfg.hp0) or 1)
		return self
	end
	if sst then
		self:storyStart()
		return self
	end
	-- 放置で入り直したとき：そのWAVEから再開（cfg.w は前のサーバーが保存した値）
	self.wave = math.clamp(math.floor(tonumber(cfg.w) or 1), 1, 9999) - 1
	self:nextWave()
	return self
end

function Battle:addMon(al, i: number, x: number, y: number, off)
	local mm = al.party[i]
	local q = F.bookOf(al.book, mm.id)
	local m = {
		id = self.nextId,
		k = mm.id,
		owner = al,
		x = x,
		y = y,
		-- 大きいモンスターほど主人から横にはなす（絵の半分＋人の半分＋すきま）。真下の子（x=0）はそのまま
		offx = if off[1] ~= 0 then math.sign(off[1]) * math.max(math.abs(off[1]), ((MonAt[mm.id] and MonAt[mm.id][4]) or 40) / 2 + 30) else off[1],
		offy = if off[1] == 0 then math.max(off[2], ((MonAt[mm.id] and MonAt[mm.id][5]) or 40) * 0.25 + 26) else off[2],
		atkV = F.leadAtk(al.party, i, al.cls, al.book, al.upAtk) * Battle.bm("st"), -- 管理者イベントのステータス2倍
		bspd = q.spd,
		bcrit = q.crit,
		wzN = q.wz,
		ek = Monsters[mm.id].el,
		cd = rng:NextNumber() * 1.2,
		buffT = 0,
		buffM = 1,
		focusT = 0,
		na = 0,
		nw = 0,
		healT = 0,
		shiny = mm.shiny,
		cls = al.cls,
		f = 1,
	}
	self.nextId += 1
	table.insert(self.mons, m)
	return m
end

function Battle:spawn(q)
	local gx, gy = self:groupCenter()
	local t = if q.boss then 0 else rng:NextNumber() * math.pi * 2
	local x, y = gx + math.cos(t) * (if q.boss then 380 else 400), gy + math.sin(t) * 250
	if self.story then
		-- ストーリー：画面の右はし（はさみうちは左はしも）の外から入ってくる。ボスは画面の右寄り
		if q.boss then
			x, y = self.bx1 - 170, (Story.Y0 + Story.Y1) / 2
		else
			x = if (q.side or 1) > 0 then self.bx1 + 30 + rng:NextNumber() * 70 else self.bx0 - 30 - rng:NextNumber() * 70
			y = Story.Y0 + rng:NextNumber() * (Story.Y1 - Story.Y0)
		end
	elseif self.raid then
		x, y = clampRaid(x, y)
	else
		x, y = clampPos(x, y)
	end
	local e = {
		id = self.nextId,
		k = q.id,
		x = x,
		y = y,
		hp = q.hp,
		mhp = q.hp,
		cd = 1 + rng:NextNumber(),
		ek = Monsters[q.id].el,
		boss = q.boss,
		spd = if q.boss then 16 elseif q.elite then 20 else 22 + rng:NextNumber() * 14 + (if self.story then 10 else 0),
		elite = q.elite, -- ストーリーの中ボス（大きい雑魚）
		th = if q.boss then { 0.7, 0.4, 0.15 } else nil,
		charge = 0,
		chargeDmg = 0,
		brk = 0,
		stunT = 0,
		slowT = 0,
		shiny = q.shiny,
		f = -1,
	}
	-- 出てきたときから、みんなのいる方を向く（ボスが反対向きで出てきていた）
	local gx = self:groupCenter()
	if self.story and gx ~= 0 then
		e.f = if gx < x then -1 else 1
	end
	self.nextId += 1
	table.insert(self.en, e)
	self:fx("spawn", x, y, if q.boss then 1 else 0)
	return e
end

function Battle:groupCenter(): (number, number)
	local sx, sy, n = 0, 0, 0
	for _, a in self.order do
		if a.hp > 0 then
			sx += a.x
			sy += a.y
			n += 1
		end
	end
	if n == 0 then
		return 0, 0
	end
	return sx / n, sy / n
end

function Battle:nextWave()
	self.wave += 1
	self.waveT = 0
	local L, d = self.wave, self.d
	self.lvM = 1 + 0.08 * (L - 1)
	local g = 1.1 ^ (L - 1)
	if L % 10 ~= 0 then
		local n = math.min(40, math.floor(9 + L * 1.1 + 0.5))
		local hp = self.base * 30 / 14 * g
		for _ = 1, n do
			local id = if rng:NextNumber() < 0.85 then d.mi[rng:NextInteger(1, 4)] else d.mi[5]
			local shiny = rng:NextNumber() < (if self.diff == "Hard" then 0.1 else 0.05)
			table.insert(self.queue, { id = id, shiny = shiny or nil, hp = hp * (if shiny then 1.4 else 1) })
		end
		self.spawnGap = math.max(0.2, 3.2 / n * math.max(0.5, 1 - L * 0.01))
		self:fx("wave", 0, 0, L, if L % 10 == 9 then "次はボス！" else nil)
	else
		self.bossN += 1
		self.boss = self:spawn({ id = d.boss, hp = self.base * 60 * g, boss = true })
		for i = 1, 16 do
			table.insert(self.queue, { id = d.mi[(i - 1) % 4 + 1], hp = self.base * 1.2 * g })
		end
		self.spawnGap = 1.8
		self:fx("wave", 0, 0, L, Monsters[d.boss].n, true)
	end
end

-- WAVEスキップ：全員がチェックしたときだけ×2（一人でも外すと×1）
function Battle:countVotes()
	local v = 0
	for _, a in self.order do
		if self.votes[a.plr] then
			v += 1
		end
	end
	self.speed = if #self.order > 0 and v == #self.order then 2 else 1
	return v
end
function Battle:vote(plr: Player, on: boolean)
	self.votes[plr] = if on then true else nil
	self:countVotes()
end

function Battle:nearest(x: number, y: number, r: number)
	local best, bd = nil, r
	for _, e in self.en do
		if e.hp > 0 then
			local d = hyp(e.x - x, e.y - y)
			if d < bd then
				best, bd = e, d
			end
		end
	end
	-- レイド：近くに手下がいなければ、どこからでもボスを狙う
	if not best and self.raid and self.boss and self.boss.hp > 0 then
		return self.boss
	end
	return best
end

function Battle:enemyById(id)
	for _, e in self.en do
		if e.id == id and e.hp > 0 then
			return e
		end
	end
	return nil
end

function Battle:startFever()
	self.feverT = 20
	self:fx("fever", 0, 0)
end

-- ダメージ（試作の hit と同じ式）
function Battle:hit(src, e, base: number, o)
	if not e or e.hp <= 0 then
		return
	end
	o = o or {}
	local C = G.CL[src.cls] or G.CL.BeastTamer
	local SK = Skills[src.k]
	local PS = (SK and SK.p) or {}
	local em
	if PS.dual then
		em = math.max(F.elemM(PS.dual[1], e.ek, src.cls), F.elemM(PS.dual[2], e.ek, src.cls))
	else
		em = F.elemM(src.ek, e.ek, src.cls)
	end
	local crit = self.critT > 0 or rng:NextNumber() < 0.08 + (o.crit or 0) + (PS.crit or 0) + (src.bcrit or 0) + (src.owner.scrit or 0) + (src.owner.ucrit or 0) + (C.crit or 0)
	if PS.slow then
		e.slowT = 3
	end
	if o.slow and not e.boss then
		e.slowT = 2.5
	end
	if PS.stun and not e.boss and rng:NextNumber() < PS.stun then
		e.stunT = 2
		self:fx("txt", e.x, e.y - 40, "しびれ")
	end
	local dm = base * em * (if crit then 1.5 + (C.cd or 0) else 1) * (if self.feverT > 0 then 3 else 1) * (if e.brk > 0 then 2 else 1) * (if src.buffT > 0 then src.buffM else 1) * (o.m or 1) * (src.owner.satk or 1) * (if e.raid and PS.raid then 1 + PS.raid else 1) * rng:NextNumber(0.95, 1.05)
	e.hp -= dm
	if e.boss and self.sst and self.sst.pro then
		e.hp = math.max(e.hp, e.mhp * Story.PRO_HP * 0.98) -- 序章の霧の主は倒せない（呪いで終わる）
	end
	if e.charge > 0 then
		e.chargeDmg += dm
	end
	-- レイド：ブレイクゲージ（ボスのHPを15%削るごとに8秒ダウン。ダウン中は2倍）
	if e.raid and e.brk <= 0 and e.charge <= 0 then
		e.bg += dm
		if e.bg >= e.bgMax then
			e.bg = 0
			e.brk = 8
			self.zones = {}
			self:fx("break", e.x, e.y)
		end
	end
	src.owner.dmg += dm
	self:fx("dmg", e.x, e.y, math.floor(dm), if o.big then 2 elseif crit then 1 else 0, if em > 1 then src.ek else nil)
	if self.feverT <= 0 then
		self.fever = math.min(100, self.fever + (o.fv or 0.5) * 2 / (self.n + 1))
		if self.fever >= 100 then
			self:startFever()
		end
	end
	if e.hp <= 0 then
		self:kill(e)
	end
end

function Battle:kill(e)
	-- デイリークエスト「敵を50体たおす」：部屋の全員に1体ずつ数える
	for _, a in self.order do
		Daily.fix(a.prof).k += 1
	end
	local cm = if self.coinT > 0 then self.coinM else 1
	self.coins += (if e.boss then 800 else 20) * cm -- 2026-12-10：8→20・ボス300→800
	if cm > 1 and not e.boss then
		self:fx("txt", e.x, e.y - 50, "コイン×" .. cm)
	end
	self.exp += if e.boss then 120 elseif e.elite then 40 else 5
	if e.elite then
		self.elites = (self.elites or 0) + 1
		self.coins += 200 * cm
	end
	self:fx("kill", e.x, e.y, if e.boss then 1 else 0, e.ek)
	-- ふつうの敵も、たまにたまごを落とす（一人ずつ判定・1回のバトルで上限あり）
	if not e.boss then
		for _, a in self.order do
			a.mobEggs = a.mobEggs or 0
			if a.mobEggs < Eggs.mobMax and rng:NextNumber() < (Eggs.mobChance[self.diff] or Eggs.mobChance.Normal) * (if type(a.prof.pass) == "table" and a.prof.pass.luck then 2 else 1) * F.eggDrop(a.prof.up and a.prof.up.edrop) then
				a.mobEggs += 1
				local r = F.rollEgg(rng, self.diff, 1, nil, nil, Eggs.mobWeights)
				table.insert(a.eggs, r)
				self:fx("egg", e.x, e.y, r, a.plr.UserId)
			end
		end
	end
	local i = table.find(self.en, e)
	if i then
		table.remove(self.en, i)
	end
	if e.raid then
		for _, m in self.en do
			self:fx("kill", m.x, m.y, 0, m.ek)
		end
		self.en = {}
		self.queue = {}
		self.zones = {}
		self:raidEnd(true)
		return
	end
	if e.boss then
		for _, m in self.en do
			self:fx("kill", m.x, m.y, 0, m.ek)
		end
		self.en = {}
		self.queue = {}
		self.boss = nil
		self.between = 3
		-- ボスのたまご：一人1個。何体目のボスかで上位が出やすくなる
		for _, a in self.order do
			local C = G.CL[a.cls] or G.CL.BeastTamer
			local r = F.rollEgg(rng, self.diff, self.bossN, if self.diff == "Hard" then "gold" else "silver", C.tame, Eggs.bossWeights)
			table.insert(a.eggs, r)
			self:fx("egg", e.x, e.y, r, a.plr.UserId)
			if self.xm then
				a.tix += 3
			end
		end
		if self.xm then
			self:fx("txt", e.x, e.y - 90, "ガチャチケット×3！")
		end
	end
end

-- 弾を飛ばす（460px/秒で着弾したらダメージ）
function Battle:shoot(m, e, o, delay: number?)
	local d = hyp(e.x - m.x, e.y - m.y)
	table.insert(self.shots, { t = (delay or 0) + d / 460, src = m, e = e, o = o })
	-- c：1＝大きい弾、0＝ふつう。シークレットの技は名前（"lilith" など）で、当たったときに専用の演出を出す
	self:fx("shot", m.x, m.y - 26, e.id, m.ek, if o.sec then o.sec elseif o.big or o.heavy or o.aoe then 1 else 0)
end

function Battle:waza(m, e)
	local SK = Skills[m.k]
	local W = SK and SK.wz
	if not W then
		return
	end
	self:fx("waza", m.x, m.y, W.n, m.ek)
	local o = { fv = 1.5, m = W.m, big = true, sec = SK.sec, slow = SK.sec == "lilith" or nil }
	if W.t == "multi" then
		local live = {}
		for _, t in self.en do
			if t.hp > 0 then
				table.insert(live, t)
			end
		end
		table.sort(live, function(a, b)
			return hyp(a.x - m.x, a.y - m.y) < hyp(b.x - m.x, b.y - m.y)
		end)
		for i = 1, math.min(W.k, #live) do
			self:shoot(m, live[i], o, 0.22)
		end
	elseif W.t == "volley" then
		for i = 1, W.k do
			self:shoot(m, e, o, 0.22 + (i - 1) * 0.14)
		end
	elseif W.t == "single" then
		self:shoot(m, e, { fv = 1.5, m = W.m, big = true, heavy = true, sec = SK.sec }, 0.22)
	elseif W.t == "aoe" then
		self:shoot(m, e, { fv = 1.5, m = W.m, big = true, aoe = W.r > 0 and W.r or W.k, sec = SK.sec }, 0.22)
	elseif W.t == "field" then
		-- 範囲技：狙った敵のまわり（半径 W.r）に吹雪。範囲の敵ぜんぶに、少しずつずらして当てる（弾は飛ばさない）
		local n = 0
		for _, t in self.en do
			if t.hp > 0 and hyp(t.x - e.x, t.y - e.y) < W.r then
				table.insert(self.shots, { t = 0.45 + n * 0.035, src = m, e = t, o = o })
				n += 1
			end
		end
		self:fx("field", e.x, e.y, SK.sec or "", W.r, m.ek)
	elseif W.t == "all" then
		-- 全体技（はなちん）：画面中の敵ぜんぶを、ピンクのツメで順番にひっかく（弾は飛ばさない）
		local n = 0
		for _, t in self.en do
			if t.hp > 0 and (t.raid or (math.abs(t.x - m.owner.x) < 360 and math.abs(t.y - m.owner.y) < 230)) then
				table.insert(self.shots, { t = 0.3 + n * 0.04, src = m, e = t, o = o })
				n += 1
			end
		end
		self:fx("claws", m.owner.x, m.owner.y, SK.sec or "", 360, m.ek)
	elseif W.t == "line" then
		local dx, dy = norm(e.x - m.x, e.y - m.y)
		local n = 0
		for _, t in self.en do
			local vx, vy = t.x - m.x, t.y - m.y
			local along, perp = vx * dx + vy * dy, math.abs(vx * dy - vy * dx)
			if t.hp > 0 and (t.raid or (along > 0 and along < 320 and perp < 26)) then
				table.insert(self.shots, { t = 0.22 + n * 0.06, src = m, e = t, o = o })
				n += 1
			end
		end
		self:fx("beam", m.x, m.y - 24, math.floor(dx * 320), math.floor(dy * 320), m.ek)
	end
	m.nw += 1
	if m.nw >= 5 then
		if self:ouManual(m.owner) then
			-- 手で撃つ人：ゲージ満タンのまま待つ（奥義ボタンが光る）。押したら ougiPress
			m.nw = 5
			m.ouReady = true
			-- 序章：はじめて満タンになったら止めて、奥義ボタンを教える
			if self.sst and self.sst.pro and not self.proOuDone and not self.proHold then
				self.proOuDone = true
				self.proHold, self.proHoldT = "ougi", 0
				self:fx("pguide", 0, 0, "ougi")
			end
		else
			m.nw = 0
			m.ougiT = 0.5
		end
	end
end

-- 奥義を手で撃つか：レイドはいつも手で。ほかはオートプレイ中で「奥義も自動で使う」（ou）が OFF でなければ自動
function Battle:ouManual(a): boolean
	if self.raid or (self.sst and self.sst.pro) then
		return true
	end
	local A = a.prof.auto
	return not (type(A) == "table" and A.on == true and A.ou ~= false)
end

-- 奥義ボタンを押した：満タンのモンスターの奥義を撃つ
function Battle:ougiPress(plr: Player)
	for _, m in self.mons do
		if m.owner.plr == plr and m.ouReady and m.owner.hp > 0 and not self.over then
			m.ouReady = nil
			m.nw = 0
			m.ougiT = 0.05
			-- 序章：奥義を見せたいので、ほかの仲間はしばらく攻撃を止める（先に敵を倒してしまわないように）
			if self.sst and self.sst.pro then
				self.proOuT, self.proOuM = if PREU[m.k] then 6.6 else 3.2, m
			end
		end
	end
	if self.proHold == "ougi" then
		self.proHold = nil
		self:fx("pguide", 0, 0, "off")
	end
end

-- 奥義ゲージ（0〜100）：通常攻撃と技の回数から。満タンで待っているときは 100
function Battle:ouGauge(a): number?
	for _, m in self.mons do
		if m.owner == a then
			if m.ouReady or m.ougiT then
				return 100
			end
			local wn = m.wzN or 5
			return math.floor((m.nw * wn + m.na) / (5 * wn) * 100)
		end
	end
	return nil
end

function Battle:ougi(m)
	local SK = Skills[m.k]
	local O = SK and SK.ou
	if not O then
		return
	end
	local ow = m.owner
	-- c＝「userId|モンスター|色違い」（自分のモンスターならカットインを出すため）
	self:fx("ougi", m.x, m.y, O.n, m.ek, ow.plr.UserId .. "|" .. m.k .. "|" .. (if m.shiny then "1" else "0"))
	local i = 0
	for _, e in self.en do
		if e.hp > 0 and (e.raid or (math.abs(e.x - ow.x) < 360 and math.abs(e.y - ow.y) < 230)) then
			if O.pull and not e.raid then -- レイドのボスは穴から動かさない（吸い寄せで穴の外に出てきていた）
				local dx, dy = norm(m.x - e.x, m.y - e.y)
				e.x += dx * 40
				e.y += dy * 40
			end
			if O.push and not e.boss then
				local dx, dy = norm(e.x - m.x, e.y - m.y)
				e.x, e.y = self:clamp(e.x + dx * 70, e.y + dy * 70)
			end
			if O.freeze then
				-- スノウリリス：こおらせる（ボスはおそくするだけ）
				if e.boss then
					e.slowT = O.freeze
				else
					e.stunT = O.freeze + 1.2
					self:fx("frz", e.x, e.y, e.id, O.freeze + 1.2)
				end
			end
			-- レイド限定キャラ：ボスが出て消えてから大技が当たる（演出に合わせて少し遅らせる）
			-- （カットイン2.4秒＋ボス召喚2.3秒＋大技が当たるまで約1秒）
			-- アリス・ハデス・ヴォルカイザー：本人が現れる演出（2.3秒）のぶん遅らせる
			local pu = PREU[m.k]
			local d0 = if SK.sec and string.sub(SK.sec, 1, 3) == "rd_" then 5.9 elseif pu then pu[1] else 0.2
			table.insert(self.shots, { t = d0 + (if pu then math.min(i, 8) * pu[2] else i * 0.045), src = m, e = e, o = { m = (O.m or 1) * (ow.uou or 1), big = true, fv = 2 } })
			i += 1
		end
	end
	if O.revive then
		-- ヒイラギ：倒れた仲間を復活
		for _, a in self.order do
			if a.hp <= 0 then
				a.hp = a.mhp * 0.5
				a.rev = 0
				self:fx("txt", a.x, a.y - 70, "復活！")
			end
		end
	end
	if O.inv then
		self.invT = O.inv
		self.invMax = O.inv
		self:fx("txt", ow.x, ow.y - 90, "不死鳥の加護！" .. O.inv .. "秒間 無敵")
	end
	if O.coin then
		self.coinT, self.coinM = 10, O.coin
		self:fx("txt", ow.x, ow.y - 90, (O.coinTx or "真夜中ボーナス！") .. "コイン×" .. O.coin)
	end
	if O.heal then
		for _, a in self.order do
			if a.hp > 0 then
				a.hp = math.min(a.mhp, a.hp + a.mhp * O.heal)
				self:fx("heal", a.x, a.y, math.floor(O.heal * 100))
			end
		end
	end
end

-- 魔導書（秘術）
function Battle:spell(plr: Player)
	local a = self.allies[plr]
	if not a or self.over or a.hp <= 0 or a.gauge < 100 then
		return
	end
	a.gauge = 0
	if self.proHold == "spell" then
		self.proHold = nil
		self:fx("pguide", 0, 0, "off")
	end
	local Sp = G.SPELL[a.cls] or G.SPELL.BeastTamer
	local bk = G.BOOKS[a.book] or G.BOOKS.novice
	self:fx("spell", a.x, a.y, Sp.n, bk.c, plr.UserId)
	for _, m in self.mons do
		m.buffT = Sp.t or 10
		m.buffM = Sp.m
		m.buffN, m.buffI, m.buffMax = Sp.n, "Icon/book_" .. (if G.BOOKS[a.book] then a.book else "novice"), Sp.t or 10 -- 左下に効果と残り時間を出す
		if Sp.waza and m.owner == a then
			local e = self:nearest(m.x, m.y, 300)
			if e then
				self:waza(m, e)
			end
		end
	end
	if Sp.shield then
		self.shieldT = 10
		for _, b in self.order do
			if b.hp > 0 then
				b.hp = math.min(b.mhp, b.hp + b.mhp * 0.3)
				self:fx("heal", b.x, b.y, 30)
			end
		end
	end
	if Sp.critAll then
		self.critT = Sp.t or 10
	end
	if Sp.stunAll then
		for _, e in self.en do
			if e.hp > 0 and not e.boss then
				e.stunT = Sp.stunAll
				self:fx("txt", e.x, e.y - 40, "しびれ")
			end
		end
	end
	if Sp.bonus then
		self.coins += Sp.bonus
		self:fx("txt", a.x, a.y - 100, "+" .. Sp.bonus .. "コイン")
	end
	if Sp.fev and self.feverT <= 0 then
		self.fever = math.min(100, self.fever + Sp.fev)
		if self.fever >= 100 then
			self:startFever()
		end
	end
end

-- 餌（6秒に1回）
function Battle:item(plr: Player, k: string): boolean
	local a = self.allies[plr]
	local v = G.BAITS[k]
	if not a or not v or self.over or a.hp <= 0 or a.itemCD > 0 or (a.prof.baits[k] or 0) <= 0 then
		return false
	end
	a.prof.baits[k] -= 1
	a.itemCD = 6
	if v.heal then
		a.hp = math.min(a.mhp, a.hp + a.mhp * v.heal)
		self:fx("heal", a.x, a.y, math.floor(v.heal * 100))
	end
	if v.all then
		for _, b in self.order do
			if b.hp > 0 then
				b.hp = b.mhp
				self:fx("heal", b.x, b.y, 100)
			end
		end
		a.gauge = math.min(100, a.gauge + v.all)
	end
	if v.buff then
		for _, m in self.mons do
			if m.owner == a then
				local hit = not v.el or Monsters[m.k].el == v.el
				m.buffT = v.bt
				m.buffM = if hit then v.buff else 1.2
				m.buffN, m.buffI, m.buffMax = v.n, "Icon/bait_" .. k, v.bt
				self:fx("txt", m.x, m.y - 50, if hit then "パワーアップ！" else "少しパワーアップ！")
			end
		end
	end
	return true
end

-- モンスター交代（3秒に1回）
function Battle:switchLead(plr: Player, i: number)
	local a = self.allies[plr]
	if not a or self.over or i == a.lead or not a.party[i] or self.elapsed - a.swT < 3 or (self.sst and self.sst.pro) then
		return
	end
	local old
	for j, m in self.mons do
		if m.owner == a then
			old = m
			table.remove(self.mons, j)
			break
		end
	end
	if not old then
		return
	end
	a.swT = self.elapsed
	a.lead = i
	local n = self:addMon(a, i, old.x, old.y, { old.offx, old.offy })
	n.cd = 0.5
	self:fx("txt", n.x, n.y - 60, Monsters[n.k].n .. " 交代！")
end

function Battle:move(plr: Player, x: number, y: number, auto: boolean?)
	local a = self.allies[plr]
	if a and not self.over then
		if not auto then
			a.manT = self.elapsed -- 自分で動かしたら、少しのあいだオートの移動はお休み
		end
		if self.raid then
			a.tx, a.ty = clampRaid(x, y + 20)
		elseif self.story then
			a.tx, a.ty = math.clamp(x, self.bx0 + 24, self.bx1 - 24), math.clamp(y + 20, Story.Y0, Story.Y1)
		else
			a.tx, a.ty = clampPos(x, y + 20)
		end
	end
end

-- オート（prof.auto）：on のあいだ、えらんだことをサーバーが代わりにする
-- mv＝敵に近づいて戦う、cd＝バフのカードをえらぶ、sp＝魔導書、hl＝回復のエサ（HP40%以下）、bt＝攻撃のエサ
local CARD_PRI = { atk = 1, crit = 2, spd = 3, hp = 4, dr = 5, gauge = 6, heal = 7 }
-- オートの立ち位置：みんなが同じ場所に重ならないように、人ごとに少しずらす（x＝敵からはなれる向き、y＝上下）
local AUTO_OFF = { { 0, 0 }, { 50, -70 }, { 50, 70 }, { 110, 0 }, { 150, -90 }, { 150, 90 } }
function Battle:autoStep(dt: number)
	if self.raid or (self.sst and self.sst.pro) then
		return -- オートはストーリーとダンジョン（レイドはボタンも出さない）
	end
	for slot, a in self.order do
		local A = a.prof.auto
		if type(A) ~= "table" or not A.on or a.hp <= 0 then
			continue
		end
		a.autoT = (a.autoT or 0) - dt
		if a.autoT > 0 then
			continue
		end
		a.autoT = 0.4
		local plr = a.plr
		-- カード：1秒ほど見せてから。HPが半分より少なければ回復、それ以外は攻撃のカードから
		if self.pick and a.popt and not a.ppk and A.cd ~= false and self.pick.t < Story.PICK_T - 1.2 then
			local bi, bp = 1, 99
			for i, id in a.popt do
				local p = CARD_PRI[id] or 9
				if id == "heal" and a.hp < a.mhp * 0.5 then
					p = 0
				end
				if p < bp then
					bi, bp = i, p
				end
			end
			self:storyPick(plr, bi)
		end
		local fight = #self.en > 0
		if A.sp ~= false and fight and a.gauge >= 100 then
			self:spell(plr)
		end
		if A.hl ~= false and a.itemCD <= 0 and a.hp < a.mhp * 0.4 then
			for _, k in { "normal", "super" } do
				if (a.prof.baits[k] or 0) > 0 and self:item(plr, k) then
					a.baitsChanged = true
					break
				end
			end
		end
		if A.bt and a.itemCD <= 0 and fight then
			local mine, buffed = nil, false
			for _, m in self.mons do
				if m.owner == a then
					mine = mine or m
					buffed = buffed or m.buffT > 0
				end
			end
			if mine and not buffed then
				for _, k in { Monsters[mine.k].el, "good" } do
					if k and (a.prof.baits[k] or 0) > 0 and self:item(plr, k) then
						a.baitsChanged = true
						break
					end
				end
			end
		end
		-- 移動：いちばん近い敵の少し手前へ（レイドは動かない。自分で動かした直後もお休み）
		if A.mv ~= false and not self.raid and self.elapsed - (a.manT or -9) > 2 then
			local e = self:nearest(a.x, a.y, 3000)
			-- 左のはしに追いこまれて、まわりに敵が固まっていたら、敵のいない右（上下の空いている方）へ逃げる
			local x0, x1 = MX0, MX1
			if self.story then
				x0, x1 = self.bx0, self.bx1
			end
			if e and not a.escT and a.x < x0 + 220 then
				local n, sy = 0, 0
				for _, en in self.en do
					if math.abs(en.x - a.x) < 240 and math.abs(en.y - a.y) < 200 then
						n += 1
						sy += en.y
					end
				end
				if n >= 3 then
					local ey = sy / n
					local ty = if ey > a.y then a.y - 150 else a.y + 150
					a.escT = self.elapsed + 2.5
					self:move(plr, x1 - 160, ty - 20, true)
				end
			end
			if a.escT then
				if self.elapsed < a.escT then
					e = nil -- 逃げているあいだは敵に寄らない
				else
					a.escT = nil
				end
			end
			if a.escT then
				-- 逃げている途中（何もしない）
			elseif e then
				local side = if a.x < e.x then -1 else 1
				local o = AUTO_OFF[(slot - 1) % #AUTO_OFF + 1]
				self:move(plr, e.x + side * (130 + o[1]), e.y - 20 + o[2], true)
			elseif self.story and not self.pick then
				local o = AUTO_OFF[(slot - 1) % #AUTO_OFF + 1]
				self:move(plr, (self.bx0 + self.bx1) / 2 - 120 - o[1], (Story.Y0 + Story.Y1) / 2 - 20 + o[2], true)
			end
		end
	end
end

function Battle:stop(plr: Player)
	local a = self.allies[plr]
	if a then
		a.tx, a.ty = a.x, a.y
	end
end

function Battle:focus(plr: Player, id: number)
	local a = self.allies[plr]
	local e = self:enemyById(id)
	if not a or not e or a.hp <= 0 then
		return
	end
	for _, m in self.mons do
		if m.owner == a then
			m.focus = e
			m.focusT = 4
			m.cd = math.min(m.cd, 0.15)
		end
	end
	a.gauge = math.min(100, a.gauge + 0.5 * ((G.CL[a.cls] or {}).gm or 1))
end

function Battle:leave(plr: Player)
	local a = self.allies[plr]
	Battle.of[plr] = nil
	if not a then
		return
	end
	self.allies[plr] = nil
	self.votes[plr] = nil
	table.remove(self.order, table.find(self.order, a))
	for i = #self.mons, 1, -1 do
		if self.mons[i].owner == a then
			table.remove(self.mons, i)
		end
	end
	if #self.order == 0 then
		local i = table.find(list, self)
		if i then
			table.remove(list, i)
		end
		Battle.onEnd(self)
	end
end

-- 途中で抜けた人（アプリを閉じた・通信切れ・サーバーの再起動）にも、そこまでの報酬をリザルトと同じ計算で渡す。
-- 「街へ戻る」を押したときも渡す（quit＝true：リザルトに「途中で帰還」と出す）
function Battle:payout(plr: Player, quit: boolean?)
	local a = self.allies[plr]
	if not a or a.paid or self.over then
		return
	end
	a.paid = true
	if self.raid then
		Battle.onFinish(plr, self:raidRes(a, false, quit))
		return
	end
	if self.story and self.sst.pro then
		Battle.onFinish(plr, { pro = true }) -- 序章のとちゅうでやめた：呪いの演出へ
		return
	end
	if self.story then
		Battle.onFinish(plr, self:storyRes(a, false, 0, quit))
		return
	end
	local dmg = {}
	for _, x in self.order do
		table.insert(dmg, { n = x.name, v = math.floor(x.dmg), c = (G.CL[x.cls] or G.CL.BeastTamer).c, u = x.plr.UserId })
	end
	local C = G.CL[a.cls] or G.CL.BeastTamer
	Battle.onFinish(plr, {
		wipe = true,
		quit = quit or nil,
		wave = self.wave,
		bosses = self.bossN - (if self.boss then 1 else 0),
		time = self.t,
		coins = math.floor(self.coins * (C.coin or 1) + 0.5) + a.bc,
		gems = a.gems,
		tix = a.tix,
		exp = math.floor(self.exp + self.wave * 10 + 0.5),
		eggs = a.eggs,
		el = self.d.el,
		dmg = dmg,
		dname = self.d.n,
		bk = self.d.id .. self.diff,
	})
end

function Battle:finish()
	if self.over then
		return
	end
	if self.raid then
		self:raidEnd(false)
		return
	end
	if self.story then
		self:storyEnd(false)
		return
	end
	self.over = true
	local dmg = {}
	for _, a in self.order do
		table.insert(dmg, { n = a.name, v = math.floor(a.dmg), c = (G.CL[a.cls] or G.CL.BeastTamer).c, u = a.plr.UserId })
	end
	for _, a in self.order do
		if a.paid then
			continue
		end
		a.paid = true
		local C = G.CL[a.cls] or G.CL.BeastTamer
		Battle.onFinish(a.plr, {
			wipe = true,
			wave = self.wave,
			bosses = self.bossN - (if self.boss then 1 else 0),
			time = self.t,
			coins = math.floor(self.coins * (C.coin or 1) + 0.5) + a.bc,
			gems = a.gems,
			tix = a.tix,
			exp = math.floor(self.exp + self.wave * 10 + 0.5),
			eggs = a.eggs,
			el = self.d.el,
			dmg = dmg,
			dname = self.d.n,
			bk = self.d.id .. self.diff,
		})
	end
end

function Battle:stepOne(dt: number)
	if self.over then
		return
	end
	self.elapsed += dt
	self.t += dt
	self:autoStep(dt)
	if self.shieldT > 0 then
		self.shieldT -= dt
	end
	if self.invT > 0 then
		self.invT -= dt
	end
	if self.coinT > 0 then
		self.coinT -= dt
	end
	if self.critT > 0 then
		self.critT -= dt
	end
	if self.feverT > 0 then
		self.feverT -= dt
		if self.feverT <= 0 then
			self.fever = 0
		end
	end
	if self.raid then
		self:raidStep(dt)
		if self.over then
			return
		end
	end
	if self.story and self:storyStep(dt) then
		return
	end
	-- テイマー：行き先へ歩く
	for _, a in self.order do
		if a.hp <= 0 then
			continue
		end
		-- 人数に関係なく自由に動ける（仲間から離れても引きもどさない）
		local tx, ty = a.tx, a.ty
		local dx, dy = tx - a.x, ty - a.y
		local d = hyp(dx, dy)
		if d > 2 then
			local s = math.min(d, 70 * dt * Battle.speedMul(a.plr))
			a.x += dx / d * s
			a.y += dy / d * s
			if math.abs(dx) > 2 then
				a.face = if dx < 0 then -1 else 1 -- 主人の向き（モンスターが止まったときに合わせる）
			end
		end
	end
	-- モンスターは主人の横についていく
	for _, m in self.mons do
		local o = m.owner
		local dx, dy = o.x + m.offx - m.x, o.y + m.offy - m.y
		local d = hyp(dx, dy)
		local walkX = 0
		if d > 2 then
			-- はなれるほど速く追いつく（画面送りで主人がすべって進んでも、遅れて歩いてこないように）
			local s = math.min(d, math.max(90, d * 4) * dt)
			m.x += dx / d * s
			m.y += dy / d * s
			walkX = dx
		end
		-- 歩いているあいだは進む向き、止まったら主人と同じ向き（主人の方を向くと、主人の右にいる子が後ろ向きに歩いたり、止まったときに振り向いたりする）。
		-- 攻撃した直後（faceT）だけは敵の方を向いたまま
		if math.abs(walkX) > 6 and d > 12 then
			m.f = if walkX < 0 then -1 else 1 -- しっかり歩いているときは、攻撃の直後でも進む向き（後ろ向きに歩かない）
		elseif (m.faceT or 0) <= 0 then
			if math.abs(walkX) > 6 then
				m.f = if walkX < 0 then -1 else 1
			elseif d <= 2 then
				-- 止まっているとき：近くに敵がいればその方を向く（攻撃の間があいても後ろを向かない）。いなければ主人と同じ向き
				local ne = self:nearest(m.x, m.y, 280)
				if ne then
					m.f = if ne.x < m.x then -1 else 1
				elseif o.face then
					m.f = o.face
				end
			end
		end
	end
	-- 宝箱
	-- 宝箱は人ごと（だれかが開けても、ほかの人はまだ開けられる）。中身は開けた人のもの
	for _, c in self.chests do
		c.by = c.by or {}
		do
			for _, a in self.order do
				if a.hp > 0 and not c.by[a.plr.UserId] and hyp(c.x - a.x, c.y - a.y - 10) < 44 then
					c.by[a.plr.UserId] = true
					if rng:NextNumber() < 0.5 then
						local g = 20 + rng:NextInteger(0, 59)
						a.bc += g
						self:fx("loot", c.x, c.y - 20, "Icon/coin", "+" .. g, -a.plr.UserId) -- マイナス：本人にだけ見せる
					else
						local opts = { "normal", "normal", "good", "super", self.d.el }
						local k = opts[rng:NextInteger(1, #opts)]
						a.prof.baits[k] = (a.prof.baits[k] or 0) + 1
						self:fx("loot", c.x, c.y - 20, "Icon/bait_" .. k, G.BAITS[k].n .. " +1", -a.plr.UserId)
						a.baitsChanged = true
					end
				end
			end
		end
	end
	-- クリスマス：ときどきプレゼントが降ってくる。さわった人がもらえる（コイン1000・ダイヤ10・チケット1のどれか）
	if self.xm then
		self.giftT -= dt
		if self.giftT <= 0 then
			self.giftT = 20 + rng:NextNumber() * 20
			if #self.gifts < 3 then
				local gx, gy = self:groupCenter()
				local t = rng:NextNumber() * math.pi * 2
				local r = 110 + rng:NextNumber() * 130
				local x, y = self:clamp(gx + math.cos(t) * r, gy + math.sin(t) * r * 0.6)
				table.insert(self.gifts, { id = self.giftId, x = x, y = y, life = 25 })
				self.giftId += 1
				self:fx("txt", x, y - 60, "プレゼントが降ってきた！")
			end
		end
		-- プレゼントは人ごと：一人ずつ拾える（拾った人の画面からだけ消える）。全員が拾うか、時間切れで消える
		for i = #self.gifts, 1, -1 do
			local g = self.gifts[i]
			g.life -= dt
			g.by = g.by or {}
			for _, got in self.order do
				if got.hp <= 0 or g.by[got.plr.UserId] or hyp(g.x - got.x, g.y - got.y - 10) >= 40 then
					continue
				end
				g.by[got.plr.UserId] = true
				local dq = Daily.fix(got.prof)
				dq.g = (dq.g or 0) + 1 -- デイリークエスト（クリスマス限定）「プレゼントを10個拾う」
				local k = rng:NextInteger(1, 3)
				local icon, msg
				if k == 1 then
					got.bc += 1000
					icon, msg = "Icon/coin", "+1000"
				elseif k == 2 then
					got.gems += 10
					icon, msg = "Icon/gem", "+10"
				else
					got.tix += 1
					icon, msg = "Icon/ticket_xmas", "+1"
				end
				-- 出てきたアイテムのアイコン（拾った本人の画面では、ドロップ表示へ吸いこまれる）
				self:fx("loot", g.x, g.y - 20, icon, msg, -got.plr.UserId)
			end
			local all = true
			for _, a in self.order do
				if not g.by[a.plr.UserId] then
					all = false
				end
			end
			if all or g.life <= 0 then
				table.remove(self.gifts, i)
			end
		end
	end
	-- 敵を出す・次のウェーブ
	self.spawnT -= dt * self.speed
	self.waveT += dt * self.speed
	if #self.queue > 0 and self.spawnT <= 0 and #self.en < 32 then
		local q = self.queue[1]
		if q.elite and self.story and not q.warned then
			-- ストーリーの中ボス：先に警告アニメ（クライアントの fx "warn"）を出して、少し待ってから出す
			-- 同じ画面に中ボスが何体いても、警告は1回だけ
			for _, q2 in self.queue do
				q2.warned = true
			end
			self.spawnT = 1.8
			self:fx("warn", 0, 0, 1)
		else
			self.spawnT = self.spawnGap
			self:spawn(table.remove(self.queue, 1))
		end
	end
	if not self.raid and not self.story and not self.boss and #self.queue == 0 and (#self.en == 0 or self.waveT >= 25) then
		self.between -= dt * self.speed
		if self.between <= 0 then
			self.between = 1.5
			self:nextWave()
		end
	end
	-- テイマー：復活・魔導書ゲージ・餌の待ち時間
	for _, a in self.order do
		if a.itemCD > 0 then
			a.itemCD -= dt
		end
		if a.hp <= 0 then
			a.rev -= dt
			if a.rev <= 0 then
				a.hp = a.mhp * 0.5
				a.rev = 0
				self:fx("revive", a.x, a.y)
			end
			continue
		end
		a.gauge = math.min(100, a.gauge + dt * 1.2 * ((G.CL[a.cls] or {}).gm or 1))
	end
	if self.proOuT then
		self.proOuT -= dt
		if self.proOuT <= 0 then
			self.proOuT, self.proOuM = nil, nil
		end
	end
	-- モンスターの攻撃
	for _, m in self.mons do
		if m.buffT > 0 then
			m.buffT -= dt
		end
		if (m.faceT or 0) > 0 then
			m.faceT -= dt
		end
		if m.focusT > 0 then
			m.focusT -= dt
		end
		if m.ouReady and not self:ouManual(m.owner) then
			-- 待っているあいだにオートで撃つ設定になった
			m.ouReady = nil
			m.nw = 0
			m.ougiT = 0.3
		end
		if m.ougiT then
			m.ougiT -= dt
			if m.ougiT <= 0 then
				m.ougiT = nil
				self:ougi(m)
			end
		end
		local SK = Skills[m.k]
		local rg = SK and SK.p and SK.p.regen
		if rg then
			m.healT += dt
			if m.healT >= 10 then
				m.healT = 0
				for _, a in self.order do
					if a.hp > 0 then
						a.hp = math.min(a.mhp, a.hp + a.mhp * rg)
						self:fx("heal", a.x, a.y, math.floor(rg * 100))
					end
				end
			end
		end
		local C = G.CL[m.cls] or G.CL.BeastTamer
		if self.proOuT and m ~= self.proOuM then
			continue -- 序章：奥義の演出中はほかの仲間は待つ
		end
		m.cd -= dt * (C.spd or 1)
		if m.cd <= 0 then
			local e = if m.focusT > 0 and m.focus and m.focus.hp > 0 then m.focus else self:nearest(m.x, m.y, 280)
			if e then
				m.cd = 1.1 / (m.bspd * (m.owner.sspd or 1) * (if m.buffT > 0 then 1.5 else 1))
				local ow = m.owner
				if ow.hp > 0 then
					ow.gauge = math.min(100, ow.gauge + 2 * (C.gm or 1) * (1 + ((SK and SK.p and SK.p.gauge) or 0)))
				end
				m.f = if e.x < m.x then -1 else 1
				m.faceT = 1.6
				local NA = SK and SK.na
				if NA and NA.multi then
					-- アリス：当たった所ではじけて、まわりの敵 multi 体までまとめて（範囲攻撃）
					self:shoot(m, e, { fv = 0.3, m = (C.skm or 1) * NA.m, aoe = NA.r or 170, aoeN = NA.multi })
				elseif NA and NA.combo then
					-- ハデス：同じ敵に combo 連打
					local o = { fv = 0.3, m = (C.skm or 1) * NA.m }
					self:shoot(m, e, o)
					for i = 1, NA.combo - 1 do
						task.delay(i * 0.16, function()
							if not self.over and e.hp > 0 then
								self:shoot(m, e, o)
							end
						end)
					end
				else
					self:shoot(m, e, { fv = 0.3, m = C.skm or 1 })
				end
				m.na += 1
				if m.na >= (m.wzN or 5) then
					m.na = 0
					self:waza(m, e)
				end
			end
		end
	end
	-- 弾が届いたらダメージ
	for i = #self.shots, 1, -1 do
		local s = self.shots[i]
		s.t -= dt
		if s.t <= 0 then
			table.remove(self.shots, i)
			local e = s.e
			if e.hp > 0 then
				if s.o.aoe then
					self:fx("aoe", e.x, e.y, s.o.aoe, s.src.ek)
					local tg = {}
					for _, t in self.en do
						if t.hp > 0 and hyp(t.x - e.x, t.y - e.y) < s.o.aoe then
							table.insert(tg, t)
						end
					end
					if s.o.aoeN then
						-- 当たる数に上限（近い順）
						table.sort(tg, function(p, q)
							return hyp(p.x - e.x, p.y - e.y) < hyp(q.x - e.x, q.y - e.y)
						end)
					end
					for j, t in tg do
						if s.o.aoeN and j > s.o.aoeN then
							break
						end
						self:hit(s.src, t, s.src.atkV, s.o)
					end
				else
					self:hit(s.src, e, s.src.atkV, s.o)
				end
			end
		end
	end
	-- 全滅
	local live = {}
	for _, a in self.order do
		if a.hp > 0 then
			table.insert(live, a)
		end
	end
	if #live == 0 then
		if self.story then
			-- ストーリー：全員倒れたらコンティニューを待つ（ダイヤでその画面から）
			if not self.cont then
				self.cont = { t = Story.CONT_T }
				self.zones = {}
			end
			return
		end
		self:finish()
		return
	end
	local gd = 0
	for _, a in self.order do
		if a.cls == "Guardian" then
			gd = 0.1
		end
	end
	local function hurt(a, dm)
		if self.invT > 0 then
			return
		end
		dm *= 1 - (a.udr or 0) -- 強化の防御
		a.hp -= dm
		self:fx("hurt", a.x, a.y, math.floor(dm))
		if a.hp <= 0 then
			a.hp = 0
			a.rev = 10
			self.downs = (self.downs or 0) + 1
			self:fx("down", a.x, a.y)
		end
	end
	-- 敵
	for _, e in self.en do
		if e.hp <= 0 then
			continue
		end
		if e.stunT > 0 then
			e.stunT -= dt
			continue
		end
		if e.slowT > 0 then
			e.slowT -= dt
		end
		if (e.boss or e.elite) and not e.raid then
			-- ためている間・ダウン中も、いちばん近い人の方を向く
			local nx, nd = nil, 1e9
			for _, a in live do
				local d = math.abs(a.x - e.x)
				if d < nd then
					nx, nd = a.x, d
				end
			end
			if nx and nd > 2 then
				e.f = if nx < e.x then -1 else 1
			end
		end
		if e.boss then
			if e.brk > 0 then
				e.brk -= dt
				continue
			end
			if e.charge > 0 then
				e.charge -= dt
				local need = e.need or e.mhp * 0.05 * self.n
				if e.chargeDmg >= need then
					e.charge = 0
					e.brk = 8
					self:fx("break", e.x, e.y)
					continue
				end
				if e.charge <= 0 then
					self:fx("bigatk", e.x, e.y)
					for _, a in live do
						local C = G.CL[a.cls] or {}
						hurt(a, (if self.shieldT > 0 then 0.5 else 1) * (a.bhp or a.mhp) * 0.35 * (1 - (C.dr or 0) - gd) * (1 - (a.sdr or 0)))
					end
				end
				continue
			end
			if #e.th > 0 and e.hp / e.mhp < e.th[1] then
				table.remove(e.th, 1)
				e.charge = 5
				e.chargeDmg = 0
				self:fx("charge", e.x, e.y, math.floor(e.need or e.mhp * 0.05 * self.n))
				continue
			end
			if e.raid then
				continue -- レイドのボスは動かない（攻撃は raidStep の予兆つき攻撃）
			end
		end
		-- 敵どうしは少し押し合って、同じ場所に重ならないようにする（真ん中に来ると団子になっていた）
		if not e.boss then
			local px, py = 0, 0
			for _, o in self.en do
				if o ~= e and o.hp > 0 then
					local R = if o.boss then 70 elseif o.elite then 50 else 30
					local ox, oy = e.x - o.x, e.y - o.y
					local d = hyp(ox, oy)
					if d < R then
						if d < 0.5 then
							ox, oy, d = rng:NextNumber() - 0.5, rng:NextNumber() - 0.5, 0.5
						end
						px += ox / d * (R - d)
						py += oy / d * (R - d)
					end
				end
			end
			local pm = hyp(px, py)
			if pm > 0 then
				local s = math.min(pm, 60 * dt)
				e.x, e.y = self:clamp(e.x + px / pm * s, e.y + py / pm * s)
			end
		end
		local tg, td = nil, 1e9
		for _, a in live do
			local d = hyp(a.x - e.x, a.y - e.y)
			if d < td then
				tg, td = a, d
			end
		end
		local reach = if e.boss then 100 elseif e.elite then 60 else 42 -- 敵が集まって届かないまま立ち止まらないように、少し遠くから攻撃する
		if td > reach then
			local k = e.spd * (if e.slowT > 0 then 0.7 else 1) * dt / td
			e.x += (tg.x - e.x) * k
			e.y += (tg.y - e.y) * k
			e.f = if tg.x < e.x then -1 else 1
		else
			-- 攻撃中も相手の方を向く（背中を向けたまま殴らない）
			if math.abs(tg.x - e.x) > 2 then
				e.f = if tg.x < e.x then -1 else 1
			end
			e.cd -= dt
			if e.cd <= 0 then
				e.cd = if e.boss then 2.2 else 1.5 + rng:NextNumber() * 0.6
				local C = G.CL[tg.cls] or {}
				local guard = 0
				for _, m in self.mons do
					local sk = Skills[m.k]
					if m.owner == tg and sk and sk.p and sk.p.guard then
						guard = math.max(guard, sk.p.guard)
					end
				end
				local dm = (if self.shieldT > 0 then 0.5 else 1) * (tg.bhp or tg.mhp) * (if e.boss then 0.08 elseif e.elite then 0.035 else 0.015) * self.lvM * (if self.diff == "Hard" then 1.4 else 1) * (1 - (C.dr or 0) - gd) * (1 - guard) * (1 - (tg.sdr or 0))
				self:fx("eatk", tg.x, tg.y, e.id, e.k) -- 当たる相手の位置（クリスマスの敵は描きおこしの技を出す）
				hurt(tg, dm)
			end
		end
	end
	-- 敵どうしが重ならないように
	for i = 1, #self.en do
		for j = i + 1, #self.en do
			local A, C = self.en[i], self.en[j]
			if not A.boss and not C.boss then
				local dx, dy = C.x - A.x, C.y - A.y
				local d = math.max(hyp(dx, dy), 1)
				if d < 24 then
					local p = (24 - d) / 2 / d
					A.x -= dx * p
					A.y -= dy * p
					C.x += dx * p
					C.y += dy * p
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- レイド：奥から上半身を出した超大型ボス1体。制限時間3分。予兆（赤い範囲）のあとに攻撃。
-- HP 50%・20% で全体攻撃のため（5秒以内に決まったダメージでブレイク）、50% で手下を呼ぶ、20% から怒って攻撃が速くなる
function Battle:raidStart(f0: number)
	local rb = Raid.B[self.raid]
	f0 = math.clamp(f0, 0.01, 1)
	self.f0 = f0
	self.tl = Raid.TIME
	self.zones = {}
	self.zoneId = 1
	self.atkT = 3
	local mhp = self.base * 220 * self.rd.hp -- ノーマル：3人が上手によけて約2分半（シミュレーション）
	local e = {
		id = self.nextId,
		k = self.raid,
		x = 0,
		y = BOSS_Y,
		hp = mhp * f0,
		mhp = mhp,
		cd = 99,
		ek = rb.el,
		boss = true,
		raid = true,
		spd = 0,
		th = {},
		charge = 0,
		chargeDmg = 0,
		need = self.base * 2.2,
		brk = 0,
		bg = 0,
		bgMax = mhp * 0.15,
		stunT = 0,
		slowT = 0,
		f = -1,
	}
	-- まだ通っていない「ため」だけ残す（前回の続きから始めたとき）
	for _, t in { 0.5, 0.2 } do
		if f0 > t then
			table.insert(e.th, t)
		end
	end
	self.summoned = f0 <= 0.5
	self.nextId += 1
	table.insert(self.en, e)
	self.boss = e
	self:fx("rstart", 0, BOSS_Y, rb.n)
end

-- 範囲に入っているか（c＝円 a＝半径、r＝四角 a×b）
local function inZone(z, x: number, y: number): boolean
	if z.k == "c" then
		return hyp(x - z.x, y - z.y) < z.a
	end
	return math.abs(x - z.x) < z.a / 2 and math.abs(y - z.y) < z.b / 2
end

function Battle:addZone(k: string, x: number, y: number, a: number, b: number, t: number, dm: number)
	table.insert(self.zones, { id = self.zoneId, k = k, x = x, y = y, a = a, b = b, t = t, T = t, dm = dm * (self.rd and self.rd.dm or 1) })
	self.zoneId += 1
end

-- 予兆つきの攻撃を1つ選ぶ（怒るともう1つ重ねる）
function Battle:raidAttack(enr: boolean)
	local live = {}
	for _, a in self.order do
		if a.hp > 0 then
			table.insert(live, a)
		end
	end
	if #live == 0 then
		return
	end
	local kinds = { "slam", "rain", "sweep" }
	local function one(kind: string)
		if kind == "slam" then
			-- 叩きつけ：だれかの立っている所に、縦の帯
			local n = math.min(#live, if enr then 3 else (if #live >= 3 then 2 else 1))
			for _ = 1, n do
				local a = live[rng:NextInteger(1, #live)]
				self:addZone("r", a.x, (RY0 + RY1) / 2, 150, RY1 - RY0 + 90, 1.6, 0.24)
			end
		elseif kind == "rain" then
			-- 降りそそぐ：全員の足もとに円＋ばらばらに2つ
			for _, a in live do
				self:addZone("c", a.x, a.y, 78, 0, 1.5, 0.2)
			end
			for _ = 1, 2 do
				self:addZone("c", rng:NextNumber(RX0, RX1), rng:NextNumber(RY0, RY1), 78, 0, 1.5, 0.2)
			end
		else
			-- なぎはらい：横の帯（上か下のどちらかに逃げる）
			local y = rng:NextNumber(RY0 + 20, RY1 - 20)
			self:addZone("r", 0, y, 1500, 110, 1.8, 0.24)
		end
	end
	one(kinds[rng:NextInteger(1, #kinds)])
	if enr and rng:NextNumber() < 0.5 then
		one(kinds[rng:NextInteger(1, #kinds)])
	end
	self:fx("rcast", 0, BOSS_Y, if enr then 1 else 0)
end

function Battle:hurtAlly(a, frac: number)
	if self.invT > 0 or a.hp <= 0 then
		return
	end
	local C = G.CL[a.cls] or {}
	local gd = 0
	for _, b in self.order do
		if b.cls == "Guardian" then
			gd = 0.1
		end
	end
	local guard = 0
	for _, m in self.mons do
		local sk = Skills[m.k]
		if m.owner == a and sk and sk.p and sk.p.guard then
			guard = math.max(guard, sk.p.guard)
		end
	end
	local dm = (if self.shieldT > 0 then 0.5 else 1) * (a.bhp or a.mhp) * frac * (1 - (C.dr or 0) - gd) * (1 - guard) * (1 - (a.sdr or 0)) * (1 - (a.udr or 0))
	a.hp -= dm
	self:fx("hurt", a.x, a.y, math.floor(dm))
	if a.hp <= 0 then
		a.hp = 0
		a.rev = 10
		self:fx("down", a.x, a.y)
	end
end

-- 予兆の時間が終わった範囲：中にいたらダメージ（レイドとストーリーで共通）
function Battle:zoneTick(dt: number)
	for i = #self.zones, 1, -1 do
		local z = self.zones[i]
		z.t -= dt
		if z.t <= 0 then
			table.remove(self.zones, i)
			self:fx("zhit", z.x, z.y, z.k, z.a, z.b)
			for _, a in self.order do
				-- 範囲が重なっていても、同じ攻撃で当たるのは1回だけ
				if a.hp > 0 and inZone(z, a.x, a.y) and (a.zHit or -1) < self.t - 0.5 then
					a.zHit = self.t
					self:hurtAlly(a, z.dm)
				end
			end
		end
	end
end

function Battle:zoneList()
	local z = {}
	for _, q in self.zones or {} do
		table.insert(z, { q.id, q.k, math.floor(q.x), math.floor(q.y), math.floor(q.a), math.floor(q.b), math.floor(q.t / q.T * 100) })
	end
	return z
end

-- ストーリーの中ボス・ボス：レイドのような予兆つき攻撃（赤い範囲が出てから落ちる）
local SATK = { slam = "たたきつけ！", rain = "闇の雨！", sweep = "なぎはらい！" }
function Battle:storyAttack(e)
	local live = {}
	for _, a in self.order do
		if a.hp > 0 then
			table.insert(live, a)
		end
	end
	if #live == 0 then
		return
	end
	local Y0, Y1 = Story.Y0, Story.Y1
	local hard = if self.diff == "Hard" then 1.3 else 1
	local dm = (if e.boss then 0.2 else 0.12) * hard
	local kinds = if e.boss then { "slam", "rain", "sweep" } else { "slam", "rain" }
	local kind = kinds[rng:NextInteger(1, #kinds)]
	if kind == "slam" then
		local n = if e.boss then math.min(#live, 2) else 1
		for _ = 1, n do
			local a = live[rng:NextInteger(1, #live)]
			self:addZone("r", a.x, (Y0 + Y1) / 2, 130, Y1 - Y0 + 90, 1.7, dm)
		end
	elseif kind == "rain" then
		local r = if e.boss then 74 else 64
		if e.boss then
			for _, a in live do
				self:addZone("c", a.x, a.y, r, 0, 1.6, dm)
			end
			for _ = 1, 2 do
				self:addZone("c", rng:NextNumber(self.bx0 + 60, self.bx1 - 60), rng:NextNumber(Y0, Y1), r, 0, 1.6, dm)
			end
		else
			local a = live[rng:NextInteger(1, #live)]
			self:addZone("c", a.x, a.y, r, 0, 1.6, dm)
		end
	else
		local y = rng:NextNumber(Y0 + 20, Y1 - 20)
		self:addZone("r", (self.bx0 + self.bx1) / 2, y, self.bx1 - self.bx0 + 100, 100, 1.9, dm)
	end
	self:fx("txt", e.x, e.y - (if e.boss then 170 else 120), SATK[kind])
end

function Battle:raidStep(dt: number)
	self.tl -= dt
	if self.tl <= 0 then
		self:raidEnd(false)
		return
	end
	local e = self.boss
	if not e or e.hp <= 0 then
		return
	end
	self:zoneTick(dt)
	-- 50%：手下を呼ぶ
	if not self.summoned and e.hp / e.mhp < 0.5 then
		self.summoned = true
		for i = 1, 6 do
			table.insert(self.queue, { id = self.d.mi[(i - 1) % 4 + 1], hp = self.base * 2 })
		end
		self.spawnGap = 0.4
		self:fx("txt", 0, BOSS_Y - 260, "手下を呼んだ！")
	end
	if e.brk > 0 or e.charge > 0 then
		return
	end
	self.atkT -= dt
	if self.atkT <= 0 then
		local enr = e.hp / e.mhp < 0.2
		if enr and not self.enraged then
			self.enraged = true
			self:fx("txt", 0, BOSS_Y - 260, "怒った！攻撃が速くなる")
		end
		self.atkT = if enr then 2.4 else 3.4
		self:raidAttack(enr)
	end
end

-- 報酬（クリア：全部。失敗：削った割合×0.7。たまごはクリアだけ）。回数・残りHP・はじめてのクリアは init.server で
function Battle:raidRes(a, clear: boolean, quit: boolean?)
	local rb = Raid.B[self.raid]
	local R = Raid.REW
	local e = self.boss
	local f1 = if clear then 0 else (if e then math.max(0, e.hp / e.mhp) else self.f0)
	local dealt = math.max(0, self.f0 - f1)
	local DF = self.rd or Raid.DIFF.Normal
	local k = (if clear then 1 else dealt * 0.7) * DF.rew
	local dmg = {}
	for _, x in self.order do
		table.insert(dmg, { n = x.name, v = math.floor(x.dmg), c = (G.CL[x.cls] or G.CL.BeastTamer).c, u = x.plr.UserId })
	end
	table.sort(dmg, function(p, q)
		return p.v > q.v
	end)
	local rank = 1
	for i, x in dmg do
		if x.u == a.plr.UserId then
			rank = i
		end
		x.u = nil
	end
	local bonus = if clear and #dmg >= 2 then ({ 5, 3, 1 })[rank] or 0 else 0
	-- 貢献ポイント：削ったHPのうち自分の分（与えたダメージの割合）
	local tot, mine = 0, 0
	for _, x in self.order do
		tot += x.dmg
		if x == a then
			mine = x.dmg
		end
	end
	local share = if tot > 0 then mine / tot else 0
	local pts = math.floor(Raid.PT.per * dealt * share * DF.rew + (if clear then Raid.PT.clear * DF.rew else 0) + 0.5)
	-- ボスの魂：クリアしたときだけ、難易度ごとの確率で
	local soul = if clear and rng:NextNumber() < (DF.soul or 0) then 1 else 0
	local C = G.CL[a.cls] or G.CL.BeastTamer
	if clear and not a.raidEgg then
		a.raidEgg = true
		local r = F.rollEgg(rng, "Hard", DF.eggStage, DF.egg, C.tame, Eggs.bossWeights)
		table.insert(a.eggs, r)
	end
	return {
		raid = self.raid,
		rdiff = self.rdiff,
		clear = clear or nil,
		quit = quit or nil,
		f0 = self.f0,
		f1 = f1,
		dealt = dealt,
		counted = clear or dealt >= Raid.COUNT,
		rank = rank,
		medals = math.floor(R.medals * k + 0.5) + bonus,
		mats = if clear then rng:NextInteger(DF.mats[1], DF.mats[2]) elseif dealt >= 0.5 then DF.mats[1] - 1 else 0,
		soul = soul,
		pts = pts,
		wave = 0,
		bosses = if clear then 1 else 0,
		time = self.t,
		coins = math.floor((R.coins * k * (rb.coin or 1) + self.coins) * (C.coin or 1) + 0.5) + a.bc,
		gems = math.floor(R.gems * k + 0.5) + a.gems,
		tix = a.tix,
		exp = math.floor(R.exp * k + self.exp + 0.5),
		eggs = a.eggs,
		el = rb.el or "Light",
		dmg = dmg,
		dname = rb.n,
	}
end

function Battle:raidEnd(clear: boolean)
	if self.over then
		return
	end
	self.over = true
	self.zones = {}
	for _, a in self.order do
		if not a.paid then
			a.paid = true
			Battle.onFinish(a.plr, self:raidRes(a, clear))
		end
	end
end

-- クライアントに送るレイドの様子
function Battle:raidView()
	if not self.raid then
		return nil
	end
	local z = self:zoneList()
	local e = self.boss
	return {
		k = self.raid,
		df = self.rdiff,
		tl = math.max(0, math.ceil(self.tl or 0)),
		z = z,
		bg = if e and e.bgMax then math.floor(e.bg / e.bgMax * 100) else 0,
		brk = if e and e.brk > 0 then math.ceil(e.brk) else nil,
	}
end

--------------------------------------------------------------------------------
-- ストーリー：左から右へ進むベルトスクロール。画面の敵を全部倒すと右へ進める（GO →）。
-- いちばん前の人が次の画面に入ると、その画面の敵が出て、左はしも前へ（うしろの人は引っぱられる）
function Battle:storyStart()
	local L = self.sst.L
	self.lvM = 1 + 0.08 * (L - 1)
	self.hpG = 1.1 ^ (L - 1)
	self.scrI = 0
	self.downs = 0
	self.contN = 0
	self.elites = 0
	self.zones = {}
	self.zoneId = 1
	self:storyScreen()
	if not self.sst.pro then
		self:fx("stage", 0, 0, Story.key(self.story.ch, self.story.st), self.sst.n)
	end
end

-- 序章の終わり：霧の主の呪い。報酬はなし（init.server の onFinish が res.pro を見て、クライアントが呪いの演出をする）
function Battle:proEnd()
	if self.over then
		return
	end
	self.over = true
	self:fx("pcurse", 0, 0)
	for _, a in self.order do
		if not a.paid then
			a.paid = true
			Battle.onFinish(a.plr, { pro = true })
		end
	end
end

function Battle:storyScreen()
	self.scrI += 1
	local sc = self.sst.scr[self.scrI]
	local x0 = Story.X0 + (self.scrI - 1) * Story.SW
	self.bx0, self.bx1 = x0, x0 + Story.SW
	self.lock = true
	-- 画面に入ったら、うしろに残った人は前へ歩かせる（storyStep で少しずつ引っぱる）
	for _, a in self.order do
		if a.x < self.bx0 + 40 then
			a.tx = math.max(a.tx, self.bx0 + 60 + rng:NextNumber() * 40)
		end
	end
	local d = self.d
	local hp = self.base * 30 / 14 * self.hpG
	for i = 1, sc.n do
		local id = if rng:NextNumber() < 0.85 then d.mi[rng:NextInteger(1, 4)] else d.mi[5]
		local shiny = rng:NextNumber() < 0.05
		table.insert(self.queue, { id = id, shiny = shiny or nil, hp = hp * (if shiny then 1.4 else 1), side = if sc.both and i % 2 == 0 then -1 else 1 })
	end
	if sc.both then
		self:fx("txt", x0 + Story.SW / 2, Story.Y0 + 20, "はさみうち！ 左からも敵が来る！")
	end
	if self.sst.pro and sc.t then
		self:fx("stage", 0, 0, sc.t, sc.tn)
		if self.scrI == 1 then
			self.proMoveT = 3.2 -- 動かし方の案内（止めない）
		elseif self.scrI == 2 then
			self.proSpellT = 4.5 -- 魔導書の案内（止めて教える）
		end
	end
	-- 中ボス：雑魚の途中で出る
	for j, eid in sc.el or {} do
		table.insert(self.queue, math.min(#self.queue + 1, math.floor(sc.n / 2) + j), { id = eid, hp = hp * 10, elite = true, side = 1 })
	end
	self.spawnGap = if self.sst.pro then 0.22 else 0.5 -- 序章は一気にたくさん
	self.spawnT = if self.scrI > 1 then 2.2 else 0.6 -- 2画面目からはスクロールが終わるのを待って出す
	if sc.boss then
		-- ラスボス：スクロールが終わったら警告アニメ（ドクロ）→ ボスが出る（storyStep の bossW）
		self.bossW = 4.2
		self.spawnT = 4.6
		self.warnT = if self.scrI > 1 then 1.6 else 0
	elseif self.scrI > 1 and not self.sst.pro then
		self:fx("scr", 0, 0, self.scrI, #self.sst.scr)
	end
end

-- true を返すと、このフレームのほかの動きは止める（コンティニュー待ち）
function Battle:storyStep(dt: number): boolean
	if self.cont then
		self.t -= dt -- 待っている時間はタイムに入れない
		self.cont.t -= dt
		if self.cont.t <= 0 then
			self.cont = nil
			self:storyEnd(false)
		end
		return true
	end
	-- 序章の案内：ボタンを押すまで止める（25秒たったら自動で進める）
	if self.proHold then
		self.t -= dt
		self.proHoldT += dt
		if self.proHoldT > 25 then
			local plr = self.order[1] and self.order[1].plr
			if self.proHold == "ougi" and plr then
				self:ougiPress(plr)
			elseif plr then
				self:spell(plr)
			end
			self.proHold = nil
			self:fx("pguide", 0, 0, "off")
		end
		return true
	end
	if self.proMoveT then
		self.proMoveT -= dt
		if self.proMoveT <= 0 then
			self.proMoveT = nil
			self:fx("pguide", 0, 0, "move")
		end
	end
	if self.proSpellT then
		self.proSpellT -= dt
		if self.proSpellT <= 0 then
			self.proSpellT = nil
			for _, a in self.order do
				a.gauge = 100
			end
			self.proHold, self.proHoldT = "spell", 0
			self:fx("pguide", 0, 0, "spell")
		end
	end
	if self.warnT then
		self.warnT -= dt
		if self.warnT <= 0 then
			self.warnT = nil
			self:fx("warn", 0, 0, 2)
		end
	end
	if self.bossW then
		self.bossW -= dt
		if self.bossW <= 0 then
			self.bossW = nil
			local d = self.d
			self.bossN += 1
			local bid = self.sst.boss or d.boss -- ステージでボスを変えられる（第6・7章）
			self.boss = self:spawn({ id = bid, hp = self.base * 60 * self.hpG * (self.sst.bossHp or 1), boss = true })
			self:fx("wave", 0, 0, self.scrI, self.sst.bossN or Monsters[bid].n, true)
		end
	end
	-- 序章：霧の主を削りきったら呪い
	if self.sst.pro and self.boss and self.boss.hp <= self.boss.mhp * Story.PRO_HP then
		self:proEnd()
		return true
	end
	-- 中ボス・ボスの予兆つき攻撃
	self:zoneTick(dt)
	for _, e in self.en do
		if e.hp > 0 and (e.boss or e.elite) and e.stunT <= 0 and e.brk <= 0 and e.charge <= 0 then
			e.zT = (e.zT or (2.5 + rng:NextNumber() * 1.5)) - dt
			if e.zT <= 0 then
				e.zT = if e.boss then (if e.hp / e.mhp < 0.3 then 3.8 else 5) else 7 + rng:NextNumber() * 1.5
				self:storyAttack(e)
			end
		end
	end
	if #self.en == 0 and #self.zones > 0 then
		self.zones = {} -- 倒したら、残った予兆は消す
	end
	if self.lock and not self.bossW and #self.queue == 0 and #self.en == 0 then
		if self.scrI >= #self.sst.scr then
			self:storyEnd(true)
			return true
		end
		-- 序章：カードはなし。少し待って次のステージへ
		if self.sst.pro then
			if not self.proNext then
				self.proNext = 1.6
				self:fx("sgo", 0, 0)
			end
			self.proNext -= dt
			if self.proNext <= 0 then
				self.proNext = nil
				self:storyScreen()
			end
			return false
		end
		-- 画面クリア：みんなにバフのカードを3枚くばる。全員がえらぶ（時間切れはランダム）と次の画面へ自動で進む
		if not self.pick then
			self.pick = { t = Story.PICK_T }
			for _, a in self.order do
				a.popt = Story.deal(rng)
				a.ppk = nil
			end
			self:fx("sgo", 0, 0)
		end
	end
	if self.pick then
		self.t -= dt -- えらんでいる時間はタイムに入れない
		self.pick.t -= dt
		local left = 0
		for _, a in self.order do
			if not a.ppk then
				left += 1
			end
		end
		if left == 0 or self.pick.t <= 0 then
			for _, a in self.order do
				if not a.ppk then
					self:storyPick(a.plr, rng:NextInteger(1, #a.popt))
				end
				a.popt = nil
			end
			self.pick = nil
			self:storyScreen()
		end
	end
	if not self.lock then
		local nx0 = Story.X0 + self.scrI * Story.SW
		for _, a in self.order do
			if a.hp > 0 and a.x > nx0 + 150 then
				self:storyScreen()
				break
			end
		end
	end
	for _, a in self.order do
		-- 左はしより後ろにいる人は、すべるように前へ（ぱっと消えて出ないように）
		if a.x < self.bx0 + 20 then
			a.x = math.min(self.bx0 + 20, a.x + 320 * dt)
		end
		a.x = math.min(a.x, self.bx1 - 20)
		a.tx = math.clamp(a.tx, self.bx0 + 24, self.bx1 - 24)
		a.y = math.clamp(a.y, Story.Y0, Story.Y1)
	end
	return false
end

-- バフのカードをえらぶ（i＝1〜3）。同じカードはかさなる
function Battle:storyPick(plr: Player, i: number)
	local a = self.allies[plr]
	if not self.pick or not a or not a.popt or a.ppk then
		return { err = "いまはえらべません" }
	end
	local id = a.popt[i]
	local c = id and Story.CARDI[id]
	if not c then
		return { err = "カードがありません" }
	end
	a.ppk = i
	a.scards = a.scards or {}
	table.insert(a.scards, id)
	local v = c.v
	if c.k == "atk" then
		a.satk = (a.satk or 1) + v
	elseif c.k == "spd" then
		a.sspd = (a.sspd or 1) + v
	elseif c.k == "crit" then
		a.scrit = (a.scrit or 0) + v
	elseif c.k == "dr" then
		a.sdr = math.min(0.6, (a.sdr or 0) + v)
	elseif c.k == "hp" then
		local add = a.mhp * v
		a.mhp += add
		if a.hp > 0 then
			a.hp += add
		end
	elseif c.k == "heal" then
		if a.hp > 0 then
			a.hp = a.mhp
		end
	elseif c.k == "gauge" then
		a.gauge = math.min(100, a.gauge + v)
	end
	self:fx("txt", a.x, a.y - 90, c.n)
	return { ok = true }
end

function Battle:storyCost(): number
	return Story.CONT[math.min(self.contN + 1, #Story.CONT)]
end

-- コンティニュー：だれか一人がダイヤを払うと、全員が満タンで立ち上がる（3秒無敵）
function Battle:storyCont(plr: Player)
	local a = self.allies[plr]
	if not self.cont or not a or self.over then
		return { err = "いまはできません" }
	end
	local cost = self:storyCost()
	if (a.prof.gems or 0) < cost then
		return { err = "ダイヤが足りません（" .. cost .. "）" }
	end
	a.prof.gems -= cost
	self.contN += 1
	a.contU = true
	self.cont = nil
	for _, x in self.order do
		x.hp = x.mhp
		x.rev = 0
		self:fx("revive", x.x, x.y)
	end
	self.invT = 3
	self.invMax = 3
	self:fx("txt", a.x, a.y - 90, a.name .. " がコンティニュー！")
	return { ok = true }
end

function Battle:storyRes(a, clear: boolean, stars: number, quit: boolean?)
	local dmg = {}
	for _, x in self.order do
		table.insert(dmg, { n = x.name, v = math.floor(x.dmg), c = (G.CL[x.cls] or G.CL.BeastTamer).c, u = x.plr.UserId })
	end
	local C = G.CL[a.cls] or G.CL.BeastTamer
	local L = self.sst.L
	local bonus = if clear then math.floor(300 + 200 * L) else 0 -- クリアのボーナス（くり返しでももらえる）
	return {
		story = Story.key(self.story.ch, self.story.st),
		sch = self.story.ch,
		sst = self.story.st,
		sname = self.sst.n,
		clear = clear or nil,
		stars = stars,
		quit = quit or nil,
		downs = self.downs,
		cont = a.contU or nil,
		coop = self.n >= 2 or nil,
		elites = self.elites,
		scr = self.scrI,
		scrN = #self.sst.scr,
		tlim = self.sst.time,
		wave = 0,
		bosses = if clear and self.sst.scr[#self.sst.scr].boss then 1 else 0,
		time = self.t,
		coins = math.floor((self.coins + bonus) * (C.coin or 1) + 0.5) + a.bc,
		gems = a.gems,
		tix = a.tix,
		exp = math.floor(self.exp + (if clear then 40 * L else 0) + 0.5),
		eggs = a.eggs,
		el = self.d.el,
		dmg = dmg,
		dname = self.d.n,
		bk = self.d.id .. "Normal",
	}
end

function Battle:storyEnd(clear: boolean)
	if self.sst.pro then
		self:proEnd()
		return
	end
	if self.over then
		return
	end
	self.over = true
	local stars = 0
	if clear then
		stars = 1 + (if self.downs == 0 then 1 else 0) + (if self.t <= self.sst.time then 1 else 0)
	end
	self:fx("sclr", 0, 0, if clear then stars else -1)
	for _, a in self.order do
		if not a.paid then
			a.paid = true
			Battle.onFinish(a.plr, self:storyRes(a, clear, stars))
		end
	end
	Battle.onStoryEnd(self, clear)
end
Battle.onStoryEnd = function(_b, _clear: boolean) end -- 協力のとき、チームのオート（行き先をそろえる）を始める（init.server が決める）

function Battle:storyView()
	if not self.story then
		return nil
	end
	return {
		x0 = math.floor(self.bx0),
		x1 = math.floor(self.bx1),
		lk = self.lock or nil,
		i = self.scrI,
		n = #self.sst.scr,
		len = Story.SW * #self.sst.scr,
		ct = if self.cont then math.ceil(self.cont.t) else nil,
		cc = if self.cont then self:storyCost() else nil,
		dn = self.downs,
		tm = self.sst.time,
		z = self:zoneList(),
	}
end

function Battle:snapshot()
	local pl, mo, en = {}, {}, {}
	for _, a in self.order do
		table.insert(pl, { u = a.plr.UserId, n = a.name, x = math.floor(a.x), y = math.floor(a.y), hp = math.floor(a.hp), mh = math.floor(a.mhp), dn = a.hp <= 0 or nil, av = a.av, c = a.cls, bw = bestWave(a.prof), ti = Story.title(a.prof.title), au = if type(a.prof.auto) == "table" and a.prof.auto.on then true else nil })
	end
	for _, m in self.mons do
		table.insert(mo, { id = m.id, k = m.k, o = m.owner.plr.UserId, x = math.floor(m.x), y = math.floor(m.y), f = m.f, s = m.shiny, bf = m.buffT > 0 or nil })
	end
	for _, e in self.en do
		table.insert(en, { id = e.id, k = e.k, x = math.floor(e.x), y = math.floor(e.y), hp = math.floor(e.hp), mh = math.floor(e.mhp), f = e.f, boss = e.boss, el = e.elite and true or nil, s = e.shiny, ch = e.charge > 0 or nil, br = e.brk > 0 or nil })
	end
	return {
		scene = "battle",
		did = if self.raid then "Raid" elseif self.story then "S:" .. self.d.id .. ":" .. (if self.sst.pro then "P" else Story.key(self.story.ch, self.story.st)) else self.d.id,
		dn = if self.raid then Raid.B[self.raid].n elseif self.story then (if self.sst.pro then "" else Story.key(self.story.ch, self.story.st) .. " ") .. self.sst.n else self.d.n,
		diff = self.diff,
		t = math.floor(self.t),
		wave = self.wave,
		sv = self:countVotes(), -- WAVEスキップにチェックした人数
		sn = #self.order,
		pl = pl,
		mo = mo,
		en = en,
		fx = self.fxl,
		fev = math.floor(self.fever),
		fevT = if self.feverT > 0 then math.ceil(self.feverT) else nil,
		sh = self.shieldT > 0 or nil,
		over = self.over or nil,
		rd = self:raidView(),
		sg = self:storyView(),
		chp = self.chp, -- ストーリーの宝箱の位置（"x,y;x,y"）
	}
end

-- エラーで進まなくなったバトル：報酬を渡して全員をぬけさせる（ルームは待ちにもどる）
function Battle.abort(b)
	for _, a in table.clone(b.order) do
		pcall(b.payout, b, a.plr, true)
		pcall(b.leave, b, a.plr)
		Battle.of[a.plr] = nil
		Battle.onAbort(a.plr)
	end
	local i = table.find(list, b)
	if i then
		table.remove(list, i)
		Battle.onEnd(b)
	end
end
Battle.onAbort = function(_plr: Player) end -- 街にもどす（init.server が決める）

function Battle.step(dt: number)
	for _, b in table.clone(list) do
		-- 1つのバトルでエラーが出ても、ほかのバトルは止めない。続けてエラーなら、そのバトルは終わらせる
		local ok, er = pcall(b.stepOne, b, dt)
		if not ok then
			b.errN = (b.errN or 0) + 1
			if b.errN == 1 or b.errN % 60 == 0 then
				warn("[Battle] step error:", er)
			end
			if b.errN >= 90 then
				Battle.abort(b)
				continue
			end
		else
			b.errN = 0
		end
		b.acc += dt
		if b.acc >= 0.1 then
			b.acc = 0
			local st = b:snapshot()
			b.fxl = {}
			for _, a in b.order do
				local C = G.CL[a.cls] or G.CL.BeastTamer
				-- dr：ここまでのドロップ（コイン・ダイヤ・たまご・チケット）。右上に出す
				local me = { lead = a.lead, og = b:ouGauge(a), ogr = (b:ouManual(a) and b:ouGauge(a) == 100) or nil, g = math.floor(a.gauge), cd = math.max(0, a.itemCD), sw = math.max(0, 3 - (b.elapsed - a.swT)), rev = if a.hp <= 0 then math.ceil(a.rev) else nil, dr = { c = math.floor(b.coins * (C.coin or 1) + 0.5) + a.bc, g = a.gems, t = a.tix, e = a.eggs } }
				-- cs：この人が開けた宝箱（"1"＝開けた）
				local cs = {}
				for i, c in b.chests do
					cs[i] = if c.by and c.by[a.plr.UserId] then "1" else "0"
				end
				me.cs = table.concat(cs)
				-- pk：ストーリーのバフのカード（くばられたid・えらんだ番号・のこり秒・まだの人数）。sc：もらったカード
				if b.pick and a.popt then
					local w = 0
					for _, x in b.order do
						if not x.ppk then
							w += 1
						end
					end
					me.pk = { o = a.popt, c = a.ppk, t = math.ceil(b.pick.t), w = w }
				end
				me.sc = a.scards
				-- bf：今かかっている効果（名前・アイコン・のこり秒・最大秒・内容）。左下に残り時間つきで出す
				local bf = {}
				for _, m in b.mons do
					if m.owner == a and m.buffT > 0 then
						table.insert(bf, { m.buffN or "パワーアップ", m.buffI or "Icon/sword", m.buffT, m.buffMax or m.buffT, "攻撃×" .. m.buffM })
						break
					end
				end
				if b.shieldT > 0 then
					table.insert(bf, { "守護の結界", "Icon/shield", b.shieldT, 10, "被ダメージ半減" })
				end
				if b.critT > 0 then
					table.insert(bf, { "狩人の集中", "Icon/sword", b.critT, 10, "全部クリティカル" })
				end
				if b.coinT > 0 then
					table.insert(bf, { "真夜中ボーナス", "Icon/coin", b.coinT, 10, "コイン×" .. b.coinM })
				end
				if b.invT > 0 then
					table.insert(bf, { "不死鳥の加護", "Icon/crown", b.invT, b.invMax or 5, "無敵" })
				end
				for _, x in bf do
					x[3] = math.floor(x[3] * 10 + 0.5) / 10
				end
				me.bf = if #bf > 0 then bf else nil
				-- gf：この人がまだ拾っていないプレゼント
				local gf = {}
				for _, g in b.gifts do
					if not (g.by and g.by[a.plr.UserId]) then
						table.insert(gf, { g.id, math.floor(g.x), math.floor(g.y) })
					end
				end
				me.gf = if #gf > 0 then gf else nil
				local s2 = table.clone(st)
				s2.me = me
				if a.baitsChanged then
					a.baitsChanged = nil
					s2.baits = a.prof.baits
				end
				Battle.send(a.plr, s2)
			end
		end
	end
end

return Battle
