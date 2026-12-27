p='tests/sim.luau'; s=open(p).read()
a="				for i, v in lens(X) do bad = math.max(bad, math.abs(v - L0[i])) end\n"; assert a in s
s=s.replace(a,"				for i, v in lens(X) do local e = math.abs(v - L0[i]); if e > 1 then why[from .. '>' .. to .. ' ' .. LIMB[i][1]] = math.floor(e) end; bad = math.max(bad, e) end\n").replace("local bad, old, grip, cnt = 0, 0, 0, 0","local bad, old, grip, cnt, why = 0, 0, 0, 0, {}")
a='print("✗ 関節が伸びる") end'; assert a in s
s=s.replace(a,'local t = {}; for k, v in why do table.insert(t, k .. v) end; table.sort(t); print("✗ 関節が伸びる", #t, table.concat(t, " ", 1, math.min(#t, 12))) end')
# 一つの動きの中の、コマの間も測る
s=s.replace('	print("切り替え中の骨','''	for _, n in clips do
		p:play(n, { restart = true }); p.fade = 0
		for k = 0, 150 do p.time = k / 150 * p.clip.len; p:update(0, CF.identity); if k == 0 then p.L = lens(p.X) end; for i, v in lens(p.X) do local e = math.abs(v - p.L[i]); if e > 1 then why[n .. " " .. LIMB[i][1]] = math.floor(e) end; bad = math.max(bad, e) end end
	end
	print("切り替え中の骨''')
open(p,'w').write(s)
p='src/client/Puppet.luau'; s=open(p).read()
i=s.index("local LEGS = {"); j=s.index("-- 二つの姿勢を混ぜる"); 
a='''	local X, read = self.X, Lib.read
	for i = 1, self.count do
		local x, y, z, a, b, d, w = read(c.buf, self.count, c.n, c.loop, f, i)
		X[i] = CFrame.new(x * M, y * M, z * M, a, b, d, w)
	end
'''; assert a in s
s=s.replace(a,'''	local X = self.X
	sample(self, c, f, X, "main")
''')
a='''		local get = function(i: number): CFrame
			local x, y, z, a, b, d, w = read(g.buf, self.count, g.n, true, legs.time * 30, i)
			return CFrame.new(x * M, y * M, z * M, a, b, d, w)
		end
'''; assert a in s
s=s.replace(a,'''		self.gait = self.gait or {}
		sample(self, g, legs.time * 30, self.gait, "legs")
		local get = function(i: number): CFrame return self.gait[i] end
''')
a="local LEGS = {"; k=s.index(a)
s=s[:k]+'''-- 時刻 f コマ目の姿勢。コマとコマの間も、曲がりで補う（位置で補うと、速い振りで腕が縮む）
local function sample(self: any, c: any, f: number, X: { CFrame }, key: string)
	local q = self[key]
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

'''+s[k:]
open(p,'w').write(s)
