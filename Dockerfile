FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# Install openssh, stunnel, dan curl untuk download cloudflared
RUN apt-get update && apt-get install -y \
    openssh-server \
    stunnel4 \
    openssl \
    sudo \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Download cloudflared resmi agar proyek baru bisa buka terowongan sendiri
RUN curl -L --output /usr/local/bin/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 && \
    chmod +x /usr/local/bin/cloudflared

RUN mkdir /var/run/sshd /var/run/stunnel

# Sertifikat disinkronkan ke domain Argo abang biar gak diblokir mode TCP
RUN openssl req -new -newkey rsa:2048 -days 365 -nodes -x509 \
    -subj "/C=ID/ST=Jakarta/L=Jakarta/O=RailwaySSH/CN=ssl1.ddfathu.cc.cd" \
    -keyout /etc/stunnel/stunnel.pem -out /etc/stunnel/stunnel.pem

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/entrypoint.sh"]
