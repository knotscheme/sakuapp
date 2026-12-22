--!strict
-- わざの 全身ポーズ（手作りの かんたんアニメ）。
-- 関節の Transform を、Roblox の アニメの あとに 毎フレーム 上書きする。
-- 新しい関節（AnimationConstraint）でも、むかしの Motor6D でも うごく。見た目だけ。
local RunService = game:GetService("RunService")

local Pose = {}

-- 角度は 度。R15 の X 回転：うで・あし は + で 前へ、ひじ は + で まげる、
-- ひざ は - で まげる、こし（Waist）は - で 前かがみ。Y は ひねり。
type JointPose = { [string]: { number } } -- 関節名 → { x, y, z }
type Move = { wind: JointPose, hit: JointPose }

local M: { [string]: Move } = {
	-- パンチ（ジャブ）
	punch = {
		wind = { RS = { -20, 0, 0 }, RE = { 100, 0, 0 }, LS = { 50, 0, 0 }, LE = { 100, 0, 0 }, W = { 0, 30, 0 }, RH = { 15, 0, 0 }, RK = { -20, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, RE = { 0, 0, 0 }, LS = { 30, 0, 0 }, LE = { 110, 0, 0 }, W = { -12, -35, 0 }, LH = { 25, 0, 0 }, RH = { -15, 0, 0 } },
	},
	-- アッパー
	punchUp = {
		wind = { RS = { -30, 0, 0 }, RE = { 110, 0, 0 }, LS = { 40, 0, 0 }, LE = { 100, 0, 0 }, W = { -20, 20, 0 }, RH = { 40, 0, 0 }, LH = { 40, 0, 0 }, RK = { -60, 0, 0 }, LK = { -60, 0, 0 } },
		hit = { RS = { 175, 0, 0 }, RE = { 10, 0, 0 }, LS = { 20, 0, 0 }, LE = { 90, 0, 0 }, W = { 18, -25, 0 }, RH = { 0, 0, 0 }, LH = { -10, 0, 0 } },
	},
	-- 爪で ひっかく（ななめ下へ ふりぬく）
	slash = {
		wind = { RS = { 165, 0, 0 }, RE = { 40, 0, 0 }, LS = { 30, 0, 0 }, W = { 10, 40, 0 }, RH = { 10, 0, 0 } },
		hit = { RS = { -30, 0, 0 }, RE = { 10, 0, 0 }, LS = { 70, 0, 0 }, LE = { 60, 0, 0 }, W = { -28, -40, 0 }, LH = { 35, 0, 0 }, LK = { -30, 0, 0 }, RH = { -20, 0, 0 } },
	},
	-- 下から 上へ ひっかく
	slashUp = {
		wind = { RS = { -40, 0, 0 }, LS = { -40, 0, 0 }, W = { -30, 0, 0 }, RH = { 50, 0, 0 }, LH = { 50, 0, 0 }, RK = { -70, 0, 0 }, LK = { -70, 0, 0 } },
		hit = { RS = { 180, 0, 0 }, LS = { 170, 0, 0 }, RE = { 10, 0, 0 }, LE = { 10, 0, 0 }, W = { 22, 0, 0 }, RH = { -15, 0, 0 }, LH = { 20, 0, 0 } },
	},
	-- とびかかり（りょううでを 前へ）
	dash = {
		wind = { RS = { -60, 0, 0 }, LS = { -60, 0, 0 }, W = { -25, 0, 0 }, RH = { 45, 0, 0 }, LH = { 45, 0, 0 }, RK = { -70, 0, 0 }, LK = { -70, 0, 0 } },
		hit = { RS = { 100, 0, 0 }, LS = { 100, 0, 0 }, RE = { 20, 0, 0 }, LE = { 20, 0, 0 }, W = { -40, 0, 0 }, RH = { -40, 0, 0 }, LH = { 60, 0, 0 }, LK = { -40, 0, 0 } },
	},
	-- 手のひらから 火（かた手）
	magic = {
		wind = { RS = { 30, 0, 0 }, RE = { 120, 0, 0 }, W = { 0, 35, 0 }, LS = { 20, 0, 0 } },
		hit = { RS = { 90, 0, 0 }, RE = { 0, 0, 0 }, W = { -10, -30, 0 }, LS = { -20, 0, 0 }, LH = { 20, 0, 0 } },
	},
	fireball = {
		wind = { RS = { -50, 0, 0 }, RE = { 90, 0, 0 }, LS = { 60, 0, 0 }, W = { 10, 45, 0 }, RH = { 20, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, RE = { 0, 0, 0 }, LS = { -30, 0, 0 }, W = { -15, -40, 0 }, LH = { 30, 0, 0 }, RH = { -20, 0, 0 } },
	},
	-- りょう手で ドカン
	burst = {
		wind = { RS = { -40, 0, 0 }, LS = { -40, 0, 0 }, RE = { 90, 0, 0 }, LE = { 90, 0, 0 }, W = { 12, 0, 0 }, RH = { 25, 0, 0 }, RK = { -35, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, LS = { 95, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { -20, 0, 0 }, LH = { 35, 0, 0 }, RH = { -25, 0, 0 } },
	},
	-- りょう手を 天へ
	pillar = {
		wind = { RS = { 30, 0, 0 }, LS = { 30, 0, 0 }, RE = { 100, 0, 0 }, LE = { 100, 0, 0 }, W = { -25, 0, 0 }, RH = { 40, 0, 0 }, LH = { 40, 0, 0 }, RK = { -60, 0, 0 }, LK = { -60, 0, 0 } },
		hit = { RS = { 180, 0, 0 }, LS = { 180, 0, 0 }, W = { 20, 0, 0 } },
	},
	-- はじきとばす（りょう手を つきだす）
	repel = {
		wind = { RS = { 40, 0, 0 }, LS = { 40, 0, 0 }, RE = { 110, 0, 0 }, LE = { 110, 0, 0 }, W = { 10, 0, 0 }, RH = { 20, 0, 0 }, RK = { -30, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, LS = { 95, 0, 0 }, RE = { -5, 0, 0 }, LE = { -5, 0, 0 }, W = { -18, 0, 0 }, LH = { 35, 0, 0 }, RH = { -25, 0, 0 } },
	},
	-- ひきよせる（つきだして ぐっと ひく）
	pull = {
		wind = { RS = { 100, 0, 0 }, LS = { 100, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { -15, 0, 0 }, LH = { 30, 0, 0 } },
		hit = { RS = { 40, 0, 0 }, LS = { 40, 0, 0 }, RE = { 120, 0, 0 }, LE = { 120, 0, 0 }, W = { 18, 0, 0 }, RH = { 25, 0, 0 }, RK = { -35, 0, 0 } },
	},
	------------------------------------------------ れんぞく わざ（2・3だんめ）
	-- 左の 逆手ひっかき（下から ななめ上へ）
	slash2 = {
		wind = { LS = { -30, 0, 0 }, LE = { 60, 0, 0 }, RS = { 40, 0, 0 }, W = { 10, -45, 0 }, LH = { 15, 0, 0 }, RK = { -20, 0, 0 } },
		hit = { LS = { 160, 0, 0 }, LE = { 10, 0, 0 }, RS = { -20, 0, 0 }, RE = { 50, 0, 0 }, W = { -20, 45, 0 }, RH = { 30, 0, 0 }, LH = { -20, 0, 0 } },
	},
	-- 回しげり（こしを ひねって あしを 横へ）
	kickSpin = {
		wind = { RH = { 70, 0, 0 }, RK = { -100, 0, 0 }, W = { 15, 70, 0 }, RS = { 40, 0, 0 }, LS = { -30, 0, 0 }, LK = { -25, 0, 0 } },
		hit = { RH = { 100, 0, 0 }, RK = { -5, 0, 0 }, W = { 25, -70, 0 }, RS = { -50, 0, 0 }, LS = { 80, 0, 0 }, LE = { 60, 0, 0 }, LK = { -20, 0, 0 } },
	},
	-- 回転クロー（りょう手を ひろげて きりもみ）
	spinClaw = {
		wind = { RS = { 120, 0, 0 }, LS = { 120, 0, 0 }, RE = { 30, 0, 0 }, LE = { 30, 0, 0 }, W = { 0, 80, 0 }, RH = { 40, 0, 0 }, LH = { 40, 0, 0 }, RK = { -70, 0, 0 }, LK = { -70, 0, 0 } },
		hit = { RS = { 90, 0, 0 }, LS = { 90, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { -15, -90, 0 }, RH = { -20, 0, 0 }, LH = { 50, 0, 0 }, LK = { -40, 0, 0 } },
	},
	-- たたきつけ（りょう手を あげて 地面へ）
	slam = {
		wind = { RS = { 180, 0, 0 }, LS = { 180, 0, 0 }, RE = { 30, 0, 0 }, LE = { 30, 0, 0 }, W = { 25, 0, 0 }, RH = { 10, 0, 0 }, LH = { -10, 0, 0 } },
		hit = { RS = { 40, 0, 0 }, LS = { 40, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { -50, 0, 0 }, RH = { 70, 0, 0 }, LH = { 70, 0, 0 }, RK = { -100, 0, 0 }, LK = { -100, 0, 0 } },
	},
	-- もう かた方の 手から 火
	magic2 = {
		wind = { LS = { 30, 0, 0 }, LE = { 120, 0, 0 }, W = { 0, -35, 0 }, RS = { 20, 0, 0 } },
		hit = { LS = { 95, 0, 0 }, LE = { 0, 0, 0 }, W = { -10, 35, 0 }, RS = { -25, 0, 0 }, RH = { 20, 0, 0 } },
	},
	-- 前げり
	kick = {
		wind = { RH = { 80, 0, 0 }, RK = { -110, 0, 0 }, W = { 15, 0, 0 }, RS = { -30, 0, 0 }, LS = { 40, 0, 0 }, LK = { -20, 0, 0 } },
		hit = { RH = { 105, 0, 0 }, RK = { 0, 0, 0 }, W = { 25, 0, 0 }, RS = { -60, 0, 0 }, LS = { -40, 0, 0 }, LK = { -15, 0, 0 } },
	},
	-- 火炎キック（とびげり）
	flameKick = {
		wind = { RH = { 90, 0, 0 }, RK = { -120, 0, 0 }, LH = { 30, 0, 0 }, LK = { -90, 0, 0 }, W = { 20, 30, 0 }, RS = { 60, 0, 0 }, LS = { -40, 0, 0 } },
		hit = { RH = { 95, 0, 0 }, RK = { 0, 0, 0 }, LH = { -30, 0, 0 }, LK = { -80, 0, 0 }, W = { 30, -30, 0 }, RS = { -70, 0, 0 }, LS = { 70, 0, 0 } },
	},
	-- 炎アッパー（しゃがんで 天へ つきあげ）
	flameUpper = {
		wind = { RS = { -40, 0, 0 }, RE = { 120, 0, 0 }, LS = { 30, 0, 0 }, W = { -35, 30, 0 }, RH = { 70, 0, 0 }, LH = { 60, 0, 0 }, RK = { -100, 0, 0 }, LK = { -90, 0, 0 } },
		hit = { RS = { 180, 0, 0 }, RE = { 0, 0, 0 }, LS = { -40, 0, 0 }, W = { 25, -30, 0 }, RH = { -10, 0, 0 }, LH = { 50, 0, 0 }, LK = { -80, 0, 0 } },
	},
	-- 大爆発（体を ちぢめて 一気に ひらく）
	bigBurst = {
		wind = { RS = { 60, 0, 0 }, LS = { 60, 0, 0 }, RE = { 140, 0, 0 }, LE = { 140, 0, 0 }, W = { -40, 0, 0 }, RH = { 60, 0, 0 }, LH = { 60, 0, 0 }, RK = { -100, 0, 0 }, LK = { -100, 0, 0 } },
		hit = { RS = { 130, 0, 0 }, LS = { 130, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 30, 0, 0 }, RH = { -20, 0, 0 }, LH = { 30, 0, 0 } },
	},
	-- ストレート（左で 強く）
	punch2 = {
		wind = { LS = { -30, 0, 0 }, LE = { 110, 0, 0 }, RS = { 50, 0, 0 }, RE = { 100, 0, 0 }, W = { 5, -40, 0 }, LH = { 15, 0, 0 }, RK = { -25, 0, 0 } },
		hit = { LS = { 100, 0, 0 }, LE = { 0, 0, 0 }, RS = { 20, 0, 0 }, RE = { 110, 0, 0 }, W = { -18, 45, 0 }, RH = { 35, 0, 0 }, LH = { -20, 0, 0 } },
	},
	-- りょう手 ハンマー
	smash = {
		wind = { RS = { 175, 0, 0 }, LS = { 175, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 }, W = { 30, 0, 0 }, RH = { -10, 0, 0 }, LH = { 30, 0, 0 }, LK = { -40, 0, 0 } },
		hit = { RS = { 60, 0, 0 }, LS = { 60, 0, 0 }, RE = { 10, 0, 0 }, LE = { 10, 0, 0 }, W = { -45, 0, 0 }, RH = { 45, 0, 0 }, RK = { -70, 0, 0 }, LH = { -15, 0, 0 } },
	},
	-- 強はんぱつ（ためて 大きく つきだす）
	bigRepel = {
		wind = { RS = { -20, 0, 0 }, LS = { -20, 0, 0 }, RE = { 130, 0, 0 }, LE = { 130, 0, 0 }, W = { 25, 0, 0 }, RH = { 40, 0, 0 }, LH = { 40, 0, 0 }, RK = { -80, 0, 0 }, LK = { -80, 0, 0 } },
		hit = { RS = { 100, 0, 0 }, LS = { 100, 0, 0 }, RE = { -5, 0, 0 }, LE = { -5, 0, 0 }, W = { -30, 0, 0 }, LH = { 55, 0, 0 }, LK = { -30, 0, 0 }, RH = { -35, 0, 0 } },
	},
	------------------------------------------------ 弱こうげきの スタイル（ミュータントごとに ちがう うごき）
	-- 力（パワー）：フック（こしを 大きく ひねって 横から）
	hook = {
		wind = { RS = { 60, 0, 0 }, RE = { 90, 0, 0 }, LS = { 60, 0, 0 }, LE = { 110, 0, 0 }, W = { 5, 55, 0 }, RH = { 10, 0, 0 }, RK = { -25, 0, 0 }, LK = { -15, 0, 0 } },
		hit = { RS = { 85, 0, 0 }, RE = { 70, 0, 0 }, LS = { 30, 0, 0 }, LE = { 110, 0, 0 }, W = { -15, -60, 0 }, LH = { 20, 0, 0 }, RH = { -15, 0, 0 } },
	},
	-- 力：ためて 打ちぬく 強ストレート
	straightPow = {
		wind = { RS = { -40, 0, 0 }, RE = { 110, 0, 0 }, LS = { 70, 0, 0 }, LE = { 90, 0, 0 }, W = { 10, 50, 0 }, RH = { 30, 0, 0 }, RK = { -50, 0, 0 }, LK = { -30, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, RE = { 0, 0, 0 }, LS = { 10, 0, 0 }, LE = { 120, 0, 0 }, W = { -25, -50, 0 }, LH = { 40, 0, 0 }, LK = { -30, 0, 0 }, RH = { -30, 0, 0 } },
	},
	-- 速（スピード）：ひざを まげた かまえから 小さく 速い ジャブ
	jabQuick = {
		wind = { RS = { 40, 0, 0 }, RE = { 110, 0, 0 }, LS = { 60, 0, 0 }, LE = { 110, 0, 0 }, W = { -10, 15, 0 }, RK = { -30, 0, 0 }, LK = { -30, 0, 0 }, RH = { 20, 0, 0 }, LH = { 20, 0, 0 } },
		hit = { RS = { 92, 0, 0 }, RE = { 0, 0, 0 }, LS = { 55, 0, 0 }, LE = { 115, 0, 0 }, W = { -15, -15, 0 }, RK = { -30, 0, 0 }, LK = { -30, 0, 0 }, RH = { 20, 0, 0 }, LH = { 20, 0, 0 } },
	},
	-- 速：ひじうち
	elbow = {
		wind = { RS = { 20, 0, 0 }, RE = { 150, 0, 0 }, LS = { 50, 0, 0 }, LE = { 100, 0, 0 }, W = { 0, 50, 0 }, RH = { 15, 0, 0 } },
		hit = { RS = { 100, 0, 0 }, RE = { 150, 0, 0 }, LS = { 20, 0, 0 }, LE = { 90, 0, 0 }, W = { -15, -65, 0 }, LH = { 30, 0, 0 }, RH = { -20, 0, 0 } },
	},
	-- 速：とびひざ
	knee = {
		wind = { RH = { 40, 0, 0 }, RK = { -90, 0, 0 }, RS = { -40, 0, 0 }, LS = { -40, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 }, W = { 10, 0, 0 }, LK = { -30, 0, 0 } },
		hit = { RH = { 120, 0, 0 }, RK = { -130, 0, 0 }, RS = { -70, 0, 0 }, LS = { -70, 0, 0 }, RE = { 30, 0, 0 }, LE = { 30, 0, 0 }, W = { -20, 0, 0 }, LH = { -20, 0, 0 } },
	},
	-- 遠距離：下から ほしを なげる
	orbToss = {
		wind = { RS = { -50, 0, 0 }, RE = { 30, 0, 0 }, LS = { 20, 0, 0 }, W = { 15, 30, 0 }, RH = { 20, 0, 0 }, RK = { -30, 0, 0 } },
		hit = { RS = { 130, 0, 0 }, RE = { 0, 0, 0 }, LS = { -20, 0, 0 }, W = { -10, -25, 0 }, LH = { 20, 0, 0 } },
	},
	-- 遠距離：もう かた手で なげる
	orbToss2 = {
		wind = { LS = { -50, 0, 0 }, LE = { 30, 0, 0 }, RS = { 20, 0, 0 }, W = { 15, -30, 0 }, LH = { 20, 0, 0 }, LK = { -30, 0, 0 } },
		hit = { LS = { 130, 0, 0 }, LE = { 0, 0, 0 }, RS = { -20, 0, 0 }, W = { -10, 25, 0 }, RH = { 20, 0, 0 } },
	},
	-- 遠距離：りょう手を 天から 前へ（ほしを よぶ）
	starCall = {
		wind = { RS = { 170, 0, 0 }, LS = { 170, 0, 0 }, RE = { 20, 0, 0 }, LE = { 20, 0, 0 }, W = { 20, 0, 0 }, RH = { 10, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, LS = { 95, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { -15, 0, 0 }, LH = { 30, 0, 0 }, RH = { -20, 0, 0 } },
	},
	-- 馬鹿力：大ぶりの ぶんなぐり（うしろまで ふりかぶる）
	haymaker = {
		wind = { RS = { -70, 0, 0 }, RE = { 40, 0, 0 }, LS = { 80, 0, 0 }, LE = { 60, 0, 0 }, W = { 20, 80, 0 }, RH = { 30, 0, 0 }, RK = { -40, 0, 0 }, LH = { -10, 0, 0 } },
		hit = { RS = { 100, 0, 0 }, RE = { 20, 0, 0 }, LS = { -20, 0, 0 }, LE = { 40, 0, 0 }, W = { -35, -80, 0 }, LH = { 55, 0, 0 }, LK = { -45, 0, 0 }, RH = { -30, 0, 0 } },
	},
	-- 馬鹿力：うらけん（うでを 外へ ふりはらう）
	backhand = {
		wind = { RS = { 60, 0, 0 }, RE = { 130, 0, 0 }, LS = { 40, 0, 0 }, W = { 0, -60, 0 }, RK = { -30, 0, 0 } },
		hit = { RS = { 90, 0, 0 }, RE = { 10, 0, 0 }, LS = { -10, 0, 0 }, W = { -15, 70, 0 }, LH = { 20, 0, 0 }, RH = { -15, 0, 0 } },
	},
	-- ムチ：うでを のばしたまま 上から 横へ ふりぬく
	whip = {
		wind = { RS = { 170, 0, 0 }, RE = { 0, 0, 0 }, LS = { 20, 0, 0 }, W = { 25, 60, 0 }, RH = { -10, 0, 0 }, LH = { 20, 0, 0 } },
		hit = { RS = { 40, 0, 0 }, RE = { 0, 0, 0 }, LS = { 40, 0, 0 }, W = { -25, -70, 0 }, LH = { 35, 0, 0 }, LK = { -30, 0, 0 }, RH = { -20, 0, 0 } },
	},
	-- ムチ：下から 上へ はね上げる
	whip2 = {
		wind = { LS = { -40, 0, 0 }, LE = { 0, 0, 0 }, RS = { 30, 0, 0 }, W = { 10, -60, 0 } },
		hit = { LS = { 150, 0, 0 }, LE = { 0, 0, 0 }, RS = { -10, 0, 0 }, W = { -15, 60, 0 }, RH = { 30, 0, 0 }, LH = { -15, 0, 0 } },
	},
	-- ムチ：しゃがんで 足ばらい
	sweep = {
		wind = { RH = { 20, 0, 0 }, RK = { -20, 0, 0 }, LH = { 60, 0, 0 }, LK = { -110, 0, 0 }, W = { -30, 40, 0 }, RS = { 60, 0, 0 }, LS = { 60, 0, 0 } },
		hit = { RH = { 70, 0, 0 }, RK = { -5, 0, 0 }, LH = { 80, 0, 0 }, LK = { -120, 0, 0 }, W = { -35, -70, 0 }, RS = { -30, 0, 0 }, LS = { 80, 0, 0 } },
	},
	-- のびる：のけぞって ためて うでを びよーんと
	stretch = {
		wind = { RS = { 30, 0, 0 }, RE = { 130, 0, 0 }, LS = { 40, 0, 0 }, W = { 25, 30, 0 }, RH = { -10, 0, 0 }, LH = { 20, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, RE = { -5, 0, 0 }, LS = { -30, 0, 0 }, W = { -30, -30, 0 }, LH = { 45, 0, 0 }, LK = { -40, 0, 0 }, RH = { -25, 0, 0 } },
	},
	-- のびる：りょう手 いっしょに びよーん
	stretch2 = {
		wind = { RS = { 20, 0, 0 }, LS = { 20, 0, 0 }, RE = { 140, 0, 0 }, LE = { 140, 0, 0 }, W = { 30, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, LS = { 95, 0, 0 }, RE = { -5, 0, 0 }, LE = { -5, 0, 0 }, W = { -35, 0, 0 }, LH = { 50, 0, 0 }, LK = { -35, 0, 0 }, RH = { -30, 0, 0 } },
	},
	-- のびる：りょう足で ボヨン（ドロップキック）
	dropKick = {
		wind = { RH = { 70, 0, 0 }, LH = { 70, 0, 0 }, RK = { -110, 0, 0 }, LK = { -110, 0, 0 }, W = { -15, 0, 0 }, RS = { 60, 0, 0 }, LS = { 60, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 } },
		hit = { RH = { 95, 0, 0 }, LH = { 95, 0, 0 }, RK = { 0, 0, 0 }, LK = { 0, 0, 0 }, W = { 30, 0, 0 }, RS = { -60, 0, 0 }, LS = { -60, 0, 0 } },
	},
	-- けり：ハイキック
	highKick = {
		wind = { RH = { 60, 0, 0 }, RK = { -100, 0, 0 }, W = { 0, 20, 0 }, RS = { -30, 0, 0 }, LS = { 60, 0, 0 }, LK = { -20, 0, 0 } },
		hit = { RH = { 150, 0, 0 }, RK = { -5, 0, 0 }, W = { 25, -20, 0 }, RS = { -60, 0, 0 }, LS = { 40, 0, 0 }, LE = { 60, 0, 0 }, LK = { -10, 0, 0 } },
	},
	-- けり：よこげり（左足）
	sideKick = {
		wind = { LH = { 80, 0, 0 }, LK = { -120, 0, 0 }, W = { 5, 70, 0 }, RS = { 60, 0, 0 }, LS = { 30, 0, 0 }, RK = { -25, 0, 0 } },
		hit = { LH = { 100, 0, 0 }, LK = { 0, 0, 0 }, W = { 20, 75, 0 }, RS = { -40, 0, 0 }, LS = { 90, 0, 0 }, RK = { -15, 0, 0 } },
	},
	-- けり：せんぷうげり（りょううでを ひろげて 大回転）
	cycloneKick = {
		wind = { RH = { 60, 0, 0 }, LH = { 40, 0, 0 }, RK = { -100, 0, 0 }, LK = { -100, 0, 0 }, W = { -10, 90, 0 }, RS = { 100, 0, 0 }, LS = { 100, 0, 0 } },
		hit = { RH = { 110, 0, 0 }, RK = { 0, 0, 0 }, LH = { -20, 0, 0 }, LK = { -60, 0, 0 }, W = { 25, -110, 0 }, RS = { 90, 0, 0 }, LS = { 90, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 } },
	},
	-- つき：ふみこんで まっすぐ つく（フェンシング）
	thrust = {
		wind = { RS = { -40, 0, 0 }, RE = { 100, 0, 0 }, LS = { 70, 0, 0 }, LE = { 30, 0, 0 }, W = { 10, 40, 0 }, RH = { -15, 0, 0 }, LH = { 30, 0, 0 }, LK = { -40, 0, 0 } },
		hit = { RS = { 90, 0, 0 }, RE = { 0, 0, 0 }, LS = { -40, 0, 0 }, LE = { 10, 0, 0 }, W = { -25, -40, 0 }, LH = { 65, 0, 0 }, LK = { -60, 0, 0 }, RH = { -35, 0, 0 } },
	},
	-- つき：しゃがんで 上へ つきあげ
	thrustUp = {
		wind = { RS = { 10, 0, 0 }, RE = { 120, 0, 0 }, W = { -25, 30, 0 }, RH = { 45, 0, 0 }, LH = { 45, 0, 0 }, RK = { -70, 0, 0 }, LK = { -70, 0, 0 } },
		hit = { RS = { 140, 0, 0 }, RE = { 0, 0, 0 }, LS = { -30, 0, 0 }, W = { 15, -30, 0 }, RH = { -10, 0, 0 }, LH = { 20, 0, 0 } },
	},
	-- つき：こおりの 上を すべりこみ げり
	slideKick = {
		wind = { RH = { 40, 0, 0 }, RK = { -80, 0, 0 }, LH = { 20, 0, 0 }, W = { -10, 0, 0 }, RS = { 40, 0, 0 }, LS = { 40, 0, 0 } },
		hit = { RH = { 80, 0, 0 }, RK = { -5, 0, 0 }, LH = { -10, 0, 0 }, LK = { -100, 0, 0 }, W = { 40, 0, 0 }, RS = { -50, 0, 0 }, LS = { -50, 0, 0 }, RE = { 30, 0, 0 }, LE = { 30, 0, 0 } },
	},
	-- 忍：ひくい かまえから さか手で きる
	ninjaCut = {
		wind = { RS = { 60, 0, 0 }, RE = { 140, 0, 0 }, LS = { 30, 0, 0 }, LE = { 100, 0, 0 }, W = { -25, 40, 0 }, RH = { 50, 0, 0 }, LH = { 30, 0, 0 }, RK = { -80, 0, 0 }, LK = { -60, 0, 0 } },
		hit = { RS = { 100, 0, 0 }, RE = { 20, 0, 0 }, LS = { -40, 0, 0 }, W = { -35, -50, 0 }, RH = { 40, 0, 0 }, LH = { 60, 0, 0 }, RK = { -70, 0, 0 }, LK = { -90, 0, 0 } },
	},
	-- 忍：もう かた手で きりかえす
	ninjaCut2 = {
		wind = { LS = { 60, 0, 0 }, LE = { 140, 0, 0 }, RS = { 30, 0, 0 }, RE = { 100, 0, 0 }, W = { -25, -40, 0 }, RH = { 30, 0, 0 }, LH = { 50, 0, 0 }, RK = { -60, 0, 0 }, LK = { -80, 0, 0 } },
		hit = { LS = { 100, 0, 0 }, LE = { 20, 0, 0 }, RS = { -40, 0, 0 }, W = { -35, 50, 0 }, RH = { 60, 0, 0 }, LH = { 40, 0, 0 }, RK = { -90, 0, 0 }, LK = { -70, 0, 0 } },
	},
	-- 忍：かかと おとし
	axeKick = {
		wind = { RH = { 160, 0, 0 }, RK = { -10, 0, 0 }, W = { 20, 0, 0 }, RS = { -40, 0, 0 }, LS = { -40, 0, 0 }, LK = { -15, 0, 0 } },
		hit = { RH = { 40, 0, 0 }, RK = { -10, 0, 0 }, W = { -30, 0, 0 }, RS = { -60, 0, 0 }, LS = { 60, 0, 0 }, LK = { -40, 0, 0 } },
	},
	-- ちょうはつ：手まねき
	tauntCome = {
		wind = { RS = { 85, 0, 0 }, RE = { 0, 0, 0 }, W = { 5, -20, 0 }, LS = { 10, 0, 0 } },
		hit = { RS = { 85, 0, 0 }, RE = { 120, 0, 0 }, W = { -8, -20, 0 }, LS = { 10, 0, 0 }, RH = { -10, 0, 0 } },
	},
	-- ちょうはつ：ガッツポーズ（りょううでで 力こぶ）
	tauntFlex = {
		wind = { RS = { 170, 0, 0 }, LS = { 170, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 10, 0, 0 } },
		hit = { RS = { 95, 0, 0 }, LS = { 95, 0, 0 }, RE = { 135, 0, 0 }, LE = { 135, 0, 0 }, W = { 15, 0, 0 }, RH = { 10, 0, 0 }, LH = { -10, 0, 0 } },
	},
	-- ちょうはつ：うでぐみで よゆう
	tauntCool = {
		wind = { RS = { 40, 0, 0 }, LS = { 40, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 }, W = { 0, 0, 0 } },
		hit = { RS = { 75, 0, 0 }, LS = { 75, 0, 0 }, RE = { 115, 0, 0 }, LE = { 115, 0, 0 }, W = { 12, 35, 0 }, RH = { -8, 0, 0 }, LK = { -10, 0, 0 } },
	},
	-- 奥義
	ultBeast = {
		wind = { RS = { 170, 0, 0 }, LS = { 170, 0, 0 }, RE = { 40, 0, 0 }, LE = { 40, 0, 0 }, W = { 25, 0, 0 }, RH = { 50, 0, 0 }, LH = { 50, 0, 0 }, RK = { -80, 0, 0 }, LK = { -80, 0, 0 } },
		hit = { RS = { -40, 0, 0 }, LS = { -40, 0, 0 }, W = { -45, 0, 0 }, RH = { -40, 0, 0 }, LH = { 70, 0, 0 }, LK = { -50, 0, 0 } },
	},
	ultFlame = {
		wind = { RS = { 175, 0, 0 }, LS = { 175, 0, 0 }, RE = { 20, 0, 0 }, LE = { 20, 0, 0 }, W = { 25, 0, 0 }, RH = { 20, 0, 0 }, LH = { -10, 0, 0 } },
		hit = { RS = { 110, 0, 0 }, LS = { 110, 0, 0 }, W = { -30, 0, 0 }, RH = { 45, 0, 0 }, LH = { 45, 0, 0 }, RK = { -70, 0, 0 }, LK = { -70, 0, 0 } },
	},
	ultMagnet = {
		wind = { RS = { 60, 0, 0 }, LS = { 60, 0, 0 }, RE = { 120, 0, 0 }, LE = { 120, 0, 0 }, W = { 15, 0, 0 }, RH = { 30, 0, 0 }, LH = { 30, 0, 0 }, RK = { -50, 0, 0 }, LK = { -50, 0, 0 } },
		hit = { RS = { 100, 0, 0 }, LS = { 100, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { -20, 0, 0 }, RH = { -20, 0, 0 }, LH = { 40, 0, 0 } },
	},
}

-- エモートの うごき（キーを じゅんばんに つなぐ）
-- 奥義の しめ（さいごの 大わざ）
M.ultBeastFin = {
	wind = { RS = { 175, 25, 0 }, LS = { 175, -25, 0 }, RE = { 50, 0, 0 }, LE = { 50, 0, 0 }, W = { 25, 0, 0 }, RH = { 40, 0, 0 }, RK = { -70, 0, 0 }, LH = { -10, 0, 0 }, LK = { -30, 0, 0 } },
	hit = { RS = { -20, -30, 0 }, LS = { -20, 30, 0 }, RE = { 10, 0, 0 }, LE = { 10, 0, 0 }, W = { -50, 0, 0 }, RH = { 80, 0, 0 }, RK = { -100, 0, 0 }, LH = { -15, 0, 0 }, LK = { -25, 0, 0 } },
}
M.ultFlameFin = {
	wind = { RS = { 60, 0, 0 }, LS = { 60, 0, 0 }, RE = { 130, 0, 0 }, LE = { 130, 0, 0 }, W = { 10, 50, 0 }, RH = { 40, 0, 0 }, RK = { -70, 0, 0 }, LK = { -40, 0, 0 } },
	hit = { RS = { 95, 0, 0 }, LS = { 95, 0, 0 }, RE = { -5, 0, 0 }, LE = { -5, 0, 0 }, RW = { 60, 0, 0 }, LW = { 60, 0, 0 }, W = { -20, -30, 0 }, LH = { 45, 0, 0 }, LK = { -40, 0, 0 }, RH = { -30, 0, 0 } },
}
M.ultMagnetFin = {
	wind = { RS = { 180, 0, 0 }, LS = { 180, 0, 0 }, RE = { 20, 0, 0 }, LE = { 20, 0, 0 }, W = { 30, 0, 0 }, RH = { 10, 0, 0 }, LH = { -15, 0, 0 } },
	hit = { RS = { 50, 0, 0 }, LS = { 50, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { -55, 0, 0 }, RH = { 75, 0, 0 }, LH = { 75, 0, 0 }, RK = { -110, 0, 0 }, LK = { -110, 0, 0 } },
}

local function k(t: JointPose): JointPose
	return t
end
local E: { [string]: { JointPose } } = {
	-- 奥義の ため：しゃがんで 力を あつめ → むねを はって 一気に ひらく
	powerUp = {
		k({ RS = { 60, 0, 0 }, LS = { 60, 0, 0 }, RE = { 130, 0, 0 }, LE = { 130, 0, 0 }, RW = { -20, 0, 0 }, LW = { -20, 0, 0 }, W = { -20, 0, 0 }, N = { -10, 0, 0 }, RH = { 50, 0, 0 }, LH = { 50, 0, 0 }, RK = { -80, 0, 0 }, LK = { -80, 0, 0 } }),
		k({ RS = { 55, 0, 0 }, LS = { 55, 0, 0 }, RE = { 135, 0, 0 }, LE = { 135, 0, 0 }, RW = { -25, 0, 0 }, LW = { -25, 0, 0 }, W = { -25, 0, 0 }, N = { -12, 0, 0 }, RH = { 55, 0, 0 }, LH = { 55, 0, 0 }, RK = { -88, 0, 0 }, LK = { -88, 0, 0 } }),
		k({ RS = { -35, 0, 0 }, LS = { -35, 0, 0 }, RE = { 30, 0, 0 }, LE = { 30, 0, 0 }, RW = { 25, 0, 0 }, LW = { 25, 0, 0 }, W = { 20, 0, 0 }, N = { 20, 0, 0 }, RH = { 15, 0, 0 }, LH = { 15, 0, 0 }, RK = { -25, 0, 0 }, LK = { -25, 0, 0 } }),
		k({ RS = { -40, 0, 0 }, LS = { -40, 0, 0 }, RE = { 25, 0, 0 }, LE = { 25, 0, 0 }, RW = { 30, 0, 0 }, LW = { 30, 0, 0 }, W = { 22, 0, 0 }, N = { 22, 0, 0 }, RH = { 12, 0, 0 }, LH = { 12, 0, 0 }, RK = { -20, 0, 0 }, LK = { -20, 0, 0 } }),
	},
	-- 手まねき：かた手を 前に、手首から くいくい
	come = {
		k({ RS = { 80, 0, 0 }, RE = { 10, 0, 0 }, W = { 8, -30, 0 }, LS = { -10, 0, 0 } }),
		k({ RS = { 80, 0, 0 }, RE = { 120, 0, 0 }, W = { 8, -30, 0 }, LS = { -10, 0, 0 } }),
		k({ RS = { 80, 0, 0 }, RE = { 10, 0, 0 }, W = { 8, -30, 0 }, LS = { -10, 0, 0 } }),
		k({ RS = { 80, 0, 0 }, RE = { 120, 0, 0 }, W = { 8, -30, 0 }, LS = { -10, 0, 0 } }),
		k({ RS = { 80, 0, 0 }, RE = { 10, 0, 0 }, W = { 8, -30, 0 }, LS = { -10, 0, 0 } }),
	},
	-- ガッツポーズ：しゃがんで ためて、とびあがるように 両うで 上へ
	flex = {
		k({ RS = { -20, 0, 0 }, LS = { -20, 0, 0 }, RE = { 90, 0, 0 }, LE = { 90, 0, 0 }, W = { -20, 0, 0 }, RH = { 40, 0, 0 }, LH = { 40, 0, 0 }, RK = { -70, 0, 0 }, LK = { -70, 0, 0 } }),
		k({ RS = { 175, 0, 0 }, LS = { 175, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 15, 0, 0 } }),
		k({ RS = { 175, 0, 0 }, LS = { 175, 0, 0 }, RE = { 30, 0, 0 }, LE = { 30, 0, 0 }, W = { 18, 0, 0 } }),
		k({ RS = { 175, 0, 0 }, LS = { 175, 0, 0 }, RE = { 0, 0, 0 }, LE = { 0, 0, 0 }, W = { 15, 0, 0 } }),
	},
	-- よゆう：うでぐみ、そっぽを むいて 足で とんとん
	cool = {
		k({ RS = { 70, 0, 0 }, LS = { 70, 0, 0 }, RE = { 120, 0, 0 }, LE = { 120, 0, 0 }, W = { 8, 45, 0 } }),
		k({ RS = { 70, 0, 0 }, LS = { 70, 0, 0 }, RE = { 120, 0, 0 }, LE = { 120, 0, 0 }, W = { 8, 45, 0 }, RH = { 20, 0, 0 }, RK = { -30, 0, 0 } }),
		k({ RS = { 70, 0, 0 }, LS = { 70, 0, 0 }, RE = { 120, 0, 0 }, LE = { 120, 0, 0 }, W = { 8, 45, 0 } }),
		k({ RS = { 70, 0, 0 }, LS = { 70, 0, 0 }, RE = { 120, 0, 0 }, LE = { 120, 0, 0 }, W = { 8, 45, 0 }, RH = { 20, 0, 0 }, RK = { -30, 0, 0 } }),
		k({ RS = { 70, 0, 0 }, LS = { 70, 0, 0 }, RE = { 120, 0, 0 }, LE = { 120, 0, 0 }, W = { 8, 45, 0 } }),
	},
	-- GG：ていねいに おじぎ
	bow = {
		k({ RS = { 0, 0, 0 }, LS = { 0, 0, 0 }, W = { 0, 0, 0 } }),
		k({ RS = { 10, 0, 0 }, LS = { 10, 0, 0 }, W = { -55, 0, 0 } }),
		k({ RS = { 10, 0, 0 }, LS = { 10, 0, 0 }, W = { -55, 0, 0 } }),
		k({ RS = { 0, 0, 0 }, LS = { 0, 0, 0 }, W = { 0, 0, 0 } }),
	},
	-- ナイス：こぶしを ぐっと 前へ 2回
	thumb = {
		k({ RS = { 50, 0, 0 }, RE = { 110, 0, 0 }, W = { -5, 20, 0 } }),
		k({ RS = { 100, 0, 0 }, RE = { 10, 0, 0 }, W = { 5, -15, 0 }, LH = { 15, 0, 0 } }),
		k({ RS = { 60, 0, 0 }, RE = { 100, 0, 0 }, W = { 0, 10, 0 } }),
		k({ RS = { 100, 0, 0 }, RE = { 10, 0, 0 }, W = { 5, -15, 0 }, LH = { 15, 0, 0 } }),
	},
	-- ありがとう：手を 大きく ふる
	wave = {
		k({ RS = { 160, 0, 0 }, RE = { 20, 0, 0 }, W = { 0, -10, 0 } }),
		k({ RS = { 160, 0, 0 }, RE = { 70, 0, 0 }, W = { 0, 10, 0 } }),
		k({ RS = { 160, 0, 0 }, RE = { 20, 0, 0 }, W = { 0, -10, 0 } }),
		k({ RS = { 160, 0, 0 }, RE = { 70, 0, 0 }, W = { 0, 10, 0 } }),
		k({ RS = { 160, 0, 0 }, RE = { 20, 0, 0 }, W = { 0, -10, 0 } }),
	},
	-- ごめん：手を あわせて ぺこぺこ
	apologize = {
		k({ RS = { 75, 0, 0 }, LS = { 75, 0, 0 }, RE = { 110, 0, 0 }, LE = { 110, 0, 0 }, W = { -10, 0, 0 } }),
		k({ RS = { 75, 0, 0 }, LS = { 75, 0, 0 }, RE = { 110, 0, 0 }, LE = { 110, 0, 0 }, W = { -40, 0, 0 } }),
		k({ RS = { 75, 0, 0 }, LS = { 75, 0, 0 }, RE = { 110, 0, 0 }, LE = { 110, 0, 0 }, W = { -10, 0, 0 } }),
		k({ RS = { 75, 0, 0 }, LS = { 75, 0, 0 }, RE = { 110, 0, 0 }, LE = { 110, 0, 0 }, W = { -40, 0, 0 } }),
	},
	-- わはは：のけぞって おなかを かかえ、からだを ゆらす
	laugh = {
		k({ RS = { 25, 0, 0 }, LS = { 25, 0, 0 }, RE = { 100, 0, 0 }, LE = { 100, 0, 0 }, W = { 25, 0, 0 } }),
		k({ RS = { 25, 0, 0 }, LS = { 25, 0, 0 }, RE = { 100, 0, 0 }, LE = { 100, 0, 0 }, W = { -25, 0, 0 }, RK = { -20, 0, 0 }, LK = { -20, 0, 0 } }),
		k({ RS = { 25, 0, 0 }, LS = { 25, 0, 0 }, RE = { 100, 0, 0 }, LE = { 100, 0, 0 }, W = { 25, 0, 0 } }),
		k({ RS = { 25, 0, 0 }, LS = { 25, 0, 0 }, RE = { 100, 0, 0 }, LE = { 100, 0, 0 }, W = { -25, 0, 0 }, RK = { -20, 0, 0 }, LK = { -20, 0, 0 } }),
	},
	-- すごい：びっくりして 両手を あげ、うしろへ のけぞる
	wow = {
		k({ RS = { 30, 0, 0 }, LS = { 30, 0, 0 }, W = { -10, 0, 0 } }),
		k({ RS = { 165, 0, 0 }, LS = { 165, 0, 0 }, RE = { 30, 0, 0 }, LE = { 30, 0, 0 }, W = { 25, 0, 0 }, LH = { 30, 0, 0 }, LK = { -40, 0, 0 } }),
		k({ RS = { 150, 0, 0 }, LS = { 150, 0, 0 }, RE = { 50, 0, 0 }, LE = { 50, 0, 0 }, W = { 20, 0, 0 }, LH = { 30, 0, 0 }, LK = { -40, 0, 0 } }),
		k({ RS = { 165, 0, 0 }, LS = { 165, 0, 0 }, RE = { 30, 0, 0 }, LE = { 30, 0, 0 }, W = { 25, 0, 0 }, LH = { 30, 0, 0 }, LK = { -40, 0, 0 } }),
	},
	-- むかっ：こぶしを にぎって じだんだ
	stomp = {
		k({ RS = { -20, 0, 0 }, LS = { -20, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 }, W = { -15, 0, 0 }, RH = { 70, 0, 0 }, RK = { -90, 0, 0 } }),
		k({ RS = { -20, 0, 0 }, LS = { -20, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 }, W = { -15, 0, 0 } }),
		k({ RS = { -20, 0, 0 }, LS = { -20, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 }, W = { -15, 0, 0 }, LH = { 70, 0, 0 }, LK = { -90, 0, 0 } }),
		k({ RS = { -20, 0, 0 }, LS = { -20, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 }, W = { -15, 0, 0 } }),
		k({ RS = { -20, 0, 0 }, LS = { -20, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 }, W = { -15, 0, 0 }, RH = { 70, 0, 0 }, RK = { -90, 0, 0 } }),
	},
	-- えーん：うつむいて 目を こする
	cry = {
		k({ RS = { 120, 0, 0 }, LS = { 105, 0, 0 }, RE = { 140, 0, 0 }, LE = { 125, 0, 0 }, W = { -25, 0, 0 } }),
		k({ RS = { 105, 0, 0 }, LS = { 120, 0, 0 }, RE = { 125, 0, 0 }, LE = { 140, 0, 0 }, W = { -25, 0, 0 } }),
		k({ RS = { 120, 0, 0 }, LS = { 105, 0, 0 }, RE = { 140, 0, 0 }, LE = { 125, 0, 0 }, W = { -25, 0, 0 } }),
		k({ RS = { 105, 0, 0 }, LS = { 120, 0, 0 }, RE = { 125, 0, 0 }, LE = { 140, 0, 0 }, W = { -25, 0, 0 } }),
	},
}

-- R15 の 関節（親の パーツ名 → 関節名）
local R15 = {
	RS = { "RightUpperArm", "RightShoulder" },
	LS = { "LeftUpperArm", "LeftShoulder" },
	RE = { "RightLowerArm", "RightElbow" },
	LE = { "LeftLowerArm", "LeftElbow" },
	RW = { "RightHand", "RightWrist" },
	LW = { "LeftHand", "LeftWrist" },
	W = { "UpperTorso", "Waist" },
	RT = { "LowerTorso", "Root" },
	N = { "Head", "Neck" },
	RH = { "RightUpperLeg", "RightHip" },
	LH = { "LeftUpperLeg", "LeftHip" },
	RK = { "RightLowerLeg", "RightKnee" },
	LK = { "LeftLowerLeg", "LeftKnee" },
	RA = { "RightFoot", "RightAnkle" },
	LA = { "LeftFoot", "LeftAnkle" },
}
-- R6（ひじ・ひざ・こしは ない）
local R6 = {
	RS = { "Torso", "Right Shoulder" },
	LS = { "Torso", "Left Shoulder" },
	RH = { "Torso", "Right Hip" },
	LH = { "Torso", "Left Hip" },
}

-- 関節ごとの バネ { かたさ, ねばり }。
-- 体の 中心ほど かたく（先に うごく）、手首・首ほど やわらかく（おくれて ついてくる）。
-- これで「こし → かた → ひじ → 手首」の じゅんに 力が つたわる、むちのような うごきになる。
local SPRING: { [string]: { number } } = {
	RT = { 74, 0.8 },
	W = { 60, 0.62 },
	N = { 36, 0.62 },
	RS = { 56, 0.56 },
	LS = { 56, 0.56 },
	RE = { 46, 0.52 },
	LE = { 46, 0.52 },
	RW = { 30, 0.46 },
	LW = { 30, 0.46 },
	RH = { 60, 0.72 },
	LH = { 60, 0.72 },
	RK = { 54, 0.72 },
	LK = { 54, 0.72 },
	RA = { 42, 0.7 },
	LA = { 42, 0.7 },
	DROP = { 50, 0.75 }, -- こしの しずみ（たかさ）
}

type Joint = { inst: Instance, r6: boolean, left: boolean }
type Spr = { p: { number }, v: { number } }

local function joints(char: Model): { [string]: Joint }
	local out: { [string]: Joint } = {}
	local r15 = char:FindFirstChild("UpperTorso") ~= nil
	for key, path in (r15 and R15 or R6) :: { [string]: { string } } do
		local part = char:FindFirstChild(path[1])
		local j = part and part:FindFirstChild(path[2])
		if j and (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) then
			out[key] = { inst = j, r6 = not r15, left = string.sub(key, 1, 1) == "L" }
		end
	end
	return out
end

local function rotOf(j: Joint, v: { number }): CFrame
	local x, y, z = math.rad(v[1]), math.rad(v[2]), math.rad(v[3])
	if j.r6 then
		-- R6 の かた・こしは Z が 前後
		return CFrame.Angles(0, 0, j.left and -x or x)
	end
	return CFrame.Angles(x, y, z)
end

local function lerpV(a: { number }?, b: { number }?, k: number): { number }
	local A = a or { 0, 0, 0 }
	local B = b or { 0, 0, 0 }
	return { A[1] + (B[1] - A[1]) * k, A[2] + (B[2] - A[2]) * k, A[3] + (B[3] - A[3]) * k }
end

local function lerpPose(a: JointPose, b: JointPose, k: number): JointPose
	local out: JointPose = {}
	for key in a do
		out[key] = lerpV(a[key], b[key], k)
	end
	for key in b do
		if not out[key] then
			out[key] = lerpV(a[key], b[key], k)
		end
	end
	return out
end

local function clamp01(k: number): number
	return math.clamp(k, 0, 1)
end
-- なめらかな 出入り（はじめも おわりも ゆっくり）
local function smoother(k: number): number
	k = clamp01(k)
	return k * k * k * (k * (k * 6 - 15) + 10)
end
-- いっきに ふりぬく（はじめ 速く）
local function snap(k: number): number
	k = clamp01(k)
	return 1 - (1 - k) ^ 3
end

local function g(T: JointPose, key: string): { number }
	local v = T[key]
	if not v then
		v = { 0, 0, 0 }
		T[key] = v
	end
	return v
end

type Run = {
	t0: number,
	mv: Move,
	s: number,
	a: number,
	h: number,
	js: { [string]: Joint },
	seq: { JointPose }?,
	sp: { [string]: Spr },
	last: number,
	w: number,
	w0: number,
	wrote: { [string]: CFrame },
	cock: { number },
	tremble: boolean?,
	pauseUntil: number?,
	frozenT: number?,
}

local running: { [Model]: Run } = {}
local conn: RBXScriptConnection? = nil
local flips: { [Model]: { t0: number, dur: number, root: Instance, js: { [string]: Joint }, dir: number } } = {}

-- いまの すがた（歩き・まちポーズ）から バネを はじめる
local function initSprings(js: { [string]: Joint }, old: Run?): { [string]: Spr }
	local sp: { [string]: Spr } = {}
	for key, j in js do
		local prev = old and old.sp[key]
		if prev then
			sp[key] = prev
		else
			local p = { 0, 0, 0 }
			if not j.r6 then
				pcall(function()
					local x, y, z = ((j.inst :: any).Transform :: CFrame):ToEulerAnglesXYZ()
					p = { math.deg(x), math.deg(y), math.deg(z) }
				end)
			end
			sp[key] = { p = p, v = { 0, 0, 0 } }
		end
	end
	sp.DROP = (old and old.sp.DROP) or { p = { 0, 0, 0 }, v = { 0, 0, 0 } }
	return sp
end

-- 手首の ため（ふる 方向と はんたいに しなる）
local function cockOf(mv: Move): { number }
	local out = {}
	for i, side in { "R", "L" } do
		local a = mv.wind[side .. "S"]
		local b = mv.hit[side .. "S"]
		local swing = (b and b[1] or 0) - (a and a[1] or 0)
		out[i] = math.clamp(-swing * 0.22, -35, 35)
	end
	return out
end

-- その しゅんかんの「めざす ポーズ」と 重み
local function targetAt(r: Run, t: number): (JointPose, number, number, number)
	local total = r.s + r.a + r.h
	local seq = r.seq
	if seq then
		local u = t / total
		local pose: JointPose
		local w = 1
		if u < 0.12 then
			pose = lerpPose({}, seq[1], 1)
		elseif u > 0.85 then
			pose = lerpPose(seq[#seq], {}, smoother((u - 0.85) / 0.15))
			w = 1 - smoother((u - 0.85) / 0.15)
		else
			local x = (u - 0.12) / 0.73 * (#seq - 1)
			local i = math.clamp(math.floor(x) + 1, 1, math.max(1, #seq - 1))
			pose = lerpPose(seq[i], seq[math.min(#seq, i + 1)], smoother(x - (i - 1)))
		end
		return pose, w, -1, 0
	end
	local mv = r.mv
	if t < r.s then
		-- ふりかぶり：ため を すこし 長めに 見せる（85% で とどいて 一瞬 とまる）
		local k = smoother(t / math.max(0.06, r.s * 0.85))
		return lerpPose({}, mv.wind, k), 1, 0, k
	elseif t < r.s + r.a then
		local k = snap((t - r.s) / math.max(0.01, r.a))
		return lerpPose(mv.wind, mv.hit, k), 1, 1, k
	end
	-- ふりぬいた あと：すこし 力を ぬいて、さいごに 歩きへ もどる
	local th = clamp01((t - r.s - r.a) / math.max(0.01, r.h))
	local relax = smoother((th - 0.15) / 0.85) * 0.4
	local w = th < 0.45 and 1 or 1 - smoother((th - 0.45) / 0.55)
	return lerpPose({}, mv.hit, 1 - relax), w, 2, relax
end

-- こし・首・手首・足首の うごきを たす
local function secondary(T: JointPose, r: Run, phase: number, k: number, t: number)
	-- こし：ひねりの 45%・前かがみの 28% は こし（Root）が 先に うけもつ
	local W = g(T, "W")
	local rx, ry = W[1] * 0.28, W[2] * 0.45
	local RT = g(T, "RT")
	RT[1] += rx
	RT[2] += ry
	W[1] -= rx
	W[2] *= 0.62
	-- 足は ねじれない ように もどす（足が 地面に ついたまま）
	for _, h in { "RH", "LH" } do
		local v = g(T, h)
		v[1] -= rx
		v[2] -= ry
	end
	-- 首：体が ひねっても 顔は あいてを 見る
	local N = g(T, "N")
	N[1] -= (W[1] + rx) * 0.6
	N[2] -= (W[2] + ry) * 0.5
	-- 手首：ふりかぶりで しなって、ふりぬきで ピッと かえす
	if phase >= 0 then
		for i, side in { "R", "L" } do
			local cock = r.cock[i]
			local v = cock
			if phase == 0 then
				v = cock * k
			elseif phase == 1 then
				v = cock + (-0.6 * cock - cock) * k
			else
				v = -0.6 * cock * (1 - clamp01(k * 2.5))
			end
			local wr = g(T, side .. "W")
			wr[1] += v
			local e = T[side .. "E"]
			if e and e[1] > 80 then
				wr[1] += (e[1] - 80) * 0.15
			end
		end
	end
	-- 足首：けりあしは つまさきを のばし、ふんばる あしは 足のうらを 地面へ
	for _, side in { "R", "L" } do
		local h = T[side .. "H"]
		local kn = T[side .. "K"]
		local hx, kx = h and h[1] or 0, kn and kn[1] or 0
		local a = g(T, side .. "A")
		if hx > 45 and kx > -45 then
			a[1] += -25
		else
			-- こしの かたむき（RT）も ふくめて、すねの 角度ぶん もどす
			a[1] += math.clamp(-(hx + kx + RT[1]), -30, 45)
		end
	end
	-- ひざを まげたら こしが しずむ
	local rk, lk = T.RK, T.LK
	local bend = math.min(rk and -rk[1] or 0, lk and -lk[1] or 0)
	T.DROP = { math.clamp(bend / 100, 0, 1) * 0.35, 0, 0 }
	-- 奥義の ため：力が こもって ぷるぷる
	if r.tremble and phase <= 0 then
		local amp = 2.2
		for n, key in { "RS", "LS", "W", "RE", "LE" } do
			local v = g(T, key)
			v[1] += math.noise(t * 22, n * 3.1) * amp
			v[2] += math.noise(n * 2.3, t * 22) * amp
		end
	end
end

local function stepSprings(r: Run, T: JointPose, dt: number)
	if dt <= 0 then
		return
	end
	dt = math.min(dt, 0.1)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for key, sp in r.sp do
		local cfg = SPRING[key] or SPRING.RS
		local om, z = cfg[1], cfg[2]
		local tg = T[key] or { 0, 0, 0 }
		local p, v = sp.p, sp.v
		for _ = 1, n do
			for i = 1, 3 do
				local acc = om * om * (tg[i] - p[i]) - 2 * z * om * v[i]
				v[i] += acc * h
				p[i] += v[i] * h
			end
		end
	end
end

local function stepRun(char: Model, r: Run, now: number)
	local pz = r.pauseUntil
	local paused = pz ~= nil and now < pz
	local t = paused and (r.frozenT or 0) or (now - r.t0)
	local dt = paused and 0 or (now - r.last)
	r.last = now
	local T, w, phase, k = targetAt(r, t)
	secondary(T, r, phase, k, t)
	stepSprings(r, T, dt)
	-- はじめの 0.06 秒で 歩きから なめらかに のりうつる
	local wIn = r.w0 + (1 - r.w0) * smoother(t / 0.06)
	r.w = math.min(w, wIn)
	local drop = r.sp.DROP.p[1]
	for key, j in r.js do
		if key == "RT" and flips[char] then
			continue
		end
		local sp = r.sp[key]
		local cf = rotOf(j, sp.p)
		if key == "RT" then
			cf = CFrame.new(0, -drop, 0) * cf
		end
		pcall(function()
			local inst = j.inst :: any
			local cur: CFrame = inst.Transform
			-- アニメが うごかして いない 関節は、まっすぐを もとに する
			local prev = r.wrote[key]
			local base = (prev and cur == prev) and CFrame.identity or cur
			local out = r.w >= 0.999 and cf or base:Lerp(cf, r.w)
			inst.Transform = out
			r.wrote[key] = out
		end)
	end
end

local function stepAll()
	local now = os.clock()
	for char, r in running do
		if not char.Parent then
			running[char] = nil
			continue
		end
		local pz = r.pauseUntil
		local t = (pz and now < pz) and (r.frozenT or 0) or (now - r.t0)
		if t >= r.s + r.a + r.h then
			running[char] = nil
			-- アニメの ない 関節は まっすぐに もどす
			for key, j in r.js do
				local prev = r.wrote[key]
				pcall(function()
					local inst = j.inst :: any
					if prev and inst.Transform == prev then
						inst.Transform = CFrame.identity
					end
				end)
			end
			continue
		end
		stepRun(char, r, now)
	end
	-- 2だんジャンプの くるりん（体ごと 1回転 ＋ ひざを かかえる）
	for char, fl in flips do
		local t = now - fl.t0
		if not char.Parent or t >= fl.dur then
			flips[char] = nil
			pcall(function()
				(fl.root :: any).Transform = CFrame.identity
			end)
			continue
		end
		local k = t / fl.dur
		local spin = 1 - (1 - k) ^ 2 -- はじめ 速く、おわり ふわっと
		local tuck = math.sin(math.pi * k)
		pcall(function()
			(fl.root :: any).Transform = CFrame.new(0, tuck * 0.4, 0) * CFrame.Angles(-math.pi * 2 * spin * fl.dir, 0, 0)
		end)
		if not running[char] then
			for key, v in { RH = { 80, 0, 0 }, LH = { 70, 0, 0 }, RK = { -110, 0, 0 }, LK = { -100, 0, 0 }, RS = { 40, 0, 0 }, LS = { 40, 0, 0 }, RE = { 60, 0, 0 }, LE = { 60, 0, 0 } } do
				local j = fl.js[key]
				if j then
					pcall(function()
						(j.inst :: any).Transform = rotOf(j, { v[1] * tuck, 0, 0 })
					end)
				end
			end
		end
	end
	if next(running) == nil and next(flips) == nil and conn then
		conn:Disconnect()
		conn = nil
	end
end

local function ensureConn()
	if not conn then
		-- アニメ（Animator）が 関節を 書いた あとに 上書きする
		local ok, sig = pcall(function()
			return (RunService :: any).PreSimulation
		end)
		conn = ((ok and sig) or RunService.Stepped):Connect(stepAll)
	end
end

-- 2だんジャンプの 回転（R15 だけ。見た目だけで あたり判定は かわらない）
function Pose.flip(char: Model?, dur: number?, dir: number?)
	if not char then
		return
	end
	local lt = char:FindFirstChild("LowerTorso")
	local root = lt and lt:FindFirstChild("Root")
	if not root or not (root:IsA("Motor6D") or root:IsA("AnimationConstraint")) then
		return
	end
	flips[char] = { t0 = os.clock(), dur = dur or 0.42, root = root, js = joints(char), dir = dir or 1 }
	ensureConn()
end

local function start(char: Model, mv: Move, s: number, a: number, h: number, seq: { JointPose }?, tremble: boolean?)
	local js = joints(char)
	if next(js) == nil then
		return
	end
	-- つづけて 出した わざは、前の うごきの いきおいを ひきつぐ（1→2→3 が つながる）
	local old = running[char]
	running[char] = {
		t0 = os.clock(),
		mv = mv,
		s = s,
		a = a,
		h = h,
		js = js,
		seq = seq,
		sp = initSprings(js, old),
		last = os.clock(),
		w = old and old.w or 0,
		w0 = old and old.w or 0,
		wrote = old and old.wrote or {},
		cock = cockOf(mv),
		tremble = tremble,
	}
	ensureConn()
end

-- startup … ふりかぶる時間、active … ふりきる時間、hold … のこす時間
function Pose.play(char: Model?, fx: string, startup: number, active: number, hold: number)
	if not char then
		return
	end
	local mv = M[fx] or M.punch
	start(char, mv, math.max(0.06, startup), math.max(0.06, active), math.max(0.15, hold), nil, string.sub(fx, 1, 3) == "ult")
end

-- 奥義の しめ（なければ その 奥義の うごき）
function Pose.finisher(fx: string): string
	return M[fx .. "Fin"] and fx .. "Fin" or fx
end

-- ヒットストップ：うごきを dur 秒 止めて、そのあと つづきから
function Pose.hold(char: Model?, dur: number)
	local r = char and running[char]
	if not r then
		return
	end
	local now = os.clock()
	if r.pauseUntil and now < r.pauseUntil then
		local more = math.max(0, now + dur - r.pauseUntil)
		r.pauseUntil += more
		r.t0 += more
		return
	end
	r.frozenT = now - r.t0
	r.pauseUntil = now + dur
	r.t0 += dur
end

-- エモート（いくつもの キーを つなぐ うごき）
function Pose.emote(char: Model?, name: string, dur: number)
	if not char then
		return
	end
	local seq = E[name]
	if not seq then
		return
	end
	start(char, M.punch, dur * 0.3, dur * 0.3, dur * 0.4, seq, name == "powerUp")
end

-- 奥義の ため（時間が 止まって いる あいだ）
function Pose.powerUp(char: Model?, dur: number)
	Pose.emote(char, "powerUp", dur)
end

-- テスト用
Pose._moves = M
Pose._emotes = E
Pose._step = stepAll
Pose._running = running

return Pose
