# grid5k-ollama-webui

Cette application est un chatbot déployé sur Grid'5000. Depuis un ordinateur local, on ouvre la page dans le navigateur grâce à un tunnel SSH. Open WebUI affiche cette page et expose l'API. Si le modèle choisi est local, Ollama l'exécute sur un nœud GPU. On peut aussi utiliser un modèle extérieur, comme DeepSeek ou OpenAI : Open WebUI l'appelle alors par la même API. Sur le nœud CPU, à côté d'Open WebUI, un harness enchaîne deux rôles pour traiter une question, puis s'arrête lorsque le nombre d'appels, le temps ou la taille des réponses atteint la limite fixée.

![Schéma du chatbot : navigateur sur le poste local, Open WebUI et harness sur le nœud CPU, Ollama sur le nœud GPU, API externes hors de Grid'5000](docs/WebUI_ollama_app.png)

## Ce que l'application fait

- Le navigateur envoie un message à Open WebUI, port `8080`.
- Open WebUI choisit le modèle. Un modèle local est servi par Ollama, port `11434`, sur le nœud GPU. Un modèle externe est appelé chez son fournisseur.
- Le harness appelle la même API. Il ne remplace pas la page. Il borne le nombre d'appels, la durée et la taille des réponses, parce qu'une réservation Grid'5000 et un quota d'API sont finis.
- Les poids du modèle et les comptes Open WebUI restent hors de l'image. Ils sont téléchargés ou créés après le démarrage.

Docker sert seulement à observer les mécaniques. Le déploiement ne s'appuie pas sur Docker.

## Notre approche qui suit l'IaC

L'étude *A Survey on Infrastructure as Code* sépare trois intentions : le provisionnement, la gestion de configuration, et la gestion de cluster.

- **Provisionnement.** OAR alloue les nœuds d'une manière automatique par des scripts Python : un nœud CPU pour Open WebUI et le harness, un nœud GPU pour Ollama. C'est l'allocation des ressources.
- **Gestion de configuration.** Un fichier Nix décrit l'état voulu de chaque nœud : les services, les ports, et le modèle. Le style est déclaratif : le fichier dit l'état à atteindre.
- **Mutabilité.** L'image est immuable. Kadeploy installe une image neuve sur le nœud. Une modification se fait en reconstruisant l'image.
- **Gestion de cluster.** Hors du périmètre dans notre projet. 

Le poste local atteint la page par SSH. Le même fichier Nix sert d'abord à une machine virtuelle de test, puis à l'image installée par Kadeploy.

## Modèle retenu

Les mesures sur `larochette-6` sont dans [docs/benchmark-modeles.pdf](docs/benchmark-modeles.pdf). Le modèle principal est `qwen3:8b`. `llama3.2:3b` sert aux vérifications rapides. Les poids sont stockés hors de l'image.

## Image Grid'5000

`composition.nix` décrit les deux nœuds. NixOS-Compose construit, pour chaque rôle, une image que Kadeploy installe. Ce n'est pas un ISO : Kadeploy écrit le système déjà installé sur le disque du nœud.

L'image d'inférence active le GPU AMD (`rocm`), comme sur `larochette`. Un nœud NVIDIA demande `cuda` à la place. Open WebUI écoute sur `127.0.0.1:8080` et appelle `http://inference:11434`.

La construction et le déploiement se font sur le frontend du site :

```bash
nix develop
WALLTIME=2:00:00 DURATION=2h ./scripts/deploy.sh
```

Le script réserve un nœud GPU et un nœud CPU, installe les images, puis affiche le tunnel. Depuis le poste local, avec le nom du nœud `chat` :

```bash
ssh -L 8080:127.0.0.1:8080 root@CHAT_HOST
```

Ouvrir http://127.0.0.1:8080. Pour rendre les nœuds : `oardel` suivi du numéro de réservation affiché par le script.
