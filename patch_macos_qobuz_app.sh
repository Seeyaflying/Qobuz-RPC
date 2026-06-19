set -euo pipefail

pkill -f macOS_new.py 2>/dev/null || true
osascript -e 'quit app "Qobuz"' 2>/dev/null || true
sleep 2

APP="/Applications/Qobuz.app"
APP_DIR="$APP/Contents/Resources/app"
PACKAGE_JSON="$APP_DIR/package.json"

test -d "$APP_DIR" || {
    echo "Qobuz resources directory was not found:"
    echo "$APP_DIR"
    exit 1
}

test -f "$PACKAGE_JSON" || {
    echo "Qobuz package.json was not found:"
    echo "$PACKAGE_JSON"
    exit 1
}

MAIN_REL="$(python3 - "$PACKAGE_JSON" <<'PY'
import json
import sys

with open(sys.argv[1], "r", encoding="utf-8") as handle:
    package = json.load(handle)

main_entry = package.get("main")
if not main_entry:
    raise SystemExit("Qobuz package.json has no main entry")

print(main_entry)
PY
)"

MAIN="$APP_DIR/$MAIN_REL"
MOD_DIR="$(dirname "$MAIN")"
MOD="$MOD_DIR/qobuz-discord-rpc.js"
BACKUP="$MAIN.before-qobuz-rpc"

test -f "$MAIN" || {
    echo "Qobuz main entry was not found:"
    echo "$MAIN"
    exit 1
}

curl -fL \
    "https://github.com/sowahq/qobuz-discord-rpc/releases/download/v0.0.2-patch1/qobuz-discord-rpc.js" \
    -o /tmp/qobuz-discord-rpc.js

if [ ! -f "$BACKUP" ]; then
    sudo cp "$MAIN" "$BACKUP"
fi

sudo cp /tmp/qobuz-discord-rpc.js "$MOD"

if ! grep -Fq 'require("./qobuz-discord-rpc.js");' "$MAIN"; then
    TMP_FILE="$(mktemp)"

    {
        printf '%s\n' 'require("./qobuz-discord-rpc.js");'
        cat "$MAIN"
    } > "$TMP_FILE"

    sudo cp "$TMP_FILE" "$MAIN"
    rm -f "$TMP_FILE"
fi

echo
echo "Patched Qobuz main entry:"
echo "$MAIN"
echo
echo "Backup created at:"
echo "$BACKUP"

open -a Qobuz
