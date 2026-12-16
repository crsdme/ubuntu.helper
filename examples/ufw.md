# ufw

1. что / зачем: закрыть входящие с интернета, оставить SSH (и 80/443 если есть сайт).
2. как: `sudo ufw allow OpenSSH && sudo ufw allow 80/tcp && sudo ufw allow 443/tcp && sudo ufw --force enable && sudo ufw status verbose`
