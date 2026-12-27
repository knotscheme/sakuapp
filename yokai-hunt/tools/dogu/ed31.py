import os; exec(open(os.environ['S']+'/e70.py').read())
ed('tools/raid_flag.py',
("d.text((x, y+i*step), ch, font=F(size), fill=col, anchor='mm', stroke_width=w, stroke_fill=col) for i, ch in enumerate(s)]\nw, h = 1024, 580","d.text((x+(size*.62 if ch in '、。' else 0), y+i*step-(size*.62 if ch in '、。' else 0)), ch, font=F(size), fill=col, anchor='mm', stroke_width=w, stroke_fill=col) for i, ch in enumerate(s)]\nw, h = 1024, 580"),
("write(c, '大獅子、鐘なし山に降りる', 822, 58, 40, sm_, 42, 1); write(c, '師走二十七日より', 734, 70, 40, sm_, 48, 1); write(c, '睦月十一日まで', 662, 70, 40, sm_, 48, 1); write(c, '一人から八人', 596, 236, 34, sm_, 42, 1)",
 "write(c, '大獅子、鐘なし山に降りる', 818, 56, 42, sm_, 43, 1); write(c, '十二月二十七日から', 732, 74, 42, sm_, 48, 1); write(c, '一月十一日まで', 664, 74, 42, sm_, 48, 1); write(c, '一人から八人', 596, 280, 38, rd, 46, 1)"),
("for i, s_ in enumerate(('獅子の金歯', '唐草の布', '初日の欠片')):","for i, s_ in enumerate(('獅子の金歯　十', '唐草の布　十五', '初日の欠片　五')):      # 数は shared/Raid.luau の cost と同じに"))
ed('rbx/src/client/Hud.luau',("shade.Activated:Connect(function() shade.Visible = false end)","""-- 絵の貼り紙：画面いっぱいに大きく。押すたびに次の一枚へめくり、終わりで閉じる
local poster = make("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -px(18)), BackgroundTransparency = 1, Visible = false, ZIndex = 21 }, shade)
make("UIStroke", { Color = Color3.fromRGB(46, 26, 18), Thickness = px(4) }, poster)
local posterT = text({ size = 17, anchor = Vector2.new(0.5, 0.5), pos = UDim2.new(0.5, 0, 1, -px(20)), z = 22 }, shade)
local pages: { any } = {}
local function page()
	local q = table.remove(pages, 1)
	if not q then shade.Visible = false; return end
	local V = gui.AbsoluteSize
	local k = math.min((V.Y - px(64)) / q[3], V.X * 0.82 / q[2]) -- 絵の縦横のまま、画面に収まる一番大きい所まで
	poster.Image, poster.Size = "rbxassetid://" .. tostring((Assets.img :: any)[q[1]] or 0), UDim2.fromOffset(q[2] * k, q[3] * k)
	posterT:set((q[4] and q[4] .. "　　" or "") .. (#pages > 0 and (touch and "押すと次へ" or "Q で次へ") or touch and "押して閉じる" or "Q で閉じる"))
end
-- list: { 絵の名, 横, 縦, 下に添える言葉? } …
function Hud.poster(list: { any })
	pages = table.clone(list)
	paper.Visible, poster.Visible, posterT.f.Visible, shade.BackgroundTransparency, shade.Visible = false, true, true, 0.12, true
	page()
end
shade.Activated:Connect(function() if poster.Visible then page() else shade.Visible = false end end)"""),
("	shade.Visible = a ~= nil\n	if not a then return end\n","	if not a and shade.Visible and poster.Visible then page() return end\n	shade.Visible = a ~= nil\n	if not a then return end\n	paper.Visible, poster.Visible, posterT.f.Visible, shade.BackgroundTransparency = true, false, false, 0.3\n"))
s=open('rbx/src/client/Fest.luau').read(); i=s.index('			Hud.paper("正月の討伐'); j=s.index('\n',i)
s=s[:i]+'			Hud.poster({ { "raid_ema", 1024, 580, may() and "右の大鳥居から、討伐へ出られる" or "第一章を終えると、討伐へ出られる" }, { "raid_need", 1024, 860 } })'+s[j:]
o='"もらい方を見る", function() if Q.on then prize() end end'; assert o in s; s=s.replace(o,'"もらい方を見る", function() if Q.on then Hud.poster({ { "raid_need", 1024, 860 } }) end end')
i=s.index('		Hud.paper("褒美の品"'); j=s.index('\n',i); s=s[:i]+'		Hud.poster({ { "raid_set", 640, 1024 }, { "raid_sword", 1024, 440, "刀「初日」。装いと一緒にもらえる" }, { "raid_need", 1024, 860 } })'+s[j:]
open('rbx/src/client/Fest.luau','w').write(s)
s=open('rbx/src/client/Village.luau').read(); o='local mate = not best and Trade.near(r)'; assert o in s
o2='if d < l[5] and d / l[5] < bd and (not l[8] or l[8]()) then best, bd = l, d / l[5] end'; assert o2 in s
s=s.replace(o2,'local w = l[6] == "shiro" and 1.8 or 1 -- 犬は、ほかに見る物が無い時だけ\n			if d < l[5] and d / l[5] * w < bd * (w > 1 and 1 or 1) and (not l[8] or l[8]()) then best, bd = l, d / l[5] * w end')
s=s.replace(' * (w > 1 and 1 or 1)','')
open('rbx/src/client/Village.luau','w').write(s)
