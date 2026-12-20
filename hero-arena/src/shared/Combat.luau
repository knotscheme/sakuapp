--!strict
-- 吹っとびと 当たりの けいさん（サーバーも クライアントも 同じ式を 使う）
local Shared = script.Parent
local GameConfig = require(Shared:WaitForChild("Config"):WaitForChild("GameConfig"))

local K = GameConfig.Knockback
local B = GameConfig.Body

local Combat = {}

-- 吹っとびの 速さ（studs/秒）と ひるみ秒
function Combat.launch(base: number, growth: number, damage: number, pct: number, weight: number): (number, number)
	-- わざの のび ＋ どの わざにも つく「%の おもさ」（999% なら ジャブでも とぶ）
	local raw = base + pct * (growth * (K.GrowthScale or 1) * (1 + damage / 20) / 100 + (K.PctBoost or 0))
	local speed = raw * (100 / math.max(40, weight)) * K.SpeedScale
	local stun = math.clamp(speed * K.HitstunPerSpeed, K.MinHitstun, K.MaxHitstun)
	return speed, stun
end

-- わざの 角度（前 = 0 度）と むき（+1 / -1）から 方向
function Combat.dir(angleDeg: number, facing: number): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(math.cos(a) * facing, math.sin(a), 0)
end

-- 当たりの 中心（わざの X は 前むき）
function Combat.hitCenter(rootPos: Vector3, facing: number, hx: number, hy: number): Vector3
	return rootPos + Vector3.new(hx * facing, hy, 0)
end

-- 点 c（半径 r）が 体（腰の いち pos の カプセル）に 当たるか
function Combat.touches(c: Vector3, r: number, pos: Vector3): boolean
	local a = pos - Vector3.new(0, B.Low, 0)
	local b = pos + Vector3.new(0, B.High, 0)
	-- Z は 見ない（2.5D）
	local cy = math.clamp(c.Y, a.Y, b.Y)
	local dx = c.X - pos.X
	local dy = c.Y - cy
	local rr = r + B.Radius
	return dx * dx + dy * dy <= rr * rr
end

-- ステージの 外（場外 KO ライン）に 出たか
function Combat.outOfBlast(pos: Vector3, center: Vector3, blast: { X: number, Top: number, Bottom: number }): boolean
	local d = pos - center
	return d.X > blast.X or d.X < -blast.X or d.Y > blast.Top or d.Y < blast.Bottom
end

return Combat
