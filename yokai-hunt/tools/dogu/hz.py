import os,sys,pickle; S=os.environ['S']; os.environ['STY']=sys.argv[1]; sys.path[:0]=[S,'tools']; import motion
pickle.dump(motion.ALL['hero'](),open(f'{S}/hz_{sys.argv[1]}.pkl','wb'))
