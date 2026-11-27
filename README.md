# grid5k-ollama-webui

A chatbot on Grid'5000.

Open WebUI is the page and the API. Ollama is the program that runs the model, on a machine with a GPU. The machines are described in a file, built into an image, and installed with Kadeploy. From this laptop, the page is opened through an SSH tunnel.

Docker is only a way to look at the mechanics. It is not the deployment.

## Step 1 — two roles on this laptop

No image yet, and no model yet. Two small programs show the shape:

- `chat` is the only door. It listens on `127.0.0.1:8080`.
- `inference` is the future Ollama. It listens on `127.0.0.1:11434`.
- The browser talks to `chat`. `chat` talks to `inference`. `inference` answers with a fixed sentence.

```bash
python3 local/two_roles.py
```

Then open http://127.0.0.1:8080 and send a sentence. The terminal prints each hop.

Stop it with Ctrl+C.

Next step: describe these same two roles in a Nix file, still on this laptop.
