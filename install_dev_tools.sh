#!/bin/bash

echo "-> Starting development environment installation..."
echo "This may take a few minutes."
echo

sudo apt-get update

if ! command -v docker &> /dev/null; then
  echo "-> Installing Docker..."

  sudo apt-get install -y ca-certificates curl
  sudo install -m 0755 -d /etc/apt/keyrings
  sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  sudo chmod a+r /etc/apt/keyrings/docker.asc

  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu \
    $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}") stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
  sudo apt-get update

  sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin

  sudo usermod -aG docker $USER

  echo "-> Docker installed successfully!"
else
  echo "-> Docker already installed: $(docker --version)"
fi

if ! docker compose version &> /dev/null; then
  echo "-> Installing Docker Compose..."
  sudo apt-get install -y docker-compose-plugin

  echo "-> Docker Compose installed successfully!"
else
  echo "-> Docker Compose already installed: $(docker compose version)"
fi

if ! command -v python3 &> /dev/null; then
  echo "-> Installing Python..."
  sudo apt install -y python3 python3-pip python3-venv

  echo "-> Python installed: $(python3 --version)"
else
  echo "-> Python already installed: $(python3 --version)"
fi

if ! python3 -m django --version &> /dev/null; then
  echo "-> Installing Django..."
  pip3 install django

  echo "-> Django installed successfully!"
else
  echo "-> Django already installed: $(python3 -m django --version)"
fi

echo
echo "-> Installation complete! Here's what was installed:"
echo "   - Docker: $(docker --version)"
echo "   - Docker Compose: $(docker compose version)"
echo "   - Python: $(python3 --version)"
echo "   - Django: $(python3 -m django --version)"
echo
echo "-> IMPORTANT: To use Docker without sudo, you need to:"
echo "   1. Logout and login again"
echo "   2. Or run: newgrp docker"
echo
echo "-> Ready to start development!"
