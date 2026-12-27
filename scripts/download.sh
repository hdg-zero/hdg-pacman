#!/usr/bin/env bash
# Télécharge le paquet de la dernière version de chaque application, et vérifie son origine.
#
#   scripts/download.sh DOSSIER
#
# Demande gh, avec GH_TOKEN ou une session ouverte.
set -euo pipefail

output=${1:?usage : scripts/download.sh DOSSIER}
mkdir -p "$output"
output=$(realpath "$output")
cd "$(dirname "$0")/.."

while read -r name; do
  gh release download --repo "hdg-zero/$name" --pattern '*.pkg.tar.zst' --dir "$output/$name"
  # Le fichier doit sortir du flux de publication de ce projet : un paquet déposé à la main est refusé.
  gh attestation verify "$output/$name"/*.pkg.tar.zst --repo "hdg-zero/$name" \
    --signer-workflow "hdg-zero/$name/.github/workflows/release.yml"
done < <(grep -Ev '^(#|$)' packages.txt)
