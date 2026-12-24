--!strict
-- 音（Creator Store から えらんだもの）
return {
	Bgm = {
		lobby = { id = "rbxassetid://121330102065632", vol = 0.25 }, -- Legendary Hero Rise / GØDA
		battle = { id = "rbxassetid://1837301451", vol = 0.25 }, -- Epic Battle Simulator (APM)
		battle2 = { id = "rbxassetid://122427267270008", vol = 0.25 }, -- Last Stand (Epic Rock Battle Music)
		club = { id = "rbxassetid://1837110694", vol = 0.4 }, -- Skyhook / Bibliotheque (APM)：クラブタイム
		results = { id = "rbxassetid://1836473398", vol = 0.4 }, -- Victory Fanfare Sting (APM)
	},
	-- オープニング（{ id, 音量, 速さ }）。voice … 英語の 声を 1本に まとめた もの（下の Voice が 何秒から 何秒か）
	Intro = {
		voice = { "rbxassetid://107133866277648", 1, 1 },
		score = { "rbxassetid://1839638772", 0.3, 1 }, -- Escape From Darkness Suspense (APM)
		escape = { "rbxassetid://1839391281", 0.38, 1 }, -- Epic Adventure Trailer (APM)
		hum = { "rbxassetid://9114245063", 0.22, 0.8 }, -- Electric Hum 1（ここから 下は Pro Sound Effects）
		bubbles = { "rbxassetid://9120311209", 0.3, 0.8 },
		alarm = { "rbxassetid://9119661709", 0.2, 1 }, -- Submarine Alarm
		laugh = { "rbxassetid://9116452672", 0.55, 0.74 }, -- Male Laugh 3（低く）
		roar = { "rbxassetid://9116292585", 0.75, 0.9 }, -- Lion Roar Beast Snarl
		growl = { "rbxassetid://9120788662", 0.55, 0.85 }, -- Wolf Growl 7
		flame = { "rbxassetid://9114463208", 0.8, 0.9 }, -- Flame Licks 7
		rip = { "rbxassetid://9116667677", 0.6, 1 }, -- Metal Hull Rips 2
		robots = { "rbxassetid://9118475185", 0.35, 1.5 }, -- Robots Footsteps Group
		stomp = { "rbxassetid://9118240078", 0.8, 0.85 }, -- Robot Footsteps Large Metal Clunks
	},
	Voice = {
		nar = { 0, 6.1 }, doc1 = { 6.5, 10.77 }, doc2 = { 11.17, 14.87 }, pick = { 15.27, 17.17 }, pa = { 17.57, 21.86 },
		beast = { 22.26, 25.41 }, flame = { 25.81, 29.31 }, magnet = { 29.71, 33.6 },
		p_beast = { 34, 35.04 }, p_flame = { 35.44, 36.77 }, p_magnet = { 37.17, 39.37 },
	},
	Sfx = {
		swing = { id = "rbxassetid://135315310485417", vol = 0.45, speed = 1.1 }, -- sword swing whoosh
		punchSwing = { id = "rbxassetid://132176641904643", vol = 0.45, speed = 1 }, -- Punch Swing
		hit = { id = "rbxassetid://109316755832781", vol = 0.6, speed = 1 }, -- Punch hit
		heavy = { id = "rbxassetid://114303603199822", vol = 0.75, speed = 1 }, -- Metal Bat Hit（ホームラン）
		fire = { id = "rbxassetid://121306762149693", vol = 0.5, speed = 1 }, -- fireball launch
		fireHit = { id = "rbxassetid://95159852336780", vol = 0.55, speed = 1 }, -- Fireball Hit
		magnet = { id = "rbxassetid://126941244422484", vol = 0.45, speed = 1.3 }, -- Magic WHOOSH
		ko = { id = "rbxassetid://134947109312227", vol = 0.8, speed = 1 }, -- Firework explosion
		boom = { id = "rbxassetid://9120769331", vol = 0.6, speed = 1 }, -- Sonic Boom Low End Impact (ProSoundEffects)
		cheer = { id = "rbxassetid://117750774203463", vol = 0.45, speed = 1 }, -- crowd cheering
		jump = { id = "rbxassetid://12222200", vol = 0.3, speed = 1.3 }, -- swoosh (Roblox)
		countdown = { id = "rbxassetid://9126076030", vol = 0.5, speed = 1 },
		zap = { id = "rbxassetid://9114277402", vol = 0.45, speed = 1 }, -- Electric Zaps 6 (Pro Sound Effects)
		bigBoom = { id = "rbxassetid://9126102254", vol = 0.7, speed = 1 }, -- Time Warp Big Explosion (Pro Sound Effects)
		charge = { id = "rbxassetid://130114397986399", vol = 0.55, speed = 1.6 }, -- Charging Power Up
		claw = { id = "rbxassetid://99313095843558", vol = 0.5, speed = 1 }, -- Claw slash
		click = { id = "rbxassetid://15675055424", vol = 0.4, speed = 1.2 }, -- Roblox UI pop
		pop = { id = "rbxassetid://134383970285022", vol = 0.6, speed = 1 }, -- Cute pop sound（スライムが はじける）
		coin = { id = "rbxassetid://135483737426662", vol = 0.45, speed = 1 }, -- Coin Collect
		-- ひよこさん（声は じぶんで つくった もの、ほかは Pro Sound Effects）
		quack = { id = "rbxassetid://95840795796170", vol = 0.5, speed = 1.15 }, -- クワッ
		quack2 = { id = "rbxassetid://95020247543385", vol = 0.55, speed = 1.1 }, -- クワックワッ
		piyo = { id = "rbxassetid://75550287266492", vol = 0.35, speed = 1 }, -- ピヨピヨ
		cluck = { id = "rbxassetid://107916144727502", vol = 0.5, speed = 1.05 }, -- コッコッコッ
		crow = { id = "rbxassetid://134384511713993", vol = 0.7, speed = 1 }, -- コケコッコー
		splash = { id = "rbxassetid://9125703162", vol = 0.55, speed = 1.1 }, -- Mud Puddle Splash Shallow
		bigSplash = { id = "rbxassetid://9120585252", vol = 0.7, speed = 1.15 }, -- Water Splash Big Dive In 1
		slap = { id = "rbxassetid://9120497521", vol = 0.6, speed = 1.25 }, -- Water Balloon Slap 4
		squeak = { id = "rbxassetid://9125994570", vol = 0.4, speed = 1.2 }, -- Squeeze Toy Squeaky
		egg = { id = "rbxassetid://9113959343", vol = 0.8, speed = 1 }, -- Crack Egg Crunchy 11
		-- おにぎり（じぶんで つくった 音）
		geta = { id = "rbxassetid://75417583117393", vol = 0.6, speed = 1 }, -- げた「カランッ」
		sizzle = { id = "rbxassetid://132597073324116", vol = 0.5, speed = 1 }, -- 炭火「ジューッ」
		mochi = { id = "rbxassetid://86817573927102", vol = 0.65, speed = 1 }, -- ごはん「ぺちっ」
		glass = { id = "rbxassetid://9114592509", vol = 0.6, speed = 1.1 }, -- Glass Breaks 5 (Pro Sound Effects)（変身が とける）
	},
}
