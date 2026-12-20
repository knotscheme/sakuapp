--!strict
-- エモート：ちょうはつ モーション と スタンプ（見た目だけ）
local EmoteConfig = {}

export type Emote = { Id: string, Kind: string, Name: string, Pose: string?, Icon: string?, Color: Color3? }

EmoteConfig.List = {
	-- ちょうはつ（そのあいだ うごけない ＝ すきが できる）
	{ Id = "t_come", Kind = "taunt", Name = "かかってこい", Pose = "tauntCome" },
	{ Id = "t_flex", Kind = "taunt", Name = "ガッツポーズ", Pose = "tauntFlex" },
	{ Id = "t_cool", Kind = "taunt", Name = "よゆう", Pose = "tauntCool" },
	-- スタンプ（頭の 上に 出る）
	{ Id = "s_gg", Kind = "stamp", Name = "GG!", Icon = "gg", Color = Color3.fromRGB(255, 210, 40) },
	{ Id = "s_nice", Kind = "stamp", Name = "ナイス！", Icon = "nice", Color = Color3.fromRGB(120, 255, 90) },
	{ Id = "s_thx", Kind = "stamp", Name = "ありがとう", Icon = "thx", Color = Color3.fromRGB(255, 150, 200) },
	{ Id = "s_sorry", Kind = "stamp", Name = "ごめん！", Icon = "sorry", Color = Color3.fromRGB(150, 200, 255) },
	{ Id = "s_lol", Kind = "stamp", Name = "わはは", Icon = "lol", Color = Color3.fromRGB(255, 230, 120) },
	{ Id = "s_wow", Kind = "stamp", Name = "すごい！", Icon = "wow", Color = Color3.fromRGB(255, 180, 60) },
	{ Id = "s_angry", Kind = "stamp", Name = "むかっ", Icon = "angry", Color = Color3.fromRGB(255, 90, 80) },
	{ Id = "s_cry", Kind = "stamp", Name = "えーん", Icon = "cry", Color = Color3.fromRGB(110, 170, 255) },
} :: { Emote }

EmoteConfig.TauntTime = 1.1 -- ちょうはつの 長さ（秒）
EmoteConfig.Cooldown = 1.5

function EmoteConfig.get(id: any): Emote?
	for _, e in EmoteConfig.List do
		if e.Id == id then
			return e
		end
	end
	return nil
end

return EmoteConfig
