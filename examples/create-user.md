# Создать юзера `user` + SSH-ключ

## На VPS (сейчас под root)

```bash
# 1. юзер + sudo
# adduser спросит пароль — для sudo, не для SSH
adduser user
usermod -aG sudo user

# опционально: sudo без пароля
# echo 'user ALL=(ALL) NOPASSWD:ALL' | tee /etc/sudoers.d/user && chmod 440 /etc/sudoers.d/user

# 2. тот же pubkey с ПК (ruins.pub)
mkdir -p /home/user/.ssh
chmod 700 /home/user/.ssh
# вставь одну строку из .pub:
nano /home/user/.ssh/authorized_keys
# или сразу:
# cat >> /home/user/.ssh/authorized_keys <<'EOF'
# ssh-ed25519 AAAA... ruins
# EOF

chmod 600 /home/user/.ssh/authorized_keys
chown -R user:user /home/user/.ssh
```

## На ПК (Windows) — `%USERPROFILE%\.ssh\config`

```
Host ruins.ssh
  HostName YOUR_IP
  User user
  IdentityFile C:\Users\User\.ssh\ruins\ruins
  IdentitiesOnly yes
```

## Проверка

1. С ПК: `ssh ruins.ssh` — должен пустить как **user** (passphrase ключа, не пароль сервера).
2. На VPS: `whoami` → `user`, `echo $HOME` → `/home/user`.
3. Только после этого можно убрать ключ у root / не заходить как root.

## Дальше

Всё под `user`:

```bash
cd ~
curl -fsSL https://raw.githubusercontent.com/crsdme/ubuntu.helper/master/install.sh | HELPER_REF=master bash -s -- -path
source ~/.bashrc
cd ~/helper && ./helper -setup
```

Пути: `/home/user/helper`, `/home/user/apps`, `/home/user/services`.
