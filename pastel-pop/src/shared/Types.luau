--!strict
-- 共有の型定義（サーバー/クライアント両方から参照）

export type Rarity = "Common" | "Rare" | "Epic" | "Legendary"

export type WeaponDef = {
	WeaponId: string,
	Name: string,
	Rarity: Rarity,
	FireRate: number, -- 1秒あたりの発射数
	Damage: number, -- 1発(1ペレット)あたり
	MagSize: number,
	ReloadTime: number,
	Spread: number, -- 度（コーンの半角）
	Range: number,
	Pellets: number,
	ViewModelKey: string,
	VfxPreset: string,
	Colors: { Color3 },
	Desc: string,
}

export type Settings = {
	Sensitivity: number, -- 0.1〜1.0
	Volume: number, -- 0〜1
	AimAssist: boolean,
	ControlMode: string?,
	KiraColor: number?, -- キラキラパスの オーラの色
}

export type Stats = { Wins: number, KOs: number, Matches: number }

-- DataStore に保存するプロフィール
export type Profile = {
	SchemaVersion: number,
	Coins: number,
	OwnedWeapons: { [string]: boolean },
	EquippedWeaponId: string,
	Settings: Settings,
	Stats: Stats,
	PityCount: number,
	ClaimedMatches: { string }, -- 報酬を受け取った MatchId（最新N件）
	Level: number,
	Xp: number,
	Login: { Day: number, Last: number },
	Missions: { Day: number, List: { { Id: string, Prog: number, Done: boolean } } },
	Stars: { [string]: number }, -- かぶりで ふえる★（見た目だけ）
	OwnedCostumes: { [string]: boolean },
	Wearing: { [string]: string }, -- Head / Back / Float → きせかえ id
}

export type RoomState = "Empty" | "Recruiting" | "Countdown" | "InMatch" | "Results"

-- クライアントに送る部屋一覧の1件
export type RoomInfo = {
	Id: number,
	StageId: string,
	StageName: string,
	State: RoomState,
	Count: number,
	Max: number,
	TimeLeft: number,
	HostUserId: number?,
	Members: { { UserId: number, Name: string } },
}

export type ScoreRow = {
	UserId: number,
	Name: string,
	KOs: number,
	Downs: number,
	Score: number,
	Team: number?,
	Left: boolean?,
}

export type ResultRow = ScoreRow & {
	Rank: number,
	Reward: number,
	Claimed: boolean,
}

export type GachaPull = {
	WeaponId: string,
	Rarity: Rarity,
	IsNew: boolean,
	Refund: number,
	Stars: number?,
}

-- RemoteFunction の共通戻り値
export type Result = { ok: boolean, err: string?, [string]: any }

return {}
