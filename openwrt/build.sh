#!/bin/bash
set -e

# ============================================================
# nodogsplash APK build script for OpenWrt (kernel 6.12+)
# Target: qualcommax/ipq60xx (JD Cloud AX1800 Pro / Arthur)
# Source: https://github.com/xaoheea/nodogsplash
# ============================================================

# --- Config ---
TARGET="${TARGET:-qualcommax}"
SUBTARGET="${SUBTARGET:-ipq60xx}"
ARCH="${ARCH:-aarch64_cortex-a53}"
OPENWRT_VERSION="${OPENWRT_VERSION:-snapshot}"
PKG_DIR="$(cd "$(dirname "$0")" && pwd)/nodogsplash"
WORK_DIR="${WORK_DIR:-$(pwd)/build}"
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'
info()  { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

# --- Determine SDK URL ---
info "Target: $TARGET/$SUBTARGET ($ARCH)"
info "OpenWrt version: $OPENWRT_VERSION"

if [ "$OPENWRT_VERSION" = "snapshot" ]; then
    SDK_BASE_URL="https://downloads.openwrt.org/snapshots/targets/${TARGET}/${SUBTARGET}"
else
    SDK_BASE_URL="https://downloads.openwrt.org/releases/${OPENWRT_VERSION}/targets/${TARGET}/${SUBTARGET}"
fi

info "Fetching SDK URL from: $SDK_BASE_URL"

SDK_PAGE=$(curl -sL "$SDK_BASE_URL/" 2>/dev/null || error "Cannot fetch SDK directory listing")
SDK_FILE=$(echo "$SDK_PAGE" | grep -oP 'openwrt-sdk-[^"]*\.Linux-x86_64\.tar\.(xz|zst)' | head -1)

if [ -z "$SDK_FILE" ]; then
    error "Cannot find SDK tarball for $TARGET/$SUBTARGET. Check: $SDK_BASE_URL"
fi

SDK_URL="${SDK_BASE_URL}/${SDK_FILE}"
info "SDK: $SDK_FILE"

# --- Prepare work directory ---
mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

# --- Download SDK ---
SDK_TARBALL="$WORK_DIR/$SDK_FILE"
if [ -f "$SDK_TARBALL" ]; then
    info "SDK already downloaded, skipping"
else
    info "Downloading SDK..."
    curl -L -o "$SDK_TARBALL" "$SDK_URL"
fi

# --- Extract SDK ---
SDK_DIR="$WORK_DIR/$(basename "${SDK_FILE%.tar.*}")"
if [ -d "$SDK_DIR" ]; then
    info "SDK already extracted"
else
    info "Extracting SDK..."
    command -v zstd >/dev/null 2>&1 || sudo apt-get install -y zstd
    mkdir -p "$SDK_DIR"
    tar xf "$SDK_TARBALL" -C "$SDK_DIR" --strip-components=1
fi

cd "$SDK_DIR"

# --- Copy nodogsplash package ---
info "Copying nodogsplash package..."
mkdir -p package/network/services/nodogsplash
cp -r "$PKG_DIR"/* package/network/services/nodogsplash/

# --- Update feeds (for dependencies) ---
info "Updating feeds..."
./scripts/feeds update -a
./scripts/feeds install -a

# --- Configure ---
info "Configuring build..."
# Ensure APK format is enabled (snapshot SDK uses APK by default)
if grep -q "CONFIG_USE_APK" .config 2>/dev/null; then
    sed -i 's/# CONFIG_USE_APK is not set/CONFIG_USE_APK=y/' .config 2>/dev/null || true
fi

cat >> .config << 'EOF'
CONFIG_PACKAGE_nodogsplash=y
EOF

make defconfig

# --- Build ---
info "Building nodogsplash (this may take a while)..."
make package/nodogsplash/compile V=s -j"$JOBS" || {
    warn "First build attempt failed, retrying with single thread..."
    make package/nodogsplash/compile V=s -j1
}

# --- Find output ---
info "Looking for built packages..."
APK_FILES=$(find bin/ -name "nodogsplash*.apk" 2>/dev/null)
IPK_FILES=$(find bin/ -name "nodogsplash*.ipk" 2>/dev/null)

if [ -n "$APK_FILES" ]; then
    info "APK packages built successfully!"
    echo "$APK_FILES"
    # Copy to output directory
    mkdir -p "$WORK_DIR/output"
    find bin/ -name "nodogsplash*.apk" -exec cp {} "$WORK_DIR/output/" \;
    info "Packages copied to: $WORK_DIR/output/"
elif [ -n "$IPK_FILES" ]; then
    warn "Only IPK packages found (APK not enabled in this SDK)"
    echo "$IPK_FILES"
    mkdir -p "$WORK_DIR/output"
    find bin/ -name "nodogsplash*.ipk" -exec cp {} "$WORK_DIR/output/" \;
    info "Packages copied to: $WORK_DIR/output/"
else
    error "No packages found! Build may have failed."
fi

info "Done!"
