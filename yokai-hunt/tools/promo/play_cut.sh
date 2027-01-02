# 実機の録画（1.mp4〜9.mp4＝受け取った区切り、logo.png＝play_logo.png）から、Roblox の頁向けの 26 秒を作る。録画の置き場で動かす
# 区切り: 元 始め 長さ 左端 幅（16:9に切る。幅1579＝高さいっぱい）
C="5:3.55:1.75:200:1579 1:2.9:1.7:200:1579 2:1.0:2.0:200:1579 2:4.1:1.9:200:1579 2:7.3:1.5:200:1579 3:1.0:1.3:200:1579 3:3.5:1.5:200:1579 4:4.5:2.2:200:1579 5:2.3:4.6:200:1579 6:0.1:2.2:200:1579 7:0.05:2.7:200:1579 7:5.0:2.8:340:980"
I="";F="";n=0;N=$(echo $C | wc -w); T=0
for c in $C; do IFS=: read s a d x w <<< "$c"; h=$(( w*9/16/2*2 )); [ $h -gt 888 ] && h=888; y=$(( (888-h)*71/100 ))
I="$I -ss $a -t $d -i $s.mp4"; F="$F[$n:v]fps=30,crop=$w:$h:$x:$y,scale=1920:1080:flags=lanczos,setsar=1,unsharp=5:5:0.4,tpad=stop_mode=clone:stop_duration=1,trim=0:$d,setpts=PTS-STARTPTS[v$n];[$n:a]aresample=48000,apad,atrim=0:$d,afade=t=in:d=0.05,afade=t=out:st=$(echo "$d-0.07"|bc):d=0.07,asetpts=PTS-STARTPTS[a$n];"; n=$((n+1)); T=$(echo "$T+$d"|bc); done
M="";for i in $(seq 0 $((N-1))); do M="$M[v$i][a$i]"; done
L=$(echo "$T-2.3"|bc)
ffmpeg -v error -y $I -loop 1 -t $T -i logo.png -filter_complex "$F${M}concat=n=$N:v=1:a=1[v][a];[$N:v]format=rgba,fade=in:st=$L:d=0.6:alpha=1[l];[v][l]overlay=0:0,fade=out:st=$(echo "$T-0.35"|bc):d=0.35[o];[a]loudnorm=I=-14:TP=-1.5,afade=t=out:st=$(echo "$T-0.8"|bc):d=0.8[b]" -map "[o]" -map "[b]" -r 30 -t $T -ar 48000 -c:v libx264 -preset fast -crf 19 -pix_fmt yuv420p -c:a aac -b:a 192k -movflags +faststart ad.mp4
echo $T
