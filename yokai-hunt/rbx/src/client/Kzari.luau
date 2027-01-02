--!strict
-- お面屋の品を、人形（Puppet）に着ける。名無しの札は薄い布を重ね、骨の揺れごと付いて動く。おようの飾りは頭の骨に付ける
-- Puppet.deck(id, userId) が呼ぶ。模型が読み込めていない時は、何も着けない（元の姿のまま）
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Omen, Bui = require(Shared.Omen) :: any, require(Shared.Kz) :: any
local PAPER = Color3.fromRGB(222, 212, 192) -- 本人のキャラの後ろの、紙の色
local Kzari = {}
function Kzari.off(p: any)
	for _, o in p.kzParts or {} do o:Destroy() end
	for o, a in p.kzHid or {} do o.Transparency = a end
	if p.kzFrom then for i = #p.list, p.kzFrom, -1 do table.remove(p.list, i) end end
	p.kzParts, p.kzHid, p.kzFrom, p.kzHead = nil, nil, nil, nil
end
-- 名無しの札：骨ごと写し、名無しの頭と面布の骨と同じ動きを付ける。向きは、読み込んだ時の向き（fit）で合わせる
local function cloth(p: any, src: Instance): Instance?
	local m = src:Clone() :: Model
	m:ScaleTo(p.model:GetScale())
	local list, head = {}, nil :: any
	for _, b in m:GetDescendants() do if b:IsA("Bone") then table.insert(list, b); if b.Name == "Head" then head = b end end end
	if not head then m:Destroy(); return nil end
	local turn = p.fit.Rotation
	local rot: { [string]: CFrame } = {}
	for _, b in list do rot[b.Name] = (turn * b.WorldCFrame).Rotation end
	-- 札の模型の置き場：頭の骨が、名無しの頭の骨に重なる所（どこに置いても骨が動かすが、近くに無いと、遠い物として描かれない）
	local go = CFrame.new(p.X[p.index.Head].Position - turn * head.WorldPosition) * turn
	m:PivotTo(p.root * go * m:GetPivot())
	m.Parent = p.model
	local function depth(o: Instance): number local d, q = 0, o.Parent; while q and q ~= m do d += 1; q = q.Parent end; return d end
	table.sort(list, function(a, b) return depth(a) < depth(b) end)
	local at: { [Instance]: number } = {}
	for _, b in list do
		local item: any = { bone = b, cf = b.CFrame, i = p.index[b.Name], rot = rot[b.Name], parent = at[b.Parent :: Instance], now = CFrame.identity }
		if not item.parent then
			local q = b.Parent
			while q and not q:IsA("BasePart") do q = q.Parent end
			item.base = p.root:ToObjectSpace((q :: BasePart).CFrame)
		end
		table.insert(p.list, item)
		at[b] = #p.list
	end
	return m
end
-- p.root と p.X が決まった後に呼ぶ
function Kzari.put(p: any, id: string, user: number?)
	Kzari.off(p)
	local q, models = Omen.of[id], RS:WaitForChild("Models")
	local box = models:FindFirstChild("Kz")
	if not q or not box or q.who ~= Omen.who(p.skin) or q.who == "yoko" and p.who ~= "yoko" or not p.index.Head then return end
	if q.who == "nanashi" then
		local src, look = box:FindFirstChild("men"), box:FindFirstChild("men_" .. id)
		if not src or not look or not p.index.Cloth then return end
		p.kzParts, p.kzFrom = {}, #p.list + 1
		local m = cloth(p, src)
		if not m then Kzari.off(p) return end
		table.insert(p.kzParts, m)
		for _, o in m:GetDescendants() do if o:IsA("MeshPart") and o.Name == "M_Men" then look:Clone().Parent = o end end
		local kao = id == "jibun" and box:FindFirstChild("men_kao")
		if kao and user and user > 0 then -- 丸の中に、その人の Roblox のキャラ
			local k = cloth(p, kao)
			if k then
				table.insert(p.kzParts, k)
				for _, o in k:GetDescendants() do if o:IsA("MeshPart") and o.Name == "M_MenKao" then o.Color = PAPER; o.TextureID = "rbxthumb://type=AvatarHeadShot&id=" .. user .. "&w=420&h=420" end end
			end
		end
		return
	end
	local b = Bui[id]
	if not b then return end
	p.kzParts, p.kzHead, p.kzHid = {}, {}, {}
	for _, w in b do
		if type(w) ~= "table" or not w.m then continue end
		local src = box:FindFirstChild(w.m)
		if not src then continue end
		local o = src:Clone() :: MeshPart
		o.Size = Vector3.new(w.s[1], w.s[2], w.s[3]) * p.m
		local c = CFrame.new(unpack(w.c))
		table.insert(p.kzHead, { o, c.Rotation + c.Position * p.m })
		table.insert(p.kzParts, o)
		o.Parent = p.model
	end
	if #p.kzParts > 0 then
		for _, n in b.hide or {} do -- 長い髪を、中へしまう
			for _, o in p.model:GetDescendants() do if o:IsA("BasePart") and string.sub(o.Name, 1, #n) == n and not p.kzHid[o] then p.kzHid[o] = o.Transparency; o.Transparency = 1 end end
		end
	end
end
return Kzari
