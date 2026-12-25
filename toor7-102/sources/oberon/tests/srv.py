# test server: web answers of every kind, and a Toor7 corner (/api/cub, /api/origin, /f/..)
import sys,http.server,socketserver,ssl,os,hashlib,time,random,urllib.parse
random.seed(7); big=random.randbytes(20_000_000); small=b"MODULE Net1;\nBEGIN\nEND Net1.\n"
page=("<html><head><title>Cubul &amp; vântul</title><style>p{}</style><script>var a='<p>';</script></head><body><h1>Titlu</h1><p>Un   rând\n cu <b>litere</b> &lt;mici&gt; &#351;i&nbsp;ă.<br>al doilea<ul><li>unu<li>doi</ul></body></html>").encode()
cub='{"machine":"DESKTOP","objects":[[3,3,3,1,"DESKTOP",0,0],[1,2,3,0,"Song one.mp3",5000,0],[0,0,6,0,"notes.txt",30,0],[2,2,2,0,"a\\"b.txt",3,0],[4,4,4,2,"NORA",0,0],[6,5,4,0,"poză.jpg",20000000,0]]}'.encode()
class H(http.server.BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(s,*a): sys.stderr.write("srv %s\n"%(a[1:],)); sys.stderr.flush()
    def b(s,d,t='application/octet-stream',code=200,h={}):
        s.send_response(code); s.send_header('Content-Type',t); s.send_header('Content-Length',str(len(d)))
        for k in h: s.send_header(k,h[k])
        s.end_headers(); s.wfile.write(d)
    def do_GET(s):
        p=urllib.parse.unquote(s.path); s.close_connection=True
        if p=='/small.txt' or p=='/d/Net1.Mod': s.b(small,'text/plain')
        elif p.startswith('/big.bin'): s.b(big)
        elif p=='/page.html': s.b(page,'text/html; charset=utf-8')
        elif p=='/empty.txt': s.b(b'')
        elif p=='/chunk.bin':
            s.send_response(200); s.send_header('Transfer-Encoding','chunked'); s.end_headers(); i=0; r=random.Random(3)
            while i<3_000_000:
                n=r.choice([1,2,9,15,16,17,255,4096,70000]); d=big[i:min(i+n,3_000_000)]; s.wfile.write(b'%x;x=1\r\n'%len(d)+d+b'\r\n'); i+=n
            s.wfile.write(b'0\r\nTrailer: a\r\n\r\n')
        elif p=='/close.bin': s.wfile.write(b'HTTP/1.0 200 OK\r\nContent-Type: x\r\n\r\n'+big[:1_234_567])
        elif p=='/cut.bin': s.wfile.write(b'HTTP/1.0 200 OK\r\nContent-Length: 5000\r\n\r\n'+big[:1234])
        elif p=='/r1': s.b(b'x',code=302,h={'Location':'/a/r2'})
        elif p=='/a/r2': s.b(b'x',code=301,h={'Location':'../small.txt' if 0 else 'r3?q=1'})
        elif p=='/a/r3?q=1': s.b(b'x',code=307,h={'Location':'http://localhost:7071/small.txt'})
        elif p=='/loop': s.b(b'x',code=302,h={'Location':'/loop'})
        elif p=='/down': s.b(b'x',code=302,h={'Location':'http://localhost:7071/small.txt'})
        elif p=='/slow.txt': s.wfile.write(b'HTTP/1.0 200 OK\r\nContent-Length: 40\r\n\r\n'); [ (s.wfile.write(b'0123456789'),s.wfile.flush(),time.sleep(.3)) for i in range(4)]
        elif p=='/junk': s.wfile.write(b'A'*100000)
        elif p=='/api/cub': s.b(cub,'application/json')
        elif p=='/api/origin': s.b(b'{}')
        elif p=='/f/1,2,3/Song one.mp3': s.b(big[:5000])
        elif p=='/f/0,0,6/notes.txt': s.b(b'x'*30)
        elif p=='/f/6,5,4/poză.jpg': s.b(big)
        else: s.b(b'no',code=404)
class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True; allow_reuse_address=True
if __name__=='__main__':
    port=int(sys.argv[1]); h=S(('0.0.0.0',port),H)
    if len(sys.argv)>2:
        c=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER); c.load_cert_chain(sys.argv[2],sys.argv[3])
        if len(sys.argv)>4: c.maximum_version=ssl.TLSVersion.TLSv1_2
        h.socket=c.wrap_socket(h.socket,server_side=True)
    h.serve_forever()
