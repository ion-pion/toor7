# site98.py: the test site. 7100 http; https: 7101 x25519, 7102 only P-256, 7103 only P-384, 7104 TLS 1.2, 7105 a certificate of nobody
import http.server,socketserver,ssl,sys,os,gzip,random,time,threading,urllib.parse
R='/home/claude/w/site/'; CA='/home/claude/ob/nt/ca/'; rnd=random.Random(7); BIG=rnd.randbytes(23_456_789); LOG=open('/tmp/site.log','w')
def page(host):
    return ('''<!doctype html><html><head><title>Proba Toor7-98</title><meta charset="utf-8"></head><body><h1>Pagina de probă</h1>
<p>Un rând cu <b>litere</b> românești: șțăîâ ȘȚĂÎÂ. <a href="/two">A doua pagină</a> <a href="/r1">O redirecționare</a> <a href="/nope">Nu există</a></p>
<p><a href="/song.mp3">Un cântec</a> <a href="/book.pdf">O carte</a> <a href="/big.zip">Un fișier mare</a> <a href="/chunk.bin">Pe bucăți</a> <a href="/cut.zip">Tăiat</a> <a href="/gone.zip">Lipsă</a> <a href="/film.mp4">Un film</a></p>
<img src="/a.jpg" alt="jpeg"><img src="b.png" alt="png"><img src="c.gif" alt="gif"><img src="d.webp" alt="webp">
<form action="/form" method="post"><input name="nume" value="Pion"><input type="submit" value="Trimite"></form>
<p>'''+' '.join('cuvântul %d'%i for i in range(400))+'''</p><img src="/big.jpg" alt="mare"></body></html>''').encode()
class H(http.server.BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(s,*a): LOG.write('%.1f %d %s\n'%(time.time()%1000,s.server.server_port,a[1:])); LOG.flush()
    def b(s,d,t='text/html; charset=utf-8',code=200,h={}):
        if t.startswith('text') and 'gzip' in s.headers.get('Accept-Encoding',''): d=gzip.compress(d); h=dict(h,**{'Content-Encoding':'gzip'})
        s.send_response(code); s.send_header('Content-Type',t); s.send_header('Content-Length',str(len(d)))
        for k in h: s.send_header(k,h[k])
        s.end_headers(); s.wfile.write(d)
    def do_POST(s):
        d=s.rfile.read(int(s.headers['Content-Length'])).decode(); LOG.write('POST '+d+' cookie '+str(s.headers.get('Cookie'))+'\n'); s.b(('<h1>Am primit</h1><p>%s</p>'%d).encode())
    def do_GET(s):
        p=urllib.parse.unquote(s.path)
        if p=='/': s.b(page(''),h={'Set-Cookie':'proba=da; Path=/'})
        elif p=='/two': s.b(b'<title>Doi</title><h1>A doua</h1><p>Cookie: '+str(s.headers.get('Cookie')).encode()+b'</p><p><a href="/">inapoi</a></p>')
        elif p=='/r1': s.b(b'x',code=302,h={'Location':'/two'})
        elif p in ('/book.pdf','/big.zip'): s.b(BIG if p=='/big.zip' else BIG[:300000],'application/octet-stream')
        elif p=='/chunk.bin':
            s.send_response(200); s.send_header('Transfer-Encoding','chunked'); s.end_headers(); i=0; r=random.Random(3)
            while i<3_000_000:
                n=r.choice([1,2,9,15,16,17,255,4096,70000]); d=BIG[i:min(i+n,3_000_000)]; s.wfile.write(b'%x;x=1\r\n'%len(d)+d+b'\r\n'); i+=n
            s.wfile.write(b'0\r\nTrailer: a\r\n\r\n')
        elif p=='/cut.zip': s.send_response(200); s.send_header('Content-Length','500000'); s.end_headers(); s.wfile.write(BIG[:123456]); s.close_connection=True
        elif os.path.exists(R+p[1:]) and p!='/': e=p.split('.')[-1]; s.b(open(R+p[1:],'rb').read(),{'jpg':'image/jpeg','mp3':'audio/mpeg'}.get(e,'image/'+e))
        else: s.b(b'<h1>404</h1><p>nu e aici</p>',code=404)
class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True; allow_reuse_address=True
def go(port,cert=None,group=None,old=False):
    h=S(('0.0.0.0',port),H)
    if cert:
        c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(CA+cert+'.pem',CA+cert+'.key')
        if group: c.set_ecdh_curve(group)
        if old: c.maximum_version=ssl.TLSVersion.TLSv1_2
        h.socket=c.wrap_socket(h.socket,server_side=True,do_handshake_on_connect=False)
    threading.Thread(target=h.serve_forever,daemon=True).start()
if __name__=='__main__':
    go(7100); go(7101,'t'); go(7102,'t','prime256v1'); go(7103,'t','secp384r1'); go(7104,'t',old=True); go(7105,'s')
    open('/tmp/big.zip','wb').write(BIG); print('ready',flush=True); time.sleep(1e6)
