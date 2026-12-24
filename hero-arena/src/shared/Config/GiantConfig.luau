--!strict
-- 巨大戦：1人が 巨大ミュータントに なり、のこりの 3人で たおす（1対3）
--  * 巨大の 役は 試合ごとに 交代（いちばん やって いない 人）
--  * 時間内に たおせなければ 巨大の 勝ち
local GiantConfig = {
	Size = 4, -- 部屋の 人数
	Scale = 2, -- からだの 大きさ
	Reach = 1.7, -- わざの とどく 長さ・大きさ
	HurtR = 1.7, -- からだが 大きい ぶん 当たりやすい
	Speed = 0.85, -- すこし おそい
	Weight = 230, -- 強い 一撃で すこし おされるだけ
	MaxStun = 0.22,
	HpPerHero = 150, -- 相手 1人ごとの HP
	DmgMul = 1.4,
	PowerMul = 1.35, -- 奥義の あとの 変身中（ふつうは 2ばい）
	MeterTaken = 0.5, -- うけた ダメージで たまる 奥義ゲージ
	FallHp = 0.1, -- 場外に おちると へる HP の わりあい
	HeroStocks = 2,
	GrowAt = 1.3, -- 試合開始の なん秒まえに 巨大化するか
	GrowTime = 0.7,
}

function GiantConfig.maxHp(heroes: number): number
	return GiantConfig.HpPerHero * math.max(1, heroes)
end

-- だれが 巨大に なるか：なった 回数の いちばん 少ない 人（おなじなら ならび順）
-- 人が 1人だけ（あとは NPC）なら NPC とも かわりばんこ → nil は NPC
function GiantConfig.pick(members: { any }, count: { [any]: number }, bots: boolean): any
	local best, bn = nil, math.huge
	for _, p in members do
		local n = count[p] or 0
		if n < bn then
			best, bn = p, n
		end
	end
	if #members == 1 and bots and (count.npc or 0) < bn then
		return nil
	end
	return best
end

return GiantConfig
