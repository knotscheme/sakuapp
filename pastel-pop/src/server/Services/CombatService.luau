--!strict
-- 射撃の検証と命中判定（サーバー権威）。
-- クライアントは「どこから・どの向きに撃った」だけを送る。サーバーが
--   参加中か / 生きているか / 連射間隔 / 弾数 / リロード中 / 発射位置が頭の近くか
-- を確認し、拡散もサーバー側の乱数で決めてから当たり判定する。
-- 当たり判定：壁は細いレイ、相手キャラは半径つきスフィアキャスト（子ども向けに甘め）。
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))
local WeaponConfig = require(Shared:WaitForChild("Config"):WaitForChild("WeaponConfig"))
local Validate = require(Shared:WaitForChild("Validate"))
local SpecialConfig = require(Shared:WaitForChild("Config"):WaitForChild("SpecialConfig"))

local C = GameConfig.Combat

local CombatService = {}
CombatService.__index = CombatService

type WState = { weaponId: string, ammo: number, reloadEnd: number, lastShot: number, frenzyUntil: number }

-- deps: {
--   match = MatchService, net, clock, rng,
--   headOf(plr) -> Vector3?,                 -- 頭の位置
--   castWorld(origin, vec, exclude) -> (pos?, dist?)    -- 壁までの距離（キャラは除く）
--   castTargets(origin, vec, radius, targets) -> (plr?, pos?) -- 相手キャラへの甘め判定
--   targetsFor(plr) -> { plr }                -- 同じ試合の相手
-- }
function CombatService.new(deps: any)
	local self = setmetatable({}, CombatService)
	self.match = deps.match
	self.net = deps.net
	self.clock = deps.clock or os.clock
	self.rng = deps.rng or Random.new()
	self.headOf = deps.headOf
	self.castWorld = deps.castWorld
	self.castTargets = deps.castTargets
	self.posOf = deps.posOf
	self.state = {} :: { [any]: WState }
	return self
end

function CombatService:equip(plr: any, weaponId: string)
	local w = WeaponConfig.get(weaponId) or WeaponConfig.get(GameConfig.StarterWeaponId)
	assert(w, "no starter weapon")
	self.state[plr] = { weaponId = w.WeaponId, ammo = w.MagSize, reloadEnd = 0, lastShot = -1e9, frenzyUntil = 0 }
end

function CombatService:weaponOf(plr: any): string?
	local s = self.state[plr]
	return s and s.weaponId or nil
end

function CombatService:resetFor(plr: any)
	local s = self.state[plr]
	if not s then
		return
	end
	local w = WeaponConfig.get(s.weaponId)
	if w then
		s.ammo = w.MagSize
		s.reloadEnd = 0
		if self.net then
			self.net:fire(plr, "AmmoChanged", { ammo = s.ammo, mag = w.MagSize })
		end
	end
end

function CombatService:forget(plr: any)
	self.state[plr] = nil
end

function CombatService:ammoOf(plr: any): number?
	local s = self.state[plr]
	return s and s.ammo or nil
end

function CombatService:_finishReload(s: WState, w: any, now: number)
	if s.reloadEnd > 0 and now >= s.reloadEnd then
		s.ammo = w.MagSize
		s.reloadEnd = 0
	end
end

function CombatService:reload(plr: any): (boolean, string?)
	local m, p = self.match:participantOf(plr)
	local s = self.state[plr]
	if not m or not p or not s then
		return false, "NOT_IN_MATCH"
	end
	local w = WeaponConfig.get(s.weaponId)
	if not w then
		return false, "BAD_WEAPON"
	end
	local now = self.clock()
	self:_finishReload(s, w, now)
	if s.reloadEnd > 0 then
		return false, "RELOADING"
	end
	if s.ammo >= w.MagSize then
		return false, "FULL"
	end
	s.reloadEnd = now + w.ReloadTime
	if self.net then
		self.net:fire(plr, "AmmoChanged", { ammo = s.ammo, mag = w.MagSize, reload = w.ReloadTime })
	end
	return true
end

-- 拡散：dir を中心に半角 deg のコーン内でランダムな向き
function CombatService:_spread(dir: Vector3, deg: number): Vector3
	if deg <= 0 then
		return dir
	end
	local cf = CFrame.lookAt(Vector3.zero, dir)
	local a = self.rng:NextNumber() * math.pi * 2
	local r = math.rad(deg) * math.sqrt(self.rng:NextNumber())
	return (cf * CFrame.Angles(0, 0, a) * CFrame.Angles(r, 0, 0)).LookVector
end

-- まとめてダメージ（命中した相手に Damaged を送る）
function CombatService:_applyHits(plr: any, hits: { [any]: number }, noGauge: boolean?): (number, boolean)
	local totalDealt, anyKO = 0, false
	for victim, dmg in hits do
		local dealt, ko = self.match:damage(plr, victim, dmg, noGauge)
		totalDealt += dealt
		anyKO = anyKO or ko
		if dealt > 0 and self.net then
			local _, vp = self.match:participantOf(victim)
			self.net:fire(victim, "Damaged", { from = plr.UserId, hp = vp and vp.Health or 0, ko = ko })
		end
	end
	return totalDealt, anyKO
end

-- 生きている相手（敵チーム）と その位置
function CombatService:_enemiesWithPos(m: any, me: any): { { plr: any, pos: Vector3 } }
	local out = {}
	if not self.posOf then
		return out
	end
	for _, q in self.match:active(m) do
		if q ~= me and q.Alive and self.match:isEnemy(me, q) then
			local pos = self.posOf(q.player)
			if pos then
				table.insert(out, { plr = q.player, pos = pos })
			end
		end
	end
	return out
end

---------------------------------------------------------------- 奥義
-- 戻り値: ok, err。ゲージ満タンのときだけ。範囲・威力はサーバーの設定で決める。
function CombatService:special(plr: any, origin: any, dir: any): (boolean, string?)
	if not Validate.vector3(origin) or not Validate.unit(dir) then
		return false, "BAD_INPUT"
	end
	local m, p = self.match:participantOf(plr)
	if not m or not p then
		return false, "NOT_IN_MATCH"
	end
	if not p.Alive then
		return false, "DEAD"
	end
	local s = self.state[plr]
	if not s then
		return false, "NO_WEAPON"
	end
	local sp = SpecialConfig.get(s.weaponId)
	if not sp then
		return false, "BAD_WEAPON"
	end
	local head = self.headOf and self.headOf(plr)
	if not head or (origin - head).Magnitude > C.MaxOriginDistance then
		return false, "BAD_ORIGIN"
	end
	if not self.match:takeSpecial(p) then
		return false, "NOT_READY"
	end
	local now = self.clock()
	dir = dir.Unit
	local hits: { [any]: number } = {}
	local fx: any = { u = plr.UserId, w = s.weaponId, k = sp.Kind, o = origin, d = dir }
	local function add(victim: any, dmg: number)
		hits[victim] = math.max(hits[victim] or 0, dmg)
	end
	if sp.Kind == "Fan" then
		fx.e = {}
		local base = CFrame.lookAt(Vector3.zero, dir)
		for i = 1, sp.Count do
			local a = math.rad(-sp.Angle / 2 + sp.Angle * (i - 1) / math.max(1, sp.Count - 1))
			local d = (base * CFrame.Angles(0, a, 0)).LookVector
			local wallPos, wallDist = nil, nil
			if self.castWorld then
				wallPos, wallDist = self.castWorld(origin, d * sp.Range, plr)
			end
			local maxDist = wallDist or sp.Range
			local victim, vpos = nil, nil
			if self.castTargets then
				victim, vpos = self.castTargets(origin, d * maxDist, C.HitRadius * 1.5, plr)
			end
			if victim then
				hits[victim] = (hits[victim] or 0) + sp.Damage
			end
			table.insert(fx.e, vpos or wallPos or (origin + d * maxDist))
		end
	elseif sp.Kind == "Beam" then
		local len = sp.Range
		if self.castWorld then
			local _, wd = self.castWorld(origin, dir * sp.Range, plr)
			len = wd or sp.Range
		end
		fx.e = origin + dir * len
		fx.r = sp.Radius
		for _, e in self:_enemiesWithPos(m, p) do
			local t = math.clamp((e.pos - origin):Dot(dir), 0, len)
			if (origin + dir * t - e.pos).Magnitude <= sp.Radius + 2 then
				add(e.plr, sp.Damage)
			end
		end
	elseif sp.Kind == "Blast" then
		local center = origin + dir * sp.Range
		if self.castWorld then
			local wp = self.castWorld(origin, dir * sp.Range, plr)
			center = wp or center
		end
		fx.e = center
		fx.r = sp.Radius
		for _, e in self:_enemiesWithPos(m, p) do
			if (e.pos - center).Magnitude <= sp.Radius then
				add(e.plr, sp.Damage)
			end
		end
	elseif sp.Kind == "Nova" then
		local center = (self.posOf and self.posOf(plr)) or head
		fx.e = center
		fx.r = sp.Radius
		for _, e in self:_enemiesWithPos(m, p) do
			if (e.pos - center).Magnitude <= sp.Radius then
				add(e.plr, sp.Damage)
			end
		end
	elseif sp.Kind == "Shield" then
		p.ProtectUntil = math.max(p.ProtectUntil, now + sp.Secs)
		p.Health = GameConfig.MaxHealth
		fx.secs = sp.Secs
	elseif sp.Kind == "Frenzy" then
		s.frenzyUntil = now + sp.Secs
		local w = WeaponConfig.get(s.weaponId)
		if w then
			s.ammo = w.MagSize
			s.reloadEnd = 0
			if self.net then
				self.net:fire(plr, "AmmoChanged", { ammo = s.ammo, mag = w.MagSize })
			end
		end
		fx.secs = sp.Secs
	end
	local totalDealt, anyKO = self:_applyHits(plr, hits, true)
	if self.net then
		self.net:fireList(self.match:members(m), "SpecialFx", fx)
		self.net:fire(plr, "SpecialFx", { self = true, k = sp.Kind, hp = p.Health, secs = fx.secs })
		if totalDealt > 0 then
			self.net:fire(plr, "HitConfirm", { dmg = totalDealt, ko = anyKO })
		end
	end
	return true
end

-- 戻り値: ok, err
function CombatService:fire(plr: any, origin: any, dir: any, seq: any): (boolean, string?)
	if not Validate.vector3(origin) or not Validate.unit(dir) then
		return false, "BAD_INPUT"
	end
	local m, p = self.match:participantOf(plr)
	if not m or not p then
		return false, "NOT_IN_MATCH"
	end
	if not p.Alive then
		return false, "DEAD"
	end
	local s = self.state[plr]
	if not s then
		return false, "NO_WEAPON"
	end
	local w = WeaponConfig.get(s.weaponId)
	if not w then
		return false, "BAD_WEAPON"
	end
	local now = self.clock()
	self:_finishReload(s, w, now)
	if s.reloadEnd > 0 then
		return false, "RELOADING"
	end
	local frenzy = now < s.frenzyUntil
	local interval = (1 / w.FireRate) * (frenzy and 0.5 or 1)
	if now - s.lastShot < interval * C.FireIntervalTolerance then
		return false, "TOO_FAST"
	end
	if s.ammo <= 0 then
		return false, "NO_AMMO"
	end
	local head = self.headOf and self.headOf(plr)
	if not head or (origin - head).Magnitude > C.MaxOriginDistance then
		return false, "BAD_ORIGIN"
	end

	if not frenzy then
		s.ammo -= 1
	end
	s.lastShot = now
	dir = dir.Unit

	local hits: { [any]: number } = {}
	local ends = {}
	local hitPos: Vector3? = nil
	for _ = 1, w.Pellets do
		local d = self:_spread(dir, w.Spread)
		local wallPos, wallDist = nil, nil
		if self.castWorld then
			wallPos, wallDist = self.castWorld(origin, d * w.Range, plr)
		end
		local maxDist = wallDist or w.Range
		local victim, vpos = nil, nil
		if self.castTargets then
			victim, vpos = self.castTargets(origin, d * maxDist, C.HitRadius, plr)
		end
		if victim then
			hits[victim] = (hits[victim] or 0) + w.Damage
			table.insert(ends, vpos)
			hitPos = vpos
		else
			table.insert(ends, wallPos or (origin + d * maxDist))
		end
	end

	local totalDealt, anyKO = self:_applyHits(plr, hits)

	if self.net then
		local others = {}
		for _, q in self.match:members(m) do
			if q ~= plr then
				table.insert(others, q)
			end
		end
		self.net:fireList(others, "ShotFx", { u = plr.UserId, w = w.WeaponId, o = origin, e = ends })
		if totalDealt > 0 then
			self.net:fire(plr, "HitConfirm", { dmg = totalDealt, ko = anyKO, pos = hitPos })
		end
	end
	if s.ammo <= 0 then
		self:reload(plr)
	end
	return true
end

return CombatService
