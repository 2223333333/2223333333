#!/system/bin/sh
# MacroDroid Root launcher: download installer over HTTPS, then run it.
# Status is shared with MacroDroid through a small state file.

CURL="/data/local/bin/curl"
URL="https://raw.githubusercontent.com/2223333333/2223333333/main/install-apk.sh"
FILE="/data/local/tmp/install-apk.sh"
NEW="${FILE}.new"
LOG="/data/local/tmp/apk_install.log"
STATE="/data/local/tmp/aaps_download_progress.txt"

progress() {
    TMP="${STATE}.tmp"
    {
        echo "stage=$1"
        echo "percent=0"
        echo "message=$2"
    } > "$TMP"
    mv "$TMP" "$STATE"
    # Ask MacroDroid to refresh its single floating progress display.
    /system/bin/am broadcast -a com.2223333333.aaps.UPDATE_PROGRESS -p com.arlosoft.macrodroid >/dev/null 2>&1 || true
}

fail() {
    echo "ERROR: $1"
    echo "[$(date)] ERROR: $1" >> "$LOG"
    rm -f "$NEW"
    progress "error" "Update failed: $1"
    exit 1
}

[ -x "$CURL" ] || fail "curl not found"
mkdir -p /data/local/tmp || fail "Cannot create temp directory"
 rm -f "$NEW"

progress "bootstrap" "Downloading update installer"
# Add a unique query value to avoid stale cached copies of GitHub Raw.
CACHE_URL="${URL}?cache=$(date +%s)"
"$CURL" -fL --retry 2 --connect-timeout 30 --max-time 120 "$CACHE_URL" -o "$NEW" || fail "Could not download installer from GitHub Raw"
[ -s "$NEW" ] || fail "Downloaded installer is empty"
grep -q "Convert carriage returns to newlines" "$NEW" || fail "Downloaded installer failed version check"

chmod 700 "$NEW" || fail "Cannot set installer permissions"
mv -f "$NEW" "$FILE" || fail "Could not replace local installer"
echo "[$(date)] Installer refreshed successfully" >> "$LOG"
exec /system/bin/sh "$FILE"
