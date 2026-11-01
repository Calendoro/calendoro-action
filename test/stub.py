import sys
from http.server import BaseHTTPRequestHandler, HTTPServer


class Stub(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        self.rfile.read(int(self.headers.get("Content-Length") or 0))
        ok = self.headers.get("Authorization") == "Bearer cdo_key" and self.headers.get("Idempotency-Key") == "k1"
        self.reply(201 if ok else 401)

    def do_GET(self):
        self.reply(404)

    def reply(self, status):
        raw = b'{"ok":true}'
        self.send_response(status)
        self.send_header("X-Request-Id", "req_stub")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)


server = HTTPServer(("127.0.0.1", 0), Stub)
print(server.server_address[1], flush=True)
server.serve_forever()
