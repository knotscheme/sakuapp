import subprocess,sys,numpy as np,imageio_ffmpeg,cv2
S=sys.argv[1]; D='/home/user/sakuapp/yokai-hunt/art/rbx/snd/'; rows=[]
for n in sys.argv[2:]:
    x=np.frombuffer(subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-loglevel','error','-i',D+n+'.ogg','-f','s16le','-ac','1','-ar','44100','-'],capture_output=True).stdout,'<i2')/32768.
    F=np.abs(np.array([np.fft.rfft(x[i:i+1024]*np.hanning(1024)) for i in range(0,len(x)-1024,256)]))**2; f=np.fft.rfftfreq(1024,1/44100); p=F.sum(0)
    print(n,round(len(x)/44100,2),'重心',int((p*f).sum()/p.sum()),'200Hz下',round(p[f<200].sum()/p.sum(),2),'2k上',round(p[f>2000].sum()/p.sum(),2),'山ms',int(np.abs(x).argmax()/44.1))
    im=np.clip((10*np.log10(F.T[:300]+1e-6)+30)*3.2,0,255).astype(np.uint8)[::-1]; im=cv2.applyColorMap(cv2.resize(im,(600,220)),cv2.COLORMAP_INFERNO); cv2.putText(im,n,(6,20),0,.6,(255,255,255),1); rows.append(im)
while len(rows)%4: rows.append(rows[0]*0)
cv2.imwrite(S+'/spec.jpg',np.vstack([np.hstack(rows[i:i+4]) for i in range(0,len(rows),4)]))
