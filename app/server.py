"""The role is chosen by Helm. The API exposes its pod identity for the drill."""
import json, os, socket
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

role = os.getenv("ROLE", "api")
pod = os.getenv("POD_NAME", socket.gethostname())
edition = os.getenv("EDITION", "blue")
upstream = os.getenv("UPSTREAM", "http://api:80/api/items")
items = {"market": ["Mango", "Rice", "Beans"], "school": ["Books", "Pens", "Paper"],
         "garden": ["Basil", "Mint", "Thyme"]}
headers = "x-request-id traceparent tracestate b3 x-b3-traceid x-b3-spanid x-b3-parentspanid x-b3-sampled x-b3-flags".split()

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        path = urlsplit(self.path).path
        status, mime = 200, "application/json"
        if path in ("/live", "/ready"):
            if path == "/ready" and Path("/tmp/unready").exists():
                status = 503
            data = {"pod": pod, "ready": status == 200}
        elif role == "market" and edition == "green" and Path(os.getenv("FAULT_FILE","/tmp/bad-sale")).exists():
            status, data = 503, {"error": "Practice sale failure", "sitePod": pod}
        elif role == "api" and path == "/api/items":
            data = {"apiPod": pod, "items": items}
        elif role in items and path == "/" + role + "/":
            mime = "text/html; charset=utf-8"
            data = Path(__file__).with_name("index.html").read_text().replace("@site", role).replace("@edition", edition)
        elif role in items and path == "/" + role + "/data":
            try:
                request = Request(upstream, headers={k:self.headers[k] for k in headers if k in self.headers})
                with urlopen(request, timeout=3) as response:
                    result = json.load(response)
                data = {"edition":edition, "sitePod":pod, "apiPod":result["apiPod"], "items":result["items"][role]}
            except (OSError, ValueError, KeyError) as exc:
                print("upstream", exc)
                status, data = 502, {"error":"API unreachable", "sitePod":pod}
        else:
            status, data = 404, {"error":"No application route", "pod":pod}
        body = (data if isinstance(data,str) else json.dumps(data)+"\n").encode()
        self.send_response(status)
        self.send_header("Content-Type",mime)
        self.send_header("Content-Length",str(len(body)))
        self.send_header("Cache-Control","no-store")
        self.end_headers()
        self.wfile.write(body)
        print(json.dumps(dict(pod=pod, path=path, status=status, requestId=self.headers.get("x-request-id"))))

ThreadingHTTPServer(("0.0.0.0",int(os.getenv("PORT","8080"))),Handler).serve_forever()
