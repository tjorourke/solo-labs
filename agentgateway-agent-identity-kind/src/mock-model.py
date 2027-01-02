import json
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        pass

    def send_json(self, status, data):
        body = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path.endswith("/models"):
            self.send_json(200, {"object": "list", "data": [{"id": "lab-model", "object": "model"}]})
        else:
            self.send_json(200, {"status": "ok"})

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        raw = self.rfile.read(length)
        try:
            req = json.loads(raw or b"{}")
        except ValueError:
            self.send_json(400, {"error": "invalid JSON"})
            return
        auth = self.headers.get("Authorization", "")
        provider_key = auth == "Bearer lab-model-key"
        print(json.dumps({"path": self.path, "provider_key": provider_key,
                          "authorization_present": bool(auth)}), flush=True)
        text = "The support queue has two open tickets. The first is a duplicate invoice, and the second is a failed password reset."
        usage = {"prompt_tokens": 12, "completion_tokens": 16, "total_tokens": 28}
        if req.get("stream"):
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Connection", "close")
            self.end_headers()
            base = {"id": "chatcmpl-lab", "object": "chat.completion.chunk", "created": 1, "model": "lab-model"}
            chunks = [
                dict(base, choices=[{"index": 0, "delta": {"role": "assistant", "content": text}, "finish_reason": None}]),
                dict(base, choices=[{"index": 0, "delta": {}, "finish_reason": "stop"}], usage=usage),
            ]
            for c in chunks:
                self.wfile.write(("data: " + json.dumps(c) + "\n\n").encode())
            self.wfile.write(b"data: [DONE]\n\n")
            self.wfile.flush()
            self.close_connection = True
        else:
            self.send_json(200, {
                "id": "chatcmpl-lab", "object": "chat.completion", "created": 1, "model": "lab-model",
                "choices": [{"index": 0, "message": {"role": "assistant", "content": text}, "finish_reason": "stop"}],
                "usage": usage
            })

ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
