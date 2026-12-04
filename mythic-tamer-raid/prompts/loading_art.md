# ロード画面の画像プロンプト

レイアウト（横長 16:9）：
- 上の真ん中：タイトルロゴ
- ロゴのすぐ下：ロードバー（画像は作らず、ゲーム側で描く）
- 下半分：7クラスの立ち絵を横一列に並べる（真ん中ほど前・大きく、外側ほど後ろ・小さく）。立ち絵はクラス画面のものを使う
- 背景：全体に敷く。下に7人が立つ地面、上はロゴが読みやすいように暗め

必要な画像は2枚です。

## 1. タイトルロゴ（1枚）
生成サイズ：横長（1536×768 か 2048×1024）。文字がくずれたら何回か作り直して、つづりが正しいものを選んでください。

```
game title logo text "MYTHIC TAMER RAID", fantasy RPG mobile game logo, chunky bold rounded letters stacked in two lines with "MYTHIC TAMER" on top and "RAID" larger below, golden yellow letters with a thick dark navy outline and a second outer white outline, glossy highlight on the top of each letter, subtle orange to gold gradient, a small paw print emblem and a glowing magic crystal as decoration beside the text, a few sparkles, cute and energetic style matching chibi cartoon characters, centered, flat colors with bold outlines, solid flat magenta background #FF00FF, no other text, no characters
```

ネガティブ：
```
misspelled text, extra letters, extra words, blurry text, 3d render, realistic, photo, gradient background, scenery, characters, watermark, signature, frame, white background
```

## 2. 背景（1枚）
生成サイズ：1920×1080（16:9）。

```
fantasy RPG game loading screen background, wide 16:9, bright magical adventure atmosphere, a grassy hilltop meadow in the lower third as an open flat stage for a lineup of characters, distant floating islands, a big crystal-like magic portal glowing softly far in the background center, deep blue to purple twilight sky with stars and soft clouds in the upper half, gentle light rays from the top center, upper center area kept darker and simple for a title logo, cartoon game illustration style matching chibi characters, bold outlines, flat cel shading, clean shapes, low clutter, no characters, no monsters, no text, no UI
```

ネガティブ：
```
characters, people, monsters, text, letters, logo, UI, watermark, signature, frame, 3d render, realistic, photo, noise, jpeg artifacts, busy details
```

## 作ったあと
- ロゴは `logo.png`、背景は `loading_bg.png` で送ってください。
- ロゴの紫はこちらで抜きます。7人の立ち絵の配置・ロードバー・「Loading...」の文字はゲーム側で作ります。
