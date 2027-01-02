import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/kami_fx.py',("cv2.imwrite(f'{U}/fx_kami.png', a); cv2.imwrite(f'{U}/fx_kami2.png', b)","tm = lambda i: (lambda c, g: np.rot90(np.dstack([(c/np.maximum(g, 1)*(np.clip((g-105)/133., 0, 1)**1.5*.80+.16)*255).clip(0, 255), i[..., 3:]]).astype(np.uint8), -1))(i[..., :3].astype(float), i[..., :3].astype(float).mean(2, keepdims=True)); a, b = tm(a), tm(b); cv2.imwrite(f'{U}/fx_kami.png', a); cv2.imwrite(f'{U}/fx_kami2.png', b)"),
("髪は左が根元、右が先（先は朱）","髪は上が根元、下が先（先は朱）。Beam の絵は、縦が帯の長さの向き"))
ed('tools/fox_fx.py',("cv2.imwrite(f'{U}/fx_tail.png', a); cv2.imwrite(f'{U}/fx_tailglow.png', b)","cv2.imwrite(f'{U}/fx_tail.png', np.rot90(a, -1)); cv2.imwrite(f'{U}/fx_tailglow.png', np.rot90(b, -1))"),
("（左が根元、右が先）","（描く時は左が根元、右が先。Beam の絵は縦が長さの向きなので、回して書き出す：上が根元）"))
ed('rbx/src/client/Kami.luau',("q[1] * size * (i > 3 and 0.8 or 1.1), 0, 0.72, 1.15, q[5] * u","q[1] * size * (i > 3 and 0.8 or 1.1), 0, 1, 0.8, q[5] * u"),
("0.55 * warm, 0.72 - 0.6 * warm","0.55 * warm, 1 - 0.7 * warm"),
("local c = Color3.new(1, 1, 1)","local c = Color3.fromRGB(226, 220, 208)"))
ed('rbx/src/client/Fest.luau',("local Forge = require(Shared.Forge)","local Forge = require(Shared.Forge)\nlocal Kami = require(script.Parent:WaitForChild(\"Kami\")) :: any"),
("	local doll: any = nil\n","	local doll: any = nil\n	local mane: any, laid, seat = nil, CFrame.identity, CFrame.identity -- 刀掛けの刀の、柄頭の髪\n"),
("		if doll then doll:destroy(); doll = nil end","		if doll then doll:destroy(); doll = nil end\n		if mane then mane:destroy(); mane = nil end"),
(""""raid_sword") end
""",""""raid_sword") end
		-- 刀掛け：抜き身を上に（刃を上へ、柄を左へ）、鞘を台に寝かせる
		local sheath = rack and rack:FindFirstChild(Raid.blade .. "_Sheath")
		if blade and sheath then
			local function lay(o: Instance, n: string, c: CFrame)
				local p, b = o:Clone() :: any, Swords[Raid.blade][n]
				p.CFrame = c * CFrame.new(Vector3.new(-b[1], b[3], b[2]) * M)
				p.Parent = workspace
				table.insert(mine, p)
			end
			local a = 0.0952 -- 反りの分だけ傾け、柄と峰の二か所で受ける
			local e, u = Vector3.new(-1, 0, 0), Vector3.yAxis
			laid = CFrame.fromMatrix(at(R.rack[1], R.rack[2], 1.212), e * math.sin(a) - u * math.cos(a), e * math.cos(a) + u * math.sin(a), -Vector3.zAxis) * CFrame.new(Vector3.new(-0.071, -0.2075, 0) * M)
			lay(blade, "Blade", laid)
			lay(sheath, "Sheath", CFrame.fromMatrix(at(R.rack[1], R.rack[2] - 0.115, 0.68), Vector3.zAxis, e, -u) * CFrame.new(Vector3.new(-0.060, -0.39, 0) * M))
			mane = Kami.new(Raid.blade, M)
			seat = CFrame.new(at(R.rack[1], R.rack[2] + 0.3, 0.62))
		end
"""),
("		if doll then doll:update(dt","		if mane then mane:step(dt, laid, nil, seat) end\n		if doll then doll:update(dt"))
ed('rbx/src/client/Village.luau',("		for n, f in folk do\n			local d = r and","		for n, f in Wardrobe.now() and {} or folk do -- 着物屋の中では、外の人の動きを止めて軽くする\n			local d = r and"))
