#!/bin/bash
# Mac App Store screenshots → docs/appstore/ (2880×1800, framed with a headline).
# Captures the sample notes in Fixtures/AppStore, then frames them with frame-shots.swift.
# Needs Screen Recording permission for whatever runs it (Terminal, iTerm…):
#   System Settings → Privacy & Security → Screen & System Audio Recording
set -euo pipefail
cd "$(dirname "$0")/.."

./Scripts/bundle.sh release >/dev/null
RAW=build/appstore-raw
OUT=docs/appstore
mkdir -p "$RAW"

# The window subtitle shows the folder path — use a neutral one, not your home folder
NOTES="/Users/Shared/Domark Notes"
rm -rf "$NOTES"; mkdir -p "$NOTES"
cp Fixtures/AppStore/*.md "$NOTES/"

APP="$(pwd)/build/Domark.app"
# Only ever touches the throwaway copy in build/, never the one in /Applications
quit_build_copy() { pkill -f "build/Domark.app/Contents/MacOS/Domark" 2>/dev/null || true; sleep 1; }

# By process id, so a Domark you already have open is never the one captured
window_id() {
  PID=$1 swift - <<'SWIFT'
import CoreGraphics
import Foundation
let pid = Int(ProcessInfo.processInfo.environment["PID"]!)!
let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
if let w = list.first(where: { ($0["kCGWindowOwnerPID"] as? Int) == pid && ($0["kCGWindowLayer"] as? Int) == 0 }) {
  print(w["kCGWindowNumber"]!)
}
SWIFT
}

# shot <name> <light|dark> <preview|split|editor> <outline YES|NO> <file> [folder]
# Settings go in as launch arguments, so your own preferences are left alone
shot() {
  local name=$1 appearance=$2 mode=$3 outline=$4 file=$5 folder=${6:-}
  quit_build_copy
  open -n "$APP" --args -appearance "$appearance" -viewMode "$mode" -showsOutline "$outline"
  sleep 2
  [ -n "$folder" ] && { open -a "$APP" "$folder"; sleep 1; }
  open -a "$APP" "$NOTES/$file"
  sleep 2
  open -a "$APP"   # bring it to the front, so the traffic lights are in colour
  sleep 1
  local pid; pid=$(pgrep -f "build/Domark.app/Contents/MacOS/Domark" | head -1)
  local id; id=$(window_id "$pid")
  [ -n "$id" ] || { echo "❌ no Domark window found"; exit 1; }
  screencapture -o -l "$id" "$RAW/$name.png"
  echo "▸ $RAW/$name.png"
  # A window on a non-Retina display is captured at 1×, which looks soft once framed at 2880 px
  local width; width=$(sips -g pixelWidth "$RAW/$name.png" | awk '/pixelWidth/ {print $2}')
  if [ "$width" -lt 1800 ]; then
    echo "❌ captured at only ${width} px wide — the window opened on a non-Retina display."
    echo "   Put the menu bar on the built-in Retina screen (System Settings → Displays),"
    echo "   or unplug the external monitor, then run this again."
    quit_build_copy
    exit 1
  fi
}

shot reading light preview YES "Trip to Chiang Mai.md"
shot split   light split   NO  "Trip to Chiang Mai.md"
shot code    dark  preview NO  "Release Notes.md"
shot math    light preview NO  "Physics Notes.md"
shot folder  dark  preview NO  "Trip to Chiang Mai.md" "$NOTES"
quit_build_copy

swift Scripts/frame-shots.swift "$RAW" "$OUT"
echo "✅ $(pwd)/$OUT"
