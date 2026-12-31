--!strict
-- つながりの図。大きな一枚を、窓からのぞく。一本指（左の釦）で動かし、二本指（輪）で拡大縮小、丸を押すと寄って文が出る
local RS, UIS, Run = game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Kz, Tale = require(Shared.Kizuna), require(Shared.Tale)
local W = {}
local INK, DARK, RED, BROWN = Color3.fromRGB(52, 42, 36), Color3.fromRGB(34, 26, 20), Color3.fromRGB(156, 40, 30), Color3.fromRGB(120, 98, 68)
local FACE, UNKNOWN, TAG = Color3.fromRGB(206, 190, 156), Color3.fromRGB(196, 180, 148), Color3.fromRGB(229, 214, 180)
local D, MAX = 54, 1.6
local TRY = { 0.5, 0.44, 0.56, 0.38, 0.62, 0.32, 0.68, 0.26, 0.74, 0.2, 0.8 } -- 言葉を置いてみる所
-- 線を、四角の中だけに切る（回した枠は、窓の外を隠せないため）
function W.clip(ax: number, ay: number, bx: number, by: number, w: number, h: number): (number?, number?, number?, number?)
	local t0, t1, dx, dy = 0, 1, bx - ax, by - ay
	for _, q in { { -dx, ax }, { dx, w - ax }, { -dy, ay }, { dy, h - ay } } do
		local p, r = q[1], q[2]
		if p == 0 then if r < 0 then return nil end
		else
			local t = r / p
			if p < 0 then t0 = math.max(t0, t) else t1 = math.min(t1, t) end
		end
	end
	if t0 >= t1 then return nil end
	return ax + dx * t0, ay + dy * t0, ax + dx * t1, ay + dy * t1
end
-- c: { make, px, text, button, img, done, word, page(紙), w, h, live() }
function W.new(c: any): any
	local make, px, text = c.make, c.px, c.text
	make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = c.img("chart_paper"), ZIndex = 41 }, c.page) -- 地図と同じ紙
	local view = make("Frame", { Position = UDim2.fromOffset(px(6), px(46)), Size = UDim2.fromOffset(px(c.w - 12), px(c.h - 76)), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 42 }, c.page)
	local lines = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 42 }, view)
	local map = make("Frame", { Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 43 }, view)
	local scale = make("UIScale", {}, map)
	local top = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 46 }, view) -- 言葉。図と一緒には大きくせず、窓の中の、空いた所へ置く
	local folk: { [string]: number } = {}
	for i, q in Tale.folk do folk[q.name] = i end
	local node: { [string]: any }, ties = {}, {}
	local x0, y0, x1, y1 = 0, 0, 0, 0
	local function round(z: number, parent: Instance, color: Color3, zi: number): any
		local o = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px(z), px(z)), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = zi }, parent)
		make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o)
		return o
	end
	local function plate(size: number, color: Color3): any
		local b = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = TAG, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false, ZIndex = 46 }, top)
		make("UICorner", { CornerRadius = UDim.new(0, px(3)) }, b)
		local up = make("UIScale", {}, b)
		local t = text({ size = size, ruby = "all", ink = true, anchor = Vector2.new(0.5, 0.5), color = color, z = 47 }, b)
		local o = { b = b, t = t, up = up, w = 0, h = 0, on = false }
		function o.set(q: string)
			t:set(q)
			local rz = t.ruby and px(size * 0.58) or 0 -- ふりがなの分だけ、上を空ける
			o.w, o.h, o.on = t.w + px(8), px(size + 4) + rz, q ~= ""
			b.Size, t.f.Position = UDim2.fromOffset(o.w, o.h), UDim2.new(0.5, 0, 0.5, rz / 2)
		end
		return o
	end
	local function add(name: string, q: any, kin: string?)
		local d = q.d or (kin and 40 or D)
		local f = make("Frame", { Position = UDim2.fromOffset(px(q.x), px(q.y)), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 44 }, map)
		local o = { name = name, q = q, d = d, f = f, kin = kin, rim = round(d, f, INK, 44) }
		o.face = round(d - 6, f, FACE, 45)
		if not kin then
			local c4 = q.cut
			o.pic = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = c.img(Tale.folk[folk[name]].img), ImageRectOffset = Vector2.new(c4[1], c4[2]), ImageRectSize = Vector2.new(c4[3], c4[3]), ZIndex = 45 }, o.face)
			make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, o.pic)
		end
		o.mark = text({ size = d * 0.5, ruby = false, ink = true, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, 0.5), color = BROWN, z = 46 }, f)
		o.tag = plate(d > 60 and 15 or kin and 12 or 13, DARK)
		o.small = make("UIScale", {}, f)
		node[name] = o
		x0, y0, x1, y1 = math.min(x0, q.x), math.min(y0, q.y), math.max(x1, q.x), math.max(y1, q.y)
	end
	for name, q in Kz.node do if folk[name] then add(name, q) end end
	for _, q in Kz.kin do if node[q.of] then add(q.name, q, q.of) end end
	for _, t in Kz.tie do
		local a, b = node[t[1]], node[t[2]]
		if a and b then
			local f = make("Frame", { Position = UDim2.fromOffset(px((a.q.x + b.q.x) / 2), px((a.q.y + b.q.y) / 2)), Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1, ZIndex = 43 }, map)
			local o = { a = a, b = b, t = t, f = f, tag = plate(11, t[4] and RED or DARK), dots = {}, bar = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = t[4] and RED or INK, BorderSizePixel = 0, Visible = false, ZIndex = 42 }, lines) }
			local len = math.sqrt((a.q.x - b.q.x) ^ 2 + (a.q.y - b.q.y) ^ 2) -- まだ分からない線は、点々
			local from, to = a.d / 2 + 4, len - b.d / 2 - 4
			for s = from, to, 9 do
				local k = s / len - 0.5
				local dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(px((b.q.x - a.q.x) * k), px((b.q.y - a.q.y) * k)), Size = UDim2.fromOffset(px(3), px(3)), BackgroundColor3 = BROWN, BorderSizePixel = 0, Visible = false, ZIndex = 42 }, f)
				make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, dot)
				table.insert(o.dots, dot)
			end
			table.insert(ties, o)
		end
	end
	x0 -= 60; y0 -= 50; x1 += 60; y1 += 70
	---------------------------------------------------------------- 見る場所
	local s, ox, oy = 1, 0, 0 -- 大きさと、名無しの場所（窓の左上から）
	local vw, vh = px(c.w - 12), px(c.h - 76)
	local fit = math.min(vw / px(x1 - x0), vh / px(y1 - y0))
	local wide = 0
	local at: any = nil -- 押した人
	local aim: any = nil -- 寄っていく先
	local function place()
		s = math.clamp(s, fit, MAX)
		-- 端より外へは動かない。文が出ている間は、その幅だけ右へ寄れる
		local function hold(o: number, v: number, a: number, b: number): number
			local lo, hi = v - px(b) * s, -px(a) * s
			if lo > hi then return (lo + hi) / 2 end
			return math.clamp(o, lo, hi)
		end
		ox, oy = hold(ox, vw, x0, x1 + wide / s), hold(oy, vh, y0, y1)
		map.Position, scale.Scale = UDim2.fromOffset(ox, oy), s
		-- 丸：端で切れないよう、端に近いほど小さくして消す。名は、いつも読める大きさで、窓の中に置く
		local R, up = vw - px(wide), math.clamp(s, 0.84, 1.1)
		local taken: { any } = {}
		for _, o in node do
			local x, y, rad = ox + px(o.q.x) * s, oy + px(o.q.y) * s, px(o.d / 2) * s
			local room = math.min(x, R - x, y, vh - y) - 1
			local k = math.clamp(room / rad, 0, 1)
			o.sx, o.sy, o.r, o.k = x, y, rad * k, k
			o.small.Scale = math.max(k, 0.01)
			o.f.Visible = o.here and k > 0.35
			if o.f.Visible then table.insert(taken, { x, y, o.r * 0.86, o.r * 0.86 }) end
			local g = o.tag
			g.b.Visible = o.f.Visible and g.on and k > 0.6
			if g.b.Visible then
				local w, h = g.w * up / 2, g.h * up / 2
				local gx, gy = math.clamp(x, w + 1, math.max(w + 1, R - w - 1)), math.min(y + o.r + h + 1, vh - h)
				g.up.Scale, g.b.Position = up, UDim2.fromOffset(gx, gy)
				table.insert(taken, { gx, gy, w, h })
			end
		end
		-- 線と、関係の言葉。言葉は、見えている線の上の、何にも重ならない所へ。空きが無ければ出さない
		for turn = 1, 2 do
			for _, o in ties do
				local mine = at == nil or o.a == at or o.b == at
				if mine ~= (turn == 1) then continue end
				local ax, ay, bx, by = W.clip(o.a.sx, o.a.sy, o.b.sx, o.b.sy, vw, vh)
				o.bar.Visible = o.on and ax ~= nil
				o.tag.b.Visible = false
				if not (ax and ay and bx and by and o.on) then continue end
				local l = math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
				o.bar.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
				o.bar.Size = UDim2.fromOffset(l, math.max(1, px(o.t[4] and 3.2 or 1.4) * math.clamp(s, 0.6, 1.4)))
				o.bar.Rotation = math.deg(math.atan2(by - ay, bx - ax))
				local g = o.tag
				if not g.on or s < 0.6 then continue end
				local w, h = g.w * up / 2, g.h * up / 2
				for _, k in TRY do
					local x, y = ax + (bx - ax) * k, ay + (by - ay) * k
					local free = x > w and x < R - w and y > h and y < vh - h
					if free then for _, q in taken do if math.abs(q[1] - x) < q[3] + w and math.abs(q[2] - y) < q[4] + h then free = false break end end end
					if free then
						g.up.Scale, g.b.Position, g.b.Visible = up, UDim2.fromOffset(x, y), true
						table.insert(taken, { x, y, w, h })
						break
					end
				end
			end
		end
	end
	local function zoom(k: number, x: number, y: number) -- 指の所を動かさずに、大きさを変える
		local n = math.clamp(s * k, fit, MAX)
		ox, oy = x - (x - ox) * n / s, y - (y - oy) * n / s
		s = n
		place()
	end
	local function go(x: number, y: number, n: number, cx: number?) aim = { x = x, y = y, s = math.clamp(n, fit, MAX), cx = cx or 0.5 } end
	---------------------------------------------------------------- 押した人の文
	local card = make("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -px(2), 0, px(2)), Size = UDim2.new(0, px(184), 1, -px(4)), BackgroundColor3 = Color3.fromRGB(238, 229, 205), BorderSizePixel = 0, Visible = false, ZIndex = 50 }, view)
	make("UIStroke", { Color = BROWN, Transparency = 0.3, Thickness = 1 }, card)
	local roll = make("ScrollingFrame", { ClipsDescendants = true, Position = UDim2.fromOffset(0, px(4)), Size = UDim2.new(1, 0, 1, -px(8)), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = px(3), ScrollBarImageColor3 = BROWN, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ZIndex = 50 }, card)
	local cn = text({ size = 21, font = "b", ruby = "all", align = 0, ink = true, pos = UDim2.fromOffset(px(12), px(11)), color = DARK, z = 51 }, roll)
	local cr = text({ size = 11, ruby = "all", align = 0, ink = true, wide = 160, pos = UDim2.fromOffset(px(12), px(46)), color = RED, z = 51 }, roll)
	local cb = text({ size = 12, align = 0, lead = 1.6, ink = true, wide = 156, color = DARK, z = 51 }, roll)
	local ct = {}
	for i = 1, 13 do ct[i] = text({ size = 11, ruby = "all", align = 0, ink = true, wide = 160, color = i == 1 and RED or DARK, z = 51 }, roll) end
	local more = text({ size = 11, ruby = "all", ink = true, anchor = Vector2.new(0.5, 1), pos = UDim2.new(0.5, 0, 1, -px(3)), color = BROWN, z = 52 }, card):set("つづきは、上へなぞる")
	local function pick(o: any)
		at = o
		card.Visible = o ~= nil
		wide = o and 186 or 0
		if not o then return end
		local i = folk[o.name]
		cn:set(o.met and o.name or "？？？")
		cr:set(not o.met and "" or i and Tale.folk[i].role or o.kin .. "の縁者")
		cb:set(not o.met and "まだ、出会っていない。" or i and c.word(i) or "")
		local ends: { number } = {}
		local y, n = px(46) + (o.met and cr.h + px(10) or 0), 1
		cb.f.Position = UDim2.fromOffset(px(12), y)
		if cb.text ~= "" then y += cb.h + px(12) end
		for _, t in ct do t:set("") end
		-- その人と、つながる人が、みんな入る大きさに寄せる
		local ax, ay, bx, by = o.q.x, o.q.y, o.q.x, o.q.y
		for _, t in ties do
			local other = t.a == o and t.b or t.b == o and t.a or nil
			if not other or not other.here then continue end
			ax, ay, bx, by = math.min(ax, other.q.x), math.min(ay, other.q.y), math.max(bx, other.q.x), math.max(by, other.q.y)
			if o.met and t.on and t.t[3] ~= "" and n < #ct then
				if n == 1 then ct[1]:set("つながり"); ct[1].f.Position = UDim2.fromOffset(px(12), y); y += px(22) end
				n += 1
				ct[n]:set(other.name .. "　" .. t.t[3]); ct[n].f.Position = UDim2.fromOffset(px(12), y)
				y += ct[n].h + px(7)
				table.insert(ends, y - px(3))
			end
		end
		roll.CanvasSize, roll.CanvasPosition = UDim2.fromOffset(0, y), Vector2.zero
		local tall = vh - px(12) -- 入りきらない時は、行の切れ目で止めて、続きがあると知らせる
		more.f.Visible = y > tall
		if y > tall then
			tall -= px(20)
			local stop = tall
			for _, e in ends do if e <= tall then stop = e end end
			tall = stop
		end
		roll.Size = UDim2.new(1, 0, 0, tall)
		local R = vw - px(wide)
		go((ax + bx) / 2, (ay + by) / 2 + 8, math.min(1.3, R / px(bx - ax + 92), vh / px(by - ay + 100)), R / 2 / vw)
	end
	---------------------------------------------------------------- 指
	local fingers: { any }, moved, gap = {}, 0, 0
	local function spot(i: any): (number, number) local p = view.AbsolutePosition; return i.Position.X - p.X, i.Position.Y - p.Y end
	local function inside(x: number, y: number): boolean return x >= 0 and y >= 0 and x <= vw and y <= vh and not (card.Visible and x > vw - px(186)) end
	UIS.InputBegan:Connect(function(i)
		if not c.live() then return end
		if i.UserInputType ~= Enum.UserInputType.Touch and i.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		local x, y = spot(i)
		if #fingers >= 2 or not inside(x, y) then return end
		if #fingers == 0 then moved = 0 else moved = 99 end
		table.insert(fingers, { i = i, x = x, y = y })
		aim, gap = nil, 0
	end)
	UIS.InputChanged:Connect(function(i)
		if not c.live() then table.clear(fingers) return end
		if i.UserInputType == Enum.UserInputType.MouseWheel then
			local x, y = spot(i)
			if inside(x, y) then aim = nil; zoom(1.15 ^ i.Position.Z, x, y) end
			return
		end
		for _, f in fingers do
			if f.i == i or (i.UserInputType == Enum.UserInputType.MouseMovement and f.i.UserInputType == Enum.UserInputType.MouseButton1) then
				local x, y = spot(i)
				moved += math.abs(x - f.x) + math.abs(y - f.y)
				if #fingers == 1 then
					if moved > px(6) then ox += x - f.x; oy += y - f.y; f.x, f.y = x, y; place() end
				else
					local a, b = fingers[1], fingers[2]
					local mx, my, l0 = (a.x + b.x) / 2, (a.y + b.y) / 2, math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
					f.x, f.y = x, y
					local nx, ny, l1 = (a.x + b.x) / 2, (a.y + b.y) / 2, math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
					ox += nx - mx; oy += ny - my
					zoom(l1 / math.max(l0, 8), nx, ny)
				end
				return
			end
		end
	end)
	local function hit(x: number, y: number): any
		local best, far = nil, 1e9
		for _, o in node do
			if o.f.Visible then
				local l = math.sqrt((o.sx - x) ^ 2 + (o.sy - y) ^ 2)
				if l < math.max(px(o.d / 2 + 6) * s, px(18)) and l < far then best, far = o, l end
			end
		end
		return best
	end
	UIS.InputEnded:Connect(function(i)
		for k, f in fingers do
			if f.i == i or (i.UserInputType == Enum.UserInputType.MouseButton1 and f.i.UserInputType == i.UserInputType) then
				table.remove(fingers, k)
				if #fingers == 0 and moved <= px(6) and c.live() then pick(hit(f.x, f.y)) end
				return
			end
		end
	end)
	Run.RenderStepped:Connect(function(dt)
		if not aim or not c.live() then return end
		local k, tx, ty = 1 - math.exp(-dt * 9), vw * aim.cx - px(aim.x) * aim.s, vh / 2 - px(aim.y) * aim.s
		ox += (tx - ox) * k; oy += (ty - oy) * k; s += (aim.s - s) * k
		local wasx, wasy = ox, oy
		place()
		if math.abs(aim.s - s) < 0.004 and (math.abs(tx - ox) + math.abs(ty - oy) < 1 or math.abs(wasx - ox) + math.abs(wasy - oy) > 0) then aim = nil end
	end)
	---------------------------------------------------------------- 書き直す
	local o = { view = view, pick = function(name: string?) pick(name and node[name] or nil) end, node = node, ties = ties, zoom = zoom, at = function() return at and at.name, s, ox, oy end }
	function o.draw()
		local n = c.done()
		for name, q in node do
			local met = if q.kin then c.word(folk[q.kin]) ~= nil and n >= node[q.kin].q.ch and (not q.q.key or c.open({ key = q.q.key })) else c.word(folk[name]) ~= nil and n >= (if q.q.ch >= 6 then 0 else q.q.ch)
			q.met = met
			q.here = q.kin == nil or met
			q.rim.BackgroundColor3 = not met and Color3.fromRGB(140, 120, 92) or q.q.was and RED or INK
			q.face.BackgroundColor3 = met and FACE or UNKNOWN
			if q.pic then q.pic.Visible = met; q.pic.ImageColor3 = Tale.folk[folk[name]].shade and Color3.fromRGB(20, 16, 14) or Color3.new(1, 1, 1) end
			q.mark:set(not met and "？" or q.kin and utf8.char(utf8.codepoint(name, 1)) or "")
			q.tag.set(not met and "" or folk[name] and Tale.folk[folk[name]].shade and "？？？" or name)
		end
		for _, t in ties do
			local seen = t.a.here and t.b.here
			-- 二人を知っていても、土地の章を終えるまで、関係は伏せる
			t.on = seen and t.a.met and t.b.met and not t.t[5] and n >= math.max(t.a.q.ch or 0, t.b.q.ch or 0)
			t.tag.set(t.on and t.t[3] or "")
			for _, d in t.dots do d.Visible = seen and not t.on end
		end
		pick(nil)
		-- 開いた時は、いちばん新しく終えた章の辺りから
		local x, y, k = 0, 0, 0
		if n > 0 then for _, q in node do if not q.kin and q.met and q.q.ch == math.min(n, 8) and q.q.ch > 0 then x += q.q.x; y += q.q.y; k += 1 end end end
		s = 0.9
		if k > 0 then x /= k * 2; y /= k * 2 end
		ox, oy, aim = vw / 2 - px(x) * s, vh / 2 - px(y) * s, nil
		place()
	end
	function o.all() pick(nil); go((x0 + x1) / 2, (y0 + y1) / 2, fit) end
	return o
end
return W
