#!/usr/bin/env bash
# Crée la clé qui signe les paquets, dans un trousseau temporaire. À lancer une seule fois.
#
#   scripts/new-key.sh
#
# Écrit hdg.asc (publique) et son empreinte dans le README, à commiter, et la clé secrète dans
# ~/hdg-pacman-secret.asc, hors du dépôt : son dossier peut être partagé avec d'autres comptes.
set -euo pipefail
cd "$(dirname "$0")/.."

secret=$HOME/hdg-pacman-secret.asc
for file in hdg.asc "$secret"; do
  if [[ -e $file ]]; then
    echo "Erreur : $file existe déjà. Changer de clé oblige chaque poste à importer la nouvelle." >&2
    exit 1
  fi
done

GNUPGHOME=$(mktemp -d)
export GNUPGHOME
trap 'gpgconf --kill all; rm -rf "$GNUPGHOME"' EXIT

# Sans mot de passe : il serait rangé au même endroit que la clé, dans les secrets de GitHub.
# Sans expiration : une clé expirée bloquerait les mises à jour de tous les postes.
gpg --batch --quiet --passphrase '' \
  --quick-gen-key 'hdg-zero (dépôt pacman) <hdg-zero@pm.me>' ed25519 sign never
gpg --batch --armor --export >hdg.asc
# Créé vide en 600 avant d'être rempli : une ACL par défaut annulerait l'effet de umask.
install -m600 /dev/null "$secret"
gpg --batch --armor --export-secret-keys >"$secret"

fingerprint=$(gpg --batch --with-colons --show-keys hdg.asc | awk -F: '$1 == "fpr" { print $10; exit }')
sed -Ei "s/EMPREINTE|\b[0-9A-F]{40}\b/$fingerprint/g" README.md
echo "Empreinte : $fingerprint"
