#!/bin/bash

USER_NAME="${SSH_USER:-ddfathu}"
USER_PASS="${SSH_PASSWORD:-123456}"
MAIN_PORT="${PORT:-8080}"

# Mengambil subdomain dari variable Railway (Pastikan abang isi CF_DOMAIN_SSL di Railway)
# Contoh isi di variable Railway: ssl1.ddfathu.cc.cd
DOMAIN_ABANG="${CF_DOMAIN_SSL}"

echo "[*] Mengonfigurasi User SSH..."
if ! id "$USER_NAME" &>/dev/null; then
    useradd -m -s /bin/bash "$USER_NAME"
    usermod -aG sudo "$USER_NAME"
fi
echo "$USER_NAME:$USER_PASS" | chpasswd

echo "[*] Memulai OpenSSH Server di Port 22..."
/usr/sbin/sshd

echo "[*] Membuat konfigurasi Stunnel tunggal di Port $MAIN_PORT..."
cat <<EOF > /etc/stunnel/stunnel.conf
pid = /var/run/stunnel.pid
foreground = yes
debug = 4

[ssh-ssl]
accept = 0.0.0.0:$MAIN_PORT
connect = 127.0.0.1:22
cert = /etc/stunnel/stunnel.pem
EOF

# --- MANDALIKA SAKTI: Memaksa Cloudflare Bypass via Config ---
if [ -n "$CF_TUNNEL_TOKEN" ] && [ -n "$DOMAIN_ABANG" ]; then
    echo "[*] Membuat berkas konfigurasi Ingress Rules khusus TCP Bypass..."
    mkdir -p /etc/cloudflared
    
    cat <<EOF > /etc/cloudflared/config.yml
tunnel: $CF_TUNNEL_TOKEN
ingress:
  - hostname: $DOMAIN_ABANG
    service: tcp://127.0.0.1:$MAIN_PORT
    originRequest:
      noTLSVerify: true
  - service: http_status:404
EOF

    echo "[*] Menjalankan Argo Tunnel dengan Config Resmi..."
    cloudflared tunnel --config /etc/cloudflared/config.yml run &
else
    echo "[!] Peringatan: CF_TUNNEL_TOKEN atau CF_DOMAIN_SSL belum diisi di variable Railway!"
fi

echo "[*] Memulai Stunnel di Port Utama $MAIN_PORT..."
exec stunnel /etc/stunnel/stunnel.conf