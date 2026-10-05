# Usage

Ensure network vps_microservices declared as external is created :

```bash
docker network create vps_microservices
```

For DBs creation script to be run (copied and located at "/docker-entrypoint-initdb.d") when need the container volume to have to be initialized.

Therefore, we should run :

```bash
docker-compose down -v
docker-compose up --build
```

If clean install required :

```bash
docker volume rm standalone-postgresql-container_pg_data
```
