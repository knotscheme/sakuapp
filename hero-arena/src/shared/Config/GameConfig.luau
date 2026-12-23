--!strict
-- ゲーム全体の 数字。調整は ここだけで できるように まとめる。
local GameConfig = {}

GameConfig.Title = "ミュータント・ブロウル"
GameConfig.TitleEn = "MUTANT BRAWL"

-- うごき（クライアントが じぶんのキャラに 使う。サーバーは チェックに 使う）
GameConfig.Move = {
	WalkSpeed = 24,
	AttackWalkSpeed = 5, -- こうげき中の あるく速さ
	JumpPower = 62,
	DoubleJump = 58, -- 2段ジャンプの 上むき速度
	MaxAirJumps = 1,
	FastFall = 70, -- 下を おすと この速さで おちる
	HitstunDrag = 1.6, -- 吹っとび中の 横の へり方（1秒あたり）
	MaxSpeed = 300, -- これより 速い うごきは おさえる（画面の がわ）
	-- いちの チェック（サーバー）：この 速さで たまる「動いて いい 長さ」より 遠くへ とんだら もとの いちへ もどす。
	-- わざ・吹っとびの ぶんは べつに 足す。下へ おちるのは しらべない
	SlowMul = 0.55, -- 時間を おそく された とき（クロノの わざ）の あるく速さ
	Check = { Rate = 110, Cap = 90, Grace = 1.5 },
	-- ダッシュ：おなじ むきに 2回 はじく（キーボードは 2回 おす）。スタミナを つかう
	Dash = {
		Mul = 1.75, -- あるく速さの 何倍
		Window = 0.3, -- 2回めの はじきまでの 時間
		Max = 100,
		Start = 12, -- はじめる ときに へる
		Drain = 42, -- 1秒あたり へる
		Regen = 34, -- 1秒あたり もどる
		RegenDelay = 0.5, -- ダッシュを やめてから もどりはじめるまで
		MinStart = 20, -- これより 少ないと はじめられない
		Recover = 40, -- 0に なったら ここまで もどるまで つかえない（へとへと）
	},
}

-- 当たりの 体（カプセル）
GameConfig.Body = {
	Radius = 1.4,
	Low = 2.6, -- 腰から 足まで
	High = 2.2, -- 腰から 頭まで
}

-- 吹っとびの 式（オリジナル）
-- 速さ = (きほん + のび × たまった% × (1 + ダメージ/20) / 100) × (100 / おもさ)
-- コンボ：れんぞく わざの 1・2だんめ（つなぎ技）は 相手を その場に とめて、3だんめで ふっとばす
GameConfig.Combo = {
	Stun = 0.45, -- つなぎ技の ひるみ（つぎの だんが まにあう ながさ）
	Pct = 100, -- この %までは つなぎ技で とばない
	PctFull = 170, -- この %で ふつうの ふっとびに もどる（999% は ジャブでも とぶ）
	Gap = 1.05, -- これ以上 あくと コンボは おわり
	Decay = 1.6, -- この 秒より ながく つなぐと ぬけやすく なる（むげんコンボ ぼうし）
	DecayStun = 0.18,
}

GameConfig.Knockback = {
	SpeedScale = 0.92,
	-- ねらい：つよい わざで 200〜300% あたりで 場外、999% は ジャブでも 場外
	GrowthScale = 0.38, -- %で のびる ぶん（わざごと）
	PctBoost = 0.11, -- どの わざにも つく %あたりの のび
	DamageScale = 0.85, -- わざの ダメージ（%の たまり方）を ぜんぶ これで かける
	HitstunPerSpeed = 0.0055, -- 速さ 1 あたりの ひるみ秒
	MaxHitstun = 1.4,
	MinHitstun = 0.12,
	Hitstop = 0.06, -- 当たった しゅんかんの とまる時間（演出）
	TumbleSpeed = 45, -- これより よわい 当たりは 立ったまま のけぞるだけ（たおれない）
}

-- ガード（地上で 下を 長おし）：当たっても %が ふえず とばない。ガードゲージが へって 0 で ガードブレイク
GameConfig.Guard = {
	Max = 100,
	Hold = 0.16, -- この 秒 下を おしたら ガード（みじかく おすと 足場を おりる）
	Drain = 12, -- ガード中に へる（1秒あたり）
	Regen = 20, -- ガードして いない ときに もどる
	MinStart = 15, -- これより すくないと ガード できない
	BlockMul = 2.2, -- うけた ダメージ × これ だけ へる
	HeavyMul = 1.5, -- おもい わざは さらに へる
	Push = 14, -- うけた ときの あとずさり
	BlockStun = 0.14,
	BreakStun = 1.5, -- ブレイクで ふらふら
}

GameConfig.Lag = {
	MaxRewind = 0.25, -- さかのぼって 当たりを みる 最大秒
	History = 0.6, -- いちの 記録を のこす秒
	Grace = 0.12, -- こうげきの 連打チェックの ゆるさ
}

-- しあい
GameConfig.Match = {
	Size = 4, -- 1しあいの 人数（たりない分は NPC）
	Stocks = 3,
	Time = 180,
	QueueWait = 6, -- だれかが 「たたかう」を おしてから まつ秒（ほかの人が 入れるように）
	Countdown = 3,
	StoryIntro = 1.5, -- ストーリーは カウントダウンの 前に 編の 絵と 題名を 見せる
	RespawnDelay = 1.2,
	RespawnInvuln = 2,
	ResultsTime = 7,
	ResultsMax = 30, -- OK を おさなくても この 秒で ロビーへ
	Arenas = 4, -- 同時に できる しあい
}

-- へや（ロビーの ゲート）
GameConfig.Rooms = {
	Count = 4, -- = しあい会場の 数（対戦の へや 1〜4）
	Raid = 4, -- レイドの へや（5〜8）
	Farm = 4, -- スライム・ラッシュの へや（9〜12）
}
GameConfig.Rooms.Total = GameConfig.Rooms.Count + GameConfig.Rooms.Raid + GameConfig.Rooms.Farm

-- へや番号 → しゅるい（"vs" | "raid" | "farm"）と その中での 番号（1〜）
function GameConfig.roomKind(id: number): (string, number)
	local RM = GameConfig.Rooms
	if id <= RM.Count then
		return "vs", id
	elseif id <= RM.Count + RM.Raid then
		return "raid", id - RM.Count
	end
	return "farm", id - RM.Count - RM.Raid
end

-- しゅるいの さいしょの へや番号
function GameConfig.roomFirst(kind: string): number
	local RM = GameConfig.Rooms
	if kind == "raid" then
		return RM.Count + 1
	elseif kind == "farm" then
		return RM.Count + RM.Raid + 1
	end
	return 1
end

GameConfig.Rewards = {
	Play = 40,
	KO = 20,
	KOMax = 10, -- コインに なる KOの 数（なかまどうしで かせぎつづけない ように）
	Win = 120,
	Second = 50,
	FriendBonus = 0.25, -- Roblox の 友だちと 同じ 試合なら コイン +25%
}

GameConfig.Bots = {
	Names = { "ゼータ", "ミュウ", "ガロン", "リリス", "ボルト", "ベノム", "ノヴァ", "カイ" },
	Think = 0.1,
	ReactTime = 0.35,
	AttackChance = 0.55,
	GuardChance = 0.3, -- あいての こうげきを みて ガードする 確率（× skill）
	Dummies = 2, -- ロビーの 練習人形
}

GameConfig.StartingCoins = 100
GameConfig.DefaultJob = "beast"

GameConfig.Data = {
	StoreName = "HeroArena_v1",
	SchemaVersion = 1,
	LockTimeout = 600,
	LoadRetries = 4,
	SaveRetries = 3,
	AutoSave = 120,
}

-- %の 色（白 → 黄 → だいだい → 赤）
function GameConfig.pctColor(p: number): Color3
	local t = math.clamp(p / 150, 0, 1)
	if t < 0.33 then
		return Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 230, 90), t / 0.33)
	elseif t < 0.66 then
		return Color3.fromRGB(255, 230, 90):Lerp(Color3.fromRGB(255, 140, 40), (t - 0.33) / 0.33)
	end
	return Color3.fromRGB(255, 140, 40):Lerp(Color3.fromRGB(230, 30, 40), (t - 0.66) / 0.34)
end

return GameConfig
