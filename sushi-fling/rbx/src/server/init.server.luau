--!strict
-- 寿司を飛ばして届けろ：サーバー
-- 投げた結果はサーバーで計算しなおす（クライアントはゲージの位置と、わさびを使ったフレームだけ送る）
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local DSS = game:GetService("DataStoreService")
local MPS = game:GetService("MarketplaceService")

local Shared = RS:WaitForChild("Shared")
local Cfg = require(Shared:WaitForChild("Cfg"))
local Flight = require(Shared:WaitForChild("Flight"))
local World = require(script:WaitForChild("World"))

local ev = Instance.new("RemoteEvent")
ev.Name = "SF"
ev.Parent = RS
-- ライブ中継：投げている人の 寿司の位置を みんなに くばる（町の 大きな モニター用）
do
	local live = Instance.new("UnreliableRemoteEvent")
	live.Name = "SF_Live"
	live.Parent = RS
	local lastT: { [number]: number } = {}
	live.OnServerEvent:Connect(function(plr: Player, x: any, y: any, r: any, ph: any)
		if type(x) ~= "number" or type(y) ~= "number" or type(r) ~= "number" or type(ph) ~= "number" then
			return
		end
		if x ~= x or y ~= y or r ~= r or math.abs(x) > 1e6 or math.abs(y) > 1e5 then
			return
		end
		local now = os.clock()
		if now - (lastT[plr.UserId] or 0) < 0.05 then
			return
		end
		lastT[plr.UserId] = now
		live:FireAllClients(plr, x, y, math.clamp(r, -4, 4), math.clamp(math.floor(ph), 0, 3))
	end)
	Players.PlayerRemoving:Connect(function(plr)
		lastT[plr.UserId] = nil
	end)
end

local okW, errW = pcall(World.build)
if not okW then
	warn("[SF] World.build failed: " .. tostring(errW))
end

-- セーブデータ
type Prof = { coins: number, best: number, arm: number, was: number, n: number, inv: { [string]: number }, gate: number, lane: number, noren: number, dday: number, streak: number, codes: { [string]: boolean }, boost: number, rcpt: { string }, xs: number, gv: number, geta: { string }, gm: number, yk: number, bank: { number }, bt: number, sk: number, ao: number, shelf: { string }, shl: number, lk: { [string]: boolean } }
local store: DataStore? = nil
local bestStore: OrderedDataStore? = nil
pcall(function()
	store = DSS:GetDataStore("SF_v1")
	bestStore = DSS:GetOrderedDataStore("SF_best_v2")
end)
local profs: { [number]: Prof } = {}
local loaded: { [number]: boolean } = {}
local lastThrow: { [number]: number } = {}
local tapLog: { [number]: { number } } = {}
local goldI = 0
local goldNext = 0
local vipConn: { [number]: boolean } = {}
local vipTag: (Player) -> ()

local function fresh(): Prof
	return { coins = 0, best = 0, arm = 0, was = 0, n = 0, inv = {}, gate = 1, lane = 0, noren = 0, dday = 0, streak = 0, codes = {}, boost = 0, rcpt = {}, xs = Cfg.XS, gv = 2, geta = {}, gm = 0, yk = 1, bank = {}, bt = 0, sk = 0, ao = 1, shelf = {}, shl = 0, lk = {} }
end

local function fix(d: any): Prof
	local p = fresh()
	local pa: any = p
	if type(d) == "table" then
		for k, v in pa do
			if type(d[k]) == type(v) then
				pa[k] = d[k]
			end
		end
	end
	p.arm = math.clamp(math.floor(p.arm), 0, Cfg.ARM_MAX)
	p.was = math.clamp(math.floor(p.was), 0, Cfg.WAS_MAX)
	p.yk = math.clamp(math.floor(p.yk), 1, #Cfg.YAKUMI)
	p.shl = math.clamp(math.floor(p.shl), 0, Cfg.SHELF_MAX - Cfg.SHELF_START)
	-- エリアを長くする前の記録は、同じ場所になるように倍にする
	if type(d) == "table" and d.xs == nil then
		p.best = (tonumber(p.best) or 0) * Cfg.XS
		p.xs = Cfg.XS
	end
	-- ゲートができる前に遊んでいた人：もう届いたエリアまでは開けておく
	if type(d) == "table" and d.gate == nil then
		local _, ai = Cfg.areaAt(Cfg.LAUNCH.X + p.best)
		p.gate = ai
	end
	-- エリアを 12 こに分けた：前のゲートの番号を新しい番号に
	if type(d) == "table" and d.gate ~= nil and d.gv == nil then
		p.gate = Cfg.OLD_GATE[math.clamp(math.floor(tonumber(d.gate) or 1), 1, 6)]
	end
	p.gv = 2
	p.gate = math.clamp(math.floor(p.gate), 1, #Cfg.AREAS)
	p.lane = math.clamp(math.floor(p.lane), 0, Cfg.LANE_MAX)
	local inv = {}
	for k, v in p.inv do
		if type(k) == "string" and Cfg.parseKey(k) and type(v) == "number" and v > 0 then
			inv[k] = math.floor(v)
		end
	end
	p.inv = inv
	local g = {}
	for i, k in p.geta do
		if type(i) == "number" and i <= 60 then
			g[i] = if type(k) == "string" then k else ""
		end
	end
	for i = 1, #g do
		g[i] = g[i] or ""
	end
	p.geta = g
	p.noren = math.max(0, math.floor(p.noren))
	-- 下駄に たまっていた コイン（ぬけているあいだも たまる）
	local bk = {}
	for i = 1, #p.bank do
		local v = tonumber(p.bank[i]) or 0
		bk[i] = if v == v and v > 0 and v < 1e30 then v else 0
	end
	p.bank = bk
	p.sk = math.max(0, math.floor(p.sk))
	p.streak = math.clamp(math.floor(p.streak), 0, 7)
	local cs = {}
	for k, v in p.codes do
		if type(k) == "string" and v == true then
			cs[k] = true
		end
	end
	p.codes = cs
	local rc = {}
	for _, v in p.rcpt do
		if type(v) == "string" then
			table.insert(rc, v)
		end
	end
	p.rcpt = rc
	-- 登録（売らない 寿司）
	local lk = {}
	local nlk = 0
	for k, v in p.lk do
		if type(k) == "string" and v == true and Cfg.parseKey(k) and nlk < 300 then
			lk[k] = true
			nlk += 1
		end
	end
	p.lk = lk
	return p
end

-- ゲームパス（入ったときと買ったときに調べる）
local owns: { [number]: { [string]: boolean } } = {}
local function has(uid: number, k: string): boolean
	local o = owns[uid]
	return o ~= nil and o[k] == true
end
local function passIdOf(k: string): number
	for _, ps in Cfg.PASS do
		if ps.k == k then
			return ps.id
		end
	end
	return 0
end
local function checkPasses(plr: Player)
	local o = owns[plr.UserId] or {}
	owns[plr.UserId] = o
	local p = profs[plr.UserId]
	for _, ps in Cfg.PASS do
		if ps.id > 0 and not o[ps.k] then
			local function ask(): boolean
				local ok, res = pcall(function()
					return MPS:UserOwnsGamePassAsync(plr.UserId, ps.id)
				end)
				if ok and res then
					o[ps.k] = true
					if p then
						p.codes["#" .. ps.k] = true
					end
				end
				return ok
			end
			if not ask() then
				-- Roblox に 聞くのが 失敗したら うしろで やりなおす（入るのは 待たせない）
				task.spawn(function()
					for try = 1, 4 do
						task.wait(try * 3)
						if plr.Parent == nil or ask() then
							break
						end
					end
					if plr.Parent and o[ps.k] then
						vipTag(plr)
					end
				end)
			end
		end
		-- 一度 持っていると わかった パスは セーブにも おぼえておく（つぎに 聞けなくても 消えない）
		if p then
			if o[ps.k] then
				p.codes["#" .. ps.k] = true
			elseif p.codes["#" .. ps.k] then
				o[ps.k] = true
			end
		end
	end
	-- コードで もらった パス（VIP など）
	if p then
		for c in p.codes do
			local cd = Cfg.CODES[c]
			if cd and cd.pass then
				o[cd.pass] = true
			end
		end
	end
end
local function evNow(): string
	return Cfg.eventKey(os.time())
end
local function festOn(): boolean
	return evNow() == "fest"
end
local function uidOf(p: Prof): number
	for uid, q in profs do
		if q == p then
			return uid
		end
	end
	return 0
end
local function mul(p: Prof): number
	local uid = uidOf(p)
	local m = Cfg.norenMul(p.noren)
	if has(uid, "x2") then
		m *= 2
	end
	if has(uid, "vip") then
		m *= 1.25
	end
	if p.boost > os.time() then
		m *= 3
	end
	if festOn() then
		m *= 2
	end
	-- クリスマスタイム：コイン ×1.5
	if evNow() == "xmas" then
		m *= Cfg.XMAS_COIN
	end
	-- サイド棚
	if p.shelf then
		m *= 1 + Cfg.shelfPct(p.shelf) / 100
	end
	return m
end
local function laneEff(p: Prof): number
	return p.lane + (if has(uidOf(p), "plates") then Cfg.PLATES_PASS else 0)
end
local function wasEff(p: Prof): number
	return p.was + (if has(uidOf(p), "vip") then Cfg.VIP_WAS else 0)
end
local function laneList(p: Prof): { string }
	return Cfg.laneList(p.inv, laneEff(p))
end
-- 下駄：自分で置いた寿司だけが かせぐ（皿の数＝下駄の数）
local function slots(p: Prof): number
	return Cfg.LANE_START + laneEff(p)
end
local function fixGeta(p: Prof)
	local n = slots(p)
	local g: { string } = {}
	local used: { [string]: number } = {}
	for i = 1, n do
		local k = p.geta[i]
		if type(k) == "string" and k ~= "" and Cfg.isSushi(k) and (used[k] or 0) < (p.inv[k] or 0) then
			used[k] = (used[k] or 0) + 1
			g[i] = k
		else
			g[i] = ""
		end
	end
	p.geta = g
end
-- サイド棚：持っている数より 多くは 置けない
local function fixShelf(p: Prof)
	local s: { string } = {}
	local used: { [string]: number } = {}
	for i = 1, Cfg.shelfN(p.shl) do
		local k = p.shelf[i]
		if type(k) == "string" and k ~= "" and Cfg.isSide(k) and (used[k] or 0) < (p.inv[k] or 0) then
			used[k] = (used[k] or 0) + 1
			s[i] = k
		else
			s[i] = ""
		end
	end
	p.shelf = s
end
-- 空いた棚に サイドを 1 つ置く（置けたら true）
local function placeShelf(p: Prof, k: string): boolean
	fixShelf(p)
	local used = 0
	for _, x in p.shelf do
		if x == k then
			used += 1
		end
	end
	if used >= (p.inv[k] or 0) then
		return false
	end
	for i = 1, Cfg.shelfN(p.shl) do
		if p.shelf[i] == "" then
			p.shelf[i] = k
			return true
		end
	end
	return false
end
-- いちばん強い順に ならべなおす
local function autoGeta(p: Prof)
	local l = laneList(p)
	local g: { string } = {}
	for i = 1, slots(p) do
		g[i] = l[i] or ""
	end
	p.geta = g
end
local function income(p: Prof): number
	local n = 0
	for _, k in p.geta do
		if k ~= "" then
			n += Cfg.incOf(k)
		end
	end
	return math.floor(n * mul(p))
end
local function today(): number
	return math.floor(os.time() / 86400)
end
local function addNeta(p: Prof, k: string, n: number)
	p.inv[k] = (p.inv[k] or 0) + n
	-- 空いている下駄があれば、すぐ置く
	local placed = 0
	for _, x in p.geta do
		if x == k then
			placed += 1
		end
	end
	for i, x in p.geta do
		if placed >= p.inv[k] then
			break
		end
		if x == "" then
			p.geta[i] = k
			placed += 1
		end
	end
end

-- 手に持っている寿司（もらった寿司は 手に持って 自分の店の下駄へ運ぶ。持ち物には もう入っている）
local hold: { [number]: string } = {}
local warpT: { [number]: number } = {} -- ワープの 連打よけ
local function setHold(plr: Player, k: string)
	hold[plr.UserId] = if k ~= "" then k else nil
	plr:SetAttribute("Hold", k)
end
-- 空いている下駄に 1 つ置く（置けたら true）
local function placeEmpty(p: Prof, k: string): boolean
	local placed = 0
	for _, x in p.geta do
		if x == k then
			placed += 1
		end
	end
	if placed >= (p.inv[k] or 0) then
		return true
	end
	for i, x in p.geta do
		if x == "" then
			p.geta[i] = k
			return true
		end
	end
	return false
end
-- 自分の陣地の中にいる？
local function inPlot(plr: Player): boolean
	local i = plr:GetAttribute("Plot")
	local c = type(i) == "number" and Cfg.PLOTS[i] or nil
	local ch = plr.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not c or not hrp then
		return false
	end
	local h = Cfg.PLOT_SIZE / 2 + 8
	return math.abs(hrp.Position.X - c.X) <= h and math.abs(hrp.Position.Z - c.Z) <= h
end

-- お客さんのお礼：そのエリアのネタ（前ほど出やすい）
local function dropNeta(custI: number): string
	local _, ai = Cfg.areaAt(Cfg.CUST_X[custI])
	local pool = Cfg.POOL[ai] or Cfg.POOL[1]
	local tot = 0
	for i = 1, #pool do
		tot += Cfg.POOL_W[i] or 1
	end
	local r = math.random() * tot
	for i, id in pool do
		r -= Cfg.POOL_W[i] or 1
		if r <= 0 then
			return id
		end
	end
	return pool[1]
end

local function save(uid: number)
	local p = profs[uid]
	if not p or not loaded[uid] or not store then
		return
	end
	local st = store :: DataStore
	pcall(function()
		st:SetAsync("u_" .. uid, p)
	end)
end

local function stats(plr: Player)
	local p = profs[plr.UserId]
	local ls = plr:FindFirstChild("leaderstats")
	if not p or not ls then
		return
	end
	local b = ls:FindFirstChild("最長") :: IntValue?
	local c = ls:FindFirstChild("コイン") :: StringValue?
	if b then
		b.Value = math.floor(p.best)
	end
	if c then
		c.Value = Cfg.fmt(p.coins)
	end
end

local function send(plr: Player)
	local p = profs[plr.UserId]
	if p then
		-- 前の版（回転レーン）からは、強い順に置いた状態で始める
		if p.gm == 0 then
			p.gm = 1
			autoGeta(p)
		end
		fixGeta(p)
		plr:SetAttribute("Geta", table.concat(p.geta, ","))
		fixShelf(p)
		-- 手に持っている寿司が もう ぜんぶ 下駄や棚に 置かれていたら、手から消す
		-- （自動で並べる・もらった寿司を自動で置く・合体・売る・トレードの あと）
		do
			local hk = hold[plr.UserId]
			if hk then
				local placed = 0
				for _, x in p.geta do
					if x == hk then
						placed += 1
					end
				end
				for _, x in p.shelf do
					if x == hk then
						placed += 1
					end
				end
				if (p.inv[hk] or 0) - placed < 1 then
					setHold(plr, "")
				end
			end
		end
		plr:SetAttribute("Shelf", table.concat(p.shelf, ","))
		plr:SetAttribute("ShelfN", Cfg.shelfN(p.shl))
		plr:SetAttribute("Sucks", p.sk)
		plr:SetAttribute("AutoP", has(plr.UserId, "auto"))
		plr:SetAttribute("Dev", plr.UserId == game.CreatorId and game.CreatorType == Enum.CreatorType.User)
		if plr:GetAttribute("Rare") == nil then
			plr:SetAttribute("Rare", Cfg.rollRare(if evNow() == "moon" then 3 else 1))
		end
		plr:SetAttribute("AutoOn", p.ao ~= 0)
		local fx = { x2 = has(plr.UserId, "x2"), vip = has(plr.UserId, "vip"), plates = has(plr.UserId, "plates"), auto = has(plr.UserId, "auto"), le = laneEff(p), we = wasEff(p) }
		ev:FireClient(plr, { t = "data", p = p, inc = income(p), mul = mul(p), td = today(), fx = fx, gold = goldI })
		stats(plr)
	end
end

-- 歩く速さ（ふつうの 16 は 広い町だと おそい）
local WALK = 30
local function fastWalk(ch: Model)
	local h = ch:WaitForChild("Humanoid", 10) :: Humanoid?
	if h then
		h.WalkSpeed = WALK
	end
end
Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(fastWalk)
	if plr.Character then
		task.spawn(fastWalk, plr.Character)
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local b = Instance.new("IntValue")
	b.Name = "最長"
	b.Parent = ls
	local c = Instance.new("StringValue")
	c.Name = "コイン"
	c.Parent = ls
	ls.Parent = plr
	local d: any = nil
	local ok = store == nil
	if store then
		local st = store :: DataStore
		for i = 1, 3 do
			local s, res = pcall(function()
				return st:GetAsync("u_" .. plr.UserId)
			end)
			if s then
				d, ok = res, true
				break
			end
			task.wait(i)
		end
	end
	if plr.Parent == nil then
		return
	end
	profs[plr.UserId] = fix(d)
	loaded[plr.UserId] = ok and store ~= nil
	checkPasses(plr)
	vipTag(plr)
	send(plr)
	ev:FireClient(plr, { t = "top", l = World.topList() })
end)

Players.PlayerRemoving:Connect(function(plr)
	save(plr.UserId)
	profs[plr.UserId] = nil
	loaded[plr.UserId] = nil
	lastThrow[plr.UserId] = nil
	tapLog[plr.UserId] = nil
	owns[plr.UserId] = nil
	hold[plr.UserId] = nil
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, plr in Players:GetPlayers() do
			save(plr.UserId)
		end
	end
end)

game:BindToClose(function()
	for _, plr in Players:GetPlayers() do
		save(plr.UserId)
	end
end)

-- 全体ランキング（最長きょり）
task.spawn(function()
	while true do
		if bestStore then
			World.refreshTop(bestStore :: OrderedDataStore)
			ev:FireAllClients({ t = "top", l = World.topList() })
		end
		task.wait(60)
	end
end)

-- VIP の名札
function vipTag(plr: Player)
	local function put(ch: Model)
		if not has(plr.UserId, "vip") then
			return
		end
		local head = ch:WaitForChild("Head", 10) :: BasePart?
		if not head or head:FindFirstChild("VIPTag") then
			return
		end
		local bb = Instance.new("BillboardGui")
		bb.Name = "VIPTag"
		bb.Size = UDim2.fromOffset(80, 30)
		bb.StudsOffset = Vector3.new(0, 3, 0)
		bb.MaxDistance = 80
		bb.Parent = head
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextSize = 22
		l.TextColor3 = Color3.fromRGB(255, 210, 40)
		l.TextStrokeTransparency = 0
		l.Text = "VIP"
		l.Parent = bb
	end
	if plr.Character then
		task.spawn(put, plr.Character)
	end
	if not vipConn[plr.UserId] then
		vipConn[plr.UserId] = true
		plr.CharacterAdded:Connect(put)
	end
end

MPS.PromptGamePassPurchaseFinished:Connect(function(plr: Player, id: number, bought: boolean)
	if not bought then
		return
	end
	for _, ps in Cfg.PASS do
		if ps.id == id then
			local o = owns[plr.UserId] or {}
			owns[plr.UserId] = o
			o[ps.k] = true
			local pp = profs[plr.UserId]
			if pp then
				pp.codes["#" .. ps.k] = true
			end
		end
	end
	vipTag(plr)
	ev:FireClient(plr, { t = "thanks" })
	send(plr)
end)

-- 1 回きりの買いもの（同じレシートは 2 回あげない）
MPS.ProcessReceipt = function(info: any)
	local plr = Players:GetPlayerByUserId(info.PlayerId)
	local p = plr and profs[info.PlayerId]
	if not plr or not p or not loaded[info.PlayerId] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local rid = tostring(info.PurchaseId)
	if table.find(p.rcpt, rid) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local kind = ""
	for _, pd in Cfg.PROD do
		if pd.id == info.ProductId then
			kind = pd.k
		end
	end
	if kind == "coins" then
		p.coins += math.max(5000, income(p) * 600)
	elseif kind == "glow" then
		local pool = Cfg.POOL[p.gate] or Cfg.POOL[1]
		addNeta(p, Cfg.keyOf(pool[#pool], 2), 1)
	elseif kind == "boost" then
		p.boost = math.max(p.boost, os.time()) + Cfg.BOOST_SEC
	else
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(p.rcpt, rid)
	while #p.rcpt > 50 do
		table.remove(p.rcpt, 1)
	end
	local st = store
	if st then
		local ok = pcall(function()
			st:SetAsync("u_" .. info.PlayerId, p)
		end)
		if not ok then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end
	ev:FireClient(plr :: Player, { t = "thanks" })
	send(plr :: Player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- 金のお客さん：だれもつかまえていなければ、ときどき別の人に
task.spawn(function()
	while true do
		task.wait(5)
		if goldI == 0 and os.clock() >= goldNext then
			-- 手前の 3 エリア（〜山の手前）から選ぶ
			local cand = {}
			for i, x in Cfg.CUST_X do
				if x < Cfg.AREAS[4].x then
					table.insert(cand, i)
				end
			end
			goldI = cand[math.random(1, #cand)]
			goldNext = os.clock() + Cfg.GOLD_EVERY
			ev:FireAllClients({ t = "gold", i = goldI })
		elseif goldI ~= 0 and os.clock() >= goldNext then
			goldI = 0
		end
	end
end)

-- おまつりタイムの始まりと終わりに、みんなのかせぎを送りなおす
task.spawn(function()
	local was = evNow()
	while true do
		task.wait(2)
		local now = evNow()
		if now ~= was then
			was = now
			for _, plr in Players:GetPlayers() do
				send(plr)
			end
		end
	end
end)

-- ===== トレード（同じサーバーの人と 寿司を 交換）=====
type Trade = { a: Player, b: Player, off: { [Player]: { [string]: number } }, ok: { [Player]: boolean }, ver: number }
local TR = {
	by = {} :: { [number]: Trade },
	req = {} :: { [number]: { from: number, t: number } }, -- 申しこまれた人 → 申しこんだ人
	last = {} :: { [number]: number },
}
-- 出せる数：持っている数 − 下駄に置いた数 − 手に持っている 1 つ
function TR.avail(plr: Player, k: string): number
	local p = profs[plr.UserId]
	if not p then
		return 0
	end
	fixGeta(p)
	local n = p.inv[k] or 0
	for _, x in p.geta do
		if x == k then
			n -= 1
		end
	end
	if hold[plr.UserId] == k then
		n -= 1
	end
	for _, x in p.shelf do
		if x == k then
			n -= 1
		end
	end
	return math.max(0, n)
end
function TR.other(t: Trade, plr: Player): Player
	return if t.a == plr then t.b else t.a
end
function TR.upd(t: Trade, cd: number?)
	for _, pl in { t.a, t.b } do
		local o = TR.other(t, pl)
		ev:FireClient(pl, { t = "trUpd", me = t.off[pl], them = t.off[o], okMe = t.ok[pl] == true, okThem = t.ok[o] == true, cd = cd })
	end
end
function TR.close(t: Trade, why: string)
	for _, pl in { t.a, t.b } do
		if TR.by[pl.UserId] == t then
			TR.by[pl.UserId] = nil
		end
		ev:FireClient(pl, { t = "trClose", why = why })
	end
end
function TR.run(t: Trade)
	-- もう一度 数を たしかめてから いっぺんに 交換
	for _, pl in { t.a, t.b } do
		if not pl.Parent or not profs[pl.UserId] then
			TR.close(t, "相手が いなくなりました")
			return
		end
		for k, n in t.off[pl] do
			if TR.avail(pl, k) < n then
				t.ok[t.a], t.ok[t.b] = false, false
				TR.upd(t)
				return
			end
		end
	end
	local pa, pb = profs[t.a.UserId], profs[t.b.UserId]
	for _, pr in { { t.a, pa, pb }, { t.b, pb, pa } } do
		local giver, from, to = pr[1] :: Player, pr[2] :: Prof, pr[3] :: Prof
		for k, n in t.off[giver] do
			from.inv[k] = (from.inv[k] or 0) - n
			if from.inv[k] <= 0 then
				from.inv[k] = nil
			end
			to.inv[k] = (to.inv[k] or 0) + n
		end
	end
	for _, pl in { t.a, t.b } do
		TR.by[pl.UserId] = nil
		local o = TR.other(t, pl)
		ev:FireClient(pl, { t = "trDone", got = t.off[o], n = o.DisplayName })
		send(pl)
	end
end
Players.PlayerRemoving:Connect(function(plr)
	local t = TR.by[plr.UserId]
	if t then
		TR.close(t, "相手が いなくなりました")
	end
	TR.req[plr.UserId] = nil
	TR.last[plr.UserId] = nil
end)

ev.OnServerEvent:Connect(function(plr: Player, m: any)
	local uid = plr.UserId
	local p = profs[uid]
	if type(m) ~= "table" or not p then
		return
	end
	if m.t == "throw" then
		local g = if type(m.g) == "number" and m.g == m.g then math.clamp(m.g, 0, 1) else 0.5
		local taps: { number } = {}
		if type(m.taps) == "table" then
			for i, f in m.taps do
				if i > 20 then
					break
				end
				if type(f) == "number" and f == f then
					table.insert(taps, math.floor(f))
				end
			end
		end
		local gx: number? = nil -- ゲートはなし
		local we = wasEff(p)
		local ym = Cfg.yakumi(p.yk).mul
		local r = Flight.sim(p.arm, we, g, taps, gx, ym, if evNow() == "kaze" then Cfg.WIND else 1)
		-- 連打よけ：飛んでいた時間くらいは間があいているはず
		local t = os.clock()
		if lastThrow[uid] and t - lastThrow[uid] < math.max(1.2, r.frames * Flight.DT * 0.7) then
			return
		end
		lastThrow[uid] = t
		local dc, pay = Flight.coins(r)
		-- レア投げ演出（投げる前から きまっていた分）
		local rk = tostring(plr:GetAttribute("Rare") or "")
		local rr = Cfg.rare(rk)
		local rm = if rr then rr.mul else 1
		if plr:GetAttribute("RareTest") then
			-- 作者のテスト：レアを 順番に
			local ni = 1
			for i, x in Cfg.RARE do
				if x.k == rk then
					ni = i % #Cfg.RARE + 1
				end
			end
			plr:SetAttribute("Rare", Cfg.RARE[ni].k)
		else
			plr:SetAttribute("Rare", Cfg.rollRare(if evNow() == "moon" then 3 else 1))
		end
		dc = math.floor(dc * mul(p) * rm)
		pay = math.floor(pay * mul(p) * rm)
		-- 金のお客さん
		local gold = false
		if r.cust and r.cust == goldI and r.near then
			gold = true
			pay *= Cfg.GOLD_PAY
			local _, ai = Cfg.areaAt(Cfg.CUST_X[r.cust])
			local pool = Cfg.POOL[ai] or Cfg.POOL[1]
			local gk = Cfg.keyOf(pool[math.random(1, #pool)], 1)
			-- かばんに入る（下駄へは 自分で 運ぶ）
			p.inv[gk] = (p.inv[gk] or 0) + 1
			goldI = 0
			goldNext = os.clock() + 30
			ev:FireAllClients({ t = "gold", i = 0, by = plr.DisplayName })
			task.defer(function()
				ev:FireClient(plr, { t = "goldGot", k = gk })
			end)
		end
		p.coins += dc + pay
		-- お礼のネタ（ぴったりなら 2 つ）
		local got: { string } = {}
		local fresh = false -- はじめての キャラ（演出を とばせない）
		if r.cust then
			-- お礼は 1 つ（ぴったりはレアが出やすい）
			for _ = 1, 1 do
				local id = dropNeta(r.cust)
				-- たまに光るネタ
				-- レアと大きさ（ぴったり・おまつりでレアが出やすい／遠いほど大きい）
				local _, cai = Cfg.areaAt(Cfg.CUST_X[r.cust])
				-- クリスマスタイムは クリスマス寿司が 出る（エリアが 遠いほど いいもの）
				if evNow() == "xmas" and math.random() < Cfg.XMAS_DROP then
					id = Cfg.xmasNeta(cai)
				end
				local tier = Cfg.rollTier((if r.catchPerfect then 2 else 1) * (if evNow() == "tairyo" then 3 else 1))
				local k = Cfg.keyOf(id, tier, Cfg.rollSize(cai + (if evNow() == "tairyo" then 6 else 0)), math.random() < Cfg.MUT_RATE)
				if #Cfg.keysOf(p.inv, id) == 0 then
					fresh = true
				end
				p.inv[k] = (p.inv[k] or 0) + 1
				table.insert(got, k)
			end
			-- ときどき サイドメニューも（おまつりは 2 倍）
			if math.random() < Cfg.SIDE_DROP * (if evNow() == "moon" or evNow() == "xmas" then 2 else 1) then
				local _, cai = Cfg.areaAt(Cfg.CUST_X[r.cust])
				local sp = Cfg.sidePool(cai)
				local sid = sp[math.random(1, #sp)]
				if evNow() == "xmas" and math.random() < Cfg.XMAS_CAKE then
					sid = "xcake"
				end
				local sk = Cfg.keyOf(sid, Cfg.rollTier(if r.catchPerfect then 2 else 1), Cfg.rollSize(cai))
				p.inv[sk] = (p.inv[sk] or 0) + 1
				table.insert(got, sk)
			end
		end
		if got[1] then
			-- 前に持っていた寿司は 空いた下駄へ（なければ ネタ帳に入ったまま）
			fixGeta(p)
			local prev = hold[uid]
			if prev and Cfg.isSide(prev) then
				placeShelf(p, prev)
			elseif prev then
				placeEmpty(p, prev)
			end
			setHold(plr, got[1])
		end
		p.n += 1
		local nb = r.dist > p.best
		if nb then
			p.best = r.dist
			if bestStore then
				local bs = bestStore :: OrderedDataStore
				local v = math.floor(p.best)
				task.spawn(function()
					pcall(function()
						bs:SetAsync(tostring(uid), v)
					end)
				end)
			end
		end
		World.serverBest(plr, p.best)
		-- 行けたステージ（のれん分けまでのあいだで いちばん遠く）
		do
			local _, ai = Cfg.areaAt(Cfg.LAUNCH.X + r.dist)
			if ai > p.gate then
				p.gate = ai
			end
		end
		ev:FireClient(plr, { t = "res", picks = r.picks, dist = r.dist, cust = r.cust, cp = r.catchPerfect, perfect = r.perfect, dc = dc, pay = pay, nb = nb, got = got, gate = r.gateHit, gold = gold, rare = rk, fresh = fresh })
		send(plr)
		-- ほかの人にも見せる（同じ手順で飛ばす）
		for _, o in Players:GetPlayers() do
			if o ~= plr then
				ev:FireClient(o, { t = "other", u = uid, arm = p.arm, was = we, g = g, taps = taps, cust = r.cust, gx = gx, ym = ym })
			end
		end
	elseif m.t == "buy" then
		if m.k == "arm" and p.arm < Cfg.ARM_MAX then
			local cost = Cfg.armCost(p.arm)
			if p.coins >= cost then
				p.coins -= cost
				p.arm += 1
			end
		elseif m.k == "lane" and p.lane < Cfg.LANE_MAX then
			local cost = Cfg.laneCost(p.lane)
			if p.coins >= cost then
				p.coins -= cost
				p.lane += 1
			end
		elseif m.k == "yk" and p.yk < #Cfg.YAKUMI then
			-- 薬味屋：つぎの薬味を買う（買ったらそれを使う）
			local cost = Cfg.YAKUMI[p.yk + 1].cost
			if p.coins >= cost then
				p.coins -= cost
				p.yk += 1
				ev:FireClient(plr, { t = "ykGot", lv = p.yk })
			end
		elseif m.k == "shelf" and p.shl < Cfg.SHELF_MAX - Cfg.SHELF_START then
			-- サイド棚を 1 つ ふやす
			local cost = Cfg.shelfCost(p.shl)
			if p.coins >= cost then
				p.coins -= cost
				p.shl += 1
			end
		elseif m.k == "was" and p.was < Cfg.WAS_MAX then
			local cost = Cfg.wasCost(p.was)
			if p.coins >= cost then
				p.coins -= cost
				p.was += 1
			end
		end
		send(plr)
	elseif m.t == "tap" then
		-- レーンの寿司をつつく（1 秒に 8 回まで）
		local t = os.clock()
		local tl = tapLog[uid] or {}
		while tl[1] and t - tl[1] > 1 do
			table.remove(tl, 1)
		end
		if #tl >= 8 then
			return
		end
		table.insert(tl, t)
		tapLog[uid] = tl
		local id = if type(m.id) == "string" then m.id else ""
		-- v80 から つついても コインは出ない（下駄に 近づいて 吸い取る）
		local _ = id
	elseif m.t == "geta" then
		-- 下駄に置く／はずす
		local i = if type(m.i) == "number" and m.i == m.i then math.floor(m.i) else 0
		local k = if type(m.k) == "string" then m.k else nil
		fixGeta(p)
		if k and i >= 1 and i <= #p.geta then
			if k == "" then
				p.geta[i] = ""
			elseif Cfg.isSushi(k) then
				local used = 0
				for j, x in p.geta do
					if x == k and j ~= i then
						used += 1
					end
				end
				if used < (p.inv[k] or 0) then
					p.geta[i] = k
				end
			end
		end
		send(plr)
	elseif m.t == "put" then
		-- 手に持った寿司を 下駄に置く（寿司があれば 入れかえて そっちを持つ）
		local i = if type(m.i) == "number" and m.i == m.i then math.floor(m.i) else 0
		local k = hold[uid] or ""
		fixGeta(p)
		if Cfg.isSide(k) then
			k = "" -- サイドは 下駄には置けない
		end
		if k ~= "" and i >= 1 and i <= #p.geta and inPlot(plr) then
			local used = 0
			for j, x in p.geta do
				if x == k and j ~= i then
					used += 1
				end
			end
			if used < (p.inv[k] or 0) then
				local old = p.geta[i]
				p.geta[i] = k
				setHold(plr, old)
				ev:FireClient(plr, { t = "put", i = i, k = k, old = old })
			else
				-- もう ぜんぶ置いてある
				setHold(plr, "")
			end
		end
		send(plr)
	elseif m.t == "shelf" then
		-- サイド棚に 置く／はずす
		local i = if type(m.i) == "number" and m.i == m.i then math.floor(m.i) else 0
		local k = if type(m.k) == "string" then m.k else nil
		fixShelf(p)
		if k and i >= 1 and i <= Cfg.shelfN(p.shl) then
			if k == "" then
				p.shelf[i] = ""
			elseif Cfg.isSide(k) then
				local used = 0
				for j, x in p.shelf do
					if x == k and j ~= i then
						used += 1
					end
				end
				if used < (p.inv[k] or 0) then
					p.shelf[i] = k
				end
			end
		end
		-- 手に持っていたサイドを 棚に出しきったら 手は からに
		local hk = hold[uid]
		if hk and Cfg.isSide(hk) then
			local n = 0
			for _, x in p.shelf do
				if x == hk then
					n += 1
				end
			end
			if n >= (p.inv[hk] or 0) then
				setHold(plr, "")
			end
		end
		send(plr)
	elseif m.t == "lock" then
		-- 登録：売らない 寿司に する / はずす
		local k = if type(m.k) == "string" then m.k else ""
		if Cfg.parseKey(k) then
			if p.lk[k] then
				p.lk[k] = nil
			else
				local n = 0
				for _ in p.lk do
					n += 1
				end
				if n < 300 then
					p.lk[k] = true
				end
			end
			send(plr)
		end
	elseif m.t == "sell" or m.t == "sellExtra" or m.t == "sellMany" then
		-- 寿司・サイドを 売って コインに（下駄・棚・手の分は 売らない。トレード中は だめ）
		if TR.by[uid] then
			return
		end
		local list: { [string]: number } = {}
		if m.t == "sellMany" then
			-- えらんだ しゅるいを まとめて（登録した 寿司は 売らない）
			if type(m.ks) == "table" then
				local c = 0
				for _, k in m.ks do
					c += 1
					if c > 400 then
						break
					end
					if type(k) == "string" and Cfg.parseKey(k) and not p.lk[k] then
						list[k] = 9999
					end
				end
			end
		elseif m.t == "sell" then
			local k = if type(m.k) == "string" then m.k else ""
			local n = if type(m.n) == "number" and m.n == m.n then math.floor(m.n) else 1
			if Cfg.parseKey(k) then
				list[k] = math.clamp(n, 1, 9999)
			end
		else
			-- いらない分：1 種類ごとに 3 つ（合体用）を のこして あとを 売る
			for k in p.inv do
				if Cfg.parseKey(k) and not p.lk[k] then
					list[k] = math.max(0, TR.avail(plr, k) - 3)
				end
			end
		end
		local got, cnt = 0, 0
		for k, n in list do
			local a = math.min(n, TR.avail(plr, k))
			if a > 0 then
				p.inv[k] -= a
				if p.inv[k] <= 0 then
					p.inv[k] = nil
				end
				got += Cfg.sellPrice(k) * a
				cnt += a
			end
		end
		if cnt > 0 then
			p.coins += got
			ev:FireClient(plr, { t = "sold", c = got, n = cnt })
		end
		send(plr)
	elseif m.t == "shelfAuto" then
		-- いちばん +% が 高くなるように 棚を ならべなおす（定食ボーナスも 考える）
		local N = Cfg.shelfN(p.shl)
		local hk = hold[uid]
		local items: { string } = {}
		for k, c in p.inv do
			if Cfg.isSide(k) then
				for _ = 1, c - (if hk == k then 1 else 0) do
					table.insert(items, k)
				end
			end
		end
		table.sort(items, function(a, b)
			local x, y = Cfg.sidePct(a), Cfg.sidePct(b)
			if x ~= y then
				return x > y
			end
			return a < b
		end)
		-- 品ごとの いちばん いいもの
		local bestOf: { string } = {}
		local seenId: { [string]: boolean } = {}
		for _, k in items do
			local id = Cfg.parseKey(k) :: string
			if not seenId[id] then
				seenId[id] = true
				table.insert(bestOf, k)
			end
		end
		-- ちがう品を d 種 えらんで、のこりは 強い順に つめる。いちばん いい d を さがす
		local best: { string } = {}
		local bestV = -1
		for d = 0, math.min(N, #bestOf) do
			local pick: { string } = {}
			local used: { [number]: boolean } = {}
			for i = 1, d do
				table.insert(pick, bestOf[i])
			end
			local cnt: { [string]: number } = {}
			for _, k in pick do
				cnt[k] = (cnt[k] or 0) + 1
			end
			for i, k in items do
				if #pick >= N then
					break
				end
				if (cnt[k] or 0) > 0 then
					cnt[k] -= 1
				else
					table.insert(pick, k)
				end
				used[i] = true
			end
			local v = Cfg.shelfPct(pick)
			if v > bestV then
				bestV, best = v, pick
			end
		end
		local s: { string } = {}
		for i = 1, N do
			s[i] = best[i] or ""
		end
		p.shelf = s
		fixShelf(p)
		send(plr)
	elseif m.t == "shelfPut" then
		-- 手に持ったサイドを 空いた棚へ
		local hk = hold[uid]
		if hk and Cfg.isSide(hk) and placeShelf(p, hk) then
			setHold(plr, "")
			ev:FireClient(plr, { t = "shelfPut", k = hk })
		end
		send(plr)
	elseif m.t == "trReq" then
		-- 申しこむ
		local to = if type(m.u) == "number" then Players:GetPlayerByUserId(m.u) else nil
		local now = os.clock()
		if to and to ~= plr and profs[to.UserId] and not TR.by[uid] and not TR.by[to.UserId] and now - (TR.last[uid] or 0) > 3 then
			TR.last[uid] = now
			TR.req[to.UserId] = { from = uid, t = now }
			ev:FireClient(to, { t = "trAsk", u = uid, n = plr.DisplayName })
			ev:FireClient(plr, { t = "trSent", n = to.DisplayName })
		end
	elseif m.t == "trAns" then
		-- 申しこみに こたえる
		local rq = TR.req[uid]
		TR.req[uid] = nil
		local from = rq and Players:GetPlayerByUserId(rq.from)
		if rq and from and type(m.u) == "number" and m.u == rq.from and os.clock() - rq.t < 30 then
			if m.ok == true and not TR.by[uid] and not TR.by[from.UserId] and profs[from.UserId] then
				local t: Trade = { a = from, b = plr, off = { [from] = {}, [plr] = {} }, ok = {}, ver = 0 }
				TR.by[uid] = t
				TR.by[from.UserId] = t
				ev:FireClient(from, { t = "trOpen", u = uid, n = plr.DisplayName })
				ev:FireClient(plr, { t = "trOpen", u = from.UserId, n = from.DisplayName })
				TR.upd(t)
			else
				ev:FireClient(from, { t = "trClose", why = plr.DisplayName .. " さんに ことわられました" })
			end
		end
	elseif m.t == "trSet" then
		-- 出す寿司の数を かえる
		local t = TR.by[uid]
		local k = if type(m.k) == "string" then m.k else ""
		local n = if type(m.n) == "number" and m.n == m.n then math.floor(m.n) else 0
		if t and k ~= "" and Cfg.parseKey(k) then
			local off = t.off[plr]
			local kinds = 0
			for _ in off do
				kinds += 1
			end
			n = math.clamp(n, 0, TR.avail(plr, k))
			if n > 0 and not off[k] and kinds >= 8 then
				return
			end
			off[k] = if n > 0 then n else nil
			t.ok[t.a], t.ok[t.b] = false, false
			t.ver += 1
			TR.upd(t)
		end
	elseif m.t == "trOk" then
		local t = TR.by[uid]
		if t then
			t.ok[plr] = m.ok == true
			if t.ok[t.a] and t.ok[t.b] then
				-- ふたりとも OK：3 びょう 待ってから 交換（そのあいだに かわったら やりなおし）
				t.ver += 1
				local v = t.ver
				TR.upd(t, 3)
				task.delay(3, function()
					if TR.by[t.a.UserId] == t and t.ver == v and t.ok[t.a] and t.ok[t.b] then
						TR.run(t)
					end
				end)
			else
				t.ver += 1
				TR.upd(t)
			end
		end
	elseif m.t == "trEnd" then
		local t = TR.by[uid]
		if t then
			TR.close(t, plr.DisplayName .. " さんが やめました")
		end
	elseif m.t == "rareT" then
		-- 作者だけ：レア演出テストの オン／オフ
		if plr:GetAttribute("Dev") then
			local on = not plr:GetAttribute("RareTest")
			plr:SetAttribute("RareTest", on)
			plr:SetAttribute("Rare", if on then Cfg.RARE[1].k else Cfg.rollRare(1))
		end
	elseif m.t == "autoT" then
		-- 自動回収の オン／オフ（パスを持っている人だけ）
		if has(plr.UserId, "auto") then
			p.ao = if p.ao ~= 0 then 0 else 1
			plr:SetAttribute("AutoOn", p.ao ~= 0)
		end
	elseif m.t == "warp" then
		-- 画面の上の ボタン：自分の店／屋台 へ（1 秒に 1 回まで）
		local now = os.clock()
		if (warpT[uid] or 0) + 1 <= now then
			warpT[uid] = now
			if m.to == "home" then
				World.toPlot(plr)
			elseif m.to == "stall" then
				World.toStall(plr)
			end
		end
	elseif m.t == "stow" then
		-- 持っている寿司を ネタ帳にしまう
		setHold(plr, "")
	elseif m.t == "hold" then
		-- かばん（下駄に置いていない寿司）から 1 つ手に持つ
		local k = if type(m.k) == "string" then m.k else ""
		if k ~= "" and (Cfg.isSushi(k) or Cfg.isSide(k)) then
			fixGeta(p)
			fixShelf(p)
			local placed = 0
			for _, x in p.geta do
				if x == k then
					placed += 1
				end
			end
			for _, x in p.shelf do
				if x == k then
					placed += 1
				end
			end
			if (p.inv[k] or 0) - placed >= 1 then
				setHold(plr, k)
			end
		end
	elseif m.t == "getaAuto" then
		autoGeta(p)
		send(plr)
	elseif m.t == "merge" then
		-- 3 つ合体で 1 つ上のランク
		local k = if type(m.k) == "string" then m.k else ""
		local id, tier, size, mut = Cfg.parseKey(k)
		if id and tier < Cfg.TIER_MAX and (p.inv[k] or 0) >= 3 then
			p.inv[k] -= 3
			if p.inv[k] <= 0 then
				p.inv[k] = nil
			end
			local nk = Cfg.keyOf(id, tier + 1, size, mut)
			addNeta(p, nk, 1)
			ev:FireClient(plr, { t = "merged", k = nk })
		end
		send(plr)
	elseif m.t == "noren" then
		-- のれん分け
		if p.gate >= Cfg.NOREN_GATE then
			p.noren += 1
			p.coins, p.arm, p.was, p.gate, p.lane, p.yk = 0, 0, 0, 1, 0, 1
			ev:FireClient(plr, { t = "noren", lv = p.noren })
		end
		send(plr)
	elseif m.t == "daily" then
		local td = today()
		if p.dday ~= td then
			p.streak = if p.dday == td - 1 then (p.streak % 7) + 1 else 1
			p.dday = td
			local c = Cfg.dailyCoins(p.streak, income(p))
			p.coins += c
			local nk: string? = nil
			if p.streak == 7 then
				local pool = Cfg.POOL[p.gate] or Cfg.POOL[1]
				nk = Cfg.keyOf(pool[math.random(1, #pool)], 2)
				addNeta(p, nk :: string, 1)
			end
			ev:FireClient(plr, { t = "dailyOk", day = p.streak, c = c, k = nk })
		end
		send(plr)
	elseif m.t == "buyPass" then
		local id = passIdOf(if type(m.k) == "string" then m.k else "")
		if id > 0 then
			MPS:PromptGamePassPurchase(plr, id)
		end
	elseif m.t == "buyProd" then
		for _, pd in Cfg.PROD do
			if pd.k == m.k and pd.id > 0 then
				MPS:PromptProductPurchase(plr, pd.id)
			end
		end
	elseif m.t == "code" then
		local code = if type(m.c) == "string" then string.upper((string.gsub(m.c, "%s", ""))) else ""
		local cd = Cfg.CODES[code]
		if not cd then
			ev:FireClient(plr, { t = "codeRes", ok = false, msg = "そのコードはないよ" })
		elseif p.codes[code] then
			ev:FireClient(plr, { t = "codeRes", ok = false, msg = "もう使ったよ" })
		else
			p.codes[code] = true
			if cd.coins then
				p.coins += cd.coins
			end
			if cd.neta then
				addNeta(p, cd.neta, 1)
			end
			if cd.pass then
				local o = owns[plr.UserId] or {}
				owns[plr.UserId] = o
				o[cd.pass] = true
				vipTag(plr)
			end
			local pn = "パス"
			for _, ps in Cfg.PASS do
				if ps.k == cd.pass then
					pn = ps.n
				end
			end
			local msg = if cd.pass then "「" .. pn .. "」が 使えるように なった！" elseif cd.neta then Cfg.netaName(cd.neta) .. " をもらった！" else (cd.coins or 0) .. " コインもらった！"
			ev:FireClient(plr, { t = "codeRes", ok = true, msg = msg })
			send(plr)
		end
	end
end)

-- 下駄の かせぎ（1 秒ごと）：下駄に たまっていき、さわると 吸い取れる。「自動回収」パスなら 勝手にコインへ
local bank: { [number]: { number } } = {}
local bankN: { [number]: number } = {}
Players.PlayerRemoving:Connect(function(plr)
	bank[plr.UserId] = nil
	bankN[plr.UserId] = nil
end)
local function bankAttr(plr: Player)
	local b = bank[plr.UserId] or {}
	local t = {}
	for i = 1, #b do
		t[i] = tostring(math.floor(b[i] or 0))
	end
	plr:SetAttribute("Bank", table.concat(t, ","))
end
task.spawn(function()
	while true do
		task.wait(1)
		for _, plr in Players:GetPlayers() do
			local uid = plr.UserId
			local p = profs[uid]
			if p then
				local m = mul(p)
				local b = bank[uid]
				if not b then
					-- 入ったとき：前の分と、ぬけていたあいだの分（3 時間まで）
					b = p.bank
					local now = os.time()
					local off = if p.bt > 0 then math.clamp(now - p.bt, 0, Cfg.BANK_CAP) else 0
					local got = 0
					if off > 30 then
						for i, k in p.geta do
							if k ~= "" and Cfg.parseKey(k) then
								local per = Cfg.incOf(k) * m
								local v = b[i] or 0
								local nv = math.min(v + per * off, math.max(v, per * Cfg.BANK_CAP))
								got += nv - v
								b[i] = nv
							end
						end
						for i = 1, #p.geta do
							b[i] = b[i] or 0
						end
					end
					bankN[uid] = p.noren
					if got >= 1 then
						ev:FireClient(plr, { t = "welcome", n = math.floor(got), s = off })
					end
				end
				-- のれん分けしたら たまっていた分は なし
				if bankN[uid] ~= p.noren then
					bankN[uid] = p.noren
					b = {}
				end
				bank[uid] = b
				p.bank = b
				p.bt = os.time()
				if has(uid, "auto") and p.ao ~= 0 then
					-- 自動回収：たまっていた分も いっしょに
					local add = income(p)
					for i, v in b do
						add += math.floor(v)
						b[i] = 0
					end
					if add > 0 then
						p.coins += add
						ev:FireClient(plr, { t = "c", c = p.coins, inc = income(p) })
						stats(plr)
					end
				else
					for i = 1, math.max(#p.geta, #b) do
						local k = p.geta[i]
						local v = b[i] or 0
						if k and k ~= "" then
							local per = Cfg.incOf(k) * m
							v = math.min(v + per, math.max(v, per * Cfg.BANK_CAP))
						end
						b[i] = v
					end
				end
				bankAttr(plr)
			end
		end
	end
end)
-- 下駄に 近づくと 吸い取る（サーバーで きょりを見る）
task.spawn(function()
	while true do
		task.wait(0.15)
		local w = workspace:FindFirstChild("SF_World")
		local pf = w and w:FindFirstChild("Plots")
		for _, plr in Players:GetPlayers() do
			local uid = plr.UserId
			local p = profs[uid]
			local b = bank[uid]
			local pi = plr:GetAttribute("Plot")
			local ch = plr.Character
			local hrp = ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
			local f = pf and type(pi) == "number" and pf:FindFirstChild("p" .. pi)
			local gf = f and f:FindFirstChild("Geta")
			if p and b and hrp and gf then
				local got = 0
				local slots = {}
				for i, v in b do
					if v >= 1 then
						local gp = gf:FindFirstChild("g" .. i) :: BasePart?
						if gp then
							local d = (gp.Position - hrp.Position) * Vector3.new(1, 0, 1)
							if d.Magnitude < Cfg.SUCK_R and math.abs(gp.Position.Y - hrp.Position.Y) < 8 then
								local n = math.floor(v)
								got += n
								b[i] = v - n
								table.insert(slots, { i = i, n = n })
							end
						end
					end
				end
				if got > 0 then
					p.coins += got
					p.sk = math.min(99, p.sk + 1)
					plr:SetAttribute("Sucks", p.sk)
					ev:FireClient(plr, { t = "suck", s = slots })
					ev:FireClient(plr, { t = "c", c = p.coins, inc = income(p) })
					stats(plr)
					bankAttr(plr)
				end
			end
		end
	end
end)
