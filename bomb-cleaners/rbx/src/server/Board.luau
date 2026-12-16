--!strict
-- 週間ランキング（撃破数・勝利数）。OrderedDataStore に週ごとのキーで保存
local DSS = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Config"))

local M = {}

local KINDS = { "ko", "win" }
local TOP = 20

-- 日本時間の月曜0時で切りかわる週番号
function M.week(): number
	return math.floor((os.time() + Config.Daily.TZ - 4 * 86400) / (7 * 86400))
end

local function store(kind: string, w: number): OrderedDataStore?
	local ok, s = pcall(function()
		return DSS:GetOrderedDataStore("BC_wk_" .. kind .. "_" .. w)
	end)
	return if ok then s else nil
end

-- 書く予定（uid → { ko, win }）
local pending: { [number]: { ko: number, win: number, w: number } } = {}

function M.set(uid: number, w: number, ko: number, win: number)
	pending[uid] = { ko = ko, win = win, w = w }
end

function M.flush(uid: number?)
	local list = {}
	if uid then
		if pending[uid] then
			list[uid] = pending[uid]
		end
	else
		list = pending
	end
	local ids = {}
	for id in list do
		table.insert(ids, id)
	end
	for _, id in ids do
		local v = list[id]
		pending[id] = nil
		for _, k in KINDS do
			local n = if k == "ko" then v.ko else v.win
			if n > 0 then
				local s = store(k, v.w)
				if s then
					pcall(function()
						s:SetAsync(tostring(id), n)
					end)
				end
			end
		end
	end
end

-- 上位の表（名前つき）。読みすぎないよう 90 秒ごとに作りなおす
local cache: { [string]: { { uid: number, n: number, name: string } } } = { ko = {}, win = {} }
local cacheT = 0
local names: { [number]: string } = {}

local function fetch()
	local w = M.week()
	local need: { number } = {}
	local out: { [string]: { { uid: number, n: number, name: string } } } = {}
	for _, k in KINDS do
		out[k] = {}
		local s = store(k, w)
		if s then
			local ok, page = pcall(function()
				return s:GetSortedAsync(false, TOP):GetCurrentPage()
			end)
			if ok and page then
				for _, e in page do
					local id = tonumber(e.key)
					if id then
						table.insert(out[k], { uid = id, n = e.value, name = "" })
						if not names[id] then
							table.insert(need, id)
						end
					end
				end
			end
		end
	end
	if #need > 0 then
		pcall(function()
			for _, info in UserService:GetUserInfosByUserIdsAsync(need) do
				names[info.Id] = info.DisplayName
			end
		end)
	end
	for _, k in KINDS do
		for _, e in out[k] do
			local plr = Players:GetPlayerByUserId(e.uid)
			e.name = names[e.uid] or (if plr then plr.DisplayName else "???")
		end
	end
	cache = out
	cacheT = os.clock()
end

function M.get(): { [string]: any }
	if os.clock() - cacheT > 90 then
		fetch()
	end
	return cache
end

game:BindToClose(function()
	M.flush(nil)
end)

task.spawn(function()
	while true do
		task.wait(60)
		M.flush(nil)
	end
end)

return M
