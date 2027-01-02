p='tools/nanashi_make.py'; s=open(p).read()
a="    return on, pos, nor, col, a[:, 0]\ndef tile"; assert s.count(a)==1
s=s.replace(a,"    if p['name'] == 'cloth': col = cloth_paint(pos); a = a*0+1\n"+a)
a="def project(p):"; assert s.count(a)==1
s=s.replace(a,'''_CL = {}
def cloth_paint(pos):
    """顔布：設定画の布から、かかった髪と縄と輪郭線を消し、布の丸みに沿って貼る"""
    if not _CL:
        im = fr[100:245, 330:440].copy(); g = im.mean(2); yy, xx = np.mgrid[100:245, 330:440]; bot = np.interp(xx, [345, 365, 372, 385, 400, 410, 422], [228, 228, 231, 234, 232, 228, 228]); ink = (xx > 374) & (xx < 395) & (yy > 130) & (yy < 229); out_ = (xx < 347) | (xx > 420) | (yy < 113) | (yy > bot-1.5)
        dk = (g < 150) & ~ink; dk = cv2.dilate(dk.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0; dk |= (yy > 115) & (yy < 125) | out_; dk &= ~(ink & (yy > 131)); f = cv2.inpaint(im, dk.astype(np.uint8), 4, cv2.INPAINT_TELEA); k_ = cv2.GaussianBlur(dk.astype(np.float32), (0, 0), 1.5)[..., None]; f = f*(1-k_)+cv2.GaussianBlur(f, (0, 0), 2.5)*k_; _CL['im'] = up(np.clip(f, 0, 255).astype(np.uint8)).astype(np.float32)
        x = np.linspace(0, 42, 400); y = 37*np.minimum(x/39, 1.05)**3.4; _CL['s'] = (x, np.r_[0, np.cumsum(np.hypot(np.diff(x), np.diff(y)))])
    x, s_ = _CL['s']; ax = np.abs(pos[:, 0]); q = np.interp(ax, x, s_); e = np.interp(39, x, s_); t = np.where(q < 14, q, 14+(37.6-14)*np.clip((q-14)/(e-14), 0, 1)); px = 383.8+np.sign(pos[:, 0])*t; bot = np.interp(px, [345, 365, 372, 385, 400, 410, 422], [226, 226, 229, 232, 230, 226, 226]); py = np.clip(975-pos[:, 2], 114, bot)
    return np.stack([ndi.map_coordinates(_CL['im'][..., i], [(py-100+.5)*UPS-.5, (px-330+.5)*UPS-.5], order=1, mode='nearest') for i in range(3)], 1)*1.02


'''+a)
open(p,'w').write(s)
