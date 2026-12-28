import os; S=os.environ['S']; s=open(S+'/kvs.py').read().replace('shogatsu_rig','uragoromo_rig').replace("CAPS['shogatsu']","CAPS['uragoromo']")
s=s.replace("exec(open(S+'/sc2.py').read().split('W,H=560,960')[0].replace('w=sys.argv','w_=sys.argv'))","exec(open(S+'/ugc.py').read().split('exec(base)')[0]); exec(base)")
exec(s)
