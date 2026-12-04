# 技エフェクト（連番のスプライトシート）用プロンプト

コードで描いた図形の演出をやめて、1コマずつ描いたエフェクトをコマ送りで再生するための絵。

- 1枚に 8コマ（横4×縦2、左上→右→下の段）。理想は 1024×512。
- 背景は真っ黒（#000000）。黒を透明にして使う（明るさ＝不透明度にして、色を戻す）。
- コマの位置・大きさのずれは、取りこみ時に1コマずつ中心をそろえる。

## 共通プロンプト（[EFFECT] を下の表の文に差しかえる）
```
pixel art visual effect sprite sheet for a 2D fantasy RPG, 8 animation frames arranged in a 4 columns by 2 rows grid, read left to right then top to bottom, each frame is the same square size with the effect centered, showing one continuous animation from start to finish: [EFFECT]. 16-bit JRPG style, crisp hard-edged pixels, bold bright colors with a white-hot core and darker outer edges, strong silhouette, high contrast, dynamic and powerful, solid pure black background #000000, no characters, no text, no grid lines, no border
```

| No | ファイル名 | 用途 | [EFFECT] |
|---|---|---|---|
| 1 | fx_hit_fire.png | 火の技が当たる | a fire impact: a small spark appears, bursts into a ring of flames and embers, then fades into smoke |
| 2 | fx_hit_water.png | 水の技が当たる | a water impact: a droplet hits, a splash crown of water bursts upward with droplets, then ripples and fades |
| 3 | fx_hit_grass.png | 草の技が当たる | a nature impact: green energy hits, sharp leaves and thorny vines burst outward, then leaves scatter and fade |
| 4 | fx_hit_light.png | 光の技が当たる | a holy light impact: a bright star flash, a cross-shaped burst of golden light with sparkles, then fades into glitter |
| 5 | fx_hit_dark.png | 闇の技が当たる | a dark magic impact: a purple orb hits, a jagged burst of shadow energy with purple lightning, then dissolves into dark mist |
| 6 | fx_ult_fire.png | 火の奥義 | a huge meteor explosion: a fireball slams down, a giant mushroom of fire and smoke erupts, flames and debris fly, then fades to smoke |
| 7 | fx_ult_water.png | 水の奥義 | a huge tidal geyser: water gathers, a massive pillar of water and foam erupts upward with a big wave crash, then splashes down |
| 8 | fx_ult_grass.png | 草の奥義 | a huge thorn eruption: the ground cracks, giant thorny vines and roots burst upward like spears, flowers and leaves explode, then retract |
| 9 | fx_ult_light.png | 光の奥義 | a huge holy pillar: a beam of golden light descends from the sky, explodes into a radiant dome with rings and feathers, then fades into sparkles |
| 10 | fx_ult_dark.png | 闇の奥義 | a huge black hole: a dark vortex forms, swirls and pulls in purple energy, collapses to a point, then explodes outward in a shadow blast |
| 11 | fx_slash.png | 爪・斬撃 | three sharp white claw slash marks swiping diagonally with motion trails and sparks, then fading |
| 12 | fx_charge.png | 技をためる | a magical power charge aura: glowing energy particles spiral upward from a ring on the ground, growing brighter, ending in a flash |
| 13 | fx_buff.png | 秘術・強化 | a golden power-up aura: rising golden light columns and upward arrows with sparkles surrounding an empty center, pulsing then fading |

優先順：1〜5（当たった時）→ 6〜10（奥義）→ 11〜13。
