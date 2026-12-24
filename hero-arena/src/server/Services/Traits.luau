--!strict
-- タイプの 特性（サーバー）：
--  メロディ … テンポアップ（つづけて 当てるほど はやい）／ パピヨン … 毒の りんぷん ／ ミラー … とびどうぐを はね返す
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local JobConfig = require(Shared:WaitForChild("Config"):WaitForChild("JobConfig"))
local Mutation = require(Shared:WaitForChild("Mutation"))
local GuardMul = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig")).Guard.BlockMul

local Traits = {}
Traits.PoisonEvery = 0.8 -- 毒：この 秒ごとに 1％
Traits.ReflectSpeed = 1.25 -- はね返した たまは この ばい はやい
Traits.ReflectCost = 0.5 -- ガードで はね返すと、ふつうに うけた ときの この わりあいだけ ゲージが へる

-- 当てた とき（ガードされた ときは よばれない）
function Traits.landed(att: any, vic: any, mv: any, now: number)
	if att == vic then
		return
	end
	-- くらうと テンポは もどる
	vic.tempo, vic.tempoT = nil, nil
	local j = JobConfig.get(att.job) :: any
	if not j then
		return
	end
	if j.Tempo and not mv.Hits and not mv.Blast then
		att.tempo = math.min(j.Tempo, (att.tempo or 0) + 1)
		att.tempoT = now + JobConfig.TempoKeep
	end
	if j.Poison and not mv.Blast and not vic.raidBoss then
		local p = vic.poison
		vic.poison = { n = j.Poison, at = p and p.at or now + Traits.PoisonEvery, by = att, k = att.dmgMul or 1, sum = p and p.sum or 0 }
	end
end

function Traits.clear(f: any)
	f.poison, f.tempo, f.tempoT = nil, nil, nil
end

-- 毎フレーム：毒が すすむ・テンポの 時間ぎれ・見た目の しるし
function Traits.step(self: any, f: any, now: number)
	if f.dead then
		Traits.clear(f)
	end
	local p = f.poison
	if p and now >= p.at and not (f.arena ~= nil and now < (self.freezeUntil[f.arena] or 0)) then
		p.at = now + Traits.PoisonEvery
		p.n -= 1
		p.sum += p.k
		local add = math.floor(p.sum + 1e-3)
		p.sum -= add
		if add > 0 and now >= f.invulnUntil then
			f.pct = math.min(999, f.pct + add)
			p.by.dealt = (p.by.dealt or 0) + add
			self.dirty[f.arena] = true
		end
		if p.n <= 0 then
			f.poison = nil
		end
	end
	if f.tempo and now >= f.tempoT then
		f.tempo, f.tempoT = nil, nil
	end
	-- しるしは Mutation に 書く（きせかえると 新しく なるので ちがう ときだけ 書きなおす）
	local ch = f.player and f.player.Character
	if ch and (f.poison or f.tempo or f.marked) then
		local mu = ch:FindFirstChild("Mutation")
		if mu then
			if mu:GetAttribute("Tempo") ~= f.tempo then
				mu:SetAttribute("Tempo", f.tempo)
				Mutation.tempo(ch, f.tempo or 0)
			end
			f.marked = f.tempo ~= nil
		end
		if (ch:GetAttribute("HA_Poison") == true) ~= (f.poison ~= nil) then
			ch:SetAttribute("HA_Poison", if f.poison then true else nil)
			Mutation.poison(ch, f.poison ~= nil)
		end
		f.marked = f.marked or f.poison ~= nil
	end
end

-- 音の壁：当たりの 中に 入った 相手の とびどうぐを かき消す
function Traits.erase(self: any, f: any, c: Vector3, r: number)
	local ids = {}
	for id, pr in self.projs do
		if pr.owner ~= f and pr.arena == f.arena and (f.team == nil or pr.owner.team ~= f.team) and (pr.pos - c).Magnitude <= r + pr.r then
			table.insert(ids, id)
		end
	end
	for _, id in ids do
		self:_endProj(id)
	end
end

-- いま はね返せるか
function Traits.canReflect(v: any, now: number): boolean
	local j = JobConfig.get(v.job) :: any
	if not j or not j.Reflect then
		return false
	end
	local a = v.attack
	return v.guard == true or (a ~= nil and a.move.Mirror == true and now <= a.t0 + a.move.Startup + a.move.Active + 0.05)
end

-- はね返す：持ち主を いれかえて ぎゃくむきに とばす（つぎの たまの 表を かえす）
local turned: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
function Traits.reflect(self: any, pr: any, v: any, now: number): any
	local mv = pr.move
	local m = turned[mv]
	if not m then
		m = table.clone(mv)
		m.FromJob = mv.FromJob or pr.owner.job
		turned[mv] = m
	end
	if v.guard then
		v.gp = math.max(1, (v.gp or 0) - mv.Damage * GuardMul * Traits.ReflectCost)
	end
	v.reflects = (v.reflects or 0) + 1
	local dir = if pr.vel.X > 0 then -1 else 1
	if not v.guard then
		v.facing = dir
	end
	self.dirty[v.arena] = true
	return { owner = v, move = m, pos = pr.pos + Vector3.new(dir * 1.5, 0, 0), vel = Vector3.new(-pr.vel.X * Traits.ReflectSpeed, pr.vel.Y, 0), life = (mv.Proj and mv.Proj.Life or 1), r = pr.r, facing = dir, arena = v.arena, job = m.FromJob, evo = pr.owner.evo }
end

-- はね返した たまを 出す
function Traits.launch(self: any, q: any, now: number)
	self.projSeq += 1
	local id = self.projSeq
	self.projs[id] = { id = id, owner = q.owner, move = q.move, pos = q.pos, vel = q.vel, ends = now + q.life, r = q.r, facing = q.facing, arena = q.arena }
	if self.net then
		self.net:fireList(self:viewers(q.arena), "Proj", { kind = "spawn", id = id, pos = q.pos, vel = q.vel, life = q.life, r = q.r, job = q.job, fx = q.move.Fx, evo = q.evo or nil, turn = q.owner.id })
	end
end

return Traits
