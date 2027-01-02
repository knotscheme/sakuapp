import os
exec(open(os.environ['S']+'/e70.py').read())
ed('tools/airobo_make.py',
("worn=(.25, .25, .25, 120.))","worn=(.25, .25, .25, 120.), ridge=(.5, .25, .25, 120.))"),
("one*hx('2b2c38'), one*hx('4b4d60'), st(.30, .78, a))","one*hx('20212a'), one*hx('393b49'), st(.30, .80, a))"),
("one*hx('7d8194'), st(.66, .92, .6*b+.4*a)*.55)","one*hx('6b6f82'), st(.66, .92, .6*b+.4*a)*.5)"),
("one*hx('4e4134')","one*hx('40352a')"),
("    gx, gy = cv2.Sobel(H","    g = mix(one*hx('3c3e4c'), one*hx('7b7f90'), st(.3, .8, b)); put('ridge', g, .3*b, .40+.1*b)\n    gx, gy = cv2.Sobel(H"),
("one*hx('5a4a30'), one*hx('a08a5c')","one*hx('4a3e2a'), one*hx('86734c')"),("one*hx('d3bf8d')","one*hx('b9a679')"),
("one*hx('6b6350'), one*hx('b3a47c')","one*hx('5a513f'), one*hx('948662')"),
("        uv = b.loops.layers.uv.new('UVMap')","""        if bev and edge and edge != mat:      # 縁（直角に近い角）だけに金を残し、面の途中の稜は、擦れた鉄にする
            ei = KEY.index(edge); ri = KEY.index('ridge')
            for f in b.faces:
                if f.material_index == ei:
                    N_ = [g.normal for e in f.edges for g in e.link_faces if g is not f and g.material_index != ei]
                    if N_ and max([p.angle(q, 0) for i, p in enumerate(N_) for q in N_[i+1:]] or [9]) < math.radians(58): f.material_index = ri
        uv = b.loops.layers.uv.new('UVMap')"""),
)
ed('tools/airobo_parts.py',("Z(z)+.3) for z, k in prof[1:]]; hose(h+(f'rib${a}' if a % 180 else f'rib{a}'), P, 1.1, 'worn'","Z(z)+.3) for z, k in prof[1:]]; hose(h+(f'rib${a}' if a % 180 else f'rib{a}'), P, 1.0, 'ridge'"))
