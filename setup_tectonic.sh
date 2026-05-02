#!/bin/bash

set -e

echo "======================================"
echo "  TECTONIC LAB - SETUP UBUNTU SERVER "
echo "======================================"

echo "[1/8] Actualizando sistema..."
sudo apt update && sudo apt upgrade -y

echo "[2/8] Instalando dependencias base..."
sudo apt install -y \
    curl \
    wget \
    git \
    unzip \
    jq \
    build-essential \
    python3 \
    python3-pip \
    python3-venv \
    ca-certificates \
    gnupg \
    lsb-release \
    software-properties-common

echo "[3/8] Instalando Docker..."
sudo install -m 0755 -d /etc/apt/keyrings

curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

sudo apt update

sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

echo "[4/8] Habilitando Docker..."
sudo systemctl enable docker
sudo systemctl start docker

echo "[5/8] Añadiendo usuario al grupo docker..."
sudo usermod -aG docker $USER

echo "[6/8] Instalando Ansible (requerido por Tectonic)..."
sudo apt install -y ansible

echo "[7/8] Instalando Terraform (necesario para Tectonic)..."
wget -O- https://apt.releases.hashicorp.com/gpg | \
  gpg --dearmor | \
  sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null

echo \
  "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
  https://apt.releases.hashicorp.com $(lsb_release -cs) main" | \
  sudo tee /etc/apt/sources.list.d/hashicorp.list

sudo apt update
sudo apt install -y terraform

echo "[8/8] Instalando Python tools para Tectonic..."
pip3 install --upgrade pip
pip3 install virtualenv

echo "======================================"
echo " INSTALACIÓN COMPLETADA"
echo "======================================"
echo "IMPORTANTE:"
echo "- Reinicia sesión para activar grupo docker"
echo "- Luego instala Tectonic en ~/.tectonic"
echo "======================================"