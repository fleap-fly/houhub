# App Review demo computer

A HouHub computer for App Review (and anyone else given its token) to add in
the mobile app: `houhub-server` with a scripted demo agent and a small sample
project. It runs on the relay node us-1 in `~/houhub-demo`, served by that
node's Caddy at `https://demo.149-28-242-209.sslip.io` (sslip.io resolves the
name to the node's address, so no DNS record is needed; Caddy gets the
certificate itself).

It is shared and disposable: whoever has the token sees the same
conversations and project, and anything done there can be undone with
`reset.sh`. Keep nothing on it that matters.

- `docker-compose.yml`: the container, from the released HouHub image, with
  no capabilities, 384 MB and half a CPU. It sits on two networks of its own:
  `houhub-demo` (internal; the relay's Caddy joins it to reach the container)
  and `houhub-demo-egress` (out to the internet, for push.houhub.app). It
  shares no network with the relay's containers. The access token is
  `HOUHUB_TOKEN` in `.env` on the node, not in this repository.
- `firewall.sh` (run at boot by `houhub-demo-firewall.service`): Docker's own
  networks don't limit where the egress network goes, so these host rules
  do. The container may reach HTTPS and DNS on the internet and the node's
  own published HTTPS port (push.houhub.app resolves to this node), nothing
  else: no cloud metadata service, no private or Docker ranges, no other
  ports. A run that stops halfway leaves the previous rules in place, and
  the container's entrypoint starts the server only once the script has
  set and checked the rules since boot (`/run/houhub-demo/firewall-ok`), so
  a missing firewall keeps the demo down rather than open.
- `agent/houhub-demo-agent`: a scripted ACP agent (Node, no dependencies, no
  AI model). It reads files, runs the sample's tests for real, and for a
  "fix" prompt proposes an edit that waits for permission before it is
  written. Replies are in Chinese for Chinese prompts.
- `seed/todo-app`: the sample project. `TodoList.add` reuses ids after a
  removal, and one test fails until the agent fixes it.
- `init.sh` recreates the data from scratch; `scripts/setup.py` then registers
  the agent, switches the built-in agents and voice input off (the container is
  too small for a speech model) and seeds two conversations over the API; `snapshot.sh` saves that state, and `reset.sh` goes back to it
  (devices added since are removed too, so they need adding again).

## Setting it up

On the node, with the files in `~/houhub-demo` and `.env` holding
`HOUHUB_TOKEN=…`:

```sh
cp houhub-demo-firewall.service /etc/systemd/system/
systemctl daemon-reload
systemctl enable --now houhub-demo-firewall.service
./init.sh
```

Check it from inside: `docker exec houhub-demo curl -sm 4
http://169.254.169.254/` must time out, `docker exec houhub-demo curl -sI
https://push.houhub.app/` must answer.

The relay's Caddyfile has a site block for it, and Caddy is on the demo
network (`networks: [default, houhub-demo]` in the node's compose overlay):

```caddyfile
demo.149-28-242-209.sslip.io {
	header Strict-Transport-Security "max-age=31536000"
	reverse_proxy houhub-demo:3080
}
```

Reload Caddy in place (`docker exec houhub-relay-caddy-1 caddy reload --config
/etc/caddy/Caddyfile --adapter caddyfile`) so relay connections stay up. Then,
from any machine:

```sh
export HOUHUB_DEMO_URL=https://demo.149-28-242-209.sslip.io HOUHUB_DEMO_TOKEN=…
python3 -I scripts/setup.py en
ssh relay-us1 'cd ~/houhub-demo && ./snapshot.sh'
```

## Taking it down

`docker compose down -v` in `~/houhub-demo`, after removing the Caddy site
block and the `houhub-demo` network from the relay's compose overlay and
disconnecting Caddy from it (`docker network disconnect houhub-demo
houhub-relay-caddy-1`). Then `systemctl disable --now
houhub-demo-firewall.service`, remove the unit, and drop the rules
(for each of `HOUHUB-DEMO-A` and `HOUHUB-DEMO-B`: `iptables -D DOCKER-USER -i
houhub-demo-eg -j <chain>; iptables -F <chain>; iptables -X <chain>`).
