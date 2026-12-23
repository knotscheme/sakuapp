--!strict
-- UI の 絵を 大事な じゅんに 先に よみこむ。しっぱいした 絵は よみなおす
-- （スマホでは 絵が 多いと おそい・とちゅうで しっぱいする ことが あり、そのままだと 空白に なる）
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Art = require(Shared:WaitForChild("Art"))

local player = Players.LocalPlayer
local ArtLoad = {}

local BATCH, TRIES = 10, 4

-- 大事な じゅん：タイプ → ダイヤ → アイコン → ボタン・カード → のこり
function ArtLoad.list(): { string }
	local out: { string }, seen: { [string]: boolean } = {}, {}
	local function add(v: any)
		if typeof(v) == "string" then
			if v:match("^rbxassetid://%d+$") and not seen[v] then
				seen[v] = true
				table.insert(out, v)
			end
		elseif typeof(v) == "table" then
			for _, x in v do
				add(x)
			end
		end
	end
	local A = Art :: any
	for _, g in { A.Type, A.Dia, A.Icon, A.UI.ic, A.UI.btn, A.UI.card, A.UI } do
		add(g)
	end
	return out
end

-- まだ 出て いない 絵を もういちど よませる
function ArtLoad.kick(only: { [string]: boolean }?): number
	local n = 0
	local pg = player:FindFirstChild("PlayerGui")
	for _, d in pg and pg:GetDescendants() or {} do
		if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" and not d.IsLoaded then
			local id = d.Image
			if (only and only[id]) or (not only and d.Visible and d.AbsoluteSize.X > 0) then
				d.Image = ""
				d.Image = id
				n += 1
			end
		end
	end
	return n
end

local function load(ids: { string }): { string }
	local bad: { [string]: boolean } = {}
	pcall(function()
		ContentProvider:PreloadAsync(ids :: any, function(id: string, st: Enum.AssetFetchStatus)
			if st ~= Enum.AssetFetchStatus.Success then
				bad[id] = true
			end
		end)
	end)
	local out = {}
	for _, id in ids do
		if bad[id] then
			table.insert(out, id)
		end
	end
	return out
end

function ArtLoad.run()
	local left = ArtLoad.list()
	for try = 1, TRIES do
		local bad: { string } = {}
		for i = 1, #left, BATCH do
			for _, id in load(table.move(left, i, math.min(i + BATCH - 1, #left), 1, {})) do
				table.insert(bad, id)
			end
		end
		if try > 1 then
			local set = {}
			for _, id in left do
				set[id] = true
			end
			ArtLoad.kick(set)
		end
		if #bad == 0 then
			break
		end
		left = bad
		task.wait(1.5 * try)
	end
	task.wait(5)
	ArtLoad.kick()
end

return ArtLoad
