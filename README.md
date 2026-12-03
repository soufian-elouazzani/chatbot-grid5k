# grid5k-ollama-webui

Chatbot déployé sur Grid'5000.

Open WebUI est la page de chat et le fournisseur d'API. Ollama exécute le modèle sur une machine avec GPU. Les machines sont décrites dans un fichier, construites en image, puis installées avec Kadeploy. Depuis une machine locale, la page est ouverte par un tunnel SSH.

Docker sert uniquement à observer les mécaniques. Ce n'est pas le mode de déploiement.

## Architecture cible et choix techniques
- **Rôle `chat` :** Open WebUI assure l'interface utilisateur et l'exposition de l'API.
- **Rôle `inference` :** Ollama exécute le modèle sur un nœud disposant d'un GPU sur Grid'5000.
- **Pas de Docker en déploiement :** Nous n'utilisons pas Docker pour le déploiement final (uniquement comme repère ou outil d'observation si besoin), afin de privilégier une démarche automatisée cohérente avec le cours et Nix.
- **Modèles hors image :** Nous gardons les poids des modèles en dehors de l'image système pour ne pas alourdir ni ralentir le déploiement.
- **Accès depuis la machine locale :** L'interface reste accessible depuis notre poste local via un tunnel SSH.

## Démarche et évolution des objectifs
- **Étape initiale (prototype local) :** `local/two_roles.py` illustre simplement le flux `navigateur -> chat (127.0.0.1:8080) -> inference (127.0.0.1:11434)` sans modèle ni couche d'automatisation complète.
- **Évolution de l'objectif :** Passer progressivement de ce prototype local à un environnement automatisé sur Grid'5000 (réservation des nœuds, déploiement/configuration des deux rôles, conservation des modèles hors image, test fonctionnel et accès via tunnel SSH).

## Points de vigilance réseau
- **Passage de `127.0.0.1` à plusieurs machines :** `127.0.0.1` limite l'écoute au loopback local ; dès que les rôles sont séparés ou traversent un tunnel SSH / frontal Grid'5000, il faut vérifier les adresses d'écoute, la communication entre `chat` et `inference` et la fermeture/limitation des ports non nécessaires.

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
