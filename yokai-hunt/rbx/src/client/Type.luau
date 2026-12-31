--!strict
-- 明朝と筆の文字。Roblox に和文の明朝が無いので、絵に焼いた字を一つずつ並べる（tools/rbx_ui.py）
local RS, Tween, Content = game:GetService("ReplicatedStorage"), game:GetService("TweenService"), game:GetService("ContentProvider")
local Shared = RS:WaitForChild("Shared")
local Glyph, Assets, Ruby = require(Shared:WaitForChild("Glyph")), require(Shared:WaitForChild("Assets")), require(Shared:WaitForChild("Ruby"))
local Type = { bad = false, onChange = {} :: { (boolean) -> () } }
local all: { any } = {}
local INKED = { m = "type_p", b = "type_r", k = "type_q" } -- 紙の上の字は、にじみ無し
local PAGE = { m = "type_m", b = "type_b", k = "type_k" }
local NOHEAD = "、。」』）！？…ーっゃゅょ"
local T = {}
T.__index = T
function Type.has(s: string, font: string): boolean
	for _, c in utf8.codes(s) do local ch = utf8.char(c); if ch ~= " " and ch ~= "　" and ch ~= "\n" and not (Glyph :: any)[font].map[ch] then return false end end
	return true
end
-- ink = 明るい紙の上に書く濃い字（にじみ無し）
-- o: font size color align(0 0.5 1) wide(折り返す幅px) pos anchor z alpha ruby(false でふりがな無し、"all" でやさしい漢字にも)
function Type.new(parent: Instance, o: any): any
	local f = Instance.new("Frame")
	f.BackgroundTransparency, f.Position, f.AnchorPoint, f.ZIndex = 1, o.pos or UDim2.new(), o.anchor or Vector2.zero, o.z or 2
	f.Size = UDim2.fromOffset(o.wide or 10, o.size)
	f.Parent = parent
	local t = setmetatable({ f = f, o = o, pool = {}, at = {}, n = 0, alpha = o.alpha or 1, col = o.color or Color3.new(1, 1, 1), text = "", w = 0, h = o.size }, T)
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
	if o.fit then -- 枠の幅に入りきらない時は、字を少し小さくする
		local long = 0
		for _, part in string.split(s, "\n") do long = math.max(long, (utf8.len(part) or 1) * z * (o.space or 1.04)) end
		if long > o.fit then z *= math.max(0.62, o.fit / long) end
	end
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
		local rows, long = 0, 0 -- 折り返した後の行数ぶん、高さを取る
		for _, part in string.split(s, "\n") do
			local wide = (utf8.len(part) or 1) * z * 1.02
			long = math.max(long, wide)
			rows += o.wide and math.max(1, math.ceil(wide / (o.wide - z))) or 1
		end
		self.w, self.h = o.wide or long, z * 1.45 * rows
		self.f.Size = UDim2.fromOffset(self.w, self.h)
		for _, g in self.pool do g.Visible = false end
		return
	end
	local font = o.font or "m"
	if font ~= "m" and not Type.has(s, font) then font = "m" end
	local F = (Glyph :: any)[font]
	-- 行に分ける
	local spans, head = o.ruby == false and {} or Ruby.of(s, o.ruby == "all"), {} :: { [number]: any }
	self.ruby = false
	for _, q in spans do if q[3] then head[q[1]] = q; self.ruby = true end end
	local lines: any, x, k = { { w = 0 } }, 0, 0
	local ends = 0
	for _, c in utf8.codes(s) do
		local ch = utf8.char(c)
		if ch == "\n" then table.insert(lines, { w = 0 }); x = 0; continue end
		k += 1
		local g = F.map[ch]
		local a = (g and g[4] or ch == " " and 0.3 or 1) * z * (o.space or 1.04)
		local q = head[k]
		local need = q and a * q[2] or a -- ふりがなの付く言葉は、途中で折らない
		if o.wide and x > 0 and x + need > o.wide and k > ends and not string.find(NOHEAD, ch, 1, true) then table.insert(lines, { w = 0 }); x = 0 end
		if q then ends = k + q[2] - 1 end
		local l = lines[#lines]
		if g then table.insert(l, { g, x + a / 2, k }) end
		x += a
		l.w = x
	end
	local w, lh = 0, z * (o.lead or 1.42)
	local tall = #lines > 1
	for _, l in lines do if #l > 1 then tall = false end end -- 一行に一字：縦書き
	local rz = z >= 28 and math.max(14, z * 0.36) or math.max(z * 0.5, math.min(z * 0.62, 8)) -- 大きな題字には、控えめに
	if #lines > 1 and not tall and #spans > 0 then lh = math.max(lh, z * 1.12 + rz) end
	for _, l in lines do w = math.max(w, l.w) end
	if self.plain then self.plain:Destroy(); self.plain = nil end
	self.w, self.h = w, lh * #lines
	self.f.Size = UDim2.fromOffset(o.wide or w, self.h)
	local n, cell = 0, F.cell
	local W = o.wide or w
	local where: { [number]: any } = {} -- 字の番号 → 中心の x, y
	local function put(G: any, page: string, q: any, size: number, cx: number, cy: number, at: number)
		n += 1
		local g = self.pool[n]
		if not g then
			g = Instance.new("ImageLabel")
			g.BackgroundTransparency, g.AnchorPoint, g.ZIndex = 1, Vector2.new(0.5, 0.5), o.z or 2
			g.Parent = self.f
			self.pool[n] = g
		end
		self.at[n] = at
		local box = size * G.cell / G.size
		g.Image = "rbxassetid://" .. (Assets.img :: any)[page .. q[1]]
		g.ImageRectOffset, g.ImageRectSize = Vector2.new(q[2], q[3]), Vector2.new(G.cell, G.cell)
		g.Size, g.Position = UDim2.fromOffset(box, box), UDim2.fromOffset(cx, cy)
		g.ImageColor3, g.ImageTransparency, g.Visible = self.col, 1 - self.alpha, true
	end
	for i, l in lines do
		local x0 = (W - l.w) * (o.align or 0.5)
		for _, q in l do
			if type(q) ~= "table" then continue end
			where[q[3]] = { x0 + q[2], (i - 0.5) * lh, i }
			put(F, o.ink and INKED[font] or PAGE[font], q[1], z, x0 + q[2], (i - 0.5) * lh, q[3])
		end
	end
	-- ふりがな：横書きは上、縦書きは右
	local R, page = (Glyph :: any).m, o.ink and INKED.m or PAGE.m
	local edge, row = -1e9, 0
	for _, q in spans do
		local a, b = where[q[1]], where[q[1] + q[2] - 1]
		if not q[3] or not a or not b then continue end
		local len = utf8.len(q[3]) :: number
		local along, cross = tall and 2 or 1, tall and a[1] + z * 0.5 + rz * 0.55 or a[2] - z * 0.5 - rz * 0.42
		local mid, base = (a[along] + b[along]) / 2, b[along] - a[along] + z
		local step = math.clamp(base / len, rz * 0.86, rz * 1.35)
		if a[3] ~= row then edge, row = -1e9, a[3] end
		local from = mid - step * (len - 1) / 2
		if not tall then from = math.max(from, edge + rz * 0.92) end -- 隣のふりがなと重ねない
		local k = 0
		for _, c in utf8.codes(q[3]) do
			local g = R.map[utf8.char(c)]
			if g then
				local p = from + step * k
				put(R, page, g, rz, tall and cross or p, tall and p or cross, q[1] + (q[2] - 1) * k / len)
				edge = p
			end
			k += 1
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
	for i = 1, self.n do Tween:Create(self.pool[i], TweenInfo.new(sec, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, (step or 0) * (self.at[i] or i)), { ImageTransparency = 1 - a }):Play() end
	if self.plain then Tween:Create(self.plain, TweenInfo.new(sec), { TextTransparency = 1 - a }):Play() end
end
function T.destroy(self: any)
	local i = table.find(all, self)
	if i then table.remove(all, i) end
	self.f:Destroy()
end
-- 絵が届かない時は標準の文字と図形に切り替え、届くまで取り直す
Type.report = nil :: ((string) -> ())?
task.spawn(function()
	local names, need = {}, {}
	for k, id in Assets.img do names["rbxassetid://" .. id] = k; if string.sub(k, 1, 4) == "type" or k == "ui" then table.insert(need, "rbxassetid://" .. id) end end
	for try = 1, 40 do
		local bad = {}
		pcall(function()
			Content:PreloadAsync(need, function(id, st)
				if st == Enum.AssetFetchStatus.Failure or st == Enum.AssetFetchStatus.TimedOut then table.insert(bad, (names[id] or id) .. "=" .. st.Name) end
			end)
		end)
		local now = #bad > 0
		if now ~= Type.bad then
			Type.bad = now
			for _, t in all do t:draw() end
			for _, f in Type.onChange do f(now) end
		end
		if Type.report and (now or try > 1) then Type.report(try .. ":" .. table.concat(bad, ",")) end
		if not now then return end
		task.wait(math.min(20, 3 + try))
	end
end)
return Type
