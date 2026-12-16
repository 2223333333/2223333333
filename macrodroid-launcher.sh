#!/system/bin/sh
# MacroDroid Root launcher: fetch the trusted installer, verify it, then run it.

CURL="/data/local/bin/curl"
URL="https://raw.githubusercontent.com/2223333333/2223333333/main/install-apk.sh"
FILE="/data/local/tmp/install-apk.sh"
EXPECTED_SHA256="c06d43a453f255f7040def0e0b59f7e2b2a4a1bdd05ac0791559bc288432d692"
LOG="/data/local/tmp/apk_install.log"

fail() {
    echo "ERROR: $1"
    echo "[$(date)] ERROR: $1" >> "$LOG"
    exit 1
}

[ -x "$CURL" ] || fail "curl not found"
mkdir -p /data/local/tmp || fail "Cannot create temp directory"
rm -f "$FILE"

"$CURL" -fL --retry 2 --connect-timeout 30 --max-time 120 "$URL" -o "$FILE" || fail "Could not download installer from GitHub Raw"
[ -s "$FILE" ] || fail "Downloaded installer is empty"

ACTUAL_SHA256=$(sha256sum "$FILE" 2>/dev/null | awk '{print $1}')
[ "$ACTUAL_SHA256" = "$EXPECTED_SHA256" ] || fail "Installer SHA-256 mismatch; refusing to run"

chmod 700 "$FILE" || fail "Cannot set installer permissions"
exec /system/bin/sh "$FILE"
