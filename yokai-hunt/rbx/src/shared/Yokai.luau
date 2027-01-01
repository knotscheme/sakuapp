--!strict
-- 妖怪図鑑の中身と、初めて出会う時の短い映像。
-- 映像の場面: clip 動き, sec 長さ, from→to カメラの位置 { 右, 高さ, 前 }（頭の高さを 1 とした倍数）, look 見る骨, go 歩み寄る量, speed, fov, turn 右へ振る角度, name この場面で名を出す
export type Shot = { [string]: any }
local Y = {}
Y.order = { "katashiro", "gaki", "karakasa", "kamaitachi", "oni", "datara", "mokugyo", "karasu", "tengu", "kappa", "gama", "dorotabo", "ushioni", "momen", "ningyo", "tsuchigumo", "jorogumo", "chochin", "shamisen", "oboro", "honeonna", "nunobito", "teshoji", "yanushi", "gashadokuro", "shishi" }
if require(script.Parent.Config).ch7 then for i, k in { "funayurei", "bakegani", "isonade", "umibozu" } do table.insert(Y.order, #Y.order, k) end end
if (require(script.Parent.Config) :: any).ch8 then for _, k in { "akaname", "bakedanuki", "ungaikyo", "nue" } do table.insert(Y.order, #Y.order, k) end end
if (require(script.Parent.Config) :: any).yo1 then for _, k in { "yotsuashi", "kageboshi", "tenko" } do table.insert(Y.order, #Y.order, k) end end -- 陽子編一章
if (require(script.Parent.Config) :: any).yo2 then for _, k in { "uwabaki", "tobibako", "dankazoe" } do table.insert(Y.order, #Y.order, k) end end -- 陽子編二章
if (require(script.Parent.Config) :: any).yo3 then for _, k in { "onpumushi", "yopiano" } do table.insert(Y.order, #Y.order, k) end end -- 陽子編三章
Y.list = {
	katashiro = { name = "形代", yomi = "かたしろ", line = "身代わりに流された紙", text = "人の災いを移され、川へ流された紙の人形。\n返る家が無く、似た姿の者に群がる。", hint = "一枚ずつは弱い。囲まれる前に斬る。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { -0.9, 0.18, 1.5 }, to = { -0.5, 0.3, 1.25 }, sound = "paper", fov = 42 },
			{ clip = "walk", sec = 1.7, from = { 1.5, 0.75, 2.6 }, to = { 1.1, 0.8, 2.3 }, go = 0.6, sound = "rustle", fov = 46 },
			{ clip = "attack", sec = 3.6, stop = 0.62, go = 0.6, was = 0.6, from = { 0.25, 0.7, 3.0 }, to = { 0.2, 0.8, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	gaki = { name = "餓鬼", yomi = "がき", line = "満たされなかった空腹", text = "食べても食べても、腹の満ちぬ者。\nかつて誰かが、分けてやれなかった飯の数だけいる。", hint = "低く構えたら、跳びつく合図。横へ避けて斬る。",
		shots = {
			{ clip = "eat", sec = 2.3, from = { -0.7, 0.35, 2.3 }, to = { -0.35, 0.3, 1.8 }, voice = true, fov = 40 },
			{ clip = "idle", sec = 1.5, from = { 0.75, 1.0, 1.35 }, to = { 0.55, 1.0, 1.1 }, sound = "grunt", vol = 0.25, fov = 38 },
			{ clip = "leap", sec = 3.7, stop = 0.72, from = { 0.3, 0.55, 3.4 }, to = { 0.25, 0.65, 3.0 }, voice = true, fov = 52, turn = 14, name = true },
		} },
	karakasa = { name = "唐傘", yomi = "からかさ", line = "捨てられた傘", text = "雨の日に置き去りにされ、骨だけになるまで待った傘。\n持ち主の顔は、もう思い出せない。", hint = "開いた傘は刃を弾く。溜め斬りか、見切りで崩す。",
		shots = {
			{ clip = "hop", sec = 2.2, from = { -1.0, 0.15, 2.4 }, to = { -0.7, 0.2, 2.0 }, go = 0.7, sound = "rustle", fov = 44 },
			{ clip = "idle", sec = 1.6, go = 0.7, was = 0.7, from = { 0.35, 0.9, 1.9 }, to = { 0.25, 0.95, 1.6 }, look = "Eye", voice = true, fov = 36 },
			{ clip = "guard", sec = 3.6, stop = 0.8, go = 0.7, was = 0.7, from = { 0.4, 0.7, 3.8 }, to = { 0.3, 0.75, 3.4 }, sound = "dodge", fov = 52, turn = 14, name = true },
		} },
	kamaitachi = { name = "鎌鼬", yomi = "かまいたち", line = "風に化けた獣", text = "霧竹の森に棲んでいた、親子の獣。\n子を失くした日から、風より速く走るようになった。", hint = "駆ける前に、尾が止まる。見切れば大きく崩れる。",
		shots = {
			{ clip = "run", sec = 1.5, from = { 2.6, 0.5, -0.5 }, to = { 2.2, 0.5, 1.5 }, back = 7, go = 3, sound = "rustle", fov = 58 },
			{ clip = "walk", sec = 2.0, from = { -1.7, 0.5, 2.4 }, to = { -1.3, 0.6, 2.0 }, go = 0.8, voice = true, fov = 44 },
			{ clip = "slash", sec = 3.7, stop = 0.75, go = 0.8, was = 0.8, from = { 0.5, 0.7, 4.0 }, to = { 0.4, 0.8, 3.6 }, sound = "swing_heavy", voice = true, fov = 54, turn = 14, name = true },
		} },
	oni = { name = "赤鬼", yomi = "あかおに", line = "約束を待ち続けた者", text = "帰ると約束した。だから、待った。\n霧の奥で、名も、姿も、忘れるほどに。", hint = "金棒が当たる寸前に見切る。膝をついたら、斬り込む。",
		shots = {
			{ clip = "idle", sec = 2.3, from = { 0.5, 0.06, 1.5 }, to = { 0.35, 0.08, 1.2 }, look = "Hips", sound = "drag", vol = 0.5, fov = 46 },
			{ clip = "walk", sec = 2.1, from = { -0.7, 0.35, 2.2 }, to = { -0.6, 0.35, 1.9 }, go = 0.7, sound = "oni_step", fov = 44 },
			{ clip = "roar", sec = 4.2, stop = 1.5, go = 0.7, was = 0.7, from = { 0.35, 0.45, 2.6 }, to = { 0.28, 0.5, 2.3 }, sound = "roar", fov = 50, turn = 14, name = true },
		} },
	-- 二章
	datara = { name = "一本だたら", yomi = "いっぽんだたら", line = "鍛冶に疲れた、一つ目一つ足", text = "鐘を直すと約束し、寺の炉で打ち続けた鍛冶。\n片目と片足は、火にくれてやった。", hint = "鎚を振り上げたら、下ろす寸前に見切る。跳んだら離れる。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.5, 0.1, 1.4 }, to = { 0.3, 0.14, 1.15 }, look = "Foot", sound = "stomp", vol = 0.5, fov = 44 },
			{ clip = "hop", sec = 1.9, from = { -1.2, 0.5, 2.4 }, to = { -0.8, 0.55, 2.0 }, go = 1.2, sound = "stomp", fov = 48 },
			{ clip = "smash", sec = 3.8, stop = 1.02, go = 1.2, was = 1.2, from = { 0.35, 0.5, 2.8 }, to = { 0.28, 0.55, 2.5 }, sound = "swing_heavy", voice = true, fov = 52, turn = 14, name = true },
		} },
	mokugyo = { name = "木魚", yomi = "もくぎょ", line = "経を覚えてしまった木", text = "十二の声に叩かれ続け、口が開いた。\n読み手が消えた後も、経の続きを探す。", hint = "鳴く前に斬る。鳴くと、経の紙が起き上がる。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { 0.8, 0.3, 2.2 }, to = { 0.6, 0.4, 1.8 }, sound = "mokugyo", fov = 42 },
			{ clip = "walk", sec = 1.6, from = { -1.8, 0.4, 2.6 }, to = { -1.3, 0.5, 2.3 }, go = 0.5, sound = "mokugyo", fov = 46 },
			{ clip = "bite", sec = 3.6, stop = 0.62, go = 0.5, was = 0.5, from = { 0.3, 0.7, 3.4 }, to = { 0.25, 0.8, 3.1 }, voice = true, fov = 46, turn = 14, name = true },
		} },
	karasu = { name = "烏天狗", yomi = "からすてんぐ", line = "鐘の音で起きる、山の番人", text = "鐘が鳴らぬ間に、寺を見張る者もいなくなった。\n杉の梢で、次の鐘を待っていた。", hint = "二度突いてくる。続けて見切る。舞い上がったら、下りてくる所を狙う。",
		shots = {
			{ clip = "dive", sec = 1.5, from = { 1.6, 0.2, 3.0 }, to = { 1.2, 0.25, 2.7 }, sound = "rustle", fov = 58 },
			{ clip = "idle", sec = 1.7, from = { -0.5, 0.9, 1.1 }, to = { -0.35, 0.95, 0.95 }, fov = 40 },
			{ clip = "stab", sec = 3.6, stop = 0.62, go = 0.4, was = 0.4, from = { 0.35, 0.6, 2.9 }, to = { 0.28, 0.7, 2.6 }, sound = "swing", voice = true, fov = 50, turn = 14, name = true },
		} },
	tengu = { name = "大天狗", yomi = "だいてんぐ", line = "ただ一人、異議を唱えた者", text = "十二人が黙った夜、一人だけ、否と言った。\nその声は名簿から消え、山の風になった。", hint = "宙へ昇ったら、板木を打つ。鐘が答えると、墜ちて隙ができる。",
		shots = {
			{ clip = "idle", sec = 2.2, from = { 0.45, 0.1, 1.5 }, to = { 0.3, 0.14, 1.2 }, look = "Hips", sound = "rustle", fov = 46 },
			{ clip = "walk", sec = 2.0, from = { -0.8, 0.4, 2.2 }, to = { -0.6, 0.45, 1.9 }, go = 0.8, sound = "oni_step", fov = 46 },
			{ clip = "roar", sec = 4.2, stop = 1.3, go = 0.8, was = 0.8, from = { 0.35, 0.4, 3.0 }, to = { 0.28, 0.45, 2.7 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	-- 三章
	kappa = { name = "河童", yomi = "かっぱ", line = "水に呼ばれた、子どもの影", text = "沈んだ村の水路に棲む。小さな足跡を残し、\n遊び相手が来ると、組みつこうとする。", hint = "張り手は三度。見切ると皿の水がこぼれ、しばらく動けない。",
		shots = {
			{ clip = "idle", sec = 1.8, from = { -0.8, 0.2, 1.6 }, to = { -0.5, 0.3, 1.3 }, sound = "splash", vol = 0.5, fov = 42 },
			{ clip = "run", sec = 1.5, from = { 2.2, 0.5, -0.4 }, to = { 1.9, 0.5, 1.5 }, back = 5, go = 2, sound = "splash", fov = 54 },
			{ clip = "palm", sec = 3.6, stop = 0.56, go = 0.5, was = 0.5, from = { 0.3, 0.7, 3.0 }, to = { 0.24, 0.8, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	dorotabo = { name = "泥田坊", yomi = "どろたぼう", line = "田を返せ、と泣く泥", text = "沈んだ田から起き上がる。指は三本。\n耕した者の名を、誰も覚えていない。", hint = "足元の泥が動いたら、そこから離れる。捕まると、足を取られる。",
		shots = {
			{ clip = "rise", sec = 2.4, from = { 0.6, 0.2, 2.2 }, to = { 0.4, 0.4, 1.9 }, look = "Hips", sound = "splash", fov = 46 },
			{ clip = "walk", sec = 1.8, from = { -1.4, 0.7, 2.5 }, to = { -1.0, 0.75, 2.2 }, go = 0.5, sound = "splash", vol = 0.5, fov = 44 },
			{ clip = "slam", sec = 3.6, stop = 0.70, go = 0.5, was = 0.5, from = { 0.3, 0.6, 3.0 }, to = { 0.24, 0.7, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	gama = { name = "大蝦蟇", yomi = "おおがま", line = "村の物を、呑み続けた腹", text = "流れてきた物は、何でも呑んだ。\n茶碗も、位牌も、戸に彫られた名も。", hint = "舌は見切れる。跳んだら、影の外へ。口を開けたら、横へ回る。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 1.0, 0.3, 1.7 }, to = { 0.75, 0.4, 1.4 }, sound = "croak", fov = 42 },
			{ clip = "hop", sec = 1.7, from = { -2.2, 0.4, 2.6 }, to = { -1.7, 0.5, 2.4 }, go = 1.2, sound = "stomp", fov = 52 },
			{ clip = "roar", sec = 4.0, stop = 1.0, go = 1.2, was = 1.2, from = { 0.4, 0.5, 3.6 }, to = { 0.3, 0.6, 3.3 }, voice = true, fov = 52, turn = 14, name = true },
		} },
	ushioni = { name = "牛鬼", yomi = "うしおに", line = "井戸の底で、待っている子", text = "名を呼ばれるのを、暗い水の中で待った。\n待つほどに、脚が増え、角が生えた。", hint = "壁を駆けたら、歌に出る場所の鈴を鳴らす。脚が止まり、墜ちる。",
		shots = {
			{ clip = "idle", sec = 2.1, from = { 0.9, 0.12, 1.9 }, to = { 0.65, 0.18, 1.5 }, look = "Hips", sound = "suzu", vol = 0.7, fov = 46 },
			{ clip = "walk", sec = 2.0, from = { -1.6, 0.5, 2.6 }, to = { -1.2, 0.55, 2.3 }, go = 0.9, sound = "oni_step", fov = 48 },
			{ clip = "roar", sec = 4.2, stop = 1.2, go = 0.9, was = 0.9, from = { 0.45, 0.4, 3.6 }, to = { 0.35, 0.45, 3.3 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	-- 四章
	momen = { name = "一反木綿", yomi = "いったんもめん", line = "織りかけのまま、捨てられた布", text = "風のない夜にも、はためく白い布。\n首に巻きついて、離れようとしない。", hint = "まっすぐ突っ込んでくる時が、見切り時。巻きつかれたら、動けない。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { -1.0, 0.7, 2.2 }, to = { -0.7, 0.8, 1.9 }, sound = "rustle", fov = 42 },
			{ clip = "fly", sec = 1.6, from = { 1.8, 0.5, 2.0 }, to = { 1.4, 0.6, 1.9 }, go = 0.7, sound = "rustle", fov = 48 },
			{ clip = "whip", sec = 3.6, stop = 0.62, go = 0.7, was = 0.7, from = { 0.4, 0.7, 3.2 }, to = { 0.3, 0.8, 2.9 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	ningyo = { name = "糸繰り人形", yomi = "いとくりにんぎょう", line = "織り手のいなくなった家の、手伝い", text = "梁から垂れた糸で、動いている。\n倒しても、糸があるうちは、また立つ。", hint = "倒れたら、すぐにもう一度斬る。糸ごと断てば、二度と立たない。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.7, 0.8, 1.6 }, to = { 0.5, 0.85, 1.3 }, sound = "creak", fov = 42 },
			{ clip = "run", sec = 1.4, from = { -1.8, 0.4, 2.2 }, to = { -1.3, 0.5, 2.0 }, go = 0.8, sound = "creak", fov = 50 },
			{ clip = "spin", sec = 3.6, stop = 0.86, go = 0.8, was = 0.8, from = { 0.3, 0.7, 3.0 }, to = { 0.24, 0.75, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	tsuchigumo = { name = "土蜘蛛", yomi = "つちぐも", line = "繭の蔵の、床の下にいたもの", text = "土に潜り、足音だけを頼りに狩る。\n腹の中は、古い織物の切れ端で、いっぱいだ。", hint = "潜ったら、盛り上がる土から離れる。這い出た直後が、いちばん脆い。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.9, 0.2, 2.0 }, to = { 0.7, 0.25, 1.7 }, sound = "stomp", vol = 0.5, fov = 44 },
			{ clip = "walk", sec = 1.9, from = { -1.8, 0.35, 2.4 }, to = { -1.4, 0.4, 2.1 }, go = 0.8, sound = "oni_step", fov = 48 },
			{ clip = "roar", sec = 4.0, stop = 1.1, go = 0.8, was = 0.8, from = { 0.5, 0.35, 3.4 }, to = { 0.4, 0.4, 3.1 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	shishi = { name = "大獅子", yomi = "おおじし", line = "正月の山に下りる、祭りの獣", text = "厄を噛んで食らうという、山ほどの獅子。\n一年ぶんの厄で腹がふくれると、朝日の前で暴れ出す。", hint = "脚を斬り続けて、体勢を崩す。倒れて下りてきた顔には、深く傷が入る。口に光が集まったら、横へ走るか、懐へ。",
		shots = {
			{ clip = "idle", sec = 2.3, from = { 0.55, 0.10, 1.35 }, to = { 0.42, 0.14, 1.15 }, look = "Chest", sound = "suzu", vol = 0.7, fov = 50 },
			{ clip = "walk", sec = 2.0, from = { -1.1, 0.12, 1.7 }, to = { -0.9, 0.16, 1.5 }, go = 0.35, sound = "oni_step", fov = 54 },
			{ clip = "roar", sec = 4.6, stop = 1.5, go = 0.35, was = 0.35, from = { 0.35, 0.16, 2.3 }, to = { 0.28, 0.2, 2.1 }, voice = true, fov = 58, turn = 12, name = true },
		} },
	jorogumo = { name = "絡新婦", yomi = "じょろうぐも", line = "鶴の袖を、離さない織り手", text = "天井いっぱいの糸を、一人で織った。\n何を待って織り続けるのか、自分でも、もう分からない。", hint = "天井から三つ下りたら、糸の無い一つを斬る。それが、本物だ。",
		shots = {
			{ clip = "idle", sec = 2.2, from = { 0.8, 0.7, 1.9 }, to = { 0.55, 0.8, 1.5 }, look = "Head", sound = "rustle", vol = 0.6, fov = 42 },
			{ clip = "walk", sec = 2.0, from = { -1.8, 0.25, 2.6 }, to = { -1.4, 0.3, 2.3 }, go = 0.9, sound = "oni_step", fov = 50 },
			{ clip = "roar", sec = 4.4, stop = 1.3, go = 0.9, was = 0.9, from = { 0.5, 0.4, 3.8 }, to = { 0.38, 0.45, 3.4 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	nunobito = { name = "布人", yomi = "ぬのびと", line = "顔も名も、巻かれてしまった者", text = "裏の里に、大勢いる。顔を、墨の染みた布で巻かれている。\n誰かに似ている気がするが、誰も、思い出せない。", hint = "腕を伸ばしてきたら、掴まれる前に見切る。囲まれないように、下がりながら斬る。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.8, 0.85, 1.7 }, to = { 0.55, 0.9, 1.4 }, sound = "rustle", fov = 42 },
			{ clip = "walk", sec = 1.6, from = { -1.8, 0.5, 2.2 }, to = { -1.3, 0.6, 2.0 }, go = 0.5, sound = "rustle", fov = 48 },
			{ clip = "grab", sec = 3.6, stop = 0.86, go = 0.5, was = 0.5, from = { 0.4, 0.75, 3.0 }, to = { 0.3, 0.8, 2.7 }, voice = true, fov = 46, turn = 14, name = true },
		} },
	teshoji = { name = "手障子", yomi = "てしょうじ", line = "破れ目から、手だけが帰ってくる", text = "閉めきられた座敷の、障子が化けたもの。\n外へ出ようとした手の数だけ、腕がある。", hint = "手を大きく引いたら、まっすぐ伸びてくる。横へ避けて、桟を斬る。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.9, 0.6, 1.9 }, to = { 0.6, 0.7, 1.6 }, sound = "creak", fov = 42 },
			{ clip = "walk", sec = 1.5, from = { -1.8, 0.4, 2.2 }, to = { -1.3, 0.5, 2.0 }, go = 0.6, sound = "creak", fov = 48 },
			{ clip = "reach", sec = 3.6, stop = 0.95, go = 0.6, was = 0.6, from = { 0.5, 0.65, 3.1 }, to = { 0.4, 0.7, 2.8 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	yanushi = { name = "家主", yomi = "やぬし", line = "家を、背負ったまま歩く者", text = "名の無い家の、主。家が潰れても、離れなかった。\n客が来るたび、膳を、一つずつ増やしている。", hint = "足を踏み鳴らすと、床に波が走る。跳ぶか、離れる。腕を振り終えた時が、斬り時。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.8, 0.4, 1.9 }, to = { 0.6, 0.45, 1.6 }, sound = "creak", vol = 0.8, fov = 44 },
			{ clip = "walk", sec = 1.9, from = { -1.8, 0.3, 2.4 }, to = { -1.4, 0.35, 2.1 }, go = 0.6, sound = "oni_step", fov = 48 },
			{ clip = "roar", sec = 4.0, stop = 1.7, go = 0.6, was = 0.6, from = { 0.5, 0.35, 3.2 }, to = { 0.4, 0.4, 2.9 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	gashadokuro = { name = "がしゃどくろ", yomi = "がしゃどくろ", line = "名を書かれなかった、大勢", text = "里の下に、名も残さず埋められた人々。\n集まって、一つになって、まだ、名を呼ばれるのを待っている。", hint = "灯りが消えたら、動かない。動いた者の所へ、手が落ちる。じっと耐えれば、大きな隙ができる。",
		shots = {
			{ clip = "rise", sec = 3.4, from = { 0.9, 0.3, 2.6 }, to = { 0.6, 0.4, 2.3 }, sound = "slam", vol = 0.7, fov = 50 },
			{ clip = "roar", sec = 4.2, stop = 1.8, from = { 0.45, 0.35, 3.2 }, to = { 0.35, 0.4, 2.9 }, voice = true, fov = 56, turn = 12, name = true },
		} },
	funayurei = { name = "船幽霊", yomi = "ふなゆうれい", line = "底の無い柄杓で、水を汲む者", text = "沖で待たされたまま、岸を忘れた。\n舟を沈めたいのではない。だれかに、乗って来てほしいだけだ。", hint = "柄杓を低く沈めたら、水が三筋に飛んでくる。筋の間を抜けて、懐へ。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.8, 0.85, 1.7 }, to = { 0.55, 0.9, 1.4 }, sound = "splash", vol = 0.4, fov = 42 },
			{ clip = "run", sec = 1.6, from = { -1.8, 0.5, 2.2 }, to = { -1.3, 0.6, 2.0 }, go = 0.6, sound = "rustle", fov = 48 },
			{ clip = "scoop", sec = 3.6, stop = 1.16, go = 0.6, was = 0.6, from = { 0.4, 0.7, 3.0 }, to = { 0.3, 0.75, 2.7 }, voice = true, fov = 46, turn = 14, name = true },
		} },
	bakegani = { name = "化け蟹", yomi = "ばけがに", line = "誰かの顔を、背負っていた甲羅", text = "浜に流れ着いた物を、何でも食らって大きくなった。\n殻のひびは、だれかが金で継いだ跡だ。", hint = "殻に籠もったら、溜め斬りで割る。大きいハサミは片方だけ。反対の側へ回る。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.9, 0.4, 1.9 }, to = { 0.6, 0.5, 1.6 }, sound = "creak", vol = 0.6, fov = 42 },
			{ clip = "walk", sec = 1.6, from = { -1.8, 0.35, 2.3 }, to = { -1.4, 0.4, 2.1 }, go = 0.6, sound = "step_wood", fov = 48 },
			{ clip = "slam", sec = 3.6, stop = 0.88, go = 0.6, was = 0.6, from = { 0.45, 0.45, 3.1 }, to = { 0.35, 0.5, 2.8 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	isonade = { name = "磯撫で", yomi = "いそなで", line = "尾の針で、浜を撫でていくもの", text = "舟べりを撫でるように、人をさらう。\n尾の針は、名を書き残した家の数だけ、増えたという。", hint = "尾を引いたら、まわり全部を薙ぐ。離れるか、見切る。噛みついた後の横腹が、いちばん柔らかい。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.9, 0.2, 2.0 }, to = { 0.7, 0.25, 1.7 }, sound = "splash", vol = 0.5, fov = 44 },
			{ clip = "swipe", sec = 2.0, from = { -1.8, 0.45, 2.6 }, to = { -1.5, 0.5, 2.4 }, sound = "swing_heavy", fov = 50 },
			{ clip = "roar", sec = 4.0, stop = 1.2, from = { 0.5, 0.3, 3.2 }, to = { 0.4, 0.35, 2.9 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	umibozu = { name = "海坊主", yomi = "うみぼうず", line = "帰る灯を、抱いたまま", text = "帰らなかった舟の、みんなの影。口が無いから、呼べない。\n胸の灯籠の火だけは、一度も、消していない。", hint = "灯台の光が当たる間だけ、刃が通る。足元に渦が見えたら離れ、津波は横へ走って抜ける。",
		shots = {
			{ clip = "rise", sec = 3.9, from = { 0.9, 0.2, 2.7 }, to = { 0.6, 0.3, 2.4 }, sound = "splash", vol = 1, fov = 50 },
			{ clip = "roar", sec = 4.2, stop = 1.7, from = { 0.45, 0.25, 3.3 }, to = { 0.35, 0.3, 3.0 }, voice = true, fov = 56, turn = 12, name = true },
		} },
	-- 八章。登場の映像の下見は tools/shots_look.py
	akaname = { name = "垢嘗め", yomi = "あかなめ", line = "誰もいない湯殿の、最後の客", text = "人の寝静まった湯殿に来て、残った垢を嘗めていく。\nきれいにすれば、来なくなる。来なくなると、少しさびしい。", hint = "濡れた床を滑って、背中へ回る。湯桶を割ると床が乾き、しばらく滑れない。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { -0.67, 0.5, 1.41 }, to = { -0.44, 0.6, 1.18 }, sound = "water", vol = 0.4, fov = 42 },
			{ clip = "slide", sec = 1.7, from = { 1.26, 0.4, 2.07 }, to = { 0.96, 0.5, 1.85 }, sound = "splash", vol = 0.6, fov = 50 },
			{ clip = "lick", sec = 3.6, stop = 0.5, from = { 0.33, 0.6, 2.15 }, to = { 0.26, 0.7, 1.92 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	tenko = { name = "点呼", yomi = "てんこ", line = "返事を、待っている", text = "焼けた出席簿の頁、割れた黒板、教室の電灯。\n呼ばれなくなった名を、一人ずつ、呼び続けている。\n返事をしてもらえた名は、静かに、消えていく。", hint = "人の名を呼んだら、返事をすると静まる。\n自分の名には、返事をしてはいけない。",
		shots = {
			{ clip = "rise", sec = 2.6, from = { 0.8, 0.3, 2.6 }, to = { 0.6, 0.5, 2.2 }, sound = "rustle", vol = 0.6, fov = 46 },
			{ clip = "yobu", sec = 3.6, from = { 0.5, 0.5, 2.6 }, to = { 0.34, 0.62, 1.9 }, voice = true, fov = 46, turn = 14, name = true },
		} },
	kageboshi = { name = "影法師", yomi = "かげぼうし", line = "写っていない人を、探している", text = "学校の写真室に、忘れられていた、三本足の写真機。\n撮った人の影だけが、中に残って、出られなくなった。", hint = "皿を高く上げたら、閃光の合図。目の前から外れるか、光る時に見切る。\n蛇腹を縮めたら、まっすぐ突いてくる。",
		shots = {
			{ clip = "rise", sec = 2.3, from = { 0.9, 0.4, 2.5 }, to = { 0.6, 0.5, 2.1 }, sound = "creak", vol = 0.6, fov = 48 },
			{ clip = "idle", sec = 3.4, from = { 0.42, 0.62, 2.2 }, to = { 0.30, 0.68, 1.7 }, voice = true, fov = 46, turn = 14, name = true },
		} },
	uwabaki = { name = "上履き", yomi = "うわばき", line = "片方を、探して走る", text = "片方だけ、残された上履き。\nもう片方を探して、夜の廊下を、ぱたぱたと走っている。", hint = "左と右を、続けて祓うと、揃って静かになる。\n跳ね上がったら、真上から踏みつける合図。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { 1.5, 0.9, 2.6 }, to = { 1.0, 0.8, 2.1 }, sound = "step_wood", vol = 0.6, fov = 44 },
			{ clip = "run", sec = 3.4, from = { 0.7, 0.9, 3.4 }, to = { 0.5, 0.9, 2.8 }, voice = true, fov = 46, turn = 14, name = true },
		} },
	tobibako = { name = "跳び箱", yomi = "とびばこ", line = "一段足りないまま、跳ばれ続けた", text = "用具置き場で、段の足りない、古い跳び箱。\nだれも見ていない夜にだけ、一段ずつ、自分を高くしていく。", hint = "飛ばした段が床に残ったら、二つとも斬る。元へ戻れずに、崩れる。\n七段まで戻ると、上から落ちてくる。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 1.0, 0.4, 2.6 }, to = { 0.7, 0.5, 2.3 }, sound = "creak", vol = 0.7, fov = 48 },
			{ clip = "tsubushi", sec = 3.8, from = { 0.6, 0.35, 3.0 }, to = { 0.45, 0.45, 2.7 }, voice = true, fov = 52, turn = 14, name = true },
		} },
	onpumushi = { name = "音符の虫", yomi = "おんぷのむし", line = "弾かれない音が、並んで走る", text = "弾かれないまま、譜面に残った音。\n丸まって、音符のふりをしている。人が通ると起きて、一列に並んで走り出す。", hint = "先頭を祓うと、後ろの虫が、つまずいて止まる。\n七匹つながった、大きな曲は、端から祓う。真ん中を斬ると、二つに分かれて怒る。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { 1.5, 0.9, 2.6 }, to = { 1.0, 0.8, 2.1 }, sound = "suzu", vol = 0.35, fov = 44 },
			{ clip = "run", sec = 3.4, from = { 0.7, 0.9, 3.4 }, to = { 0.5, 0.9, 2.8 }, voice = true, fov = 46, turn = 14, name = true },
		} },
	yopiano = { name = "夜鳴き", yomi = "よなき", line = "最後の一節を、思い出せない", text = "弾く人のいない、古いピアノ。\n同じ曲を、夜ごとに弾き、いつも同じ所で止まる。続きを知る人を、待っている。", hint = "床に残った五つの鍵を、覚えた順に踏むと、唄が流れて、足が止まる。\n半分まで弱ると、曲は途切れる。止まった所から、続きを踏む。",
		shots = {
			{ clip = "rise", sec = 2.8, from = { 1.2, 0.4, 3.0 }, to = { 0.9, 0.5, 2.6 }, sound = "creak", vol = 0.9, fov = 50 },
			{ clip = "futa", sec = 3.8, from = { 0.7, 0.45, 3.1 }, to = { 0.5, 0.55, 2.7 }, voice = true, fov = 52, turn = 14, name = true },
		} },
	dankazoe = { name = "段数え", yomi = "だんかぞえ", line = "一人足りない、数を数える", text = "屋上へ続く、十三枚の段板が、つながって出来た、長い体。\n大勢の子の声で、数え続けている。いつも、十二で、足りなくなる。", hint = "数え始めたら、光っている段を斬ると、数え直しになって止まる。\n弱ると、声は数を飛ばす。光った段の数だけが、本当の数。",
		shots = {
			{ clip = "rise", sec = 2.6, from = { 1.3, 0.4, 3.0 }, to = { 1.0, 0.5, 2.6 }, sound = "creak", vol = 0.9, fov = 50 },
			{ clip = "kazoe", sec = 4.2, from = { 0.8, 0.5, 3.2 }, to = { 0.6, 0.6, 2.8 }, voice = true, fov = 52, turn = 14, name = true },
		} },
	yotsuashi = { name = "四つ脚", yomi = "よつあし", line = "片づけられた、誰かの席", text = "使う子のいなくなった机と椅子が、寄り集まって獣の形になった。\n座ってほしくて、追いかけてくる。", hint = "低く縮んだら、跳んで噛む合図。横へかわすか、口が閉じる時に見切る。",
		shots = {
			{ clip = "rise", sec = 2.3, from = { 0.9, 0.4, 2.3 }, to = { 0.6, 0.5, 2.0 }, sound = "wood", vol = 0.6, fov = 48 },
			{ clip = "tobi", sec = 3.4, stop = 0.62, from = { 0.42, 0.45, 2.4 }, to = { 0.34, 0.5, 2.1 }, voice = true, fov = 50, turn = 14, name = true },
		} },
	bakedanuki = { name = "化け狸", yomi = "ばけだぬき", line = "化けてでも、守りたかった宿", text = "湯治宿に住み着いた、古い狸。\n名を失くした客が、これ以上消えないように、表の戸を閉めていた。", hint = "茶釜が三つに増えたら、湯気の出ていない物が本物。腹を打つ音の輪は、離れてかわす。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.67, 0.35, 1.48 }, to = { 0.44, 0.45, 1.26 }, sound = "rustle", vol = 0.6, fov = 44 },
			{ clip = "kasa", sec = 2.0, from = { -1.18, 0.5, 2.0 }, to = { -0.96, 0.55, 1.78 }, sound = "swing_heavy", vol = 0.7, fov = 50 },
			{ clip = "hara", sec = 4.0, stop = 1.66, from = { 0.33, 0.4, 2.22 }, to = { 0.26, 0.45, 2.0 }, voice = true, fov = 50, turn = 14, name = true },
		} },
	ungaikyo = { name = "雲外鏡", yomi = "うんがいきょう", line = "見た物を、少しだけ違えて返す鏡", text = "百年、人の顔を映し続けた鏡。\n映した相手になりすますが、見えない所まで、知りすぎている。", hint = "直前に見せた技を返す。弱い技を見せておいて、溜め斬りで割る。",
		shots = {
			{ clip = "rise", sec = 2.1, from = { -0.59, 0.5, 1.63 }, to = { -0.37, 0.6, 1.41 }, sound = "wind_low", vol = 0.6, fov = 46 },
			{ clip = "naguri", sec = 1.8, from = { 1.18, 0.5, 2.0 }, to = { 0.96, 0.6, 1.78 }, sound = "rustle", fov = 50 },
			{ clip = "hikari", sec = 4.0, stop = 1.3, from = { 0.3, 0.55, 2.22 }, to = { 0.22, 0.6, 2.0 }, voice = true, fov = 50, turn = 14, name = true },
		} },
	nue = { name = "鵺", yomi = "ぬえ", line = "三人ぶんの、行き場のない声", text = "猿の腕、虎の体、蛇の尾。\n別々の年に名を失くした三人が、湯けむりの中で、ひとつに混ざった。\nどの動きにも、誰かの癖が、残っている。", hint = "左の腕の薙ぎは澪、湯を避ける跳びは源次、低い払いはおたま。動きを見て、名を呼ぶ。外すと、雷が落ちる。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.59, 0.5, 1.63 }, to = { 0.41, 0.6, 1.41 }, sound = "water", vol = 0.5, fov = 44 },
			{ clip = "haku", sec = 2.0, from = { -1.48, 0.4, 2.15 }, to = { -1.18, 0.5, 1.92 }, sound = "swing_heavy", fov = 52 },
			{ clip = "roar", sec = 4.4, stop = 1.7, from = { 0.37, 0.3, 2.52 }, to = { 0.3, 0.35, 2.29 }, voice = true, fov = 54, turn = 12, name = true },
		} },
	chochin = { name = "提灯お化け", yomi = "ちょうちんおばけ", line = "軒に戻れなくなった、灯り", text = "花街の、軒から落ちた提灯。\n灯の無い夜がこわくて、人の灯を、喰いに来る。", hint = "口の奥が明るくなったら、火を吐く。横へ回って斬る。",
		shots = {
			{ clip = "idle", sec = 1.9, from = { 0.9, 0.5, 2.0 }, to = { 0.6, 0.6, 1.7 }, sound = "rustle", fov = 42 },
			{ clip = "fly", sec = 1.5, from = { -1.8, 0.5, 2.2 }, to = { -1.3, 0.6, 2.0 }, go = 0.7, sound = "rustle", fov = 48 },
			{ clip = "spit", sec = 3.6, stop = 1.15, go = 0.7, was = 0.7, from = { 0.5, 0.6, 3.0 }, to = { 0.4, 0.65, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	shamisen = { name = "三味長老", yomi = "しゃみちょうろう", line = "弾き手を失くした、古い三味線", text = "長く弾かれた三味線が、年をとったもの。\n終わりの曲を、もう一度だけ、聴かせたがる。", hint = "撥を高く上げたら、まわりに音の輪が広がる。離れるか、見切る。",
		shots = {
			{ clip = "idle", sec = 2.0, from = { 0.8, 0.8, 1.8 }, to = { 0.55, 0.85, 1.5 }, sound = "sham1", fov = 42 },
			{ clip = "run", sec = 1.4, from = { -1.8, 0.4, 2.2 }, to = { -1.3, 0.5, 2.0 }, go = 0.8, sound = "creak", fov = 50 },
			{ clip = "chord", sec = 3.6, stop = 0.92, go = 0.8, was = 0.8, from = { 0.35, 0.7, 3.0 }, to = { 0.28, 0.75, 2.7 }, voice = true, fov = 48, turn = 14, name = true },
		} },
	oboro = { name = "朧車", yomi = "おぼろぐるま", line = "迎えの客を、乗せそびれた牛車", text = "花街へ、客を迎えに来た車。\n待つうちに火がつき、いまも、乗る者を探している。", hint = "車輪に火が付いたら、まっすぐ突っ込んでくる。横へ避けて、止まった所を斬る。",
		shots = {
			{ clip = "idle", sec = 2.1, from = { 0.8, 0.3, 1.9 }, to = { 0.6, 0.35, 1.6 }, sound = "creak", vol = 0.8, fov = 44 },
			{ clip = "walk", sec = 1.9, from = { -1.8, 0.3, 2.4 }, to = { -1.4, 0.35, 2.1 }, go = 0.8, sound = "oni_step", fov = 48 },
			{ clip = "roar", sec = 4.0, stop = 1.2, go = 0.8, was = 0.8, from = { 0.5, 0.35, 3.3 }, to = { 0.4, 0.4, 3.0 }, voice = true, fov = 54, turn = 14, name = true },
		} },
	honeonna = { name = "骨女", yomi = "ほねおんな", line = "雪の中で、弾き続ける女", text = "迎えの来ない冬を、一人で弾き続けた。\n打掛の下は、もう、骨だけになっている。", hint = "姿を消したら、雪に付く足あとと、三味線の音を追う。打掛が裂けた時が、斬り時。",
		shots = {
			{ clip = "idle", sec = 2.3, from = { 0.8, 0.7, 1.9 }, to = { 0.55, 0.8, 1.5 }, look = "Head", sound = "sham2", vol = 0.8, fov = 42 },
			{ clip = "walk", sec = 2.0, from = { -1.8, 0.25, 2.6 }, to = { -1.4, 0.3, 2.3 }, go = 0.9, sound = "step_snow", fov = 50 },
			{ clip = "roar", sec = 4.4, stop = 1.3, go = 0.9, was = 0.9, from = { 0.5, 0.4, 3.8 }, to = { 0.38, 0.45, 3.4 }, voice = true, fov = 54, turn = 14, name = true },
		} },
} :: { [string]: any }
return Y
