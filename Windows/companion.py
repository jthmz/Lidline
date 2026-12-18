"""Read-only local status for this PC. No start-at-login or inbound LAN listener."""
import os,subprocess,sys,time,secrets,threading,json,webbrowser
from pathlib import Path
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
import urllib.request as u
from concurrent.futures import ThreadPoolExecutor
ROOT=Path(__file__).resolve().parent
base='/companion/'+secrets.token_urlsafe(20)+'/'
last=time.monotonic()
PANEL=ROOT/'panel.html'
if not PANEL.exists(): PANEL=ROOT.parent/'App/panel.html'
PROFILE=Path(os.environ.get('LOCALAPPDATA',str(ROOT)))/'Lidline'
PROFILE.mkdir(exist_ok=True)
welcome=PROFILE/'welcome.done'
targets=[('Mac 1',11435,'','Ollama'),('Mac 2',11436,'','Ollama')]
if (ROOT/'local.json').is_file():
    local=json.loads((ROOT/'local.json').read_text('utf8'))
    targets=[(item[0],11435+i,item[2],item[3]) for i,item in enumerate(local[:2])]
def check(t):
    name,port,identifier,model=t
    try:
        with u.build_opener(u.ProxyHandler({})).open(f'http://127.0.0.1:{port}/api/tags',timeout=3) as r:
            models=json.load(r)['models']
            online=any(not identifier or e['name']==identifier for e in models)
            if online and not identifier:model=models[0]['name'][:60]
            reason='Model missing' if not online else 'Available'
    except Exception:online=False;reason="No connection"
    return dict(name=name,model=model,online=online,reason=reason,welcome=not welcome.exists())
class Panel(BaseHTTPRequestHandler):
    def log_message(self,*args):pass
    def do_POST(self):
        if (self.path!=base+'welcome' or self.headers.get('Host')!=host or
            self.headers.get('Origin')!='http://'+host or self.headers.get('X-Lidline')!='1'):
            self.send_error(403)
            return
        welcome.touch()
        self.send_response(204)
        self.end_headers()
    def do_GET(self):
        global last
        if self.headers.get('Host')!=host or self.path not in [base,base+'status']:
            self.send_error(404)
            return
        last=time.monotonic()
        if self.path==base:
            data=PANEL.read_bytes()
            kind='text/html'
        else:
            with ThreadPoolExecutor(2) as pool:data=json.dumps(list(pool.map(check,targets))).encode()
            kind='application/json'
        self.send_response(200)
        self.send_header('Content-Type',kind+'; charset=utf-8')
        self.send_header('Cache-Control','no-store')
        self.send_header('X-Frame-Options','DENY')
        self.send_header('Content-Length',str(len(data)))
        self.end_headers()
        self.wfile.write(data)
if __name__=='__main__':
    with ThreadingHTTPServer(('127.0.0.1',0),Panel) as server:
        host='127.0.0.1:'+str(server.server_port)
        url='http://'+host+base
        server.timeout=2
        if '--test' in sys.argv:print(url,flush=True)
        else:
            edge=Path(os.environ['ProgramFiles(x86)'])/'Microsoft/Edge/Application/msedge.exe'
            if edge.exists():subprocess.Popen([str(edge),'--app='+url,'--window-size=820,707'])
            else:webbrowser.open(url)
        while time.monotonic()-last<600:server.handle_request()
