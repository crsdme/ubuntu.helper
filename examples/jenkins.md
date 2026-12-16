# Jenkins без docker.sock (рекомендуется)

Идея: Jenkins только жмёт кнопку; **docker compose** крутится на хосте под `ubuntu` по SSH.

```text
ПК / GitHub → Jenkins (контейнер) → SSH → ubuntu@хост → ~/apps/myapp → docker compose
```

## Один раз на VPS

1. Отдельный ключ только для деплоя (на ПК или на сервере):

```bash
ssh-keygen -t ed25519 -f ~/.ssh/jenkins_deploy -N "" -C "jenkins-deploy"
# pubkey → /home/ubuntu/.ssh/authorized_keys
cat ~/.ssh/jenkins_deploy.pub >> ~/.ssh/authorized_keys
```

2. В compose у jenkins уже есть `extra_hosts: host.docker.internal:host-gateway`.  
   `docker compose up -d jenkins` (или весь стек).

3. Проверка с хоста, что контейнер достучится:

```bash
docker exec -u root -it jenkins bash -c 'apt-get update && apt-get install -y openssh-client'
# лучше вшить ssh-client в свой образ позже; для проверки ок
```

(В официальном образе ssh-клиента может не быть — поставь плагином/образом или `apt` один раз.)

## В Jenkins UI

1. Manage Plugins → **SSH Agent** (+ Pipeline).
2. Manage Credentials → Add → **SSH Username with private key**  
   - Username: `ubuntu`  
   - Private key: содержимое `jenkins_deploy`  
   - ID: `vps-deploy` (как в Jenkinsfile)
3. New Item → Pipeline → вставить `examples/Jenkinsfile` (поправь `APP_DIR`).
4. Build Now.

## Безопасность

- Ключ только на этого юзера, без sudo в pipeline.
- Пользователь `ubuntu` уже в группе `docker` (после `helper -docker` + re-login).
- Sock в Jenkins **не** монтируй.

## Если SSH к host.docker.internal не коннектится

На хосте должен слушаться SSH на интерфейсе, куда ходит bridge (обычно да на `0.0.0.0:22`).  
Альтернатива: в `DEPLOY_HOST` поставить IP хоста в docker-сети (`ip -4 addr show docker0`).

## Ещё проще на будущее

Вообще без Jenkins: GitHub Actions → `appleboy/ssh-action` → те же команды на VPS. Jenkins тогда только если любишь его UI.
