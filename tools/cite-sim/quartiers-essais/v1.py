from vues import *
run('a',[900,1200],[dict(name=n, show=show(n), home=[0.1,0.16]) for n in ('thomas-j003','thomas-j030','sophie-j090','sophie-j365','migre-pixel')], ss=1.5, nolife=1)
sheet('a',['thomas-j003','thomas-j030','sophie-j090','sophie-j365','migre-pixel'],cols=3,w=640,out='a.jpg')
