# finds and taps things on the phone screen by their words
import subprocess,sys,re,time
def sh(*a): return subprocess.run(['adb','shell',*a],capture_output=True,text=True,timeout=60).stdout
def dump():
    for _ in range(4):
        sh('uiautomator','dump','/sdcard/u.xml'); x=sh('cat','/sdcard/u.xml')
        if '<node' in x: return x
        time.sleep(1)
    return ''
def find(words,x):
    for w in words:
        for m in re.finditer(r'<node [^>]*>',x):
            n=m.group(0); t=re.search(r' text="([^"]*)"',n).group(1); d=re.search(r'content-desc="([^"]*)"',n).group(1)
            if w.lower() in (t.lower(),d.lower()) or (w.endswith('*') and (t.lower().startswith(w[:-1].lower()) or d.lower().startswith(w[:-1].lower()))):
                a,b,c,e=map(int,re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',n).groups())
                if c>a and e>b: return (a+c)//2,(b+e)//2,w
def tap(words,wait=6,must=True):
    end=time.time()+wait
    while True:
        x=dump(); r=find(words,x)
        if r: sh('input','tap',str(r[0]),str(r[1])); print('tapped',r[2]); return True
        if time.time()>end: break
        time.sleep(.7)
    print('NOT FOUND',words); 
    if must: print('SCREEN:',[t for t in re.findall(r'(?:text|content-desc)="([^"]+)"',x)][:60])
    return False
if __name__=='__main__':
    c=sys.argv[1]
    if c=='hush':
        for w in (['No thanks'],['Got it'],['Accept & continue'],['Use without an account'],['More','Skip']): tap(w,1,False)
    if c=='add':
        for w in (['No thanks'],['Got it'],['Accept & continue'],['Use without an account'],['More','Skip']): tap(w,0,False)
        tap(['More options','Customize and control Google Chrome*','Update available*','More options*'],8); time.sleep(1.5)
        if not tap(['Add to Home screen','Install app','Add to home screen'],3,False):
            sh('input','swipe','700','1700','700','700','300'); time.sleep(1); tap(['Add to Home screen','Install app','Add to home screen'],5)
        time.sleep(2); tap(['Install','Add to Home screen'],3,False); time.sleep(1.5); tap(['Install','Add'],5); time.sleep(3)
        tap(['Add to home screen','Add automatically','Add'],6,False); time.sleep(int(sys.argv[2]) if len(sys.argv)>2 else 5)
    if c=='icon':
        sh('input','keyevent','3'); time.sleep(1.5)
        for k in range(4):
            r=find([sys.argv[2],sys.argv[2]+'*'],dump())
            if r: sh('input','tap',str(r[0]),str(r[1])); print('tapped icon'); sys.exit()
            sh('input','swipe','900','1200','100','1200','200') if k<2 else sh('input','swipe','540','1900','540','500','200'); time.sleep(1.2)
        print('NO ICON',re.findall(r'(?:text|content-desc)="([^"]+)"',dump())[:40])
    if c=='where':
        sh('input','keyevent','3'); time.sleep(1.5)
        for k in range(4):
            r=find([sys.argv[2],sys.argv[2]+'*'],dump())
            if r: time.sleep(1.5); r=find([sys.argv[2],sys.argv[2]+'*'],dump()) or r; print(r[0],r[1]); sys.exit()
            sh('input','swipe','900','1200','100','1200','200'); time.sleep(1.5)
