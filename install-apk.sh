#!/system/bin/sh
# Download and install the latest signed AAPS APK from the MacroDroid files GitHub Release.
# Progress is written to /data/local/tmp/aaps_download_progress.txt for MacroDroid to display.

APK_URL="https://github.com/2223333333/2223333333/releases/latest/download/aaps-latest.apk"
APK="/data/local/tmp/update.apk"
LOG="/data/local/tmp/apk_install.log"
STATE="/data/local/tmp/aaps_download_progress.txt"
RAW="/data/local/tmp/aaps_curl_progress.raw"
FIFO="/data/local/tmp/aaps_curl_progress.fifo"
CURL="/data/local/bin/curl"

progress() {
    STAGE="$1"
    PERCENT="$2"
    MESSAGE="$3"
    TMP="${STATE}.tmp"
    {
        echo "stage=$STAGE"
        echo "percent=$PERCENT"
        echo "message=$MESSAGE"
    } > "$TMP"
    mv "$TMP" "$STATE"
    # Ask MacroDroid to refresh its single floating progress display.
    /system/bin/am broadcast -a com.2223333333.aaps.UPDATE_PROGRESS -p com.arlosoft.macrodroid >/dev/null 2>&1 || true
}

log() {
    echo "[$(date)] $1" >> "$LOG"
}

fail() {
    log "ERROR: $1"
    progress "error" "0" "Update failed: $1"
    echo "ERROR: $1"
    exit 1
}

: > "$LOG"
rm -f "$RAW" "$FIFO"
progress "starting" "0" "Preparing AAPS update"
log "Starting APK download"

[ -x "$CURL" ] || fail "curl not found at $CURL"
mkdir -p /data/local/tmp || fail "Cannot create destination directory"
rm -f "$APK"

# Parse curl's live progress-bar output. Convert carriage returns to newlines
# first, because curl refreshes its progress bar with CR characters.
mkfifo "$FIFO" || fail "Cannot create progress pipe"
tr '\r' '\n' < "$FIFO" | awk -v state="$STATE" -v log="$LOG" '
    {
        print $0 >> log
        if (match($0, /[0-9]+([.][0-9]+)?%/)) {
            value = substr($0, RSTART, RLENGTH)
            sub(/%$/, "", value)
            p = int(value)
            if (p < 0) p = 0
            if (p > 100) p = 100

            # Publish only when the displayed percentage changes.
            if (p != last) {
                tmp = state ".tmp"
                printf "stage=download\npercent=%d\nmessage=Downloading AAPS: %d%%\n", p, p > tmp
                close(tmp)
                system("mv " tmp " " state)
                system("/system/bin/am broadcast -a com.2223333333.aaps.UPDATE_PROGRESS -p com.arlosoft.macrodroid >/dev/null 2>&1")
                last = p
            }
        }
    }
' &
PARSER_PID=$!

progress "download" "0" "Downloading AAPS: 0%"
"$CURL" -fL --progress-bar --retry 2 --connect-timeout 30 --max-time 300 \
    --stderr "$FIFO" "$APK_URL" -o "$APK"
DOWNLOAD_STATUS=$?

wait "$PARSER_PID" 2>/dev/null
rm -f "$FIFO" "$RAW"

[ "$DOWNLOAD_STATUS" -eq 0 ] || fail "Download failed"
progress "verify" "100" "Download complete; checking APK"
[ -s "$APK" ] || fail "Downloaded file is empty"

SIZE=$(wc -c < "$APK" | tr -d ' ')
[ "$SIZE" -gt 10000 ] || fail "Downloaded file is too small"

# APK files are ZIP archives and start with the PK signature.
MAGIC=$(od -An -tx1 -N2 "$APK" 2>/dev/null | tr -d ' \n')
[ "$MAGIC" = "504b" ] || fail "Downloaded content is not an APK/ZIP file"

HASH=$(sha256sum "$APK" 2>/dev/null | awk '{print $1}')
[ -n "$HASH" ] || fail "Could not calculate APK SHA-256"

log "Download completed: $SIZE bytes"
log "APK SHA-256: $HASH"
log "Starting package installation"
progress "install" "100" "Installing AAPS"

RESULT=$(pm install -r -d -g "$APK" 2>&1)
STATUS=$?
echo "$RESULT" >> "$LOG"

[ "$STATUS" -eq 0 ] || fail "Installation failed: $RESULT"
echo "$RESULT" | grep -q "Success" || fail "Package manager did not return Success"

log "Installation completed successfully"
progress "done" "100" "AAPS installed successfully"
echo "INSTALL_SUCCESS"
exit 0
