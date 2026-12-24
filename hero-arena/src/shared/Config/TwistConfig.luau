--!strict
-- 今日のルール：日本時間の 0時に かわる 変わり種 ルール。みんな おなじ 条件（強さに 差は つかない）。数字は ここだけ
local TwistConfig = {}

export type Twist = { Id: string, Name: string, Desc: string }
TwistConfig.List = {
	{ Id = "item", Name = "アイテム大量", Desc = "アイテムがどんどん落ちてくる" },
	{ Id = "morph", Name = "全員変身", Desc = "最初から最後まで変身したまま" },
	{ Id = "moon", Name = "低重力", Desc = "体が軽くなって、高く遠くへ" },
	{ Id = "pinch", Name = "ピンチスタート", Desc = "みんな100%から始まる" },
	{ Id = "ult", Name = "奥義まつり", Desc = "奥義ゲージがどんどんたまる" },
	{ Id = "trap", Name = "仕掛けラッシュ", Desc = "ステージの仕掛けが次々に動く" },
	{ Id = "speed", Name = "スピード", Desc = "みんなの足が速くなる" },
} :: { Twist }

TwistConfig.Bonus = 100 -- 1日 1回の コイン
TwistConfig.Item = { First = 3, Every = 4, Max = 8 }
TwistConfig.Trap = { First = 4, Every = { 3, 6 } }
TwistConfig.UltTime = 9 -- 奥義ゲージが 0 から たまるまで（秒）
TwistConfig.StartPct = 100
TwistConfig.Lift = 0.42 -- 低重力：重さの この わりあいを うかせる

function TwistConfig.day(t: number): number
	return math.floor((t + 9 * 3600) / 86400)
end
function TwistConfig.today(t: number): Twist
	return TwistConfig.List[TwistConfig.day(t) % #TwistConfig.List + 1]
end
function TwistConfig.get(id: any): Twist?
	for _, r in TwistConfig.List do
		if r.Id == id then
			return r
		end
	end
	return nil
end

return TwistConfig
