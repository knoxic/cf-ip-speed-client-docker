# cf-ip-speed-client Docker

Docker client for the public Cloudflare IP speed panel at `https://cf.6610000.xyz`.

This is the containerized version of the OpenWrt client logic. It keeps registration, `cfst` speed test, direct/proxy suspicion detection, CSV parsing, and upload. It does not install LuCI, does not use UCI, and does not stop or start host proxy services.

## What It Does

- Runs `CloudflareSpeedTest/cfst` against bundled Cloudflare IPv4 and IPv6 ranges.
- Registers a nickname with `/api/public/register`.
- Uploads results to `/api/public/upload`.
- Writes persistent state to `./data/state.json`.
- Marks suspicious egress routes with `direct_check.proxy_suspected`.
- Keeps running in `daemon` mode on an interval or daily schedule.

## Requirements

- Linux host recommended.
- Docker and Docker Compose.
- `network_mode: host` recommended for accurate route, egress, and IPv6 detection.

Windows and macOS Docker Desktop can build and run the image, but host networking and IPv6 behavior are not equivalent to a Linux router/NAS/host. Results from Docker Desktop should be treated as less reliable.

## Quick Start

```sh
cp .env.example .env
```

Edit `.env` and set:

```env
NICKNAME=your-public-nickname
```

Build:

```sh
docker compose build
```

Run once:

```sh
docker compose run --rm cf-ip-speed-client run
```

Run as a daemon:

```sh
docker compose up -d
```

View logs:

```sh
docker compose logs -f
```

View saved state:

```sh
docker compose run --rm cf-ip-speed-client status
```

## Configuration

Important environment variables:

| Variable | Default | Description |
|---|---:|---|
| `WORKER_URL` | `https://cf.6610000.xyz` | Public panel endpoint. |
| `NICKNAME` | required | Public contributor nickname. |
| `ENABLED` | `1` | Set `0` to skip runs. |
| `UPLOAD_ENABLED` | `1` | Set `0` to only save local results. |
| `IP_MODE` | `v4` | `v4` or `dual`. |
| `SCHEDULE_MODE` | `interval` | `interval` or `daily`. |
| `INTERVAL_HOURS` | `6` | Used when `SCHEDULE_MODE=interval`. |
| `DAILY_HOUR` | `3` | Used when `SCHEDULE_MODE=daily`. |
| `DAILY_MINUTE` | `0` | Used when `SCHEDULE_MODE=daily`. |
| `STRICT_DIRECT` | `0` | If `1`, skip upload when egress looks suspicious. |
| `CFST_ARGS` | OpenWrt defaults | Arguments passed to `cfst`. |

## Commands

```sh
docker compose run --rm cf-ip-speed-client register
docker compose run --rm cf-ip-speed-client run
docker compose run --rm cf-ip-speed-client daemon
docker compose run --rm cf-ip-speed-client status
docker compose run --rm cf-ip-speed-client logs
```

The default container command is `daemon`.

## Direct/Proxy Suspicion Detection

The client checks:

- Route interface to the tested Cloudflare IP.
- Default network interface.
- Public egress metadata from `ipinfo.io`.
- Fallback egress IP from `api.ipify.org` / `api6.ipify.org`.

It marks `proxy_suspected=true` when:

- The route interface looks like `tun*`, `wg*`, `clash*`, `mihomo*`, `sing-box*`, `tailscale*`, etc.
- The route interface differs from the default interface.
- The egress ASN looks like cloud hosting or proxy infrastructure.
- The egress country is not `CN`.

This container never stops host proxy services. If `STRICT_DIRECT=0`, suspicious data is still uploaded with a flag, and the server decides whether it participates in DNS optimization. If `STRICT_DIRECT=1`, suspicious runs are not uploaded.

## Files

Runtime files are stored under `./data`:

- `state.json`: nickname, device id, token, last run summary.
- `client.log`: client logs.
- `cfst.log`: raw `cfst` logs.
- `work/result.csv`: IPv4 result.
- `work/result-v6.csv`: IPv6 result.
- `work/upload-v4.json` and `work/upload-v6.json`: last upload payloads.

## Multi-Arch Build

The Dockerfile supports common Linux targets:

- `linux/amd64`
- `linux/arm64`
- `linux/arm/v7`
- `linux/arm/v6`
- `linux/386`

Example:

```sh
docker buildx build --platform linux/amd64,linux/arm64,linux/arm/v7 -t yourname/cf-ip-speed-client:latest .
```

## Publish To Docker Hub

Publish is handled by GitHub Actions.

1. Copy this project into a GitHub repository.
2. In the GitHub repository, add these secrets:
   - `DOCKERHUB_USERNAME`
   - `DOCKERHUB_TOKEN`
3. Run the `Publish Docker image` workflow manually.
4. Set the workflow input `image` to `your-dockerhub-name/cf-ip-speed-client`.
5. Keep the default workflow input `tag=latest`, or set a version tag such as `0.1.0`.

The workflow publishes `linux/amd64`, `linux/arm64`, and `linux/arm/v7`.
