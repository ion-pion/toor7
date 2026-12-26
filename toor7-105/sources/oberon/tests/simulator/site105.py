import http.server,socketserver,os,urllib.parse,sys
R='/home/claude/w5/site/'
class H(http.server.BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(s,*a): pass
    def do_GET(s):
        p=urllib.parse.unquote(s.path).split('?')[0].strip('/') or 'page'; f=R+p
        if os.path.exists(f+'.html'): d=open(f+'.html','rb').read(); t='text/html; charset=utf-8'
        elif os.path.exists(f): d=open(f,'rb').read(); t={'jpg':'image/jpeg','png':'image/png'}.get(p.split('.')[-1],'application/octet-stream')
        else: d=('<title>%s</title><h1>%s</h1><p>Pagina %s. <a href="/page">înapoi la levănțică</a></p>'%(p.capitalize(),p.capitalize(),s.path)).encode(); t='text/html; charset=utf-8'
        s.send_response(200); s.send_header('Content-Type',t); s.send_header('Content-Length',str(len(d))); s.end_headers(); s.wfile.write(d)
class S(socketserver.ThreadingMixIn,http.server.HTTPServer): daemon_threads=True; allow_reuse_address=True
S(('0.0.0.0',7110),H).serve_forever()
