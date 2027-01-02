import os; os.chdir('/home/user/sakuapp/yokai-hunt/rbx/src')
exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('shared/Ruby.luau',('\n厄で=やく','\n初日=はつひ 初日の出=はつひ,で 初日の欠片=はつひ,かけら\n厄で=やく'))
ed('client/Main.client.luau',('and (Stage.n > 1 and Quest.air or 0.56) or ph == "win" and 0.36','and (Stage.n > 1 and Quest.air or 0.56) or ph == "win" and (Stage.n == Stage.raid and Quest.air or 0.36)'),
('hp < 30 and -0.6 or -0.22)','hp < 30 and -0.6 or Quest.sat or -0.22)'))
s=open('client/Quest20.luau').read()
def r(a,b):
    global s
    assert s.count(a)==1,(s.count(a),a); s=s.replace(a,b)
r("0.24, rgb(255, 246, 228) }","0.06, rgb(255, 244, 226) }")
r("0.27, rgb(255, 240, 226) }","0.20, rgb(255, 240, 226) }")
r("local FAR = 700","local FAR = 300")
r("local function disc(name: string, size: number, z: number)","local function disc(name: string, size: number, z: number, tall: number?)")
r("UDim2.fromScale(size, size), 0, false","UDim2.fromScale(size, tall or size), 0, false")
r('disc("fx_hinode_halo", 460 * M, 1)','disc("fx_hinode_halo", 200 * M, 1)')
r('disc("fx_hinode", 120 * M, 2)','disc("fx_hinode", 52 * M, 2)')
r("	local dawn, want, boost","	local glow, glowI = disc(\"fx_asayake\", 760 * M, 0, 250 * M) -- 空いちめんの朝焼け\n	local dawn, want, boost")
i=s.index("		local z = Stage.h(0) - 95"); j=s.index("	end\n",i)
s=s[:i]+"""		local top = Stage.h(0)
		local z = top - 34 + 20 * d + 45 * boost
		sun.Position, halo.Position, glow.Position = Props.at(0, FAR, z), Props.at(0, FAR + 6, z), Props.at(0, FAR + 14, top - 14 + 10 * d + 12 * boost)
		sunI.ImageTransparency = 1 - math.clamp((d - 0.86) / 0.1, 0, 1) -- 陽そのものは、祓ってから
		haloI.ImageTransparency = 1 - math.clamp((d - 0.4) / 0.5, 0, 1) * (0.45 + 0.5 * boost)
		glowI.ImageTransparency = 1 - math.clamp((d - 0.15) / 0.7, 0, 1) * 0.9
		Q.sat = -0.22 + 0.3 * math.clamp((d - 0.5) / 0.5, 0, 1)
"""+s[j:]
r("boost = math.min(1, boost + dt / 7)","boost = math.min(1, boost + dt / 6)")
r("		Hud.quiet(true)\n","		Hud.quiet(true)\n		Hud.scene(true)\n		if air then air.Density = 0.1 end\n")
r("task.delay(2.4, function() Hud.title(\"初日の出\", \"厄は、祓われた\", 4) end)\n		task.wait(8.2)\n		Hud.quiet(false)","task.delay(4.6, function() Hud.title(\"初日の出\", \"厄は、祓われた\", 3) end) -- 先に、陽だけを見せる\n		task.wait(9)\n		Hud.quiet(false)\n		task.delay(1.4, Hud.scene, false)")
r("Props.at(0, 60, h + 6.5 + 4 * u)","Props.at(0, 60, h + 13 + 5 * u)")
open('client/Quest20.luau','w').write(s)
