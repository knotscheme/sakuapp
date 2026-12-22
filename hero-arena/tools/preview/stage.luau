-- ステージの 部品を 書き出す（絵で 確認する ため）
local Shared = game:GetService("ReplicatedStorage").Shared
local SS = require(game:GetService("ServerScriptService").Services.StageService)
local s = SS.new()
local out = {}
for _, id in { __IDS } do
	local c = s:prepare(3, id)
	local L = {}
	for _, d in s.arenas[3].model:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 then
			local r = {}
			for i, v in { (d.CFrame - c):GetComponents() } do r[i] = math.round(v * 1000) / 1000 end
			local k = d:IsA("MeshPart") and d.MeshId or d:IsA("WedgePart") and "W" or ((d :: any).Shape == Enum.PartType.Ball and "S" or (d :: any).Shape.Name:sub(1, 1))
			table.insert(L, { r, { math.round(d.Size.X * 100) / 100, math.round(d.Size.Y * 100) / 100, math.round(d.Size.Z * 100) / 100 }, d.Color:ToHex(), k, d.Material == Enum.Material.Neon and 1 or 0, d.Transparency, d.Name })
		end
	end
	local look = require(game:GetService("ServerScriptService").Services.ThemeStages).LOOK[id]
	local sky = {}
	for i, x in look and look.sky or { Color3.new(), Color3.new(), Color3.new() } do sky[i] = x:ToHex() end
	out[id] = { parts = L, sky = sky }
end
s.folder:Destroy()
return game:GetService("HttpService"):JSONEncode(out)
