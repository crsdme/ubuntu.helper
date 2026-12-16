# Helper

Ubuntu VPS host toolkit. Apps / compose — сами в `~/services`, не здесь.

Конфиг: **`config.json`** (правка на месте). Образцы — папка **`examples/`**.

## setup

1. на пк: ключ `ssh-keygen -t ed25519 -f ~/.ssh/vps-prod` + `examples/ssh-config` → `~/.ssh/config`
2. на пк: `ssh-copy-id -i ~/.ssh/vps-prod.pub vps-prod`
3. на vps: положить Helper (скопировать папку **или**  
   `curl -fsSL https://raw.githubusercontent.com/crsdme/ubuntu.helper/main/install.sh | bash -s -- -path`)
4. на vps: `cd ~/helper` → при желании править `config.json`
5. на vps: `./helper -setup`
6. на vps: UFW — см. `examples/ufw.md`
7. на пк: `ssh vps-prod`
8. на vps: `helper -ssh` → `sudo sshd -t && sudo systemctl reload ssh`
9. на пк: `ssh vps-prod`
10. на vps: `helper -status`

Один ключ на один VPS — нормально. Passphrase каждый раз — ок; реже спрашивать: `ssh-add ~/.ssh/vps-prod` (ssh-agent).

## flags

| флаг | зачем |
|------|--------|
| `-setup` | модули из `config.json` → `setup` |
| `-ssh` | только вход по ключу (после того как ключ уже пускает) |
| `-git` | git |
| `-docker` | Docker + compose |
| `-compose` | только compose |
| `-no-compose` | Docker без compose |
| `-update` | apt upgrade сейчас |
| `-autoupdate` | security auto-updates |
| `-fail2ban` | бан SSH brute-force |
| `-health` | диск/RAM/docker каждые 15 мин → `~/services/health/status.txt` |
| `-swap` / `-swap=4` | файл **`/swapfile`** на корневом диске (+ fstab) |
| `-cron` | `~/services/cron` — свои скрипты по расписанию |
| `-path` / `-link` | `helper` в PATH |
| `-status` | что стоит |
| `-h` | help |

## health

Раз в 15 минут смотрит диск `/`, память, docker; пишет `~/services/health/status.txt` (+ лог). Это не uptime сайта снаружи.

## cron

Путь задаётся в `config.json` → `cron_dir` (по умолчанию `services/cron` = `~/services/cron`).  
Примеры: `"cron_dir": "jobs"`, `"cron_dir": "~/mycron"`, `"cron_dir": "/opt/cron"`.

После `-cron` (или в `-setup`):

- `$cron_dir/jobs` — строки `м ч дом мес нед  script.sh`
- `$cron_dir/scripts/` — только отсюда запускается (без `../`)
- логи: `$cron_dir/log/`

Стартовые `backup.sh` / `prune.sh` копируются из `examples/cron/`. Правь под свои контейнеры БД.

**Насколько ок:** нормально для своего VPS, если скрипты только твои и без `curl|bash` из сети. Timer от пользователя Helper; `prune.sh` дергает `sudo apt` — нужен NOPASSWD или пароль в логе упадёт.

## backup (через cron)

`examples/cron/scripts/backup.sh`: архивирует папки из `PATHS`, делает `pg_dumpall` / `mysqldump` из docker-контейнеров, кладёт в `~/services/backups/ДАТА/`, старое чистит по `KEEP_DAYS`. Под себя — копия в `~/services/cron/scripts/` и правки.

## examples/

Сюда клади свой best practice и копируй руками на хост: `config.json`, `ufw.md`, `ssh-config`, `cron/`.
