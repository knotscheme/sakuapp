--!strict
-- 灯ノ里：みんなが集まる場所。戦いは無く、門から狩りへ送り出す
local Players, RS, Run = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("RunService")
local Shared = RS.Shared
local C, V, Stage = require(Shared.Config), require(Shared.Village), require(Shared.Stage)
local M = C.M
local Body, Travel, Save = require(script.Parent.Body), require(script.Parent.Travel), require(script.Parent.Save)
return function(Act: RemoteEvent, Fx: RemoteEvent, State: Instance, World: any)
	local rng = Random.new()
	local folk: { [Player]: { ready: boolean, at: number, forged: number? } } = {}
	local function spot(): CFrame
		return CFrame.new(World.at(V.spawn[1] + rng:NextNumber(-1.6, 1.6), V.spawn[2] + rng:NextNumber(-1.6, 1.6), 0) + Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, 0) -- 門の方を向く
	end
	local function rootOf(p: Player): BasePart?
		local c = p.Character
		return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	end
	local function join(p: Player)
		if folk[p] then return end
		folk[p] = { ready = false, at = 0 }
		local w = Travel.data(p).won
		if typeof(w) == "string" and table.find(Stage.ids, w) then p:SetAttribute("Won", w) end -- 章を終えて帰ってきた
		Save.load(p)
		Body(p, spot(), false)
	end
	local function toGate(p: Player): number
		local r = rootOf(p)
		return r and (Vector3.new(r.Position.X, 0, r.Position.Z) - World.at(V.gate[1], V.gate[2], 0)).Magnitude / M or 1e9
	end

	-- 門：一人で行くか、四人まで待って一緒に出る
	local party: { list: { Player }, at: number, ch: string }? = nil
	local function show()
		local names = {}
		if party then for _, p in party.list do table.insert(names, tostring(p.UserId)) end end
		State:SetAttribute("Party", table.concat(names, ","))
		State:SetAttribute("PartyAt", party and party.at or 0)
		State:SetAttribute("PartyCh", party and party.ch or "")
	end
	local function drop(p: Player)
		if not party then return end
		local i = table.find(party.list, p)
		if not i then return end
		table.remove(party.list, i)
		if #party.list == 0 then party = nil end
		show()
	end
	local function open(p: Player, ch: string): boolean return Stage.open(Stage.of(ch), p:GetAttribute("Cleared"), p:GetAttribute("Admin")) end
	local function leave(list: { Player }, ch: string)
		for _, p in list do p:SetAttribute("Going", true) end
		task.delay(1.6, function() Travel.hunt(list, ch) end) -- 見送りの声と、幕が下りる間
	end
	local function start()
		local q = party
		party = nil
		show()
		if not q then return end
		local list = {}
		for _, p in q.list do if folk[p] and toGate(p) < C.village.near then table.insert(list, p) elseif folk[p] then Fx:FireClient(p, "tell", "門から離れていたので、出発を見送った") end end
		if #list > 0 then leave(list, q.ch) end
	end
	Act.OnServerEvent:Connect(function(p, name, what, id)
		local f = folk[p]
		if not f then return end
		if (name == "forge" or name == "equip") and typeof(what) == "string" and typeof(id) == "string" and #id < 24 then
			local now = os.clock()
			if now - (f.forged or 0) < 0.3 then return end
			f.forged = now
			if name == "equip" then Save.equip(p, what, id) return end
			local r = rootOf(p)
			if not r or (Vector3.new(r.Position.X, 0, r.Position.Z) - World.at(V.npc.rokurota[1], V.npc.rokurota[2], 0)).Magnitude > 8 * M then return end
			local got, lv = Save.forge(p, what, id)
			Fx:FireClient(p, "forged", got, lv)
			return
		end
		if name == "tell" and (what == "sayo_told" or what == "sayo_kept") then -- 六郎太に、告げたか、黙っていたか
			local l = string.split(p:GetAttribute("Cleared") or "", ",")
			if table.find(l, Stage.ids[3]) and not table.find(l, "sayo_told") and not table.find(l, "sayo_kept") then Save.win(p, what) end
			return
		end
		if name == "ready" then
			if f.ready then return end
			f.ready = true
			local r = rootOf(p)
			if r then r.Anchored = false; pcall(function() r:SetNetworkOwner(p) end) end
		elseif name == "gate" and typeof(what) == "string" then
			local now = os.clock()
			if not f.ready or now - f.at < 0.25 or p:GetAttribute("Going") or toGate(p) > C.village.near then return end
			f.at = now
			local mine = party ~= nil and table.find(party.list, p) ~= nil
			local ch = typeof(id) == "string" and table.find(Stage.ids, id) and id or Stage.ids[1]
			if what == "solo" then
				if not open(p, ch) then return end
				drop(p); leave({ p }, ch)
			elseif what == "join" and not mine then
				if party then ch = (party :: any).ch end
				if not open(p, ch) then Fx:FireClient(p, "tell", "その章へは、前の章を終えてから") return end
				if not party then party = { list = {}, at = workspace:GetServerTimeNow() + C.village.wait, ch = ch } end
				local q = party :: any
				table.insert(q.list, p)
				show()
				if #q.list >= C.village.party then start() end
			elseif what == "leave" and mine then drop(p)
			elseif what == "now" and mine then start() end
		end
	end)
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do task.spawn(join, p) end
	Players.PlayerRemoving:Connect(function(p) folk[p] = nil; drop(p); Save.leave(p) end)
	State:SetAttribute("Phase", "village")
	show()
	Run.Heartbeat:Connect(function()
		if party and workspace:GetServerTimeNow() >= party.at then start() end
		for p in folk do
			local r = rootOf(p)
			if (r and r.Position.Y < -15) or (p.Character and not r) then Body(p, spot(), folk[p].ready) end
		end
	end)
end
