from vues import *
ns=['thomas-j010','sophie-j010','thomas-j030','sophie-j030','sophie-j090','sophie-j365']
run('e',[1000,1000],[dict(name=n, show=show(n), dist=d, fov=50, pitch=48, yaw=0, nomist=1, **at(0,-12)) for n,d in zip(ns,(95,95,105,110,130,170))], ss=1.5, nolife=1)
sheet('e',ns,cols=3,w=660,out='e.jpg')
