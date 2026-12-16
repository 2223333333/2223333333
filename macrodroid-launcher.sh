#!/system/bin/sh
# MacroDroid Root launcher: download installer over HTTPS, then run it.

CURL="/data/local/bin/curl"
URL="https://raw.githubusercontent.com/2223333333/2223333333/main/install-apk.sh"
FILE="/data/local/tmp/install-apk.sh"
LOG="/data/local/tmp/apk_install.log"

fail() {
    echo "ERROR: $1"
    echo "[$(date)] ERROR: $1" >> "$LOG"
    exit 1
}

[ -x "$CURL" ] || fail "curl not found"
mkdir -p /data/local/tmp || fail "Cannot create temp directory"
rm -f "$FILE"

# curl is synchronous: this command returns only after download completes or fails.
"$CURL" -fL --retry 2 --connect-timeout 30 --max-time 120 "$URL" -o "$FILE" || fail "Could not download installer from GitHub Raw"
[ -s "$FILE" ] || fail "Downloaded installer is empty"

chmod 700 "$FILE" || fail "Cannot set installer permissions"
exec /system/bin/sh "$FILE"
