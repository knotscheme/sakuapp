--!strict
-- 模型を、書き出した動きで動かす。骨の軸の決まりに頼らず、休みの姿勢どうしを合わせてから差分を掛ける
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Lib = require(Shared.Config), require(Shared.MotionLib)
local Swords = require(Shared.Swords)
local Hands = require(Shared.Hands)
local HandsYoko = require(Shared.HandsYoko) :: any
local Nagare, Nuno = require(script.Parent:WaitForChild("Nagare")) :: any, require(script.Parent:WaitForChild("Nuno")) :: any
local Outfit, Dangle = require(Shared.Outfit), require(script.Parent:WaitForChild("Dangle")) :: any
local Aura = require(script.Parent:WaitForChild("Aura")) :: any
local Blaze = require(script.Parent:WaitForChild("Blaze")) :: any
local Kami = require(script.Parent:WaitForChild("Kami")) :: any
local Shinken = require(script.Parent:WaitForChild("Shinken")) :: any
local Kzari = require(script.Parent:WaitForChild("Kzari")) :: any
local M = C.M
local HERE = Shared.Motion:WaitForChild("hero")
-- 人物ごとの動き。同じ名の「人物_動き」があれば、そちらを使う（開発者はパソコンを抱えて走る）
local function own(self: any, name: string): string
	local n = self.role and self.role .. "_" .. name
	return n and HERE:FindFirstChild(n) and n or name
end
local FAR = CFrame.new(0, -900, 0) -- 使わない部品の置き場
local Puppet = {}
Puppet.__index = Puppet

local cache: { [string]: any } = {}
local function clipOf(who: string, name: string): any
	local k = who .. "/" .. name
	local c = cache[k]
	if not c then
		local raw = require(Shared.Motion[who][name])
		c = { n = raw.n, loop = raw.loop, speed = raw.speed, root = raw.root, buf = Lib.open(raw, require(Shared.Motion[who])), len = raw.n / 30 }
		cache[k] = c
	end
	return c
end
Puppet.load = clipOf

-- size: 大きさ（奥義の巨きな妖怪）
-- skin: 着せ替え（shared/Outfit）。骨組みと動きは同じで、模型だけが替わる
function Puppet.new(who: string, size: number?, skin: string?): any
	local def = skin and skin ~= "" and Outfit.of[skin]
	local wear = def and RS:WaitForChild("Models"):FindFirstChild(def.model)
	if wear and def.who then who = def.who end -- 骨組みも動きも別の人（陽子）
	local info = require(Shared.Motion[who])
	local model = (wear or RS:WaitForChild("Models"):WaitForChild(who)):Clone() :: Model
	local self = setmetatable({ who = who, names = info.names, count = #info.names, index = {}, X = {}, snap = {}, fade = 0, fadeT = 0, clip = nil, time = 0, speed = 1, model = model, list = {}, world = {}, freeze = 0, root = CFrame.identity }, Puppet)
	self.m = M * (size or 1)
	local rest: { [string]: Vector3 } = {}
	for i, n in info.names do
		self.index[n] = i
		rest[n] = Vector3.new(info.rest[i][1], info.rest[i][2], info.rest[i][3]) * self.m
		self.X[i], self.snap[i] = CFrame.identity, CFrame.identity
	end
	for _, k in { "L", "R" } do rest["Sh" .. k] = rest["UpperArm" .. k] end -- 肩の間の骨。肩掛けがここから垂れる
	if wear and Outfit.of[skin].dev then self.role = skin end
	if wear then self.skin = skin; self.dangle = Dangle.new(Outfit.of[skin].model, rest, self.m); self.aura = Aura.new(self, skin) end
	self.hands = who == "yoko" and HandsYoko or Hands
	if who == "yoko" then self.flow, self.late = { Nuno.new(rest, self.m, wear and def.model), Nagare.new(rest, self.m, wear and def.model) }, 0 end -- スカートとスカーフ、髪
	model.Parent = workspace
	local bones: { [string]: Bone } = {}
	for _, b in model:GetDescendants() do if b:IsA("Bone") and not bones[b.Name] then bones[b.Name] = b end end
	local L, R, H, P = "HandL", "HandR", "Head", "Hips"
	if info.fit then L, R, H, P = info.fit[1], info.fit[2], info.fit[3], info.fit[4] end
	assert(bones[H] and bones[P] and bones[L] and bones[R], who .. " の骨が見つからない")
	local span = (rest[L] - rest[R]).Magnitude / (bones[L].WorldPosition - bones[R].WorldPosition).Magnitude
	if math.abs(span - 1) > 0.002 then model:ScaleTo(model:GetScale() * span) end
	local function frame(l: Vector3, r: Vector3, h: Vector3, p: Vector3): CFrame
		local x = (r - l).Unit
		local y = h - p
		return CFrame.fromMatrix(p, x, (y - x * y:Dot(x)).Unit) -- 右と上から
	end
	local fit = frame(rest[L], rest[R], rest[H], rest[P]) * frame(bones[L].WorldPosition, bones[R].WorldPosition, bones[H].WorldPosition, bones[P].WorldPosition):Inverse()
	fit = fit:Orthonormalize()
	self.pivot, self.fit = fit * model:GetPivot(), fit
	-- 親が先に来るように並べる
	local function depth(o: Instance): number local d, q = 0, o.Parent; while q and q ~= model do d += 1; q = q.Parent end; return d end
	local all = {}
	for _, b in model:GetDescendants() do if b:IsA("Bone") then table.insert(all, b) end end
	table.sort(all, function(a, b) return depth(a) < depth(b) end)
	local at: { [Instance]: number } = {}
	for _, b in all do
		local base = b.Parent :: Instance
		local item = { bone = b, cf = b.CFrame, i = self.index[b.Name], rot = (fit * b.WorldCFrame).Rotation, parent = at[base], base = nil :: CFrame?, now = CFrame.identity }
		if not item.parent then
			local q = base
			while q and not q:IsA("BasePart") do q = q.Parent :: Instance end
			item.base = fit * (q :: BasePart).CFrame
		end
		if not item.i and b.Name == "Index1L" then self.extra = {} end
		table.insert(self.list, item)
		at[b] = #self.list
	end
	-- 混ぜる時の骨のつながり：親を先に、武器は最後に
	self.up, self.order = {}, {}
	for _, b in all do
		local i = self.index[b.Name]
		if i and bones[b.Name] == b and b.Name ~= "Weapon" and b.Name ~= "Saya" then
			local q = b.Parent
			while q and q ~= model and not (self.index[q.Name] and bones[q.Name] == q) do q = q.Parent end
			self.up[i] = q and q ~= model and self.index[q.Name] or nil
			table.insert(self.order, i)
		end
	end
	for _, n in { "Saya", "Weapon" } do if self.index[n] then table.insert(self.order, self.index[n]) end end
	for i in info.names do if not table.find(self.order, i) then table.insert(self.order, 1, i) end end
	self.up[self.index.Saya or 0] = self.index[P]
	self.hand, self.mix = self.index[info.wrist or R], {}
	self.err = 0 -- 休みの姿勢の骨と、書き出しの骨のずれ（stud）。検査で使う
	for n, b in bones do if rest[n] and n ~= "Weapon" and n ~= "Saya" then self.err = math.max(self.err, (fit * b.WorldPosition - rest[n]).Magnitude) end end
	return self
end

-- 刀の骨は手の握る所。鍔はその 6.6cm 先（tools/anim.py の GRIP）。ここへ合わせないと、鞘の口との間が空く
local GRIP = 0.066
local TSUBA = CFrame.new(0, GRIP * M, 0)
function Puppet.play(self: any, name: string, o: any?)
	o = o or {}
	if self.name == name and self.clip.loop and not o.restart then self.speed = o.speed or self.speed; return end
	if self.clip then
		for i = 1, self.count do self.snap[i] = self.X[i] end
		self.fade, self.fadeT = o.fade or 0.14, 0
	end
	self.name, self.clip, self.time, self.speed = name, clipOf(self.who, own(self, name)), o.from or 0, o.speed or 1
end

-- 二つの姿勢を混ぜる。関節の位置ではなく曲がりを混ぜるので、途中でも骨の長さが変わらず、手は柄を離れない
local function mix(self: any, A: { CFrame }, B: { CFrame }, u: number)
	local up, out = self.up, self.mix
	local w, s, h = self.index.Weapon, self.index.Saya, self.hand
	for _, i in self.order do
		local p = up[i]
		if i == w then
			local near = 0.24 * self.m
			if h and (A[i].Position - A[h].Position).Magnitude < near and (B[i].Position - B[h].Position).Magnitude < near then p = h
			elseif s and (A[s]:ToObjectSpace(A[i]).Position - B[s]:ToObjectSpace(B[i]).Position).Magnitude < 0.12 * self.m then p = s end
		end
		out[i] = p and out[p] * A[p]:ToObjectSpace(A[i]):Lerp(B[p]:ToObjectSpace(B[i]), u) or A[i]:Lerp(B[i], u)
	end
	for i = 1, self.count do B[i] = out[i] end
end

-- 時刻 f コマ目の姿勢。コマとコマの間も、曲がりで補う（位置で補うと、速い振りで腕が縮む）
local function sample(self: any, c: any, f: number, X: { CFrame }, key: string)
	local q, M = self[key], self.m
	if not q then q = { a = {}, b = {} }; self[key] = q end
	local f0 = math.floor(f)
	if q.c ~= c or q.f ~= f0 then
		q.c, q.f = c, f0
		for i = 1, self.count do
			local x, y, z, a, b, d, w = Lib.read(c.buf, self.count, c.n, c.loop, f0, i)
			q.a[i] = CFrame.new(x * M, y * M, z * M, a, b, d, w)
			x, y, z, a, b, d, w = Lib.read(c.buf, self.count, c.n, c.loop, f0 + 1, i)
			q.b[i] = CFrame.new(x * M, y * M, z * M, a, b, d, w)
		end
	end
	for i = 1, self.count do X[i] = q.b[i] end
	mix(self, q.a, X, f - f0)
end

-- 書き出しに無い、間をつなぐ骨。毎コマ、前後の骨から作る：付け根と手首は半分だけ回し、膝は少し前へ、膝前の布は曲げるほど脚へ寄せる
local JOINT = { { "Sh", "Chest", "UTwA", "UpperArm" }, { "Hip", "Hips", "Thigh", "Thigh" }, { "Wrist", "FTwist", "Hand", "Hand" } }
local DIGIT = { "Thumb", "Index", "Middle", "Ring", "Pinky" }
local function between(self: any)
	local X, ix, Y, m = self.X, self.index, self.extra, self.m
	local Hands = self.hands
	for _, k in { "L", "R" } do
		for _, j in JOINT do
			local a = X[ix[j[2] .. k] or ix[j[2]]]
			Y[j[1] .. k] = a.Rotation:Lerp(X[ix[j[3] .. k]].Rotation, 0.5) + X[ix[j[4] .. k]].Position
		end
		local t, s, f = X[ix["Thigh" .. k]], X[ix["Shin" .. k]], X[ix["Foot" .. k]]
		local bend = (s.Position - t.Position).Unit - (f.Position - s.Position).Unit
		local rot = t.Rotation:Lerp(s.Rotation, 0.5)
		Y["Knee" .. k] = rot + (s.Position + bend * Hands.knee * m)
		Y["Hiza" .. k] = rot + (s.Position - bend * Hands.hiza * m)
	end
	-- 指：鞘を握る(x)・柄に添える(-)・柄を握る(-) の度合いは、使わない骨の位置に入っている
	local g = X[ix.FingersL]:PointToObjectSpace(X[ix.Fingers2L].Position) / (Hands.grip * m)
	local lw, two, hold = math.clamp(-g.X, 0, 1), math.clamp(g.Z, 0, 1), math.clamp(g.Y, 0, 1)
	for _, k in { "L", "R" } do
		local hand, n = X[ix["Hand" .. k]], 0
		for _, d in DIGIT do
			local at = hand
			for i = 1, 3 do
				n += 1
				local q = Hands["relax" .. k][n]
				if self.blade == "pc" and self.role then q = k == "L" and Hands.plateL[n]:Lerp(Hands.hookL[n], lw) or q:Lerp(Hands.typeR[n], hold) -- 下から支える・抱える・打つ
				else q = k == "L" and q:Lerp(Hands.supL[n], two):Lerp(Hands.sayaL[n], lw) or q:Lerp(Hands.mainR[n], hold) end
				at = at * (q.Rotation + q.Position * m)
				Y[d .. i .. k] = at
			end
		end
	end
end

local LEGS = { ThighL = "L", ShinL = "L", FootL = "L", HkFL = "L", HkBL = "L", HkIL = "L", HkOL = "L", ThighR = "R", ShinR = "R", FootR = "R", HkFR = "R", HkBR = "R", HkIR = "R", HkOR = "R" }
-- legs: 刀を構えたまま歩く時の足（動きの名前, 時刻, 向き, 強さ）
function Puppet.update(self: any, dt: number, root: CFrame, legs: any?)
	if self.freeze > 0 then self.freeze -= dt; dt = 0 end
	local c = self.clip
	self.time += dt * self.speed
	local f = c.loop and self.time * 30 or math.min(self.time * 30, c.n - 1)
	local X = self.X
	sample(self, c, f, X, "main")
	if legs and legs.w > 0.01 then
		local g = clipOf(self.who, own(self, legs.name))
		self.gait = self.gait or {}
		sample(self, g, legs.time * 30, self.gait, "legs")
		local get = function(i: number): CFrame return self.gait[i] end
		local hi = self.index.Hips
		local shift = (get(hi).Position - X[hi].Position) * legs.w
		local rot = CFrame.Angles(0, legs.yaw, 0)
		local hipOf = { L = get(self.index.ThighL).Position, R = get(self.index.ThighR).Position }
		local T, old, leg = {}, table.clone(X), {}
		for i, n in self.names do
			local q = LEGS[n]
			if q then leg[i] = true; T[i] = CFrame.new(hipOf[q]) * rot * CFrame.new(-hipOf[q]) * get(i) else X[i] += shift end
		end
		for _, i in self.order do
			local p = self.up[i]
			if leg[i] then
				if p and leg[p] then X[i] = X[p] * old[p]:ToObjectSpace(old[i]):Lerp(T[p]:ToObjectSpace(T[i]), legs.w)
				else X[i] = old[i].Rotation:Lerp(T[i].Rotation, legs.w) + (old[i].Position + shift) end -- 脚の付け根は、腰から離れない
			end
		end
	end
	if self.fadeT < self.fade then
		self.fadeT += dt
		local u = math.clamp(self.fadeT / self.fade, 0, 1)
		u = u * u * (3 - 2 * u)
		mix(self, self.snap, X, u)
	end
	if self.sway then self.sway(X, dt) end -- お供の尾と布：動きに遅れて揺れる
	self.root = root
	self.model:PivotTo(root * self.pivot)
	if self.kzWant ~= self.kz then self.kz = self.kzWant; Kzari.put(self, self.kz or "", self.kzUser) end -- お面屋の品
	for _, q in self.kzHead or {} do q[1].CFrame = root * X[self.index.Head] * q[2] end
	if self.arms then
		for _, q in self.arms do q[1].CFrame = root * X[q[2]] * q[3] end
		if self.hilt then -- 幅の広い刃は、鞘に納まっている間は隠す
			local w, s = X[self.index.Weapon], X[self.index.Saya]
			local tucked = (w.Position - s.Position).Magnitude < 0.10 * self.m and w.UpVector:Dot(s.UpVector) > 0.985
			self.tucked = tucked
			self.hilt.CFrame, self.edge.CFrame = tucked and self.hilt.CFrame or FAR, tucked and FAR or self.edge.CFrame
		end
	end
	if self.extra then between(self) end
	local away = self.model.Parent == nil -- 映像の間、体が隠されていれば、尾も火も一緒に隠す
	if away ~= (self.away or false) then self.away = away; if self.aura then self.aura:hide(away) end; if self.blaze then self.blaze:hide(away) end; if self.kami then self.kami:hide(away) end; if self.shin then self.shin:hide(away) end end
	if self.aura and not away then self.aura:step(dt, root) end
	if self.blaze and not away then self.blaze:step(dt, self:at("Weapon") * TSUBA, self.index.Saya and self:at("Saya") or nil) end
	if self.shin and not away then self.shin:step(dt, self:at("Weapon") * TSUBA, self.index.Saya and self:at("Saya") or nil, root, (self.freeze or 0) > 0) end
	if self.kami and not away then self.kami:step(dt, self:at("Weapon") * TSUBA, self.index.Saya and self:at("Saya") or nil, root) end
	if self.dangle then
		self.dangle:step(dt, root, function(n: string): CFrame local i = self.index[n]; return i and X[i] or self.extra[n] end, function(n: string, w: CFrame) self.extra[n] = w end)
	end
	if self.flow then -- 遠くの人は、三コマに一度だけ解く
		self.late += dt
		self.tick = (self.tick or 0) + 1
		local cam = workspace.CurrentCamera
		local far = away or cam and (cam.CFrame.Position - root.Position).Magnitude > 45
		local go = not far or self.tick % 3 == 0 or dt == 0
		local get, put = function(n: string): CFrame local i = self.index[n]; return i and X[i] or self.extra[n] end, function(n: string, w: CFrame) self.extra[n] = w end
		for _, f in self.flow do f:step(go and self.late or 0, root, get, put) end
		if go then self.late = 0 end
	end
	local gl = self.glitch
	if gl then -- バグ：高さごとに、横へずれる。一秒に二十回だけ、かくかくと
		gl.left -= dt; gl.at -= dt
		if gl.at <= 0 then gl.at = 0.05; for i = 1, 7 do gl.off[i] = math.random() < 0.45 and Vector3.new(math.random(-10, 10), 0, math.random(-10, 10)) * 0.022 * self.m * gl.k or Vector3.zero end end
		if gl.left <= 0 then self.glitch = nil; gl = nil end
	end
	for _, it in self.list do
		local up = it.parent and self.list[it.parent].now or it.base
		local rested = up * it.cf
		local at = it.i and X[it.i] or self.extra and self.extra[it.bone.Name]
		if at then
			local w = at * it.rot
			if gl then w += gl.off[math.floor(w.Y / (0.24 * self.m)) % 7 + 1] or Vector3.zero end
			it.bone.Transform = rested:ToObjectSpace(w)
			it.now = w
		else
			it.bone.Transform = CFrame.identity
			it.now = rested
		end
	end
end
-- 手にする刀を替える。無銘は模型の刀、ほかは形の違う部品を、同じ骨に乗せる
function Puppet.wield(self: any, id: string)
	if self.blade == id then return end
	local rack = RS.Models:FindFirstChild("Swords")
	if id ~= "mumei" and not (rack and rack:FindFirstChild(id .. "_Blade") and rack:FindFirstChild(id .. "_Sheath")) then id = "mumei" end
	if self.blade == id then return end
	for _, q in self.arms or {} do q[1]:Destroy() end
	self.blade, self.arms = id, nil
	self.up[self.index.Saya or 0] = self.index[id == "pc" and "HandL" or "Hips"] -- パソコンは、左の手に付いて動く
	if self.blaze then self.blaze:destroy(); self.blaze = nil end
	if self.kami then self.kami:destroy(); self.kami = nil end
	if self.shin then self.shin:destroy(); self.shin = nil end
	if id == "kyubi" or id == "guren" then self.blaze = Blaze.new(id, self.m) elseif id == "hatsuhi" then self.kami = Kami.new(id, self.m) elseif Shinken.list[id] then self.shin = Shinken.new(id, self.m, rack, self.model) end -- 伝説の刀：動く部品と光
	for _, p in self.model:GetDescendants() do if p:IsA("BasePart") and (string.find(p.Name, "^M_Weapon") or string.find(p.Name, "^M_Saya")) then p.Transparency = id == "mumei" and 0 or 1 end end
	if id == "mumei" then return end
	self.arms = {}
	self.hilt, self.tucked = nil, nil
	for n, bone in { Blade = "Weapon", Sheath = "Saya", Hilt = "Weapon" } do
		if not (Swords[id][n] and rack:FindFirstChild(id .. "_" .. n)) then continue end
		local p, b = rack[id .. "_" .. n]:Clone(), Swords[id][n]
		p.Parent = self.model
		table.insert(self.arms, { p, self.index[bone], CFrame.new(Vector3.new(-b[1], b[3] + (bone == "Weapon" and id ~= "pc" and GRIP or 0), b[2]) * M) })
		if n == "Hilt" then self.hilt = p elseif n == "Blade" then self.edge = p end
	end
end
-- お面屋の品を着ける（"" は外す）。次のコマで付く。user は、本人のキャラの札に映す人
function Puppet.deck(self: any, id: string, user: number?) self.kzWant, self.kzUser = id ~= "" and id or nil, user end
-- 骨の関節の、いまの位置（世界）
local ELSE = { Head = { "Eye", "Face", "Crown" }, Chest = { "Body" }, Spine = { "Body" }, HandL = { "WheelL" }, HandR = { "WheelR" }, FootL = { "WheelL" }, FootR = { "WheelR" } } -- 人の形でない物は、近い骨で代わりにする
function Puppet.at(self: any, n: string): CFrame
	local i = self.index[n]
	if not i then
		for _, k in ELSE[n] or {} do i = i or self.index[k] end
		i = i or self.index.Hips
		self.index[n] = i
	end
	return self.root * self.X[i]
end
-- その速さ（m/s）で足が滑らない、動きの早さ
function Puppet.pace(self: any, name: string, v: number): number return v / clipOf(self.who, own(self, name)).speed end
function Puppet.done(self: any): boolean return not self.clip.loop and self.time >= self.clip.len end
function Puppet.destroy(self: any) if self.aura then self.aura:destroy() end; if self.blaze then self.blaze:destroy() end; if self.kami then self.kami:destroy() end; if self.shin then self.shin:destroy() end; self.model:Destroy() end
return Puppet
