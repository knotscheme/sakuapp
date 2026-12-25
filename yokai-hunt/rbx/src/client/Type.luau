--!strict
-- 明朝と筆の文字。Roblox に和文の明朝が無いので、絵に焼いた字を一つずつ並べる（tools/rbx_ui.py）
local RS, Tween, Content = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("ContentProvider")
local Shared = RS:WaitForChild("Shared")
local Glyph, Assets = require(Shared:WaitForChild("Glyph")), require(Shared:WaitForChild("Assets"))
local Type = { bad = false }
local all: { any } = {}
local PAGE = { m = "type_m", b = "type_b" }
local NOHEAD = "、。」』）！？…ーっゃゅょ"
local T = {}
T.__index = T
function Type.has(s: string, font: string): boolean
	for _, c in utf8.codes(s) do local ch = utf8.char(c); if ch ~= " " and ch ~= "　" and ch ~= "\n" and not (Glyph :: any)[font].map[ch] then return false end end
	return true
end
-- o: font size color align(0 0.5 1) wide(折り返す幅px) pos anchor z alpha
function Type.new(parent: Instance, o: any): any
	local f = Instance.new("Frame")
	f.BackgroundTransparency, f.Position, f.AnchorPoint, f.ZIndex = 1, o.pos or UDim2.new(), o.anchor or Vector2.zero, o.z or 2
	f.Size = UDim2.fromOffset(o.wide or 10, o.size)
	f.Parent = parent
	local t = setmetatable({ f = f, o = o, pool = {}, n = 0, alpha = o.alpha or 1, col = o.color or Color3.new(1, 1, 1), text = "", w = 0, h = o.size }, T)
	table.insert(all, t)
	return t
end
function T.set(self: any, s: string?)
	s = s or ""
	if s == self.text then return self end
	self.text = s
	self:draw()
	return self
end
function T.draw(self: any)
	local o, s = self.o, self.text
	local z = o.size
	if Type.bad then
		local l = self.plain
		if not l then
			l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.Size, l.TextWrapped, l.TextSize, l.ZIndex, l.FontFace = 1, UDim2.fromScale(1, 1), true, z, o.z or 2, Font.new("rbxasset://fonts/families/SourceSansPro.json", Enum.FontWeight.SemiBold)
			l.TextXAlignment = o.align == 1 and Enum.TextXAlignment.Right or o.align == 0 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
			l.Parent = self.f
			self.plain = l
		end
		l.Text, l.TextColor3, l.TextTransparency = s, self.col, 1 - self.alpha
		self.w = o.wide or (utf8.len(s) or 1) * z
		self.f.Size = UDim2.fromOffset(self.w, z * 1.5 * (1 + select(2, string.gsub(s, "\n", ""))))
		for _, g in self.pool do g.Visible = false end
		return
	end
	local font = o.font or "m"
	if font == "b" and not Type.has(s, "b") then font = "m" end
	local F = (Glyph :: any)[font]
	-- 行に分ける
	local lines: any, x = { { w = 0 } }, 0
	for _, c in utf8.codes(s) do
		local ch = utf8.char(c)
		if ch == "\n" then table.insert(lines, { w = 0 }); x = 0; continue end
		local g = F.map[ch]
		local a = (g and g[4] or ch == " " and 0.3 or 1) * z * (o.space or 1.04)
		if o.wide and x + a > o.wide and not string.find(NOHEAD, ch, 1, true) then table.insert(lines, { w = 0 }); x = 0 end
		local l = lines[#lines]
		if g then table.insert(l, { g, x + a / 2 }) end
		x += a
		l.w = x
	end
	local w, lh = 0, z * (o.lead or 1.42)
	for _, l in lines do w = math.max(w, l.w) end
	self.w, self.h = w, lh * #lines
	self.f.Size = UDim2.fromOffset(o.wide or w, self.h)
	local n, box, cell = 0, z * F.cell / F.size, F.cell
	local W = o.wide or w
	for i, l in lines do
		local x0 = (W - l.w) * (o.align or 0.5)
		for _, q in l do
			if type(q) ~= "table" then continue end
			n += 1
			local g = self.pool[n]
			if not g then
				g = Instance.new("ImageLabel")
				g.BackgroundTransparency, g.AnchorPoint, g.ZIndex = 1, Vector2.new(0.5, 0.5), o.z or 2
				g.Parent = self.f
				self.pool[n] = g
			end
			g.Image = "rbxassetid://" .. (Assets.img :: any)[PAGE[font] .. q[1][1]]
			g.ImageRectOffset, g.ImageRectSize = Vector2.new(q[1][2], q[1][3]), Vector2.new(cell, cell)
			g.Size, g.Position = UDim2.fromOffset(box, box), UDim2.fromOffset(x0 + q[2], (i - 0.5) * lh)
			g.ImageColor3, g.ImageTransparency, g.Visible = self.col, 1 - self.alpha, true
		end
	end
	for k = n + 1, #self.pool do self.pool[k].Visible = false end
	self.n = n
end
function T.color(self: any, c: Color3)
	if self.col == c then return end
	self.col = c
	for i = 1, self.n do self.pool[i].ImageColor3 = c end
	if self.plain then self.plain.TextColor3 = c end
end
function T.show(self: any, a: number)
	self.alpha = a
	for i = 1, self.n do self.pool[i].ImageTransparency = 1 - a end
	if self.plain then self.plain.TextTransparency = 1 - a end
end
-- step: 一字ずつ遅らせる秒（墨がにじむように現れる）
function T.fade(self: any, a: number, sec: number, step: number?)
	self.alpha = a
	for i = 1, self.n do Tween:Create(self.pool[i], TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, (step or 0) * i), { ImageTransparency = 1 - a }):Play() end
	if self.plain then Tween:Create(self.plain, TweenInfo.new(sec), { TextTransparency = 1 - a }):Play() end
end
function T.destroy(self: any)
	local i = table.find(all, self)
	if i then table.remove(all, i) end
	self.f:Destroy()
end
-- 字の絵が届かない時は、標準の文字に切り替える
task.spawn(function()
	local list = {}
	for k, id in Assets.img do if string.sub(k, 1, 4) == "type" then table.insert(list, "rbxassetid://" .. id) end end
	local fail = 0
	Content:PreloadAsync(list, function(_, st) if st == Enum.AssetFetchStatus.Failure or st == Enum.AssetFetchStatus.TimedOut then fail += 1 end end)
	if fail > 0 then Type.bad = true; for _, t in all do t:draw() end end
end)
return Type
