--!strict
-- マント・マフラー・腰布の ゆれ（見た目だけ、じぶんの 画面で うごかす）。
-- 布は 何段かに わかれて いて、段ごとに 風と からだの うごきに おくれて ついてくる。
local ClothFX = {}

type Seg = { w: Weld, p: BasePart, y: number, i: number, h: Vector3, tip: Vector3, c0: CFrame, rest: Vector3, d: Vector3, v: Vector3 }
type Chain = { kind: string, segs: { Seg }, dirty: boolean, ph: number, att: BasePart?, pos: Vector3?, vel: Vector3 }

-- hold … もとの 形に もどる つよさ、drag … はやさで なびく、wave … ひらひら（とまって いる とき・はしる とき）、clear … からだから はなす、free … はしると 風まかせに なる ぶん
local KIND: { [string]: any } = {
	s = { hold = 1, drag = 0.03, wave = { 0.2, 0.42 }, rate = { 2.6, 13 }, stiff = 95, clear = -0.1, side = 1, fall = 0.1, free = 0.55 },
	c = { hold = 1, drag = 0.036, wave = { 0.09, 0.24 }, rate = { 2, 11 }, stiff = 80, clear = 0.02, side = 1, fall = 0, free = 0 },
	f = { hold = 1.15, drag = 0.02, wave = { 0.05, 0.14 }, rate = { 2.2, 11 }, stiff = 120, clear = 0, side = -1, fall = 0, free = 0 },
	b = { hold = 1, drag = 0.032, wave = { 0.09, 0.24 }, rate = { 2.2, 11 }, stiff = 100, clear = 0.02, side = 1, fall = 0, free = 0 },
}
local FAR = 150
local BEND = math.cos(math.rad(32))
local chains: { [Instance]: { [string]: Chain } } = {}
ClothFX.chains = chains

function ClothFX.track(w: Instance)
	if not w:IsA("Weld") or w.Name ~= "ClothWeld" then
		return
	end
	local p = w.Parent
	local id = p and p:GetAttribute("Cloth")
	local h, tip = p and p:GetAttribute("Hinge"), p and p:GetAttribute("Tip")
	local m = p and p.Parent
	if typeof(id) ~= "string" or typeof(h) ~= "Vector3" or typeof(tip) ~= "Vector3" or not m or (tip - h).Magnitude < 0.01 then
		return
	end
	local set = chains[m]
	if not set then
		set = {}
		chains[m] = set
	end
	local kind = string.sub(id, 1, 1)
	local c = set[id]
	if not c then
		c = { kind = if KIND[kind] then kind else "c", segs = {}, dirty = true, ph = math.random() * 6, att = nil, pos = nil, vel = Vector3.zero }
		set[id] = c
	end
	for _, s in c.segs do
		if s.w == w then
			return
		end
	end
	local rest = (tip - h).Unit
	local a = w.Part0
	table.insert(c.segs, { w = w, p = p :: BasePart, y = (p :: BasePart).Size.Y, i = p:GetAttribute("Seg") or 0, h = h, tip = tip, c0 = w.C0, rest = rest, d = if a then a.CFrame:VectorToWorldSpace(rest) else rest, v = Vector3.zero })
	c.dirty = true
	w.AncestryChanged:Connect(function()
		if not w:IsDescendantOf(workspace) then
			for i, s in c.segs do
				if s.w == w then
					table.remove(c.segs, i)
					break
				end
			end
			if #c.segs == 0 and set[id] == c then
				set[id] = nil
				if next(set) == nil and chains[m] == set then
					chains[m] = nil
				end
			end
		end
	end)
end

-- もとの むき a を むき b に まわす（ねじらない）
local function swing(a: Vector3, b: Vector3): CFrame
	local ax = a:Cross(b)
	local s = ax.Magnitude
	if s < 1e-4 then
		return CFrame.identity
	end
	return CFrame.fromAxisAngle(ax / s, math.atan2(s, a:Dot(b)))
end

-- からだの なかへ 入らない むきに する
local function clear(l: Vector3, k: any, rest: Vector3): Vector3
	local lim = math.min(k.clear, rest.Z * k.side)
	local z = l.Z * k.side
	local x = math.clamp(l.X, -0.75, 0.75)
	l = Vector3.new(x, l.Y, if z < lim then lim * k.side else l.Z)
	return if l.Magnitude > 1e-3 then l.Unit else rest
end

local function sim(c: Chain, dt: number)
	local k = KIND[c.kind]
	local att = c.att :: BasePart
	local cf = att.CFrame
	local pos = cf.Position
	local v = if c.pos then (pos - c.pos) / dt else Vector3.zero
	c.pos = pos
	if v.Magnitude > 260 then
		v = Vector3.zero -- ワープは 風に しない
	end
	c.vel += (v - c.vel) * (1 - math.exp(-dt * 13))
	local air = -c.vel
	local sp = air.Magnitude
	if sp > 55 then
		air *= 55 / sp
	end
	local go = math.clamp(sp / 26, 0, 1)
	c.ph += dt * (k.rate[1] + (k.rate[2] - k.rate[1]) * go)
	local amp = k.wave[1] + (k.wave[2] - k.wave[1]) * go
	local n = #c.segs
	local turn = CFrame.identity
	local at: Vector3? = nil
	for i, s in c.segs do
		local u = i / n
		local a = amp * (0.35 + 0.9 * u)
		local ph = c.ph - i * 0.85
		-- 布の おもてに むかって ひらひら
		local wv = if c.kind == "s"
			then Vector3.new(math.sin(ph * 0.73 + 1) * a * 0.8, math.sin(ph) * a, 0)
			else Vector3.new(math.sin(ph * 0.61 + 2) * a * 0.4, 0, (math.sin(ph) + 0.35 * math.sin(ph * 2.3)) * a * k.side)
		local want = cf:VectorToWorldSpace(s.rest * k.hold * (1 - k.free * go)) + air * k.drag * (0.55 + 0.6 * u) - Vector3.new(0, k.fall * u * (1 - go), 0)
		want = cf:VectorToWorldSpace(clear(cf:VectorToObjectSpace(want), k, s.rest))
		local q = k.stiff * (1.25 - 0.75 * u) -- 先ほど おくれる
		s.v += ((want - s.d) * q - s.v * math.sqrt(q) * 1.05) * dt
		local d = s.d + s.v * dt
		d = if d.Magnitude > 1e-3 then d.Unit else want.Unit
		s.d = d
		-- 波は おくれの あとに のせる（なまって きえない ように）
		local l = clear(cf:VectorToObjectSpace(d) + wv, k, s.rest)
		if i > 1 then
			-- となりの 段と おれまがりすぎない
			local same = turn:VectorToWorldSpace(s.rest) -- 前の 段と おなじだけ まわった むき
			local dot = same:Dot(l)
			if dot < BEND then
				l = clear((l + same * ((BEND - dot) * 1.6)).Unit, k, s.rest)
			end
		end
		local rot = swing(s.rest, l)
		turn = rot
		local f = s.p.Size.Y / s.y -- 巨大化などで 大きさが かわった ぶん
		local o = at or s.h * f
		s.w.C0 = CFrame.new(o + rot:VectorToWorldSpace((s.c0.Position - s.h) * f)) * rot
		at = o + rot:VectorToWorldSpace((s.tip - s.h) * f)
	end
end

function ClothFX.step(dt: number, eye: Vector3?)
	dt = math.clamp(dt, 1 / 240, 1 / 24)
	for _, set in chains do
		for _, c in set do
			if c.dirty then
				c.dirty = false
				table.sort(c.segs, function(a, b)
					return a.i < b.i
				end)
				c.att = c.segs[1] and c.segs[1].w.Part0
			end
			local att = c.att
			if att and att.Parent and #c.segs > 0 then
				if eye and (att.Position - eye).Magnitude > FAR then
					c.pos = nil
				else
					sim(c, dt)
				end
			end
		end
	end
end

return ClothFX
