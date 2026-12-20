--!strict
-- 音。Creator Store の人気順（いちばん使われている順）から、女の子向けの かわいい曲・音を えらんだもの。
-- BGM は場面ごとに 2曲まで用意して、1曲おわると つぎの曲へ（あきないように）。
-- 既存ゲームの音を切り取ったもの（名前に他ゲーム名がある音）は使わない。
return {
	Bgm = {
		-- ロビー：やさしい かわいい ポップ
		lobby = {
			{ id = "rbxassetid://138980610882909", vol = 0.32 }, -- Candy Moonlight / Strawberry Muu
			{ id = "rbxassetid://97910256857040", vol = 0.32 }, -- Strawberry Milkshake / PAPERWIZ
		},
		-- バトル：アップテンポの 魔法少女ソング
		battle = {
			{ id = "rbxassetid://119278291429899", vol = 0.28 }, -- Magical Girl Mode / Nekomii
			{ id = "rbxassetid://140175169828824", vol = 0.28 }, -- Kawaii Future Pop / Love Sleep Repeat
		},
		-- ガチャ：わくわくする フューチャーベース
		gacha = {
			{ id = "rbxassetid://125483906509024", vol = 0.3 }, -- Kawaii Future Bass Music
		},
		-- けっか発表
		results = {
			{ id = "rbxassetid://113848651821914", vol = 0.3 }, -- Doki Love / QTB RaDiO
		},
	},
	Sfx = {
		shot = { id = "rbxassetid://117011707307950", vol = 0.3, speed = 1.35 }, -- Glitter Sparkle Magic
		hit = { id = "rbxassetid://9126073001", vol = 0.5, speed = 1.2 }, -- Sparkle Ding (ProSoundEffects)
		pop = { id = "rbxassetid://134383970285022", vol = 0.75, speed = 1 }, -- Cute pop sound
		click = { id = "rbxassetid://15675055424", vol = 0.4, speed = 1.4 }, -- Roblox UI Cute Pop
		coin = { id = "rbxassetid://135483737426662", vol = 0.55, speed = 1 }, -- Coin Collect
		reload = { id = "rbxassetid://9116394545", vol = 0.35, speed = 1.3 }, -- Magic Glows chime (ProSoundEffects)
		gacha = { id = "rbxassetid://1837272652", vol = 0.55, speed = 1 }, -- Magic Wand (APM)
		crack = { id = "rbxassetid://120214050697813", vol = 0.7, speed = 1 }, -- Magic Sparkle
		legend = { id = "rbxassetid://9119447936", vol = 0.7, speed = 1 }, -- Sparkle Bell Tree (ProSoundEffects)
		fanfare = { id = "rbxassetid://1844584907", vol = 0.6, speed = 1 }, -- Glamour Fanfare (APM)
		newitem = { id = "rbxassetid://105193542038988", vol = 0.6, speed = 1 }, -- Cute level up
		win = { id = "rbxassetid://1844584698", vol = 0.6, speed = 1 }, -- Winner (APM)
		countdown = { id = "rbxassetid://9126076030", vol = 0.4, speed = 1 },
		ready = { id = "rbxassetid://72113358333237", vol = 0.6, speed = 1 }, -- 奥義ゲージ満タン
		special = { id = "rbxassetid://126941244422484", vol = 0.6, speed = 1 }, -- Magic WHOOSH
		boom = { id = "rbxassetid://122258480286280", vol = 0.55, speed = 1.1 }, -- big magic explosion
		shield = { id = "rbxassetid://135542215299934", vol = 0.6, speed = 1 }, -- Magic shield
		stamp = { id = "rbxassetid://106984966606682", vol = 0.55, speed = 1.1 }, -- Cartoon Pop（ぽんっ）
		shutter = { id = "rbxassetid://17208312548", vol = 0.6, speed = 1 }, -- Roblox GUI Camera Shutter
		notice = { id = "rbxassetid://99980076888596", vol = 0.45, speed = 1 }, -- positive jingle chime
		equip = { id = "rbxassetid://135968996204345", vol = 0.55, speed = 1 }, -- sparkle magic
	},
}
