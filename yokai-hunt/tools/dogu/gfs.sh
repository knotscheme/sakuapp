# 技を立体のまま書き出して描く: fxs.sh 名=N:BLADE番号:はじめ:間隔:枚数 …
cd /home/user/sakuapp/yokai-hunt/rbx
i=0; for q in "$@"; do ( n=${q%%=*}; IFS=: read k b t0 dt c <<< "${q#*=}"
python3 - $n $S <<'P'
import sys
n,S=sys.argv[1:]; s=open('tests/sim.luau').read(); a='tick(tonumber(process.env.SEC) or 2.4); Hud.gui = Hud.gui.Parent:FindFirstChild("Trial")'
assert s.count(a)==1
s=s.replace("G.pick(tonumber(process.env.BLADE) or 6); G.try();", 'G.pick(tonumber(process.env.BLADE) or 6); if process.env.SKIN then player:SetAttribute("Skin", process.env.SKIN) end; G.try(); print("衣", player:GetAttribute("Skin"));')
open(f'tests/simg_{n}.luau','w').write(s.replace(a,'''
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
	for p in pup do if (p:at("Hips").Position - Tn.now().look).Magnitude > 45 then continue end; local l = {}; local mm = p.who == "oniude" and (p.model:GetDescendants()) and {} or nil; if mm then for i, k in p.names do mm[i] = cf(p:at(k)) end end; for _, k in p.names do l[k] = { p:at(k).Position.X, p:at(k).Position.Y, p:at(k).Position.Z } end; table.insert(o.bones, { who = p.who, l = l, m = mm, z = p.m, see = (function() for _, q in p.model:GetDescendants() do if q.Name == "M_Upper" then return 1 - (q.Transparency or 0) end end; return 1 end)() }) end
	local function ims(g, rot, out_)
		for _, k in g._kids do
			if k.ClassName == "Frame" then ims(k, k.Rotation or 0, out_)
			elseif k.ClassName == "ImageLabel" and k.Visible ~= false then
				local gr; for _, u in k._kids do if u.ClassName == "UIGradient" and u.Enabled ~= false and u.Transparency then gr = { r = u.Rotation or 0, k = {} }; local T = u.Transparency; for _, q in (type(T) == "table" and (T.Keypoints or T)) or T.Keypoints do table.insert(gr.k, { q.Time, q.Value }) end end end
				local c, ps, sz, an = k.ImageColor3, k.Position, k.Size, k.AnchorPoint
				table.insert(out_, { n = tostring(k.Image), z = k.ZIndex or 1, off = { k.ImageRectOffset and k.ImageRectOffset.X or 0, k.ImageRectOffset and k.ImageRectOffset.Y or 0 }, rs = { k.ImageRectSize and k.ImageRectSize.X or 0, k.ImageRectSize and k.ImageRectSize.Y or 0 }, t = k.ImageTransparency or 0, col = c and { c.R, c.G, c.B } or { 1, 1, 1 }, rot = k.Rotation or 0, hold = rot, pos = { ps and ps.X.Scale or 0, ps and ps.Y.Scale or 0 }, size = { sz and sz.X.Scale or 1, sz and sz.Y.Scale or 1 }, an = { an and an.X or 0, an and an.Y or 0 }, gr = gr })
			end
		end
	end
	local function v3(v) return v and { v.X, v.Y, v.Z } or { 0, 0, 0 } end
	for _, p in env.workspace:FindFirstChild("Fx"):GetDescendants() do
		if (p.ClassName == "SurfaceGui" or p.ClassName == "BillboardGui") and p.Parent and p.Parent.CFrame and p.Enabled ~= false then
			local im = {}; ims(p, 0, im)
			if #im > 0 then table.insert(o.bb, { gui = p.ClassName == "BillboardGui", cf = cf(p.Parent.CFrame), size = p.ClassName == "BillboardGui" and { p.Size.X.Scale, p.Size.Y.Scale } or { p.Parent.Size.X, p.Parent.Size.Z }, so = v3(p.StudsOffset), sw = v3(p.StudsOffsetWorldSpace), im = im }) end
		elseif p.ClassName == "Beam" and p.Attachment0 and p.Attachment0.Position and p.Attachment0.Parent.CFrame and p.Enabled ~= false then
			local h = p.Attachment0.Parent.CFrame
			local a, b = h * p.Attachment0.Position, p.Attachment1.Parent.CFrame * p.Attachment1.Position
			local c = p.Color and (p.Color.Keypoints and p.Color.Keypoints[1].Value or p.Color)
			local tr = p.Transparency and (p.Transparency.Keypoints and p.Transparency.Keypoints[1].Value) or 0.4
			table.insert(o.bb, { a = v3(a), b = v3(b), w = { p.Width0, p.Width1 }, c = { c and c.R or 1, c and c.G or 1, c and c.B or 1 }, t = tr })
		elseif p.ClassName == "MeshPart" and p.CFrame and p.Size and (p.Transparency or 0) < 0.9 then
			table.insert(o.parts, { name = p.Name, cf = cf(p.CFrame), size = v3(p.Size) })
		end
	end
	table.insert(all, o)
end
fs.writeFile("%s/h/fx_%s.json", env.game:GetService("HttpService"):JSONEncode(all)); print("書いた", errors); process.exit(0)''' % (S,n)))
P
UI=trial N=$k BLADE=$b F0=$t0 FD=$dt FC=$c STUB=1 timeout 100 $S/lune/bin/lune run tests/simg_$n.luau 1 30 1 village touch new > $S/r/fx_$n.log 2>&1; rm tests/simg_$n.luau; tail -n 2 $S/r/fx_$n.log | cut -c1-300
$S/venv/bin/python $S/gfs.py $n ) & i=$((i+1)); [ $((i%4)) = 0 ] && wait; done; wait
