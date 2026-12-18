# Helper

Ubuntu VPS host toolkit. Apps live under `/srv` (or `$HOME`), not in this repo.

Config: **`/srv/helper/config.json`**. Edit → run `helper setup` again.

## setup

PC = Windows PowerShell. VPS = Ubuntu.

Replace every `<…>` with your value:

| placeholder | meaning |
|-------------|---------|
| `<YOUR_IP>` | VPS public IP |
| `<WINDOWS_USER>` | Windows account name (`C:\Users\…`) |
| `<VPS_USER>` | Linux login (e.g. `user`) |
| `<SSH_HOST>` | alias in ssh config (e.g. `vps`) |

### 1. SSH key (PC)

```powershell
mkdir $env:USERPROFILE\.ssh\<SSH_HOST> -Force
ssh-keygen -t ed25519 -f $env:USERPROFILE\.ssh\<SSH_HOST>\<SSH_HOST>
```

`%USERPROFILE%\.ssh\config`:

```
Host <SSH_HOST>
  HostName <YOUR_IP>
  User root
  IdentityFile C:\Users\<WINDOWS_USER>\.ssh\<SSH_HOST>\<SSH_HOST>
  IdentitiesOnly yes
```

### 2. Push pubkey to root (PC → VPS)

```powershell
type $env:USERPROFILE\.ssh\<SSH_HOST>\<SSH_HOST>.pub | ssh root@<YOUR_IP> "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys"
```

```powershell
ssh <SSH_HOST>
```

Host key changed after rebuild: `ssh-keygen -R <YOUR_IP>`

### 3. Create `<VPS_USER>` + same key

On VPS (as root):

```bash
adduser <VPS_USER>
usermod -aG sudo <VPS_USER>
```

On PC (config still `User root`):

```powershell
type $env:USERPROFILE\.ssh\<SSH_HOST>\<SSH_HOST>.pub | ssh <SSH_HOST> "mkdir -p /home/<VPS_USER>/.ssh && cat >> /home/<VPS_USER>/.ssh/authorized_keys && chmod 700 /home/<VPS_USER>/.ssh && chmod 600 /home/<VPS_USER>/.ssh/authorized_keys && chown -R <VPS_USER>:<VPS_USER> /home/<VPS_USER>/.ssh"
```

In config set `User <VPS_USER>`, then `ssh <SSH_HOST>`.

### 4. Install Helper + PATH

On VPS as `<VPS_USER>`:

```bash
sudo mkdir -p /srv/helper /srv/apps /srv/services
sudo chown -R "$USER:$USER" /srv/helper /srv/apps /srv/services

curl -fsSL https://raw.githubusercontent.com/crsdme/ubuntu.helper/master/install.sh \
  | HELPER_REF=master HELPER_DIR=/srv/helper bash -s -- path
```

New SSH session (or `source ~/.bashrc`) → use `helper`.

### 5. Config, UFW, SSH lock

```bash
nano /srv/helper/config.json
```

```json
{
  "setup": ["swap", "git", "update", "autoupdate", "fail2ban", "docker", "health", "cron"],
  "swap_gb": 2,
  "ssh_allow_users": "<VPS_USER>",
  "cron_dir": "/srv/services/cron"
}
```

```bash
sudo ufw allow OpenSSH && sudo ufw allow 80/tcp && sudo ufw allow 443/tcp
sudo ufw --force enable
```

Keep a second SSH session open:

```bash
helper ssh
sudo sshd -t && sudo systemctl reload ssh
```

### 6. Packages

```bash
helper setup
helper status
```

---

## update Helper

```bash
helper self-update
```

Pulls latest from GitHub into the install dir, keeps `config.json`, refreshes PATH wrapper.  
Push to GitHub first. Run `helper setup` / `helper cron` only if modules or schedule wiring changed.

Branch/repo override: `HELPER_REF=master HELPER_GITHUB=crsdme/ubuntu.helper helper self-update`

---

## commands

Everyday (words):

| command | purpose |
|---------|---------|
| `setup` | modules from `config.json` |
| `status` | installed state |
| `path` | `helper` on PATH |
| `scripts` | create `scripts_dir` + sample `test.sh` |
| `cron` | scripts + scheduler (`cron_dir` / timer) |
| `run [NAME]` | list or run script |
| `self-update` | pull latest Helper from GitHub |
| `help` | usage |

Modules (combinable: `helper git docker`):

| module | purpose |
|--------|---------|
| `ssh` | key-only SSH |
| `git` / `docker` / `compose` | tools |
| `update` / `autoupdate` | apt |
| `fail2ban` / `health` / `swap` / `swap=4` | host |

### scripts vs cron

```bash
helper scripts           # only scripts_dir + test.sh
helper run test

helper cron              # scripts + cron_dir + timer
# edit /srv/services/cron/jobs — names from scripts_dir
```

Your scripts/jobs are never overwritten; `tick.sh` refreshes on `helper cron`.

Deploy: `examples/github-actions.md` (`deploy.yml`, multi-host CRM: `deploy-multi-host.yml`).  
Postgres user/DB per app: `examples/postgres.md`. More: `examples/`.
