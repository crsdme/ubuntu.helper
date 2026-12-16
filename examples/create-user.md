# Создать обычного юзера (вместо работы под root)

На VPS под root:

```bash
# 1. юзер + sudo
# adduser спросит пароль — это пароль для sudo на сервере (не для SSH, если есть ключ)
adduser ubuntu
usermod -aG sudo ubuntu

# опционально: sudo без пароля
# echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' | tee /etc/sudoers.d/ubuntu && chmod 440 /etc/sudoers.d/ubuntu

# 2. SSH-ключ (тот же .pub с ПК, или новый)
mkdir -p /home/ubuntu/.ssh
chmod 700 /home/ubuntu/.ssh
nano /home/ubuntu/.ssh/authorized_keys   # вставь содержимое ruins.pub
chmod 600 /home/ubuntu/.ssh/authorized_keys
chown -R ubuntu:ubuntu /home/ubuntu/.ssh

# 3. проверка: с ПК зайти как ubuntu (вторая сессия!)
#    ssh -i ... ubuntu@IP
```

На ПК в `%USERPROFILE%\.ssh\config`:

```
Host ruins.ssh
  HostName YOUR_IP
  User ubuntu
  IdentityFile C:\Users\User\.ssh\ruins\ruins
  IdentitiesOnly yes
```

Когда `ssh ruins.ssh` пускает как **ubuntu**:

```bash
# под root можно отключить вход по ключу для root (по желанию)
# или просто не класть ключи в /root/.ssh/authorized_keys
```

Дальше Helper и всё остальное — уже под `ubuntu` (`~/helper`, `~/apps`, `~/services`).
