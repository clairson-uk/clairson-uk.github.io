# test pages for one question: how long is a home screen app white after the tap? MODE file picks the version.
import http.server,sys,time,os,socketserver,json
D=os.path.dirname(os.path.abspath(__file__)); PORT=int(sys.argv[1]); DELAY=float(sys.argv[2]); LOG=open(sys.argv[3],'a',buffering=1)
mode=lambda: open(D+'/MODE').read().strip()
FILL='<style>'+''.join(f'.x{i}{{color:#eee;background:#060813;padding:{i%9}px}}' for i in range(1500))+'</style>'
JS='<script>var a=0;for(var i=0;i<2e7;i++)a+=i%7;'+''.join(f'function f{i}(x){{return x*{i}+"abcdefghijklmnopqrstuvwxyz"}}' for i in range(5500))+'</script>'
ICON='<link rel="manifest" href="/pro/m.webmanifest"><link rel="apple-touch-icon" href="/pro/icon.png">'
SW='<script>if("serviceWorker" in navigator)navigator.serviceWorker.register("/pro/sw.js",{scope:"/pro/"})</script>'
C='<svg id="cv" style="position:fixed;left:50%;top:50%;width:64px;height:64px;margin:-32px 0 0 -32px" viewBox="0 0 64 64"><circle cx="32" cy="32" r="30" fill="#E9B83A"/></svg>'
CSS='<style>html,body{background:#060813;color:#eee}</style>'
COVER='<style>html::after{content:"";position:fixed;inset:0;z-index:2147482000;background:#060813 url("data:image/svg+xml,%3Csvg xmlns=\'http://www.w3.org/2000/svg\' viewBox=\'0 0 64 64\'%3E%3Ccircle cx=\'32\' cy=\'32\' r=\'30\' fill=\'%23E9B83A\'/%3E%3C/svg%3E") center/64px no-repeat;animation:upgo .3s 10s forwards}html,body{background:#060813}html{color-scheme:dark}#cv{position:fixed;left:50%;top:50%;width:64px;height:64px;margin:-32px 0 0 -32px;z-index:2147481999;pointer-events:none}@keyframes upgo{to{opacity:0;visibility:hidden}}html.up::after{display:none}#first{position:fixed;left:0;top:0;width:100%;margin:0;font-size:1px;line-height:1px;color:#060813;pointer-events:none}</style>'
WORDS='One moment while everything gets ready for you. '*7
FIRST='<p id="first" aria-hidden="true">'+WORDS+'</p><script>document.body.offsetHeight</script>'
def light(m):
    head='<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="color-scheme" content="dark"><title>Dark Test</title><meta name="theme-color" content="#060813"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">'+COVER+ICON+'</head><body>'+C
    if m!='now': head+=FIRST
    tail=SW if m=='floor' else FILL+JS+SW
    return head+'<!--open-->'+tail+f'<h1>READY {m}</h1></body></html>'
def page(m):
    if m in ('now','words','floor'): return light(m)
    if m=='old': return '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Dark Test</title><meta name="theme-color" content="#060813"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">'+CSS+ICON+FILL+'</head><body>'+C+JS+SW+'<h1>READY old</h1></body></html>'
    su=''
    if 'pic' in m: su='<meta name="apple-mobile-web-app-capable" content="yes">'+''.join(f'<link rel="apple-touch-startup-image" media="(device-width: {w}px) and (device-height: {h}px) and (-webkit-device-pixel-ratio: 3) and (orientation: portrait)" href="/pro/open/{w*3}x{h*3}.png">' for w,h in ((390,844),(393,852),(402,874),(420,912),(430,932),(440,956)))
    reg='' if m=='shell' else SW
    return '<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="color-scheme" content="dark"><title>Dark Test</title><meta name="theme-color" content="#060813"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">'+CSS+ICON+su+'</head><body>'+C+'<!--open-->'+FILL+JS+reg+f'<h1>READY {m}</h1></body></html>'
class H(http.server.BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(s,*a): pass
    def do_GET(s):
        p=s.path.split('?')[0]; LOG.write(f'{time.time():.3f} {mode()} {s.path} {s.headers.get("User-Agent","")[:60]}\n'); time.sleep(DELAY); m=mode(); t='text/html; charset=utf-8'
        if p=='/pro/': b=page(m).encode()
        elif p=='/pro/sw.js': b=(b"self.addEventListener('install',()=>self.skipWaiting());self.addEventListener('activate',e=>e.waitUntil(caches.keys().then(k=>Promise.all(k.map(n=>caches.delete(n)))).then(()=>self.registration.unregister())))" if m=='shell' else open(D+('/sw-old.js' if m=='old' else '/sw-new.js'),'rb').read()); t='text/javascript'
        elif p=='/pro/m.webmanifest': b=json.dumps({"name":"Dark Test","short_name":"Dark Test","start_url":"/pro/?app=1","scope":"/pro/","display":"standalone","background_color":"#060813","theme_color":"#060813","icons":[{"src":"/pro/icon.png","sizes":"512x512","type":"image/png"}]}).encode(); t='application/manifest+json'
        elif p=='/pro/icon.png': b=open(D+'/icon.png','rb').read(); t='image/png'
        elif p.startswith('/pro/open/') and os.path.isfile(D+'/open/'+os.path.basename(p)): b=open(D+'/open/'+os.path.basename(p),'rb').read(); t='image/png'
        else: s.send_response(404); s.send_header('Content-Length','0'); s.end_headers(); return
        s.send_response(200); s.send_header('Content-Type',t); s.send_header('Content-Length',str(len(b))); s.send_header('Cache-Control','max-age=86400' if (m=='shell' and p=='/pro/') else 'no-cache'); s.end_headers()
        try: s.wfile.write(b)
        except Exception: pass
class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True
S(('0.0.0.0',PORT),H).serve_forever()
