# discord-rpc-docker

Run a custom Discord **Rich Presence** 24/7 from a headless Linux server, with an image or GIF and a link button, without leaving your PC on or using a client mod.

It works by running the real Discord desktop client in Docker on a virtual display (Xvfb), then using [pypresence](https://github.com/qwertyquerty/pypresence) to talk to it over Discord's local IPC socket, exactly like a game would.

> Unofficial project, not affiliated with Discord. This runs the official client with a supported feature (Rich Presence). It is **not** a self-bot and does not use your user token. Still, it logs into your account from a new environment, so use 2FA and an account you're comfortable with.

## Why not just set it over the network?

Rich Presence isn't a network API. Apps talk to a Discord client on the same machine. A headless server has no client, so this project gives it one.

## Setup

1. Create an application at <https://discord.com/developers/applications>. Its name appears as "Playing *name*". Copy the **Application ID**. No bot token or permissions are needed.
2. Host your image/GIF at a public direct URL.
3. Configure and start:

   ```bash
   git clone <this-repo> && cd discord-rpc-docker
   cp .env.example .env
   nano .env            # fill in CLIENT_ID, IMAGE_URL, text, button, VNC_PASSWORD
   docker compose up -d --build
   ```

4. **One-time login.** The container exposes a VNC desktop on localhost only. From your PC:

   ```bash
   ssh -L 5900:localhost:5900 user@your-server
   ```

   Open a VNC viewer (e.g. TigerVNC) to `localhost:5900`, enter your `VNC_PASSWORD`, log in to Discord, finish any verification, then enable **Settings → Activity Privacy → Share your detected activity**. The login is saved in a Docker volume, so you can disconnect afterwards.

5. Check it:

   ```bash
   docker compose logs 2>&1 | grep -E "connected to Discord|not responding"
   ```

   You can't see your own button, so check from another account.

## Configuration

Everything is in `.env`. After editing it, run `docker compose up -d` (no rebuild needed). Editing `rpc.py`, `entrypoint.sh` or the `Dockerfile` needs `docker compose up -d --build`.

| Variable | Purpose |
| --- | --- |
| `CLIENT_ID` | Discord application ID |
| `IMAGE_URL` | Direct URL to the large image/GIF |
| `DETAILS`, `STATE` | Text lines (blank = hidden, otherwise 2+ chars) |
| `IMAGE_TEXT` | Hover text on the image |
| `BUTTON_LABEL`, `BUTTON_URL` | One link button (http/https) |
| `VNC_PASSWORD` | Password for the login VNC session |

## Notes and gotchas

- **Animated GIFs:** support for image URLs is inconsistent. Large files (several MB) may load slowly the first time or not animate. Smaller, self-hosted files work best.
- **Emoji/symbols:** save `.env` as UTF-8. Some editors (e.g. WinSCP's built-in one) turn them into `?`.
- **Multiple sessions:** this appears as another Discord session. It merges with your PC's activity, and your status shows as Online whenever any session is Online.
- **Resource use:** Discord is an Electron app. Expect a few hundred MB of RAM. The container runs with `--disable-gpu`, since there's no GPU.

## Troubleshooting

| Log message | Meaning / fix |
| --- | --- |
| `User logged out` | Session lost. Repeat the VNC login. |
| `Could not find Discord installed and running` | Discord is still starting (wait ~90 s) or died. The watchdog restarts it if the IPC socket stops responding. |
| `Connection refused` | Stale socket from an unclean shutdown. The entrypoint clears these on start. Try `docker compose down && docker compose up -d`. |
| `render-process-gone ... crashed` | GPU-related renderer crash in a container. Handled by `--disable-gpu`. |
| Presence missing, no errors | Check "Share your detected activity" is on, and that no field is empty or under 2 characters. |

Discord updates itself inside the volume. If a bad update breaks startup, check the logs for the `app-<version>` path and the crash reason.

## How it works

- `entrypoint.sh` starts Xvfb, a light window manager, and x11vnc, then launches Discord and `rpc.py` under a D-Bus session.
- A watchdog checks that Discord's IPC socket actually accepts connections (not just that a process exists) and restarts Discord if it stops responding. It also clears stale lock/socket files on every start, which makes recovery from power cuts automatic.
- `rpc.py` reconnects forever and re-sends the activity every 15 seconds.

## Security

- VNC is bound to `127.0.0.1` only. Use an SSH tunnel and keep it that way.
- Never commit `.env`. `.gitignore` already excludes it.
- The Docker volume `discord-config` contains your logged-in Discord session. Treat it like a password and don't share or back it up somewhere public.
