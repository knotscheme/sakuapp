--!strict
-- 番付の書き込みと読み出し。並びは OrderedDataStore。速さは小さい方、祓った数は多い方を残す
local Players = game:GetService("Players")
local Ban = require(game:GetService("ReplicatedStorage").Shared.Ban) :: any
local Dan = require(game:GetService("ReplicatedStorage").Shared.Dan) :: any
local B = {}
local names: { [number]: string } = {}
local seen: { [string]: { at: number, rows: { any } } } = {}
local function store(id: string): any return game:GetService("DataStoreService"):GetOrderedDataStore("Ban1_" .. (id == "dan" and "dan_" .. Dan.month(os.time()) or id)) end -- 段位は、月ごとに別の番付
function B.post(p: Player, id: string, v: number)
	local asc = Ban.read(id) == "t"
	if not Ban.read(id) or v ~= v or v < 1 then return end
	task.spawn(function()
		for i = 1, 3 do
			local ok = pcall(function() store(id):UpdateAsync(tostring(p.UserId), function(was) return was and (id ~= "dan" and (asc and math.min(was, v) or math.max(was, v)) or nil) or v end) end)
			if ok then return end
			task.wait(i * 3)
		end
	end)
end
local function name(u: number): string
	if names[u] then return names[u] end
	for _, p in Players:GetPlayers() do if p.UserId == u then return p.DisplayName end end
	local ok, s = pcall(function() return Players:GetNameFromUserIdAsync(u) end)
	if ok then names[u] = s; return s end
	return "？"
end
-- 上から五十人。一分は同じ物を返す。読めなければ nil
function B.list(id: string): { any }?
	local k = Ban.read(id)
	if not k then return nil end
	local c = seen[id]
	if c and os.clock() - c.at < Ban.wait then return c.rows end
	local ok, page = pcall(function() return store(id):GetSortedAsync(k == "t", Ban.top):GetCurrentPage() end)
	if not ok then return c and c.rows or nil end
	local rows = {}
	for i, q in page do local u = tonumber(q.key) or 0; rows[i] = { u, name(u), q.value } end
	seen[id] = { at = os.clock(), rows = rows }
	return rows
end
return B
