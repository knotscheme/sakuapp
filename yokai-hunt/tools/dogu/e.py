p='rbx/src/client/Talk.luau'; s=open(p).read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r('''	-- 頭の上は、名前や行き先と重なって読みづらい。体の右どなり、肩の高さに一枚だけ出す
	local W, H = 56, 118
''','''	-- 頭の上は、名前や行き先と重なって読みづらい。体の横、肩の高さに一枚だけ出す。
	-- ほかの人の札は少し小さく、自分から遠い側へ。自分の体に掛かる時は、画面の端の方へ逃がす（Talk.step）
	local mine = p == me
	local W, H = mine and 56 or 46, mine and 118 or 97
''')
r("StudsOffset = Vector3.new(1.9, 0.3, 0), SizeOffset = Vector2.new(0.5, 0)","StudsOffset = Vector3.new(mine and 1.9 or 0, 0.3, 0), SizeOffset = Vector2.new(mine and 0.5 or 0, 0)")
r("	up[p.UserId] = g\n","	up[p.UserId] = g\n	g:SetAttribute(\"Far\", not mine)\n	if not mine then Talk.aside() end\n")
r('n then Ink.fuda(n, 112, put, c) else Ink.word(s, 112, put, c)','n then Ink.fuda(n, H - 6, put, c) else Ink.word(s, H - 6, put, c)')
r('''local seen: { [string]: number } = {}
''','''local seen: { [string]: number } = {}
-- ほかの人の札の置き場所。自分の体・右下のボタンと重ならない側を、画面の座標で選ぶ
local LEFT: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Talk.aside()
	local cam = workspace.CurrentCamera
	local r0 = me.Character and me.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not cam then return end
	local view = cam.ViewportSize
	local function span(r: BasePart): (number, number, number) -- 画面での真ん中と、体の幅の半分
		local v = cam:WorldToViewportPoint(r.Position)
		return v.X, v.Z > 0 and view.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2)) / v.Z * 1.7 or 0, v.Z
	end
	for id, g in up do
		local r = g:GetAttribute("Far") and g.Adornee
		if not r or not r.Parent then continue end
		local x, w, z = span(r)
		if z <= 0 then continue end
		local W = g.Size.X.Offset
		local function cost(c: number): number
			local e = 0
			if r0 then local a, b = span(r0); e += math.max(0, b + W / 2 + 6 - math.abs(c - a)) * 3 end
			e += math.max(0, W / 2 + 8 - c) * 4 + math.max(0, c + W / 2 + 8 - view.X) * 4
			if Hud.touch then e += math.max(0, c + W / 2 - (view.X - 250)) end
			return e
		end
		local gap = w + W / 2 + 4
		local a, b = cost(x + gap), cost(x - gap)
		local left = LEFT[g]
		if left == nil or math.abs(a - b) > 24 then left = b < a - 1 end -- 左右へ、ちらちら動かさない
		LEFT[g] = left
		local c = x + (left and -gap or gap)
		if r0 then -- どちらでも掛かるなら、自分の体の外まで押し出す
			local a0, b0 = span(r0)
			local need = b0 + W / 2 + 6
			if math.abs(c - a0) < need then c = a0 + (c < a0 and -need or need) end
		end
		g.SizeOffset = Vector2.new((math.clamp(c, W / 2 + 8, view.X - W / 2 - 8) - x) / W, 0)
	end
end
''')
r('''function Talk.step(on: boolean)
	if not btn''','''function Talk.step(on: boolean)
	if next(up) then Talk.aside() end
	if not btn''')
open(p,'w').write(s)
