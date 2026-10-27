# Install

## Make all files executable
```bash
chmod +x ./entrypoint.sh
chmod +x ./init_db_creation/*.sh

## Ensure network vps_microservices declared as external is created-

```bash
docker network create vps_microservices
```

## Postgres 16 and pgAdmin 4 install

```bash
sudo apt update
sudo apt install -y postgresql postgresql-contrib curl ca-certificates gnupg

curl -fsS https://www.pgadmin.org/static/packages_pgadmin_org.pub | \
  sudo gpg --dearmor -o /usr/share/keyrings/packages-pgadmin-org.gpg

echo "deb [signed-by=/usr/share/keyrings/packages-pgadmin-org.gpg] https://ftp.postgresql.org/pub/pgadmin/pgadmin4/apt/$(lsb_release -cs) pgadmin4 main" | \
  sudo tee /etc/apt/sources.list.d/pgadmin4.list

sudo apt update
sudo apt install -y pgadmin4-desktop

sudo systemctl enable --now postgresql
```

# Usage

## Container run
For DBs creation script to be run (copied and located at "/docker-entrypoint-initdb.d") when need the container volume to have to be initialized.

Therefore, we should run :

```bash
# docker compose down -v
docker compose up --build
```

## If clean install required

```bash
docker volume rm standalone-postgresql-container_pg_data
```

## Launch pgAdmin

```bash
pgadmin4
```
