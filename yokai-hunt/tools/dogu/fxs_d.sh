# 技を立体のまま書き出して描く: fxs.sh 名=N:BLADE番号:はじめ:間隔:枚数 …
cd /home/user/sakuapp/yokai-hunt/rbx
i=0; for q in "$@"; do ( n=${q%%=*}; IFS=: read k b t0 dt c <<< "${q#*=}"
python3 - $n $S <<'P'
import sys
n,S=sys.argv[1:]; s=open('tests/sim.luau').read(); a='tick(tonumber(process.env.SEC) or 2.4); Hud.gui = Hud.gui.Parent:FindFirstChild("Trial")'
assert s.count(a)==1
s=s.replace("G.pick(tonumber(process.env.BLADE) or 6); G.try();", 'G.pick(tonumber(process.env.BLADE) or 6); if process.env.SKIN then player:SetAttribute("Skin", process.env.SKIN) end; G.try(); print("衣", player:GetAttribute("Skin"));')
open(f'tests/sim_{n}.luau','w').write(s.replace(a,'''
local pup, Pu = {}, env.require(clientDir.Puppet); local up = Pu.update
Pu.update = function(self, ...) pup[self] = true; return up(self, ...) end
local Tn = env.require(clientDir.Trial)
env.game:GetService("RunService"):BindToRenderStep("zz", 0, function() local c = Tn.now(); if c and c.pos then local k = env.workspace.CurrentCamera; k.CFrame = env.CFrame.lookAt(c.pos, c.look); k.FieldOfView = c.fov end end)
local function cf(c) return { c:GetComponents() } end
local all = {}
for f = 0, tonumber(process.env.FC) - 1 do
	tick(f == 0 and tonumber(process.env.F0) or tonumber(process.env.FD))
	pup = {}; tick(1 / 60)
	local o = { cam = cf(env.workspace.CurrentCamera.CFrame), fov = env.workspace.CurrentCamera.FieldOfView, parts = {}, bones = {}, bb = {} }
	for p in pup do if (p:at("Hips").Position - Tn.now().look).Magnitude > 45 then continue end; local l = {}; for _, k in p.names do l[k] = { p:at(k).Position.X, p:at(k).Position.Y, p:at(k).Position.Z } end; table.insert(o.bones, { who = p.who, l = l }) end
	for _, p in env.workspace:FindFirstChild("Fx"):GetDescendants() do
		if p.ClassName == "SurfaceGui" then
			local im = {}
			for _, k in p._kids do if k.ClassName == "ImageLabel" then table.insert(im, { z = k.ZIndex or 1, off = { k.ImageRectOffset.X, k.ImageRectOffset.Y }, rs = { k.ImageRectSize.X, k.ImageRectSize.Y }, t = k.ImageTransparency, col = k.ImageColor3 and { k.ImageColor3.R, k.ImageColor3.G, k.ImageColor3.B }, pos = { k.Position and k.Position.X.Offset or 0, k.Position and k.Position.Y.Offset or 0 }, size = { k.Size.X.Offset, k.Size.Y.Offset }, rot = k.Rotation or 0 }) end end
			table.insert(o.parts, { cf = cf(p.Parent.CFrame), size = { p.Parent.Size.X, p.Parent.Size.Y }, face = tostring(p.Face), canvas = { p.CanvasSize.X, p.CanvasSize.Y }, im = im })
		elseif p.ClassName == "BillboardGui" then
			local k = p._kids[1]
			if k and k.ImageRectSize and p.Parent.CFrame and p.Size then table.insert(o.bb, { p = { p.Parent.CFrame.Position.X, p.Parent.CFrame.Position.Y, p.Parent.CFrame.Position.Z }, size = p.Size.X.Scale, off = { k.ImageRectOffset and k.ImageRectOffset.X or 0, k.ImageRectOffset and k.ImageRectOffset.Y or 0 }, rs = k.ImageRectSize.X, t = k.ImageTransparency, rot = k.Rotation or 0 }) end
		elseif p.ClassName == "Beam" and p.Attachment0 and p.Attachment0.Position and p.Attachment0.Parent.CFrame then
			local h = p.Attachment0.Parent.CFrame
			local a, b = h * p.Attachment0.Position, p.Attachment1.Parent.CFrame * p.Attachment1.Position
			table.insert(o.bb, { a = { a.X, a.Y, a.Z }, b = { b.X, b.Y, b.Z }, w = { p.Width0, p.Width1 }, col = tostring(p.Texture or "") })
		elseif p.Size and p.Transparency == 0 and type(p.Size) ~= "number" and math.abs(p.Size.Z / p.Size.Y - 0.539) < 0.003 then
			table.insert(o.parts, { rib = true, cf = cf(p.CFrame), size = { p.Size.X, p.Size.Y, p.Size.Z } })
		end
	end
	table.insert(all, o); if f == 0 then for p in pup do print("人形", p.who, p.skin, p.aura ~= nil, p.aura and p.aura.doors ~= nil, p.aura and p.aura.doors and p.aura.doors.see, p.aura and p.aura.doors and p.aura.doors.list[1].s.l[1].o.Parent) end end
end
fs.writeFile("%s/h/fx_%s.json", env.game:GetService("HttpService"):JSONEncode(all)); print("書いた", errors); process.exit(0)''' % (S,n)))
P
UI=trial N=$k BLADE=$b F0=$t0 FD=$dt FC=$c STUB=1 timeout 100 $S/lune/bin/lune run tests/sim_$n.luau 1 30 1 village touch new > $S/r/fx_$n.log 2>&1; rm tests/sim_$n.luau; tail -n 2 $S/r/fx_$n.log | cut -c1-300
$S/venv/bin/python $S/fxs.py $n ) & i=$((i+1)); [ $((i%4)) = 0 ] && wait; done; wait
