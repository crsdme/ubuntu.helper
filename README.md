# Helper

Ubuntu VPS toolkit (firewall/docker/swap/cron…). Приложения — сами в `/srv` или `~/`.

Конфиг: **`/srv/helper/config.json`** (или `~/helper/config.json`).  
`examples/config.json` — только образец. Правишь → снова `./helper -setup`.

## setup

ПК = Windows. VPS = Ubuntu. Короткий план:

### 1. Создать ключ (ПК)

```powershell
mkdir $env:USERPROFILE\.ssh -Force
ssh-keygen -t ed25519 -f $env:USERPROFILE\.ssh\ruins\ruins
```

`%USERPROFILE%\.ssh\config` (см. `examples/ssh-config`):

```
Host ruins.ssh
  HostName ТВОЙ_IP
  User root
  IdentityFile C:\Users\User\.ssh\ruins\ruins
  IdentitiesOnly yes
```

Pubkey на VPS (под root один раз) или в панели хостинга.

### 2. Создать пользователя и доступы (VPS, под root)

См. `examples/create-user.md`:

```bash
adduser user && usermod -aG sudo user
# pubkey → /home/user/.ssh/authorized_keys
# chown -R user:user /home/user/.ssh
```

На ПК в config смени: `User user`.

### 3. Скачать Helper + сразу PATH (VPS)

`-path` в конце = symlink `helper` в `~/.local/bin` и строка в `~/.bashrc`.

```bash
sudo mkdir -p /srv/helper /srv/apps /srv/services
sudo chown -R "$USER:$USER" /srv/helper /srv/apps /srv/services

curl -fsSL https://raw.githubusercontent.com/crsdme/ubuntu.helper/master/install.sh \
  | HELPER_REF=master HELPER_DIR=/srv/helper bash -s -- -path
```

Чтобы в **этом же** терминале заработало просто `helper` (без `./`):  
`source ~/.bashrc` — подтянуть PATH.  
Или закрой SSH и зайди снова — то же самое без `source`.

Дальше везде: `helper …` (не обязательно `cd /srv/helper`).

### 4. Config + SSH lock

```bash
nano /srv/helper/config.json   # setup[], swap_gb, ssh_allow_users, cron_dir
# UFW: examples/ufw.md

# когда ключ уже пускает:
helper -ssh
sudo sshd -t && sudo systemctl reload ssh
```

### 5. Зайти под user (ПК)

```powershell
ssh ruins.ssh
```

Host key changed после переустановки VPS: `ssh-keygen -R ТВОЙ_IP`

### 6. Пакеты / swap / остальное — через `helper`

```bash
helper -setup          # сам: swap → update → docker → …
# или по шагам:  helper -swap   потом   helper -setup
helper -status
```

Потом: compose из `examples/`, cron, домены.

---

## flags

| флаг | зачем |
|------|--------|
| `-setup` | модули из `config.json` |
| `-ssh` | только вход по ключу |
| `-git` | git |
| `-docker` | Docker + compose |
| `-compose` | только compose |
| `-no-compose` | Docker без compose |
| `-update` | apt upgrade сейчас |
| `-autoupdate` | security auto-updates |
| `-fail2ban` | бан SSH brute-force |
| `-health` | диск/RAM/docker → status.txt |
| `-swap` / `-swap=4` | `/swapfile` |
| `-cron` | jobs + scripts |
| `-path` / `-link` | helper в PATH |
| `-status` | что стоит |
| `-h` | help |

## examples/

`create-user.md`, `ufw.md`, `ssh-config`, `config.json`, `docker-compose.yml`, `cron/`, `secrets.md`, `jenkins.md`.
