-- セーブデータ（DataStore）。Studio で「APIサービスへのStudioアクセス」がオフのときは保存せずに遊べる
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Eggs = require(Shared.Config.Eggs)
local Balance = require(Shared.Config.Balance)

local PD = {}
PD.profiles = {} :: { [Player]: any }
PD.canSave = {} :: { [Player]: boolean }

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("MTR_PlayerData_v1")
end)

local function default()
	return {
		v = 1,
		coins = 1500,
		gems = 30,
		lv = 3,
		exp = 60,
		mons = {
			{ uid = 1, id = "slime_Grass", lv = 6 },
			{ uid = 2, id = "slime_Grass", lv = 3 },
			{ uid = 3, id = "wolf_Fire", lv = 4 },
			{ uid = 4, id = "turtle_Water", lv = 2 },
			{ uid = 5, id = "griffin_Light", lv = 2 },
		},
		party = { 1, 2, 3 },
		eggs = {},
		dex = { slime_Grass = true, wolf_Fire = true, turtle_Water = true, griffin_Light = true },
		nextUid = 6,
		box = 30,
	}
end

function PD.load(plr: Player)
	local data = nil
	local ok = false
	if store then
		local s, res = pcall(function()
			return (store :: DataStore):GetAsync("u" .. plr.UserId)
		end)
		if s then
			ok = true
			data = res
		else
			warn("[MTR] セーブデータを読めませんでした（Studioなら、ゲーム設定→セキュリティ→「APIサービスへのStudioアクセスを有効化」）：", res)
		end
	end
	local d = default()
	if type(data) == "table" then
		for k, v in data do
			d[k] = v
		end
	end
	PD.profiles[plr] = d
	PD.canSave[plr] = ok
	return d
end

function PD.save(plr: Player)
	local d = PD.profiles[plr]
	if not d or not PD.canSave[plr] or not store then
		return
	end
	local s, err = pcall(function()
		(store :: DataStore):SetAsync("u" .. plr.UserId, d)
	end)
	if not s then
		warn("[MTR] 保存できませんでした：", err)
	end
end

-- 孵化器：空いていれば待っているたまごを入れて時間を始める
function PD.startEggs(d)
	local running = 0
	for _, e in d.eggs do
		if e.t0 and e.t0 > 0 then
			running += 1
		end
	end
	for _, e in d.eggs do
		if running >= Eggs.INCUBATORS then
			break
		end
		if not e.t0 or e.t0 == 0 then
			e.t0 = os.time()
			running += 1
		end
	end
end

-- たまごを足す。いっぱいならコインに
function PD.addEgg(d, rank: string, el: string): boolean
	if #d.eggs >= Eggs.MAX then
		d.coins += 100 * table.find(Eggs.order, rank)
		return false
	end
	table.insert(d.eggs, { uid = d.nextUid, r = rank, el = el, t0 = 0 })
	d.nextUid += 1
	PD.startEggs(d)
	return true
end

function PD.addExp(d, n: number)
	d.exp += n
	while d.exp >= Balance.expNext(d.lv) do
		d.exp -= Balance.expNext(d.lv)
		d.lv += 1
	end
end

return PD
