exec(open('/tmp/claude-0/s/610201669388/scratchpad/six6/a.py').read().split("r=F('rbx/src/shared/Stage.luau')")[0])
r=F('tools/rbx_upload.py')
r('''+glob.glob(f'{A}/ui/*.jpg')); err = []''','''+glob.glob(f'{A}/ui/*.jpg')); err = []
    # 目で見ていない絵は、送らない。python tools/rbx_upload.py look <出力.jpg> で一枚に並べて見てから、本番を動かす
    SEEN = f'{ROOT}/tools/rbx_seen.json'; seen = set(json.load(open(SEEN))) if os.path.exists(SEEN) else set(); fp = lambda p: hashlib.sha256(open(p, 'rb').read()).hexdigest()[:16]
    fresh = [(p, h) for p in fs if p[-4:] in ('.jpg', '.png') for h in [fp(p)] if ids.get(os.path.relpath(p, A), {}).get('h') != h and h not in seen]
    if sys.argv[1:2] == ['look']:
        import cv2, numpy as np; T = []
        for p, h in fresh:
            a = cv2.imread(p, -1); a = np.dstack([a]*3) if a.ndim == 2 else a; a = (a[..., :3]*(a[..., 3:]/255.)+70*(1-a[..., 3:]/255.)).astype(np.uint8) if a.shape[2] == 4 else a; k = 300/max(a.shape[:2]); a = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); q = np.zeros((324, 304, 3), np.uint8); q[:a.shape[0], :a.shape[1]] = a; cv2.putText(q, os.path.basename(p)[:34], (2, 318), 0, .42, (255, 255, 255), 1); T.append(q)
        n_ = 7; T += [np.zeros((324, 304, 3), np.uint8)]*(-len(T) % n_); cv2.imwrite(sys.argv[2], np.vstack([np.hstack(T[i:i+n_]) for i in range(0, len(T), n_)])); json.dump(sorted(seen | {h for _, h in fresh}), open(SEEN, 'w')); print('並べた', len(fresh)); sys.exit()
    if fresh: sys.exit('まだ目で見ていない絵がある（look で並べて見る）: '+', '.join(os.path.basename(p) for p, _ in fresh))'''); r.save()
r=F('rbx/tests/sim.luau')
i=r.t[0].index('local serverDir = dir(')
r('local serverDir = dir("src/server");','''if process.env.STUB then local A_ = env.require(shared.Assets); for _, k in { "img", "snd", "models" } do setmetatable(A_[k], { __index = function() return 1 end }) end end -- 絵と音を、まだ上げていない時の試し
local serverDir = dir("src/server");'''); r.save()
