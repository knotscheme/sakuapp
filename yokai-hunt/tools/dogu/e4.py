exec(open('/tmp/claude-0/s/610201669388/scratchpad/e1.py').read().split("ed('shared/Stage")[0])
ed('client/Sounds.luau',
('	roar_tsuchigumo = {','	roar_shishi = { { { "roar_shishi" }, 1.35, 0.97, 1.02 }, { { "suzu" }, 0.18, 0.42, 0.46, 0.3 } },\n	roar_tsuchigumo = {'),
('	mokugyo = {','	v_shishi = { { { 9113985717 }, 0.9, 0.42, 0.48 }, { { 9113971531, 9125470306 }, 0.6, 0.36, 0.42 }, { cloth, 0.6, 0.42, 0.5 } },\n	hagami = { { { "hagami" }, 1.2, 0.95, 1.04 } }, tame = { { { "tame" }, 1.1, 1, 1 } }, kousen = { { { "kousen" }, 1.4, 1, 1 } }, -- 歯を打つ音、光を溜める音、光線\n	mokugyo = {'),
)
ed('shared/Yokai.luau',
('"tsuchigumo", "jorogumo" }','"tsuchigumo", "jorogumo", "shishi" }'),
('''	jorogumo = { name = "絡新婦", yomi''','''	shishi = { name = "大獅子", yomi = "おおじし", line = "正月の山に下りる、祭りの獣", text = "厄を噛んで食らうという、山ほどの獅子。\\n一年ぶんの厄で腹がふくれると、朝日の前で暴れ出す。", hint = "刃が届くのは、脚と、下がった顔。口に光が集まったら、横へ走るか、懐へ飛びこむ。",
		shots = {
			{ clip = "idle", sec = 2.3, from = { 0.55, 0.10, 1.35 }, to = { 0.42, 0.14, 1.15 }, look = "Chest", sound = "suzu", vol = 0.7, fov = 50 },
			{ clip = "walk", sec = 2.0, from = { -1.1, 0.12, 1.7 }, to = { -0.9, 0.16, 1.5 }, go = 0.35, sound = "oni_step", fov = 54 },
			{ clip = "roar", sec = 4.6, stop = 1.5, go = 0.35, was = 0.35, from = { 0.35, 0.16, 2.3 }, to = { 0.28, 0.2, 2.1 }, voice = true, fov = 58, turn = 12, name = true },
		} },
	jorogumo = { name = "絡新婦", yomi'''),
)
ed('server/World.luau',
('if chapter == Stage.raid and not town then','if town or chapter == Stage.raid then'),
)
