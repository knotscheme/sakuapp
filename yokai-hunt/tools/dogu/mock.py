import http.server,json,urllib.parse,os
P={'FrontPage':open('/home/user/sakuapp/yokai-hunt/wiki/FrontPage.txt').read().replace('&attachref(,button){画像を入れる};','&attachref(IMG_1.jpg,button){画像を入れる};').replace('風景','古い')}
class H(http.server.BaseHTTPRequestHandler):
    def log_message(s,*a):pass
    def r(s,o): s.send_response(200);s.end_headers();s.wfile.write(json.dumps(o).encode())
    def b(s): return json.loads(s.rfile.read(int(s.headers['content-length'])))
    def do_POST(s): s.b(); s.r({'token':'x'})
    def do_GET(s): n=urllib.parse.unquote(s.path.split('/')[-1]); s.r({'pages':[{'name':k} for k in P]} if s.path=='/pages' else {'source':P[n]})
    def do_PUT(s): P[urllib.parse.unquote(s.path.split('/')[-1])]=s.b()['source']; s.r({})
http.server.HTTPServer(('127.0.0.1',8791),H).serve_forever()
