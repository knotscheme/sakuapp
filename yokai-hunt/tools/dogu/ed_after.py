p='rbx/src/client/After.luau'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a[:70]); s=s.replace(a,b)
# 一 → 二：鳴るはずのない鐘
r("S[1] = { sec = 21, cam","S[1] = { sec = 29, cam")
r("	return o + Vector3.new(-1.2, 1.7, 1.5 - (t - 15.2) * 0.12) * M, o + Vector3.new(0.5, 1.5, 11) * M, 46\nend, open","""	local u = math.clamp((t - 19.6) / 6, 0, 1); u = u * u * (3 - 2 * u) -- 鐘の音に、顔を上げる
	return o + Vector3.new(-1.2, 1.7, 1.5 - (t - 15.2) * 0.12) * M, o + Vector3.new(0.5 + u * 2.5, 1.5 + u * 5.5, 11) * M, 46
end, open""")
r("""	c.at(16.4, function() c.say("nanashi9") end)
""","""	c.at(16.4, function() c.say("nanashi9") end)
	c.at(19.8, function() Fx.sound("bell", nil, 0.75, 0.42) end) -- 二章の鐘と、同じ音
	c.at(20.8, function() c.text("山の方で、鐘が、一つ。", 3.0) end)
	c.at(24.4, function() c.text("……あの寺に、鐘は、もう無いはずだ。", 4.0) end)
""")
# 三 → 四：鈴の紐は、絹
r("""S[3] = { sec = 24, cam = function(t: number)
	local o = Stage.at(0, 110)
""","""S[3] = { sec = 33, cam = function(t: number)
	local o = Stage.at(0, 110)
	if t > 20 then local u = math.clamp((t - 22.4) / 7, 0, 1); u = u * u * (3 - 2 * u); return o + Vector3.new(-0.62 - u * 0.5, 0.62 + u * 0.3, -1.5 - u * 0.9) * M, o + Vector3.new(u * 0.5, 0.18 + u * 2.3, u * 2.0) * M, 40 + u * 8 end
""")
r("""「四」""","""「四」""") if False else None
r("""		c.at(7.0, function() c.text("書いた覚えは、ない。……自分の、字だ。", 4.6) end)
	end)
end, shut = function(c: any) if c.book then c.book:Destroy() end end }
""","""		c.at(7.0, function() c.text("書いた覚えは、ない。……自分の、字だ。", 4.6) end)
	end)
	-- 帳面を閉じると、足元に、小夜の鈴。紐は絹で、穴の外へ伸びている
	c.silk = {}
	local function bit(shape: any, size: Vector3, color: Color3, mat: any, cf: CFrame): any
		local p = Fx.spot(cf.Position)
		p.Shape, p.Size, p.Color, p.Material, p.Transparency, p.CFrame = shape, size, color, mat, 1, cf
		table.insert(c.silk, p)
		return p
	end
	local base = o + Vector3.new(0, 0.085, 0) * M
	c.suzu = { bit(Enum.PartType.Ball, Vector3.one * 0.16 * M, Color3.fromRGB(176, 128, 52), Enum.Material.Metal, CFrame.new(base)), bit(Enum.PartType.Cylinder, Vector3.new(0.018, 0.168, 0.168) * M, Color3.fromRGB(120, 82, 30), Enum.Material.Metal, CFrame.new(base) * CFrame.Angles(0, 0, math.pi / 2)) }
	c.thread = {}
	local function way(u: number): Vector3 -- 床を少し這ってから、ゆるく弧を描いて昇る
		return base + Vector3.new(0.9 * math.sin(u * 2.6) * u, 0.07 - 0.13 * math.sin(math.min(1, u * 5) * math.pi) * 0.5 + 6.5 * u ^ 2.2, 5.5 * u) * M
	end
	for i = 1, 60 do
		local a, b = way((i - 1) / 60), way(i / 60)
		c.thread[i] = bit(Enum.PartType.Cylinder, Vector3.new((b - a).Magnitude * 1.06, 0.011 * M, 0.011 * M), Color3.fromRGB(236, 228, 212), Enum.Material.Neon, CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0))
	end
	c.at(19.4, function() c.book.ImageTransparency = 0; ease(c.book, 0.8, { ImageTransparency = 1 }); for _, l in c.book:GetChildren() do l.Visible = false end end)
	c.at(20.2, function() for _, p in c.suzu do p.Transparency = 0 end; ease(black, 1.0, { BackgroundTransparency = 1 }); Fx.sound("suzu", nil, 0.6, 0.8) end)
	c.at(21.4, function() c.text("小夜の、鈴。……紐は、絹だ。", 3.6) end)
	for i, p in c.thread do c.at(21.8 + i * 0.09, function() ease(p, 0.4, { Transparency = 0.12 }) end) end
	c.at(26.4, function() Fx.sound("suzu", nil, 0.35, 0.6); c.text("糸は、穴の外へ、続いている。……蚕の谷の、方へ。", 5.0) end)
end, shut = function(c: any) if c.book then c.book:Destroy() end; for _, p in c.silk do p:Destroy() end end }
""")
# 四 → 五：反物に縫い付けた、花街の札
r("S[4] = { sec = 25, cam","S[4] = { sec = 33, cam")
r("""ずっと前に、織られている。", 4.4) end)
end, shut""","""ずっと前に、織られている。", 4.4) end)
	c.at(25.2, function() -- 反物の端に、小さな札
		local f = c.book
		if not f then return end
		Fx.sound("paper", nil, 0.7, 0.9)
		local W, H = px(74), px(150)
		local t = make("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, px(60), 0.30, -px(14)), Size = UDim2.fromOffset(W, H), Rotation = 7, BackgroundColor3 = Color3.fromRGB(214, 198, 162), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 9 }, f)
		local edge = make("UIStroke", { Color = Color3.fromRGB(74, 50, 34), Thickness = 1.5, Transparency = 1 }, t)
		make("UIGradient", { Rotation = 80, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 176, 146)) }, t)
		local bead = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromOffset(px(9), px(9)), ImageColor3 = Color3.fromRGB(120, 26, 20), ImageTransparency = 1, ZIndex = 10 }, t) -- 縫い留めた、赤い糸
		ease(t, 0.8, { BackgroundTransparency = 0, Rotation = 3, Position = UDim2.new(0.5, px(60), 0.30, 0) })
		ease(edge, 0.8, { Transparency = 0.2 }); ease(bead, 0.8, { ImageTransparency = 0 })
		for i, w in { "花", "街", "揚", "屋" } do
			Type.new(t, { size = px(i < 3 and 30 or 22), font = "b", ink = true, ruby = false, anchor = Vector2.new(0.5, 0.5), pos = UDim2.fromScale(0.5, ({ 0.25, 0.47, 0.69, 0.86 })[i]), color = i < 3 and Color3.fromRGB(110, 20, 14) or Color3.fromRGB(28, 20, 16), z = 11, alpha = 0 }):set(w):fade(1, 1.0)
		end
	end)
	c.at(26.6, function() c.text("端に、札が、縫い付けてある。……花街の、揚屋。", 5.4) end)
end, shut""")
# 五 → 六：声の無い、里の灯り
r("S[5] = { sec = 22, base","S[5] = { sec = 33, base")
r("""……連れの、覚えも。", 4.8) end)
end }
""","""……連れの、覚えも。", 4.8) end)
	c.at(21.8, function() -- 帰り道：霧の向こうに、里の灯り
		ease(black, 1.0, { BackgroundTransparency = 0 })
		c.at(1.0, function()
			local f = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 7 }, gui)
			c.town = f
			for i = 0, 5 do -- 地に溜まる霧
				local g = pic("glow", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.08 + i * 0.17, 0.60 + (i % 2) * 0.04), Size = UDim2.fromScale(0.42, 0.34), ImageColor3 = Color3.fromRGB(64, 74, 78), ImageTransparency = 1, ZIndex = 7 }, f)
				ease(g, 1.8, { ImageTransparency = 0.72 })
				Tween:Create(g, TweenInfo.new(9), { Position = g.Position + UDim2.fromScale(0.03, 0) }):Play()
			end
			local rng = Random.new(31)
			for i = 1, 31 do -- 数は、三十一
				local row = i % 3
				local x, y = 0.24 + (i - 1) / 30 * 0.52 + rng:NextNumber(-0.012, 0.012), 0.47 + row * 0.035 - math.sin((i - 1) / 30 * math.pi) * 0.05
				local d = px(2.6 + row * 0.9)
				local a = pic("glow", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(d * 9, d * 9), ImageColor3 = Color3.fromRGB(255, 150, 64), ImageTransparency = 1, ZIndex = 8 }, f)
				local b = pic("disc", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(d, d * 1.35), ImageColor3 = Color3.fromRGB(255, 214, 150), ImageTransparency = 1, ZIndex = 9 }, f)
				c.at(0.2 + rng:NextNumber(0, 1.4), function() ease(a, 1.0, { ImageTransparency = 0.45 }); ease(b, 1.0, { ImageTransparency = 0.05 }) end)
			end
		end)
	end)
	c.at(23.6, function() c.text("帰り道。里の灯りが、見えてきた。", 3.6) end)
	for i = 0, 4 do c.at(23.4 + i * 0.62, function() Fx.sound("step_wood", nil, 0.22, 0.7) end) end -- 足音が、止まる
	c.at(28.0, function() c.text("……声が、一つも、しない。", 4.0) end)
end, shut = function(c: any) if c.town then c.town:Destroy() end end }
""")
open(p,'w').write(s)
