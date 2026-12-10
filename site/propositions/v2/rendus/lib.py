import json, math, subprocess, os
D="C:/Users/Steven-PC/AppData/Local/Temp/claude/s/348830385817/scratchpad"
Y=0.62
def show(n): return f"{D}/cites/{n}.json"
def at(off=0, fwd=0, y=0):
    """off : décale la cible vers la droite de l'image (la tour part à gauche) ; fwd : vers le joueur."""
    return {"x": math.cos(Y)*off + math.sin(Y)*fwd, "z": -math.sin(Y)*off + math.cos(Y)*fwd, "y": y}
def run(name, size, shots, **kw):
    f=f"{D}/{name}.json"
    json.dump({"out":f"{D}/vues/{name}","size":size,"shots":shots,**kw}, open(f,"w"))
    G=os.environ["LOCALAPPDATA"]+"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
    r=subprocess.run([G,"--path",f"{D}/g/game","--resolution","1280x720","res://kingdom.tscn","--",f"--kvues={f}"],capture_output=True,text=True,errors="replace",timeout=560)
    for l in r.stdout.splitlines()+r.stderr.splitlines():
        if l.startswith(("vue","proj")) or "SCRIPT ERROR" in l or "Parse Error" in l: print(l)
def sheet(d, names, cols=3, w=820, out="s.jpg"):
    from PIL import Image, ImageDraw
    ims=[Image.open(f"{D}/vues/{d}/{n}.png").convert("RGB") for n in names]
    ims=[i.resize((w,int(i.height*w/i.width))) for i in ims]
    h=max(i.height for i in ims); rows=-(-len(ims)//cols)
    s=Image.new("RGB",(w*cols,h*rows)); d2=ImageDraw.Draw(s)
    for k,i in enumerate(ims):
        s.paste(i,(k%cols*w,k//cols*h)); d2.text((k%cols*w+8,k//cols*h+8),names[k],fill="black")
    s.save(f"{D}/{out}",quality=86)
