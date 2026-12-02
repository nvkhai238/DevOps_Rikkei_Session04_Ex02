#!/usr/bin/env bash
# Run the stack from .env, then check: secrets come from .env, DB port is closed on the host,
# storex-net isolates PostgreSQL from containers on the default bridge network.
set -u
cd "$(dirname "$0")"
exec 3>&1  # command echo goes to fd 3 so pipes after run() do not filter it
run() { echo -e "\033[1;33m\$ $*\033[0m" >&3; "$@"; }

if [ ! -f .env ]; then  # demo only: create .env from the template with a random password
  sed "s/^DB_PASS=.*/DB_PASS=$(head -c 12 /dev/urandom | od -An -tx1 | tr -d ' \n')/" .env.example > .env
fi
run git check-ignore -v .env
run grep -n "DB_PASS\|POSTGRES_PASSWORD" docker-compose.yml
run docker compose up -d --build --quiet-pull 2>&1 | grep -v -e Building -e '^#' -e '^\s*$'
for _ in $(seq 60); do docker compose logs backend 2>&1 | grep -q "Connected to database" && break; sleep 1; done
run docker compose ps --format "table {{.Service}}\t{{.Status}}\t{{.Ports}}"
run docker compose logs backend 2>&1 | grep "Connected to database"
run curl -s localhost:8080/actuator/health; echo

echo "===== Host khong truy cap duoc PostgreSQL (port 5432 da dong) ====="
run nc -zv -w 2 127.0.0.1 5432

echo "===== Custom network storex-net ====="
run docker network inspect storex-net --format '{{range .Containers}}{{.Name}} {{.IPv4Address}}{{println}}{{end}}'
PG_IP=$(docker inspect -f '{{(index .NetworkSettings.Networks "storex-net").IPAddress}}' "$(docker compose ps -q postgres)")
echo "# Container la tren default bridge, ping DB theo ten va theo IP:"
run docker run --rm alpine ping -c 1 -W 2 postgres
run docker run --rm alpine ping -c 2 -W 2 "$PG_IP"
echo "# Container trong storex-net:"
run docker run --rm --network storex-net alpine ping -c 1 -W 2 postgres

run docker compose down
