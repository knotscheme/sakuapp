--!strict
-- エモート：ちょうはつ モーション と スタンプ（見た目だけ）
local EmoteConfig = {}

export type Emote = { Id: string, Kind: string, Name: string, Pose: string?, Icon: string?, Color: Color3?, Time: number? }

EmoteConfig.List = {
	-- ちょうはつ
	{ Id = "t_come", Kind = "taunt", Name = "かかってこい", Pose = "come", Icon = "come", Color = Color3.fromRGB(220, 50, 50) },
	{ Id = "t_flex", Kind = "taunt", Name = "ガッツポーズ", Pose = "flex", Icon = "flex", Color = Color3.fromRGB(230, 160, 20) },
	{ Id = "t_cool", Kind = "taunt", Name = "よゆう", Pose = "cool", Icon = "cool", Color = Color3.fromRGB(130, 70, 200) },
	-- 専用ポーズ：つかって いる タイプの 熟練度 Lv.6 から。タイプごとに ちがう（PoseShow の sig）
	{ Id = "t_sig", Kind = "taunt", Name = "専用ポーズ", Pose = "sig", Icon = "gg", Color = Color3.fromRGB(240, 180, 40), Time = 3 },
	-- スタンプ（どれも 頭の 上に ステッカーが 出る ＋ それぞれの うごき）
	{ Id = "s_gg", Kind = "stamp", Name = "GG!", Icon = "gg", Pose = "bow", Color = Color3.fromRGB(230, 170, 20) },
	{ Id = "s_nice", Kind = "stamp", Name = "ナイス！", Icon = "nice", Pose = "thumb", Color = Color3.fromRGB(60, 170, 40) },
	{ Id = "s_thx", Kind = "stamp", Name = "ありがとう", Icon = "thx", Pose = "wave", Color = Color3.fromRGB(230, 80, 140) },
	{ Id = "s_sorry", Kind = "stamp", Name = "ごめん！", Icon = "sorry", Pose = "apologize", Color = Color3.fromRGB(60, 130, 220) },
	{ Id = "s_lol", Kind = "stamp", Name = "わはは", Icon = "lol", Pose = "laugh", Color = Color3.fromRGB(230, 150, 20) },
	{ Id = "s_wow", Kind = "stamp", Name = "すごい！", Icon = "wow", Pose = "wow", Color = Color3.fromRGB(240, 120, 30) },
	{ Id = "s_angry", Kind = "stamp", Name = "むかっ", Icon = "angry", Pose = "stomp", Color = Color3.fromRGB(220, 50, 50) },
	{ Id = "s_cry", Kind = "stamp", Name = "えーん", Icon = "cry", Pose = "cry", Color = Color3.fromRGB(60, 120, 230) },
} :: { Emote }

EmoteConfig.TauntTime = 1.6 -- エモートの 長さ（秒）。そのあいだ わざが 出せない
EmoteConfig.Cooldown = 1.5
function EmoteConfig.time(e: Emote): number
	return e.Time or EmoteConfig.TauntTime
end

function EmoteConfig.get(id: any): Emote?
	for _, e in EmoteConfig.List do
		if e.Id == id then
			return e
		end
	end
	return nil
end

return EmoteConfig
