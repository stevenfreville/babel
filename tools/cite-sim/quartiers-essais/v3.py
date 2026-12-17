from vues import *
O="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/197413944522/scratchpad/etape1/out/"
n=['pixel-maison','thomas-jardin','thomas-carriere','sophie-maison']
run('c',[824,1780],[dict(name=x, show=O+f'pose-{x}-cite.json', place=O+f'pose-{x}.json', wait=150) for x in n], ss=1.5, nolife=1)
sheet('c',n,cols=4,w=500,out='c.jpg')
