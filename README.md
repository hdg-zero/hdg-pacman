# hdg-pacman

Dépôt pacman signé des applications hdg, pour Arch Linux x86_64. Une fois ajouté, `pacman -Syu` les met à jour avec le reste du système.

**[Versions en ligne, installation et explications pour débuter](https://hdg-zero.github.io/hdg-pacman/)**

| Paquet | Application |
|:---|:---|
| [hdg-files](https://github.com/hdg-zero/hdg-files) | Gestionnaire de fichiers |
| [hdg-nm](https://github.com/hdg-zero/hdg-nm) | Réseau |
| [hdg-bluetooth](https://github.com/hdg-zero/hdg-bluetooth) | Bluetooth |
| [hdg-disk](https://github.com/hdg-zero/hdg-disk) | Stockage |
| [hdg-audio](https://github.com/hdg-zero/hdg-audio) | Son |
| [hdg-share](https://github.com/hdg-zero/hdg-share) | Échanges avec le téléphone, par LocalSend |
| [agent-ws](https://github.com/hdg-zero/agent-ws) | Compte et conteneur pour les agents IA |

## Installation

**1. Importer la clé** qui signe les paquets :

```bash
curl -fsSLo /tmp/hdg.asc https://hdg-zero.github.io/hdg-pacman/hdg.asc
gpg --show-keys --with-fingerprint /tmp/hdg.asc   # comparer à l'empreinte ci-dessous
sudo pacman-key --add /tmp/hdg.asc
sudo pacman-key --lsign-key 1046E7E90E8E616914F6F906E526E56568F21A1E
```

Empreinte de la clé : `1046E7E90E8E616914F6F906E526E56568F21A1E`

**2. Ajouter le dépôt** à la fin de `/etc/pacman.conf`, après `[extra]` :

```ini
[hdg]
SigLevel = Required DatabaseOptional
Server = https://hdg-zero.github.io/hdg-pacman/$arch
```

**3. Installer** les applications voulues :

```bash
sudo pacman -Syu hdg-files hdg-nm hdg-bluetooth hdg-disk hdg-audio hdg-share
```

La même commande remplace un paquet construit à la main, sans toucher à ses réglages.

## Fonctionnement

Le dépôt ne compile rien, et une nouvelle version d'une application n'y demande aucune modification. Chaque jour, et à chaque fusion dans `main`, `publish.yml` :

1. télécharge le paquet de la dernière version de chaque application de `packages.txt` ;
2. vérifie par son [attestation](https://docs.github.com/actions/security-for-github-actions/using-artifact-attestations) qu'il sort du flux de publication de cette application ;
3. le signe, crée la base de données et la page d'accueil, qui affiche les versions publiées ;
4. essaie le résultat comme un poste : signatures exigées, dépendances présentes dans les dépôts officiels ;
5. le publie sur GitHub Pages. Si une étape échoue, la version en ligne reste en place.

Seules les dernières versions sont servies. Les précédentes restent dans les versions GitHub de chaque application et dans `/var/cache/pacman/pkg`.

La base de données n'est pas signée, comme celles d'Arch Linux : chaque paquet l'est.

## Entretien

| Besoin | Action |
|:---|:---|
| Publier une version sans attendre le passage quotidien | `gh workflow run publish.yml --repo hdg-zero/hdg-pacman` |
| Ajouter une application | Une ligne dans `packages.txt`, si ses versions contiennent un paquet attesté par `release.yml` |
| Reprendre la publication quotidienne | `gh workflow enable publish.yml --repo hdg-zero/hdg-pacman` : GitHub la suspend après 60 jours sans commit |

La clé secrète est dans le secret `GPG_PRIVATE_KEY` du dépôt, avec une copie hors ligne. Si elle est perdue ou divulguée, `scripts/new-key.sh` en crée une autre, que chaque poste devra importer.

Pour essayer en local, sur Arch Linux : `scripts/download.sh`, `scripts/build.sh`, puis `scripts/check.sh` en root. La page seule s'écrit avec `scripts/page.sh`, sans clé secrète ; son modèle est `page/index.html`.
