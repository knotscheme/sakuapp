import sys,time,cProfile,pstats; sys.argv=['x','hero']; sys.path.insert(0,'/home/user/sakuapp/yokai-hunt/tools')
import preview_anim as V
q=V.ALL['hero']()['guard'][0][0]; V.draw(q)
t=time.time(); pr=cProfile.Profile(); pr.enable()
for _ in range(4): V.draw(q)
pr.disable(); print((time.time()-t)/4); pstats.Stats(pr).sort_stats('tottime').print_stats(9)
