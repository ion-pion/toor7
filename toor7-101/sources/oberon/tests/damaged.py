# answers that are nearly right: heads, chunks, pages and cubes with random damage
import socketserver,random,sys
sys.path.insert(0,''+__import__('os').path.dirname(__import__('os').path.abspath(__file__))+''); import srv
r=random.Random(int(sys.argv[2]))
B=[b'HTTP/1.1 200 OK\r\nContent-Type: text/html\r\nContent-Length: %d\r\n\r\n'%len(srv.page)+srv.page,
   b'HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nabcde\r\n10;x\r\n0123456789abcdef\r\n0\r\n\r\n',
   b'HTTP/1.1 302 Found\r\nLocation: /x/../y?z\r\n\r\n', b'HTTP/1.0 200 OK\nContent-Type: text/html\n\n'+srv.page,
   b'HTTP/1.0 200 OK\r\n\r\n'+srv.cub, b'HTTP/1.0 200 OK\r\n\r\n'+srv.cub]
class H(socketserver.BaseRequestHandler):
    def handle(s):
        s.request.recv(4000); b=bytearray(r.choice(B))
        for k in range(r.choice([0,1,1,2,4,12])):
            i=r.randrange(len(b)); w=r.random()
            if w<.4: b[i]=r.randrange(256)
            elif w<.6: del b[i:i+r.randrange(1,30)]
            elif w<.8: b[i:i]=bytes(r.choice([b'<',b'&#',b'[',b'"',b'\\',b'99999999999',b'&#99999999;',b'\r\n',b'Location: '+b'a'*2000+b'\r\n',b'\x00',b'\xff'*9,b'x'*20000]))
            else: b[i:i]=b[max(0,i-20):i]
            if not b: b=bytearray(b'x')
        s.request.sendall(bytes(b))
class S(socketserver.ThreadingTCPServer): daemon_threads=True; allow_reuse_address=True
S(('127.0.0.1',int(sys.argv[1])),H).serve_forever()
