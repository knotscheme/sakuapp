--!strict
-- 灯ノ里：みんなが集まる場所。戦いは無く、門から狩りへ送り出す
local Players, RS, Run, Http = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("HttpService")
local Shared = RS.Shared
local C, V, Stage, Raid = require(Shared.Config), require(Shared.Village) :: any, require(Shared.Stage), require(Shared.Raid)
local M = C.M
local Shiai = require(Shared.Shiai) :: any
Shiai.lay(V)
local Sato: any = (C :: any).tou and require(Shared.TouSato) or nil -- 百灯の塔。ほかの物より先に、場所を空ける
if Sato then Sato.lay(V) end
local Omen = require(game:GetService("ReplicatedStorage").Shared.Omen) :: any
Omen.lay(V)
local Body, Travel, Save, Back = require(script.Parent.Body), require(script.Parent.Travel), require(script.Parent.Save), require(script.Parent.Back)
local Banzuke, Ban = require(script.Parent.Banzuke), require(game:GetService("ReplicatedStorage").Shared.Ban) :: any
return function(Act: RemoteEvent, Fx: RemoteEvent, State: Instance, World: any)
	local rng = Random.new()
	local GROUP = C.group
	local folk: { [Player]: { ready: boolean, at: number, forged: number?, gift: number?, girl: number?, ido: number?, irai: number? } } = {}
	local Girl, Ido, Irai = require(Shared.Girl), require(Shared.Ido), require(Shared.Irai) :: any
	local home: any = (C :: any).yo1 and (require(Shared.Stage22) :: any).pt or nil -- 陽子編のホーム（霧の校舎）
	local function spot(school: boolean?): CFrame
		if school and home then return CFrame.new(World.at(rng:NextNumber(-1, 1), rng:NextNumber(409, 411), 0) + Vector3.new(0, 2.9, 0)) end -- 廊下。昇降口の方を向く
		return CFrame.new(World.at(V.spawn[1] + rng:NextNumber(-1.6, 1.6), V.spawn[2] + rng:NextNumber(-1.6, 1.6), 0) + Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, 0) -- 門の方を向く
	end
	local function rootOf(p: Player): BasePart?
		local c = p.Character
		return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	local RAID = Stage.key(Stage.raid) -- 催しの討伐も、章と同じ門出の仕組みを通る
	local drums: { any } = {}
	for _, l in (V :: any).list do if l[1] == "Taiko" then table.insert(drums, { l[2], l[3] }) end end
	local function near(p: Player, a: { number }, b: { number }?, m: number): boolean -- 里の場所か、校舎の同じ役目の場所のそばにいるか
		local r = rootOf(p)
		if not r then return false end
		local q = Vector3.new(r.Position.X, 0, r.Position.Z)
		return (q - World.at(a[1], a[2], 0)).Magnitude <= m * M or b ~= nil and (q - World.at(b[1], b[2], 0)).Magnitude <= m * M
	end
	local function known(ch: any): boolean return ch == RAID or home ~= nil and table.find(Stage.yoko, Stage.of(ch)) ~= nil and Stage.key(Stage.of(ch)) == ch or table.find(Stage.ids, ch) ~= nil end
	local function join(p: Player)
		if folk[p] then return end
		folk[p] = { ready = false, at = 0 }
		local from = Travel.data(p)
		local w = from.won
		if from.home then Back.clear({ p.UserId }) -- 自分で帰ってきた
		else task.spawn(function() -- 落ちて、入り直した。続きがあれば、知らせる
			local rec = Back.of(p.UserId)
			if rec and folk[p] and known(rec.ch) then p:SetAttribute("Back", Stage.of(rec.ch)) end
		end) end
		if typeof(w) == "string" and (known(w) or w == "jo") then p:SetAttribute("Won", w) end -- 章を終えて帰ってきた
		Save.load(p)
		Body(p, spot(w ~= nil and Stage.isYoko(Stage.of(w))), false) -- 陽子編から帰ると、校舎に立つ
	end
	local function toGate(p: Player, ch: string?): number -- 門までの遠さ。討伐へは、祭り場の大鳥居からも発てる
		local r = rootOf(p)
		if not r then return 1e9 end
		local q = Vector3.new(r.Position.X, 0, r.Position.Z)
		local d = (q - World.at(V.gate[1], V.gate[2], 0)).Magnitude / M
		if home and ch ~= RAID then d = math.min(d, (q - World.at(home.to[1], home.to[2], 0)).Magnitude / M) end -- 校舎の昇降口
		return ch == RAID and math.min(d, (q - World.at(V.raid.gate[1], V.raid.gate[2], 0)).Magnitude / M) or d
	end
	local function top(ch: string): number return ch == RAID and Raid.party or C.village.party end -- 一緒に行ける人数

	-- 門：一人で行くか、部屋を作って四人まで集まる。先頭が親。みんなの準備がそろうと、親が出発できる
	type Room = { id: number, ch: string, lv: number, list: { Player }, ok: { [Player]: boolean }, out: { [number]: boolean } }
	local rooms: { Room }, serial = {}, 0
	local function show()
		local t = {}
		for i, q in rooms do
			local l, ok = {}, {}
			for k, p in q.list do l[k], ok[k] = p.UserId, q.ok[p] == true end
			t[i] = { id = q.id, ch = q.ch, lv = q.lv, list = l, ok = ok }
		end
		State:SetAttribute("Rooms", #t == 0 and "" or Http:JSONEncode(t))
	end
	local function roomOf(p: Player): Room? for _, q in rooms do if table.find(q.list, p) then return q end end return nil end
	local function close(q: Room) local i = table.find(rooms, q); if i then table.remove(rooms, i) end end
	local function drop(p: Player)
		local q = roomOf(p)
		if not q then return end
		table.remove(q.list, table.find(q.list, p) :: number) -- 親が抜けたら、次に来た人が親になる
		q.ok[p] = nil
		if #q.list == 0 then close(q) end
		show()
	end
	local function open(p: Player, ch: string): boolean
		if ch == RAID then return Raid.open(workspace:GetServerTimeNow()) and (p:GetAttribute("Admin") == true or Raid.may(p:GetAttribute("Cleared"))) end
		return Stage.open(Stage.of(ch), p:GetAttribute("Cleared"), p:GetAttribute("Admin"))
	end
	local function leave(list: { Player }, ch: string, lv: number)
		for _, p in list do p:SetAttribute("Going", true) end
		task.delay(1.6, function() Travel.hunt(list, ch, lv) end) -- 見送りの声と、幕が下りる間
	end
	local function tell(p: Player, s: string) Fx:FireClient(p, "tell", s) end
	local quit = require(script.Parent.Trade)(Act, Fx, rootOf)
	local yield: (Player) -> () = (C :: any).duel and (require(script.Parent.Duel) :: any)(Act, Fx, State, World, rootOf) or function() end
	Act.OnServerEvent:Connect(function(p, name, what, id, deep)
		local f = folk[p]
		if not f then return end
		if (name == "forge" or name == "equip" or name == "yado") and typeof(what) == "string" and typeof(id) == "string" and #id < 24 then
			local now = os.clock()
			if now - (f.forged or 0) < 0.3 then return end
			f.forged = now
			if name == "equip" then Save.equip(p, what, id) return end
			if name == "yado" then Save.yado(p, what, id) return end
			if not near(p, V.npc.rokurota, home and home.kaji, 8) then return end
			local got, lv = Save.forge(p, what, id)
			Fx:FireClient(p, "forged", got, lv)
			return
		end
		if name == "taiko" and typeof(what) == "number" and (id == "L" or id == "R") then -- 祭り場の太鼓：ほかの人にも見せる
			local now, d = os.clock(), drums[what]
			if not d or now - (f.taiko or -9) < 0.15 or not near(p, d, nil, 3.2) then return end
			f.taiko = now
			for _, q in Players:GetPlayers() do if q ~= p then Fx:FireClient(q, "taiko", p, what, id) end end
			return
		end
		if name == "tou" and Sato and typeof(what) == "string" then -- 百灯の塔：設定と、登る
			if what == "set" and typeof(id) == "string" then Save.touSet(p, id)
			elseif what == "shin" and typeof(id) == "string" and #id < 24 then -- 巫女が、伝説の刀を打つ
				local now = os.clock()
				if now - (f.forged or 0) < 0.3 or not near(p, Sato.ask, nil, 8) then return end
				f.forged = now
				Fx:FireClient(p, "shin", Save.shin(p, id) and id or nil)
			elseif what == "go" and f.ready and not p:GetAttribute("Going") and near(p, Sato.door, nil, 8) and Stage.open(Stage.tou, p:GetAttribute("Cleared"), p:GetAttribute("Admin")) then
				drop(p)
				leave({ p }, "tou", 1)
			end
			return
		end
		if name == "jo" then -- 序章へ。初めての人は、始まりの映像の後に。ほかの人は、書き物から
			if not (C :: any).jo or p:GetAttribute("Going") or roomOf(p) then return end
			p:SetAttribute("Going", true)
			task.spawn(Travel.hunt, { p }, "jo", 1)
			return
		end
		if (name == "ban" or name == "zeni") and not C.zeni then return end
		if name == "ban" and typeof(what) == "string" then -- 番付を見る
			local now = os.clock()
			if now - (f.ban or -9) < 0.25 or not Ban.read(what) then return end
			f.ban = now
			local rows = Banzuke.list(what)
			if rows then
				local rank: number? = nil
				for i, q in rows do if q[1] == p.UserId then rank = i end end
				Save.kurai(p, what, rank)
			end
			if p.Parent then Fx:FireClient(p, "ban", what, rows, Save.mine(p, what)) end
			return
		end
		if name == "zeni" and typeof(what) == "string" and typeof(id) == "string" and #id < 24 and typeof(deep) == "number" then -- 銭丸の店
			local now = os.clock()
			if now - (f.zeni or -9) < 0.12 or what ~= "suji" and not near(p, V.npc.zenimaru, nil, 9) then return end -- 太刀筋の色は、身支度からも替えられる
			f.zeni = now
			Fx:FireClient(p, "zeni", what, Save.shop(p, what, id, deep))
			return
		end
		if name == "omen" and typeof(what) == "string" and typeof(id) == "string" and #id < 24 then -- お面屋。買うのは店の前だけ、着け替えはどこでも
			local now = os.clock()
			if not Omen.on or now - (f.omen or -9) < 0.12 or what == "buy" and not near(p, V.npc.menya, nil, 9) then return end
			f.omen = now
			Fx:FireClient(p, "omen", what, Save.omen(p, what, id), id)
			return
		end
		if name == "gift" then -- 開発者：コミュニティに入っている人へ、結灯を一本
			local now = os.clock()
			if now - (f.gift or -9) < 2 then return end
			f.gift = now
			local r = rootOf(p)
			if not r or (Vector3.new(r.Position.X, 0, r.Position.Z) - World.at(V.npc.kaihatsu[1], V.npc.kaihatsu[2], 0)).Magnitude > 8 * M then return end
			local ok, mine = pcall(function() return p:IsInGroup(GROUP) end)
			if ok and not mine then -- 入ったばかりの人は、聞き直さないと分からない
				local ok2, l = pcall(function() return game:GetService("GroupService"):GetGroupsAsync(p.UserId) end)
				if ok2 then for _, g in l do if g.Id == GROUP then mine = true end end end
			end
			if not p.Parent then return end
			if not ok then Fx:FireClient(p, "gift", "fail") return end
			if not mine then Fx:FireClient(p, "gift", "need") return end
			if Save.gift(p, "yuibi") then Fx:FireClient(p, "forged", "yuibi", 0) end
			return
		end
		if name == "girl" then -- 花の着物の女の子：十五分に一度、拾った物を一つ
			local now = os.clock()
			if now - (f.girl or -9) < 0.5 then return end
			f.girl = now
			local r = rootOf(p)
			if not r then return end
			local o = World.at(0, 0, 0)
			if Girl.far(-(r.Position.X - o.X) / M, (r.Position.Z - o.Z) / M) > 6 then return end
			local left = Save.girl(p, os.time())
			if left > 0 then Fx:FireClient(p, "girl", "wait", left) return end
			local k, n = Girl.pick(rng, Stage.done(p:GetAttribute("Cleared")))
			Save.give(p, { [k] = n })
			task.spawn(Save.flush, p)
			Fx:FireClient(p, "girl", k, n)
			return
		end
		if name == "ido" then -- 井戸：一日に一度、思い出の品を一つ
			local now = os.clock()
			if now - (f.ido or -9) < 0.5 then return end
			f.ido = now
			local r = rootOf(p)
			if not r or (Vector3.new(r.Position.X, 0, r.Position.Z) - World.at(Ido.at[1], Ido.at[2], 0)).Magnitude > Ido.reach * M then return end
			local k, n = Save.ido(p, os.time(), rng)
			Fx:FireClient(p, "ido", k or "wait", n)
			return
		end
		if name == "irai" and typeof(id) == "number" then -- 依頼板：見る・礼を受け取る
			local now = os.clock()
			if now - (f.irai or -9) < 0.3 then return end
			f.irai = now
			if what == "look" then Save.board(p) return end
			if what ~= "take" or not near(p, V.board, home and home.kei, Irai.reach) then return end
			local got = Save.claim(p, id)
			if got then Fx:FireClient(p, "irai", id, got) end
			return
		end
		if name == "tomo" and typeof(what) == "string" and typeof(id) == "string" and #id < 24 then
			local now = os.clock()
			if now - (f.tomo or -9) < 0.25 then return end
			f.tomo = now
			Save.tomo(p, what, id)
			return
		end
		if name == "tell" and (what == "sayo_told" or what == "sayo_kept") then -- 六郎太に、告げたか、黙っていたか
			local l = string.split(p:GetAttribute("Cleared") or "", ",")
			if table.find(l, Stage.ids[3]) and not table.find(l, "sayo_told") and not table.find(l, "sayo_kept") then Save.win(p, what) end
			return
		end
		if name == "tell" and (what == "kinu_told" or what == "kinu_kept") then -- 糸乃に、すべて告げたか、鶴のことだけか
			local l = string.split(p:GetAttribute("Cleared") or "", ",")
			if table.find(l, Stage.ids[4]) and not table.find(l, "kinu_told") and not table.find(l, "kinu_kept") then Save.win(p, what) end
			return
		end
		if name == "film" then if typeof(what) == "number" and what % 1 == 0 and (what >= 1 and what <= Stage.last or Stage.isYoko(what) and Stage.name[what]) then task.spawn(World.film, what) end return end
		if name == "ready" then
			if f.ready then return end
			f.ready = true
			local r = rootOf(p)
			if r then r.Anchored = false; pcall(function() r:SetNetworkOwner(p) end) end
		elseif name == "gate" and typeof(what) == "string" then
			local now = os.clock()
			if not f.ready or now - f.at < 0.15 or p:GetAttribute("Going") then return end
			f.at = now
			local mine = roomOf(p)
			if what == "back" then
				if not p:GetAttribute("Back") then return end
				p:SetAttribute("Going", true)
				local rec = Back.of(p.UserId)
				if not rec then
					p:SetAttribute("Back", nil); p:SetAttribute("Going", nil)
					tell(p, "あの狩りは、もう終わってしまった")
					return
				end
				drop(p)
				task.delay(1.6, function()
					if not Travel.back(p, rec) and p.Parent then p:SetAttribute("Back", nil); Back.clear({ p.UserId }) end
				end)
				return
			end
			if what == "solo" or what == "make" then
				local ch = typeof(id) == "string" and known(id) and id or Stage.ids[1]
				local lv = typeof(deep) == "number" and C.level[deep] and deep or 1
				if toGate(p, ch) > C.village.near or not open(p, ch) then return end
				drop(p)
				if what == "solo" then leave({ p }, ch, lv) return end
				serial += 1
				table.insert(rooms, { id = serial, ch = ch, lv = lv, list = { p }, ok = {}, out = {} })
				show()
			elseif what == "join" then
				if mine then return end
				for _, q in rooms do
					if q.id ~= id then continue end
					if toGate(p, q.ch) > C.village.near then return end
					if q.out[p.UserId] then tell(p, "この部屋には、もう入れない") return end
					if #q.list >= top(q.ch) then tell(p, "部屋は、もういっぱいだ") return end
					if not open(p, q.ch) then tell(p, q.ch == RAID and "討伐へは、第一章を終えてから" or "その章へは、前の章を終えてから") return end
					table.insert(q.list, p)
					show()
					return
				end
				tell(p, "その部屋は、もう出発した")
			elseif mine and what == "leave" then drop(p)
			elseif mine and what == "ok" then mine.ok[p] = id == true; show()
			elseif mine and what == "kick" and mine.list[1] == p and typeof(id) == "number" then -- 親だけが、外せる
				for _, q in mine.list do if q ~= p and q.UserId == id then mine.out[id] = true; drop(q); tell(q, "部屋から外された") return end end
			elseif mine and what == "go" and mine.list[1] == p then
				for i, q in mine.list do if i > 1 and not mine.ok[q] then tell(p, "まだ、準備のできていない仲間がいる") return end end
				close(mine)
				show()
				leave(mine.list, mine.ch, mine.lv)
			end
		end
	end)
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do task.spawn(join, p) end
	Players.PlayerRemoving:Connect(function(p) folk[p] = nil; drop(p); quit(p); yield(p); Save.leave(p) end)
	State:SetAttribute("Phase", "village")
	show()
	Run.Heartbeat:Connect(function()
		for p in folk do
			local r = rootOf(p)
			if (r and r.Position.Y < -15) or (p.Character and not r) then Body(p, spot(), folk[p].ready) end
		end
	end)
end
