-- 公開した場所の中で動かす検査：python3 tools/rbx_exec.py rbx/tests/cloud.luau <universe> <place>
local RS, SSS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local out = {}
local function say(...) local t = {}; for _, v in { ... } do table.insert(t, tostring(v)) end; table.insert(out, table.concat(t, " ")) end
local ok, e = pcall(function() require(SSS:FindFirstChild("World", true)).build() end)
say("build", ok, e)
local models = RS:FindFirstChild("Models")
for _, n in { "hero", "oni", "katashiro", "gaki", "karakasa", "kamaitachi" } do
	local m = models and models:FindFirstChild(n)
	if not m then say("✗", n, "が無い"); continue end
	local bones, parts = 0, {}
	for _, d in m:GetDescendants() do
		if d:IsA("Bone") then bones += 1 end
		if d:IsA("MeshPart") then table.insert(parts, d.Name .. (d:FindFirstChildOfClass("SurfaceAppearance") and "" or "(質感なし)") .. "/" .. d.Parent.Name) end
	end
	say(n, m.ClassName, "大きさ", m:GetExtentsSize(), "骨", bones, table.concat(parts, " "))
end
local map, count, bare = workspace:FindFirstChild("Map"), 0, {}
if map then for _, p in map:GetDescendants() do if p:IsA("MeshPart") then count += 1; if not p:FindFirstChildOfClass("SurfaceAppearance") then bare[p.Name] = true end end end end
say("広場の部品", count, "/ 必要", #require(RS.Shared.Arena).list + #require(RS.Shared.Path).list, "より多いはず")
for n in bare do say("✗ 質感なし", n) end
local P = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("Puppet", true)
if P and models then for _, n in { "hero", "oni", "katashiro", "gaki", "karakasa", "kamaitachi" } do local k, r = pcall(function() return require(P).new(n).err end); say("骨合わせ", n, k, r) end end
return table.concat(out, "\n")
