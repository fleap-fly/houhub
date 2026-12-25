#!/bin/sh
# Saves the demo computer's data as the state ./reset.sh goes back to.
set -eu
cd "$(dirname "$0")"
mkdir -p snapshot
docker compose stop houhub
docker run --rm -v houhub-demo_data:/data:ro -v "$PWD/snapshot:/snapshot" \
  --entrypoint sh ghcr.io/fleap-fly/houhub:0.59.0 -c 'tar -czf /snapshot/data.tgz -C /data .'
docker compose start houhub
ls -la snapshot
