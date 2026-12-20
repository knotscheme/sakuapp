--!strict
-- ゲーム全体の数値設定。バランス調整はここだけ触ればOK。
local GameConfig = {
	GameName = "マジカル☆ぽんぽん",

	-- 部屋
	RoomCount = 4, -- 同一サーバー内のアリーナ数
	MinPlayers = 2, -- 部屋の さいだい人数の 下限
	MaxPlayers = 6,
	StartMinPlayers = 1, -- 1人でも はじめられる（たりない分は NPC）
	CountdownTime = 10,
	HostStartCountdown = 3, -- ホストが「すぐはじめる」を押したとき
	ResultsTime = 10,

	-- 試合
	MatchTime = 120, -- 秒（90〜120 推奨）
	-- ラスト この秒数は ボーナスタイム（ぽんっ が2点）
	BonusTime = 30,
	BonusPoints = 2,
	-- 連続ぽんっ中の子を止めたら +1点（この回数以上の連続）
	ShutdownStreak = 3,
	-- ステージに落ちるアイテム
	-- なかよしボーナス：同じバトルに フレンドがいると コイン +10%
	FriendBonus = 0.1,
	-- 勝ったときの ポーズ（Roblox 標準エモート）
	WinEmotes = { 507770677, 507770239, 507771019 },
	-- 季節イベント（月/日。ふゆ：12/1〜1/15）
	Seasons = {
		{ Id = "winter", Name = "ふゆの まほうまつり", From = { 12, 1 }, To = { 1, 15 } },
	},
	-- Robux の ゲームパス（見た目だけ）。0 は まだ無い
	Passes = {
		Kirakira = 2130760783,
	},
	-- 表示用のねだん（Robux）
	PassPrices = {
		Kirakira = 99,
	},
	-- キラキラパスの オーラの色
	KiraColors = {
		{ Name = "ピンク", Color = Color3.fromRGB(255, 140, 200) },
		{ Name = "ゴールド", Color = Color3.fromRGB(255, 215, 90) },
		{ Name = "ミント", Color = Color3.fromRGB(120, 230, 190) },
		{ Name = "スカイ", Color = Color3.fromRGB(130, 200, 255) },
		{ Name = "ラベンダー", Color = Color3.fromRGB(190, 150, 255) },
		{ Name = "にじいろ", Color = Color3.fromRGB(255, 255, 255), Rainbow = true },
	},
	Pickups = {
		Interval = 10, -- 秒ごとに1つ
		Max = 3, -- 同時に落ちている最大数
		FirstDelay = 8,
		Kinds = {
			{ Id = "Heal", Name = "ハート", Weight = 4, Amount = 40 },
			{ Id = "Speed", Name = "スピードスター", Weight = 3, Secs = 8, WalkSpeed = 28 },
			{ Id = "Gauge", Name = "にじキャンディ", Weight = 3, Amount = 30 },
		},
	},
	MidJoinMinRemaining = 30, -- 残りがこれ以上なら途中参加OK
	MaxHealth = 100,
	RespawnTime = 3,
	SpawnProtectTime = 1.5,
	TeamMode = "Teams" :: "FFA" | "Teams", -- （むかしの設定。いまは へやごとに Mode をえらぶ）
	-- あそびかた（募集のときに えらぶ）
	Modes = {
		Teams = { Name = "チームバトル", Icon = "👭", Desc = "2チームに わかれて ぽんっ！" },
		Survival = { Name = "サバイバル", Icon = "⚔️", Desc = "みんな ライバル！ ひとりで がんばれ" },
	},
	DefaultMode = "Teams",
	-- NPC（たりないときに 入る まほうのおともだち）
	Bots = {
		SurvivalTotal = 3, -- サバイバルは NPC こみで この人数に なるまで 入る（人が来たら 1体ずつ 交代）
		Names = { "ミルク", "ココア", "ラムネ", "マカロン", "プリン", "ソーダ", "キャラメル", "モモ" },
		Wands = { "heart_wand", "bubble_rod", "star_rod", "candy_burst" },
		AimError = 7, -- ねらいの ずれ（度）
		ReactTime = 0.7, -- 見つけてから 撃つまで
		FireMul = 0.55, -- 連射の はやさ（人より ゆっくり）
		Think = 0.15, -- 考える間かく
		KeepDist = { 14, 34 }, -- この きょりを たもつ
	},
	Teams = {
		{ Id = 1, Name = "ハートチーム", Icon = "💖", Color = Color3.fromRGB(255, 105, 170) },
		{ Id = 2, Name = "スターチーム", Icon = "⭐", Color = Color3.fromRGB(80, 185, 245) },
	},

	-- 報酬（コイン）
	Rewards = {
		Placement = { 100, 60, 40 }, -- 1位,2位,3位
		Participation = 20,
		PerKO = 5,
		KOCap = 50,
		MinPlaySeconds = 30, -- これ未満の参加は参加賞のみ
		TeamWin = 40, -- 勝ったチームの全員に
		TeamDraw = 20, -- 引き分けのとき両チームに
	},

	StartingCoins = 300,
	StarterWeaponId = "heart_wand",

	-- スタンプ（定型チャット）
	Stamps = { "かわいい！", "ナイス！", "ありがと！", "ごめんね！", "いくよ！", "GG！" },
	StampCooldown = 2,

	-- データ
	Data = {
		StoreName = "PastelPop_v1",
		SchemaVersion = 1,
		AutosaveInterval = 120,
		LockTimeout = 180, -- この秒数更新のないロックは無効（クラッシュ対策）
		LoadRetries = 5,
		SaveRetries = 3,
		ClaimedMatchesKeep = 50,
	},

	-- 戦闘の許容値（サーバー検証）
	Combat = {
		FireIntervalTolerance = 0.85, -- 間隔 ×0.85 までは許容（ラグ対策）
		MaxOriginDistance = 10, -- 頭からの距離
		HitRadius = 1.1, -- スフィアキャスト半径（甘め判定）
		AimAssistTouch = 0.15,
		AimAssistMouse = 0.05,
		AimAssistAngle = 6, -- 度
		RevealTime = 2, -- 撃たれた相手を強調表示する秒数
	},

	-- 演出上限（6人同時でも重くならないように）
	Fx = {
		MaxTracers = 24,
		MaxBursts = 10,
	},
}

-- いま 開いている 季節イベント（なければ nil）。t は os.time()
function GameConfig.season(t: number?): any?
	local d = os.date("!*t", (t or os.time()) + 9 * 3600)
	local md = d.month * 100 + d.day
	for _, s in GameConfig.Seasons do
		local a = s.From[1] * 100 + s.From[2]
		local b = s.To[1] * 100 + s.To[2]
		local open = if a <= b then (md >= a and md <= b) else (md >= a or md <= b)
		if open then
			return s
		end
	end
	return nil
end

return GameConfig
