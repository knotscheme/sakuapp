"""奥義を、ゲームの本物の処理（Trial・Grand・Spirit…）で動かし、一コマずつの骨・光・部品を書き出す。S=作業の置き場 python tools/ougi_dump.py 刀 [はじめ 間隔 枚数]"""
import sys, os, subprocess
R = os.path.dirname(os.path.abspath(__file__))+'/../rbx/'; S = os.environ['S']; b = sys.argv[1]; FREE = float(__import__('re').search(r'\t'+b+r' = \{ name = "[^"]+", at = .*?free = ([\d.]+)', open(R+'src/shared/Config.luau').read())[1]); F0, FD, FC = (sys.argv[2:5]+['0.45', '0.0168', str(192 if b == 'hatsuhi' else int((FREE+.85)*30))][len(sys.argv)-2:])[:3]
ORDER = 'mumei shiranagashi uemura honeshigure tsujikaze yakusoku nureba yamaoroshi mizukagami yonaki hataori yatsuka hyoka wadachi shirasawari muen yuibi kyubi guren hatsuhi'.split()
SKIN = dict(kyubi='kyubi', guren='guren', hatsuhi='shogatsu', shirasawari='uragoromo').get(b, '')
s = open(R+'../tools/dogu/gfs.sh').read(); s = s.split("s.replace(a,'''\n")[1].split("''' % (S,n)")[0]
a = s.index('for p in pup do'); e = s.index('\n', a)
s = s[:a]+'''for p in pup do if (p:at("Hips").Position - Tn.now().look).Magnitude > 60 then continue end
		local l = {}; for i, k in p.names do l[k] = cf(p.root * p.X[i]) end; for k, c in p.extra or {} do if not l[k] and c.GetComponents then l[k] = cf(p.root * c) end end
		local see, hl = 1, nil; for _, q in p.model:GetDescendants() do if q.Name == "M_Upper" or q.Name == "M_Body" or q.Name == "M_Body1" then see = 1 - (q.Transparency or 0) elseif q.ClassName == "Highlight" and q.Enabled ~= false then hl = { q.FillColor.R, q.FillColor.G, q.FillColor.B, q.FillTransparency or 0, q.OutlineColor and q.OutlineColor.R or 1, q.OutlineColor and q.OutlineColor.G or 1, q.OutlineColor and q.OutlineColor.B or 1, q.OutlineTransparency or 0 } end end
		table.insert(o.bones, { who = p.who, skin = p.skin, blade = p.blade, tucked = p.tucked, l = l, z = p.m, see = see, hl = hl }) end'''+s[e:]
s = s.replace('k.FieldOfView = c.fov end end)', 'k.FieldOfView = c.fov end end)\nlocal SW = env.require(shared.Swords); local Sp = env.require(clientDir.Spirit); local hd = Sp.hide; Sp.hide = function(k, sec) hd(k, 99) end', 1).replace('table.insert(all, o)', '''for _, p in env.workspace:FindFirstChild("Trial") and env.workspace.Trial:GetDescendants() or {} do if p.CFrame and p.Size and p.ClassName ~= "Attachment" then table.insert(o.parts, { name = p.Name, cf = cf(p.CFrame), size = v3(p.Size), doll = true }) end end
	table.insert(all, o)''', 1) % (S, 'og_'+b)
u = 'im = im })'; assert s.count(u) == 1; s = s.replace(u, 'im = im, face = p.ClassName == "SurfaceGui" and p.Face and (tostring(p.Face.Name or p.Face)) or nil, s3 = v3(p.Parent.Size), cv = p.ClassName == "SurfaceGui" and p.CanvasSize and { p.CanvasSize.X, p.CanvasSize.Y } or nil })')
u = 'gr = gr })'; assert s.count(u) == 1; s = s.replace(u, 'gr = gr, po = { ps and ps.X.Offset or 0, ps and ps.Y.Offset or 0 }, so = { sz and sz.X.Offset or 0, sz and sz.Y.Offset or 0 } })')
s = s.replace('JSONEncode(all)', 'JSONEncode({ sw = SW[%r], f = all, name = env.require(shared.Config).ougi.of[%r].name })' % (b, b))
m = open(R+'tests/sim.luau').read(); a = 'tick(tonumber(process.env.SEC) or 2.4); Hud.gui = Hud.gui.Parent:FindFirstChild("Trial")'; assert m.count(a) == 1
m = m.replace('G.pick(tonumber(process.env.BLADE) or 6); G.try();', 'G.pick(tonumber(process.env.BLADE) or 6); if process.env.SKIN ~= "" then player:SetAttribute("Skin", process.env.SKIN) end; G.try();'); f = R+f'tests/simo_{b}.luau'; open(f, 'w').write(m.replace(a, s))
try: r = subprocess.run([S+'/lune/bin/lune', 'run', f'tests/simo_{b}.luau', '1', '30', '1', 'village', 'touch', 'new'], cwd=R, env={**os.environ, 'UI': 'trial', 'N': '4', 'BLADE': str(ORDER.index(b)+1), 'SKIN': SKIN, 'F0': F0, 'FD': FD, 'FC': FC, 'STUB': '1'}, capture_output=True, text=True, timeout=110)
finally: os.remove(f)
print(b, (r.stdout+r.stderr).strip().split('\n')[-1][:300])
