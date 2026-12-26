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
        elif p=='/dl': s.b(('<title>Files</title><h1>Files to bring</h1>'+''.join('<p><a href="%s">%s</a></p>'%(u,t) for u,t in [('/r/big.zip','Big, 23 MB'),('/slow/slow.zip','Slow'),('/drop/drop.zip','The line breaks'),('/disp?x=1','Named by the site'),('/chain/0/end.pdf','Redirects'),('/song.mp3','A song'),('/html.zip','A page instead'),('/chunk.bin','In chunks'),('/gone.zip','Missing'),('/huge.zip','Too big for the stick'),('/norange/n.zip','No range'),('/noext?id=7','A picture without a name')])+'<p><img src="/a.jpg"></p>').encode())
        elif p in ('/r/big.zip','/slow/slow.zip','/drop/drop.zip','/norange/n.zip','/rel.pxp') or p.startswith('/up/'):
            d=BIG; f='/home/claude/w/up/'+p[4:]
            if p.startswith('/up/'):
                if not os.path.exists(f): return s.b(b'<h1>404</h1>',code=404)
                d=open(f,'rb').read()
            a=0; rg=s.headers.get('Range'); n=len(d)
            if p=='/slow/slow.zip': n=3000000
            if p=='/drop/drop.zip': n=2500000
            d=d[:n]
            if rg and not p.startswith('/norange'): a=int(rg.split('=')[1].split('-')[0]); s.send_response(206); s.send_header('Content-Range','bytes %d-%d/%d'%(a,n-1,n))
            else: s.send_response(200)
            s.send_header('Content-Type','application/octet-stream'); s.send_header('Content-Length',str(n-a)); s.end_headers(); LOG.write('from %d of %d %s\n'%(a,n,p)); LOG.flush(); i=a; kb=float(os.environ.get('KBPS','0')) if p.startswith('/up') else 150 if p.startswith('/slow') else 0
            if p=='/drop/drop.zip': n=min(n,a+700000)
            if p=='/norange/n.zip' and not getattr(S,'nr',0): S.nr=1; n=3000000
            try:
                while i<n: s.wfile.write(d[i:min(i+16384,n)]); i+=16384; kb and time.sleep(16/kb)
            except Exception as e: LOG.write('stopped at %d %s\n'%(i,e)); LOG.flush()
            if n<len(d) or i<n: s.close_connection=True
        elif p.startswith('/disp'): s.b(BIG[:70000],'application/octet-stream',h={'Content-Disposition':'attachment; filename="A nice name.pdf"'})
        elif p.startswith('/noext'): s.b(open(R+'a.jpg','rb').read(),'image/jpeg')
        elif p.startswith('/chain/'): k=int(p.split('/')[2]); (s.b(BIG[:50000],'application/pdf') if k==4 else s.b(b'x',code=302,h={'Location':['/chain/1/end.pdf?'+'q'*900,'http%s://%s/chain/2/end.pdf'%('' if s.server.server_port==7100 else 's',s.headers['Host']),'../3/end.pdf','//%s/chain/4/end.pdf'%s.headers['Host']][k]}))
        elif p=='/html.zip': s.b(b'<h1>please log in</h1>')
        elif p=='/huge.zip': s.send_response(200); s.send_header('Content-Type','application/zip'); s.send_header('Content-Length','900000000'); s.end_headers(); s.close_connection=True
        elif p=='/two': s.b(b'<title>Doi</title><h1>A doua</h1><p>Cookie: '+str(s.headers.get('Cookie')).encode()+b'</p><p><a href="/">inapoi</a></p>')
        elif p=='/r1': s.b(b'x',code=302,h={'Location':'/two'})
        elif p in ('/book.pdf','/big.zip'): s.b(BIG if p=='/big.zip' else BIG[:300000],'application/octet-stream')
        elif p=='/chunk.bin':
            s.send_response(200); s.send_header('Transfer-Encoding','chunked'); s.end_headers(); i=0; r=random.Random(3)
            while i<3_000_000:
                n=r.choice([1,2,9,15,16,17,255,4096,70000]); d=BIG[i:min(i+n,3_000_000)]; s.wfile.write(b'%x;x=1\r\n'%len(d)+d+b'\r\n'); i+=n
            s.wfile.write(b'0\r\nTrailer: a\r\n\r\n')
        elif p=='/cut.zip': s.send_response(200); s.send_header('Content-Length','500000'); s.end_headers(); s.wfile.write(BIG[:123456]); s.close_connection=True
        elif p.startswith('/api/v1/videos/'):   # as PeerTube answers: only HLS files, cut in fragments; the first ones without sound
            import json; h='http://'+s.headers['Host']; n={'a':('hls1',60),'b':('hls3',600)}[p[-1]]
            f=lambda name,res,aud,**k: dict({'id':res,'resolution':{'id':res,'label':'%dp'%res},'magnetUri':None,'size':1,'fps':25,'torrentUrl':None,'fileUrl':h+'/'+name+'.mp4','fileDownloadUrl':h+'/download/'+name+'.mp4','metadataUrl':h+'/m','hasAudio':aud,'hasVideo':True},**k)
            s.b(json.dumps({'id':1,'uuid':p[-1],'shortUUID':'x','url':h+'/w/'+p[-1],'name':'A film of the forest \u2014 "test"','category':{'id':1,'label':'Films'},'duration':n[1],'views':3,'files':[],'streamingPlaylists':[{'id':1,'type':1,'playlistUrl':h+'/list.m3u8','segmentsSha256Url':None,'redundancies':[],'files':[f('silent',720,False),f(n[0],480,True),f('s180',240,True),dict(f('s',0,True),hasVideo=False)]}],'channel':{'name':'not this name','duration':5}}).encode(),'application/json')
        elif p=='/films':
            s.b(('<!doctype html><html><head><title>Films</title><meta property="og:video" content="http://%s/v480.mp4"><script type="application/ld+json">{"@type":"VideoObject","contentUrl":"http:\\/\\/%s\\/j360.mp4"}</script></head><body><h1>Films</h1><p>Some words.</p><video controls poster="/a.jpg"><source src="/x.webm" type="video/webm"><source src="/v480.mp4" type="video/mp4"></video><p>more</p><p><a href="/v720.mp4">720</a> <a href="/end.mp4">the list at the end</a> <a href="/frag.mp4">fragments</a> <a href="/x.webm">webm</a> <a href="/nothere.mp4">missing</a> <a href="/silent.mp4">silent</a> <a href="/s.m4a">sound</a> <a href="/norange/v480.mp4">no range</a></p></body></html>'%(s.headers['Host'],s.headers['Host'])).encode())
        elif p.endswith(('.mp4','.m4a','.webm','.mov')) and os.path.exists('/home/claude/v/films/'+p.split('/')[-1]):
            f=open('/home/claude/v/films/'+p.split('/')[-1],'rb'); f.seek(0,2); n=f.tell(); a=0; rg=s.headers.get('Range')
            if rg and not p.startswith('/norange'): a=int(rg.split('=')[1].split('-')[0]); s.send_response(206); s.send_header('Content-Range','bytes %d-%d/%d'%(a,n-1,n))
            else: s.send_response(200)
            s.send_header('Content-Type','video/mp4'); s.send_header('Content-Length',str(n-a)); s.end_headers(); f.seek(a); LOG.write('film %s from %d\n'%(p,a)); LOG.flush(); slow=float(os.environ.get('KBPS','0'))
            try:
                while True:
                    b=f.read(16384)
                    if not b: break
                    s.wfile.write(b)
                    if slow: time.sleep(16/slow)
            except Exception as e: LOG.write('film stopped %s\n'%e); LOG.flush(); s.close_connection=True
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
    os.makedirs('/home/claude/w/up',exist_ok=True); go(7100); go(7101,'t'); go(7102,'t','prime256v1'); go(7103,'t','secp384r1'); go(7104,'t',old=True); go(7105,'s')
    open('/tmp/big.zip','wb').write(BIG); print('ready',flush=True); time.sleep(1e6)
