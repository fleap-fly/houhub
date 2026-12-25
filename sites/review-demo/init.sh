#!/bin/sh
# Recreates the demo computer from scratch: an empty data volume with the
# sample project (as a git repository), then starts houhub-server. The agent,
# the disabled built-in agents and the sample conversations are set up over
# the API afterwards (scripts/setup.py), then ./snapshot.sh saves the result
# for ./reset.sh. Run on the node.
set -eu
cd "$(dirname "$0")"
IMAGE=ghcr.io/fleap-fly/houhub:0.59.0
docker compose rm -sf houhub
docker volume rm houhub-demo_data 2>/dev/null || true
docker volume create houhub-demo_data >/dev/null
docker run --rm -v houhub-demo_data:/data -v "$PWD/seed:/seed:ro" --entrypoint sh "$IMAGE" -c '
  mkdir -p /data/projects /data/home
  cp -r /seed/todo-app /data/projects/
  cd /data/projects/todo-app
  git init -q -b main
  git -c user.name=Demo -c user.email=demo@houhub.app add -A
  git -c user.name=Demo -c user.email=demo@houhub.app commit -qm "Start the todo app"
'
docker compose up -d houhub
docker network connect houhub-demo houhub-relay-caddy-1 2>/dev/null || true
echo "init done"
