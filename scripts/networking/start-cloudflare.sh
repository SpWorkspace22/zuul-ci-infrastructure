#!/usr/bin/env bash
set -Eeuo pipefail

WORKSPACE="$HOME/MyPlayground/ZuulWorkspaceV2"
REPO="$WORKSPACE/zuul-config"
CONFIG="$REPO/playbooks/base/post-logs.yaml"
TUNNEL_ORIGIN="http://172.19.0.2:30080"
TUNNEL_LOG="$WORKSPACE/cloudflared.log"
TUNNEL_PID="$WORKSPACE/cloudflared.pid"

for cmd in cloudflared git python3 curl; do
    command -v "$cmd" >/dev/null || {
        echo "ERROR: $cmd is not installed."
        exit 1
    }
done

[[ -f "$CONFIG" ]] || { echo "Config not found: $CONFIG"; exit 1; }

BRANCH=$(git -C "$REPO" branch --show-current)
[[ "$BRANCH" == "main" ]] || { echo "Expected main branch; found $BRANCH"; exit 1; }

if [[ -s "$TUNNEL_PID" ]] && kill -0 "$(cat "$TUNNEL_PID")" 2>/dev/null; then
    echo "A Cloudflare process is already running. Stop it before starting another."
    exit 1
fi

echo "Starting Cloudflare Quick Tunnel..."
nohup cloudflared tunnel --url "$TUNNEL_ORIGIN" --no-autoupdate \
    > "$TUNNEL_LOG" 2>&1 < /dev/null &
PID=$!
echo "$PID" > "$TUNNEL_PID"

TUNNEL_URL=""
for i in $(seq 1 60); do
    TUNNEL_URL=$(grep -Eo 'https://[a-zA-Z0-9-]+\.trycloudflare\.com' "$TUNNEL_LOG" | head -1 || true)
    [[ -n "$TUNNEL_URL" ]] && break
    kill -0 "$PID" 2>/dev/null || { echo "Cloudflare exited:"; cat "$TUNNEL_LOG"; exit 1; }
    sleep 1
done

[[ -n "$TUNNEL_URL" ]] || { echo "Timed out waiting for tunnel URL."; tail -30 "$TUNNEL_LOG"; exit 1; }

echo "Tunnel URL: $TUNNEL_URL"
echo "Checking public Zuul endpoint..."
curl -fsS --connect-timeout 10 -o /dev/null "$TUNNEL_URL/" || {
    echo "Public endpoint check failed. Inspect $TUNNEL_LOG"
    exit 1
}

export NEW_LOG_URL="${TUNNEL_URL}/logs"
python3 - "$CONFIG" <<'PY'
import os, re, sys

path = sys.argv[1]
with open(path) as f:
    content = f.read()

pattern = r"^(\s*zuul_log_url:\s*).*$"
updated, count = re.subn(
    pattern,
    lambda m: m.group(1) + '"' + os.environ["NEW_LOG_URL"] + '"',
    content,
    flags=re.MULTILINE
)
if count != 1:
    raise SystemExit(f"Expected exactly one zuul_log_url entry; found {count}")

with open(path, "w") as f:
    f.write(updated)
print("Updated zuul_log_url:", os.environ["NEW_LOG_URL"])
PY

cd "$REPO"
git diff --check
git add playbooks/base/post-logs.yaml

if ! git diff --cached --quiet; then
    git commit -m "Update public Cloudflare log URL"
    git push origin HEAD:main
else
    echo "No configuration change to commit."
fi

echo
echo "Cloudflare tunnel is running in background."
echo "Public Zuul URL: $TUNNEL_URL"
echo "Public log URL:  $NEW_LOG_URL"
echo "GitHub App webhook URL (update this manually):"
echo "$TUNNEL_URL/api/connection/github/payload"
echo "Tunnel PID: $PID"
echo "Tunnel log: $TUNNEL_LOG"
