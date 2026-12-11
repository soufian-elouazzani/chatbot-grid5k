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

- **Redirection de port vers une VM locale :** Comme `chat` écoute sur `127.0.0.1:8080` dans la VM alors que la redirection QEMU arrive sur l'interface réseau de la VM (`10.0.2.15`), un relais `socat` en IPv4 (`TCP4-LISTEN:8080,bind=10.0.2.15`) avec `RestartSec = 1` permet d'exposer le service sans modifier `two_roles.py` et d'éviter un démarrage trop précoce avant le DHCP.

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

<<<<<<< HEAD
### Avancées réalisées en local (composition et VM QEMU)
- **Première composition (`local/roles.nix`) :** définition explicite des rôles `chat` (`127.0.0.1:8080`) et `inference` (`127.0.0.1:11434`) et lancement de `two_roles.py` via `pkgs.python3`.
- **VM locale (`local/vm.nix`) :** construction d'une VM NixOS QEMU avec `autologin` `root`, redirection du port `8080` et service `systemd` `two-roles`.
- **Validation du flux :** après ajustement de `chat-proxy` (`socat` IPv4 sur `10.0.2.15:8080` vers `127.0.0.1:8080` avec `RestartSec = 1`), l'interface est accessible sur `http://127.0.0.1:8080/` et les échanges (`chat browser said`, `chat asking inference`, `inference received`) sont bien visibles via `journalctl -u two-roles -f`.

## Étape 3 — Ollama dans la VM locale

Dans `local/vm.nix`, le rôle `inference` est le service Ollama, en CPU. Le modèle `qwen2.5:0.5b` est téléchargé au premier démarrage et reste hors de l'image Nix. `chat` est toujours la page : avec `OLLAMA=1`, elle appelle `http://127.0.0.1:11434/api/generate`. Sans cette variable, `local/two_roles.py` garde la phrase fixe de l'étape 1.

```bash
nix build -f local/vm.nix
./result/bin/run-nixos-vm
```

Ouvrir http://127.0.0.1:8080. La première réponse attend la fin du téléchargement du modèle.

Prochaine étape : décrire les deux rôles dans un fichier Nix, toujours en local.

## Étape 4 — Choix du modèle LLM 

Avant d'intégrer Ollama et Open WebUI, nous avons comparé trois modèles candidats (`llama3.2:3b`, `qwen3:8b`, `gemma3:12b`) sur un nœud GPU AMD MI210 de Grid'5000 (`larochette-6` à Luxembourg) avec stockage des poids hors image (`OLLAMA_MODELS=/tmp/ollama-models`).

- **Modèle principal retenu :** `qwen3:8b` (`5,2 Go`, `126,19 tokens/s`, `100% GPU`) pour son compromis entre qualité de réponse et temps de chargement.
- **Modèle secondaire de test :** `llama3.2:3b` (`2,0 Go`, `224,82 tokens/s`) pour les vérifications rapides d'intégration.

Le protocole complet, les commandes exécutées et les mesures détaillées sont disponibles dans le rapport : [docs/benchmark-modeles.pdf](docs/benchmark-modeles.pdf).

## Étape 5 — Open WebUI dans la VM locale

La page n'est plus `local/two_roles.py`. Dans la VM, Open WebUI écoute sur le port `8080` et appelle Ollama à `http://127.0.0.1:11434`. Le premier compte créé dans la page est l'administrateur. `local/two_roles.py` reste le prototype de l'étape 1 : sans `OLLAMA=1`, il renvoie encore la phrase fixe.

```bash
nix build -f local/vm.nix
./result/bin/run-nixos-vm
```

Ouvrir http://127.0.0.1:8080. Le premier démarrage télécharge le modèle, puis Open WebUI.

Prochaine étape : la même paire de services dans une image déployée sur Grid'5000, avec le GPU pour Ollama.

