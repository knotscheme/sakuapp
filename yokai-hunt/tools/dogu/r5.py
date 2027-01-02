def ed(p,L):
    s=open(p).read()
    for a,b in L: assert s.count(a)==1,(p,s.count(a),a); s=s.replace(a,b)
    open(p,'w').write(s)
ed('tools/hero_export.py',[("'shogatsu': ((.452, .536, .310, .384), (.118, .192, .541, .592))}.get","'shogatsu': ((.452, .536, .310, .384), (.118, .192, .541, .592)), 'uragoromo': ((.562, .658, .394, .466), (.1506, .2321, .6686, .7276))}.get")])
ed('tools/rbx_bones.py',[("'shogatsu', ","'shogatsu', 'uragoromo', ")])
ed('rbx/src/shared/Outfit.luau',[('Outfit.order = { "kyubi", "shogatsu", "kaihatsu" }','Outfit.order = { "uragoromo", "kyubi", "shogatsu", "kaihatsu" }'),
 ("-- dev: ","-- clear: その章を終えた人のもの（売らない。前に終えた人も、もらえる）\n-- dev: "),
 ("	kyubi = { char","	uragoromo = { char = \"nanashi\", name = \"裏衣\", line = \"裏の家から、着たまま帰ってきた衣。背の障子の向こうで、まだ誰かが手をついている。\", model = \"uragoromo\", pass = 0, robux = 0, clear = 6 },\n	kyubi = { char")])
s=open('rbx/src/shared/Forge.luau').read(); a='shirasawari = { name = "白障", from = "手障子",'; assert s.count(a)==1; s=s.replace(a,a+' outfit = "uragoromo",'); b='溜め斬りで影の手が一度に伸びる", cost = { san = 6, tegata = 4, kubinuno = 3, tama = 16 }'; assert s.count(b)==1; s=s.replace(b,'溜め斬りで影の手が一度に伸びる", cost = {}, how = "第六章を終えるともらえる"'); open('rbx/src/shared/Forge.luau','w').write(s)
ed('rbx/src/server/Save.luau',[('b.d.code["raid_" .. id] == true or','b.d.code["raid_" .. id] == true or o.clear ~= nil and b.d.won[Stage.ids[o.clear]] == true or')])
ed('rbx/src/server/World.luau',[('shogatsu = "shogatsu_extra",','shogatsu = "shogatsu_extra", uragoromo = "uragoromo_extra",')])
ed('rbx/src/client/Wardrobe.luau',[('or def.raid and "討伐でもらえる" or','or def.raid and "討伐でもらえる" or def.clear and "章を終えるともらえる" or'),
 ('or sell and "一度求めれば','or sell and def.clear and "第六章を終えると、刀といっしょにもらえる" or sell and "一度求めれば')])
ed('rbx/src/client/Aura.luau',[('local Aura = {}\n','local Shoji = require(script.Parent:WaitForChild("Shoji")) :: any\nlocal Aura = {}\n'),
 ('首の鈴だけ\n','首の鈴だけ。裏衣：背に浮かぶ六枚の障子と、紙の火の粉と、腰の鈴\n'),
 ('if skin ~= "kyubi" and skin ~= "shogatsu" then','if skin ~= "kyubi" and skin ~= "shogatsu" and skin ~= "uragoromo" then'),
 ('	self.edge = Fx.spot(Vector3.zero)\n','	self.edge = Fx.spot(Vector3.zero)\n	if skin == "uragoromo" then self.doors = Shoji.wear() end\n'),
 ('	-- 鈴：走る間は','	if self.doors then self.doors.step(dt, root, near and 0 or 1, far, fight and sp > 9 and sp < 70, jump) end\n	-- 鈴：走る間は'),
 ('	for _, f in self.fires do f.o.Parent = not on','	if self.doors then self.doors.hide(on) end\n	for _, f in self.fires do f.o.Parent = not on'),
 ('	self.host:Destroy(); self.edge:Destroy()\n','	self.host:Destroy(); self.edge:Destroy()\n	if self.doors then self.doors.drop() end\n')])
ed('rbx/src/client/Shoji.luau',[('---------------------------------------------------------------- 奥義「開かずの間」','''---------------------------------------------------------------- 着せ替え「裏衣」：背に浮かぶ六枚。斬ると灯りが強まり、時おり影の手が伸びる。見た目だけで、当たらない
-- 横, 高さ, 奥行き(m), 幅(m), 向き, 傾き(度)。設定画の並び（左右で同じ）
local BACK = { { 0.62, 1.52, 0.30, 0.46, 20, 2 }, { 0.36, 1.62, 0.62, 0.40, 8, -3 }, { 0.86, 1.20, 0.48, 0.46, 30, 9 } }
function Shoji.wear(): any
	local o: any = { list = {}, t = math.random() * 9, face = 1, see = 0, wait = 0, n = 0 }
	for side = -1, 1, 2 do for j, b in BACK do
		local s = pane(b[4] * M, b[4] * 2 * M)
		for k = 1, j == 2 and 1 or 2 do s.hand(0.26 + k * 0.17 + math.random() * 0.12, 0.22 + k * 0.22 + math.random() * 0.12, 330, math.random(-24, 24)) end
		table.insert(o.list, { s = s, b = b, side = side, kick = 0, v = math.random() * 9 })
	end end
	function o.step(dt: number, root: CFrame, show: number, far: number, cut: boolean, jump: boolean)
		o.t += dt
		o.cf = (jump or not o.cf) and root or o.cf:Lerp(root, 1 - math.exp(-dt * 9)) -- 少し遅れて付いてくる
		local cf: CFrame = o.cf
		for _, a in live do if a.cf and (a.cf.Position - root.Position).Magnitude < 1.5 * M then show = 0 end end -- 無双の障子が立つ間は、しまう
		if far > 130 then show = 0 end
		local cam = workspace.CurrentCamera.CFrame.Position - root.Position
		local f = math.clamp(0.5 + flat(cam):Dot(flat(root.LookVector)) * 1.6, 0, 1) -- 1: 前から見ている、0: 背中ごし
		o.face += (f - o.face) * (1 - math.exp(-dt * 6))
		o.see += (show - o.see) * (1 - math.exp(-dt * 6))
		o.wait -= dt
		if cut and o.wait <= 0 and o.see > 0.5 then
			o.wait = 0.55; o.n += 1
			local q = o.list[o.n * 5 % 6 + 1]
			for _, e in o.list do e.kick = math.max(e.kick, 0.55) end
			q.kick = 1
			if far < 70 then
				rip(q.s.at, root.LookVector, 0.35)
				reach(q.s.at, (root * CFrame.new(q.side * 0.35 * M, 0.55 * M, -1.35 * M)).Position, 0.62 * M, 0, 0.2, 0.3)
			end
		end
		local wide = 1 + 0.75 * (1 - o.face) -- 背中ごしの時は左右へ開いて、前をふさがない
		local base = 0.42 + 0.48 * o.face
		for i, q in o.list do
			local b = q.b
			q.kick = math.max(0, q.kick - dt * 2.4)
			local y = b[2] - C.hip + 0.035 * math.sin(o.t * 1.2 + q.v)
			q.s.set(cf * CFrame.new(q.side * b[1] * wide * M, y * M, (b[3] - q.kick * 0.10) * M) * CFrame.Angles(0, math.rad(b[5]) * -q.side, math.rad(b[6] + 1.5 * math.sin(o.t * 0.8 + q.v)) * -q.side),
				o.see * math.min(0.95, base + 0.35 * q.kick), 0.60 + 0.32 * q.kick + 0.12 * math.noise(o.t * 3, i * 7))
		end
	end
	function o.hide(on: boolean) o.cf = nil; for _, q in o.list do for _, l in q.s.l do l.o.Parent = not on and workspace or nil end end end
	function o.drop() for _, q in o.list do q.s.drop() end end
	return o
end
---------------------------------------------------------------- 奥義「開かずの間」''')])
