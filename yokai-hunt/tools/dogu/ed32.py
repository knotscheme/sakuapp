import os,re; exec(open(os.environ['S']+'/e70.py').read())
s=open('tools/raid_flag.py').read(); s=s.replace("'初日の欠片　五')):      # 数は shared/Raid.luau の cost と同じに","'初日の欠片　五')):"); open('tools/raid_flag.py','w').write(s)
f='rbx/src/client/Fest.luau'; s=open(f).read()
for a in ('	local function terms(): string','	local function list(): string'):
    i=s.index(a); j=s.index('\n	end\n',i)+6; s=s[:i]+s[j:]
open(f,'w').write(s)
ed('rbx/src/shared/Config.luau',("dmg = 60, last = 378, free = 3.6, wide = 1.35 }","dmg = 60, last = 378, free = 4.9, wide = 1.35, turn = { 1.25, 0.24 }, lift = 2.4 }"),
("-- wide: 大狐が収まるまで、カメラを引く","-- wide: 大狐が収まるまで、カメラを引く。turn: 回り込む角（始め→止め）。陽を正面に捉える。lift: 止めの後に見上げる高さ"))
new="""local function ouTurn(o: any, t: number, a: number, k: number): (number, number) -- 回り込む角と、見上げる分（m）
	if not o.turn then return a + t * k, 0 end
	local last = o.at[#o.at]
	local u = math.clamp((t - 0.6) / (last - 0.9), 0, 1)
	local v = math.clamp((t - last + 0.2) / 0.9, 0, 1)
	return o.turn[1] + (o.turn[2] - o.turn[1]) * u * u * (3 - 2 * u), (o.lift or 0) * v * v * (3 - 2 * v)
end
"""
s=open('rbx/src/client/Swing.luau').read(); i=s.index('-- 奥義：立ち回りは刀ごと'); s=s[:i]+new.replace('local function ouTurn','function Swing.turn')+s[i:]; open('rbx/src/client/Swing.luau','w').write(s)
ed('rbx/src/client/Main.client.luau',
("		head = st.ouC + Vector3.new(0, (foe and","		local turn_, lift_ = Swing.turn(art(), ouT, 0.55, 0.3)\n		head = st.ouC + Vector3.new(0, lift_ * M * grown() + (foe and"),
("CFrame.Angles(0, 0.55 + ouT * 0.3, 0) * ouCam","CFrame.Angles(0, turn_, 0) * ouCam"),
("grown() + Vector3.new(0, 1.5, 0)\n","grown() + Vector3.new(0, 1.5 - lift_ * M * grown() * 1.1, 0)\n"))
ed('rbx/src/client/Trial.luau',
("		from, at, fov = h + CFrame.Angles(0, 0.6 + t * 0.26, 0) * cur.view","		local turn, lift = Swing.turn(cur.ou.w, t, 0.6, 0.26)\n		from, at, fov = h + CFrame.Angles(0, turn, 0) * cur.view"),
("+ Vector3.new(0, 1.2, 0), h - Vector3.new(0, 1.6, 0), 60","+ Vector3.new(0, 1.2 - lift, 0), h + Vector3.new(0, lift * 2.6 - 1.6, 0), 60"))
ed('rbx/src/client/Hinode.luau',
("while o.alive and o.t < left + 1.6 do","while o.alive and o.t < left + 2.7 do"),("(o.t - left - 0.7) / 0.8","(o.t - left - 1.85) / 0.8"))
s=open('rbx/src/client/Spirit.luau').read(); a='-- 主人公の背後に立ち上がって吠え、身を沈め'; assert s.count(a)==1
s=s.replace(a,"""-- 初日の出の結び：昇りきった陽を背に、獅子が黒い影となって現れ、天へ吠える。縁だけが金に燃える
function Spirit.dawn(q: any, low: Vector3, yaw: number, k: number)
	if not RS.Models:FindFirstChild("shishi") then return end
	local z = 4.6 * k
	local s = make({ who = "shishi", idle = "idle", wake = { "roar", 0.15, 1.12 }, fill = { 52, 16, 10, 0.34 }, smoke = 5 * k, alpha = 1 }, 1, q.y, "hatsuhi", z)
	s.glow.OutlineColor, s.lamp.Range = Color3.fromRGB(255, 214, 128), 30
	local face = CFrame.Angles(0, yaw, 0) -- 前（-z）が、相手の向こう
	local cf = CFrame.new(low + face:VectorToWorldSpace(Vector3.new(k > 1 and 5.5 * k or 1.1, 0, -8.2 * k) * M)) * face * CFrame.Angles(0, math.pi - 0.34, 0)
	local t, cried = 0, false
	task.spawn(function()
		while t < 2.75 and not q.off do
			local dt = math.min(0.05, task.wait())
			t += dt
			s.p:update(dt, cf)
			s.spot.CFrame, s.low.CFrame = CFrame.new(s.p:at("Chest").Position), CFrame.new(cf.Position + Vector3.new(0, 0.4, 0))
			shade(s, ease(t / 0.35) * (1 - ease((t - 2.05) / 0.6)))
			if t > 0.42 and not cried then -- 吠え声で、金の輪と火の粉が広がる
				cried = true
				Fx.sound("roar_shishi", nil, 0.85, 1)
				local h = s.p:at("Head").Position
				for i = 0, 2 do task.delay(i * 0.2, function() if not q.off then Fx.card(h, "ring", 9 * k, i * 40, Color3.fromRGB(255, 206, 116), 0.6, 4.5, 1.5) end end) end
				Fx.motes("ember", h, Vector3.yAxis, 6); Fx.dust(cf.Position, 2); Fx.shake = math.max(Fx.shake, 0.9); Fx.haptic(true)
			end
			if t > 2.05 and not s.gone then s.gone = true; Fx.motes("ember", s.spot.Position, Vector3.yAxis, 7); Fx.papers(cf.Position, 18) end
		end
		drop({ list = { s } })
	end)
end
"""+a)
open('rbx/src/client/Spirit.luau','w').write(s)
ed('rbx/src/client/Grand.luau',("		Fx.sound(\"sho\", nil, 0.8, 1.2); Fx.sound(\"suzu\", nil, 0.5, 0.6)\n","		Fx.sound(\"sho\", nil, 0.8, 1.2); Fx.sound(\"suzu\", nil, 0.5, 0.6)\n		task.delay(0.42, function() if not q.off then Spirit.dawn(q, low, q.yaw, workspace:GetAttribute(\"Wide\") and 2.6 or 1) end end)\n"))
