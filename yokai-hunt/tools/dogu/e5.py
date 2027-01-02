exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('server/Main.server.luau',
("if h.jinki < C.musou.need or now < h.musou or far > (C.ougi.reach + 1.5) * M then","if h.jinki < C.musou.need or now < h.musou or far > (C.ougi.reach + 1.5 + (foe and foe.def.reach or 0)) * M then"),
("if inside(x, z, m.def.big and math.max(1, m.def.body) or 0) then strike(p, name, m.uid, dmg, Vector3.new(x, Stage.y(z) + 1.0 * M, z)) end","if inside(x, z, m.def.big and math.max(1, m.def.reach or m.def.body) or 0) then strike(p, name, m.uid, dmg, close(m, r)) end"),
("local function gale(p: Player, main: any)","local function gale(p: Player, main: any)"),
)
s=open('server/Main.server.luau').read()
a="	local function inside(x: number, z: number, extra: number): boolean\n"; assert s.count(a)==1
i=s.rfind("\nlocal function ",0,s.index(a)); j=s.rfind("\n",0,i+1)
# コメント行の前へ置く
k=i
while s[s.rfind("\n",0,k)+1:k].startswith("--"): k=s.rfind("\n",0,k)
s=s[:k]+"\n-- 技の当たる所。見上げる体なら、中心ではなく、自分に近い側\nlocal function close(m: any, r: BasePart): Vector3\n	local x, z = Mobs.where(m)\n	local v = Vector3.new(x - r.Position.X, 0, z - r.Position.Z)\n	if m.def.reach and v.Magnitude > 3 * M then local q = r.Position + v.Unit * 3 * M; x, z = q.X, q.Z end\n	return Vector3.new(x, Stage.y(z) + 1.0 * M, z)\nend"+s[k:]
open('server/Main.server.luau','w').write(s)
ed('server/Mobs.luau',("(r + (m.def.size and m.def.body * 0.7 or 0)) * M","(r + (m.def.reach or m.def.size and m.def.body * 0.7 or 0)) * M"))
