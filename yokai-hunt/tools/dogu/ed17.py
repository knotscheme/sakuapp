import os; exec(open(os.environ['S']+'/e70.py').read())
ed('rbx/src/client/Puppet.luau',("	if wear then self.skin = skin; self.dangle","	for _, k in { \"L\", \"R\" } do rest[\"Sh\" .. k] = rest[\"UpperArm\" .. k] end -- 肩の間の骨。肩掛けがここから垂れる\n	if wear then self.skin = skin; self.dangle"),
("return X[self.index[n]] end, function(n: string, w: CFrame)","local i = self.index[n]; return i and X[i] or self.extra[n] end, function(n: string, w: CFrame)"))
