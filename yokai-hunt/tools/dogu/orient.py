import bpy, bmesh, sys
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=sys.argv[1]); pre=sys.argv[2:]
for o in bpy.data.objects:
    if o.type!='MESH' or (pre and not any(o.name.startswith(p) for p in pre)): continue
    bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); seen=set(); bad=tot=0
    for f in bm.faces:
        if f in seen: continue
        st=[f]; seen.add(f); isl=[]
        while st:
            g=st.pop(); isl.append(g)
            for e in g.edges:
                for h in e.link_faces:
                    if h not in seen: seen.add(h); st.append(h)
        closed=all(len(e.link_faces)==2 for g in isl for e in g.edges); c=sum((g.calc_center_median() for g in isl), start=isl[0].calc_center_median()*0)/len(isl)
        v=sum((g.calc_center_median()-c).dot(g.normal)*g.calc_area() for g in isl); tot+=len(isl)
        if v<-1e-7: bad+=len(isl)
        if len(isl)>8 and v<-1e-7: print('  逆', o.name, len(isl), '閉' if closed else '開', round(v,4))
    if bad: print(o.name, bad, '/', tot)
