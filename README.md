# MctNuke

Backend for OpenMCT to support pulling data from Nucleares, a nuclear reactor
simulation game.

## Installation

- Install [Elixir](https://elixir-lang.org/install.html).
- Run `mix deps.get` to fetch dependencies.
- Start your Nucleares game and enable the webserver.
- Edit `config/config.exs` to point to your Nucleares webserver.
  - You can run the game and the `MctNuke` collector on different computers, as long as the client can reach the game.
- Run `mix run --no-halt` to start the collector.

Keep in mind, this is just the stats-collecting back-end of a working OpenMCT
setup.  To use this, you'll also need [my fork of
OpenMCT](https://github.com/wisq/openmct). This contains a fully working
OpenMCT build with the Nucleares plugin ready to go.

## Usage

For any of this data to be very useful, you'll also need to make some
dashboards.  The [examples directory](examples) contains some JSON objects you
can use as a starting point.

If you'd like a demo, check out [my own website](https://nucleares.wisq.net/)
which will have real data from my most recent session of the game.  My standard
dashboard should be set up there for anyone to view.  If it's updating in
realtime, that means I'm playing the game right now!  Feel free to create
objects (graphs, dashboards, etc) of your own — all OpenMCT objects are stored
in your browser's local storage, so you're not actually messing with my site at
all.

## Running with Docker Compose

The Compose setup runs two containers and publishes one port:

- `web`: the OpenMCT dashboard with the Nucleares plugin, served by nginx. It
  also proxies `/mct_nuke/` (HTTP and the realtime websocket) to the collector.
- `mct_nuke`: this collector. It is reachable only on the Compose network.

The game and the Docker host can be different machines on the same LAN.

On the game PC:

1. Start Nucleares and enable its webserver.
2. Note the PC's LAN IP address.
3. Allow inbound TCP port 8785 through the PC's firewall.

On the Docker host:

```sh
curl -fLO https://raw.githubusercontent.com/nomad-geek/mct_nuke/main/compose.yaml
curl -fL -o .env https://raw.githubusercontent.com/nomad-geek/mct_nuke/main/.env.example
# edit .env and set NUKE_URL to the game PC's webserver
docker compose up -d
```

Then open `http://<docker-host>:8080/`.

- Update to the newest images: `docker compose pull && docker compose up -d`
- Follow the collector's logs: `docker compose logs -f mct_nuke`

Telemetry history lives in the collector's memory, so it starts empty whenever
the `mct_nuke` container restarts.

### Configuration

Compose reads these from `.env`:

| Variable | Default | Meaning |
| --- | --- | --- |
| `NUKE_URL` | (required) | URL of the game's webserver as seen from the Docker host, e.g. `http://192.168.1.50:8785` |
| `WEB_BIND` | `0.0.0.0` | Host address the dashboard is published on |
| `WEB_PORT` | `8080` | Host port the dashboard is published on |
| `MCT_NUKE_TAG` | `latest` | Tag of `ghcr.io/nomad-geek/mct_nuke` |
| `OPENMCT_TAG` | `latest` | Tag of `ghcr.io/nomad-geek/openmct` |

`WEB_BIND=0.0.0.0` publishes the dashboard on every interface of the Docker
host. To keep it on the LAN only, set `WEB_BIND` to the host's LAN address.
Docker writes its own firewall rules for published ports, so host firewalls
such as ufw do not restrict them: `WEB_BIND` is what limits who can connect.

Both containers run with a read-only filesystem, no Linux capabilities, and a
memory limit; only `/tmp` (and nginx's rendered config) is writable, in memory.

When running the `mct_nuke` image on its own, it also reads:

| Variable | Default in the image | Meaning |
| --- | --- | --- |
| `NUKE_URL` | `http://localhost:8785` | URL of the game's webserver |
| `BIND_TO_IP` | `0.0.0.0` | Address the collector listens on |
| `BIND_TO_PORT` | `8081` | Port the collector listens on |

Image tags: `latest` is the newest build of `main`, `sha-<commit>` is a
specific commit, and a `vX.Y.Z` release tag produces `X.Y.Z` and `X.Y`. With
`latest`, `docker compose pull` moves to the newest build. To stay on a fixed
build, set `MCT_NUKE_TAG` and `OPENMCT_TAG` in `.env` to a version (`0.2.0`)
or a commit tag (`sha-0097051`).

### Building the images yourself

In this repository:

```sh
docker build -t mct_nuke .
```

In the [OpenMCT fork](https://github.com/nomad-geek/openmct):

```sh
docker build -f deploy/Dockerfile -t openmct .
```

To use local builds, set the `image:` lines in `compose.yaml` to these names.
