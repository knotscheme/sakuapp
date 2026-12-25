--!strict
-- 模型を、書き出した動きで動かす。骨の軸の決まりに頼らず、休みの姿勢どうしを合わせてから差分を掛ける
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local C, Lib = require(Shared.Config), require(Shared.MotionLib)
local Swords = require(Shared.Swords)
local M = C.M
local Puppet = {}
Puppet.__index = Puppet

local cache: { [string]: any } = {}
local function clipOf(who: string, name: string): any
	local k = who .. "/" .. name
	local c = cache[k]
	if not c then
		local raw = require(Shared.Motion[who][name])
		c = { n = raw.n, loop = raw.loop, speed = raw.speed, root = raw.root, buf = Lib.decode(raw.data), len = raw.n / 30 }
		cache[k] = c
	end
	return c
end
Puppet.load = clipOf

function Puppet.new(who: string): any
	local info = require(Shared.Motion[who])
	local model = RS:WaitForChild("Models"):WaitForChild(who):Clone() :: Model
	local self = setmetatable({ who = who, names = info.names, count = #info.names, index = {}, X = {}, snap = {}, fade = 0, fadeT = 0, clip = nil, time = 0, speed = 1, model = model, list = {}, world = {}, freeze = 0, root = CFrame.identity }, Puppet)
	local rest: { [string]: Vector3 } = {}
	for i, n in info.names do
		self.index[n] = i
		rest[n] = Vector3.new(info.rest[i][1], info.rest[i][2], info.rest[i][3]) * M
		self.X[i], self.snap[i] = CFrame.identity, CFrame.identity
	end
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
	self.pivot = fit * model:GetPivot()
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
		table.insert(self.list, item)
		at[b] = #self.list
	end
	self.err = 0 -- 休みの姿勢の骨と、書き出しの骨のずれ（stud）。検査で使う
	for n, b in bones do if rest[n] and n ~= "Weapon" and n ~= "Saya" then self.err = math.max(self.err, (fit * b.WorldPosition - rest[n]).Magnitude) end end
	return self
end

function Puppet.play(self: any, name: string, o: any?)
	o = o or {}
	if self.name == name and self.clip.loop and not o.restart then self.speed = o.speed or self.speed; return end
	if self.clip then
		for i = 1, self.count do self.snap[i] = self.X[i] end
		self.fade, self.fadeT = o.fade or 0.14, 0
	end
	self.name, self.clip, self.time, self.speed = name, clipOf(self.who, name), o.from or 0, o.speed or 1
end

local LEGS = { ThighL = "L", ShinL = "L", FootL = "L", HkFL = "L", HkBL = "L", HkIL = "L", HkOL = "L", ThighR = "R", ShinR = "R", FootR = "R", HkFR = "R", HkBR = "R", HkIR = "R", HkOR = "R" }
-- legs: 刀を構えたまま歩く時の足（動きの名前, 時刻, 向き, 強さ）
function Puppet.update(self: any, dt: number, root: CFrame, legs: any?)
	if self.freeze > 0 then self.freeze -= dt; dt = 0 end
	local c = self.clip
	self.time += dt * self.speed
	local f = c.loop and self.time * 30 or math.min(self.time * 30, c.n - 1)
	local X, read = self.X, Lib.read
	for i = 1, self.count do
		local x, y, z, a, b, d, w = read(c.buf, self.count, c.n, c.loop, f, i)
		X[i] = CFrame.new(x * M, y * M, z * M, a, b, d, w)
	end
	if legs and legs.w > 0.01 then
		local g = clipOf(self.who, legs.name)
		local get = function(i: number): CFrame
			local x, y, z, a, b, d, w = read(g.buf, self.count, g.n, true, legs.time * 30, i)
			return CFrame.new(x * M, y * M, z * M, a, b, d, w)
		end
		local hi = self.index.Hips
		local shift = (get(hi).Position - X[hi].Position) * legs.w
		local rot = CFrame.Angles(0, legs.yaw, 0)
		local hipOf = { L = get(self.index.ThighL).Position, R = get(self.index.ThighR).Position }
		for i, n in self.names do
			local s = LEGS[n]
			if s then
				local h = hipOf[s]
				local q = get(i)
				local t = CFrame.new(h) * rot * CFrame.new(-h) * q
				X[i] = X[i]:Lerp(t, legs.w)
			else
				X[i] += shift
			end
		end
	end
	if self.fadeT < self.fade then
		self.fadeT += dt
		local u = math.clamp(self.fadeT / self.fade, 0, 1)
		u = u * u * (3 - 2 * u)
		for i = 1, self.count do X[i] = self.snap[i]:Lerp(X[i], u) end
	end
	self.root = root
	self.model:PivotTo(root * self.pivot)
	if self.arms then for _, q in self.arms do q[1].CFrame = root * X[q[2]] * q[3] end end
	for _, it in self.list do
		local up = it.parent and self.list[it.parent].now or it.base
		local rested = up * it.cf
		if it.i then
			local w = X[it.i] * it.rot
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
	for _, p in self.model:GetDescendants() do if p:IsA("BasePart") and (string.find(p.Name, "^M_Weapon") or string.find(p.Name, "^M_Saya")) then p.Transparency = id == "mumei" and 0 or 1 end end
	if id == "mumei" then return end
	self.arms = {}
	for n, bone in { Blade = "Weapon", Sheath = "Saya" } do
		local p, b = rack[id .. "_" .. n]:Clone(), Swords[id][n]
		p.Parent = self.model
		table.insert(self.arms, { p, self.index[bone], CFrame.new(Vector3.new(-b[1], b[3], b[2]) * M) })
	end
end
-- 骨の関節の、いまの位置（世界）
function Puppet.at(self: any, n: string): CFrame return self.root * self.X[self.index[n]] end
function Puppet.done(self: any): boolean return not self.clip.loop and self.time >= self.clip.len end
function Puppet.destroy(self: any) self.model:Destroy() end
return Puppet
