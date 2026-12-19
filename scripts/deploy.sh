#!/usr/bin/env bash
# Reserve one CPU node and one GPU node, then install the images with Kadeploy.
# Run this on the site frontend.
#   WALLTIME=2:00:00 DURATION=2h ./scripts/deploy.sh
set -euo pipefail

cd "$(dirname "$0")/.."

WALLTIME="${WALLTIME:-2:00:00}"
DURATION="${DURATION:-2h}"

if ! command -v oarsub >/dev/null; then
  echo "oarsub est absent. Lancer ce script sur le frontend du site." >&2
  exit 1
fi

if ! command -v nxc >/dev/null; then
  echo "nxc est absent. Entrer dans l'environnement Nix : nix develop" >&2
  exit 1
fi

"$(dirname "$0")/build-image.sh"

eval "$(
  oarsub -t deploy \
    -l "{gpu_count > 0}/nodes=1+{gpu_count = 0}/nodes=1,walltime=${WALLTIME}" \
    "DURATION=${DURATION} $(nxc helper g5k-script)" | grep OAR_JOB_ID
)"

echo "Réservation OAR ${OAR_JOB_ID}."
echo "Pour la relâcher : oardel ${OAR_JOB_ID}"

nodefile="OAR.${OAR_JOB_ID}.stdout"
for _ in $(seq 1 120); do
  if [[ -s "$nodefile" ]] && [[ "$(grep -cve '^$' "$nodefile")" -ge 2 ]]; then
    break
  fi
  sleep 10
done

if [[ ! -s "$nodefile" ]]; then
  echo "Le fichier ${nodefile} est vide. La réservation n'est pas prête." >&2
  exit 1
fi

mapfile -t hosts < <(grep -ve '^$' "$nodefile" | awk '!seen[$0]++')
if [[ "${#hosts[@]}" -lt 2 ]]; then
  echo "Deux machines sont nécessaires, trouvé : ${hosts[*]:-aucune}." >&2
  exit 1
fi

assign_file="$(mktemp)"
python3 - "${hosts[@]}" > "$assign_file" <<'PY'
import json, subprocess, sys

hosts = sys.argv[1:]
gpu = None
for host in hosts:
    raw = subprocess.check_output(["oarnodes", "-J", "-r", host], text=True)
    data = json.loads(raw)
    node = data.get(host) or next(iter(data.values()))
    count = int(node.get("gpu_count") or 0)
    if count > 0 and gpu is None:
        gpu = host
if gpu is None:
    print("aucun nœud GPU dans la réservation", file=sys.stderr)
    sys.exit(1)
chat = next(host for host in hosts if host != gpu)
print(gpu)
print(chat)
PY
mapfile -t assigned < "$assign_file"
rm -f "$assign_file"
inference_host="${assigned[0]}"
chat_host="${assigned[1]}"

echo "inference -> ${inference_host}"
echo "chat      -> ${chat_host}"

nxc start -f g5k-image -m "$nodefile" \
  -r "inference=${inference_host}" \
  -r "chat=${chat_host}"

echo "Depuis le poste local :"
echo "ssh -L 8080:127.0.0.1:8080 root@${chat_host}"
echo "Puis ouvrir http://127.0.0.1:8080"
