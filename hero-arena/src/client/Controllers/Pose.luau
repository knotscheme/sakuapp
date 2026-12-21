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
local function k(t: JointPose): JointPose
	return t
end
local E: { [string]: { JointPose } } = {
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
	W = { "UpperTorso", "Waist" },
	RH = { "RightUpperLeg", "RightHip" },
	LH = { "LeftUpperLeg", "LeftHip" },
	RK = { "RightLowerLeg", "RightKnee" },
	LK = { "LeftLowerLeg", "LeftKnee" },
}
-- R6（ひじ・ひざ・こしは ない）
local R6 = {
	RS = { "Torso", "Right Shoulder" },
	LS = { "Torso", "Left Shoulder" },
	RH = { "Torso", "Right Hip" },
	LH = { "Torso", "Left Hip" },
}

type Joint = { inst: Instance, r6: boolean, left: boolean }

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

local running: { [Model]: { t0: number, mv: Move, s: number, a: number, h: number, js: { [string]: Joint } } } = {}
local conn: RBXScriptConnection? = nil
local flips: { [Model]: { t0: number, dur: number, root: Instance, js: { [string]: Joint }, dir: number } } = {}

local function ease(k: number): number
	return 1 - (1 - k) ^ 3
end

local function stepAll()
	local now = os.clock()
	for char, r in running do
		if not char.Parent then
			running[char] = nil
			continue
		end
		-- ヒットストップ中は その しゅんかんで 止める
		local pz = (r :: any).pauseUntil
		local t = (pz and now < pz) and (r :: any).frozenT or (now - r.t0)
		local total = r.s + r.a + r.h
		if t >= total then
			running[char] = nil
			continue
		end
		local seq = (r :: any).seq :: { JointPose }?
		if seq then
			-- 0 → キー1 → キー2 … → 0（はじめ 12%、おわり 15% で 出入り）
			local u = t / total
			local from: JointPose, to: JointPose, kk: number
			if u < 0.12 then
				from, to, kk = {}, seq[1], ease(u / 0.12)
			elseif u > 0.85 then
				from, to, kk = seq[#seq], {}, ease((u - 0.85) / 0.15)
			else
				local x = (u - 0.12) / 0.73 * (#seq - 1)
				local i = math.clamp(math.floor(x) + 1, 1, math.max(1, #seq - 1))
				from, to = seq[i], seq[math.min(#seq, i + 1)]
				kk = ease(math.clamp(x - (i - 1), 0, 1))
			end
			for key, j in r.js do
				local v = lerpV(from[key], to[key], kk)
				pcall(function()
					(j.inst :: any).Transform = rotOf(j, v)
				end)
			end
			continue
		end
		-- 0→wind（ふりかぶり）→hit（ふりぬき）→ しばらく のこして → 0
		local from: JointPose, to: JointPose, k: number, weight: number = r.mv.wind, r.mv.hit, 0, 1
		if t < r.s then
			from, to, k = {}, r.mv.wind, ease(t / math.max(0.01, r.s))
		elseif t < r.s + r.a then
			k = ease((t - r.s) / math.max(0.01, r.a))
		else
			from, to, k = r.mv.hit, r.mv.hit, 1
			local th = (t - r.s - r.a) / math.max(0.01, r.h)
			-- 後半で もとに もどす
			weight = th < 0.45 and 1 or 1 - ease((th - 0.45) / 0.55)
		end
		for key, j in r.js do
			local v = lerpV(from[key], to[key], k)
			if weight < 1 then
				v = { v[1] * weight, v[2] * weight, v[3] * weight }
			end
			pcall(function()
				local inst = j.inst :: any
				inst.Transform = rotOf(j, v)
			end)
		end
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

-- startup … ふりかぶる時間、active … ふりきる時間、hold … のこす時間
function Pose.play(char: Model?, fx: string, startup: number, active: number, hold: number)
	if not char then
		return
	end
	local mv = M[fx] or M.punch
	local js = joints(char)
	if next(js) == nil then
		return
	end
	running[char] = { t0 = os.clock(), mv = mv, s = math.max(0.06, startup), a = math.max(0.06, active), h = math.max(0.15, hold), js = js }
	ensureConn()
end

-- ヒットストップ：うごきを dur 秒 止めて、そのあと つづきから
function Pose.hold(char: Model?, dur: number)
	local r = char and running[char] :: any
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
	local js = joints(char)
	if not seq or next(js) == nil then
		return
	end
	running[char] = { t0 = os.clock(), mv = M.punch, s = dur * 0.3, a = dur * 0.3, h = dur * 0.4, js = js, seq = seq } :: any
	ensureConn()
end

-- テスト用
Pose._moves = M
Pose._emotes = E
Pose._step = stepAll

return Pose
