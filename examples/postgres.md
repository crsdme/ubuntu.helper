# Postgres: user + database под приложение

Админ инстанса — из `/srv/services/.env` (`POSTGRES_USER` / `POSTGRES_PASSWORD`).  
Каждому приложению — **свой** user и **своя** database (не админ).

## Создать (после `docker compose up` в `/srv/services`)

Админ в примере = `pgadmin`. Если у тебя `app` — замени `-U pgadmin` на `-U app`.

```bash
docker exec -it postgres psql -U pgadmin -d postgres \
  -c "CREATE USER seo_db WITH PASSWORD 'change-me-seo';"

docker exec -it postgres psql -U pgadmin -d postgres \
  -c "CREATE DATABASE seo_db OWNER seo_db;"
```

Пароль в SQL — в одинарных кавычках.

Проверка:

```bash
docker exec -it postgres psql -U seo_db -d seo_db -c '\conninfo'
```

Вторая копия приложения на том же VPS:

```bash
docker exec -it postgres psql -U pgadmin -d postgres \
  -c "CREATE USER seo_db2 WITH PASSWORD 'change-me-seo2';"
docker exec -it postgres psql -U pgadmin -d postgres \
  -c "CREATE DATABASE seo_db2 OWNER seo_db2;"
```

## В `.env` приложения (`/srv/apps/<name>/.env`)

```env
POSTGRES_USER=seo_db
POSTGRES_PASSWORD=change-me-seo
POSTGRES_DB=seo_db
```

`DATABASE_URL` → `postgresql://seo_db:…@postgres:5432/seo_db` (hostname = контейнер в `shared_network`).

## Опционально: init при первом старте

Если `postgres/data` ещё пустой, можно положить SQL в  
`/srv/services/postgres/init/01-apps.sql` (монтируется в compose как `/docker-entrypoint-initdb.d`).  
Уже существующий volume init **не** переиграет — только ручной `CREATE` выше.
