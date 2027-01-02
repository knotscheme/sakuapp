--!strict
-- ほかの人の頭の上の札：小さな丸いロブロックスのアイコンと名前。自分には出さない
-- 絵の字には無い字もあるので、名前だけは標準の文字で出す
local Dan = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Dan")) :: any
local me = game:GetService("Players").LocalPlayer
local Name = {}
-- 毎コマ呼ぶ。生き返って体が替わったら、付け直す。far: 狩り場では、霧や木の向こうでも仲間が分かる
function Name.follow(a: any, p: Player, r: BasePart, far: boolean)
	if p == me then return end
	local g = a.tag
	if not g then
		g = Instance.new("BillboardGui")
		g.Name, g.Size, g.StudsOffsetWorldSpace, g.LightInfluence, g.ResetOnSpawn = "Name", UDim2.fromOffset(300, 24), Vector3.new(0, 4, 0), 0, false
		g.AlwaysOnTop, g.MaxDistance = far, far and 400 or 90
		local row = Instance.new("UIListLayout")
		row.FillDirection, row.HorizontalAlignment, row.VerticalAlignment, row.Padding, row.SortOrder = Enum.FillDirection.Horizontal, Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center, UDim.new(0, 5), Enum.SortOrder.LayoutOrder
		row.Parent = g
		local i = Instance.new("ImageLabel")
		i.Size, i.BackgroundColor3, i.BackgroundTransparency, i.BorderSizePixel, i.LayoutOrder = UDim2.fromOffset(20, 20), Color3.fromRGB(24, 22, 24), 0.2, 0, 1
		i.Image = "rbxthumb://type=AvatarHeadShot&id=" .. math.max(1, p.UserId) .. "&w=48&h=48"
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(1, 0), i
		local e = Instance.new("UIStroke")
		e.Color, e.Transparency, e.Thickness, e.Parent = Color3.fromRGB(214, 172, 96), 0.35, 1, i
		i.Parent = g
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.AutomaticSize, t.Size, t.LayoutOrder = 1, Enum.AutomaticSize.X, UDim2.fromOffset(0, 22), 2
		t.Text, t.TextSize, t.TextColor3, t.TextStrokeTransparency, t.Font = p.DisplayName, 15, Color3.fromRGB(232, 226, 212), 0.5, Enum.Font.SourceSansSemibold
		t.Parent = g
		local w = Instance.new("TextLabel") -- 番付の称号。無い人は、場所も取らない
		w.Name, w.BackgroundTransparency, w.AutomaticSize, w.Size, w.LayoutOrder = "Kurai", 1, Enum.AutomaticSize.X, UDim2.fromOffset(0, 22), 3
		w.Text, w.TextSize, w.TextColor3, w.TextStrokeTransparency, w.Font, w.Visible = "", 13, Color3.fromRGB(214, 172, 96), 0.5, Enum.Font.SourceSansSemibold, false
		w.Parent = g
		a.tag, a.kurai = g, w
	end
	local k = p:GetAttribute("Kurai") or ""
	local n = k == "" and Dan.of(p:GetAttribute("Dan") or 0) or 0
	if n > 0 then k = "手合わせ　" .. Dan.name(n) end -- 番付の称号が無ければ、今月の段
	if a.kurai.Text ~= k then a.kurai.Text, a.kurai.Visible = k, k ~= "" end
	if g.Adornee ~= r then g.Adornee, g.Parent = r, r end
end
function Name.drop(a: any) if a.tag then a.tag:Destroy(); a.tag, a.kurai = nil, nil end end
return Name
