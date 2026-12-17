import os,sys,time
os.environ.update(ANDROID_SERIAL='emulator-5554',EMU_PKG='app.calamity',EMU_OUT=r'C:/Users/Steven-PC/AppData/Local/Temp/claude/s/197413944522/scratchpad/etape1/emu')
sys.path.insert(0,r'C:/Users/Steven-PC/WebstormProjects/calamities/tools/rendus')
from emu import *
def planche(names,out,w=430):
    from PIL import Image
    ims=[Image.open(f"{OUT}/{n}.png").convert('RGB') for n in names]; ims=[i.resize((w,int(i.height*w/i.width))) for i in ims]
    s=Image.new('RGB',(w*len(ims),max(i.height for i in ims)))
    for k,i in enumerate(ims): s.paste(i,(k*w,0))
    s.save(f"{OUT}/{out}.jpg",quality=88)
import emu
_n=emu.nodes
def nodes(tries=6):
    for _ in range(tries):
        sh('rm -f /sdcard/ui.xml'); r=_n()
        if r: return r
        time.sleep(0.7)
    print('(écran illisible)'); return []
emu.nodes=nodes
