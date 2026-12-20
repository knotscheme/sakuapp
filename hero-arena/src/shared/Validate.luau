--!strict
-- 入力検証ヘルパー（純粋関数。サーバーの全リモート入口とサービス内部で使う）
local Validate = {}

function Validate.finite(n: any): boolean
	return typeof(n) == "number" and n == n and n ~= math.huge and n ~= -math.huge
end

function Validate.int(n: any, lo: number?, hi: number?): boolean
	if not Validate.finite(n) or n % 1 ~= 0 then
		return false
	end
	if lo and n < lo then
		return false
	end
	if hi and n > hi then
		return false
	end
	return true
end

function Validate.number(n: any, lo: number?, hi: number?): boolean
	if not Validate.finite(n) then
		return false
	end
	if lo and n < lo then
		return false
	end
	if hi and n > hi then
		return false
	end
	return true
end

function Validate.string(s: any, maxLen: number?): boolean
	return typeof(s) == "string" and #s > 0 and #s <= (maxLen or 64)
end

function Validate.vector3(v: any, maxMag: number?): boolean
	if typeof(v) ~= "Vector3" then
		return false
	end
	if not (Validate.finite(v.X) and Validate.finite(v.Y) and Validate.finite(v.Z)) then
		return false
	end
	if maxMag and v.Magnitude > maxMag then
		return false
	end
	return true
end

-- 単位ベクトル（向き）か
function Validate.unit(v: any): boolean
	if not Validate.vector3(v) then
		return false
	end
	local m = v.Magnitude
	return m > 0.9 and m < 1.1
end

function Validate.boolean(b: any): boolean
	return typeof(b) == "boolean"
end

-- 正の整数の金額（コイン）
function Validate.amount(n: any, max: number?): boolean
	return Validate.int(n, 1, max or 1_000_000)
end

return Validate
