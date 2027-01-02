import sys; from PIL import Image
S='/tmp/claude-0/s/610201669388/scratchpad/h/'
I=[Image.open(S+'ui_'+k+'.png').convert('RGB') for k in sys.argv[1:]]; w,h=I[0].size; H=int(h*1000/w)
b=Image.new('RGB',(2000,H*((len(I)+1)//2)))
for i,m in enumerate(I): b.paste(m.resize((1000,H)),(i%2*1000,i//2*H))
b.save(S+'d.png')
