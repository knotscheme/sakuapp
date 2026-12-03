-- サーバーの入口：リモートを作り、セーブ・街・バトル・たまごを動かす
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

Players.CharacterAutoLoads = false -- 3Dのキャラは出さない（2DのUIだけのゲーム）

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Eggs = require(Shared.Config.Eggs)
local Monsters = require(Shared.Config.Monsters)
local F = require(Shared.Formulas)
local PD = require(script.PlayerData)
local Battle = require(script.Battle)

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
	Profile = ev("Profile"), -- サーバー→クライアント：自分のデータ
	Move = ev("Move"), -- クライアント→サーバー：行き先
	Focus = ev("Focus"), -- クライアント→サーバー：狙う敵
	Sortie = ev("Sortie"), -- 出撃
	ReturnTown = ev("ReturnTown"), -- 街へ戻る
	State = ev("State"), -- サーバー→クライアント：みんなの位置・HP など
	Result = ev("Result"), -- サーバー→クライアント：リザルト
	Hatch = fn("Hatch"), -- 孵す（結果を返す）
}
folder.Parent = ReplicatedStorage

local rng = Random.new()
local mode: { [Player]: string } = {} -- "town" | "battle"
local townPos: { [Player]: Vector2 } = {}
local townTgt: { [Player]: Vector2 } = {}
local lastMove: { [Player]: number } = {}

local function push(plr: Player)
	local d = PD.profiles[plr]
	if d then
		R.Profile:FireClient(plr, d, os.time(), PD.canSave[plr])
	end
end

local function onJoin(plr: Player)
	local d = PD.load(plr)
	PD.startEggs(d)
	mode[plr] = "town"
	townPos[plr] = Vector2.new(640 + rng:NextInteger(-40, 40), 470)
	townTgt[plr] = townPos[plr]
	push(plr)
end
Players.PlayerAdded:Connect(onJoin)

Players.PlayerRemoving:Connect(function(plr)
	Battle.leave(plr)
	PD.save(plr)
	PD.profiles[plr] = nil
	mode[plr], townPos[plr], townTgt[plr], lastMove[plr] = nil, nil, nil, nil
end)

game:BindToClose(function()
	for _, plr in Players:GetPlayers() do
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

-- 行き先（連打を間引く）
R.Move.OnServerEvent:Connect(function(plr, x, y)
	if typeof(x) ~= "number" or typeof(y) ~= "number" or x ~= x or y ~= y then
		return
	end
	local now = os.clock()
	if lastMove[plr] and now - lastMove[plr] < 0.05 then
		return
	end
	lastMove[plr] = now
	if mode[plr] == "town" then
		townTgt[plr] = Vector2.new(math.clamp(x, 40, 1240), math.clamp(y, 120, 690))
	elseif mode[plr] == "battle" then
		Battle.move(plr, x, y)
	end
end)

R.Focus.OnServerEvent:Connect(function(plr, id)
	if mode[plr] == "battle" and typeof(id) == "number" then
		Battle.focus(plr, id)
	end
end)

R.Sortie.OnServerEvent:Connect(function(plr)
	if mode[plr] ~= "town" or not PD.profiles[plr] then
		return
	end
	mode[plr] = "battle"
	Battle.join(plr, PD.profiles[plr])
end)

R.ReturnTown.OnServerEvent:Connect(function(plr)
	if mode[plr] ~= "battle" then
		return
	end
	Battle.leave(plr)
	mode[plr] = "town"
	townPos[plr] = Vector2.new(640, 200)
	townTgt[plr] = townPos[plr]
	push(plr)
end)

-- バトルが終わったら報酬を入れてリザルトを送る
Battle.onFinish = function(plr: Player, res)
	local d = PD.profiles[plr]
	if not d then
		return
	end
	d.coins += res.coins
	PD.addExp(d, res.exp)
	local got = {}
	for _, r in res.eggs do
		PD.addEgg(d, r, res.el)
		table.insert(got, r)
	end
	R.Result:FireClient(plr, res)
	push(plr)
end
Battle.send = function(plr: Player, st)
	R.State:FireClient(plr, st)
end

-- 孵す（useGem＝ジェムで今すぐ）
R.Hatch.OnServerInvoke = function(plr, uid, useGem)
	local d = PD.profiles[plr]
	if not d or typeof(uid) ~= "number" then
		return nil
	end
	local idx
	for i, e in d.eggs do
		if e.uid == uid then
			idx = i
		end
	end
	if not idx then
		return nil
	end
	local e = d.eggs[idx]
	if not e.t0 or e.t0 == 0 then
		return { err = "孵化器に入っていません" }
	end
	local left = Eggs.def[e.r].t - (os.time() - e.t0)
	if left > 0 then
		if not useGem then
			return { err = "まだ孵りません" }
		end
		local cost = math.max(1, math.ceil(left / 600))
		if d.gems < cost then
			return { err = "ジェムが足りません" }
		end
		d.gems -= cost
	end
	if #d.mons >= d.box then
		return { err = "モンスターボックスがいっぱいです" }
	end
	local id, shiny = F.hatchRoll(rng, e.r, e.el)
	table.remove(d.eggs, idx)
	PD.startEggs(d)
	local isNew = not d.dex[id]
	d.dex[id] = true
	table.insert(d.mons, { uid = d.nextUid, id = id, lv = 1, shiny = shiny or nil })
	d.nextUid += 1
	push(plr)
	return { id = id, shiny = shiny, new = isNew, rank = e.r }
end

-- 街：みんなの位置を動かして、街にいる人に送る（5回/秒）
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	for plr, p in townPos do
		local t = townTgt[plr]
		if t then
			local v = t - p
			local m = v.Magnitude
			local step = 140 * dt
			townPos[plr] = if m <= step then t else p + v.Unit * step
		end
	end
	Battle.step(dt)
	acc += dt
	if acc < 0.2 then
		return
	end
	acc = 0
	local list = {}
	for plr, p in townPos do
		if mode[plr] == "town" then
			table.insert(list, { u = plr.UserId, n = plr.DisplayName, x = math.floor(p.X), y = math.floor(p.Y), tx = math.floor(townTgt[plr].X), ty = math.floor(townTgt[plr].Y) })
		end
	end
	for plr, m in mode do
		if m == "town" then
			R.State:FireClient(plr, { scene = "town", pl = list })
		end
	end
end)

for _, plr in Players:GetPlayers() do
	if not mode[plr] then
		task.spawn(onJoin, plr)
	end
end
print("[MTR] サーバー起動")
