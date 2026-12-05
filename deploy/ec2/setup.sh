#!/usr/bin/env bash
# Sets up (or updates) the Bé Thông Minh server on an Ubuntu EC2 machine:
#   VieNeu-TTS (natural voice, port 8000, this machine only)
#   the app server (web app + /tts + /voice, port 8080, this machine only)
#   Caddy in front (ports 80/443, automatic HTTPS when DOMAIN is set)
# All three run as services and start again after a reboot.
#
# Run on the EC2 machine, after deploy/ec2/upload.ps1 copied the app to ~/gamekid:
#   DOMAIN=be.example.com bash ~/gamekid/deploy/ec2/setup.sh
#   bash ~/gamekid/deploy/ec2/setup.sh            # no domain: http://<IP> only
# Safe to run again (after each upload).
set -euo pipefail

APP="${APP:-$HOME/gamekid}"
VIENEU="${VIENEU:-$HOME/VieNeu-TTS}"
DOMAIN="${DOMAIN:-}"
TTS_RATE="${TTS_RATE:-60}"
ME="$(id -un)"

say() { printf '\n\033[1;35m== %s\033[0m\n' "$*"; }

[ -f "$APP/server/bin/server.dart" ] || { echo "Missing $APP/server: run deploy/ec2/upload.ps1 first."; exit 1; }

say "System packages (git, ffmpeg, Dart, Caddy)"
sudo apt-get update -y
sudo apt-get install -y git ffmpeg curl gpg tmux apt-transport-https debian-keyring debian-archive-keyring
if ! command -v dart >/dev/null; then
  curl -fsSL https://dl-ssl.google.com/linux/linux_signing_key.pub | sudo gpg --dearmor --yes -o /usr/share/keyrings/dart.gpg
  echo 'deb [signed-by=/usr/share/keyrings/dart.gpg arch=amd64] https://storage.googleapis.com/download.dartlang.org/linux/debian stable main' |
    sudo tee /etc/apt/sources.list.d/dart_stable.list >/dev/null
  sudo apt-get update -y && sudo apt-get install -y dart
fi
if ! command -v caddy >/dev/null; then
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | sudo gpg --dearmor --yes -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg
  curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | sudo tee /etc/apt/sources.list.d/caddy-stable.list >/dev/null
  sudo apt-get update -y && sudo apt-get install -y caddy
fi

say "uv + VieNeu-TTS"
if ! command -v uv >/dev/null && [ ! -x "$HOME/.local/bin/uv" ]; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi
UV="$(command -v uv || echo "$HOME/.local/bin/uv")"
if [ ! -d "$VIENEU/.git" ]; then
  git clone --depth 1 https://github.com/pnnbao97/VieNeu-TTS.git "$VIENEU"
fi
(cd "$VIENEU" && "$UV" sync)

say "App server packages"
(cd "$APP/server" && dart pub get)

say "Services"
sudo tee /etc/systemd/system/vieneu.service >/dev/null <<EOF
[Unit]
Description=VieNeu-TTS (natural Vietnamese + English voice)
After=network-online.target

[Service]
User=$ME
WorkingDirectory=$VIENEU
Environment=HOST=127.0.0.1
Environment=PORT=8000
ExecStart=$UV run python -m apps.openai_speech
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

sudo tee /etc/systemd/system/gamekid.service >/dev/null <<EOF
[Unit]
Description=Bé Thông Minh app server (web app, /tts, /voice)
After=network-online.target vieneu.service

[Service]
User=$ME
WorkingDirectory=$APP/server
Environment=PORT=8080
Environment=WEB_DIR=$APP/build/web
Environment=VOICE_DIR=$APP/server/voice_pack
Environment=PIPER_DATA=$APP/assets/piper/vi
Environment=TTS_RATE=$TTS_RATE
Environment=TRUST_PROXY=1
ExecStart=$(command -v dart) run bin/server.dart
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# Caddy: HTTPS for the domain (certificate from Let's Encrypt), else plain
# http on port 80. Only Caddy faces the Internet.
SITE="${DOMAIN:-:80}"
sudo tee /etc/caddy/Caddyfile >/dev/null <<EOF
$SITE {
  encode gzip
  reverse_proxy 127.0.0.1:8080
}
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now vieneu.service
sudo systemctl enable gamekid.service
sudo systemctl restart gamekid.service
sudo systemctl enable caddy
sudo systemctl restart caddy

say "Waiting for VieNeu (the first start downloads its model, a few minutes)"
for i in $(seq 1 120); do
  if curl -fs http://127.0.0.1:8000/health >/dev/null; then echo "VieNeu is up."; break; fi
  sleep 5
done
sleep 3
echo "App server: $(curl -fs http://127.0.0.1:8080/health || echo 'not answering yet: sudo journalctl -u gamekid -n 50')"

IP="$(curl -fs --max-time 3 http://checkip.amazonaws.com || echo '<IP of this machine>')"
say "Done"
if [ -n "$DOMAIN" ]; then
  echo "Open: https://$DOMAIN   (DNS of $DOMAIN must point to $IP)"
else
  echo "Open: http://$IP"
fi
cat <<EOF

Voice pack (natural voice on phones, even offline), once, and after adding questions:
  cd $APP/server && tmux new -s render 'dart run bin/server.dart prerender voice_texts.json'
  (needs voice_texts.json: upload.ps1 -Texts makes it)

Logs:     sudo journalctl -u gamekid -f     sudo journalctl -u vieneu -f
Restart:  sudo systemctl restart gamekid vieneu
EOF
