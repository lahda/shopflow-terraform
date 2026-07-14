#!/usr/bin/env bash
# user_data/app-init.sh
# Exécuté automatiquement au premier démarrage de l'instance "app" (backend).
# Installe Docker et Git, prérequis avant qu'Ansible ne déploie le conteneur
# applicatif (voir Partie 8 du cours ShopFlow — palier v0.6).

set -euxo pipefail
exec > >(tee /var/log/shopflow-init.log) 2>&1

echo "=== Démarrage de l'initialisation du tier app ShopFlow ==="

apt-get update -y
apt-get upgrade -y

apt-get install -y \
  git \
  ca-certificates \
  curl \
  gnupg

# Installation de Docker via le dépôt officiel Docker (plus à jour que le paquet
# 'docker.io' des dépôts Ubuntu standards, qui traîne souvent plusieurs versions
# de retard). Si tu préfères la simplicité au prix d'une version plus ancienne,
# remplace tout ce bloc par : apt-get install -y docker.io docker-compose-v2
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc

# shellcheck disable=SC1091
. /etc/os-release
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable" \
  | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update -y
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Ajoute l'utilisateur ubuntu au groupe docker pour pouvoir lancer 'docker'
# sans sudo (utile en debug manuel ; Ansible, lui, utilisera 'become: true'
# de toute façon et n'a pas besoin de cette appartenance de groupe).
usermod -aG docker ubuntu
# Si tu retires cette ligne, 'docker ps' échouera avec "permission denied"
# pour l'utilisateur ubuntu tant qu'il n'utilise pas 'sudo docker ps'.

systemctl enable docker
systemctl start docker

echo "=== Initialisation du tier app terminée ==="
docker --version
docker compose version
git --version
