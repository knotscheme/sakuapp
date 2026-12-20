--!strict
-- トークンバケット式のレート制限。キー（プレイヤー×リモート名）ごとに管理。
local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable(
	{} :: { capacity: number, refill: number, buckets: { [any]: { tokens: number, t: number } }, clock: () -> number },
	RateLimiter
))

-- capacity: 瞬間的に許す回数 / refill: 1秒あたり回復数
function RateLimiter.new(capacity: number, refill: number, clock: (() -> number)?): RateLimiter
	return setmetatable({
		capacity = capacity,
		refill = refill,
		buckets = {},
		clock = clock or os.clock,
	}, RateLimiter)
end

function RateLimiter.allow(self: RateLimiter, key: any, cost: number?): boolean
	local now = self.clock()
	local b = self.buckets[key]
	if not b then
		b = { tokens = self.capacity, t = now }
		self.buckets[key] = b
	end
	b.tokens = math.min(self.capacity, b.tokens + (now - b.t) * self.refill)
	b.t = now
	local c = cost or 1
	if b.tokens < c then
		return false
	end
	b.tokens -= c
	return true
end

function RateLimiter.forget(self: RateLimiter, key: any)
	self.buckets[key] = nil
end

return RateLimiter
