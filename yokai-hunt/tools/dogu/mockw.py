import json,urllib.parse
from http.server import *
P={'第一章　約束':'* 見出し [#abc123]\n&attachref(ch1.jpg);\n'};A={}
class H(BaseHTTPRequestHandler):
    def log_message(s,*a):pass
    def go(s):
        n=int(s.headers.get('content-length') or 0); d=json.loads(s.rfile.read(n) or b'null'); p=[urllib.parse.unquote(x) for x in s.path.split('/')[1:]]
        o={'status':'ok'}
        if p[0]=='auth': o={'token':'t'}
        elif p[0]=='pages': o={'pages':[{'name':k} for k in P]}
        elif p[-1]=='attachments': o={'attachments':A.setdefault(p[1],{})}
        elif p[-1]=='attachment':
            if len(d['data'])<9:o={'status':'error','error':'bad'}
            else: A.setdefault(p[1],{})[d['filename']]={}
        elif s.command=='PUT': P[p[1]]=d['source']
        else: o={'source':P[p[1]]}
        b=json.dumps(o).encode(); s.send_response(200); s.end_headers(); s.wfile.write(b)
    do_GET=do_PUT=do_POST=go
HTTPServer(('127.0.0.1',8765),H).serve_forever()
