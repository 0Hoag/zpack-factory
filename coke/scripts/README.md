# Factory Scripts

## Hourly Check (`hourly-check.sh`)

Runs a cheap, delta-only hourly check (host RAM/tmpfs, safe `go-build*`/`go-tmp`/`qc-*` cleanup, GitLab deltas, read-only OpenCode DB check) and writes `~/.local/state/factory-hourly/{last.md,history.log,state.json}`. Silent on stdout unless there are warnings or deltas.

Install as a systemd user timer (requires `loginctl enable-linger $USER`):
```bash
mkdir -p ~/.config/systemd/user
cp scripts/hourly/factory-hourly.{service,timer} ~/.config/systemd/user/
systemctl --user daemon-reload
systemctl --user enable --now factory-hourly.timer
```
