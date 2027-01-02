--!strict
-- 灯ノ里の画面：歩く・見回す・話す・門から出る。戦いの処理（Main）とは分けておく
local Players, RS, UIS, Run, Lighting = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("UserInputService"), game:GetService("RunService"), game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local C, Rules, V, Stage = require(Shared.Config), require(Shared.Rules), require(Shared.Village), require(Shared.Stage)
local M = C.M
local Sato: any = (C :: any).tou and require(Shared:WaitForChild("TouSato")) or nil
if Sato then Sato.lay(V) end -- 百灯の塔
local Shiai = require(Shared.Shiai) :: any
Shiai.lay(V) -- 試合場を、里の地図に足す
local Omen = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Omen) :: any
Omen.lay(V) -- お面屋の屋台
local me = Players.LocalPlayer
local function at(x: number, y: number, z: number): Vector3 return Vector3.new(-x, z, y) * M end

return function(Hud: any, Fx: any, Puppet: any, Act: any, FxR: any, State: any)
	local cam = workspace.CurrentCamera
	local yaw, pitch = 0, math.rad(-6)
	local camPos = nil :: Vector3?
	local stick = Vector2.zero
	local Dash = require(script.Parent:WaitForChild("Dash")) :: any
	Hud.town()
	local Movie, Book = require(script.Parent:WaitForChild("Movie")), require(script.Parent:WaitForChild("Book"))
	Book.stage = function() return CFrame.new(at(0, -40, 0)) * CFrame.Angles(0, math.pi, 0) end
	local Tome, Replay = require(script.Parent:WaitForChild("Tome")) :: any, require(script.Parent:WaitForChild("Replay")) :: any
	Tome.tab(true, 10)
	local function joHe() if me:GetAttribute("Going") then return end; Hud.veil(0, 0.8); Act:FireServer("jo"); task.spawn(function() task.wait(3); while me:GetAttribute("Going") do task.wait(0.3) end; Hud.veil(1, 1) end) end
	Tome.jo = joHe
	Tome.film, Replay.ask = Replay.play, function(ch: number) Act:FireServer("film", ch) end
	local Gear = require(script.Parent:WaitForChild("Gear"))
	local Name = require(script.Parent:WaitForChild("Name"))
	Gear.town = true
	local Climb = require(script.Parent:WaitForChild("Climb")) :: any
	local Trial, Wardrobe = require(script.Parent:WaitForChild("Trial")) :: any, require(script.Parent:WaitForChild("Wardrobe")) :: any
	Trial.stage = function() return CFrame.new(at(4.5, -52, 0)) end -- 竹が、回り込む視点を横切らない空き地
	Gear.tab(true, 50)
	local Option, Talk = require(script.Parent:WaitForChild("Option")) :: any, require(script.Parent:WaitForChild("Talk")) :: any
	local After, Title = require(script.Parent:WaitForChild("After")) :: any, require(script.Parent:WaitForChild("Title")) :: any
	local teach: any, smith = nil, false
	local began = false -- スタート画面と始まりの映像を終えて、里を歩けるようになったか
	local Depart = require(script.Parent:WaitForChild("Depart")) :: any
	Depart.jo = joHe -- 狩りの門の「序章」
	local Meet, Trade = require(script.Parent:WaitForChild("Meet")) :: any, require(script.Parent:WaitForChild("Trade")) :: any
	Option.tab(true, 90)
	local Zoom = require(script.Parent:WaitForChild("Zoom"))
	local Way = require(script.Parent:WaitForChild("Way")) :: any
	local walls = {}
	for _, b in V.solid :: any do table.insert(walls, { b[1], b[2], b[6] / 2, b[3], 0, b[4], b[5], b[6], "" }) end
	local Home = require(script.Parent:WaitForChild("Home")) :: any -- 陽子編のホーム。開くまでは、何もしない
	local function ways() if Home.on then Way.use(Home.path, Home.solid, function() return 0 end) else Way.use(V, walls, function() return 0 end) end end
	ways()
	Hud.zoom = Zoom.add
	local function root(): (BasePart?, Humanoid?)
		local c = me.Character
		return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?, c and c:FindFirstChildOfClass("Humanoid")
	end

	---------------------------------------------------------------- 灯り・火花・煙・音
	for _, l in V.lights do
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows = Color3.fromRGB(255, 162, 84), l[4], l[5], false
		g.Parent = Fx.spot(at(l[1], l[2], l[3]))
	end
	for _, l in V.list :: any do if l[1] == "Toro" then Fx.hibukuro(at(l[2], l[3], l[4] + 1.33 * l[7]), l[7]) end end -- 石灯籠の中の火
	local fire = Fx.spot(at(V.forge[1], V.forge[2], 1.0))
	local fireL = Instance.new("PointLight")
	fireL.Color, fireL.Range, fireL.Brightness, fireL.Parent = Color3.fromRGB(255, 112, 44), 26, 2.4, fire
	local function puff(p: BasePart, rate: number, size: number, color: Color3, a: number, life: number, up: number)
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.EmissionDirection = "rbxasset://textures/particles/smoke_main.dds", rate, NumberRange.new(life * 0.7, life), NumberRange.new(up * 0.6, up), Enum.NormalId.Top
		e.Size, e.Transparency = NumberSequence.new(size * 0.5, size), NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, a), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightInfluence, e.SpreadAngle, e.RotSpeed, e.Rotation = ColorSequence.new(color), 0.6, Vector2.new(14, 14), NumberRange.new(-8, 8), NumberRange.new(0, 360)
		e.Parent = p
	end
	puff(Fx.spot(at(V.forge[1] - 0.4, V.forge[2], 4.3)), 3, 9, Color3.fromRGB(120, 122, 124), 0.72, 7, 3)
	for i = 0, 6 do puff(Fx.spot(at(i % 2 * 9 - 4.5, -20 + i * 8, 0.5)), 0.7, 17, Color3.fromRGB(168, 180, 180), 0.92, 13, 0.6) end -- 低く流れる霧
	for _, x in { -1.8, 0, 1.8 } do puff(Fx.spot(at(x, V.gate[2] - 5, 1.2)), 4, 12, Color3.fromRGB(88, 96, 100), 0.45, 6, 0.8) end -- 門の外は、濃い霧
	Fx.sound("forest", nil, 0.18, 1, true)
	-- 篝火・釜の湯気・遠い稽古の音
	local torch: { any } = {}
	local late: { [number]: number }, fires: { [number]: { any } } = {}, {} -- まだ置かれていない篝火は、火も灯さない
	local lamps: { any } = {} -- 提灯の部品。カメラのすぐ前に来た物だけ透かす
	for _, q in workspace:WaitForChild("Map"):GetDescendants() do if q.Name == "LampGlow" or q.Name == "LampPlank" then table.insert(lamps, q) end end
	for i, f in V.fires do
		for k, g in V.grow :: any do for _, q in g.list do if q[1] == "Kagari" and math.abs(q[2] - f[1]) + math.abs(q[3] - f[2]) < 0.1 then late[i] = k end end end
		local p = Fx.spot(at(f[1], f[2], f[3]))
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Rate, e.Lifetime, e.Speed, e.EmissionDirection = "rbxasset://textures/particles/fire_main.dds", 26, NumberRange.new(0.35, 0.75), NumberRange.new(2.2, 4.2), Enum.NormalId.Top
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(0.35, 1.3), NumberSequenceKeypoint.new(1, 0.2) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 1) })
		e.Color, e.LightEmission, e.LightInfluence, e.SpreadAngle, e.Rotation, e.RotSpeed = ColorSequence.new(Color3.fromRGB(255, 196, 120), Color3.fromRGB(236, 84, 28)), 0.8, 0, Vector2.new(12, 12), NumberRange.new(-25, 25), NumberRange.new(-40, 40)
		e.Parent = p
		local s = Instance.new("ParticleEmitter") -- 舞い上がる火の粉
		s.Texture, s.Rate, s.Lifetime, s.Speed, s.EmissionDirection = "rbxasset://textures/particles/sparkles_main.dds", 3, NumberRange.new(1.2, 2.6), NumberRange.new(3, 6), Enum.NormalId.Top
		s.Size, s.Transparency = NumberSequence.new(0.12, 0.03), NumberSequence.new(0.1, 1)
		s.Color, s.LightEmission, s.LightInfluence, s.SpreadAngle, s.Drag, s.Acceleration = ColorSequence.new(Color3.fromRGB(255, 176, 90)), 1, 0, Vector2.new(24, 24), 0.8, Vector3.new(0.5, 1, 0)
		s.Parent = p
		local g = Instance.new("PointLight")
		g.Color, g.Range, g.Brightness, g.Shadows, g.Parent = Color3.fromRGB(255, 134, 58), 18, 1, false, p
		local q = Fx.sound("fire", p, 0.5, 0.94 + i * 0.03, true)
		q.RollOffMode, q.RollOffMinDistance, q.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 6, 42
		torch[i], fires[i] = g, { e, s, g, q }
	end
	for i, f in V.steam do puff(Fx.spot(at(f[1], f[2], f[3])), 5, 2.6, Color3.fromRGB(226, 222, 214), 0.72, 2.2, 1.6); if i == #V.steam then local q = Fx.sound("pot", Fx.spot(at(f[1], f[2], f[3])), 0.5, 1, true); q.RollOffMinDistance, q.RollOffMaxDistance = 4, 30 end end
	do
		local q = Fx.sound("fue", Fx.spot(at(9.2, 14.8, 2)), 0.42, 1, true) -- 奥の家で、誰かが笛をさらっている
		q.RollOffMode, q.RollOffMinDistance, q.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 14, 150
	end
	local chime = 4

	---------------------------------------------------------------- 里の人
	local won = me:GetAttribute("Won") -- 帰ってきたばかりなら、終えた章の名
	local karaJo = won == "jo" -- 序章から着いた
	if karaJo then won = nil end
	local function cleared(): { string } return string.split(me:GetAttribute("Cleared") or "", ",") end
	local function far(): number return math.max(Stage.done(me:GetAttribute("Cleared")), won and Stage.of(won) <= #Stage.ids and Stage.of(won) or 0) end
	-- 章を終えるごとに、露店や灯りが増える。まだの物は、置かない
	local more: { any } = {}
	for k = 1, #V.grow do
		local f = (workspace:FindFirstChild("Map") :: Instance):FindFirstChild("Grow" .. k)
		if f then more[k] = { f = f, on = true, lights = {} } end
	end
	local function grow()
		for i, k in late do
			local on = far() >= k
			for n, o in fires[i] do if n < 4 then o.Enabled = on else o.Playing = on end end
		end
		for k, g in more do
			local on = far() >= k
			if on == g.on then continue end
			g.on = on
			pcall(function() g.f.Parent = on and workspace.Map or nil end)
			for _, p in g.lights do p:Destroy() end
			g.lights = {}
		end
		for k, g in more do
			if not g.on or #g.lights > 0 then continue end
			for _, l in V.grow[k].lights :: any do
				local p = Fx.spot(at(l[1], l[2], l[3]))
				local i = Instance.new("PointLight")
				i.Color, i.Range, i.Brightness, i.Shadows, i.Parent = Color3.fromRGB(255, 162, 84), l[4], l[5], false, p
				table.insert(g.lights, p)
			end
		end
	end
	grow()
	me:GetAttributeChangedSignal("Cleared"):Connect(grow)
	-- 里の人の話。いちばん先まで終えた章で変わる
	local LINES: { [number]: { [string]: { { string } } } } = {
		[0] = {
			menya = { { "店主「……いらっしゃい。顔の無い人とは、めずらしい」", "店主「札なら、たくさんある。気に入った顔を、選んで」" }, { "店主「ここの人は、顔を一つしか持たない。それで、足りるのかねえ」" } },
		tomori = { { "燈「起きていたのね、名無し」", "燈「霧竹の森へ入った木こりが四人、まだ帰らない」", "@tomori1", "@tomori2" }, { "燈「門は開けてあるわ。支度ができたら、行きなさい」", "@tomori3" } },
		rokurota = { { "六郎太「……刃を見せろ」", "六郎太「欠けてはいない。だが、鬼を斬るには軽い」", "六郎太「角か、鉄を持ってこい。そうしたら、打つ」" }, { "六郎太「火のそばは熱いぞ。……離れてろ」" } },
		ibuki = { { "伊吹「よう、名無し。起きたか」", "伊吹「おれは伊吹。弓で食ってる。……食えてない日もあるけどな」", "伊吹「門の外は霧がひどい。鈴の音がしたら、足を止めろよ」" }, { "伊吹「的に三本、当てたら飯がうまい。外したら、薄い」" } },
		tsuzuri = { { "綴「足もとに気をつけて。墨が、まだ乾いていないんです」", "綴「私は綴。寄合の話を、書き留める役です」", "綴「あなたの欄は、空けてあります。……名が、戻った時のために」" }, { "綴「書いた事だけが、残ります。だから、書かなかった事も、覚えておかないと」" } },
		chiyo = { { "千代「傷は？　……ないなら、いいの。見せて」", "千代「薬は、切らさないようにしてる。あなたの分も、もう包んであるわ」" }, { "千代「この頃ね。自分の家を、間違える人がいるの」", "千代「疲れているだけ、ならいいんだけれど」" } },
		kotaro = { { "小太郎「あっ、顔のない人だ！」", "小太郎「ねえ、なんで自分ちの前で、つっ立ってるの？」", "小太郎「……え？　そこ、あんたの家だよ」", "奥で、大人が小太郎を呼んだ。きつい声だった。" }, { "小太郎「さっきの、言っちゃだめなんだって」", "小太郎「なんで、だめなのかなあ」" } },
		gensai = { { "玄斎「客人。里には、里の守り方がある」", "玄斎「長く暮らすつもりなら、古い話を、掘り返さぬことだ」" }, { "玄斎「百年、火も戦も、この里を避けて通った」", "玄斎「……ただで、とは言うておらんよ」" } },
		zenimaru = { { "銭丸「へい、いらっしゃい！　……と言いてえが、霧で荷が来ねえ」", "銭丸「旦那の刀は、いい匂いがするねえ。竹と、鉄と、あと、少し寂しい匂いだ」" }, { "銭丸「あたしの尻が、どうかしましたかい」", "銭丸「毛？　気のせい、気のせい。上着の裏地ですよ」" } },
		sumi = { { "澄「門番の澄だ。日が落ちたら、灯を入れる」", "澄「三十一。……毎晩、それだけ灯す。そう、手が覚えている」" }, { "澄「戻る時は、灯を目印にしろ。消さずにおく」" } },
		shiro = { { "白い犬が、尾を振っている。", "初めて会うはずなのに、あなたの手の匂いを、よく知っているようだ。" }, { "シロは、この空き家の前から、離れようとしない。" } },
		hatsu = { { "ハツ「おや。また一つ、多く作っちまった」", "ハツ「昔からの癖でね。誰の分なのか、自分でも分からないのさ」", "ハツ「団子、持っておいき。森は冷えるよ」" }, { "ハツ「霧の中じゃ、名前を呼ばれても、返事をするんじゃないよ」" } },
		},
		{
			menya = { { "店主「森から戻ったね。札に、霧の匂いが残っている」", "店主「重ねて着ければ、元の札は傷まない」" }, { "店主「鬼の札は、鬼を見た人にだけ似合う」" } },
		tomori = { { "燈「……おかえり」", "燈「弥助。……そう。あの人は、そういう名だったのね」", "燈「忘れていたのは、私たちの方。あなたが、思い出させてくれた」" }, { "燈「霧は、まだ晴れない。けれど、門の灯は消さずにおくわ」" } },
		rokurota = { { "六郎太「いい音で戻ってきたな。……刃のことだ」", "六郎太「鬼の角は、しまっておけ。じきに、それで打ってやる」" }, { "六郎太「……飯は食ったか。多く炊いた。持っていけ」" } },
		ibuki = { { "伊吹「聞いたぜ。鬼を、斬ったんじゃなくて、帰したんだって？」", "伊吹「……いいな、それ。矢じゃ、できない仕事だ」" }, { "伊吹「森の霧、少し薄くなったろ。露店も一軒、戻ってきた」" } },
		tsuzuri = { { "綴「弥助、と書きました。……はい。確かに、人の名です」", "綴「驚いた顔をしないんですね。……いえ、独り言です」" }, { "綴「帳面の古い所に、墨で塗った跡があるんです。誰の手かは、分かりません」" } },
		chiyo = { { "千代「弥助さんの名を聞いて、三人、泣いたの。理由は、言えないって」", "千代「涙に効く薬は、ないのよ。……止めない方が、いい時もある」" }, { "千代「ハツさん、よく眠れるようになったって。あなたの、おかげね」" } },
		kotaro = { { "小太郎「鬼って、こわかった？　泣いてた？」", "小太郎「泣いてたなら、こわくないや」" }, { "小太郎「シロってさ、前は、あんたの後ろばっかり歩いてたよ」", "小太郎「……前って、いつだっけ」" } },
		gensai = { { "玄斎「名を、呼び戻したそうだな」", "玄斎「一つ戻れば、また一つ、ほころびる。……覚えておきなさい」" }, { "玄斎「弥助。……いや。知らぬ名だ」", "玄斎の手が、胸の木札を、強く握った。" } },
		zenimaru = { { "銭丸「鬼の角！　……いや、買い取りませんよ。そいつは、売り物じゃねえ」", "銭丸「持ってる人が、持ってなきゃ、いけねえ物ってのが、あるんでさ」" }, { "銭丸「霧が薄くなりゃ、荷も来る。旦那は、里の福の神だ」" } },
		sumi = { { "澄「おかえり。灯は、見えたか」", "澄「木こりの家にも、一つ灯した。……一つ、足りない気がしていたんだ」" }, { "澄「数えると、三十一ある。家は、三十なのに」", "澄「一つ減らそうとすると、手が、止まるんだ」" } },
		shiro = { { "シロが、駆けてきそうな顔で、こちらを見ている。", "頭をなでると、鈴が、小さく鳴った。" }, { "シロは、空き家の戸口に鼻を寄せて、すんと鳴いた。" } },
		hatsu = { { "ハツ「今日はね、団子の数が、合ったんだよ」", "ハツ「余らなかった。……腹いっぱい食べたら、なんだか、泣けてきてねえ」", "ハツ「変だろう。悲しくなんか、ないのにさ」" }, { "ハツ「また、おいで。あんたの分も、ちゃんと数えて作るから」" } },
		},
		{ -- 二章の後：寄合で、初めて反対する者が出た
			menya = { { "店主「鐘の音で、筆が止まってね。線が一本、よけいに入った」" }, { "店主「へのへのもへじは、子どもに一番人気。……大人にも、よく出る」" } },
			tomori = {
				{ "燈「……おかえり。鐘が、聞こえたわ。里の、端まで」", "燈「昨日の寄合でね。私の案に、反対した人がいたの」", "燈「初めてよ。……おかしいわね。反対されて、ほっとするなんて」" },
				{ "燈「十三人いたのね。……十二人だと、教わったのに」", "燈「誰に、だったかしら」" },
			},
			rokurota = {
				{ "六郎太「鐘を鳴らしたのは、お前か」", "六郎太「いい音だ。割れてるのに、まっすぐ届く」" },
				{ "六郎太「天狗の羽は、しなる。使いようはある」", "六郎太「……沼の方へ行くのか。あそこは、水が冷たい」" },
			},
			ibuki = {
				{ "伊吹「山の鐘が鳴って、うちの矢羽が、全部ふるえたよ」", "伊吹「着物屋に、客が来てたぞ。里に、人が戻るもんだな」" },
				{ "伊吹「次は沼か。……泳げるか、お前」", "伊吹「おれは泳げない。だから、誘うなよ」" },
			},
			tsuzuri = {
				{ "綴「反対、一。……寄合の帳面に、初めて書いた字です」", "綴「手が、少し震えました。見ますか。ほら、線が」" },
				{ "綴「十三人目の名は、どの帳面にも、ありませんでした」", "綴「無いのではなく、消したんでしょう。……誰かが」" },
			},
			chiyo = { { "千代「寄合で、手を挙げられなかった。……見ていたのに、下を向いたの」", "千代「次は、挙げるわ。薬師は、嘘をつくのが下手だから」" }, { "千代「十二人と、十三人。……数を間違える病なんて、聞いたことがない」" } },
			kotaro = { { "小太郎「天狗、飛んだ？　うちわ、持ってた？」", "小太郎「おれも、鐘、聞こえたよ。布団の中で、はんぶん起きた」" }, { "小太郎「大人がね、反対って言うの、初めて見た」", "小太郎「言っても、よかったんだ」" } },
			gensai = { { "玄斎「反対が一つ出た。……里が割れる音だ」", "玄斎「わしは、皆を生かしたい。それだけだ。お前さんも、そうだろう」" }, { "玄斎「十三枚目の座布団か。……片付けておけば、よかったのだ」" } },
			zenimaru = { { "銭丸「山の上まで、団扇を売りに行ったら、先客がいましてね」", "銭丸「あんな立派な団扇の持ち主に、商売ができるかってんだ」" }, { "銭丸「狸の話？　……よしましょう。今夜は、鼻がむずむずする」" } },
			sumi = { { "澄「門を早く閉めろ、と言われた。閉めるさ。……お前が、戻ってからな」" }, { "澄「昨夜、門の外に、灯りが見えた。動かずに、こちらを見ていた」", "澄「追うなよ。あれは、お前を待っている灯りじゃない」" } },
			shiro = { { "シロが、足もとに体を寄せてきた。山の、冷たい匂いを嗅いでいる。" }, { "シロは、門の外の霧へ向かって、低く、一度だけうなった。" } },
			hatsu = {
				{ "ハツ「寄合でね、あたし、手を挙げたんだよ。反対、って」", "ハツ「膝が笑っちまったよ。……でも、言えるもんだねえ」", "ハツ「燈さまも、怒らなかった。怒らなかったんだよ」" },
				{ "ハツ「弥助って子、知ってるかい。夢で、呼ばれた気がしてさ」", "ハツ「……変だねえ。あたしの、父ちゃんの名なんだよ」" },
			},
		},
		{ -- 三章の後：六郎太の竈に、膳が二つ
			menya = { { "店主「糸の谷の話は、聞いたよ。飾りのひもは、もう一度見ておこう」" }, { "店主「顔は、ひもで結ぶ物。ほどける時は、すぐほどける」" } },
			tomori = {
				{ "燈「……おかえり。水の、匂いがする」", "燈「子どもの声を、聞いたの？　……そう」", "燈は、目をそらした。" },
				{ "燈「帳面に、何か書いてあった？」", "燈「……いえ。いいの。見せなくて、いい」" },
			},
			rokurota = {
				{ "六郎太「飯なら、ある。……二人分、炊いた」", "六郎太「片方は、下げなくていい。そのまま、置いといてくれ」" },
				{ "六郎太「鈴を、一つ拾ってな。……捨てられん」" },
			},
			ibuki = {
				{ "伊吹「……六郎太の親父さん、今朝、笑ったんだ。口の端だけ」", "伊吹「見たの、おれだけだぜ。たぶん」" },
				{ "伊吹「のぼりが増えただろ。祭りでもないのに、みんな、灯りを出したがる」", "伊吹「待ってる誰かに、見えるように、ってさ」" },
			},
			tsuzuri = {
				{ "綴「沈んだ村の名を、帳面に戻しました。綴りは、これで合っていますか」", "綴「あなたが読めるなら、合っています」" },
				{ "綴「妖怪が、どこから来るのか。……聞かないんですね、あなたは」", "綴「聞かれたら、答えるつもりでした。……次は、聞いてください」" },
			},
			chiyo = { { "千代「六郎太さんの、火傷の跡。……昔は、もう一人、手当てをしていた気がするの」", "千代「小さな手の、火傷。……おかしいわね。どの帳面にも、ないのに」" }, { "千代「忘れるのは、病じゃない。……誰かが、忘れさせている」", "千代「まだ、誰にも言わないで」" } },
			kotaro = { { "小太郎「六郎太のじいちゃんに、飯、もらった！　二つ目の茶わんのやつ」", "小太郎「食べていいのかなって聞いたら、食え、って。ちょっと、笑った」" }, { "小太郎「おれのことも、みんな、忘れる？」", "小太郎「シロは、忘れないよね。……よし」" } },
			gensai = { { "玄斎「石が砕けて、名が戻り、里は、揺れておる」", "玄斎「……もう一度、と言う者もいる。わしは、止めぬ。止められぬよ」" }, { "玄斎「お前さんの家の戸は、よく閉まるか。……いや。借り物の家であったな」" } },
			zenimaru = { { "銭丸「西の谷へ、糸を仕入れに行くんですがね。帰ってきた商人が、いねえんで」", "銭丸「旦那、もし行くなら、上を見なせえ。糸は、上から来る」" }, { "銭丸「忘れっぽい客は、いい客だ。……なんて、昔は言ってたんですがね」", "銭丸「この里のは、ちいと、忘れすぎだ」" } },
			sumi = { { "澄「三十一個目は、どの家の灯だと思う」", "澄「夢で、礼を言われた。灯りが見えた、と。……お前に、声が似ていた」" }, { "澄「谷の方の霧が、白い。糸のようだ。……足もとに気をつけろ」" } },
			shiro = { { "シロは、あなたの袖をくわえて、空き家の戸の方へ、一歩だけ引いた。", "それから、あきらめたように、また座った。" }, { "シロの首の鈴。……裏に、小さな字が彫ってある。", "すり減っていて、読めない。" } },
			hatsu = {
				{ "ハツ「六郎太さんがね、団子を買いに来たんだよ。初めてさ」", "ハツ「二本くれ、って。……二本だよ」" },
				{ "ハツ「夜になると、子守唄が聞こえるんだ。四つ目まで、ちゃんとね」" },
			},
		},
		{ -- 四章の後：糸乃が、里の繕い物を引き受ける
			menya = { { "店主「糸乃さんの針は、いいね。ずきんの裏を、見てもらった」" }, { "店主「一つ目の札が、昨日と違う方を見ている。……気のせいだね」" } },
			tomori = { { "燈「……おかえり。白い糸が、肩に付いているわ」", "燈「反物の端に、里の紋が？　……三十一」", "燈は、しばらく、返事をしなかった。" }, { "燈「糸乃が、残ると言ってくれたの。……人が増えるのは、いいことね」", "燈「そう。いいこと、なのよ」" } },
			rokurota = { { "六郎太「鋏を研げ、と、娘っ子が来た。糸乃、といったか」", "六郎太「……小さい手だ。研ぎ代は、取らなかった」" }, { "六郎太「蜘蛛の牙は、よく締まる。鍔に使える」" } },
			ibuki = { { "伊吹「弦を、絹で撚ってもらった。鳴りが違うんだ。聞くか？」", "伊吹「……悪い。夜に鳴らすなって、千代に叱られたばかりだった」" }, { "伊吹「次は、花街だって？　おれも行く。……冗談だよ」" } },
			tsuzuri = { { "綴「差し出した人にも、名がある。……書く手が、止まりました」", "綴「でも、書きます。よい人だった、とも、悪い人だった、とも、書かずに」" }, { "綴「二枚重ねの名。……わたしの帳面にも、一枚、厚い所があるんです」", "綴「灯りには、まだ、透かしていません」" } },
			chiyo = { { "千代「糸乃さんの指、針だこが、三つ。働き者の手ね」", "千代「眠れていないみたい。……知ってしまった夜は、誰でも、そうよ」" }, { "千代「あなたの白い着物。前に、わたし、血を洗った気がする」", "千代「……変ね。あなた、怪我なんて、していないのに」" } },
			kotaro = { { "小太郎「糸乃ねえちゃんに、膝の穴、ふさいでもらった！」", "小太郎「鶴のかたち。……ちょっと、強くなった気がする」" }, { "小太郎「着物屋の提灯、一個ふえた？　……ちがうか。前から、三十一だ」" } },
			gensai = { { "玄斎「よその者を、また入れたか。……いや。働く手は、足りておらぬ」", "玄斎「名を欲しがらぬ者なら、よい」" }, { "玄斎「谷の家は、よい絹を納めた。……一人減ってからは、柄が、寂しゅうなった」", "玄斎「なぜ知っておる、だと。……年寄りは、何でも知っておるよ」" } },
			zenimaru = { { "銭丸「絹だ！　本物の絹だよ旦那！　十年ぶりの手ざわりだ」", "銭丸「いや、売りませんとも。糸乃さんに、にらまれてるんでね」" }, { "銭丸「花街の方角から、三味線が聞こえるって話でさ」", "銭丸「灯りが、消えねえんだと。……朝になっても」" } },
			sumi = { { "澄「よその反物に、うちの提灯が、三十一。……わたしの数えは、合っていたんだな」", "澄「なら、家が一軒、足りないんだ」" }, { "澄「今夜は、三十一個目を、いつもより長く見ていた」", "澄「……懐かしい、と思った。おかしいだろう」" } },
			shiro = { { "シロの首に、鶴の柄の、小さな布が巻いてある。", "糸乃が、巻いてくれたらしい。" }, { "シロは、あなたの袖の繕い跡を、一度だけ、なめた。" } },
			hatsu = { { "ハツ「糸乃ちゃんが来てから、店の暖簾が、新品みたいだよ」", "ハツ「お代は団子で、って言うのさ。……よく食べるんだ、あの子」" }, { "ハツ「姉さんの話を、していったよ。会ったことも、ないのにね」" } },
			itono = { { "糸乃「袖、見せてください。……ああ、また、裂いてる」", "糸乃「急がないでいいです。繕うのは、待つのと、似てますから」" }, { "糸乃「麻の葉、鱗、鶴。……四つ目の柄は、まだ、決めていません」" }, { "糸乃「この里、三十軒ですよね。提灯の注文が、三十一枚あって」", "糸乃「……どなたの、でしょう」" } },
		},
		{ -- 五章の後：花街の灯りの話が、里へ届く
			menya = { { "店主「花街の人は、面を外すのが上手だった」", "店主「私は、着けるほうしか知らない」" }, { "店主「梅の札は、夜に見ると、一輪多い」" } },
			tomori = { { "燈「……おかえり。白い肩ね。雪、降っていたの？」", "燈「番頭さんが、覚えていた？　前にも、来た、と」", "燈は、提灯の火を、手で囲った。", "燈「人違いよ。きっと、そう」" }, { "燈「知らないでいる方がいい事も、あるわ」", "燈「……そう思って黙るのは、優しさなのかしらね」" } },
			rokurota = { { "六郎太「牛車の輻か。いい木だ。燃えても、芯が残ってる」", "六郎太「待たせた相手の所へ、走り続けたんだな」" }, { "六郎太「氷の刃は、火の前で打てん。……外で打つ。寒いぞ」" } },
			ibuki = { { "伊吹「花街はどうだった。飯は、うまかったか？」", "伊吹「……おまえ、昔から、土産を忘れるよな」", "伊吹「ん？　昔って、何だ。会ったの、この間だよな」" }, { "伊吹「門の外に、足跡が二人分あった。並んで、歩いてた」", "伊吹「おまえのと、よく似た足跡だ。……片方はな」" } },
			tsuzuri = { { "綴「告げましたか。それとも、黙っていましたか」", "綴「どちらでも、書けます。……書かないでくれ、とは、言わないんですね」" }, { "綴「連れ、ですか。……いいえ。帳面には、一人で来た、と」", "綴「そう、書いてあります。わたしの字で」" } },
			chiyo = { { "千代「手が、冷たい。お湯を飲んで。二つ、淹れたから」", "千代「……どうして、二つ淹れたのかしら。わたし、飲まないのに」" }, { "千代「待つ人の脈は、速いの。待ち終えた人の脈は、とても静か」" } },
			kotaro = { { "小太郎「夜にさ、だれもいない里の夢を見た。灯りが、ひとつだけ」", "小太郎「だれかが、それを持ってた。……右手、だったかな」" }, { "小太郎「椿って、首から落ちるんだって。じいちゃんが言ってた」", "小太郎「でも、雪の上だと、きれいだよな」" } },
			gensai = { { "玄斎「花街の大門は、二度くぐる者を、よく覚えておる」", "玄斎「……お前が若い頃に、とは、言わん。わしが、若い頃の話じゃ」" }, { "玄斎「寄合で決めた。この里の下の事は、口にせんと」", "玄斎「……下など、無い。忘れなさい」" } },
			zenimaru = { { "銭丸「志乃の三味線、聞いたことがありますぜ。いい音だった」", "銭丸「本人にゃ、言えなかった。みんな、知ってたんですがね」" }, { "銭丸「番頭が、お連れ様と、って？　……旦那、そいつは、高くつく話だ」" } },
			sumi = { { "澄「灯りを数えていたら、手が、一つ余った」", "澄「暗い所で、灯りを差し出す手だ。……怖くは、なかった」" }, { "澄「帰る道で、里の灯が消えていたら、入るな」", "澄「それは、里では、ない」" } },
			shiro = { { "シロは、あなたの後ろの、誰もいない所を見て、尾を振った。", "それから、あなたを見て、尾を下ろした。" }, { "シロの足の裏が、墨で、黒い。", "……どこを、歩いてきたのだろう。" } },
			hatsu = { { "ハツ「おや、団子を二本かい。……連れが、いるのかい？」", "ハツ「なんでだろうね。あんたを見ると、二本、焼いちまうんだよ」" }, { "ハツ「この頃、朝になると、椀が一つ多く洗ってあるんだ」", "ハツ「誰が、食べたんだろうねえ」" } },
			itono = { { "糸乃「雪の匂いがします。……冷たい所へ、行ってきたんですね」", "糸乃「待っていた人は、待つのを、やめられましたか」" }, { "糸乃「知らないままの方が、よかったと思う夜も、あります」", "糸乃「でも、聞いてよかった。姉のことは、ほんとうに」" } },
		},
		{ -- 六章の後：手の墨が、落ちない。里の下の話には、誰も、触れない
			menya = { { "店主「墨の付いた手で、札に触らないで。……もう、落ちないのだろう？」" }, { "店主「裏の里の人も、昔、ここで面を買った。名は、聞かなかった」" } },
			tomori = { { "燈「……おかえり。よく、眠れなかったのね」", "燈「その墨。……洗っても、落ちないでしょう」", "燈は、なぜ知っているのかを、言わなかった。" }, { "燈「里の下に、何かあったの？」", "燈「……いいえ。聞いただけ。忘れて」" } },
			rokurota = { { "六郎太「炉の火を落とした覚えが、無い。だが、朝には冷えていた」", "六郎太「……誰か、来たか」" }, { "六郎太「その骨は、打たん。……いや。打って、残すべきか」", "六郎太「名が無いなら、刀の名に、してやれ」" } },
			ibuki = { { "伊吹「昨夜、おまえ、どこにいた。門は、一度も開いてないぞ」", "伊吹「……夢？　夢で、手は汚れないだろ」" }, { "伊吹「その鈴、いい音だな。どこで買った」", "伊吹「前にも、聞いた気がする。……誰かの、腰で」" } },
			tsuzuri = { { "綴「軽蔑しますか。それでも、図鑑には、妖怪、と書きます」", "綴「人、と書いた頁は、破いてあります。……全部、取ってありますけど」" }, { "綴「名の無い人たちの頁を、一枚、空けました」", "綴「何も書きません。空けておく、というのが、記録です」" }, { "綴「わたしの帳面の、半分は、誰の字なのか」", "綴「……その話は、まだ、できません」" } },
			chiyo = { { "千代「墨は、皮の下まで入っている。……変ね。痛くないの？」", "千代「薬では、落ちないわ。たぶん、落とすものじゃ、ないのよ」" }, { "千代「床の下から、音がする、と言う人が増えたの」", "千代「みんな、眠り薬を欲しがるだけ。……誰も、床を、はがさない」" } },
			kotaro = { { "小太郎「畳の下って、なにがあるの？」", "小太郎「じいちゃんに聞いたら、こわい顔で、なにも無い、って」" }, { "小太郎「おれ、名前、ちゃんと書けるようになったんだ」", "小太郎「あちこちに書いとく。忘れられても、読めるように」" } },
			gensai = { { "玄斎「……見たのか」", "玄斎は、それきり、何も言わなかった。" }, { "玄斎「数を書かぬのは、慈悲じゃ。名を問わぬのも、慈悲じゃ」", "玄斎「……そう、教わった」" } },
			zenimaru = { { "銭丸「旦那、手を洗いなせえ。縁起が悪いや」", "銭丸「……その墨、うちで売った物じゃ、ありませんぜ。古すぎる」" }, { "銭丸「北の浜に、忘れない村があるって噂でさ」", "銭丸「誰も、よそへ話したがらねえ。覚えてるってのも、難儀なもんで」" } },
			sumi = { { "澄「灯りが、一度、みな消えた。……誰も、気づいていない」", "澄「一つだけ、消えなかった。三十一個目だ」" }, { "澄「隣を照らす灯りは、自分の足もとを、照らさない」", "澄「持っている者が、いちばん、暗い所にいる」" } },
			shiro = { { "シロが、あなたの懐に、鼻を寄せた。", "鈴が鳴る。シロの首の鈴と、同じ音だった。" }, { "シロは、畳の部屋には、入ろうとしない。", "縁の下を、じっと、見ている。" } },
			hatsu = { { "ハツ「六本目の団子が、毎朝、無くなるんだよ」", "ハツ「気味が悪い？　いいや。……食べてくれるなら、焼くさ」" }, { "ハツ「あんたの手、まだ黒いねえ」", "ハツ「いいよ、そのままで。団子の味は、変わらないから」" } },
			itono = { { "糸乃「袖の裏まで、墨が。……これは、繕えません」", "糸乃「でも、柄にすることは、できます。四つ目の、柄に」" }, { "糸乃「名前の残っていない人の分は、どうやって織ればいいんでしょう」", "糸乃「……無地、ですね。きっと。いちばん、いい糸で」" } },
		},
		{ -- 七章の後：忘れ浜の話。帳面の最後の一行は、切り取られていた
			menya = { { "店主「浜の村は、一人も忘れないそうだね。面の売れない土地だ」" }, { "店主「だるまは、転んでも起きる。中の人は、別の話」" } },
			tomori = { { "燈「……おかえり。潮の、匂いがするわ」", "燈「みんな覚えていて、それでも、目を合わせないのね」" }, { "燈「帳面の、最後の一行が、無かったそうね」", "燈「……今年の日付なら。まだ、間に合うかもしれない」" } },
			rokurota = { { "六郎太「潮を浴びたな。……刃を、よこせ」", "六郎太「潮は、鉄を食う。放っておくと、芯まで行く」" }, { "六郎太「覚えている村、か」", "六郎太「覚えていても、飯は冷める。……それでも、忘れるよりは、いい」" } },
			ibuki = { { "伊吹「海、見たのか。いいなあ。おれ、まだ見たことがないんだ」", "伊吹「で、どっちが怖かった。海と、村の人と」" }, { "伊吹「沖の灯りが、返事をしたんだってな」", "伊吹「おれも門から、灯りを振ってみた。……返事は、まだ無い」" } },
			tsuzuri = { { "綴「忘れなかった村の帳面は、よく出来ていました」", "綴「一行、切られていた所を、除けば」" }, { "綴「紙の切り口が、新しい。刃物は、よく研いであります」", "綴「……誰が切ったか、ですか。まだ、書けません」" } },
			chiyo = { { "千代「眠れない人に、薬は出せるの」", "千代「でも、覚えていて眠れない人には、何を出せばいいのかしら」" }, { "千代「灘吉さんは、返事を待っていたのね」", "千代「待つのは、体に毒よ。……人のことは、言えないけれど」" } },
			kotaro = { { "小太郎「海坊主、でっかかった？　屋根より？」", "小太郎「いいなあ。おれも、灯台の灯り、回してみたい」" }, { "小太郎「短く、長く、短く。……な、合ってる？」", "小太郎「返事は、長く、短く、長く、だろ。おれ、覚えたぞ」" } },
			gensai = { { "玄斎「忘れなんだ村は、どうであった」", "玄斎「……そうか。覚えていても、同じか」" }, { "玄斎「くじを引いた者の名も、残してあったと聞く」", "玄斎「わしらの里には、それが無い。……無い、という事に、なっておる」" } },
			zenimaru = { { "銭丸「干物を仕入れてきやしたぜ。……誰も、まけろと言わねえ村でしたがね」", "銭丸「目を見ねえ商いは、どうも、落ち着かねえ」" }, { "銭丸「帰り道で、紙の切れ端を拾いやしてね」", "銭丸「裏に、湯治宿の判。……旦那、湯は、お好きで？」" } },
			sumi = { { "澄「灯台は、灯りが一つで、いいな。数え間違えない」", "澄「うちは、今夜も三十一だ」" }, { "澄「合図を送り続けた者が、いたのか」", "澄「門番と、同じだ。来ると思って、点けておく」" } },
			hatsu = { { "ハツ「おや、潮の匂い。今日の団子は、多めに焼こうかね」", "ハツ「しょっぱい思いは、もう、してきたんだろ」" }, { "ハツ「覚えてるのに、目を合わせないなんて、つらいねえ」", "ハツ「あたしは、忘れっぽくて、いいのか、悪いのか」" } },
			itono = { { "糸乃「袖が、潮で、こわばっています。洗って、縫い直しますね」", "糸乃「波の柄は、足しません。……もう、十分でしょう」" }, { "糸乃「覚えているだけでは、だめなんですね」", "糸乃「でも、覚えていてくれたから、灘吉さんは、帰れたんです」" } },
			shiro = { { "シロが、手の匂いをかいで、くしゃみをした。", "潮の匂いは、好きではないらしい。" }, { "シロは、北の方を向いて、座っている。", "呼ぶと、少し遅れて、振り返った。" } },
		},
		{ -- 八章の後：おようが里に来る
			menya = { { "店主「おようさんには、髪飾りがいい。笠も、よく似合う」", "店主「あの子は、鏡を見る前に、必ず一度、目を閉じるね」" }, { "店主「ねこの札が、きげんを直した。……いや、見間違いだ」" } },
			tomori = { { "燈「……おかえり。湯の匂いと、もう一人、知らない匂い」", "燈「おようさん、というのね。帰る所が、見つかるといいわ」" }, { "燈「あの子、髪の紐を、大事そうに触るの」", "燈「……いえ。どこかで、見た結び方だと、思っただけ」" } },
			rokurota = { { "六郎太「娘が、炉の前で、ずっと火を見ていた」", "六郎太「寒いのか、と聞いた。……帰り方を忘れた、と言った」" }, { "六郎太「橋を架けた男の話を、聞いた。源次、といったか」", "六郎太「いい仕事は、残る。名も、残してやれ」" } },
			ibuki = { { "伊吹「おようって子、足が速いな！　門まで、おれが負けた」", "伊吹「あの短い草履みたいなの、どこで売ってるんだ」" }, { "伊吹「門がさ、おまえが帰ると、閉まりかけてるんだ」", "伊吹「おれは、触ってないぞ。……誰に言っても、笑われるけど」" } },
			tsuzuri = { { "綴「わたしの偽物が、いたそうですね。……どちらが、皮肉でしたか」", "綴「見分けてくださって、どうも。次も、お願いします」" }, { "綴「昭和、という年号は、どの帳面にもありません」", "綴「無いものは、書けない。……でも、あの子は、ここにいます」" } },
			chiyo = { { "千代「おようさん、どこも悪くないわ。熱も、傷も無い」", "千代「ただ、名を呼ぶと、少し遅れて、返事をするの」" }, { "千代「湯治宿の三人は、もう、休めたのね」", "千代「……よかった。本当の薬は、そういう物かもしれないわ」" } },
			kotaro = { { "小太郎「およう姉ちゃん、学校ってとこに、通ってたんだって」", "小太郎「みんなで字を書くんだってさ。おれも行きたい！」" }, { "小太郎「かくれんぼ、おたまって子も、好きだったの？」", "小太郎「じゃあ、次は、おれが見つけてやる。絶対」" } },
			gensai = { { "玄斎「よその者が、また一人、増えたか」", "玄斎「……追い出せとは、言うておらん。名は、聞いたのか」" }, { "玄斎「門は、里を守るために、閉めるものじゃ」", "玄斎「……誰から守っておるのか、近ごろ、分からんようになった」" } },
			zenimaru = { { "銭丸「湯治宿の狸の旦那とは、いい商いができやしたぜ」", "銭丸「……お代が木の葉だったのに気づいたのは、里へ着いてからでね」" }, { "銭丸「おようさんの銭、見せてもらいやしたがね」", "銭丸「知らねえ字と、知らねえ花。……偽物にしちゃ、出来が良すぎる」" } },
			sumi = { { "澄「門を閉めた覚えは、無い。だが、朝には、閉まりかけている」", "澄「内から、押した跡がある」" }, { "澄「おようが、灯りを数えてくれた。三十一、だそうだ」", "澄「……わたしだけじゃ、なかった」" } },
			hatsu = { { "ハツ「おようちゃんに、団子をあげたらね、泣いちまって」", "ハツ「懐かしい味だって。……うちの団子、そんなに遠くまで行ったのかね」" }, { "ハツ「一人増えたのに、団子の数は、ぴったりなんだよ」", "ハツ「はじめから、あの子の分も、焼いてたみたいにね」" } },
			itono = { { "糸乃「おようさんの服の縫い目、とても小さくて、そろっています」", "糸乃「人の手じゃないみたい。……でも、裾の直しだけは、手縫いでした」" }, { "糸乃「裾を直したのは、きっと、お母さんですね」", "糸乃「同じ糸は、ありません。だから、ほどかずに、置いておきます」" } },
			shiro = { { "シロが、おようの足もとで、丸くなって寝ている。", "初めて会うはずなのに、もう、慣れている。" }, { "シロは、閉まりかけた門の前で、低くうなった。", "向こうには、誰もいない。" } },
		},
	}
	-- およう編二章の後：墨で消えた名の板が、里に届く
	local Y2: { [string]: { { string } } } = {
		menya = { { "店主「十三枚目の札かい。……うちの棚も、一つだけ、いつも空くんだよ」" }, { "店主「おようさん、今日は、鏡を見ても目を閉じなかったね」" } },
		rokurota = { { "六郎太「この板の木目は、知っている。……古い社の、柱だ」", "六郎太「どこの社か、だと。……里の者に、聞いてみろ」" }, { "六郎太「墨で、名を消すのは、木に悪い。中まで、しみる」" } },
		tsuzuri = { { "綴「十二人と書いて、十三人分の跡がある。よくある事です」", "綴「よくあっては、いけない事ですが」" }, { "綴「「陽」の字。お上手ですね。……どこかで、見たような」" } },
		gensai = { { "玄斎「……その板を、どこで拾うた」", "玄斎「いや、よい。しまっておけ。人に見せるな」" }, { "玄斎「十二人で、決めた。……わしは、そう聞いておる」" } },
		sumi = { { "澄「十二と言われて、十三を数えたか」", "澄「なら、おまえは、数え間違えていない」" }, { "澄「足りない、と言い続けるのも、番の仕事だ」" } },
		kotaro = { { "小太郎「夜だけ、段が増えるの？　おれも数えたい！」", "小太郎「……いや、やっぱり、昼に数える」" }, { "小太郎「片方だけの履き物、見つけたら、揃えておくよ」" } },
		itono = { { "糸乃「片方だけの履き物は、捨てられないんです。もう片方が、帰るかもしれないから」" }, { "糸乃「おようさん、名札の糸が、ほつれていました。留め直しましたよ」" } },
	}
	-- およう編三章の後：百年前に書かれた子守唄が、里に届く
	local Y3: { [string]: { { string } } } = {
		rokurota = { { "六郎太「……その唄を、どこで聞いた」", "六郎太「沼のほとりで、昔、歌っていた子がいる。おれが、書き取った」", "六郎太「名を呼ぶ所だけは、聞き取れなかった」" }, { "六郎太「紙は、霧の向こうへ流れても、残るのだな」" } },
		tsuzuri = { { "綴「この書き付け、字は六郎太さんの物です。紙だけが、百年、古い」", "綴「抜けた所は、書き忘れではありません。だれかが、空けておいたのです」" }, { "綴「音の無い所を、そのままに写しておきました」" } },
		itono = { { "糸乃「二股の刀、いい音がしますね。……機の糸も、張りが揃うと、鳴るんですよ」" }, { "糸乃「急いで織ると、糸は切れます。同じ拍で、ゆっくりと」" } },
		sumi = { { "澄「唄で、鬼が足を止めたか」", "澄「覚えておけ。鎮めるとは、斬る事だけではない」" }, { "澄「名の抜けた唄は、名が戻るまで、終わらぬ」" } },
		kotaro = { { "小太郎「およう姉ちゃん、その唄、もう一回！」", "小太郎「……なんでだろ。知らないのに、続きが分かる」" }, { "小太郎「ふん、ふふん。……あれ、ここだけ、音が無いんだ」" } },
		gensai = { { "玄斎「電話、とな。遠くの声が聞こえる箱か」", "玄斎「……向こうの声に、名だけは、教えるでないぞ」" }, { "玄斎「あの唄を聞くと、眠れぬ夜がある」" } },
		menya = { { "店主「うちの面が、夜中に、鼻歌を歌うんだ。あんたが帰って来てからね」" }, { "店主「弾く人のいない曲か。……かぶる人のいない面も、似たようなもんさ」" } },
	}
	-- 着物屋の女主人。着せ替えの店は、はじめから開いている
	local CLOTH = {
		[0] = { { "女主人「いらっしゃい。ここは、着物の店だよ」", "女主人「着るだけなら、お代はいらない。ゆっくり見ておいき」" }, { "女主人「霧の間は、布が湿ってね」", "女主人「乾いた物だけ、奥に並べてある」" } },
		[2] = { { "女主人「鐘が鳴ってから、布が、よく乾くよ」", "女主人「霧の間は、湿って、売り物にならなくてね」" }, { "女主人「あんたの衣、遠い所の織りだね」", "女主人「……どこの糸か、わたしにも分からないよ」" } },
		[3] = { { "女主人「子どもの着物を一枚、縫ったことがある。六郎太さんに頼まれてね」", "女主人「……取りに、来なかったよ」" }, { "女主人「水を吸った布は、重い。悲しい話も、同じだね」" } },
		[4] = { { "女主人「糸乃ちゃんが来てくれて、店先が明るくなった」", "女主人「あの子の針は、いい針だ」" }, { "女主人「古い布に、里の提灯の柄があってね」", "女主人「数えたら、三十一。……家は、三十軒しかないのにね」" } },
		[5] = { { "女主人「赤い着物は、雪に映えるからね。花街の人は、よく着たものさ」", "女主人「椿の柄は、うちでは出さないよ。……待つ人の柄だから」" }, { "女主人「あんたの寸法、前にも測った気がするよ」", "女主人「二人分、並べてね。……気のせいかね」" } },
		[6] = { { "女主人「顔を布で巻いた人が、夢に出てきてね」", "女主人「あの布、うちの反物だったよ。……売った覚えは、無いのに」" }, { "女主人「あんたの面布、縫い目が、いい仕事だ」", "女主人「誰が縫ったんだろうね。……大事に、されていたんだよ」" } },
	}
	local Dev = (require(script.Parent:WaitForChild("Dev")) :: any)({ at = at, Hud = Hud, Fx = Fx, Puppet = Puppet, Act = Act })
	local Girl = (require(script.Parent:WaitForChild("Girl")) :: any)({ Hud = Hud, Fx = Fx, Act = Act })
	local Ido, Tomo, Irai = require(script.Parent:WaitForChild("Ido")) :: any, require(script.Parent:WaitForChild("Otomo")) :: any, require(script.Parent:WaitForChild("Irai")) :: any
	local Omenya = require(script.Parent:WaitForChild("Omenya")) :: any
	local function within(): any return Wardrobe.now() or Omenya.now() end -- 奥の座敷にいる
	local Mise, Banzuke = require(script.Parent:WaitForChild("Mise")) :: any, require(script.Parent:WaitForChild("Banzuke")) :: any
	local NAME = { musume = "女の子", kaihatsu = "開発者", tanmonoya = "着物屋", itono = "糸乃", tomori = "燈", rokurota = "六郎太", hatsu = "ハツ", ibuki = "伊吹", tsuzuri = "綴", chiyo = "千代", kotaro = "小太郎", gensai = "玄斎", zenimaru = "銭丸", sumi = "澄", shiro = "シロ", menya = "お面屋" }
	-- 店の人：名札に何の店かを金の字で出し、遠くからも見えるようにする。{ 札, 近づいた時の言葉, ボタン }
	local SHOP: { [string]: { string } } = { rokurota = { "鍛冶場　六郎太", "鍛冶場を使う", "打つ" }, tanmonoya = { "着物屋", "着物屋をのぞく", "見る" } }
	if Omen.on then SHOP.menya = { "お面屋", "お面屋をのぞく", "見る" } end
	if C.zeni then SHOP.zenimaru = { "銭の店　銭丸", "銭の店で、売り買いする", "見る" } end
	local TALL: { [string]: number } = { rokurota = 2.05, ibuki = 2.05, kotaro = 1.5, musume = 1.4, shiro = 1.0, zenimaru = 2.0 }
	local folk: { [string]: any } = {}
	local function live(n: string)
		local q = (V.npc :: any)[n]
		local a, b = at(q[1], q[2], 0), at(q[3], q[4], 0)
		local home = Rules.yawTo(b.X - a.X, b.Z - a.Z)
		local dev = n == "kaihatsu"
		local p = dev and Dev.make() or Puppet.new(n)
		local rest = n == "rokurota" and "work" or dev and "pc_guard" or "idle"
		p:play(rest)
		folk[n] = { p = p, pos = a, home = home, yaw = home, rest = rest, n = 0, flag = Hud.flag(a + Vector3.new(0, (TALL[n] or 1.9) * M, 0), "") }
	end
	for n in V.npc :: any do if n ~= "itono" then live(n) end end
	for n, id in { zenimaru = SHOP.zenimaru and "taba" or nil, rokurota = "kaji", tanmonoya = "kimono", menya = Omen.on and "omen" or nil } :: any do folk[n].flag.mark(id) end
	local talking: string? = nil
	-- 里を歩く人。立ち止まる所、そこで見る方、休む秒、休みの動き
	local BEATS: { [string]: { any } } = {
		musume = (require(Shared.Girl) :: any).beat, -- 広場を、行ったり来たり
		ibuki = { { -3.6, -17.4, 0, -15.5, 9 }, { -3.7, -12.6, -5.7, -13.0, 7 }, { -3.5, -8.4, 5.3, -8.3, 6 }, { 2.9, -9.4, 5.3, -8.3, 7 }, { 2.4, -14.2, 4.5, -14.75, 6 }, { -1.4, -16.2, 0, -25, 8 } }, -- 門と的のあたりを見回る
		kotaro = { { 3.5, 12.4, 5.3, 13.4, 5 }, { 1.2, 17.6, 0, 25, 2.5 }, { -2.4, 13.6, 3.5, 12.4, 2 }, { -1.4, 9.4, -3.9, 7.6, 5 }, { 2.4, 8.6, 3.9, 4.5, 4 } }, -- 露店と井戸のあいだを、駆け回る
		gensai = { { 1.9, 22.4, 0, 19, 16 }, { 0.3, 27.8, 0, 33.5, 14 } }, -- 祠へ通う
		sumi = { { 2.8, -22.2, 0, -19, 14 }, { 4.0, -22.5, 6.4, -24.3, 7 }, { 3.4, -21.2, 0, -25, 9 } }, -- 門の灯りを、数えて回る（門の前には立たない）
		shiro = { { -4.4, 4.8, 0, 4.3, 34, "sit" }, { -2.2, 4.2, -3.9, 7.6, 5 }, { 2.6, 0.6, 5, -0.4, 8, "sit" }, { -1.6, 0.9, 0, -8, 4 } }, -- いつも、同じ空き家の前へ戻る
	}
	for n in BEATS do folk[n].beat = { i = 1, wait = 5 }; folk[n].v = Puppet.load(n, "walk").speed * M end
	folk.shiro.rest = "sit"
	folk.shiro.p:play("sit")
	local function stroll(n: string, f: any, dt: number, near: boolean): number?
		local b, BEAT = f.beat, BEATS[n]
		if near and n ~= "shiro" or talking == n then if f.p.name == "walk" then f.p:play("idle", { fade = 0.35 }) end return nil end
		local q = BEAT[b.i]
		if b.wait > 0 then
			b.wait -= dt
			if f.p.name ~= f.rest and f.p.name ~= "talk" then f.p:play(f.rest, { fade = 0.4 }) end
			return Rules.yawTo(-(q[3] - q[1]), q[4] - q[2])
		end
		local g = BEAT[b.i % #BEAT + 1]
		local to = at(g[1], g[2], 0) - f.pos
		local d = to.Magnitude
		if d < 0.06 * M then b.i = b.i % #BEAT + 1; b.wait = BEAT[b.i][5]; f.rest = BEAT[b.i][6] or "idle"; return nil end
		local yw = Rules.yawTo(to.X, to.Z)
		if math.abs(Rules.wrap(yw - f.yaw)) > 0.9 then return yw end -- 向きを変えてから、歩き出す
		if f.p.name ~= "walk" then f.p:play("walk", { fade = 0.35 }) end
		f.pos += to.Unit * math.min(d, f.v * dt)
		return yw
	end
	-- 六郎太の槌。右手に握らせる
	local hammer = {}
	local bits = RS:WaitForChild("Models"):FindFirstChild("Bits")
	for _, n in { "HammerPlank", "HammerIron" } do
		local src, b = bits and bits:FindFirstChild(n), (V.mesh :: any)[n]
		if src and b then
			local o = src:Clone() :: MeshPart
			o.Size, o.Anchored, o.CanCollide, o.CanQuery, o.CanTouch = Vector3.new(b[5], b[7], b[6]) * M, true, false, false, false
			o.Parent = workspace
			table.insert(hammer, { o, CFrame.new(at(b[2], b[3], b[4])) })
		end
	end
	local talk: (string) -> ()
	-- 三章の後、一度だけ：牛鬼の角を、六郎太に渡す
	local function horn(f: any)
		talking = "rokurota"
		f.p:play("talk", { fade = 0.3, restart = true })
		local function over()
			if talking == "rokurota" then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end
		end
		Hud.say({ "六郎太が、角を手に取る。指が、欠けた所で、止まった。", "@rokurota2", "@nanashi7", "@rokurota3", "竈のそばに、膳が二つ、並んでいる。", "@rokurota4", "@rokurota5" }, function()
			if talking ~= "rokurota" then return end
			local function pick(what: string, list: { string })
				Act:FireServer("tell", what)
				Hud.say(list, over)
			end
			Hud.menu("六郎太に、伝えるか", "印の欠けた家。その娘の名を、知っている", {
				{ "小夜のことを、伝える", function() pick("sayo_told", { "@nanashi8", "@rokurota7", "六郎太は、しばらく動かなかった。", "それから、二つ目の椀に、飯をよそった。", "@rokurota6" }) end },
				{ "黙っている", function() pick("sayo_kept", { "六郎太は、角の欠けを、親指でなぞった。", "自分の打った印と、同じ所を。", "@rokurota6" }) end },
			})
		end)
	end
	-- 四章の後、一度だけ：糸乃に、お絹のことを
	local function sleeve(f: any)
		talking = "itono"
		f.p:play("talk", { fade = 0.3, restart = true })
		local function over()
			if talking == "itono" then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end
		end
		local mend = { "@itono4", "糸乃は、あなたの裂けた袖を、黙って、縫いはじめた。" }
		Hud.say({ "着物屋の店先で、糸乃が、古い端切れを広げている。柄は、鶴。", "谷の家で見た物と、鋏の跡が、ぴたりと合う。" }, function()
			if talking ~= "itono" then return end
			local function pick(what: string, list: { string })
				Act:FireServer("tell", what)
				for _, l in mend do table.insert(list, l) end
				Hud.say(list, over)
			end
			Hud.menu("糸乃に、伝えるか", "お絹は、一度だけ、妹の名を書いた", {
				{ "お絹のしたことを、すべて伝える", function() pick("kinu_told", { "@nanashi15", "糸乃の指が、止まった。長い、間があった。", "@itono2", "@itono3" }) end },
				{ "鶴のことだけを、伝える", function() pick("kinu_kept", { "あなたは、織り上がった鶴の話だけを、した。", "糸乃は、うなずいて、何かを聞きかけて、やめた。", "@itono3" }) end },
			})
		end)
	end
	function talk(n: string)
		local f = folk[n]
		if talking == n and Hud.next() then return end
		if n == "rokurota" and not f.chat then -- いつでも、すぐ鍛冶場を開ける。話は、選んだ時だけ
			Fx.sound("anvil", nil, 0.35)
			smith = true
			Hud.menu("鍛冶場", "六郎太「何を打つ」", { { "刀を打つ・鍛える", function() Gear.open("forge") end }, { "話をする", function() f.chat = true; talk(n) end }, { "やめる", function() end } })
			return
		end
		if n == "musume" then
			if talking == n then return end
			talking = n
			f.p:play("talk", { fade = 0.3, restart = true })
			Girl.talk(f, function() if talking == n then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end end)
			return
		end
		if n == "kaihatsu" then
			talking = n
			f.p:play("talk", { fade = 0.35 })
			Dev.talk(f, function() if talking == n then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end end)
			return
		end
		if n == "zenimaru" and C.zeni and not f.chat then
			Fx.sound("kin", nil, 0.3)
			Hud.menu("銭丸の店", "銭丸「見るだけなら、ただでさあ」", { { "店を見る", function() Mise.open() end }, { "話をする", function() f.chat = true; talk(n) end }, { "やめる", function() end } })
			return
		end
		if n == "menya" and not f.chat then
			Fx.sound("rustle", nil, 0.4)
			Hud.menu("お面屋", "店主「顔は、いくつ持っていてもいい」", { { "品を見る", function() Omenya.open(function() end, true) end }, { "話をする", function() f.chat = true; talk(n) end }, { "やめる", function() end } })
			return
		end
		if n == "tanmonoya" and not f.chat then
			f.p:play("talk", { fade = 0.3, restart = true })
			local function rest() f.p:play(f.rest, { fade = 0.4 }) end
			Hud.menu("着物屋", "女主人「奥で、袖を通してごらん。着るだけなら、お代はいらないよ」", { { "着物を見る", function() rest(); Fx.sound("rustle", nil, 0.5); Gear.dress() end }, { "話をする", function() f.chat = true; talk(n) end }, { "やめる", rest } })
			return
		end
		f.chat = nil
		if n == "hatsu" and Tomo.feed(function() if talking == n then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end end) then talking = n; f.p:play("talk", { fade = 0.3, restart = true }) return end
		if n == "rokurota" and Stage.done(me:GetAttribute("Cleared")) >= 3 and not (table.find(cleared(), "sayo_told") or table.find(cleared(), "sayo_kept")) then horn(f) return end
		if n == "itono" and not (table.find(cleared(), "kinu_told") or table.find(cleared(), "kinu_kept")) then sleeve(f) return end
		local yo3 = Y3[n] and table.find(cleared(), "yo3") ~= nil and far() >= 8 -- およう三章の後だけの話
		local yo2 = Y2[n] and table.find(cleared(), "yo2") ~= nil and far() >= 8 -- およう二章の後だけの話
		local lines = yo3 and Y3[n] or yo2 and Y2[n] or n == "tanmonoya" and CLOTH[far() < 2 and 0 or math.min(far(), 6)] or (LINES[math.min(far(), #LINES)] :: any)[n]
		if f.far ~= far() then f.far = far(); f.n = 0 end -- 章が進んだら、はじめの話から
		f.n = f.n % #lines + 1
		talking = n
		f.p:play("talk", { fade = 0.3, restart = true })
		if n == "shiro" then Fx.sound("suzu", f.pos, 0.35, 1.25) end
		Hud.say(lines[f.n], function() if talking == n then talking = nil; f.p:play(f.rest, { fade = 0.4 }) end end)
	end

	---------------------------------------------------------------- 門
	local function send(what: string, ch: string?, lv: number?) if what ~= "list" and me:GetAttribute("Start") ~= 2 then Act:FireServer("option", "start", "2") end; Act:FireServer("gate", what, ch, lv) end -- 手ほどきは、門から出たら終わり
	local function choose() Depart.open(send, Home.on and Home.may() and Home.newest() or nil) end -- 校舎からは、陽子編を先に見せる
	local function again(more: { any })
		local n = me:GetAttribute("Back") :: number
		table.insert(more, 1, { "続きへ戻る", function() send("back") end })
		Hud.menu("途中の狩りがある", Stage.name[n][1], more)
	end
	local function gate()
		if me:GetAttribute("Back") and not Meet.mine() then again({ { "別の狩りへ出る", function() if #Meet.rooms() > 0 then Meet.list(choose) else choose() end end }, { "やめる", function() end } }) return end
		if Meet.mine() then Meet.open() elseif #Meet.rooms() > 0 then Meet.list(choose) else choose() end
	end
	me:GetAttributeChangedSignal("Going"):Connect(function()
		if me:GetAttribute("Going") then
			Hud.menu(nil); Hud.guide(nil); Meet.close(); Depart.close(); Option.open(false); Trade.close(); Ido.close(); Tomo.close(); Irai.close(); Mise.close(); Banzuke.close(); Omenya.close(true)
			if Sato then (require(script.Parent:WaitForChild("Tou")) :: any).close(); (require(script.Parent:WaitForChild("Miko")) :: any).close() end
			if not won then Hud.say({ far() == 1 and "@tomori4" or "@tomori3" }) end -- 鐘なし山へ向かう夜は、燈の様子が違う
			Hud.veil(0, 1.5)
		else Hud.veil(1, 0.8) end
	end)
	FxR.OnClientEvent:Connect(function(k: string, s: any, lv: any)
		if k == "forged" then if s == "yuibi" and lv == 0 then Dev.got() else Gear.forged(s, lv) end
		elseif k == "shin" and Sato then (require(script.Parent:WaitForChild("Miko")) :: any).forged(s)
		elseif k == "gift" and typeof(s) == "string" then Dev.reply(s)
		elseif k == "girl" and typeof(s) == "string" and typeof(lv) == "number" then Girl.reply(s, lv)
		elseif k == "irai" and typeof(s) == "number" and typeof(lv) == "table" then Irai.reply(s, lv)
		elseif k == "ido" and typeof(s) == "string" and typeof(lv) == "number" then Ido.reply(s, lv)
		elseif k == "tell" and typeof(s) == "string" then Hud.tip(s); task.delay(5, function() Hud.tip("") end) end
	end)

	---------------------------------------------------------------- 調べる
	local LOOK: { any } = {
		{ V.gate[1], V.gate[2], "狩りへ出る", gate, 3.4, nil, "行く" },
		{ V.board[1], V.board[2], "依頼板を見る", function() Irai.news = function() local n = far(); Hud.paper("寄合の知らせ", n >= 5 and "夜半、里の灯りが、一度に消える件。\n見た者は、数を数えず、戸を閉めて、朝を待つ事。\n消えた灯りの中を、歩いた者は、寄合へ。" or n >= 4 and "西の谷に、橋が架かり直した。\n繕い物は、着物屋の店先、糸乃まで。\n花街の灯りについて、知る者は、寄合へ。" or n >= 3 and "東の沼の水が、引いた。\n沈んでいた村の名を、覚えている者は、寄合へ。\nいまのところ、名乗り出た者は、いない。" or n == 2 and "夜の門を、早く閉める件。\n賛成、二十九。　反対、一。\n反対の理由を、書き添える事とする。" or "鍛冶場を開いた。\n妖怪を祓って得た素材で、六郎太が刀を打つ。\n仲間と素材を集める狩りは、ただいま支度中。") end; Irai.open() end, 2, nil, "見る" },
		{ -8.6, -5.0, "二つの膳を見る", function() Hud.say({ "一つは、湯気が立っている。", "もう一つは、子どもの使う、小さな椀だ。" }) end, 1.2, nil, "見る", function() return far() >= 3 end },
		{ -3.9, -22.4, "提灯を数える", function() Hud.say({ "……二十九、三十。三十一。", "里の家は、三十軒と聞いた。" }) end, 1.6 },
		{ 0, 31.2, "祠に手を合わせる", function()
			if Home.may() then Hud.menu("里の祠", "空の祠の奥に、灯りのついた窓が見える", { { "霧の校舎へ行く", function() Home.go(true) end }, { "やめる", function() end } }) return end
			Fx.sound("bell", nil, 0.4, 0.9); Hud.say({ "祠の中は、空だ。", "四角い石が置かれていた跡だけが、残っている。" })
		end, 1.8 },
		{ -5.9, 4.8, "空き家の戸を見る", function() Hud.say({ "あなたが、借りている空き家だ。", "戸の上に、釘が一本。……何かを、掛けていた跡がある。" }) end, 1.5, nil, "見る" },
		{ -4.4, 18.3, "着物を見る", function() Fx.sound("rustle", nil, 0.5); Gear.dress() end, 1.7, nil, "見る" }, -- 着物屋：着せ替えの間へ
		{ -3.0, 7.6, "井戸をのぞく", function() Ido.open() end, 1.6 },
	}
	local function meet(n: string)
		local q = (V.npc :: any)[n]
		table.insert(LOOK, { q[1], q[2], NAME[n] .. (n == "shiro" and "をなでる" or "と話す"), function() talk(n) end, n == "rokurota" and 2.6 or 2.3, n }); folk[n].look = LOOK[#LOOK]
	end
	for n in folk do meet(n) end
	table.insert(LOOK, Dev.look)
	if Home.live then
		Home.start({ Hud = Hud, Fx = Fx, puff = puff, gate = gate, irai = LOOK[2][4], Gear = Gear, Tome = Tome, Book = Book })
		for _, l in Home.look do table.insert(LOOK, l) end
	end
	local function shrine() -- 百灯の塔の前、打ち直しの社
		local Miko = require(script.Parent:WaitForChild("Miko")) :: any
		if not Stage.open(Stage.tou, me:GetAttribute("Cleared"), me:GetAttribute("Admin")) then Hud.say({ "火の前の人は、こちらを見ずに、首を振った。", "まだ、塔に灯をともせる者では、ないらしい。" }) return end
		Miko.open()
	end
	local actors: { [Player]: any } = {}
	local Taiko = (require(script.Parent:WaitForChild("Taiko")) :: any)({ at = at, Fx = Fx, Act = Act, FxR = FxR, actors = actors }) -- 祭り場の太鼓
	local Fest = (require(script.Parent:WaitForChild("Fest")) :: any)({ at = at, Hud = Hud, Fx = Fx, Puppet = Puppet }) -- 祭り場
	for _, l in Fest.look do table.insert(LOOK, l) end
	if Sato then -- 百灯の塔：入口と、越えた階の数だけともる灯
		local Tower = require(script.Parent:WaitForChild("Tou")) :: any
		table.insert(LOOK, { Sato.door[1], Sato.door[2], "塔に登る", function()
			if not Stage.open(Stage.tou, me:GetAttribute("Cleared"), me:GetAttribute("Admin")) then Hud.say({ "扉は、閉じている。", "第一章を終えた者だけが、灯を運べるという。" }) return end
			Tower.open(function() Act:FireServer("tou", "go") end)
		end, 3.2, nil, "登る" })
		table.insert(LOOK, { Sato.ask[1], Sato.ask[2], "打ち直しの社をのぞく", function() shrine() end, 2.6, nil, "打つ" })
		task.spawn(function()
			local box, hi = RS:WaitForChild("TouAkari", 60), workspace:WaitForChild("Map"):WaitForChild("Tou", 60)
			hi = hi and hi:WaitForChild("Hi", 20)
			if not box or not hi then return end
			local done = 0
			local function light()
				local n = Sato.lit(me:GetAttribute("TouTop") or 0)
				for i = done + 1, n do
					local a, b = box:FindFirstChild(tostring(i)), hi:FindFirstChild(tostring(i))
					if a and b then a:Clone().Parent = workspace; b:Destroy() end
				end
				done = math.max(done, n)
			end
			light(); me:GetAttributeChangedSignal("TouTop"):Connect(light)
		end)
	end
	for _, l in Taiko.look do table.insert(LOOK, l) end
	local Duel = (require(script.Parent:WaitForChild("Duel")) :: any)({ Hud = Hud, Fx = Fx, Act = Act, FxR = FxR, State = State, Puppet = Puppet, actors = actors, root = root, tabs = function(on: boolean) Tome.tab(on, 10); Gear.tab(on, 50); Option.tab(on, 90); if on then Tomo.tab(true, 130) else Tomo.tab(false, 130) end end, ready = function() return began and not (After.on or Replay.on or Movie.on or Trial.on or Tomo.on or Dev.on) end }) -- 門の外の試合場
	if Duel.look then table.insert(LOOK, Duel.look) end
	function Fest.go() -- 祭り場の門：催しの討伐へ
		local function raid() Depart.open(send, Stage.raid) end
		if Meet.mine() then Meet.open() return end
		for _, q in Meet.rooms() do if Stage.of(q.ch) == Stage.raid then Meet.list(raid) return end end
		raid()
	end
	-- お供：連れている者は、立ち止まった時だけ。待つ者は、空き家の前
	local function tomoTab() Tomo.tab(true, 130) end
	tomoTab(); me:GetAttributeChangedSignal("Tomos"):Connect(tomoTab)
	table.insert(LOOK, Tomo.ato)
	local palLook: { [string]: any } = {}
	for _, id in Tomo.list do
		local l: any = { 0, 0, "お供の" .. Tomo.name(id), function() Tomo.open(id) end, 1.9, nil, "お供", function() return palLook[id].live end }
		palLook[id] = l
		table.insert(LOOK, l)
	end
	local function petting()
		for id, l in palLook do
			local s = Tomo.of(me)
			if not s or s.id ~= id then s = Tomo.met[id] and Tomo.home[id] or Tomo.joined(id) and Tomo.home[id] or nil elseif s.still < 1.2 then s = nil end
			l.live = s ~= nil
			if s then l[1], l[2] = -s.pos.X / M, s.pos.Z / M end
		end
	end
	-- 四章を終えると、糸乃が里へ来る
	local function come() if not folk.itono and far() >= 4 then live("itono"); meet("itono") end end
	come()
	me:GetAttributeChangedSignal("Cleared"):Connect(come)
	-- 三章の後：竈のそばの、二つの膳
	local trays: { BasePart } = {}
	local function tray()
		if #trays > 0 or far() < 3 then return end
		for i = 0, 1 do
			local c = CFrame.new(at(-9.05 + i * 0.62, -4.85, 0)) * CFrame.Angles(0, math.rad(4 - i * 9), 0)
			local function part(size: Vector3, off: Vector3, color: Color3, round: boolean?)
				local o = Fx.spot(c.Position) :: any
				o.Shape = round and Enum.PartType.Cylinder or Enum.PartType.Block
				o.Size, o.Transparency, o.Color, o.Material = size * M, 0, color, Enum.Material.Wood
				o.CFrame = c * CFrame.new(off * M) * (round and CFrame.Angles(0, 0, math.pi / 2) or CFrame.identity)
				table.insert(trays, o)
			end
			local lac, bowl, rice = Color3.fromRGB(58, 30, 24), Color3.fromRGB(74, 28, 22), Color3.fromRGB(214, 206, 188)
			part(Vector3.new(0.40, 0.022, 0.34), Vector3.new(0, 0.17, 0), lac)
			for q = -1, 1, 2 do part(Vector3.new(0.40, 0.045, 0.016), Vector3.new(0, 0.195, q * 0.166), lac); part(Vector3.new(0.016, 0.045, 0.34), Vector3.new(q * 0.196, 0.195, 0), lac); part(Vector3.new(0.03, 0.16, 0.30), Vector3.new(q * 0.15, 0.08, 0), lac) end
			for q, b in { { -0.09, 0.05 }, { 0.09, 0.05 } } do
				part(Vector3.new(0.065, 0.115, 0.115), Vector3.new(b[1], 0.215, b[2]), bowl, true)
				part(Vector3.new(0.07, 0.095, 0.095), Vector3.new(b[1], 0.217, b[2]), q == 1 and rice or Color3.fromRGB(92, 62, 38), true)
			end
			for q = 0, 1 do part(Vector3.new(0.23, 0.007, 0.007), Vector3.new(0, 0.187, -0.10 - q * 0.02), Color3.fromRGB(120, 88, 56)) end
			puff(Fx.spot((c * CFrame.new(-0.09 * M, 0.27 * M, 0.05 * M)).Position), i == 0 and 2.2 or 1.2, 0.9, Color3.fromRGB(220, 216, 208), 0.82, 1.6, 0.7) -- 湯気
		end
	end
	tray()
	me:GetAttributeChangedSignal("Cleared"):Connect(tray)
	local gateFlag = Hud.flag(at(V.gate[1], V.gate[2], 2.2), "")
	gateFlag.mark("mon")
	local spotted: any = nil
	Hud.press.look = function(d)
		if not d or Hud.choosing() then return end
		if Hud.reading() then Hud.paper(nil) elseif spotted then spotted[4]() end
	end

	---------------------------------------------------------------- 入力
	local W = Climb.new()
	Hud.press.dodge = function(d) Dash.press(d) end -- 里では避けず、駆けるだけ
	Hud.press.jump = function(d)
		local r, h = root()
		if not r or not h then return end
		if not d then return end
		if not began or Hud.choosing() or Hud.reading() or me:GetAttribute("Going") or After.on or Replay.on or Movie.on or Trial.on then return end
		W:press(r, h)
	end
	local JUMP = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.LeftControl] = true, [Enum.KeyCode.ButtonR1] = true } :: { [any]: boolean }
	local USE = { [Enum.KeyCode.Q] = true, [Enum.KeyCode.E] = true, [Enum.KeyCode.F] = true, [Enum.KeyCode.DPadDown] = true, [Enum.KeyCode.ButtonX] = true, [Enum.KeyCode.ButtonA] = true } :: { [any]: boolean }
	UIS.InputBegan:Connect(function(i, used)
		if After.on then if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return then After.skip() end return end
		if not began then return end
		if Duel.on and not Hud.choosing() then if not used or i.UserInputType ~= Enum.UserInputType.Keyboard or i.KeyCode == Enum.KeyCode.Space then if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then Dash.sprint = true end; Duel.key(i, true) end return end
		if Dev.on then if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonB or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return or USE[i.KeyCode] then Dev.next() end return end
		if Tomo.on then if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonB then Tomo.key(false) elseif USE[i.KeyCode] or i.KeyCode == Enum.KeyCode.Return then Tomo.key(true) end return end
		if Trial.on then if i.UserInputType == Enum.UserInputType.Keyboard or i.UserInputType == Enum.UserInputType.Gamepad1 then if not Wardrobe.key(i.KeyCode) and not Omenya.key(i.KeyCode) then Trial.key(i.KeyCode) end end return end
		if Movie.on then if i.KeyCode == Enum.KeyCode.Space or i.KeyCode == Enum.KeyCode.ButtonA or i.KeyCode == Enum.KeyCode.Return then Movie.skip() end return end
		if i.KeyCode == Enum.KeyCode.B and not used and not Hud.gear then Tome.key() return end
		if i.KeyCode == Enum.KeyCode.C and not used and not Hud.book then Gear.key() return end
		if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then Dash.sprint = true end
		if i.KeyCode == Enum.KeyCode.P and not used and not Hud.meet then Option.key() return end
		if used and i.UserInputType == Enum.UserInputType.Keyboard then return end -- 字を書いている間
		if Hud.choosing() then
			local pad = ({ [Enum.KeyCode.ButtonA] = 1, [Enum.KeyCode.ButtonX] = 2, [Enum.KeyCode.ButtonB] = 3 } :: any)[i.KeyCode]
			Hud.pick(pad and Hud.depart and pad + 3 or pad or i.KeyCode.Value - Enum.KeyCode.One.Value + 1)
			return
		end
		if not used and Talk.key(i.KeyCode) then return end
		if JUMP[i.KeyCode] then Hud.press.jump(true) return end
		if not used and USE[i.KeyCode] or i.KeyCode == Enum.KeyCode.ButtonA then Hud.press.look(true) end
	end)
	UIS.InputEnded:Connect(function(i) if Duel.on then Duel.key(i, false) end; if i.KeyCode == Enum.KeyCode.LeftShift or i.KeyCode == Enum.KeyCode.ButtonL3 then Dash.sprint = false end; if JUMP[i.KeyCode] then Hud.press.jump(false) end end)
	UIS.InputChanged:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseMovement then if not Hud.choosing() then local k = Option.turn(); yaw -= i.Delta.X * 0.0042 * k; pitch -= i.Delta.Y * 0.0035 * k end
		elseif i.KeyCode == Enum.KeyCode.Thumbstick2 then stick = i.Position.Magnitude > 0.15 and Vector2.new(i.Position.X, i.Position.Y) or Vector2.zero end
	end)
	Hud.turn = function(dx: number, dy: number) local k = Option.turn(); yaw -= dx * 0.0072 * k; pitch -= dy * 0.005 * k end
	UIS.WindowFocusReleased:Connect(function() Dash.clear(); stick = Vector2.zero end)

	---------------------------------------------------------------- 毎コマ
	local flat = Home.floor -- 里の地面は平ら。校舎の畳だけ、一段高い
	local function drop(p: Player)
		local a = actors[p]
		if a then a.p:destroy(); Name.drop(a); actors[p] = nil end
		Tomo.gone(p)
	end
	Players.PlayerRemoving:Connect(drop)
	local function add(p: Player, r: BasePart): any
		local a: any = { p = Puppet.new("hero", nil, p:GetAttribute("Skin")), skin = p:GetAttribute("Skin"), foot = { FootL = { 0, false }, FootR = { 0, false } } }
		a.p:play("idle")
		actors[p] = a
		return a
	end
	local STRIKE = { 0.456, 1.256, 2.056 }
	local rayP = RaycastParams.new()
	rayP.FilterType = Enum.RaycastFilterType.Include
	rayP.FilterDescendantsInstances = { workspace:FindFirstChild("Map") :: Instance }
	local tone, air = Lighting:WaitForChild("Color") :: ColorCorrectionEffect, Lighting:WaitForChild("Atmosphere", 60) :: Atmosphere
	tone.TintColor, tone.Saturation = Color3.fromRGB(255, 246, 236), -0.1
	-- 初めての人への手ほどき：歩く → 見回す → 燈と話す → 鍛冶場を見る → 門へ。先に進んでしまえば、その分は飛ばす
	local lesson, walked, looked, yaw0 = 1, 0, 0, yaw
	local TEACH = {
		{ "手ほどき　1 / 5", Hud.touch and "左の指で、歩いてみる" or "W A S D で、歩いてみる" },
		{ "手ほどき　2 / 5", Hud.touch and "右側をなぞって、あたりを見回す" or "マウスで、あたりを見回す" },
		{ "手ほどき　3 / 5", "門のそばの、燈と話す" },
		{ "手ほどき　4 / 5", "六郎太の鍛冶場を、のぞく" },
		{ "手ほどき　5 / 5", "門から、霧竹の森へ出る" },
	}
	function teach(r: BasePart, dt: number): boolean
		if lesson > 5 or won or far() > 0 or (me:GetAttribute("Start") or 0) > 1 then lesson = 6 return false end
		if lesson == 1 then walked += (r.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude * dt / M; if walked > 3 then lesson = 2 end
		elseif lesson == 2 then looked += math.abs(yaw - yaw0); if looked > 0.9 then lesson = 3 end end
		yaw0 = yaw
		if lesson < 4 and folk.tomori.n > 0 then lesson = 4 end
		if lesson < 5 and (folk.rokurota.n > 0 or smith) then lesson = 5 end
		if (C :: any).jo then lesson = 5; Hud.guide("はじめての狩り", "門から、霧竹の森へ出る") return true end -- 動き方は序章で覚えた。案内は一つだけ
		Hud.guide(TEACH[lesson][1], TEACH[lesson][2])
		return true
	end
	Run:BindToRenderStep("Magagari", Enum.RenderPriority.Camera.Value + 1, function(dt)
		dt = math.min(dt, 0.1)
		local r, h = root()
		if Home.sense(r) then
			camPos = nil
			ways()
			for _, f in folk do f.flag.set(nil) end -- 里の人の名札を、校舎に残さない
		end
		-- 自分：里の道の内側だけを歩く
		if r and h and Duel.on then Duel.control(r, h, dt)
		elseif r and h then
			local dir = h.MoveDirection
			local busy = Hud.choosing() or Hud.reading() or me:GetAttribute("Going") or not began or After.on or Replay.on or Tomo.on or Dev.on
			h.AutoRotate = false
			h.WalkSpeed = busy and 0 or (Dash.step(dt, dir.Magnitude > 0.1, true) and C.player.run or C.player.brisk) * M -- 里では、息は切れない
			local face = dir.Magnitude > 0.1 and not busy and Rules.yawTo(dir.X, dir.Z) or talking and Rules.yawTo(folk[talking].pos.X - r.Position.X, folk[talking].pos.Z - r.Position.Z) or nil
			if face then
				local _, cy = r.CFrame:ToOrientation()
				r.CFrame = CFrame.new(r.Position) * CFrame.Angles(0, cy + Rules.wrap(face - cy) * math.min(1, dt * 12), 0)
			end
			W:step(r, h, dt)
			Hud.grip(not W.ride and #Climb.ladders > 0 and (W:near(r.Position)) ~= nil)
			local x, y = -r.Position.X / M, r.Position.Z / M
			local nx, ny
			if Home.on then nx, ny = Home.keep(x, y, 0.35) else nx, ny = Rules.keep(V, x, y, 0.35); if Duel.keep then nx, ny = Duel.keep(nx, ny) end end
			if not W.ride and (nx ~= x or ny ~= y) then r.CFrame += Vector3.new(x - nx, 0, ny - y) * M end
		end
		-- みんなの体
		for _, p in Players:GetPlayers() do
			local c = p.Character
			local q = c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not q then if actors[p] then drop(p) end continue end
			local a = actors[p]
			if a and (a.root ~= q or a.skin ~= p:GetAttribute("Skin")) then drop(p); a = nil end
			if not a then a = add(p, q); a.root = q end
			a.p:wield(p:GetAttribute("Blade") or "mumei"); a.p:deck(Omen.now(p, a.skin), p.UserId)
			Name.follow(a, p, q, false)
			local sp = q.Anchored and 0 or (q.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude / M
			if Duel.body(p, a, q, dt) then continue end
			local held
			if p == me then _, held = W:pose(a.p, false) else _, held = Climb.other(a, a.p, q, p:GetAttribute("Perch"), false, dt) end
			if held or Taiko.pose(a, sp, dt) then elseif sp > 3.7 then a.p:play("run", { fade = 0.2, speed = a.p:pace("run", sp) }) elseif sp > 1.9 then a.p:play("brisk", { fade = 0.22, speed = a.p:pace("brisk", sp) }) elseif sp > 0.2 then a.p:play("walk", { fade = 0.22, speed = a.p:pace("walk", sp) }) else a.p:play("idle", { fade = 0.28 }) end
			local g = q.CFrame * CFrame.new(0, -2.8, 0)
			a.p:update(dt, g)
			Taiko.hold(a)
			if not within() then Tomo.follow(p, g, sp, dt, flat, false) end
			for n, f in a.foot do
				local y = a.p:at(n).Position.Y - g.Position.Y
				local v = (y - f[1]) / M / math.max(dt, 0.004)
				f[1] = y
				if v < -0.45 then f[2] = true elseif f[2] and v > -0.12 then
					f[2] = false
					if sp > 0.3 then Fx.sound(Home.on and Home.wood(q.Position) and "step_wood" or "step_dirt", q, p == me and (sp > 2.4 and 0.42 or 0.25) or 0.2, n == "FootL" and 1 or 0.95) end
				end
			end
		end
		-- 里の人：近づくと顔を向け、話していない時は自分の仕事に戻る
		for n, f in (within() or Home.on) and {} or folk do -- 着物屋の中では、外の人の動きを止めて軽くする
			local d = r and (Vector3.new(r.Position.X, f.pos.Y, r.Position.Z) - f.pos) or Vector3.new(1e4, 0, 0)
			local far = d.Magnitude / M
			local way = f.beat and stroll(n, f, dt, far < 2.6)
			if f.beat then f.flag.part.Position = f.pos + Vector3.new(0, (TALL[n] or 1.9) * M, 0); f.look[1], f.look[2] = -f.pos.X / M, f.pos.Z / M end
			local want = way or (talking == n or n ~= "rokurota" and n ~= "shiro" and far < 3.4) and Rules.yawTo(d.X, d.Z) or f.home
			f.yaw += Rules.wrap(want - f.yaw) * math.min(1, dt * 3.5)
			local was = f.p.time
			f.p:update(dt, CFrame.new(f.pos) * CFrame.Angles(0, f.yaw, 0))
			if f.p.name == "talk" and f.p.time > f.p.clip.len - 0.4 and talking == n then f.p:play("idle", { fade = 0.4 }) end
			f.flag.set(far < (SHOP[n] and 18 or 9) and talking ~= n and not Hud.under(f.flag.part.Position) and (SHOP[n] and SHOP[n][1] or NAME[n]) or nil, SHOP[n] and Color3.fromRGB(255, 206, 96) or nil)
			if n == "rokurota" then
				local w = f.p:at("HandR") * CFrame.new(0, -0.075 * M, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
				for _, o in hammer do o[1].CFrame = w * o[2]; o[1].Transparency = f.p.name == "work" and 0 or 1 end
				if f.p.name == "work" and far < 30 then
					local len = f.p.clip.len
					for _, t in STRIKE do
						if was % len < t and f.p.time % len >= t then
							local hit = f.pos + CFrame.Angles(0, f.home, 0).LookVector * 0.62 * M + Vector3.new(0, 0.78 * M, 0)
							Fx.sound("anvil", hit, 0.7, 1 + math.random() * 0.05)
							if far < 14 then Fx.sparks(hit, 0.45) end
						end
					end
				end
			end
		end
		if not within() and not Home.on then Tomo.wait(dt, r, Hud.choosing() or Hud.reading() or Hud.talking() or talking ~= nil or me:GetAttribute("Going") ~= nil or not began or After.on or Replay.on or Movie.on or Trial.on or W.ride ~= nil) end
		Duel.step(dt, r, Hud.choosing() or Hud.reading() or not began, After.on or Replay.on or Movie.on or Trial.on or within() or Home.on or Hud.book == true)
		petting()
		Tomo.trail(Home.on or Hud.choosing() or Hud.reading() or Hud.talking() or talking ~= nil or not began or After.on or Replay.on or Tomo.on or Dev.on, V.npc.hatsu)
		-- 目の前に来た提灯は透かす。視界をふさがない
		for _, l in lamps do
			local d = cam and (l.Position - cam.CFrame.Position).Magnitude / M or 99
			l.LocalTransparencyModifier = math.clamp((6.5 - d) / 2.4, 0, 1)
		end
		fireL.Brightness = 2.2 + 0.6 * math.noise(os.clock() * 5, 1) + 0.4 * math.noise(os.clock() * 13, 2)
		for i, g in torch do g.Brightness = 1.1 + 0.5 * math.noise(os.clock() * 4.5, i * 7) + 0.35 * math.noise(os.clock() * 11, i * 3) end
		chime -= dt
		if chime < 0 then chime = 9 + math.random() * 14; Fx.sound("furin", at(6.2, -1.5, 2.3), 0.4, 0.96 + math.random() * 0.1) end
		if not r then return end
		-- 近くの物
		local x, y = -r.Position.X / M, r.Position.Z / M
		local best, bd = nil, 1e9
		for _, l in LOOK do
			local d = math.sqrt((l[1] - x) ^ 2 + (l[2] - y) ^ 2)
			local w = (l[6] == "shiro" or l[7] == "お供") and 1.8 or 1 -- 犬は、ほかに見る物が無い時だけ
			if d < l[5] and d / l[5] * w < bd and (not l[8] or l[8]()) then best, bd = l, d / l[5] * w end
		end
		if talking and (folk[talking].pos - r.Position).Magnitude > 5 * M then local f = folk[talking]; talking = nil; f.p:play(f.rest, { fade = 0.4 }); Hud.say({}) end
		local mate = not best and not Duel.on and Trade.near(r)
		if mate then best = { 0, 0, "取引を申し込む", function() Trade.ask(mate) end, 1, nil, "取引" } end
		if Duel.on then best = nil end
		spotted = best
		local busy = Duel.on or Hud.choosing() or me:GetAttribute("Going") or not began or After.on or Replay.on or Tomo.on or Dev.on
		local on = best and talking and best[6] == talking
		Hud.look(best and not busy and (on and "続きを聞く" or SHOP[best[6]] and SHOP[best[6]][2] or best[3]) or nil, best and (on and "次へ" or SHOP[best[6]] and SHOP[best[6]][3] or best[6] and (best[6] == "shiro" and "なでる" or "話す") or best[7] or "調べる"))
		local l, mine = Meet.rooms(), Meet.mine()
		if not within() then Home.step(dt, Movie.on or Trial.on, busy, best ~= nil and best[3] == "狩りへ出る") end -- 着せ替えの間は、向こうが空を決める
		gateFlag.set(not Home.on and not busy and bd > 0.9 and (#l > 0 and "狩りの門　部屋 " .. #l or "狩りの門") or nil, #l > 0 and Color3.fromRGB(255, 206, 96) or nil)
		Meet.step(); Trade.step(r, busy)
		Fest.step(dt, x, y, busy)
		Taiko.step(dt)
		Talk.step(not busy and not Hud.reading())
		local questAt, quest = Tomo.goal(V.npc.hatsu)
		if busy then Hud.guide(nil)
		elseif mine then Hud.guide("出発の部屋　" .. #mine.list .. " / " .. (Stage.of(mine.ch) == Stage.raid and 8 or C.village.party), "支度ができたら、門へ戻る")
		elseif #l > 0 then Hud.guide("狩りの門", "仲間が、部屋で待っている")
		elseif Home.on then Hud.guide("霧の校舎", "昇降口から、狩りへ出る。裏の祠は、里へ")
		elseif teach(r, dt) then
		elseif quest then Hud.guide("お供探し", quest)
		else Hud.guide("灯ノ里", won and "里の人に、帰りを知らせる" or "門から、狩りへ出る") end
		local ask = mine == nil and (Home.on and Home.gate or lesson == 3 and V.npc.tomori or lesson == 4 and { -7.4, -5.4 } or lesson > 4 and (questAt or V.gate)) or nil -- 初めは燈へ、あとは門へ
		Way.step(dt, x, y, ask, "v", not busy and not talking and not Hud.gear and not Hud.book and not Hud.opt and not Hud.meet and not Hud.depart and not Hud.reading() and (not won or quest ~= nil))
		-- 視点
		yaw -= stick.X * dt * 2.6 * Option.turn()
		pitch = math.clamp(pitch + stick.Y * dt * 1.8, math.rad(-50), math.rad(35))
		local aim = Duel.on and Duel.aim()
		if aim then
			local v = aim - r.Position
			yaw += Rules.wrap(Rules.yawTo(v.X, v.Z) - yaw) * math.min(1, dt * 5)
			pitch += (math.rad(-7) - pitch) * math.min(1, dt * 3)
		end
		local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
		local head = r.Position + Vector3.new(0, 2.1, 0)
		local z = Zoom.step(dt)
		local side = math.min(1, z)
		local want = head + rot * Vector3.new((aim and 2.6 or 1.9) * side, 1.2 * side, (aim and 13 or 11) * z)
		local ray = workspace:Raycast(head, want - head, rayP)
		if ray and ray.Instance.Name ~= "Block" then want = head + (ray.Position - head) * 0.92 end
		if want.Y < 0.8 then want = Vector3.new(want.X, 0.8, want.Z) end
		if ray and camPos and ((camPos :: Vector3) - head).Magnitude > (want - head).Magnitude + 0.5 then camPos = want end -- 壁の裏に取り残されない
		if ray and Zoom.first then want = head end
		Zoom.body(actors[me] and actors[me].p.model)
		camPos = camPos and not Zoom.first and (camPos :: Vector3).Magnitude < 1e5 and (camPos :: Vector3):Lerp(want, 1 - math.exp(-dt * 14)) or want
		cam.CameraType, cam.FieldOfView = Enum.CameraType.Scriptable, 66
		cam.CFrame = CFrame.lookAt(camPos :: Vector3, aim and head:Lerp(aim, 0.45) + rot.RightVector or want + rot.LookVector * 20)
		if aim then Duel.shake(cam, dt) end
		local shot = Tomo.view(dt) -- お供が仲間になる場面
		if shot then cam.CFrame, cam.FieldOfView = shot, 48; camPos = nil end
		shot = Dev.view(dt) -- 開発者から、結灯を受け取る場面
		if shot then cam.CFrame, cam.FieldOfView = shot, 40; camPos = nil end
		if UIS.MouseEnabled and not Hud.touch then
			local on = Hud.choosing() or Tomo.on or Dev.on
			UIS.MouseBehavior, UIS.MouseIconEnabled = on and Enum.MouseBehavior.Default or Enum.MouseBehavior.LockCenter, on
		end
		if air and not Replay.on and not Home.on then air.Density += (0.36 - air.Density) * math.min(1, dt) end
	end)
	-- スタート画面 → 始める →（初めてなら、始まりの映像）→ 里
	Dev.hide = function() -- 受け取る場面の間は、狩人とお供を写さない
		local o = {}
		for _, a in actors do table.insert(o, a.p.model) end
		for _, m in Tomo.models() do table.insert(o, m) end
		return o
	end
	After.hide = function()
		local o = { folk.tomori.p.model, folk.gensai.p.model } -- 映像で別に立たせる燈と、祠の前を行き来する玄斎。写り込ませない
		for _, a in actors do table.insert(o, a.p.model) end
		for _, m in Tomo.models() do table.insert(o, m) end
		return o
	end
	Replay.hide = function() -- 映像の間は、里の人も隠す
		local o = {}
		for _, f in folk do table.insert(o, f.p.model) end
		for _, a in actors do table.insert(o, a.p.model) end
		for _, m in Tomo.models() do table.insert(o, m) end
		return o
	end
	local function arrive()
		began = true
		task.delay(0.6, function() if Home.on then Hud.title("霧の校舎", "おかえり", 4) else Hud.title("灯ノ里", won and "おかえり" or "霧の中の、最後の里", 4) end end)
		task.delay(9, function() -- 依頼板に、受け取れる礼がある時の一言
			while Hud.choosing() or Hud.reading() or Hud.talking() or After.on do task.wait(0.5) end
			-- 陽子編が開いたことを知らせる。一度終えるまで、里へ来るたびに一言だけ
			if Home.may() and not Home.on and not table.find(cleared(), Stage.key(Stage.yo1)) and not me:GetAttribute("Going") then Hud.tip("里の祠の奥に、灯りのついた窓が見える"); Fx.sound("bell", nil, 0.3, 0.8); task.wait(7); Hud.tip("") end
			if Irai.due() and not Irai.on() and not me:GetAttribute("Going") then Hud.tip("依頼板で、礼を受け取れる"); task.delay(6, function() Hud.tip("") end) end
		end)
		task.spawn(function() -- 落ちた狩りがあれば、戻るかを聞く
			local t = 0
			while t < 12 and not me:GetAttribute("Back") do t += task.wait(0.2) end
			if not me:GetAttribute("Back") then return end
			task.wait(math.max(0, 4 - t))
			while Hud.choosing() or Hud.reading() or Hud.talking() or After.on do task.wait(0.3) end
			if me:GetAttribute("Back") and not me:GetAttribute("Going") then again({ { "里で過ごす", function() Hud.tip("門からも、続きへ戻れる"); task.delay(5, function() Hud.tip("") end) end } }) end
		end)
	end
	local function mitsukaru() -- 祠の前で、燈に見つけられる。ここから里
		Hud.veil(1, 0.1)
		After.play(function() Act:FireServer("option", "start", "1"); arrive() end, After.MITSUKE)
	end
	if Title.want then
		Hud.veil(1, 0)
		Title.show(function()
			local t = 0
			while not me:GetAttribute("Loaded") and t < 4 do t += task.wait(0.1) end
			if (me:GetAttribute("Start") or 0) > 0 then arrive() return end
			if not (C :: any).jo then After.play(function() Act:FireServer("option", "start", "1"); arrive() end, After.START) return end
			if table.find(cleared(), "jo") then mitsukaru() return end -- 序章は終えたが、里に着く前に落ちた
			After.play(function() -- 石が砕ける所を見せたら、序章へ。移る間は、幕を下ろしておく
				Hud.veil(0, 0)
				Act:FireServer("jo")
				task.spawn(function() -- 描画の途中で呼ばれるので、待つのは別に
					local w, gone = 0, false
					while w < 60 do w += task.wait(0.2); if me:GetAttribute("Going") then gone = true elseif gone or w > 6 then break end end
					mitsukaru() -- 行けなかった。里から始める
				end)
			end, After.KUDAKU)
		end)
	elseif karaJo and (me:GetAttribute("Start") or 0) == 0 then
		Hud.veil(0, 0)
		local t = 0
		while not me:GetAttribute("Loaded") and t < 4 do t += task.wait(0.1) end
		if (me:GetAttribute("Start") or 0) == 0 then mitsukaru() else Hud.veil(1, 1.8); arrive() end
	else
		Hud.veil(1, 1.8)
		if not won then Fx.wail(0.75) end
		arrive()
	end
	while true do -- 動けるようになるまで知らせる
		local r = root()
		if r and not r.Anchored then break end
		Act:FireServer("ready")
		task.wait(0.5)
	end
end
