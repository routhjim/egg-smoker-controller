#!/usr/bin/env python3
"""Serve the controller's web page with a fake controller behind it, for working on the
page without the board:  python3 tools/mock_server.py [status.json history.json]
then open http://localhost:8080. With no files it invents a plausible cook."""
import json, math, pathlib, sys, urllib.parse
from http.server import BaseHTTPRequestHandler, HTTPServer

root = pathlib.Path(__file__).resolve().parent.parent
if len(sys.argv) >= 3:
    status = json.load(open(sys.argv[1])); history = json.load(open(sys.argv[2]))
else:
    n = 480
    temps = [225 - 150 * math.exp(-i / 40) + 2 * math.sin(i / 9) for i in range(n)]
    status = dict(pit=temps[-1], food=None, hasFood=False, sp=225, mode=1, manual=0, out=24, fan=24, rpm=620, fanAlarm=0, cold=False, fire=0, brakeMin=5.0, leadF=20, fireMin=10, fireDrop=15, coldF=140, coldMin=10, brake=False, rate=0.4, reader=True, advice=0,
                  lid=False, lidLeft=0, fault=False, over=False, kp=1, ki=0.002, kd=150, fmin=30, fmax=100,
                  lidPct=6, lidSec=240, unitC=False, ssid="home", ip="192.168.1.50",
                  rssi=-58, ap=False, apName="EggController", uptime=n * 30)
    history = dict(period=30, t=[round(t * 10) for t in temps], sp=[225] * n,
                   o=[max(0, min(100, round(100 - i * 2) if i < 38 else 24 + round(3 * math.sin(i / 7)))) for i in range(n)])

class H(BaseHTTPRequestHandler):
    def reply(self, body, ctype="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(200); self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data))); self.end_headers(); self.wfile.write(data)
    def do_GET(self):
        if self.path == "/": self.reply((root / "firmware/web/index.html").read_bytes(), "text/html")
        elif self.path == "/api/status": self.reply(status)
        elif self.path == "/api/history": self.reply(history)
        else: self.send_error(404)
    def do_POST(self):
        args = urllib.parse.parse_qs(self.rfile.read(int(self.headers.get("Content-Length", 0))).decode())
        for k, v in args.items():
            if k in status: status[k] = (v[0] == "1") if k == "unitC" else float(v[0])
        self.reply(status if self.path == "/api/set" else {"ok": True})
    def log_message(self, *a): pass

HTTPServer(("127.0.0.1", 8080), H).serve_forever()
