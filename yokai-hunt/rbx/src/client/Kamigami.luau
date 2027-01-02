--!strict
-- 刀に宿る神（鳴神・底守・雨姫・灯守）。奥義の最後に、相手の後ろへ巨きく現れ、刀ごとの一撃を下ろす。形は利用者の三面図から（tools/kami_kata.py）
-- local g = Kamigami.new("kaminari", 足元, 向き)  g.rise(当たるまで)  g.stop()
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Table = require(Shared:WaitForChild("Kamisama")) :: any
local Fx = require(script.Parent:WaitForChild("Fx")) :: any
local Kamigami: any = {} -- now: いま立っている神
local function ease(u: number): number u = math.clamp(u, 0, 1); return u * u * (3 - 2 * u) end
local function out(u: number): number u = math.clamp(u, 0, 1); return 1 - (1 - u) ^ 3 end
local A = CFrame.Angles
-- k: 一単位（三面図の百点）の大きさ, up: 足元の高さ, far: 相手からの距離
local LOOK = {
	kaminari = { k = 6.2, up = 0.5, far = 9, lamp = Color3.fromRGB(190, 170, 255) }, naraku = { k = 6.6, up = -1.2, far = 11, lamp = Color3.fromRGB(70, 170, 255) },
	namidaame = { k = 6.0, up = 1.4, far = 9, lamp = Color3.fromRGB(255, 150, 160) }, ieji = { k = 6.2, up = 0.6, far = 9, lamp = Color3.fromRGB(255, 176, 90) },
} :: { [string]: any }
local function V(x: number, y: number, z: number): Vector3 return Vector3.new(-x, z, y) / 100 end -- 三面図の点（x, 奥, 高さ）→ こちらの向き
local function turn(p: Vector3, r: CFrame): CFrame return CFrame.new(p) * r * CFrame.new(-p) end
-- 部品ごとの動き。t: 出てからの秒, w: 構え 0→1, h: 打ち下ろし 0→1（当たる時に 1）, a: 当たってからの秒
local POSE: { [string]: (string, number, number, number, number) -> CFrame } = {
	kaminari = function(n, t, w, h, a)
		local b = math.sin(t * 2.2) * 0.03
		local arm, side = string.match(n, "^Ude([ABC])([LR])$")
		if arm then -- 六本の腕。ばちを振りかぶり、上から順に打ち下ろす
			local s = side == "L" and 1 or -1
			local p = arm == "A" and V(60 * s, 2, 336) or arm == "B" and V(62 * s, 16, 322) or V(62 * s, 22, 350)
			local o = arm == "A" and 1.5 or arm == "B" and 0.9 or 0.35
			local up, down = arm == "A" and 1.9 or arm == "B" and 1.0 or 0.45, arm == "A" and -0.15 or arm == "B" and 0.9 or 1.55
			return turn(p, A(up * w * (1 - h) - down * h + b * 2 * o, 0, -s * (0.25 * w * (1 - h) - 0.30 * h)))
		end
		if n == "Wa" then return turn(V(0, 78, 412), A(0, 0, t * 0.9 + 3 * h)) end
		if n == "Head" then return turn(V(0, 0, 375), A(0.16 * w - 0.42 * h, 0, b)) end
		if n == "Nuno" then return turn(V(0, 10, 420), A(b * 2 + 0.10 * math.sin(t * 7) * (w + h) * 0.5, 0, b)) end
		if n == "Kumo" then return turn(V(0, 0, 200), A(0, 0.10 * math.sin(t * 1.3), b)) end
		return A(-0.05 * h, 0, 0)
	end,
	naraku = function(n, t, w, h, _)
		local side = string.match(n, "^Ude([LR])$")
		if side then -- 大きな岩の腕を振りかぶり、檻ごと握り潰す
			local s = side == "L" and 1 or -1
			return turn(V(98 * s, 0, 330), A(1.5 * w * (1 - h) + 1.25 * h, -s * 0.50 * h, s * (-0.55 * w * (1 - h) + 0.30 * h)))
		end
		if n == "Hone" then local k = 1 + 0.02 * math.sin(t * 3) + 0.10 * w; return turn(V(0, 60, 350), CFrame.identity) * CFrame.new(0, 0.06 * (k - 1), 0) * A(0.10 * w - 0.22 * h, 0, 0) end
		if n == "Head" then return turn(V(0, 0, 375), A(0.20 * w - 0.45 * h, 0, 0)) end
		if n == "Gasho" then return turn(V(0, 0, 320), A(0.05 * math.sin(t * 2), 0, 0)) end
		if n == "Hono" then return CFrame.new(0, 0.05 * math.sin(t * 9), 0) end
		return CFrame.identity
	end,
	namidaame = function(n, t, w, h, _)
		local b = math.sin(t * 1.6)
		local wing, side = string.match(n, "^Hane([ABC])([LR])$")
		if wing then -- 六枚の翼。ゆっくり広がり、涙が触れた時に大きく開く
			local s = side == "L" and 1 or -1
			local i = wing == "A" and 0 or wing == "B" and 1 or 2
			local close = (1 - ease(t / 1.5)) * 0.9 + 0.10 * math.sin(t * 2.4 - i * 0.5)
			return turn(V(22 * s, 20, 352 - i * 18), A(0, s * (close - 0.28 * h), s * ((0.35 - i * 0.16) * (1 - ease(t / 1.5)) - 0.14 * h)))
		end
		if n == "Head" or n == "Kami" then return turn(V(0, 0, 385), A(-0.20 * w, 0, 0.03 * b)) end
		if n == "SodeL" or n == "SodeR" then local s = n == "SodeL" and 1 or -1; return turn(V(40 * s, 6, 346), A(0, 0, s * (0.05 * b - 0.30 * h))) end
		if n == "Ito" or n == "Nuno" then return turn(V(0, 10, 300), A(0.03 * math.sin(t * 2.1), 0, 0.03 * math.sin(t * 1.7))) end
		if n == "Tsuki" then return turn(V(0, 30, 440), A(0, 0, 0.06 * b)) end
		return CFrame.identity
	end,
	ieji = function(n, t, w, h, _)
		local b = math.sin(t * 1.8)
		if n == "Mochi" or n == "Akari" then return turn(V(0, 0, 340), A(0.20 * w + 0.12 * h + 0.02 * b, 0, 0)) * CFrame.new(0, 0.12 * w, 0) end -- 灯籠を、高く掲げる
		if n == "Wa" then return turn(V(-1, 76, 390), A(0, 0, -t * 1.1 - 5 * h)) end
		if n == "Cho" then return turn(V(0, 76, 390), A(0.05 * b, 0, 0.05 * math.sin(t * 2.6))) end
		if n == "Head" then return turn(V(0, 0, 385), A(0.10 * w - 0.25 * h, 0, 0.03 * b)) end
		if n == "SodeL" or n == "SodeR" then local s = n == "SodeL" and 1 or -1; return turn(V(52 * s, 6, 346), A(0.5 * h, 0, s * (0.06 * b - 0.35 * w - 0.35 * h))) end
		if n == "Kage" then return turn(V(0, 20, 90), A(0.04 * math.sin(t * 3), 0, 0.04 * b)) end
		return CFrame.identity
	end,
}
function Kamigami.new(blade: string, low: Vector3, face: Vector3): any
	local models = RS:FindFirstChild("Models")
	local rack, L = models and models:FindFirstChild("Kami"), LOOK[blade]
	if not rack or not L or not rack:FindFirstChild(blade .. "_Body") then return nil end -- まだ届いていない：いなくても、奥義は成り立つ
	local o: any = { alive = true, parts = {}, t = 0, at = {} }
	local k = L.k
	for n, b in Table[blade] do
		local p = rack:FindFirstChild(blade .. "_" .. n)
		if not p then continue end
		local c = (p :: any):Clone() :: BasePart
		c.Name, c.Size, c.CFrame, c.Transparency, c.CastShadow = "kami_" .. blade .. "_" .. n, Vector3.new(b[4], b[6], b[5]) * k, CFrame.new(0, -900, 0), 1, false
		c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch = true, false, false, false
		c.Parent = workspace:FindFirstChild("Fx") or workspace
		o.parts[n] = { p = c, at = Vector3.new(-b[1], b[3], b[2]) * k, thin = (n == "Nuno" or n == "Ito" or n == "Kage") and 0.35 or 0 }
	end
	local spot = Fx.spot(low + Vector3.new(0, 14, 0))
	local g = Instance.new("PointLight")
	g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = L.lamp, 44, 0, false, spot
	-- 壁が近ければ、その手前に立つ
	local far = L.far
	local map = workspace:FindFirstChild("Map")
	if map then
		local rp = RaycastParams.new()
		rp.FilterType, rp.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { map }
		local hit = workspace:Raycast(low + Vector3.new(0, 7, 0), -face * (far + 4), rp)
		if hit then far = math.max(2, (hit.Position - low - Vector3.new(0, 7, 0)).Magnitude - 4) end
	end
	local base = CFrame.lookAt(low - face * far, low - face * far + face) * CFrame.new(0, L.up, 0)
	spot.CFrame = CFrame.new((base * CFrame.new(0, 4 * k, -9)).Position)
	-- ある点（三面図）が、いまどこにあるか
	function o.point(n: string, x: number, y: number, z: number): Vector3 return (o.at[n] or base) * (V(x, y, z) * k) end
	function o.stop()
		if not o.alive then return end
		o.alive = false; spot:Destroy()
		if Kamigami.now == o.cam then Kamigami.now = nil end
		for _, q in o.parts do q.p:Destroy() end
	end
	o.base = base.Position
	-- left: 一撃が当たるまでの秒。長ければ、現れる → 顔を見せて立つ → 構える → 下ろす、と間を取る
	function o.rise(left: number)
		local long = left > 1.6
		Kamigami.now = { stop = o.stop, at = base.Position, see = 0, face = 0, head = 3.72 * k, high = blade == "naraku" and 9 or 1.5 }
		o.cam = Kamigami.now
		local rise = math.min(long and 1.05 or 0.45, left * 0.5)
		local hit = math.min(0.16, left * 0.25)
		task.spawn(function()
			while o.alive and o.t < left + 1.7 do
				local t = o.t
				local u = out(t / rise)
				local w = long and ease((t - left + hit + 0.95) / 0.85) or ease(t / math.max(0.2, left - hit))
				local h = ease((t - left + hit) / hit)
				local a = math.max(0, t - left)
				local from = blade == "naraku" and -22 or blade == "namidaame" and 6 or -5
				local shake = a > 0 and a < 0.25 and blade ~= "namidaame" and Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * 0.5 * (1 - a / 0.25) or Vector3.zero
				local cf = base * CFrame.new(shake + Vector3.new(0, from * (1 - u) + math.sin(t * 1.5) * 0.2, 0))
				local see = ease(t / (rise * 0.8)) * (1 - ease((a - 1.0) / 0.65))
				for n, q in o.parts do
					local m = POSE[blade](n, t, w, h, a)
					local s = CFrame.new(m.Position * k) * m.Rotation
					o.at[n] = cf * s
					q.p.CFrame = cf * s * CFrame.new(q.at)
					q.p.Transparency = 1 - see * (1 - q.thin)
				end
				if Kamigami.now == o.cam then o.cam.see = ease(t / math.min(long and 0.6 or 0.32, left * 0.45)) * (1 - ease((a - 1.05) / 0.55)); o.cam.face = long and ease((t - 0.35) / 1.0) * (1 - ease((t - left + 1.0) / 0.65)) or 0 end
				g.Brightness = see * (1.6 + 3.4 * h * (1 - ease(a / 0.5)))
				o.t += math.min(0.05, task.wait())
			end
			o.stop()
		end)
	end
	return o
end
-- 自分の奥義の間だけ、視点を低く下げて、神の顔まで見上げる。from, at: いまの視点と、見ている所
function Kamigami.view(from: Vector3, at: Vector3, floor: number): (Vector3, Vector3)
	local n = Kamigami.now
	if not n or n.see <= 0 then return from, at end
	local low = Vector3.new(from.X, math.max(floor, n.at.Y + 2.6), from.Z)
	local look = Vector3.new((at.X + n.at.X) / 2, n.at.Y + 12.5, (at.Z + n.at.Z) / 2)
	if n.face > 0 then -- 足元から顔まで、見上げながら寄る
		low = low:Lerp(Vector3.new(n.at.X, low.Y, n.at.Z), 0.34 * n.face) + Vector3.new(0, n.high * n.face, 0) -- 底守は、あばらが前へ張り出すので、高めから
		look = look:Lerp(n.at + Vector3.new(0, n.head, 0), 0.85 * n.face)
	end
	return from:Lerp(low, n.see), at:Lerp(look, n.see)
end
return Kamigami
