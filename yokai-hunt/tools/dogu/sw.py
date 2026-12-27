from PIL import Image
r=Image.new('RGB',(2000,860),(26,23,22))
for i,n in enumerate('mumei shiranagashi uemura honeshigure tsujikaze yakusoku'.split()):
    a=Image.open('/home/user/sakuapp/yokai-hunt/art/rbx/ui/sword_%s.png'%n); r.paste(a,(i%2*1000,i//2*285),a)
r.save('/tmp/claude-0/s/610201669388/scratchpad/sw.jpg')
