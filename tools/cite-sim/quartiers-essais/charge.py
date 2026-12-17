import sys,json,time,subprocess
from ui1 import *
def charge(src, vide=True, res=600):
    k=json.load(open(src,encoding='utf-8')); k['clock']=int(time.time()*1000)
    if vide: k['queue']=[]; k['buildings']=[b for b in k['buildings'] if b.get('state')!='building']
    if res: k['res']={'wood':res,'brick':res,'marble':res}
    open(OUT+'/k.json','w',encoding='utf-8').write(json.dumps(k))
    sh('am force-stop '+PKG); adb('push',OUT+'/k.json','/data/local/tmp/k.json')
    sh(f"cat /data/local/tmp/k.json | run-as {PKG} sh -c 'cat > files/kingdom.json; echo null > files/focus.json; rm -f files/finished.json files/away.json files/struck.json'")
    adb('reverse','tcp:8081','tcp:8081')
    URL="calamity://?__expo_url=http%3A%2F%2Flocalhost%3A8081&__expo_disable_onboarding=1&__expo_disable_fab=1&__expo_disable_auto_launch=1"
    sh(f"am start -a android.intent.action.VIEW -d '{URL}' {PKG}")
def jour(m='Jour'):
    pass
