# grid5k-ollama-webui

Chatbot déployé sur Grid'5000.

Open WebUI est la page de chat et le fournisseur d'API. Ollama exécute le modèle sur une machine avec GPU. Les machines sont décrites dans un fichier, construites en image, puis installées avec Kadeploy. Depuis une machine locale, la page est ouverte par un tunnel SSH.

Docker sert uniquement à observer les mécaniques. Ce n'est pas le mode de déploiement.

## Étape 1 — deux rôles en local

Deux programmes illustrent la forme du système, sans modèle et sans Nix :

- `chat` est la seule porte. Il écoute sur `127.0.0.1:8080`.
- `inference` représente le futur Ollama. Il écoute sur `127.0.0.1:11434`.
- Le navigateur parle à `chat`. `chat` interroge `inference`. `inference` renvoie une phrase fixe.

```bash
python3 local/two_roles.py
```

Ouvrir http://127.0.0.1:8080 et envoyer une phrase. Le terminal affiche chaque étape. Arrêt avec Ctrl+C.

## Étape 2 — un programme via Nix

Nix est l'outil qui construit le système à partir d'un fichier. Cette étape vérifie seulement qu'un programme peut être obtenu depuis Nixpkgs, sans `apt`.

```bash
nix --version
nix run nixpkgs#hello
```

La seconde commande affiche `Hello, world`.

Prochaine étape : décrire les deux rôles dans un fichier Nix, toujours en local.
