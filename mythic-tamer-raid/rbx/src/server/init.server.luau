-- サーバーの入口：リモートを作り、セーブ・街・ルーム・バトル・お店を動かす
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

Players.CharacterAutoLoads = false -- 3Dのキャラは出さない（2DのUIだけのゲーム）

local PD = require(script.PlayerData)
local Battle = require(script.Battle)
local Rooms = require(script.Rooms)
local Home = require(script.Home)
local HomeCfg = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Home)
local Lounge = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Lounge)
local A = require(script.Actions)
local Rank = require(script.Ranking)
local Daily = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Daily)
local MQ = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.MainQuest)
local Raid = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Raid)
local Story = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Story)

-- リモート
local folder = Instance.new("Folder")
folder.Name = "Remotes"
local function ev(name: string): RemoteEvent
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = folder
	return r
end
local function fn(name: string): RemoteFunction
	local r = Instance.new("RemoteFunction")
	r.Name = name
	r.Parent = folder
	return r
end
local R = {
	Profile = ev("Profile"), -- →クライアント：自分のデータ
	State = ev("State"), -- →クライアント：街・バトルのみんなの様子
	Result = ev("Result"), -- →クライアント：リザルト
	Rooms = ev("Rooms"), -- →クライアント：ルーム一覧と自分のルーム
	Notice = ev("Notice"), -- →クライアント：お知らせ（放置報酬など）
	Move = ev("Move"), -- 行き先
	Focus = ev("Focus"), -- 狙う敵
	Spell = ev("Spell"), -- 魔導書（秘術）
	Ougi = ev("Ougi"), -- 奥義ボタン（ゲージ満タンのとき）
	Item = ev("Item"), -- 餌を使う
	Switch = ev("Switch"), -- モンスター交代
	ReturnTown = ev("ReturnTown"), -- バトルから街へ（"room" ならルームに残る）
	Vote = ev("Vote"), -- WAVEスキップのチェック（true/false）
	Dash = ev("Dash"), -- ダッシュボタン（押している true／離した false）
	Err = ev("Err"), -- クライアントのエラー（調べるために DataStore に残す）
	TryFx = ev("TryFx"), -- 訓練場で試した技の演出（ほかの人にも見せる。見た目だけ）
	Admin = ev("Admin"), -- 管理者の操作（イベント開始など）。サーバーで管理者か確かめる
	Rain = ev("Rain"), -- →クライアント：ダイヤ・金貨の雨（開始・落ちた・拾った・終わり）／←クライアント：いまの様子をください
	Afk = ev("Afk"), -- 放置が20分近くなった：保存して同じゲームに入り直す（Roblox の放置切断をさける）
	Act = fn("Act"), -- 街でのやること（ショップ・着せかえ・融合・孵化など）
	Room = fn("Room"), -- ルーム（作る・入る・準備・出撃・抜ける）
	Rank = fn("Rank"), -- ランキングを見る
	Cont = fn("Cont"), -- ストーリー：コンティニュー（ダイヤ）
	Auto = ev("Auto"), -- オートの設定（いつでも変えられる）
	Pick = fn("Pick"), -- ストーリー：画面クリアのバフのカードをえらぶ
	RoomSync = ev("RoomSync"), -- マイルーム：同じ部屋の人どうしの場所（←自分の場所／→ほかの人の出入り・場所・模様替え）
	Talk = ev("Talk"), -- スタンプ（←番号／→同じルーム・同じバトルの人へ：送った人の UserId と番号）
}
folder.Parent = ReplicatedStorage

local rng = Random.new()
local mode: { [Player]: string } = {} -- "town" | "battle"
local townPos: { [Player]: Vector2 } = {}
local townTgt: { [Player]: Vector2 } = {}
local snowDown: { [Player]: number } = {} -- 雪玉で転んでいる間（この時刻まで）は動けない
local lastMove: { [Player]: number } = {}
local lastAct: { [Player]: number } = {}
local inHome: { [Player]: boolean } = {} -- マイルームの中にいる人（街の一覧に出さない・街では動かない）
local visitAt: { [Player]: number } = {} -- 友だちの部屋を見学中（値＝部屋の主の UserId）
local sitAt: { [Player]: number } = {} -- ラウンジのソファなどに座っている人（値＝体を上げる高さ。動いたら立つ）
local pianoT: { [Player]: number } = {}

local function push(plr: Player)
	local d = PD.profiles[plr]
	if d then
		R.Profile:FireClient(plr, d, os.time(), PD.canSave[plr])
	end
end

local function avOf(plr: Player)
	local d = PD.profiles[plr]
	if not d then
		return nil
	end
	return { av = Battle.avKey(d.av, d.weapon), cls = d.cls }
end

local function pushRooms()
	for _, plr in Players:GetPlayers() do
		if PD.profiles[plr] then
			R.Rooms:FireClient(plr, Rooms.view(plr, avOf))
		end
	end
end
Rooms.onChange = pushRooms
Home.Mates.remote = R.RoomSync
Home.Mates.info = function(p: Player)
	local a = avOf(p)
	return { u = p.UserId, n = p.DisplayName, av = a and a.av }
end
R.RoomSync.OnServerEvent:Connect(function(p, t)
	if t == "reav" then
		Home.Mates.reav(p)
		return
	end
	if type(t) == "table" and t.fx ~= nil then
		Home.Mates.fx(p, t)
		return
	end
	Home.Mates.pos(p, t)
end)

local function toTown(plr: Player)
	mode[plr] = "town"
	inHome[plr] = nil -- バトルから戻ったときは街に出る（部屋の中のまま見えなくならないように）
	visitAt[plr] = nil
	Home.visitOff[plr] = nil
	Home.Mates.leave(plr)
	sitAt[plr] = nil
	townPos[plr] = Vector2.new(640, 230)
	townTgt[plr] = townPos[plr]
	push(plr)
end

Rooms.canRaid = function(plr: Player, diff: string?): string?
	local d = PD.profiles[plr]
	if not d then
		return "読み込み中です"
	end
	local rr = Raid.fix(d)
	if Raid.left(rr) <= 0 then
		return "今日のレイドの挑戦回数は終わりました（ダイヤで追加できます・日本時間の0時に回復）"
	end
	local why = Raid.unlocked(rr, diff or "Normal", Battle.bestWave(d))
	if why then
		return (Raid.DIFF[diff or "Normal"].n) .. "：" .. why
	end
	return nil
end

Rooms.canStory = function(plr: Player, ch: number, st: number): string?
	local d = PD.profiles[plr]
	if not d then
		return "?"
	end
	if not Story.open(Story.fix(d), ch, st) then
		return "前のステージをクリアすると開きます"
	end
	return nil
end
R.Cont.OnServerInvoke = function(plr)
	local b = Battle.of[plr]
	if not b or not b.story then
		return { err = "?" }
	end
	local res = b:storyCont(plr)
	if res.ok then
		push(plr)
	end
	return res
end

-- オートの設定：on・mv・cd・sp・hl・bt（true/false）と af（クリアのあと："stop"・"repeat"・"next"）
-- スタンプ：同じルームと同じバトルの人だけに送る（1.2秒に1回まで）
do
	local Stamps = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Stamps)
	local talkT: { [Player]: number } = {}
	Players.PlayerRemoving:Connect(function(p)
		talkT[p] = nil
	end)
	R.Talk.OnServerEvent:Connect(function(plr, i)
		i = tonumber(i)
		if not i or not Stamps[math.floor(i)] or os.clock() - (talkT[plr] or 0) < 1.2 then
			return
		end
		i = math.floor(i)
		talkT[plr] = os.clock()
		local to = { [plr] = true }
		local b = Battle.of[plr]
		if b then
			for _, a in b.order do
				to[a.plr] = true
			end
		end
		local r = Rooms.of[plr]
		if r then
			for _, p in r.members do
				to[p] = true
			end
		end
		-- マイルームで同じ部屋にいる人
		for _, p in Home.Mates.peers(plr) do
			to[p] = true
		end
		for p in to do
			if p.Parent then
				R.Talk:FireClient(p, plr.UserId, i)
			end
		end
	end)
end

R.Auto.OnServerEvent:Connect(function(plr, t)
	local d = PD.profiles[plr]
	if not d or type(t) ~= "table" then
		return
	end
	local A = {}
	for _, k in { "on", "mv", "cd", "sp", "hl", "bt", "ou" } do
		A[k] = t[k] == true
	end
	A.af = if t.af == "repeat" or t.af == "next" then t.af else "stop"
	d.auto = A
	push(plr)
end)

R.Pick.OnServerInvoke = function(plr, i)
	local b = Battle.of[plr]
	if not b or not b.story or type(i) ~= "number" then
		return { err = "?" }
	end
	return b:storyPick(plr, math.floor(i))
end

Rooms.onStart = function(r)
	local members = {}
	for _, p in r.members do
		if PD.profiles[p] then
			table.insert(members, { plr = p, prof = PD.profiles[p] })
			Daily.fix(PD.profiles[p]).b += 1 -- デイリークエスト「ダンジョンに出撃する」
			if #r.members >= 2 then
				local dq = Daily.fix(PD.profiles[p])
				dq.m = (dq.m or 0) + 1 -- デイリークエスト「だれかと一緒にプレイ」
			end
			mode[p] = "battle"
			inHome[p] = nil
			visitAt[p] = nil
			Home.visitOff[p] = nil
			Home.Mates.leave(p)
		end
	end
	-- 放置で入り直した直後のひとりバトル：同じダンジョン・難易度なら、そのWAVEから
	local w = nil
	if r.pw and not r.story then
		-- チームで入り直した直後のダンジョン：ホストのWAVEから
		w = r.pw
	end
	r.pw = nil
	if #members == 1 and not r.story then
		local pf = members[1].prof
		local rs = pf.resume
		if type(rs) == "table" and rs.d == r.d and rs.diff == r.diff and os.time() - (tonumber(rs.t) or 0) < 600 then
			w = rs.w
		end
		pf.resume = nil
	end
	-- どのバトルでも、出撃したら入り直しの続きは使い終わり（次に入ったとき、また自動で出撃しないように）
	for _, m in members do
		m.prof.resume = nil
	end
	-- レイド：ホストの「今日の残りHP」から始める（日付が変わると満タン）
	local hp0 = nil
	if r.raid then
		local hd = PD.profiles[r.host]
		local rd = r.rdiff or "Normal"
		hp0 = if hd and not Raid.DIFF[rd].reset then Raid.fix(hd).hp[Raid.key(r.raid, rd)] else nil
		w = nil
	end
	local b = Battle.new(members, { d = r.d, diff = r.diff, room = r, w = w, raid = r.raid, rdiff = r.rdiff, hp0 = hp0, story = r.story })
	b.room = r
end
Battle.onStoryEnd = function(b, clear: boolean)
	if b.room and b.n >= 2 then
		Rooms.planStart(b.room, b.story.ch, b.story.st, clear, function(p)
			return PD.profiles[p]
		end)
	end
end
Rooms.onPlan = function(p: Player, key, team: boolean)
	R.Notice:FireClient(p, "plan", key, team)
end
Battle.onAbort = function(p: Player)
	if mode[p] == "battle" then
		toTown(p)
	end
end
Rooms.inBattle = function(p: Player): boolean
	return Battle.of[p] ~= nil
end
Rooms.inResult = function(p: Player): boolean
	local b = Battle.of[p]
	return b ~= nil and b.over == true
end
-- 出撃の途中でエラー：作りかけのバトルからぬけて、街にもどす
Rooms.onFail = function(r)
	for _, p in r.members do
		local b = Battle.of[p]
		if b then
			pcall(b.leave, b, p)
			Battle.of[p] = nil
		end
		if mode[p] == "battle" then
			toTown(p)
		end
	end
end
-- お得パックの中身をまとめて渡す（期限が過ぎていても、払った分は必ず渡す）
local function grantPack(plr: Player, d, p)
	d.gems += p.gems or 0
	PD.addTix(d, p.any)
	for k, v in p.tix or {} do
		d.tickets = d.tickets or {}
		d.tickets[k] = (d.tickets[k] or 0) + v
	end
	local els = { "Fire", "Water", "Grass", "Light", "Dark" }
	for _, e in p.eggs or {} do
		for _ = 1, e[2] do
			PD.addEgg(d, e[1], els[rng:NextInteger(1, #els)])
		end
	end
	PD.startEggs(d)
	if p.mon then
		-- 限定モンスター：BOXがいっぱいでも入れる
		d.dex[p.mon.id] = true
		table.insert(d.mons, { uid = d.nextUid, id = p.mon.id, lv = 1, rank = 1, shiny = p.mon.shiny or nil })
		d.nextUid += 1
	end
	d.bought = d.bought or {}
	d.bought[p.key] = (d.bought[p.key] or 0) + 1
	PD.save(plr)
	push(plr)
	R.Notice:FireClient(plr, "pack", p.key)
end

-- ゲームパス：入ったときに持っているか調べて d.pass に入れる（調べられなかったものは前の値のまま）
-- パスで売るお得パックは、持っていてまだ受け取っていなければ中身を渡す
local MPS = game:GetService("MarketplaceService")
local ShopCfg = require(ReplicatedStorage:WaitForChild("Shared").Config.Shop)
local function checkPasses(plr: Player, d)
	d.pass = if type(d.pass) == "table" then d.pass else {}
	for _, p in ShopCfg.PASSES do
		if p.id ~= 0 then
			local ok, has = pcall(MPS.UserOwnsGamePassAsync, MPS, plr.UserId, p.id)
			if ok then
				d.pass[p.key] = has or (d.passT and d.passT[p.key]) or nil -- passT＝テスト用コードでもらったパス
			end
		end
	end
	for _, p in ShopCfg.PACKS do
		if p.pass and p.id ~= 0 and not (d.bought and d.bought[p.key]) then
			local ok, has = pcall(MPS.UserOwnsGamePassAsync, MPS, plr.UserId, p.id)
			if ok and has then
				task.defer(grantPack, plr, d, p) -- 入ったあと（データの送信がすんでから）
			end
		end
	end
end
MPS.PromptGamePassPurchaseFinished:Connect(function(plr, id, bought)
	local d = PD.profiles[plr]
	if not bought or not d then
		return
	end
	for _, p in ShopCfg.PASSES do
		if p.id ~= 0 and p.id == id then
			d.pass = if type(d.pass) == "table" then d.pass else {}
			d.pass[p.key] = true
			PD.save(plr)
			push(plr)
			R.Notice:FireClient(plr, "pass", p.key)
		end
	end
	for _, p in ShopCfg.PACKS do
		if p.pass and p.id ~= 0 and p.id == id and not (d.bought and d.bought[p.key]) then
			grantPack(plr, d, p)
		end
	end
end)

Battle.onEnd = function(b)
	if b.room then
		Rooms.battleEnded(b.room)
	end
end

-- はじめての人の流れ（オンボーディングファネル）：Roblox の解析画面の「ファネル」で、どこで抜けたかが見られる。
-- 記録するのは、はじめて入った人（チュートリアル前）だけ。d.fun＝記録した最後の段階（-1＝記録しない人）
local AnalyticsService = game:GetService("AnalyticsService")
local FUNNEL = { "参加", "読み込み完了", "チュートリアル開始", "ストーリーの部屋を作成", "初バトル開始", "初バトルクリア", "はじめての孵化", "編成した", "強化を見た", "チュートリアル完了", "5分プレイ" }
local function funnel(plr: Player, d, st: number)
	if not d or (d.fun or -1) < 0 or st <= d.fun or not FUNNEL[st] then
		return
	end
	-- 飛ばした段階も順に記録（スキップした人などで、とちゅうが抜けないように）
	for k = d.fun + 1, st do
		pcall(AnalyticsService.LogOnboardingFunnelStepEvent, AnalyticsService, plr, k, FUNNEL[k])
	end
	d.fun = st
end
local function onJoin(plr: Player)
	local d = PD.load(plr)
	if d and d.fun == nil then
		d.fun = if (d.tut or 0) == 0 then 0 else -1
	end
	funnel(plr, d, 1)
	task.delay(300, function()
		if plr.Parent then
			funnel(plr, PD.profiles[plr], 11)
		end
	end)
	checkPasses(plr, d) -- 放置報酬（VIP で2倍）より先に
	PD.startEggs(d)
	Raid.fix(d)
	local c, hours = PD.idleCoins(d)
	if c >= 10 then
		d.coins += c
	end
	-- マイルーム：いない間についたいいねを受け取る・見せる用の写しを最新に
	if d and d.home then
		task.spawn(function()
			local n = Home.Show.takePend(plr)
			local dd = PD.profiles[plr]
			if n > 0 and dd and dd.home then
				dd.home.likes = (tonumber(dd.home.likes) or 0) + n
				push(plr)
				R.Notice:FireClient(plr, "roomlike", "", dd.home.likes, n)
			end
			if dd and dd.home then
				Home.Show.touch(plr, function()
					local x = PD.profiles[plr]
					return x and x.home
				end)
			end
		end)
	end
	mode[plr] = "town"
	townPos[plr] = Vector2.new(640 + rng:NextInteger(-40, 40), 330)
	townTgt[plr] = townPos[plr]
	push(plr)
	R.Rooms:FireClient(plr, Rooms.view(plr, avOf))
	if c >= 10 then
		R.Notice:FireClient(plr, "idle", c, hours, ShopCfg.has(d, "vip"))
	end
end
Players.PlayerAdded:Connect(onJoin)

Players.PlayerRemoving:Connect(function(plr)
	inHome[plr] = nil
	visitAt[plr] = nil
	Home.visitOff[plr] = nil
	Home.Mates.leave(plr)
	do
		local dh = PD.profiles[plr] and PD.profiles[plr].home
		if dh then
			task.spawn(Home.Show.flush, plr, dh)
		end
	end
	sitAt[plr] = nil
	pianoT[plr] = nil
	local b = Battle.of[plr]
	if b then
		b:payout(plr) -- 落ちた・閉じた・再起動でも、そこまでの報酬は受け取れる
		b:leave(plr)
	end
	Rooms.leave(plr)
	PD.save(plr)
	local dd = PD.profiles[plr]
	task.spawn(function()
		Rank.post(plr, dd)
		Rank.forget(plr)
	end)
	PD.profiles[plr] = nil
	mode[plr], townPos[plr], townTgt[plr], lastMove[plr], lastAct[plr] = nil, nil, nil, nil, nil
end)

-- 放置の入り直し：Roblox は20分なにもしないと切断するので、その前に
-- 報酬を受け取り・保存してから同じゲームにテレポートする（バトル中なら、続きのWAVEを覚えておく）
local TeleportService = game:GetService("TeleportService")
-- afkBusy[plr] = { cs = もとの canSave, n = 何回目か }
local afkBusy: { [Player]: { cs: boolean, n: number } } = {}
local AFK_TRIES = 4
local afkTry
local function afkFailed(plr: Player, why)
	local st = afkBusy[plr]
	if not st or not plr.Parent then
		return
	end
	warn("[MTR] 入り直しのテレポートに失敗（" .. st.n .. "回目）：", why)
	-- 待つあいだの変化も保存されるように、いったん保存できる状態にもどす
	PD.canSave[plr] = st.cs
	if st.n >= AFK_TRIES then
		afkBusy[plr] = nil
		-- 入り直せなかった：同じサーバーのまま、さっきのバトルを再開する（街で止まらないように）
		local d = PD.profiles[plr]
		R.Notice:FireClient(plr, "afkFail", d and d.resume)
		return
	end
	task.delay(4 * st.n, function()
		if afkBusy[plr] == st and plr.Parent then
			afkTry(plr)
		end
	end)
end
afkTry = function(plr: Player)
	local st = afkBusy[plr]
	if not st then
		return
	end
	st.n += 1
	PD.save(plr)
	-- 保存は済んだので、抜けるときの保存はしない（入り直した先の読みこみと重ならないように）
	PD.canSave[plr] = false
	-- 1〜2回目はふつうのサーバー、だめなら自分だけのサーバー（満員などでも入れる）
	local opts = Instance.new("TeleportOptions")
	if st.n >= 3 then
		opts.ShouldReserveServer = true
	end
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { plr }, opts)
	end)
	if not ok then
		afkFailed(plr, err)
	end
end
-- クライアントのエラーを残す（1人1分に3件まで・最新30件）。Open Cloud の Luau 実行で読んで原因を調べる
do
	local errStore = game:GetService("DataStoreService"):GetDataStore("MTR_ClientErr_v1")
	local errCnt = {}
	R.Err.OnServerEvent:Connect(function(plr, msg, tr)
		if type(msg) ~= "string" then
			return
		end
		local now = os.time()
		local c = errCnt[plr.UserId]
		if not c or now - c.t > 60 then
			c = { t = now, n = 0 }
			errCnt[plr.UserId] = c
		end
		c.n += 1
		if c.n > 3 then
			return
		end
		local line = os.date("!%m-%d %H:%M:%S", now) .. " " .. plr.UserId .. " " .. string.sub(msg, 1, 300) .. " | " .. string.sub(type(tr) == "string" and tr or "", 1, 400)
		task.spawn(pcall, function()
			errStore:UpdateAsync("log", function(old)
				old = type(old) == "table" and old or {}
				table.insert(old, line)
				while #old > 30 do
					table.remove(old, 1)
				end
				return old
			end)
		end)
	end)
end

-- 入り直したあとの続き：ストーリーは同じステージをはじめから、レイドは再開しない（街へ）、ダンジョンは同じWAVEから
local function resumeOf(b)
	if b.story and b.story.pro then
		return nil
	elseif b.story then
		return { s = Story.key(b.story.ch, b.story.st), t = os.time() }
	elseif b.raid then
		return nil
	end
	return { d = b.di, diff = b.diff, w = b.wave, t = os.time() }
end
-- チーム（2人以上のストーリー・ダンジョン）で放置中：みんな一緒に、同じ新しいサーバーへ入り直す（バラバラにならないように）
local function afkParty(b): boolean
	if not b or b.raid or not b.room or #b.order < 2 then
		return false
	end
	local list, host = {}, b.room.host
	for _, a in b.order do
		if a.plr and a.plr.Parent and PD.profiles[a.plr] and not afkBusy[a.plr] then
			table.insert(list, a.plr)
		end
	end
	if #list < 2 then
		return false
	end
	if not (host and table.find(list, host)) then
		host = list[1]
	end
	local base = resumeOf(b)
	for _, p in list do
		local d = PD.profiles[p]
		local rs = table.clone(base)
		rs.pt = { h = host.UserId, n = #list }
		d.resume = rs
		b:payout(p)
		b:leave(p)
		toTown(p)
		Rooms.leave(p)
		afkBusy[p] = { cs = PD.canSave[p] == true, n = 1 }
		PD.save(p)
		PD.canSave[p] = false
		R.Notice:FireClient(p, "afkParty")
	end
	-- 自分たちだけのサーバー（予約）に全員まとめて。だめなら1人ずつのいつもの入り直し
	task.spawn(function()
		task.wait(2)
		local opts = Instance.new("TeleportOptions")
		opts.ShouldReserveServer = true
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, list, opts)
		end)
		if not ok then
			warn("[MTR] チームの入り直しに失敗：", err)
			for _, p in list do
				if afkBusy[p] and p.Parent then
					afkTry(p)
				end
			end
		end
	end)
	return true
end
R.Afk.OnServerEvent:Connect(function(plr)
	local d = PD.profiles[plr]
	if not d or afkBusy[plr] then
		return
	end
	if afkParty(Battle.of[plr]) then
		return
	end
	local b = Battle.of[plr]
	if b then
		d.resume = resumeOf(b)
		b:payout(plr)
		b:leave(plr)
		toTown(plr)
	else
		d.resume = nil
	end
	Rooms.leave(plr)
	afkBusy[plr] = { cs = PD.canSave[plr] == true, n = 0 }
	afkTry(plr)
end)
TeleportService.TeleportInitFailed:Connect(function(plr, result, msg)
	if afkBusy[plr] then
		afkFailed(plr, tostring(result) .. " " .. tostring(msg))
	end
end)
Players.PlayerRemoving:Connect(function(plr)
	afkBusy[plr] = nil
end)

game:BindToClose(function()
	for _, plr in Players:GetPlayers() do
		local b = Battle.of[plr]
		if b then
			b:payout(plr)
			-- サーバーの再起動（アップデート）で移ったあとも、放置の続きから再開できるように
			local d = PD.profiles[plr]
			if d and not b.over then
				d.resume = resumeOf(b)
			end
		end
		PD.save(plr)
	end
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, plr in Players:GetPlayers() do
			PD.save(plr)
		end
	end
end)

-- ランキング：2分ごとに、変わった値だけ送る
task.spawn(function()
	while true do
		task.wait(120)
		for _, plr in Players:GetPlayers() do
			if plr.Parent then
				Rank.post(plr, PD.profiles[plr])
			end
		end
	end
end)
local lastRank: { [Player]: number } = {}
R.Rank.OnServerInvoke = function(plr, cat, bk, weekly)
	local now = os.clock()
	if lastRank[plr] and now - lastRank[plr] < 0.4 then
		return { err = "少し待ってね" }
	end
	lastRank[plr] = now
	local ok, res = pcall(Rank.view, plr, PD.profiles[plr], cat, bk, weekly == true)
	if not ok then
		warn("[MTR] ランキング：", res)
		return { err = "読みこめませんでした" }
	end
	return res
end
Players.PlayerRemoving:Connect(function(plr)
	lastRank[plr] = nil
end)

-- ダイヤの購入（開発者製品）：番号から Shop.GEM_PACKS のパックを探してダイヤを足し、すぐ保存する
local Shop = require(ReplicatedStorage:WaitForChild("Shared").Config.Shop)
local MarketplaceService = game:GetService("MarketplaceService")
MarketplaceService.ProcessReceipt = function(info)
	local plr = Players:GetPlayerByUserId(info.PlayerId)
	local d = plr and PD.profiles[plr]
	if not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	d.receipts = d.receipts or {}
	for _, r in d.receipts do
		if r == info.PurchaseId then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	local pack = nil
	for _, p in Shop.GEM_PACKS do
		if p.id ~= 0 and p.id == info.ProductId then
			pack = p
		end
	end
	-- お得パック（開発者製品で売るもの）
	for _, p in Shop.PACKS do
		if not p.pass and p.id ~= 0 and p.id == info.ProductId then
			table.insert(d.receipts, info.PurchaseId)
			while #d.receipts > 50 do
				table.remove(d.receipts, 1)
			end
			grantPack(plr, d, p)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	if not pack then
		warn("[MTR] 知らない開発者製品：", info.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	d.gems += pack.gems + pack.bonus
	table.insert(d.receipts, info.PurchaseId)
	while #d.receipts > 50 do
		table.remove(d.receipts, 1)
	end
	PD.save(plr)
	push(plr)
	R.Notice:FireClient(plr, "gems", pack.gems + pack.bonus)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function num(x): boolean
	return typeof(x) == "number" and x == x and math.abs(x) < 1e6
end

R.Move.OnServerEvent:Connect(function(plr, x, y, stop)
	if not num(x) or not num(y) or inHome[plr] then
		return
	end
	-- stop＝スティックを離した：今いる場所で止まる
	if stop == true then
		if mode[plr] == "town" then
			townTgt[plr] = townPos[plr]
		else
			local b = Battle.of[plr]
			if b then
				b:stop(plr)
			end
		end
		return
	end
	local now = os.clock()
	if lastMove[plr] and now - lastMove[plr] < 0.05 then
		return
	end
	lastMove[plr] = now
	if mode[plr] == "town" and snowDown[plr] and now < snowDown[plr] then
		return
	end
	if mode[plr] == "town" then
		sitAt[plr] = nil
		local pos = townPos[plr]
		if pos and Lounge.inLounge(pos.X) then
			-- 館のラウンジ：ラウンジの床の中だけ
			local f = Lounge.FLOOR
			townTgt[plr] = Vector2.new(math.clamp(x, f[1], f[3]), math.clamp(y, f[2], f[4]))
		else
			townTgt[plr] = Vector2.new(math.clamp(x, -600, 1872), math.clamp(y, 200, 1040)) -- x<0 は訓練場、y>720 はストーリーの門の広場
		end
	else
		local b = Battle.of[plr]
		if b then
			b:move(plr, x, y)
		end
	end
end)

-- 訓練場で試した技の演出を、街にいるほかの人へそのまま回す（見た目だけ。報酬などは変わらない）
local TRY_KIND = { shot = true, waza = true, beam = true, field = true, claws = true, aoe = true, ougi = true, dmg = true, heal = true }
local tryBudget: { [Player]: { n: number, t: number } } = {}
R.TryFx.OnServerEvent:Connect(function(plr, list)
	if mode[plr] ~= "town" or type(list) ~= "table" or #list < 1 or #list > 4 then
		return
	end
	local p = townPos[plr]
	if not p or p.X > 40 or p.Y > 690 then
		return
	end
	-- 1秒に30件まで
	local now = os.clock()
	local bud = tryBudget[plr]
	if not bud or now - bud.t > 1 then
		bud = { n = 0, t = now }
		tryBudget[plr] = bud
	end
	bud.n += #list
	if bud.n > 30 then
		return
	end
	local out = {}
	for _, e in list do
		if type(e) ~= "table" or not TRY_KIND[e[1]] then
			return
		end
		local r = { e[1] }
		for i = 2, 6 do
			local v = e[i]
			if typeof(v) == "number" then
				if not num(v) then
					return
				end
				r[i] = v
			elseif type(v) == "string" then
				r[i] = string.sub(v, 1, 64)
			else
				r[i] = false -- nil のかわり（配列が途中で切れないように）
			end
		end
		-- 奥義の持ち主は送った本人だけ
		if r[1] == "ougi" and string.sub(tostring(r[6] or ""), 1, #tostring(plr.UserId) + 1) ~= tostring(plr.UserId) .. "|" then
			return
		end
		table.insert(out, r)
	end
	-- 訓練場（x≦40）にいる人にだけ見せる（街のほかの場所の画面に技の演出が出ないように）
	for _, q in Players:GetPlayers() do
		local qp = townPos[q]
		if q ~= plr and mode[q] == "town" and qp and qp.X <= 40 and qp.Y <= 690 then
			R.TryFx:FireClient(q, out)
		end
	end
end)
Players.PlayerRemoving:Connect(function(plr)
	tryBudget[plr] = nil
end)

R.Focus.OnServerEvent:Connect(function(plr, id)
	local b = Battle.of[plr]
	if b and num(id) then
		b:focus(plr, id)
	end
end)

R.Vote.OnServerEvent:Connect(function(plr, on)
	local b = Battle.of[plr]
	if b and typeof(on) == "boolean" then
		b:vote(plr, on)
	end
end)

R.Spell.OnServerEvent:Connect(function(plr)
	local b = Battle.of[plr]
	if b then
		b:spell(plr)
	end
end)

R.Ougi.OnServerEvent:Connect(function(plr)
	local b = Battle.of[plr]
	if b then
		b:ougiPress(plr)
	end
end)

R.Item.OnServerEvent:Connect(function(plr, k)
	local b = Battle.of[plr]
	if b and typeof(k) == "string" and b:item(plr, k) then
		push(plr)
	end
end)

R.Switch.OnServerEvent:Connect(function(plr, i)
	local b = Battle.of[plr]
	if b and num(i) then
		b:switchLead(plr, i)
	end
end)

R.ReturnTown.OnServerEvent:Connect(function(plr, stay)
	local b = Battle.of[plr]
	if b and stay == "quit" then
		-- バトル中の「街へ戻る」：ここまでの報酬を渡してリザルトを見せる（街へはリザルトのボタンで戻る）
		local paid = b.allies[plr] ~= nil and not b.allies[plr].paid and not b.over
		b:payout(plr, true)
		b:leave(plr)
		if paid then
			return
		end
		stay = nil
	elseif b then
		b:leave(plr)
	end
	if stay ~= "room" then
		Rooms.leave(plr)
	end
	if mode[plr] == "battle" then
		toTown(plr)
	end
	pushRooms()
end)

-- 顔ハメパネル（ストーリーの門の右。クライアントの PHOTO と同じ）。slots＝穴の後ろに立つ足もと
local PHOTO = { x = 1015, y = 985, slots = { { 930, 921 }, { 987, 933 }, { 1042, 939 }, { 1107, 929 } } }
local photoSnap = 0
local function photoAct(plr: Player, op): any
	local pos = townPos[plr]
	if not pos or (pos - Vector2.new(PHOTO.x, PHOTO.y - 50)).Magnitude > 220 then
		return { err = "パネルの近くでね" }
	end
	if op == "join" then
		-- 空いている穴のうち、いちばん近いところへ
		local best, bd = nil, math.huge
		for _, sl in PHOTO.slots do
			local v = Vector2.new(sl[1], sl[2])
			local used = false
			for q, qp in townPos do
				if q ~= plr and mode[q] == "town" and (qp - v).Magnitude < 8 then
					used = true
				end
			end
			if not used and (v - pos).Magnitude < bd then
				best, bd = v, (v - pos).Magnitude
			end
		end
		if not best then
			return { err = "穴がぜんぶうまっています" }
		end
		townPos[plr], townTgt[plr] = best, best
		return { ok = true }
	elseif op == "snap" then
		-- 撮影：パネルのまわりのみんなに 3・2・1 を出す
		local now = os.clock()
		if now - photoSnap < 6 then
			return { err = "少し待ってね" }
		end
		photoSnap = now
		for _, q in Players:GetPlayers() do
			local qp = townPos[q]
			if mode[q] == "town" and qp and (qp - Vector2.new(PHOTO.x, PHOTO.y)).Magnitude < 420 then
				R.Notice:FireClient(q, "snap", plr.DisplayName)
			end
		end
		return { ok = true }
	end
	return { err = "?" }
end

-- 雪合戦（ストーリーの門の左の空き地。クライアントの SNOW と同じ）：中にいる人どうしで雪玉を投げ合う（見た目と当てた数だけ。報酬なし）
local SNOW = { -430, 770, 480, 1050 }
local snowHits: { [Player]: number } = {}
local snowT: { [Player]: number } = {}
Players.PlayerRemoving:Connect(function(plr)
	snowHits[plr], snowT[plr], snowDown[plr] = nil, nil, nil
end)
local function inSnow(v: Vector2?): boolean
	return v ~= nil and v.X > SNOW[1] and v.X < SNOW[3] and v.Y > SNOW[2] and v.Y < SNOW[4]
end
local function snowAct(plr: Player, face, pw): any
	-- pw：長押しの力（0〜1）。大きい雪玉ほど転びやすく、次に投げるまで少し長い
	pw = if typeof(pw) == "number" and pw == pw then math.clamp(pw, 0, 1) else 0
	local pos = townPos[plr]
	if not inSnow(pos) then
		return { err = "雪合戦の広場で投げてね" }
	end
	local now = os.clock()
	if snowT[plr] and now - snowT[plr] < 0.5 then
		return { ok = true }
	end
	snowT[plr] = now
	-- いちばん近い、広場の中のほかの人をねらう。だれもいなければ向いている方へ
	local tgt, bd = nil, 320
	for q, qp in townPos do
		if q ~= plr and mode[q] == "town" and inSnow(qp) and (qp - pos).Magnitude < bd then
			tgt, bd = q, (qp - pos).Magnitude
		end
	end
	local to = if tgt then townPos[tgt] else pos + Vector2.new(if face == -1 then -150 else 150, 0)
	local n = nil
	local fall = false
	if tgt then
		snowHits[plr] = (snowHits[plr] or 0) + 1
		n = snowHits[plr]
		-- 3回に1回くらい、すべって転ぶ（転んでいる間は動けない。続けて転ばない）
		if not (snowDown[tgt] and now < snowDown[tgt] + 1) and math.random() < 0.25 + 0.6 * pw then
			fall = true
			snowDown[tgt] = now + 1.9
			townTgt[tgt] = townPos[tgt]
		end
	end
	for _, q in Players:GetPlayers() do
		if mode[q] == "town" then
			R.Notice:FireClient(q, "snow", { u = plr.UserId, fx = pos.X, fy = pos.Y, tx = to.X, ty = to.Y, hit = if tgt then tgt.UserId else false, n = n or false, fall = fall, big = pw })
		end
	end
	return { ok = true }
end

R.Act.OnServerInvoke = function(plr, action, a, b)
	local d = PD.profiles[plr]
	if not d or typeof(action) ~= "string" then
		return { err = "?" }
	end
	-- はじめての人の流れの記録（バトル中でも受ける。段階は 2〜10 だけ。1と11はサーバーが自分で記録）
	if action == "funnel" then
		local st = tonumber(a)
		if st and st >= 2 and st <= 10 then
			funnel(plr, d, math.floor(st))
		end
		return { ok = true }
	end
	-- 序章のバトルを始める（まだ序章を終えていない人だけ）
	if action == "proBattle" then
		if d.pro or mode[plr] ~= "town" then
			return { err = "?" }
		end
		local er = Rooms.prologue(plr)
		pushRooms()
		return if er then { err = er } else { ok = true }
	end
	if mode[plr] ~= "town" then
		return { err = "バトル中はできません" }
	end
	-- 雪合戦は自分の間隔（0.5秒）で止めるので、ここの連打よけより先に受ける（ためはじめ→すぐ投げる、がはじかれないように）
	if action == "snow" then
		return snowAct(plr, a, b)
	end
	-- コミュニティの参加特典：参加していれば1回だけ（参加はサーバーで確かめる）
	if action == "grp" then
		if d.grp then
			return { err = "もう受け取っています" }
		end
		local ok, inG = pcall(plr.IsInGroup, plr, ShopCfg.GROUP.id)
		if not ok then
			return { err = "確かめられませんでした。少ししてからもう一度ためしてね" }
		end
		if not inG then
			return { err = "コミュニティに参加すると受け取れます" }
		end
		d.grp = true
		grantPack(plr, d, { key = "grp", gems = ShopCfg.GROUP.gems, any = ShopCfg.GROUP.any, eggs = ShopCfg.GROUP.eggs })
		for _, q in Players:GetPlayers() do
			if q ~= plr then
				R.Notice:FireClient(q, "grpGot", plr.DisplayName)
			end
		end
		return { ok = true }
	end
	if action == "snowHold" then
		-- ためはじめ：まわりの人の画面にも、頭の上で大きくなる雪玉を出す
		local pos = townPos[plr]
		local now = os.clock()
		if inSnow(pos) and not (snowT[plr] and now - snowT[plr] < 0.3) then
			for _, q in Players:GetPlayers() do
				if q ~= plr and mode[q] == "town" then
					R.Notice:FireClient(q, "snowHold", plr.UserId)
				end
			end
		end
		return { ok = true }
	end
	local now = os.clock()
	if lastAct[plr] and now - lastAct[plr] < 0.15 then
		return { err = "少し待ってね" }
	end
	lastAct[plr] = now
	if action == "photo" then
		return photoAct(plr, a)
	end
	-- マイルーム：in＝館のドアから入る／out＝出る（ドアの前に立つ）／それ以外は家具・配置・壁紙など（b＝引数の表）
	if action == "home" then
		local door = Vector2.new(HomeCfg.MANSION.door[1], HomeCfg.MANSION.door[2])
		-- 開発中：管理者（管理者画面で設定した人・持ち主）だけ入れる
		if not plr:GetAttribute("adm") and a ~= "exit" and a ~= "out" then -- 出るのはだれでも（管理者でなくなったときも出られるように）
			return { err = "マイルームは開発中です" }
		end
		local pos = townPos[plr]
		local function put(p)
			townPos[plr] = p
			townTgt[plr] = p
			sitAt[plr] = nil
		end
		local function near(t, r): boolean
			return pos ~= nil and (pos - Vector2.new(t[1], t[2])).Magnitude <= r
		end
		if a == "lobby" then
			-- 館のドア → ラウンジの入口
			-- b＝"menu"：上のメニューの「マイルーム」ボタン（街のどこからでも）
			if not pos or ((pos - door).Magnitude > 200 and not (b == "menu" and mode[plr] == "town" and not Lounge.inLounge(pos.X))) then
				return { err = "館のドアの前で入ってね" }
			end
			put(Vector2.new(Lounge.SPAWN[1], Lounge.SPAWN[2]))
			return { ok = true }
		elseif a == "exit" then
			-- ラウンジの入口 → 街の館の前。b＝"menu"（上のメニューの「街へ」）は噴水の前へ
			if not pos or not Lounge.inLounge(pos.X) then
				return { err = "?" }
			end
			put(if b == "menu" then Vector2.new(640, 490) else door)
			return { ok = true }
		elseif a == "sit" then
			local st = Lounge.SEATS[tonumber(b) or 0]
			if not st or not near(st, 160) then
				return { err = "?" }
			end
			for q, _ in sitAt do
				if q ~= plr and townPos[q] and (townPos[q] - Vector2.new(st[1], st[2])).Magnitude < 4 then
					return { err = "だれかが座っています" }
				end
			end
			put(Vector2.new(st[1], st[2]))
			sitAt[plr] = st[3]
			return { ok = true }
		elseif a == "piano" then
			-- ピアノ：まわりの人にも聞こえる（見た目と音だけ）
			local k = math.floor(tonumber(b) or 0)
			local now2 = os.clock()
			if k < 1 or k > #Lounge.NOTES or not near(Lounge.PIANO, 140) or (pianoT[plr] and now2 - pianoT[plr] < 0.12) then
				return { err = "?" }
			end
			pianoT[plr] = now2
			for _, q in Players:GetPlayers() do
				if q ~= plr and mode[q] == "town" and townPos[q] and Lounge.inLounge(townPos[q].X) then
					R.Notice:FireClient(q, "piano", plr.UserId, k)
				end
			end
			return { ok = true }
		elseif a == "crane" then
			if not near(Lounge.CRANE_FRONT, 150) then
				return { err = "クレーンゲームの前であそんでね" }
			end
			local res = Home.act(d, "crane", b)
			if res.ok then
				push(plr)
			end
			return res
		elseif a == "vend" then
			if not near(Lounge.VEND, 150) then
				return { err = "自販機の前で買ってね" }
			end
			local res = Home.act(d, "vend")
			if res.ok then
				push(plr)
			end
			return res
		end
		if a == "visits" then
			-- 見学できる部屋：このサーバーにいるほかの人
			local list = {}
			for _, q in Players:GetPlayers() do
				local td = PD.profiles[q]
				if q ~= plr and td then
					local h = Home.home(td)
					table.insert(list, { u = q.UserId, n = q.DisplayName, likes = h.likes or 0, cnt = #h.it + #h.wi, ppl = Home.Mates.count(q.UserId) })
				end
			end
			table.sort(list, function(x, y)
				return x.likes > y.likes
			end)
			-- フレンド（ほかのサーバー・オフライン）：見せる用の写しがある人だけ（多いときは 30 人まで読む）
			local here = {}
			for _, q in Players:GetPlayers() do
				here[q.UserId] = true
			end
			local fl, want = {}, {}
			for _, f in Home.Show.friends(plr) do
				if not here[f.u] and #want < 30 then
					table.insert(want, f)
				end
			end
			local left = #want
			for _, f in want do
				task.spawn(function()
					local v = Home.Show.get(f.u)
					if v then
						table.insert(fl, { u = f.u, n = f.n, likes = tonumber(v.likes) or 0, cnt = #(v.h.it or {}) + #(v.h.wi or {}), off = true, ppl = Home.Mates.count(f.u) })
					end
					left -= 1
				end)
			end
			local t0 = os.clock()
			while left > 0 and os.clock() - t0 < 6 do
				task.wait(0.1)
			end
			table.sort(fl, function(x, y)
				return x.likes > y.likes
			end)
			for _, v in fl do
				table.insert(list, v)
			end
			return { ok = true, list = list }
		elseif a == "visit" then
			-- 友だちの部屋へ（見るだけ。家具は動かせない）
			if not near(Lounge.ELEV_FRONT, 200) and not near(Lounge.DESK, 200) then
				return { err = "受付かエレベーターの前で選んでね" }
			end
			local uid = tonumber(b) or 0
			local q = Players:GetPlayerByUserId(uid)
			local td = q and q ~= plr and PD.profiles[q]
			local day = os.date("!%Y-%m-%d", os.time() + 9 * 3600)
			local lg = d.likeG
			local liked = type(lg) == "table" and lg.day == day and lg[tostring(uid)] == true
			if td then
				local h = Home.home(td)
				if Home.Mates.count(q.UserId) >= Home.Mates.MAX then
					return { err = "その部屋はいっぱいです" }
				end
				inHome[plr] = true
				visitAt[plr] = q.UserId
				Home.visitOff[plr] = nil
				local mates = Home.Mates.enter(plr, q.UserId)
				return { ok = true, mates = mates, n = q.DisplayName, liked = liked, h = { lv = h.lv, wall = h.wall, floor = h.floor, bgm = h.bgm, it = h.it, wi = h.wi, likes = h.likes or 0 } }
			end
			-- このサーバーにいない：フレンドなら見せる用の写しで見学
			local isF = false
			for _, f in Home.Show.friends(plr) do
				if f.u == uid then
					isF = true
				end
			end
			local v = isF and uid ~= plr.UserId and Home.Show.get(uid)
			if not v then
				return { err = "その人の部屋は見学できません" }
			end
			if Home.Mates.count(uid) >= Home.Mates.MAX then
				return { err = "その部屋はいっぱいです" }
			end
			inHome[plr] = true
			visitAt[plr] = uid
			Home.visitOff[plr] = v
			local mates = Home.Mates.enter(plr, uid)
			local h = v.h
			return { ok = true, mates = mates, n = v.n, liked = liked, h = { lv = h.lv, wall = h.wall, floor = h.floor, bgm = h.bgm, it = h.it or {}, wi = h.wi or {}, likes = tonumber(v.likes) or 0 } }
		elseif a == "like" then
			-- 見学中の部屋に「いいね」（同じ人には1日1回。ごほうびはない）
			local u = visitAt[plr]
			local q = u and Players:GetPlayerByUserId(u)
			local td = q and PD.profiles[q]
			local off = Home.visitOff[plr]
			if not td and not off then
				return { err = "?" }
			end
			local day = os.date("!%Y-%m-%d", os.time() + 9 * 3600)
			if type(d.likeG) ~= "table" or d.likeG.day ~= day then
				d.likeG = { day = day }
			end
			local key = tostring(u)
			if d.likeG[key] then
				return { err = "今日はもういいねしました" }
			end
			d.likeG[key] = true
			if not td then
				-- オフラインの部屋：写しにためる（主が次に来たときに部屋へ足す）
				local total = Home.Show.like(u)
				if not total then
					d.likeG[key] = nil
					return { err = "いまはいいねできません" }
				end
				return { ok = true, likes = total }
			end
			local h = Home.home(td)
			h.likes = (tonumber(h.likes) or 0) + 1
			push(q)
			R.Notice:FireClient(q, "roomlike", plr.DisplayName, h.likes)
			Home.Show.touch(q, function()
				local x = PD.profiles[q]
				return x and x.home
			end)
			return { ok = true, likes = h.likes }
		elseif a == "in" then
			-- ラウンジのエレベーター → 自分の部屋
			if not near(Lounge.ELEV_FRONT, 160) then
				return { err = "エレベーターの前で乗ってね" }
			end
			inHome[plr] = true
			visitAt[plr] = nil
			Home.visitOff[plr] = nil
			Home.Mates.leave(plr)
			Home.home(d)
			push(plr)
			return { ok = true, mates = Home.Mates.enter(plr, plr.UserId) }
		elseif a == "out" then
			visitAt[plr] = nil
			Home.visitOff[plr] = nil
			Home.Mates.leave(plr)
			if inHome[plr] then
				inHome[plr] = nil
				put(Vector2.new(Lounge.ELEV_FRONT[1], Lounge.ELEV_FRONT[2])) -- 部屋から出たら、ラウンジのエレベーターの前
			end
			return { ok = true }
		end
		if visitAt[plr] then
			return { err = "見学中は使えません" }
		end
		local args = if type(b) == "table" then b else {}
		local res = Home.act(d, a, args[1], args[2])
		if res.ok then
			push(plr)
			if a == "save" or a == "style" or a == "bgm" or a == "expand" then
				Home.Mates.lay(plr, Home.home(d))
				Home.Show.touch(plr, function()
					local x = PD.profiles[plr]
					return x and x.home
				end)
			end
		end
		return res
	end
	if action == "fountain" then
		-- 噴水ルーレットは噴水のそばでだけ
		local pos = townPos[plr]
		if not pos or (pos - Vector2.new(640, 418)).Magnitude > 180 then
			return { err = "噴水の近くで回してね" }
		end
	end
	local res = A.run(d, action, a, b)
	if res.ok then
		push(plr)
		if action == "fountain" then
			-- コインを噴水に投げるところと、いちばんいい当たりを、街にいるみんなに見せる
			local best = res.list[1]
			for _, r in res.list do
				if r.i < best.i then
					best = r
				end
			end
			local info = { i = best.i, el = best.el, b = best.b, shiny = best.shiny }
			for _, p in Players:GetPlayers() do
				if mode[p] == "town" then
					R.Notice:FireClient(p, "toss", plr.UserId, #res.list, info)
				end
				-- 限定モンスターが出たら、全員にお知らせ（本人はルーレットで見るので送らない）
				if best.i == 1 and p ~= plr then
					R.Notice:FireClient(p, "ftWin", plr.DisplayName, best.shiny == true)
				end
			end
		end
		if action == "avatar" or action == "book" or action == "class" then
			pushRooms()
		end
	end
	return res
end

R.Room.OnServerInvoke = function(plr, op, ...)
	if not PD.profiles[plr] or typeof(op) ~= "string" then
		return { err = "?" }
	end
	if mode[plr] ~= "town" then
		return { err = "バトル中はできません" }
	end
	return Rooms.op(plr, op, ...)
end

-- バトルが終わったら報酬を入れてリザルトを送る
Battle.onFinish = function(plr: Player, res)
	local d = PD.profiles[plr]
	if not d then
		return
	end
	-- 序章：報酬なし。クライアントが呪いの演出をして、街へもどる
	if res.pro then
		d.pro = true
		R.Result:FireClient(plr, res)
		push(plr)
		return
	end
	-- レイド：回数・メダル・素材・残りHP・はじめてのクリア
	if res.raid then
		local rr = Raid.fix(d)
		if res.counted then
			rr.n += 1
		end
		local dk = res.rdiff or "Normal"
		local key = Raid.key(res.raid, dk)
		rr.medals += res.medals or 0
		rr.mat[res.raid] = (rr.mat[res.raid] or 0) + (res.mats or 0)
		rr.soul[res.raid] = (rr.soul[res.raid] or 0) + (res.soul or 0)
		d.st = d.st or {}
		d.st.raidPt = (d.st.raidPt or 0) + (res.pts or 0)
		if not Raid.DIFF[dk].reset then
			rr.hp[key] = if res.clear then nil else res.f1
		end
		if res.clear and not rr.first[key] then
			rr.first[key] = true
			res.first = Raid.DIFF[dk].first
			res.gems += res.first
		end
		res.left = Raid.left(rr)
	end
	-- 管理者イベントのバフ（コイン2倍・経験値2倍）
	if Battle.bm("coin") > 1 then
		res.coins = math.floor(res.coins * Battle.bm("coin"))
		res.buffCoin = true
	end
	if Battle.bm("exp") > 1 then
		res.exp = math.floor(res.exp * Battle.bm("exp"))
		res.buffExp = true
	end
	-- VIP のパス：コイン・経験値 2倍
	if Shop.has(d, "vip") then
		res.coins = math.floor(res.coins * 2)
		res.exp = math.floor(res.exp * 2)
		res.vip = true
	end
	-- アップグレード「バトルコイン」：1レベルで +1%
	res.coins = math.floor(res.coins * (1 + 0.01 * ((d.up.bcoin or 1) - 1)))
	d.coins += res.coins
	d.gems += res.gems or 0
	if (res.tix or 0) > 0 then
		d.tickets = d.tickets or {}
		d.tickets.xmas = (d.tickets.xmas or 0) + res.tix
	end
	local lv0 = d.lv
	PD.addExp(d, res.exp)
	res.lvup = d.lv - lv0
	res.lv = d.lv
	-- 編成のモンスターにも同じだけ経験値（最大Lv50）。上がった子はリザルトで知らせる
	res.mup = {}
	res.pm = {}
	local mx = math.floor(res.exp * (1 + 0.01 * ((d.up.mexp or 1) - 1))) -- アップグレード「経験値」：モンスターだけ +1%/Lv
	for _, uid in d.party do
		for _, m in d.mons do
			if m.uid == uid then
				local l0 = m.lv or 1
				m.lv, m.exp = l0, (m.exp or 0) + mx
				while m.lv < MQ.MON_MAX and m.exp >= MQ.monNext(m.lv) do
					m.exp -= MQ.monNext(m.lv)
					m.lv += 1
				end
				if m.lv >= MQ.MON_MAX then
					m.exp = 0
				end
				if m.lv > l0 then
					table.insert(res.mup, { id = m.id, from = l0, to = m.lv, shiny = m.shiny })
				end
				table.insert(res.pm, { id = m.id, from = l0, to = m.lv, shiny = m.shiny }) -- リザルトに編成の全員を出す
			end
		end
	end
	d.st = d.st or {}
	d.st.boss = (d.st.boss or 0) + (res.bosses or 0)
	if (res.bosses or 0) > 0 and res.bk then
		local did = string.gsub(string.gsub(res.bk, "Normal$", ""), "Hard$", "")
		d.st["b_" .. did] = (d.st["b_" .. did] or 0) + res.bosses
	end
	local over = 0
	for _, r in res.eggs do
		if not PD.addEgg(d, r, res.el) then
			over += 1
		end
	end
	res.over = over
	if res.raid then
		R.Result:FireClient(plr, res)
		push(plr)
		return
	end
	-- ストーリー：★・初回クリアの報酬・実績の数
	if res.story then
		local s = Story.fix(d)
		local before = {}
		for _, a in Story.ACH do
			before[a.id] = Story.done(s, a)
		end
		local k = res.story
		res.best = s.st[k] or 0
		if res.clear then
			if res.best == 0 then
				local C = Story.CH[res.sch]
				local rw = C and C.st[res.sst] and C.st[res.sst].rw
				if rw then
					res.first = rw
					d.coins += rw.coin or 0
					d.gems += rw.gem or 0
					PD.addTix(d, rw.tix)
					if rw.egg then
						PD.addEgg(d, rw.egg, res.el or "Grass")
						PD.startEggs(d)
					end
				end
			end
			if res.stars > res.best then
				s.st[k] = res.stars
			end
			-- 記憶のかけら：章の最後のステージ（章ボス）をクリアすると、その章のかけらが1つもどる（もう一度クリアでも）
			local CH = Story.CH[res.sch]
			local MEM = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Memory).LIST[res.sch]
			local mk = "c" .. tostring(res.sch)
			if CH and MEM and res.sst == #CH.st then
				d.mem = d.mem or {}
				if not d.mem[mk] then
					d.mem[mk] = true
					local rw = MEM.rw
					d.gems += rw.gem or 0
					if rw.mon then
						d.dex[rw.mon] = true
						table.insert(d.mons, { uid = d.nextUid, id = rw.mon, lv = 1, rank = 1 })
						d.nextUid += 1
					end
					if rw.book then
						d.ownBook[rw.book] = true
					end
					d.memNew = res.sch -- 街にもどったら回想を見せる
					res.mem = res.sch
				end
			end
			local sd = Story.CH[res.sch] and Story.CH[res.sch].st[res.sst]
			if sd and sd.after then
				s.read[k .. "a"] = true -- ボスのあとの会話はリザルトの前に見せる
			end
			s.cnt.clears = (s.cnt.clears or 0) + 1
			if res.coop then
				s.cnt.coop = (s.cnt.coop or 0) + 1
			end
			if res.downs == 0 then
				s.cnt["nd" .. k] = 1
			end
			local tm = math.floor(res.time)
			if not s.cnt.best or tm < s.cnt.best then
				s.cnt.best = tm
			end
		end
		s.cnt.elite = (s.cnt.elite or 0) + (res.elites or 0)
		if res.cont then
			s.cnt.cont = (s.cnt.cont or 0) + 1
		end
		res.ach = {}
		for _, a in Story.ACH do
			if not before[a.id] and not s.ach[a.id] and Story.done(s, a) then
				table.insert(res.ach, a.n)
			end
		end
		R.Result:FireClient(plr, res)
		push(plr)
		return
	end
	-- 自己ベスト（ダンジョン×難易度ごとの最高WAVE）
	d.best = d.best or {}
	res.best = d.best[res.bk] or 0
	if res.wave > res.best then
		d.best[res.bk] = res.wave
		res.newBest = true
	end
	Rank.onWave(d, res.bk, res.wave)
	R.Result:FireClient(plr, res)
	push(plr)
end
Battle.send = function(plr: Player, st)
	R.State:FireClient(plr, st)
end

-- 街：みんなの位置を動かして、街にいる人に送る（5回/秒）
local acc = 0
-- ダッシュ：ボタンを1回押すとオン（もう1回でオフ）。オンの間は歩くと1.8倍の速さ。
-- スタミナは歩いてダッシュしている間だけ減り（約4秒で空）、空になると「つかれ」て普通の速さに。
-- ダッシュしていないと1秒後から回復（約3秒で満タン）。満タンに戻ると、オンならまたダッシュ
local DASH = { mul = 1.8, drain = 1 / 4, regen = 1 / 3, wait = 1, F = require(ReplicatedStorage:WaitForChild("Shared").Formulas) } -- F：強化（ダッシュ持久・回復）の倍率
local dash: { [Player]: { on: boolean, st: number, rest: number, tired: boolean, mv: number } } = {}
local function dashOf(plr: Player)
	local s = dash[plr]
	if not s then
		s = { on = false, st = 1, rest = 0, tired = false, mv = 0 }
		dash[plr] = s
	end
	return s
end
R.Dash.OnServerEvent:Connect(function(plr, on)
	dashOf(plr).on = on == true
end)
Players.PlayerRemoving:Connect(function(plr)
	dash[plr] = nil
end)
-- 動いているときに呼ぶ：速さの倍率（呼ばれた＝動いた、としてスタミナを減らす）
local function dashMul(plr: Player): number
	local s = dash[plr]
	if s and s.on and not s.tired and s.st > 0 then
		s.mv = os.clock()
		local up = PD.profiles[plr] and PD.profiles[plr].up
		return DASH.mul + 0.007 * (((up and up.dspd) or 1) - 1) -- アップグレード「ダッシュスピード」：Lv100で約2.5倍
	end
	return 1
end
Battle.speedMul = dashMul
local dashAcc = 0
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	for plr, s in dash do
		if s.on and not s.tired and now - s.mv < 0.2 then
			local up = PD.profiles[plr] and PD.profiles[plr].up
			s.st = math.max(0, s.st - DASH.drain / DASH.F.dashLen(up and up.dlen) * dt)
			s.rest = 0
			if s.st <= 0 then
				s.tired = true
			end
		else
			s.rest += dt
			if s.rest >= DASH.wait then
				local up = PD.profiles[plr] and PD.profiles[plr].up
				s.st = math.min(1, s.st + DASH.regen * DASH.F.dashReg(up and up.dreg) * dt)
				if s.st >= 1 then
					s.tired = false
				end
			end
		end
	end
	dashAcc += dt
	if dashAcc >= 0.15 then
		dashAcc = 0
		for plr, s in dash do
			R.Dash:FireClient(plr, s.on, s.st, s.tired)
		end
	end
end)

-- 街の当たり判定：建物（屋根）と噴水の上には立てない
local GC = require(ReplicatedStorage:WaitForChild("Shared").Config.Game)
local TownMap = require(ReplicatedStorage:WaitForChild("Shared").Config.TownMap)
local FOUNT = Vector2.new(640, 418)
local slideSide = {}
Players.PlayerRemoving:Connect(function(plr)
	slideSide[plr] = nil
end)
local function walkable(q)
	return TownMap.walkable(q.X, q.Y)
end

RunService.Heartbeat:Connect(function(dt)
	for plr, p in townPos do
		local t = townTgt[plr]
		if t and mode[plr] == "town" then
			local v = t - p
			local m = v.Magnitude
			local step = 125 * dt * (if m > 0.5 then dashMul(plr) else 1) -- 街の歩く速さ（80 は遅く感じたので 125）
			local q = if m <= step then t else p + v.Unit * step
			if not walkable(q) then
				-- まわりこむ：目的地の方向から少しずつ角度をずらして、通れる向きへ進む（左右は一度決めたら続ける）
				q = p
				local dir = v.Unit
				-- まず壁ぞいにすべる（横だけ・縦だけ進む）。だめなら角度をずらす
				local sx, sy = p + Vector2.new(dir.X * step, 0), p + Vector2.new(0, dir.Y * step)
				if math.abs(dir.X) > 0.2 and walkable(sx) then
					q = sx
				elseif math.abs(dir.Y) > 0.2 and walkable(sy) then
					q = sy
				end
				local side = slideSide[plr] or 1
				for _, sd in (if q == p then { side, -side } else {}) do
					local ok = false
					for deg = 20, 140, 20 do
						local a = math.rad(deg) * sd
						local c, sn = math.cos(a), math.sin(a)
						local d2 = Vector2.new(dir.X * c - dir.Y * sn, dir.X * sn + dir.Y * c)
						local q2 = p + d2 * math.min(step, m)
						if walkable(q2) then
							q, ok = q2, true
							slideSide[plr] = sd
							break
						end
					end
					if ok then
						break
					end
				end
				if q == p then
					townTgt[plr] = p
				end
			else
				slideSide[plr] = nil
			end
			townPos[plr] = q
		end
	end
	Battle.step(dt)
	Rooms.tick()
	acc += dt
	if acc < 0.1 then -- 街の位置を送る間隔（0.2秒だとカクついて遅れて見えた）
		return
	end
	acc = 0
	local list = {}
	for plr, p in townPos do
		local d = PD.profiles[plr]
		if mode[plr] == "town" and d and not inHome[plr] then
			local pet, ps
			for _, m in d.mons do
				if m.uid == d.party[1] then
					pet, ps = m.id, m.shiny
				end
			end
			table.insert(list, { u = plr.UserId, n = plr.DisplayName, x = math.floor(p.X), y = math.floor(p.Y), av = Battle.avKey(d.av, d.weapon), pet = pet, ps = ps, c = d.cls, bw = Battle.bestWave(d), ti = Story.title(d.title), vip = if type(d.pass) == "table" and d.pass.vip then true else nil, adm = plr:GetAttribute("adm") or nil, st = sitAt[plr] })
		end
	end
	for plr, m in mode do
		if m == "town" then
			R.State:FireClient(plr, { scene = "town", pl = list })
		end
	end
end)

--------------------------------------------------------------------------------
-- 管理者イベント（ゲームの持ち主だけ）。MessagingService で全サーバー同時に
--  ・落とし物：コイン／ダイヤ／虹のたまご を街に降らせる（落ちている数の最大・何分かを決める。拾われたらすぐ補充）
--  ・バフ：経験値2倍／ステータス2倍（攻撃・HP）／コイン2倍（バトルのリザルト）
--  ・拡声器：全員の画面にひとこと
--  ・全ワールドの声：全サーバーのチャットを管理者の画面にだけ流す
local MessagingService = game:GetService("MessagingService")
local TextService = game:GetService("TextService")
local Eggs = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Config.Eggs)
local TOPIC = "mtr_admin"
local CHAT_TOPIC = "mtr_chat"
local SRV = if RunService:IsStudio() then "Studio" else string.upper(string.sub(game.JobId, 1, 4))
-- 持ち主：管理者を追加・削除できる。管理者：イベント・拡声器・全ワールドの声
local function isOwner(plr: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return plr.UserId == game.CreatorId
	end
	local ok, rk = pcall(function()
		return plr:GetRankInGroup(game.CreatorId)
	end)
	return ok and rk >= 255
end
local admins: { [string]: any } = {} -- [ユーザーID] = ユーザー名、または { n = ユーザー名, c = 表示の色 }（DataStore MTR_Admin の "admins"）
local function isAdmin(plr: Player): boolean
	return isOwner(plr) or admins[tostring(plr.UserId)] ~= nil
end
-- 管理者ごとの表示の色（名前・拡声器）。決まった色だけ
local ADM_COL = { "#ffd84a", "#ff6a6a", "#ff9a3d", "#7ae06a", "#6ad0ff", "#d08aff", "#ff9ad8", "#ffffff" }
local function admName(v): string
	return if type(v) == "table" then tostring(v.n or "?") else tostring(v)
end
local function admColOf(plr: Player): string?
	if not isAdmin(plr) then
		return nil
	end
	local v = admins[tostring(plr.UserId)]
	if type(v) == "table" and table.find(ADM_COL, v.c) then
		return v.c
	end
	return ADM_COL[1]
end
local DROP_K = { coin = true, gem = true, egg = true }
local BUFF_K = { exp = true, st = true, coin = true }
local adminStore = game:GetService("DataStoreService"):GetDataStore("MTR_Admin")
-- 管理者の一覧を読みなおす：新しく管理者になった人にはボタンを出し、外れた人からは消す
local function loadAdmins()
	local ok, v = pcall(function()
		return adminStore:GetAsync("admins")
	end)
	if not ok then
		return
	end
	local before = {}
	for _, q in Players:GetPlayers() do
		before[q] = isAdmin(q)
	end
	admins = if type(v) == "table" then v else {}
	for _, q in Players:GetPlayers() do
		local now = isAdmin(q)
		q:SetAttribute("adm", admColOf(q)) -- 名前の横の管理者の札（値は名前の色）
		if now and not before[q] then
			R.Admin:FireClient(q, "ok", isOwner(q))
		elseif before[q] and not now then
			R.Admin:FireClient(q, "revoke")
		end
	end
end
-- 入ってきた人が管理者なら、名前の横に管理者の札（町の一覧の adm）
Players.PlayerAdded:Connect(function(q)
	q:SetAttribute("adm", admColOf(q))
end)
for _, q in Players:GetPlayers() do
	task.spawn(function()
		q:SetAttribute("adm", admColOf(q))
	end)
end
task.spawn(function()
	while true do
		loadAdmins()
		task.wait(120)
	end
end)
local function adminList()
	local l = {}
	for id, v in admins do
		table.insert(l, { id = id, n = admName(v), c = if type(v) == "table" then v.c else nil })
	end
	table.sort(l, function(a, b)
		return a.n < b.n
	end)
	return l
end
-- 立ち上がったとき：続いているバフを読む
task.spawn(function()
	local ok, v = pcall(function()
		return adminStore:GetAsync("buff")
	end)
	if ok and type(v) == "table" then
		local now = os.time()
		for k, t in v do
			if BUFF_K[k] and tonumber(t) and t > now then
				Battle.buff[k] = math.max(Battle.buff[k] or 0, t)
			end
		end
	end
end)
local ELS = { "Fire", "Water", "Grass", "Light", "Dark" }
local rain = nil -- { kinds, max, endT, drops = { [id] = { x, y, k, v } }, nextId, acc }
local rainDirty: { [Player]: boolean } = {}
local eggFullT: { [Player]: number } = {}
local function townPlayers()
	local l = {}
	for q, m in mode do
		if m == "town" then
			table.insert(l, q)
		end
	end
	return l
end
local function rainFire(...)
	for _, q in townPlayers() do
		R.Rain:FireClient(q, ...)
	end
end
-- バフの残り秒（[k] = 秒）
local function buffLeft()
	local o = {}
	local now = os.time()
	for k, t in Battle.buff do
		if t > now then
			o[k] = t - now
		end
	end
	return o
end
local function rainSync(q: Player)
	local o = { buffs = buffLeft() }
	if rain then
		local l = {}
		for id, d in rain.drops do
			table.insert(l, { id, d[1], d[2], d[3] })
		end
		o.kinds = rain.kinds
		o.song = rain.song
		o.sid = rain.sid
		o.left = math.max(0, rain.endT - os.clock())
		o.drops = l
	end
	R.Rain:FireClient(q, "sync", o)
end
local function evStart(cfg)
	local kinds = {}
	for _, k in (type(cfg.drops) == "table" and cfg.drops or {}) do
		if DROP_K[k] and not table.find(kinds, k) then
			table.insert(kinds, k)
		end
	end
	local dur = math.clamp(math.floor((tonumber(cfg.min) or 5) * 60), 30, 86400) -- 予約は最大24時間（ライブの画面は60分まで）
	local mx = math.clamp(math.floor(tonumber(cfg.max) or 100), 1, 200)
	-- 1個あたりの量（決めていないときはランダム：コイン300〜1500・ダイヤ1か5）
	local cv = tonumber(cfg.cv) and math.clamp(math.floor(cfg.cv), 1, 100000) or nil
	local gv = tonumber(cfg.gv) and math.clamp(math.floor(cfg.gv), 1, 100) or nil
	local song = math.clamp(math.floor(tonumber(cfg.song) or 1), 1, 3) -- パーティーの曲の番号（管理者がえらぶ）
	local sid = tonumber(cfg.sid) -- 管理者が入れた曲の ID（あればこちらを流す）
	sid = if sid and sid >= 1 and sid < 1e16 then math.floor(sid) else nil
	local buffs = {}
	for _, k in (type(cfg.buffs) == "table" and cfg.buffs or {}) do
		if BUFF_K[k] then
			Battle.buff[k] = os.time() + dur
			table.insert(buffs, k)
		end
	end
	if #kinds > 0 then
		if rain then
			rain.kinds, rain.max, rain.endT, rain.cv, rain.gv, rain.song, rain.sid = kinds, mx, os.clock() + dur, cv, gv, song, sid
		else
			rain = { kinds = kinds, max = mx, endT = os.clock() + dur, drops = {}, nextId = 0, acc = 0, cv = cv, gv = gv, song = song, sid = sid }
		end
	end
	local o = { kinds = if #kinds > 0 then kinds else nil, left = dur, buffs = buffLeft(), song = song, sid = sid }
	for _, q in Players:GetPlayers() do
		R.Rain:FireClient(q, "start", o)
	end
	print("[MTR] イベント開始", table.concat(kinds, ","), table.concat(buffs, ","), dur, mx)
end
-- イベント中にパーティーの曲だけ変える
local function setSong(sid: number?)
	if not (sid and rain) then
		return
	end
	rain.sid = sid
	for _, q in Players:GetPlayers() do
		R.Rain:FireClient(q, "song", sid)
	end
end
-- いまの落とし物をやめる（バフは時間いっぱいまで残す）
local function stopAll()
	if rain then
		rain.endT = os.clock() - 8
	end
	for _, q in Players:GetPlayers() do
		R.Rain:FireClient(q, "stop")
	end
end
-- 拡声器：who＝見出し（持ち主は「管理者」、付与された人は名前）、id＝アイコンのユーザーID
local function say(text: string, who: string?, id: number?, col: string?)
	for _, q in Players:GetPlayers() do
		R.Admin:FireClient(q, "say", text, who, id, col)
	end
end
local function toAdmins(m)
	for _, q in Players:GetPlayers() do
		if isAdmin(q) then
			R.Admin:FireClient(q, "chat", m)
		end
	end
end
local function publish(topic: string, data, fallback: () -> ())
	local ok = pcall(function()
		MessagingService:PublishAsync(topic, data)
	end)
	if not ok then
		fallback() -- 送れなかったときは、せめてこのサーバーだけ
	end
end
pcall(function()
	MessagingService:SubscribeAsync(TOPIC, function(msg)
		local d = msg.Data
		if type(d) ~= "table" then
			return
		end
		if d.cmd == "ev" then
			evStart(d)
		elseif d.cmd == "stop" then
			stopAll()
		elseif d.cmd == "song" then
			setSong(tonumber(d.sid))
		elseif d.cmd == "admins" then
			loadAdmins()
		elseif d.cmd == "say" and type(d.text) == "string" then
			say(d.text, d.who, tonumber(d.id), if type(d.c) == "string" then d.c else nil)
		end
	end)
end)
pcall(function()
	MessagingService:SubscribeAsync(CHAT_TOPIC, function(msg)
		if type(msg.Data) == "table" then
			toAdmins(msg.Data)
		end
	end)
end)
-- 予約（カレンダー）：管理者が日時を決めて、雨・バフ・BGM・拡声器・プレゼントを自動で行う（SPEC：予約）
-- 予約は DataStore（MTR_Admin の "sched"）に入れる。どのサーバーも15秒ごとに見て、時間になったら自分のサーバーで始める
-- プレゼントは予約の時間内にゲームにいた人（入ってきた人も）に1回だけ。d.gifts[予約のキー]＝受け取った時刻
do
	local Monsters = require(ReplicatedStorage:WaitForChild("Shared").Config.Monsters)
	local SCH_TOPIC = "MTR_Sched"
	local SCHED = {} :: { any }
	local fired: { [string]: boolean } = {}
	local ends = {} :: { { t: number, note: string } } -- 終わりの拡声器（このサーバーで始まりを見た回だけ）
	local TIX_K = { any = true, shinryu = true, xmas = true }
	local EGG_K = { white = true, silver = true, gold = true, red = true, pink = true, rainbow = true }
	local ELS = { "Fire", "Water", "Grass", "Light", "Dark" }
	local function num(v, lo, hi)
		local n = tonumber(v)
		return if n then math.clamp(math.floor(n), lo, hi) else nil
	end
	-- 管理者から来た予約を、決まった形にそろえる（おかしな値は捨てる）
	local function clean(a): any?
		if type(a) ~= "table" then
			return nil
		end
		local t = num(a.t, 1700000000, 2200000000)
		if not t then
			return nil
		end
		local o = {
			id = if type(a.id) == "string" and #a.id <= 24 then a.id else tostring(os.time()) .. "_" .. math.random(1000, 9999),
			t = t,
			min = num(a.min, 1, 1440) or 60,
			rep = a.rep == "day" or nil,
			note = if type(a.note) == "string" then string.sub(a.note, 1, 240) else nil,
			say = a.say == true or nil,
			endNote = if type(a.endNote) == "string" and a.endNote ~= "" then string.sub(a.endNote, 1, 240) else nil, -- 終わりに拡声器で流す
			max = num(a.max, 1, 200),
			cv = num(a.cv, 1, 100000),
			gv = num(a.gv, 1, 100),
			sid = num(a.sid, 1, 1e15),
			drops = {},
			buffs = {},
		}
		for _, k in (type(a.drops) == "table" and a.drops or {}) do
			if DROP_K[k] and not table.find(o.drops, k) then
				table.insert(o.drops, k)
			end
		end
		for _, k in (type(a.buffs) == "table" and a.buffs or {}) do
			if BUFF_K[k] and not table.find(o.buffs, k) then
				table.insert(o.buffs, k)
			end
		end
		local g = type(a.gift) == "table" and a.gift or nil
		if g then
			local gg = { coins = num(g.coins, 0, 10000000), gems = num(g.gems, 0, 100000), tix = {}, eggs = {}, mons = {} }
			for k, v in (type(g.tix) == "table" and g.tix or {}) do
				if TIX_K[k] then
					gg.tix[k] = num(v, 0, 1000)
				end
			end
			for k, v in (type(g.eggs) == "table" and g.eggs or {}) do
				if EGG_K[k] then
					gg.eggs[k] = num(v, 0, 50)
				end
			end
			for _, m in (type(g.mons) == "table" and g.mons or {}) do
				if type(m) == "table" and type(m.id) == "string" and Monsters[m.id] and #gg.mons < 10 then
					table.insert(gg.mons, { id = m.id, shiny = m.shiny == true or nil })
				end
			end
			if (gg.coins or 0) > 0 or (gg.gems or 0) > 0 or next(gg.tix) or next(gg.eggs) or #gg.mons > 0 then
				o.gift = gg
			end
		end
		return o
	end
	-- いまの回（くり返しなら今日の回）の始まりの時刻。範囲外なら nil
	local function activeStart(it, now: number): number?
		if now < it.t then
			return nil
		end
		local st = it.t
		if it.rep then
			st = it.t + math.floor((now - it.t) / 86400) * 86400
		end
		if now < st + it.min * 60 then
			return st
		end
		return nil
	end
	local function load()
		local ok, v = pcall(function()
			return adminStore:GetAsync("sched")
		end)
		if ok then
			SCHED = if type(v) == "table" then v else {}
		end
	end
	-- プレゼントをわたす（1人1回）。わたしたらモーダルを出してもらう
	local function giveGift(plr: Player, it, st: number)
		local d = PD.profiles[plr]
		local g = it.gift
		if not (d and g) then
			return
		end
		local key = it.id .. ":" .. st
		d.gifts = if type(d.gifts) == "table" then d.gifts else {}
		if d.gifts[key] then
			return
		end
		-- 古い記録（40日より前）は消す
		for k, t in d.gifts do
			if type(t) ~= "number" or t < os.time() - 40 * 86400 then
				d.gifts[k] = nil
			end
		end
		d.gifts[key] = os.time()
		d.coins += g.coins or 0
		d.gems += g.gems or 0
		d.tickets = d.tickets or {}
		for k, v in g.tix or {} do
			d.tickets[k] = (d.tickets[k] or 0) + v
		end
		for r, n in g.eggs or {} do
			for _ = 1, n do
				PD.addEgg(d, r, ELS[math.random(1, #ELS)])
			end
		end
		for _, m in g.mons or {} do
			d.dex[m.id] = true
			table.insert(d.mons, { uid = d.nextUid, id = m.id, lv = 1, rank = 1, shiny = m.shiny })
			d.nextUid += 1
		end
		push(plr)
		R.Notice:FireClient(plr, "gift", { note = it.note, gift = g })
	end
	local function tick()
		local now = os.time()
		for i = #ends, 1, -1 do
			local e = ends[i]
			if now >= e.t then
				table.remove(ends, i)
				if now - e.t < 180 then
					say(e.note, "運営")
				end
			end
		end
		for _, it in SCHED do
			local st = activeStart(it, now)
			if st then
				local key = it.id .. ":" .. st
				if not fired[key] then
					fired[key] = true
					local rem = st + it.min * 60 - now
					if #it.drops > 0 or #it.buffs > 0 then
						evStart({ drops = it.drops, buffs = it.buffs, max = it.max, cv = it.cv, gv = it.gv, sid = it.sid, min = rem / 60 })
					end
					-- 拡声器：始まってすぐ（3分以内）だけ。あとから立ったサーバーでは流さない
					if it.say and it.note and now - st < 180 then
						say(it.note, "運営")
					end
					if it.endNote then
						table.insert(ends, { t = st + it.min * 60, note = it.endNote })
					end
				end
				if it.gift then
					for _, q in Players:GetPlayers() do
						giveGift(q, it, st)
					end
				end
			end
		end
	end
	-- 保存する（UpdateAsync）。fn で一覧を変える。終わって7日たった予約（くり返しでないもの）は消す
	local function edit(fn: (list: { any }) -> ())
		local ok = pcall(function()
			adminStore:UpdateAsync("sched", function(old)
				local l = if type(old) == "table" then old else {}
				fn(l)
				local now = os.time()
				for i = #l, 1, -1 do
					local it = l[i]
					if type(it) ~= "table" or (not it.rep and (it.t or 0) + (it.min or 0) * 60 < now - 7 * 86400) then
						table.remove(l, i)
					end
				end
				table.sort(l, function(x, y)
					return x.t < y.t
				end)
				SCHED = l
				return l
			end)
		end)
		if ok then
			pcall(function()
				MessagingService:PublishAsync(SCH_TOPIC, "reload")
			end)
		end
		return ok
	end
	R.Admin.OnServerEvent:Connect(function(plr, cmd, a)
		if not isAdmin(plr) then
			return
		end
		if cmd == "schedList" then
			R.Admin:FireClient(plr, "sched", SCHED, os.time())
		elseif cmd == "schedSave" then
			local it = clean(a)
			if not it then
				R.Admin:FireClient(plr, "msg", "予約の内容がおかしいです")
				return
			end
			task.spawn(function()
				local ok = edit(function(l)
					for i = #l, 1, -1 do
						if type(l[i]) == "table" and l[i].id == it.id then
							table.remove(l, i)
						end
					end
					table.insert(l, it)
				end)
				R.Admin:FireClient(plr, "msg", if ok then "予約を保存しました" else "保存できませんでした（もう一度ためしてね）")
				R.Admin:FireClient(plr, "sched", SCHED, os.time())
			end)
		elseif cmd == "schedDel" and type(a) == "string" then
			task.spawn(function()
				local ok = edit(function(l)
					for i = #l, 1, -1 do
						if type(l[i]) == "table" and l[i].id == a then
							table.remove(l, i)
						end
					end
				end)
				R.Admin:FireClient(plr, "msg", if ok then "予約を消しました" else "消せませんでした（もう一度ためしてね）")
				R.Admin:FireClient(plr, "sched", SCHED, os.time())
			end)
		end
	end)
	pcall(function()
		MessagingService:SubscribeAsync(SCH_TOPIC, function()
			task.spawn(load)
		end)
	end)
	task.spawn(function()
		load()
		local n = 0
		while true do
			pcall(tick)
			task.wait(15)
			n += 1
			if n % 8 == 0 then
				load() -- 2分ごとに読み直す（知らせが届かなかったとき用）
			end
		end
	end)
end
R.Admin.OnServerEvent:Connect(function(plr, cmd, a)
	if not isAdmin(plr) then
		return
	end
	if cmd == "check" then
		-- クライアントの準備ができたら聞いてくる：管理者なら「管理」ボタンを出してもらう（持ち主かどうかも）
		R.Admin:FireClient(plr, "ok", isOwner(plr))
	elseif cmd == "listAdmins" and isOwner(plr) then
		R.Admin:FireClient(plr, "admins", adminList())
	elseif (cmd == "addAdmin" or cmd == "delAdmin") and isOwner(plr) and (type(a) == "string" or type(a) == "number") then
		-- 持ち主だけ：ユーザー名かユーザーIDで追加／IDで削除
		local id, name
		if cmd == "addAdmin" then
			local str = string.gsub(tostring(a), "^%s*@?", "")
			str = string.gsub(str, "%s*$", "")
			local n = tonumber(str)
			local ok = pcall(function()
				if n then
					id = n
					name = Players:GetNameFromUserIdAsync(n)
				else
					id = Players:GetUserIdFromNameAsync(str)
					name = Players:GetNameFromUserIdAsync(id)
				end
			end)
			if not ok or not id or not name then
				R.Admin:FireClient(plr, "msg", "そのユーザーが見つかりません")
				return
			end
		else
			id = tonumber(a)
			if not id then
				return
			end
		end
		local ok = pcall(function()
			adminStore:UpdateAsync("admins", function(old)
				local o = if type(old) == "table" then old else {}
				if cmd == "addAdmin" then
					local was = o[tostring(id)]
					o[tostring(id)] = { n = name, c = if type(was) == "table" then was.c else nil }
				else
					o[tostring(id)] = nil
				end
				return o
			end)
		end)
		if not ok then
			R.Admin:FireClient(plr, "msg", "保存できませんでした。少し待ってもう一度")
			return
		end
		loadAdmins()
		publish(TOPIC, { cmd = "admins" }, function() end)
		R.Admin:FireClient(plr, "admins", adminList())
		R.Admin:FireClient(plr, "msg", if cmd == "addAdmin" then name .. " を管理者にしました" else "管理者から外しました")
	elseif cmd == "admColor" and isOwner(plr) and type(a) == "table" and tonumber(a.id) and table.find(ADM_COL, a.c) then
		-- 持ち主だけ：管理者の表示の色を変える
		local key = tostring(tonumber(a.id))
		local ok = pcall(function()
			adminStore:UpdateAsync("admins", function(old)
				local o = if type(old) == "table" then old else {}
				local v = o[key]
				if v == nil then
					return nil
				end
				o[key] = { n = admName(v), c = a.c }
				return o
			end)
		end)
		if not ok then
			R.Admin:FireClient(plr, "msg", "保存できませんでした。少し待ってもう一度")
			return
		end
		loadAdmins()
		publish(TOPIC, { cmd = "admins" }, function() end)
		R.Admin:FireClient(plr, "admins", adminList())
	elseif cmd == "ev" and type(a) == "table" then
		local data = { cmd = "ev", drops = a.drops, buffs = a.buffs, max = a.max, min = a.min, cv = a.cv, gv = a.gv, song = a.song, sid = a.sid }
		-- バフは DataStore にも残す：あとから立ったサーバーも、時間いっぱいまで同じバフ
		if type(a.buffs) == "table" and #a.buffs > 0 then
			local dur = math.clamp(math.floor((tonumber(a.min) or 5) * 60), 30, 3600)
			task.spawn(function()
				pcall(function()
					adminStore:UpdateAsync("buff", function(old)
						local o = {}
						local now = os.time()
						for k, t in (type(old) == "table" and old or {}) do
							if BUFF_K[k] and tonumber(t) and t > now then
								o[k] = t
							end
						end
						for _, k in a.buffs do
							if BUFF_K[k] then
								o[k] = now + dur
							end
						end
						return o
					end)
				end)
			end)
		end
		publish(TOPIC, data, function()
			evStart(data)
		end)
	elseif cmd == "stop" then
		publish(TOPIC, { cmd = "stop" }, stopAll)
	elseif cmd == "song" and tonumber(a) then
		-- イベント中にパーティーの曲だけ変える（全サーバー）
		local sid = math.floor(tonumber(a) :: number)
		if sid >= 1 and sid < 1e16 then
			publish(TOPIC, { cmd = "song", sid = sid }, function()
				setSong(sid)
			end)
		end
	elseif cmd == "say" and type(a) == "string" then
		local raw = string.sub(a, 1, 120)
		if raw:match("^%s*$") then
			return
		end
		-- みんなに見せる文字は Roblox のフィルターを通す（決まり）
		local ok, text = pcall(function()
			return TextService:FilterStringAsync(raw, plr.UserId):GetNonChatStringForBroadcastAsync()
		end)
		if ok and type(text) == "string" then
			local who = if isOwner(plr) then "管理者" else plr.DisplayName
			local col = admColOf(plr)
			publish(TOPIC, { cmd = "say", text = text, who = who, id = plr.UserId, c = col }, function()
				say(text, who, plr.UserId, col)
			end)
		end
	end
end)
R.Rain.OnServerEvent:Connect(function(plr, cmd)
	if cmd == "sync" then
		rainSync(plr)
	end
end)
-- 全ワールドの声：チャットをフィルターに通して全サーバーの管理者へ（1分に100件まで）
local chatN, chatT = 0, 0
local function hookChat(plr: Player)
	plr.Chatted:Connect(function(msg)
		local now = os.clock()
		if now - chatT > 60 then
			chatN, chatT = 0, now
		end
		chatN += 1
		if chatN > 100 then
			return
		end
		local ok, text = pcall(function()
			return TextService:FilterStringAsync(string.sub(msg, 1, 200), plr.UserId):GetNonChatStringForBroadcastAsync()
		end)
		if not ok or type(text) ~= "string" then
			return
		end
		local m = { s = SRV, n = plr.DisplayName, u = plr.Name, t = text, sc = mode[plr] or "" }
		publish(CHAT_TOPIC, m, function()
			toAdmins(m)
		end)
	end)
end
Players.PlayerAdded:Connect(hookChat)
for _, q in Players:GetPlayers() do
	hookChat(q)
end
Players.PlayerRemoving:Connect(function(plr)
	rainDirty[plr] = nil
	eggFullT[plr] = nil
end)
local function rainSpot(): Vector2?
	for _ = 1, 12 do
		local q = Vector2.new(rng:NextNumber(60, 1240), rng:NextNumber(250, 650))
		if walkable(q) then
			return q
		end
	end
	return nil
end
local function pickKind(kinds): string
	-- たまごはほかと一緒のときは少なめ
	if #kinds > 1 and table.find(kinds, "egg") then
		if rng:NextNumber() < 0.06 then
			return "egg"
		end
		local l = {}
		for _, k in kinds do
			if k ~= "egg" then
				table.insert(l, k)
			end
		end
		return l[rng:NextInteger(1, #l)]
	end
	return kinds[rng:NextInteger(1, #kinds)]
end
local pushAcc = 0
RunService.Heartbeat:Connect(function(dt)
	if not rain then
		return
	end
	local now = os.clock()
	local live = now < rain.endT
	-- 落とす：落ちているのが max こになるまで、0.15秒ごとに少しずつ（拾われたらすぐ補充）
	rain.acc += dt
	if live and rain.acc >= 0.15 then
		rain.acc = 0
		local n = 0
		for _ in rain.drops do
			n += 1
		end
		local add = {}
		for _ = 1, 4 do
			if n >= rain.max then
				break
			end
			local q = rainSpot()
			if q then
				local kk = pickKind(rain.kinds)
				local v = if kk == "gem" then (rain.gv or (if rng:NextNumber() < 0.1 then 5 else 1)) elseif kk == "egg" then 1 else (rain.cv or rng:NextInteger(3, 15) * 100)
				rain.nextId += 1
				rain.drops[rain.nextId] = { math.floor(q.X), math.floor(q.Y), kk, v }
				table.insert(add, { rain.nextId, math.floor(q.X), math.floor(q.Y), kk })
				n += 1
			end
		end
		if #add > 0 then
			rainFire("drop", add)
		end
	end
	-- 拾う：街にいる人の足もと（32px 以内）
	for _, q in townPlayers() do
		local p = townPos[q]
		local d = PD.profiles[q]
		if p and d then
			for id, dr in rain.drops do
				if math.abs(dr[1] - p.X) < 32 and math.abs(dr[2] - p.Y) < 32 then
					local ok = true
					if dr[3] == "egg" then
						if #(d.eggs or {}) >= Eggs.cap(d) then
							ok = false
							if now - (eggFullT[q] or 0) > 5 then
								eggFullT[q] = now
								R.Rain:FireClient(q, "eggfull")
							end
						else
							PD.addEgg(d, "rainbow", ELS[rng:NextInteger(1, #ELS)])
						end
					elseif dr[3] == "gem" then
						d.gems += dr[4]
					else
						d.coins += dr[4]
					end
					if ok then
						rain.drops[id] = nil
						rainDirty[q] = true
						rainFire("take", id, q.UserId, dr[3], dr[4])
					end
				end
			end
		end
	end
	-- 拾ったぶんの表示は1秒にいっぺん送る
	pushAcc += dt
	if pushAcc >= 1 then
		pushAcc = 0
		for q in rainDirty do
			push(q)
		end
		table.clear(rainDirty)
	end
	-- 終わり：やんで8秒たったら残りは消える
	if not live and now > rain.endT + 8 then
		for q in rainDirty do
			push(q)
		end
		table.clear(rainDirty)
		rain = nil
		rainFire("end")
	end
end)

for _, plr in Players:GetPlayers() do
	if not mode[plr] then
		task.spawn(onJoin, plr)
	end
end
print("[MTR] サーバー起動")
