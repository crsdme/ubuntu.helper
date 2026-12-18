# GitHub Actions deploy (no docker.sock)

Same idea as `Jenkinsfile`: the button lives in GitHub; **docker compose** runs on the VPS over SSH.

```text
GitHub Actions → SSH → user@VPS → /srv/apps/myapp → git pull + compose
```

Workflow sample: `examples/deploy.yml` → copy to the **app** repo as `.github/workflows/deploy.yml`.

## One-time on VPS

```bash
# app tree (adjust name)
sudo mkdir -p /srv/apps/myapp
sudo chown "$USER:$USER" /srv/apps/myapp
cd /srv/apps/myapp
git clone git@github.com:YOU/myapp.git .

# deploy key (Actions uses the private half)
ssh-keygen -t ed25519 -f ~/.ssh/github_deploy -N "" -C "github-actions-deploy"
cat ~/.ssh/github_deploy.pub >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys ~/.ssh/github_deploy
```

User must be in `docker` (`helper docker`, then re-login).  
Keep `.env` next to compose (`chmod 600`) — never commit it.

One deploy key can serve many apps on the same host (same `SSH_*` secrets, different `cd /srv/apps/...` in each workflow).

## GitHub secrets

Repo (or org) → **Settings → Secrets and variables → Actions**:

| Secret | value |
|--------|--------|
| `SSH_HOST` | VPS IP / DNS |
| `SSH_USER` | e.g. `user` |
| `SSH_KEY` | full private key from `~/.ssh/github_deploy` |

## Wire the workflow

```bash
# in the application repository
mkdir -p .github/workflows
cp /path/to/ubuntu.helper/examples/deploy.yml .github/workflows/deploy.yml
# edit: replace /srv/apps/myapp if needed
```

Stages mirror `examples/Jenkinsfile`: **Pull → Stop → Build → Up**.

## Run

GitHub → **Actions** → **Deploy** → **Run workflow**.  
Optional: uncomment `push: branches: [main]` in the YAML for auto-deploy.

## Compact variant (one SSH)

If you do not need separate stage logs, replace the four steps with:

```yaml
      - name: Deploy
        uses: appleboy/ssh-action@v1.2.0
        with:
          host: ${{ secrets.SSH_HOST }}
          username: ${{ secrets.SSH_USER }}
          key: ${{ secrets.SSH_KEY }}
          script: |
            set -euo pipefail
            cd /srv/apps/myapp
            git pull
            docker compose stop || true
            BUILDKIT_MAX_PARALLELISM=1 docker compose build
            docker compose up -d --no-build
```

## Security

- Deploy key: this user only, no sudo in the script.
- Do not expose docker.sock to CI.
- Prefer `workflow_dispatch` until you trust auto-deploy on `main`.

## One CRM, many customer hostings

Same repo, different VPSes (each client has their own `.env` / DB).

Use `examples/deploy-multi-host.yml`:

1. GitHub → **Settings → Environments** → create `acme`, `beta`, …  
2. In **each** environment: secrets `SSH_HOST`, `SSH_USER`, `SSH_KEY` for that VPS.  
3. On each VPS: `/srv/apps/crm` = clone of the CRM repo + local `.env`.  
4. Actions → **Deploy** → Run workflow → pick customer.

```text
CRM repo (one)
    ├─ deploy → acme VPS   /srv/apps/crm
    ├─ deploy → beta VPS   /srv/apps/crm
    └─ …
```

Add a name to the workflow `options:` list when you onboard a new customer (same name as the Environment).

(If you later have many *different* apps in one repo, see `examples/deploy-monorepo.yml` — that is a different case.)

## vs Jenkins

| | GitHub Actions | Jenkins on VPS |
|--|--|--|
| UI | GitHub → Actions | your Jenkins URL |
| Host load | almost none | JVM + plugins |
| Setup | secrets + YAML | plugins + credentials + job |

Prefer Actions unless you want an on-server Jenkins UI. See also `examples/jenkins.md`.
