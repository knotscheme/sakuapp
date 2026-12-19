--!strict
-- セーブ（DataStore）。Studio で API が使えないときは 保存せずに 遊べる
local DSS = game:GetService("DataStoreService")
local Players = game:GetService("Players")

export type Prof = {
	c: number, -- いまのコイン
	te: number, -- これまでの 合計かせぎ
	rb: number, -- 転生回数
	pw: number, -- ドンッ！の強さ Lv
	rg: number, -- ドンッ！の広さ Lv
	sp: number, -- 足の速さ Lv
	cv: number, -- コインみがき Lv
	shots: number, -- ドンッ！の 回数
}

local D = {}
local store: DataStore? = nil
pcall(function()
	store = DSS:GetDataStore("CoinPusher_v1")
end)

local profs: { [Player]: Prof } = {}
local loaded: { [Player]: boolean } = {}

local function fresh(): Prof
	return { c = 0, te = 0, rb = 0, pw = 0, rg = 0, sp = 0, cv = 0, shots = 0 }
end

local function fix(v: any): Prof
	local p = fresh()
	if type(v) == "table" then
		for k, d in p :: any do
			local x = v[k]
			if type(x) == "number" and x == x and x >= 0 and x < 1e15 then
				(p :: any)[k] = math.floor(x)
			else
				(p :: any)[k] = d
			end
		end
	end
	return p
end

function D.load(plr: Player): Prof
	local key = "u_" .. plr.UserId
	local p: Prof? = nil
	local s = store
	if s then
		for i = 1, 3 do
			local ok, v = pcall(function()
				return s:GetAsync(key)
			end)
			if ok then
				p = fix(v)
				loaded[plr] = true
				break
			end
			task.wait(i)
		end
	end
	local prof = p or fresh()
	profs[plr] = prof
	return prof
end

function D.get(plr: Player): Prof?
	return profs[plr]
end

function D.save(plr: Player)
	local p = profs[plr]
	local s = store
	if not p or not s or not loaded[plr] then
		return -- 読みこみに 失敗した人は 上書きしない（データを 消さないため）
	end
	local key = "u_" .. plr.UserId
	for i = 1, 3 do
		local ok = pcall(function()
			s:SetAsync(key, p, { plr.UserId })
		end)
		if ok then
			return
		end
		task.wait(i)
	end
end

function D.drop(plr: Player)
	D.save(plr)
	profs[plr] = nil
	loaded[plr] = nil
end

-- 2分ごとに 保存
task.spawn(function()
	while true do
		task.wait(120)
		for _, plr in Players:GetPlayers() do
			task.spawn(D.save, plr)
		end
	end
end)

game:BindToClose(function()
	local left = 0
	for _, plr in Players:GetPlayers() do
		left += 1
		task.spawn(function()
			D.save(plr)
			left -= 1
		end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 25 do
		task.wait(0.2)
	end
end)

return D
