# 限定キャラ「はなちん」（コード HANACHAN で入手・シークレット相当）用プロンプト

各プロンプトはそのままコピーして使える完成版。

## 1. はなちん本体（mon_hanachan.png）
```
single character sprite of a rare secret character for a 2D mobile monster-taming RPG, a very cute little girl named Hanachin, full body, standing, facing slightly right, a short medium-length bob haircut with straight blunt bangs (hime-cut style straight fringe) in soft brown hair, big round sparkling eyes and rosy cheeks, a happy innocent smile, wearing cozy fluffy pale pink leopard print pajamas with a long-sleeve top and long pants, the leopard spots in soft rose pink, small pink leopard ears hood or a pink leopard ear headband, fluffy pink slippers, one hand raised like a little cat paw pose, a subtle golden and pink sparkle aura around her to show she is extra special and legendary, wholesome and adorable, cute chibi proportions with a big head, clean thick dark outlines, flat cel shading with soft highlights, vivid but soft pastel colors, game sprite illustration style, centered, solid flat magenta background #FF00FF, no shadows on the ground, no text, no frame, no other objects
```

## 2. 技「ピンクの引っかき」（fx_sec_hana_waza.png）
```
pixel art visual effect sprite sheet for a 2D fantasy RPG, 8 animation frames arranged in a 4 columns by 2 rows grid, read left to right then top to bottom, each frame is the same square size with the effect centered, showing one continuous animation from start to finish: a cute but fierce pink claw scratch attack on an enemy: small pink sparkles gather, a glowing pink leopard paw print flashes, three big curved claw slash marks rip diagonally across the frame in bright hot pink with white-hot edges, a second set of three claw slashes crosses in the opposite direction making an X, the slashes flash bright with a burst of pink hearts and star sparkles, the claw marks break into pink light shards and tiny leopard spot shapes that scatter outward, then pink glitter fades away, hot pink, sakura pink, magenta and white colors with a little gold sparkle. 16-bit JRPG style, crisp hard-edged pixels, bold bright colors with a white-hot core and darker outer edges, strong silhouette, high contrast, dynamic and powerful, solid pure black background #000000, no characters, no text, no grid lines, no border
```

## 3. 奥義の爆発「神豹の降臨」（fx_sec_hana_ult.png）
```
pixel art visual effect sprite sheet for a 2D fantasy RPG, 8 animation frames arranged in a 4 columns by 2 rows grid, read left to right then top to bottom, each frame is the same square size with the effect centered, showing one continuous animation from start to finish: a divine pink leopard god ultimate explosion: a glowing pink and gold magic circle with leopard spot patterns appears on the ground, a pillar of holy pink light shoots up from the circle, a giant glowing leopard paw print made of light slams down in the center, a blinding pink-white flash with a radiant halo and light rays in every direction, a huge ring shockwave of pink fire and gold sparkles blasts outward, giant claw slash marks and pink petals and hearts fly everywhere, then glittering pink and gold light particles slowly drift and fade, hot pink, rose pink, magenta, warm gold and white colors, sacred and overwhelming. 16-bit JRPG style, crisp hard-edged pixels, bold bright colors with a white-hot core and darker outer edges, strong silhouette, high contrast, dynamic and powerful, solid pure black background #000000, no characters, no text, no grid lines, no border
```

## 4. 奥義で画面中を飛びまわる「ピンクのヒョウの神」（hana_god.png）
```
single character sprite of a divine pink leopard god for a 2D fantasy mobile RPG ultimate attack, a huge majestic sacred leopard leaping forward in a dynamic flying pose with all four legs stretched, side view facing right, its body glowing pale pink with rose pink leopard spots, a flowing mane-like trail of pink holy fire and golden light streaming behind it, a radiant golden halo ring behind its head, glowing golden eyes, ornate golden jewelry on its forehead and paws, long flowing tail made of pink flame, sparkles and small pink petals around it, godlike, beautiful and powerful but still a little cute, clean thick dark outlines, cel shading with soft glowing highlights, vivid saturated colors, game sprite illustration style, centered, solid flat magenta background #FF00FF, no ground, no shadow, no text, no frame, no other objects
```

## 使い方
- 1 → assets/raw に置いて、ほかのモンスターと同じ流れでスプライト化（Mon/hana）
- 2・3 → assets/fx/raw/ に置き、tools/fx_sheet.py → tools/fx_embed.py で sec_hana_waza / sec_hana_ult
- 4 → 奥義のときに画面の端から端へ何度も飛ばす（回転・残像・ピンクの火の粉はコードで足す）
