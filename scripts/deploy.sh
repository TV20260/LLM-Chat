#!/usr/bin/env bash
set -euo pipefail

COMMIT_SHA="${1:?Commit SHA puuttuu}"
APP_DIR="/opt/chatapp/app"
VENV_DIR="/opt/chatapp/venv"

if [ ! -d "$VENV_DIR" ]; then
    sudo python3 -m venv "$VENV_DIR"
fi

sudo "$VENV_DIR/bin/pip" install --quiet --upgrade pip
sudo "$VENV_DIR/bin/pip" install --quiet -r "$APP_DIR/requirements.txt"

printf '%s\n' "$COMMIT_SHA" | sudo tee "$APP_DIR/REVISION" >/dev/null
sudo chown -R chatapp:chatapp /opt/chatapp

sudo cp "$APP_DIR/deploy/nginx/chatapp.conf" /etc/nginx/snippets/chatapp.conf
sudo cp "$APP_DIR/deploy/systemd/chatapp.service" /etc/systemd/system/chatapp.service

sudo nginx -t
sudo systemctl reload nginx
sudo systemctl daemon-reload
sudo systemctl enable chatapp
sudo systemctl restart chatapp

for _ in $(seq 1 15); do
    BODY=$(curl -fsS http://127.0.0.1/week5/health || true)
    if [ "$BODY" = "$COMMIT_SHA" ]; then
        echo "Deploy onnistui, commit: $BODY"
        exit 0
    fi
    sleep 1
done

echo "Virhe: /week5/health palautti '$BODY', odotettiin '$COMMIT_SHA'" >&2
exit 1
