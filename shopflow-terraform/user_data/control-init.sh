#!/usr/bin/env bash
# user_data/control-init.sh
# Exécuté automatiquement au premier démarrage de l'instance "control" par cloud-init,
# en tant que root. Installe Ansible et ses dépendances pour que cette instance
# puisse immédiatement servir de control node (bastion d'automatisation ShopFlow).

set -euxo pipefail
# -x en plus des flags habituels : affiche chaque commande exécutée dans les logs
# cloud-init (/var/log/cloud-init-output.log) — précieux pour déboguer un
# user_data qui échoue silencieusement, puisqu'on n'a pas de terminal interactif
# pour voir la sortie en direct au moment du boot.

exec > >(tee /var/log/shopflow-init.log) 2>&1
# Redirige toute la sortie (stdout + stderr) vers un fichier de log dédié,
# EN PLUS de cloud-init-output.log — pratique pour retrouver rapidement les logs
# de ce script précis sans les mélanger au reste du processus de boot.

echo "=== Démarrage de l'initialisation du control node ShopFlow ==="

apt-get update -y
apt-get upgrade -y

apt-get install -y \
  python3 \
  python3-pip \
  python3-venv \
  python3-dev \
  build-essential \
  libffi-dev \
  libssl-dev \
  git \
  sshpass \
  unzip

# Environnement virtuel Python dédié, créé pour l'utilisateur "ubuntu"
# (pas pour root : c'est avec ce compte que tu te connectes en SSH ensuite).
sudo -u ubuntu python3 -m venv /home/ubuntu/.venvs/ansible
# 'sudo -u ubuntu' : exécute la commande avec les droits de l'utilisateur ubuntu,
# pas root. Nécessaire ici car ce script tourne en root au boot (cloud-init),
# mais on veut que l'environnement virtuel appartienne à l'utilisateur qui se
# connectera ensuite en SSH. Si on retire 'sudo -u ubuntu' et qu'on laisse
# la commande s'exécuter en root, le dossier ~/.venvs/ansible appartiendrait
# à root, et l'utilisateur ubuntu ne pourrait plus l'utiliser sans sudo.

sudo -u ubuntu /home/ubuntu/.venvs/ansible/bin/pip install --upgrade pip setuptools wheel
sudo -u ubuntu /home/ubuntu/.venvs/ansible/bin/pip install "ansible-core>=2.16,<2.18" ansible-lint boto3 botocore

sudo -u ubuntu /home/ubuntu/.venvs/ansible/bin/ansible-galaxy collection install community.general
sudo -u ubuntu /home/ubuntu/.venvs/ansible/bin/ansible-galaxy collection install amazon.aws
sudo -u ubuntu /home/ubuntu/.venvs/ansible/bin/ansible-galaxy collection install community.docker

# Active automatiquement l'environnement virtuel à chaque connexion SSH de ubuntu
ACTIVATION_LINE="source /home/ubuntu/.venvs/ansible/bin/activate"
if ! grep -qF "${ACTIVATION_LINE}" /home/ubuntu/.bashrc 2>/dev/null; then
  {
    echo ""
    echo "# Activation automatique de l'environnement virtuel Ansible (ajouté par Terraform user_data)"
    echo "${ACTIVATION_LINE}"
  } >> /home/ubuntu/.bashrc
  chown ubuntu:ubuntu /home/ubuntu/.bashrc
fi

echo "=== Initialisation du control node terminée ==="
/home/ubuntu/.venvs/ansible/bin/ansible --version
