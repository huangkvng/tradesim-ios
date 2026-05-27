#!/usr/bin/env bash
# TradeSim — App Store Screenshot Capture Script
# Requires: Xcode command line tools, target simulator already booted
# Usage: chmod +x Scripts/take_screenshots.sh && ./Scripts/take_screenshots.sh
#
# Required screenshot sizes (App Store Connect, 2025):
#   6.9" iPhone 16 Pro Max: 1320 x 2868 px portrait (PRIMARY — mandatory)
#   6.5" iPhone 14 Plus:    1284 x 2778 px portrait (fallback if 6.9" not provided — not needed if 6.9" provided)
#
# Verify current requirements at: https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/

set -e

SCREENSHOTS_DIR="Screenshots"
mkdir -p "$SCREENSHOTS_DIR"

DEVICE_69="iPhone 16 Pro Max"

echo "Booting $DEVICE_69 simulator..."
xcrun simctl boot "$DEVICE_69" 2>/dev/null || true  # already booted is OK
sleep 3

echo "Taking screenshots on $DEVICE_69..."
echo "Navigate to the screen you want to capture, then press Enter."

SCREENS=("01_home" "02_portfolio" "03_markets" "04_trading" "05_leaderboard" "06_spin_wheel" "07_tutorial")

for SCREEN in "${SCREENS[@]}"; do
    echo "Ready to capture: $SCREEN"
    echo "Navigate to the ${SCREEN} screen in Simulator, then press Enter to capture."
    read -r
    OUTPATH="$SCREENSHOTS_DIR/${DEVICE_69// /_}_${SCREEN}.png"
    xcrun simctl io "$DEVICE_69" screenshot --type=png "$OUTPATH"
    echo "  Saved: $OUTPATH"
done

echo ""
echo "Done! Screenshots saved to ./$SCREENSHOTS_DIR/"
echo "Upload to App Store Connect: 6.9-inch slot (iPhone 16 Pro Max screenshots)"
echo "Verify dimensions: 1320 x 2868 px portrait expected."
