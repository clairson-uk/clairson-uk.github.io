import http.server,ssl,sys,time,json,os
H=os.path.dirname(os.path.abspath(__file__)); LOG=sys.argv[2]
class S(http.server.BaseHTTPRequestHandler):
    def out(s,b,t='text/html; charset=utf-8',c=200):
        s.send_response(c); s.send_header('Content-Type',t); s.send_header('Content-Length',str(len(b))); s.send_header('Cache-Control','no-store'); s.end_headers(); s.wfile.write(b)
    def do_GET(s):
        open(LOG,'a').write(time.strftime('%T ')+s.path+' '+s.headers.get('User-Agent','')[-60:]+'\n'); p=s.path.split('?')[0]
        if p=='/pro/': time.sleep(.6); return s.out(open(H+'/page.html','rb').read())
        if p=='/pro/clip.mp4': return s.out(open(H+'/clip.mp4','rb').read(),'video/mp4')
        if p=='/favicon.ico': return s.out(b'x','image/x-icon')
        s.out(b'<!DOCTYPE html><meta name=viewport content="width=device-width"><h1>'+p.encode()+b' page</h1>')
    def do_POST(s):
        b=s.rfile.read(int(s.headers.get('Content-Length',0))); open(LOG,'a').write(time.strftime('%T ')+'job start\n'); time.sleep(100 if b'Long' in b else 14); s.out(json.dumps({'ok':True,'body':'x'}).encode(),'application/json'); open(LOG,'a').write(time.strftime('%T ')+'job answered\n')
    def log_message(s,*a): pass
v=http.server.ThreadingHTTPServer(('0.0.0.0',443),S); c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(sys.argv[1]+'/s.crt',sys.argv[1]+'/s.key'); v.socket=c.wrap_socket(v.socket,server_side=True); v.serve_forever()
