from vues import *
run('b',[1600,1100],[
 dict(name='etats', show=show('etats'), dist=44, fov=40, pitch=42, yaw=0, nomist=1, **at(0,27)),
 dict(name='charmes', show=show('etats'), dist=20, fov=40, pitch=34, yaw=0, nomist=1, **at(13,20)),
 dict(name='charmes2', show=show('etats'), dist=20, fov=40, pitch=34, yaw=0, nomist=1, **at(13,36)),
 dict(name='maisons', show=show('etats'), dist=20, fov=40, pitch=34, yaw=0, nomist=1, **at(-11,20)),
], ss=1.5, nolife=1)
sheet('b',['etats','charmes','charmes2','maisons'],cols=2,w=1000,out='b.jpg')
