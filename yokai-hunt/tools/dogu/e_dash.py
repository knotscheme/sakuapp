import os
exec(open(os.environ['S']+'/e70.py').read())
D='src/client/Dash.luau'; s=open(D).read()
s=s.replace('「跳」を短く押せば跳び、押し続ければ駆ける。Shift・L3 でも駆ける。','「避」を押し続ければ駆ける（短く押せば、避けるだけ）。Shift・L3 でも駆ける。').replace(', used = false }',' }')
i=s.index('-- 押した・離した'); j=s.index('-- 毎コマ')
s=s[:i]+'''-- 「避」を押した・離した
function Dash.press(d: boolean) Dash.down = d and os.clock() or nil end
function Dash.clear() Dash.down, Dash.sprint = nil, false end
'''+s[j:]
s=s.replace('	if want and hold then Dash.used = true end\n',''); assert 'used' not in s; open(D,'w').write(s)
ed('src/client/Main.client.luau',
('Hud.press.dodge = function(d)\n	if not d then return end\n','Hud.press.dodge = function(d) -- 触れた瞬間に避け、押し続ければ、そのまま駆け出す\n	Dash.press(d)\n	if not d then return end\n'),
('	-- つかめる物があれば、触れた瞬間に。それ以外は、短く離せば跳び、押し続ければ駆ける\n	local now_ = d and (W.ride or (W:near(r.Position, phase() == "path" and Mobs.list or nil)))\n	if now_ then Dash.clear() elseif not Dash.press(d) then return end\n','	if not d then return end\n'),
('	if KEYS[i.KeyCode] == "jump" then Hud.press.jump(false) end\n','	local k = KEYS[i.KeyCode]\n	if k == "jump" or k == "dodge" then Hud.press[k](false) end\n'),
('「跳」を長く押すと駆ける" or "WASD で歩く。Shift で駆ける"','「避」を長く押すと駆ける" or "WASD で歩く。Space を長く押すと駆ける"'),
)
ed('src/client/Village.luau',
('	Hud.press.jump = function(d)\n','	Hud.press.dodge = function(d) Dash.press(d) end -- 里では避けず、駆けるだけ\n	Hud.press.jump = function(d)\n'),
('if d and (W.ride or (W:near(r.Position))) then Dash.clear() elseif not Dash.press(d) then return end','if not d then return end'),
)
ed('src/client/Hud.luau',
('q.o.Visible = n == "jump" end','q.o.Visible = n == "jump" or n == "dodge"; if n == "dodge" then q.word:set("走") end end'),
('elseif name == "attack" then task.delay(0.16, function() if fingers[i] == f and not f.look and not f.sent then f.sent = true; Hud.press.attack(true) end end) end','elseif name == "attack" or name == "dodge" then task.delay(Hud.inTown and 0 or 0.16, function() if fingers[i] == f and not f.look and not f.sent then f.sent = true; Hud.press[name](true) end end) end'),
('not (f.sent and f.b.name == "attack") and (i.Position','not (f.sent and (f.b.name == "attack" or f.b.name == "dodge")) and (i.Position'),
('(f.look or f.b.name == "attack" and f.sent)','(f.look or (f.b.name == "attack" or f.b.name == "dodge") and f.sent)'),
('local b = Hud.pad and Hud.pad.jump','local b = Hud.pad and Hud.pad.jump'),
)
ed('src/shared/Config.luau',('-- 「跳」を押し続けて','-- 「避」を押し続けて'))
ed('tests/sim.luau',
('do -- 「跳」を押し続けると駆ける。離すと早歩き、跳ばない','do -- 「避」を押し続けると駆ける。離すと早歩き、跳ばない'),
('Hud.press.jump(true); local lift_ = air(0.6, away); local fast = h.WalkSpeed; Hud.press.jump(false)','Hud.press.dodge(true); local lift_ = air(0.6, away); local fast = h.WalkSpeed; Hud.press.dodge(false)'),
('ok("「跳」の長押しで駆ける"','ok("「避」の長押しで駆ける"'),
)
