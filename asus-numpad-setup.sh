#!/usr/bin/env bash
# =============================================================================
# ASUS ZenBook Touchpad NumPad Driver Installer for Linux
# =============================================================================
# Supports: Debian / Ubuntu / Kali / Mint / Pop!_OS and derivatives
#
# What this does:
#   - Installs required system packages
#   - Clones and installs the asus-numberpad-driver (v6.8.7)
#   - Removes the Ctrl co-activator requirement so the numpad toggles with
#     a simple 1-second hold on the top-right corner of the touchpad
#   - Enables the driver as a systemd user service (auto-starts on login)
#
# Usage:
#   chmod +x asus-numpad-setup.sh
#   ./asus-numpad-setup.sh
#
# After install:
#   - Hold the top-right corner of your touchpad for ~1 second to toggle numpad
#   - Tap the top-left corner to cycle brightness levels
#   - Log out and back in (or reboot) if the numpad doesn't respond immediately
#
# Uninstall:
#   cd ~/asus-numberpad-driver && bash uninstall.sh
#
# Driver source: https://github.com/asus-linux-drivers/asus-numberpad-driver
# =============================================================================

set -e

DRIVER_VERSION="v6.8.7"
DRIVER_REPO="https://github.com/asus-linux-drivers/asus-numberpad-driver"
INSTALL_DIR="$HOME/asus-numberpad-driver"
CONFIG_FILE="/usr/share/asus-numberpad-driver/numberpad_dev"

# --- Colours ------------------------------------------------------------------
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'
info()    { echo -e "${GREEN}[INFO]${NC}  $*"; }
warn()    { echo -e "${YELLOW}[WARN]${NC}  $*"; }
error()   { echo -e "${RED}[ERROR]${NC} $*"; exit 1; }

# --- Checks -------------------------------------------------------------------
echo ""
echo "======================================================"
echo "  ASUS ZenBook Touchpad NumPad Driver Installer"
echo "======================================================"
echo ""

# Verify this is an ASUS ZenBook
MODEL=$(sudo dmidecode -s system-product-name 2>/dev/null || echo "Unknown")
info "Detected system: $MODEL"

if ! echo "$MODEL" | grep -qi "zenbook\|asus\|vivobook\|expertbook\|rog\|tuf"; then
    warn "This laptop may not be an ASUS model ($MODEL)."
    read -rp "Continue anyway? [y/N] " confirm
    [[ "$confirm" =~ ^[Yy]$ ]] || exit 0
fi

# Verify systemd is present
if ! command -v systemctl &>/dev/null; then
    error "systemd is required but not found. This installer supports systemd-based distros only."
fi

# --- Dependencies -------------------------------------------------------------
info "Installing required packages..."
sudo apt-get update -qq
sudo apt-get install -y libevdev2 python3-libevdev i2c-tools git
info "Dependencies installed."

# --- Clone driver -------------------------------------------------------------
if [ -d "$INSTALL_DIR" ]; then
    warn "Directory $INSTALL_DIR already exists. Removing and re-cloning..."
    rm -rf "$INSTALL_DIR"
fi

info "Cloning asus-numberpad-driver $DRIVER_VERSION..."
git clone "$DRIVER_REPO" "$INSTALL_DIR"
git -C "$INSTALL_DIR" checkout "$DRIVER_VERSION"
info "Driver cloned to $INSTALL_DIR"

# --- Install ------------------------------------------------------------------
echo ""
info "Running driver installer. Follow the prompts below."
info "When asked about co-activator key, you can press Enter to skip (we handle it after)."
echo ""

cd "$INSTALL_DIR"
bash install.sh

# --- Remove co-activator requirement ------------------------------------------
# By default the installer may set Control as a required co-activator key,
# meaning you'd need to hold Ctrl + top-right corner to toggle the numpad.
# The line below clears that so a simple 1-second hold is enough.
if [ -f "$CONFIG_FILE" ]; then
    info "Removing co-activator key requirement from config..."
    sudo sed -i 's/^top_right_icon_coactivator_key = .*/top_right_icon_coactivator_key =/' "$CONFIG_FILE"
    info "Co-activator key cleared."
else
    warn "Config file not found at $CONFIG_FILE — skipping co-activator patch."
fi

# --- Restart service ----------------------------------------------------------
SERVICE_NAME="asus_numberpad_driver@$(whoami).service"
if systemctl --user is-active --quiet "$SERVICE_NAME" 2>/dev/null; then
    info "Restarting numpad service..."
    systemctl --user restart "$SERVICE_NAME"
    info "Service restarted."
fi

# --- Done ---------------------------------------------------------------------
echo ""
echo "======================================================"
echo -e "  ${GREEN}Installation complete!${NC}"
echo "======================================================"
echo ""
echo "  To toggle the numpad:"
echo "    Hold the TOP-RIGHT corner of your touchpad for ~1 second"
echo ""
echo "  To adjust brightness:"
echo "    Tap the TOP-LEFT corner of your touchpad"
echo ""
echo "  If the numpad doesn't work immediately, log out and back in."
echo ""
echo "  To uninstall:"
echo "    cd ~/asus-numberpad-driver && bash uninstall.sh"
echo ""
