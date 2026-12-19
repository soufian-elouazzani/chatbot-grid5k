#!/usr/bin/env bash
# Build the Kadeploy images for the chat and inference roles.
# Run this on the Grid'5000 site where the image will be deployed.
# The result is a tarball and a Kadeploy description, not an ISO.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v nxc >/dev/null; then
  echo "nxc est absent. Entrer dans l'environnement Nix : nix develop" >&2
  exit 1
fi

nxc build -f g5k-image
