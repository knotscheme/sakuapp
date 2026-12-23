-- UI を 書き出す（絵で 確認する ため）。 画面 __W x __H
local Shared = game:GetService("ReplicatedStorage").Shared
local W, H = __W, __H
local UI, FX = __req("UIController"), __req("FXController")
local stub = setmetatable({}, { __index = function() return function() end end })
local r = game:GetService("Players"):CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
r.Parent = workspace
__LP.Character = r
local ctx = setmetatable({ fx = stub, fighter = stub, state = { job = "beast", fighters = {}, profile = __PROFILE } }, { __index = function() return function() end end })
local ui = UI.new(ctx)
local out = {}
local canvases = {}
for _, g in __PG:GetDescendants() do
	if g:IsA("ScreenGui") then
		local f = Instance.new("Frame")
		f.Size = UDim2.fromOffset(W, H)
		f.BackgroundTransparency = 1
		f.Name = "Canvas"
		for _, c in g:GetChildren() do c.Parent = f end
		f.Parent = g
		canvases[f] = g
	end
end
local function shot(name)
	task.wait(_G.SW or 0.5)
	local list = {}
	local function walk(o, clip, z, op)
		for _, d in o:GetChildren() do
			if d:IsA("GuiObject") and d.Visible then
				local p, s = d.AbsolutePosition, d.AbsoluteSize
				local e = { t = d.ClassName, n = d.Name, x = math.round(p.X * 10) / 10, y = math.round(p.Y * 10) / 10, w = math.round(s.X * 10) / 10, h = math.round(s.Y * 10) / 10, r = d.AbsoluteRotation, c = d.BackgroundColor3:ToHex(), a = d.BackgroundTransparency, clip = clip, z = z .. string.format("%04d", d.ZIndex) .. string.format("%04d", #list) }
				if d:IsA("ImageLabel") or d:IsA("ImageButton") then
					e.fit = d.ScaleType.Name
					if d.ImageRectSize.X > 0 then e.rc = { d.ImageRectOffset.X, d.ImageRectOffset.Y, d.ImageRectSize.X, d.ImageRectSize.Y } end
					e.img, e.ia, e.ic = d.Image, d.ImageTransparency, d.ImageColor3:ToHex()
				end
				if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
					e.tx, e.tc, e.ta = d.Text, d.TextColor3:ToHex(), d.TextTransparency
					e.ts, e.tw, e.sc, e.xa, e.ya, e.f = d.TextSize, d.TextWrapped, d.TextScaled, d.TextXAlignment.Name, d.TextYAlignment.Name, d.FontFace.Family
					e.tb = { d.TextBounds.X, d.TextBounds.Y }
				end
				for _, u in d:GetChildren() do
					if u:IsA("UICorner") then e.cr = u.CornerRadius.Offset + u.CornerRadius.Scale * math.min(s.X, s.Y)
					elseif u:IsA("UIStroke") and u.Enabled then e.sk = { u.Color:ToHex(), u.Thickness, u.Transparency }
					elseif u:IsA("UIGradient") then e.g = { u.Color.Keypoints[1].Value:ToHex(), u.Color.Keypoints[#u.Color.Keypoints].Value:ToHex(), u.Rotation, u.Transparency.Keypoints[1].Value, u.Transparency.Keypoints[#u.Transparency.Keypoints].Value } end
				end
				table.insert(list, e)
				local cl = clip
				if d.ClipsDescendants or d:IsA("ScrollingFrame") then
					cl = { p.X, p.Y, s.X, s.Y }
					if clip then
						local x0, y0 = math.max(p.X, clip[1]), math.max(p.Y, clip[2])
						cl = { x0, y0, math.max(0, math.min(p.X + s.X, clip[1] + clip[3]) - x0), math.max(0, math.min(p.Y + s.Y, clip[2] + clip[4]) - y0) }
					end
				end
				walk(d, cl, e.z, 1)
			end
		end
	end
	local gs = {}
	for f, g in canvases do if g.Enabled then table.insert(gs, { f, g.DisplayOrder }) end end
	table.sort(gs, function(a, b) return a[2] < b[2] end)
	for i, q in gs do walk(q[1], nil, tostring(i), 1) end
	out[name] = list
end
__SHOTS
return game:GetService("HttpService"):JSONEncode(out)
