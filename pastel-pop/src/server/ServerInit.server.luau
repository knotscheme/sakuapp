--!strict
-- サーバーの入口：サービスを組み立て、リモートの入口でチェックしてから各サービスへ渡す。
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local RemoteRegistry = require(Shared:WaitForChild("Remotes"):WaitForChild("RemoteRegistry"))
local Validate = require(Shared:WaitForChild("Validate"))

local Services = script.Parent:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService"))
local EconomyService = require(Services:WaitForChild("EconomyService"))
local GachaService = require(Services:WaitForChild("GachaService"))
local RoomService = require(Services:WaitForChild("RoomService"))
local MatchService = require(Services:WaitForChild("MatchService"))
local CombatService = require(Services:WaitForChild("CombatService"))
local ArenaService = require(Services:WaitForChild("ArenaService"))
local ProgressService = require(Services:WaitForChild("ProgressService"))
local CostumeService = require(Services:WaitForChild("CostumeService"))
local PassService = require(Services:WaitForChild("PassService"))
local BotService = require(Services:WaitForChild("BotService"))
local MarketplaceService = game:GetService("MarketplaceService")
local Costume = require(Shared:WaitForChild("Costume"))
local ProgressConfig = require(Shared:WaitForChild("Config"):WaitForChild("ProgressConfig"))

StarterGui.ResetPlayerGuiOnSpawn = false

local net = RemoteRegistry.server()

-- DataStore（Studio で API アクセスが無いときはメモリで代用）
local store: any
local ok, res = pcall(function()
	return DataStoreService:GetDataStore(GameConfig.Data.StoreName)
end)
if ok then
	store = res
else
	warn("[Server] DataStore unavailable, using memory store: " .. tostring(res))
	store = DataService.memoryStore()
end

local data = DataService.new({ store = store })
local economy = EconomyService.new({ data = data, net = net })
local gacha = GachaService.new({ data = data, economy = economy, net = net })
local arena = ArenaService.new()
local rooms = RoomService.new({ net = net })
local match = MatchService.new({ rooms = rooms, economy = economy, data = data, net = net, arena = arena })
rooms.backend = match:backend()

-- レベル・称号・ミッション・ログインボーナス
local function showTitle(plr: Player)
	local p = data:get(plr)
	if p then
		local t = ProgressConfig.title(p.Level)
		arena:setTitle(plr, p.Level, t.Name, t.Color, t.Rainbow)
	end
end
local progress = ProgressService.new({
	data = data,
	economy = economy,
	net = net,
	onLevel = function(plr: Player)
		showTitle(plr)
		if not match:participantOf(plr) then
			arena:applyTitle(plr, true)
		end
	end,
})
match.progress = progress

-- なかよしボーナス（同じバトルの フレンド）
match.isFriend = function(plr: Player, userId: number): boolean
	local ok, r = pcall(function()
		return plr:IsFriendsWith(userId)
	end)
	return ok and r == true
end

-- ロビーの バブル：ぱちん！ → みんなに 見せる＆ミッション
arena.onBubble = function(plr: Player?, pos: Vector3)
	net:fireAll("LobbyFx", { k = "bubble", p = pos, u = plr and plr.UserId or 0 })
	if plr then
		progress:bump(plr, "Bubbles", 1)
	end
end

-- ゲームパス（見た目だけ）
local pass = PassService.new({
	net = net,
	owns = function(plr: Player, id: number): boolean
		return MarketplaceService:UserOwnsGamePassAsync(plr.UserId, id)
	end,
	onChange = function(plr: Player, owned: any)
		local p = data:get(plr)
		arena:setKira(plr, owned.Kirakira and p and p.Settings.KiraColor or nil)
	end,
})
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(plr, id, ok)
	pass:purchased(plr, id, ok)
end)

-- きせかえ
local function applyCostume(plr: Player)
	local char = plr.Character
	local p = data:get(plr)
	if char and p then
		Costume.apply(char, p.Wearing)
	end
end
local costume = CostumeService.new({
	data = data,
	economy = economy,
	net = net,
	onChange = function(plr: Player)
		applyCostume(plr)
	end,
})
net:on("CostumeAct", function(plr, act, id)
	if match:participantOf(plr) then
		return { ok = false, err = "IN_MATCH" }
	end
	if act == "buy" then
		return costume:buy(plr, id)
	elseif act == "wear" then
		return costume:wear(plr, id, true)
	elseif act == "off" then
		return costume:wear(plr, id, false)
	end
	return costume:state(plr) or { ok = false, err = "LOADING" }
end)
arena.starsOf = function(plr: Player, id: string): number
	return progress:stars(plr, id)
end

-- 当たり判定
local worldParams = RaycastParams.new()
worldParams.FilterType = Enum.RaycastFilterType.Exclude
worldParams.IgnoreWater = true

local function charOf(plr: Player): Model?
	return plr.Character
end

-- NPC の からだを 入れる場所（かべ判定から のぞく）
local botFolder = Instance.new("Folder")
botFolder.Name = "Bots"
botFolder.Parent = workspace

local combat = CombatService.new({
	match = match,
	net = net,
	headOf = function(plr: Player)
		local c = charOf(plr)
		local h = c and c:FindFirstChild("Head") :: BasePart?
		return h and h.Position or nil
	end,
	posOf = function(plr: Player)
		local c = charOf(plr)
		local r = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
		return r and r.Position or nil
	end,
	castWorld = function(origin: Vector3, vec: Vector3, shooter: Player)
		-- 壁・小物だけ（キャラは全員除外）
		local ex: { Instance } = { botFolder }
		for _, p in Players:GetPlayers() do
			if p.Character then
				table.insert(ex, p.Character)
			end
		end
		worldParams.FilterDescendantsInstances = ex
		local r = workspace:Raycast(origin, vec, worldParams)
		if r then
			return r.Position, r.Distance
		end
		return nil, nil
	end,
	castTargets = function(origin: Vector3, vec: Vector3, radius: number, shooter: Player)
		-- 同じ試合の相手キャラだけを対象に、半径つきで判定（甘め）
		local m, me = match:participantOf(shooter)
		if not m or not me then
			return nil, nil
		end
		local inc = {}
		local owner = {}
		for _, q in match:active(m) do
			if q.player ~= shooter and q.Alive and match:isEnemy(me, q) and q.player.Character then
				table.insert(inc, q.player.Character)
				owner[q.player.Character] = q.player
			end
		end
		if #inc == 0 then
			return nil, nil
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = inc
		local r = workspace:Spherecast(origin, radius, vec, params) or workspace:Raycast(origin, vec, params)
		if not r then
			return nil, nil
		end
		local model = r.Instance:FindFirstAncestorOfClass("Model")
		while model and not owner[model] do
			model = model.Parent and model.Parent:FindFirstAncestorOfClass("Model") or nil
		end
		if model then
			return owner[model], r.Position
		end
		return nil, nil
	end,
})
match.combat = combat

-- NPC
local bots = BotService.new({
	match = match,
	combat = combat,
	arena = arena,
	folder = botFolder,
	castWorld = function(origin: Vector3, vec: Vector3, shooter: any)
		return combat.castWorld(origin, vec, shooter)
	end,
})
match.bots = bots
-- 持たせる見た目
local origEquip = combat.equip
function combat.equip(self, plr, weaponId)
	origEquip(self, plr, weaponId)
	task.defer(function()
		arena:equip(plr, self:weaponOf(plr) or weaponId)
	end)
end

arena.lobbyWeapon = function(plr: Player): string?
	local p = data:get(plr)
	return p and p.EquippedWeaponId or nil
end
arena:loadWands()
arena:build()
local origFlush = rooms.flush
function rooms.flush(self)
	local dirty = self._dirty
	origFlush(self)
	if dirty then
		arena:updatePads(self:list())
	end
end

---------------------------------------------------------------- リモート
local function ready(plr: Player)
	return data:get(plr) ~= nil
end

net:on("RequestRooms", function(plr)
	local r = rooms:roomOf(plr)
	return { ok = true, rooms = rooms:list(), my = r and rooms:info(r) or nil }
end)

-- かんばん（ゲート）の近くにいるか
local function nearPad(plr: Player, id: number): boolean
	local c = plr.Character
	local hrp = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
	local pos = arena.padPos[id]
	return hrp ~= nil and pos ~= nil and (hrp.Position - pos).Magnitude <= 24
end

local PAD_MSG = {
	ROOM_FULL = "このおへやは いっぱいだよ",
	IN_MATCH = "バトル中は うごけないよ",
	MATCH_ENDING = "もうすぐバトルが おわるので、つぎから参加してね",
}

-- ステージのアイテムにさわった
arena.onPickup = function(plr: Player, roomId: number, id: number)
	match:pickup(plr, roomId, id)
end

-- かんばんのボタン：空きなら募集画面を開く／募集中なら入る
arena.onPad = function(plr: Player, id: number)
	if not ready(plr) then
		return
	end
	local room = rooms:get(id)
	if not room or rooms:roomOf(plr) == room then
		return
	end
	if room.State == "Empty" then
		local cur = rooms:roomOf(plr)
		if cur and cur.State == "InMatch" then
			return
		end
		net:fire(plr, "OpenHost", { roomId = id })
		return
	end
	local ok2, err = rooms:join(plr, id)
	rooms:flush()
	if not ok2 and err and PAD_MSG[err] then
		net:fire(plr, "Notice", { text = PAD_MSG[err] })
	end
end

net:on("JoinRoom", function(plr, id)
	if not ready(plr) then
		return { ok = false, err = "LOADING" }
	end
	if not nearPad(plr, id) then
		return { ok = false, err = "TOO_FAR" }
	end
	local ok2, err = rooms:join(plr, id)
	rooms:flush()
	return { ok = ok2, err = err }
end)

net:on("CreateRoom", function(plr, id, stageIndex, maxPlayers, mode)
	if not ready(plr) then
		return { ok = false, err = "LOADING" }
	end
	if not nearPad(plr, id) then
		return { ok = false, err = "TOO_FAR" }
	end
	local ok2, err = rooms:create(plr, id, stageIndex, maxPlayers, mode)
	rooms:flush()
	return { ok = ok2, err = err }
end)

net:on("SetReady", function(plr, v)
	local ok2, err = rooms:setReady(plr, v)
	rooms:flush()
	return { ok = ok2, err = err }
end)

net:on("LeaveRoom", function(plr)
	local ok2, err = rooms:leave(plr)
	rooms:flush()
	return { ok = ok2, err = err }
end)

net:on("StartNow", function(plr)
	local ok2, err = rooms:startNow(plr)
	rooms:flush()
	return { ok = ok2, err = err }
end)

net:on("RollGacha", function(plr, count)
	if match:participantOf(plr) then
		return { ok = false, err = "IN_MATCH" }
	end
	local r = gacha:roll(plr, count)
	-- そうび中の ステッキの★が ふえたら 持ちなおして キラキラを ふやす
	local p = data:get(plr)
	if r.ok and p and r.pulls then
		for _, pull in r.pulls do
			if pull.WeaponId == p.EquippedWeaponId and pull.Stars then
				arena:equip(plr, p.EquippedWeaponId)
				break
			end
		end
	end
	return r
end)

net:on("GetOdds", function()
	local o = gacha:odds()
	o.ok = true
	return o
end)

net:on("EquipWeapon", function(plr, id)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if not WeaponConfig.get(id) then
		return { ok = false, err = "BAD_WEAPON" }
	end
	if not p.OwnedWeapons[id] then
		return { ok = false, err = "NOT_OWNED" }
	end
	p.EquippedWeaponId = id
	data:markDirty(plr)
	if not match:participantOf(plr) then
		arena:equip(plr, id)
		arena:showOff(plr, id)
	end
	return { ok = true, equipped = id, nextMatch = match:participantOf(plr) ~= nil }
end)

net:on("GetProfile", function(plr)
	local s = data:session(plr)
	if not s then
		return { ok = false, err = "LOADING" }
	end
	local p = s.profile
	return {
		ok = true,
		Coins = p.Coins,
		OwnedWeapons = p.OwnedWeapons,
		EquippedWeaponId = p.EquippedWeaponId,
		Settings = p.Settings,
		Stats = p.Stats,
		PityCount = p.PityCount,
		Stars = p.Stars,
		OwnedCostumes = p.OwnedCostumes,
		Wearing = p.Wearing,
		SaveBlocked = s.saveBlocked,
	}
end)

net:on("UpdateSettings", function(plr, t)
	local p = data:get(plr)
	if not p then
		return { ok = false, err = "LOADING" }
	end
	if t.Sensitivity ~= nil then
		if not Validate.number(t.Sensitivity, 0.1, 1) then
			return { ok = false, err = "BAD_INPUT" }
		end
		p.Settings.Sensitivity = t.Sensitivity
	end
	if t.Volume ~= nil then
		if not Validate.number(t.Volume, 0, 1) then
			return { ok = false, err = "BAD_INPUT" }
		end
		p.Settings.Volume = t.Volume
	end
	if t.ControlMode ~= nil then
		if t.ControlMode ~= "Tap" and t.ControlMode ~= "Shoot" then
			return { ok = false, err = "BAD_INPUT" }
		end
		p.Settings.ControlMode = t.ControlMode
	end
	if t.AimAssist ~= nil then
		if not Validate.boolean(t.AimAssist) then
			return { ok = false, err = "BAD_INPUT" }
		end
		p.Settings.AimAssist = t.AimAssist
	end
	if t.KiraColor ~= nil then
		if not Validate.int(t.KiraColor, 1, #GameConfig.KiraColors) then
			return { ok = false, err = "BAD_INPUT" }
		end
		p.Settings.KiraColor = t.KiraColor
		if pass:has(plr, "Kirakira") then
			arena:setKira(plr, t.KiraColor)
		end
	end
	data:markDirty(plr)
	return { ok = true, Settings = p.Settings }
end)

net:on("Fire", function(plr, origin, dir, seq)
	combat:fire(plr, origin, dir, seq)
end)

net:on("Reload", function(plr)
	combat:reload(plr)
end)

net:on("UseSpecial", function(plr, origin, dir)
	combat:special(plr, origin, dir)
end)

local lastStamp: { [Player]: number } = {}
net:on("SendStamp", function(plr, i)
	if not GameConfig.Stamps[i] then
		return
	end
	local now = os.clock()
	if lastStamp[plr] and now - lastStamp[plr] < GameConfig.StampCooldown then
		return
	end
	lastStamp[plr] = now
	match:countStamp(plr)
	progress:bump(plr, "Stamps", 1)
	local m = match:participantOf(plr)
	local to: { Player }
	if m then
		to = match:members(m)
	else
		to = Players:GetPlayers()
	end
	net:fireList(to, "Stamp", { u = plr.UserId, i = i })
end)

---------------------------------------------------------------- プレイヤー
local function onCharacter(plr: Player, char: Model)
	local hum = char:WaitForChild("Humanoid", 10) :: Humanoid?
	if hum then
		hum.BreakJointsOnDeath = false
		-- 自動ロードを切っているので、倒れたら自分で出し直す
		hum.Died:Connect(function()
			task.delay(Players.RespawnTime, function()
				if plr.Parent and plr.Character == char then
					plr:LoadCharacter()
				end
			end)
		end)
	end
	task.defer(function()
		char:WaitForChild("UpperTorso", 5)
		if plr.Character == char then
			applyCostume(plr)
		end
		local m, p = match:participantOf(plr)
		if m and p then
			-- 試合中に落下などでリスポーンした：アリーナへ戻す
			arena:spawn(plr, m.Room.Id, GameConfig.SpawnProtectTime)
			arena:equip(plr, combat:weaponOf(plr) or GameConfig.StarterWeaponId)
		else
			-- ロビー：そうび中のステッキを持つ
			char:WaitForChild("RightHand", 5)
			local id = arena.lobbyWeapon(plr)
			if id and plr.Character == char then
				arena:equip(plr, id)
			end
			arena:applyTitle(plr, true)
		end
	end)
end

local function onPlayer(plr: Player)
	plr.CharacterAdded:Connect(function(c)
		onCharacter(plr, c)
	end)
	-- ロビーができてからキャラを出す（空から落ちないように）
	task.spawn(function()
		if plr.Parent and not plr.Character then
			plr:LoadCharacter()
		end
	end)
	local sess = data:load(plr)
	if sess and plr.Parent then
		local p = sess.profile
		net:fire(plr, "ProfileChanged", {
			Coins = p.Coins,
			OwnedWeapons = p.OwnedWeapons,
			EquippedWeaponId = p.EquippedWeaponId,
			Settings = p.Settings,
			PityCount = p.PityCount,
			Stars = p.Stars,
			OwnedCostumes = p.OwnedCostumes,
			Wearing = p.Wearing,
			SaveBlocked = sess.saveBlocked,
			reason = "load",
		})
		showTitle(plr)
		applyCostume(plr)
		task.spawn(function()
			pass:check(plr)
		end)
		progress:send(plr)
		-- ログインボーナス（すこし待ってから：ロード画面が終わってから出す）
		task.delay(4, function()
			if plr.Parent and not sess.saveBlocked then
				local lb = progress:login(plr)
				if lb then
					net:fire(plr, "ProgressEvent", { kind = "Login", day = lb.day, coins = lb.coins, rewards = lb.rewards })
					progress:send(plr)
				end
			end
		end)
		net:fire(plr, "RoomsChanged", rooms:list())
		if plr.Character and not match:participantOf(plr) then
			arena:equip(plr, p.EquippedWeaponId)
		end
		if sess.saveBlocked then
			net:fire(plr, "Notice", { text = "データの読みこみに失敗したので、今回は記録が保存されません。入り直すと直ることがあります。" })
		end
	end
end

Players.PlayerAdded:Connect(onPlayer)
-- ワールドを作っている間に入ってきた人も拾う
for _, plr in Players:GetPlayers() do
	task.spawn(onPlayer, plr)
end

Players.PlayerRemoving:Connect(function(plr)
	rooms:leave(plr)
	rooms:flush()
	lastStamp[plr] = nil
	arena.titles[plr] = nil
	arena.inArena[plr] = nil
	pass:forget(plr)
	arena.speedToken[plr] = nil
	net:forget(plr)
	data:unload(plr)
end)

game:BindToClose(function()
	if RunService:IsStudio() then
		task.wait(1)
	end
	data:saveAll(true)
end)

-- 進行ループ
local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < 0.1 then
		return
	end
	acc = 0
	match:tick()
	bots:step()
	rooms:tick()
end)

-- 自動保存
task.spawn(function()
	while true do
		task.wait(GameConfig.Data.AutosaveInterval)
		for _, plr in Players:GetPlayers() do
			local s = data:session(plr)
			if s and s.dirty then
				task.spawn(function()
					data:save(plr)
				end)
			end
		end
	end
end)

print("[Server] マジカル☆ぽんぽん ready")
