#!/system/bin/sh
# Download and install the APK from the configured public Google Drive file.
# This script is intended to be launched by MacroDroid with Root.

APK_URL="https://drive.usercontent.google.com/download?export=download&id=1U6KMIbp_GcO5NeXhVBJlhQVnGfCs_-KL&authuser=0&confirm=t"
APK="/data/local/tmp/update.apk"
LOG="/data/local/tmp/apk_install.log"
CURL="/data/local/bin/curl"

log() {
    echo "[$(date)] $1" >> "$LOG"
}

fail() {
    log "ERROR: $1"
    echo "ERROR: $1"
    exit 1
}

: > "$LOG"
log "Starting APK download"

[ -x "$CURL" ] || fail "curl not found at $CURL"
mkdir -p /data/local/tmp || fail "Cannot create destination directory"
rm -f "$APK"

"$CURL" -fL --retry 2 --connect-timeout 30 --max-time 300 \
    "$APK_URL" -o "$APK" >> "$LOG" 2>&1 || fail "Download failed"

[ -s "$APK" ] || fail "Downloaded file is empty"

SIZE=$(wc -c < "$APK" | tr -d ' ')
[ "$SIZE" -gt 10000 ] || fail "Downloaded file is too small"

# APK files are ZIP archives and start with the PK signature.
MAGIC=$(od -An -tx1 -N2 "$APK" 2>/dev/null | tr -d ' \n')
[ "$MAGIC" = "504b" ] || fail "Downloaded content is not an APK/ZIP file (possibly a Drive warning page)"

HASH=$(sha256sum "$APK" 2>/dev/null | awk '{print $1}')
[ -n "$HASH" ] || fail "Could not calculate APK SHA-256"

log "Download completed: $SIZE bytes"
log "APK SHA-256: $HASH"
log "Starting package installation"

RESULT=$(pm install -r "$APK" 2>&1)
STATUS=$?
echo "$RESULT" >> "$LOG"

[ "$STATUS" -eq 0 ] || fail "Installation failed: $RESULT"
echo "$RESULT" | grep -q "Success" || fail "Package manager did not return Success"

log "Installation completed successfully"
echo "INSTALL_SUCCESS"
exit 0
