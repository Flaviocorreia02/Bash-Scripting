#!/bin/bash

# ==========================================
# Bash Scripting
# ==========================================

set -u  # Prevent use of undefined variables

# ---------------- CONFIG ------------------

DEFAULT_DOMAIN="altschoolafrica.com"
DOMAIN="${1:-$DEFAULT_DOMAIN}"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")

OUTPUT_DIR="scan_${DOMAIN}_${TIMESTAMP}"

WORDLIST="/usr/share/wordlists/dnsmap.txt"

# --------------- FUNCTIONS ----------------

print_banner() {
    echo "=========================================="
    echo "  Bash Scripting"
    echo "  Target Domain : $DOMAIN"
    echo "  Output Folder : $OUTPUT_DIR/"
    echo "=========================================="
}

check_tool() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "[!] Required tool not found: $1"
        return 1
    fi
    return 0
}

safe_run() {
    TOOL_NAME="$1"
    OUTPUT_FILE="$2"
    shift 2

    echo "[*] Running $TOOL_NAME..."

    "$@" > "$OUTPUT_DIR/$OUTPUT_FILE" 2>&1

    if [ $? -ne 0 ]; then
        echo "[!] $TOOL_NAME encountered an error." >> "$OUTPUT_DIR/$OUTPUT_FILE"
    else
        echo "[+] $TOOL_NAME completed successfully."
    fi
}

run_whois() {
    if check_tool whois; then
        safe_run "whois" "whois.txt" whois "$DOMAIN"
    else
        echo "[!] Skipping whois."
    fi
}

run_nslookup() {
    if check_tool nslookup; then
        echo "[*] Running nslookup..."
        {
            echo "===== A Record ====="
            nslookup "$DOMAIN"
            echo
            echo "===== MX Record ====="
            nslookup -query=MX "$DOMAIN"
            echo
            echo "===== NS Record ====="
            nslookup -query=NS "$DOMAIN"
        } > "$OUTPUT_DIR/nslookup.txt" 2>&1

        echo "[+] nslookup completed."
    else
        echo "[!] Skipping nslookup."
    fi
}

run_testssl() {
    if check_tool testssl; then
        safe_run "testssl" "testssl.txt" testssl "$DOMAIN"
    else
        echo "[!] Skipping testssl."
    fi
}

run_amass() {
    if check_tool amass; then
        safe_run "amass (passive)" "amass.txt" amass enum -passive -d "$DOMAIN"
    else
        echo "[!] Skipping amass."
    fi
}

run_gobuster() {
    if check_tool gobuster; then
        if [ -f "$WORDLIST" ]; then
            safe_run "gobuster DNS brute-force" "gobuster.txt" \
                gobuster dns -do "$DOMAIN" -w "$WORDLIST" -q
        else
            echo "[!] Wordlist not found: $WORDLIST"
        fi
    else
        echo "[!] Skipping gobuster."
    fi
}

# ---------------- MAIN --------------------

print_banner

echo "[*] Creating organized output directory..."
mkdir -p "$OUTPUT_DIR" || {
    echo "[!] Failed to create directory."
    exit 1
}

echo "[*] Starting scan sequence..."
echo

run_whois
run_nslookup
run_testssl
run_amass
run_gobuster

echo
echo "=========================================="
echo "[✓] Scan complete."
echo "[✓] Results stored in:"
echo "    $OUTPUT_DIR/"
echo "=========================================="

exit 0
