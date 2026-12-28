--!strict
-- 七章の海：潮の満ち引きと、灯台の光。サーバーと画面が、同じ時刻から同じ答えを出す
local Umi = { HIGH = -0.75, LOW = -2.05, SHELL = -1.55, ROUND = 34 } -- 水面の高さ（m）と、フジツボの下端、潮のひと巡りの秒
-- 水面の高さ。t: 共通の時刻
function Umi.level(t: number): number return (Umi.HIGH + Umi.LOW) / 2 + (Umi.HIGH - Umi.LOW) / 2 * math.cos(t / Umi.ROUND * 2 * math.pi) end
-- 渡れるか。水面が、フジツボの下端まで下がっている（手の遅れの分だけ、甘く見る）
function Umi.open(t: number): boolean return Umi.level(t) <= Umi.SHELL + 0.06 end
-- 灯台の光：塔から見た向き（度。0 が真っすぐ沖、+ が右手）。半分の幅と、回せる端
Umi.WIDE, Umi.EDGE = 6.5, 24
Umi.ON, Umi.OFF = 9, 5 -- 一人の時：海坊主を照らす秒と、外れている秒
function Umi.dir(tower: { number }, x: number, y: number): number return math.deg(math.atan2(x - tower[1], y - tower[2])) end
function Umi.hit(tower: { number }, beam: number, x: number, y: number): boolean return math.abs(Umi.dir(tower, x, y) - beam) <= Umi.WIDE end
return Umi
