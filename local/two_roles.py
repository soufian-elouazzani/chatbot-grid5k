#!/usr/bin/env python3
"""Sketch of the two roles, on localhost laptop.

chat       127.0.0.1:8080    the only door  (Open WebUI later)
inference  127.0.0.1:11434   the model      (Ollama later)

The browser talks to chat. Chat talks to inference.
Inference has no model yet: it repeats what you sent.
"""

import json
import urllib.request
from html import escape
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs

INFERENCE = ("127.0.0.1", 11434)
CHAT = ("127.0.0.1", 8080)


class InferenceHandler(BaseHTTPRequestHandler):
    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        body = json.loads(self.rfile.read(length) or b"{}")
        prompt = body.get("prompt", "")
        print(f"[inference] received: {prompt!r}", flush=True)
        reply = f"(no model yet) you said: {prompt}"
        data = json.dumps({"response": reply}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, fmt, *args):
        return


class ChatHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        self._page("")

    def do_POST(self):
        length = int(self.headers.get("Content-Length", "0"))
        form = parse_qs(self.rfile.read(length).decode())
        prompt = form.get("prompt", [""])[0]
        print(f"[chat] browser said: {prompt!r}", flush=True)
        print("[chat] asking inference...", flush=True)
        request = urllib.request.Request(
            f"http://{INFERENCE[0]}:{INFERENCE[1]}/",
            data=json.dumps({"prompt": prompt}).encode(),
            headers={"Content-Type": "application/json"},
        )
        with urllib.request.urlopen(request) as response:
            reply = json.load(response)["response"]
        print(f"[chat] inference answered: {reply!r}", flush=True)
        self._page(reply)

    def _page(self, reply):
        body = f"""<!doctype html>
<html>
<head><meta charset="utf-8"><title>chat</title></head>
<body>
  <p>This page is <strong>chat</strong>. It does not know the answer.
     It asks <strong>inference</strong>.</p>
  <form method="post">
    <input name="prompt" size="40" placeholder="type a sentence" autofocus>
    <button type="submit">Send</button>
  </form>
  <p>{escape(reply)}</p>
</body>
</html>
""".encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        return


def serve(server):
    server.serve_forever()


if __name__ == "__main__":
    import threading

    inference = ThreadingHTTPServer(INFERENCE, InferenceHandler)
    chat = ThreadingHTTPServer(CHAT, ChatHandler)
    threading.Thread(target=serve, args=(inference,), daemon=True).start()
    print(f"[inference] http://{INFERENCE[0]}:{INFERENCE[1]}", flush=True)
    print(f"[chat]      http://{CHAT[0]}:{CHAT[1]}", flush=True)
    print("Open http://127.0.0.1:8080  (Ctrl+C to stop)", flush=True)
    serve(chat)
