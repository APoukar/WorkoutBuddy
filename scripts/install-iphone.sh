#!/bin/bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
config=.workoutbuddy-install.local

if [[ ! -r "$config" ]]; then
    echo "Create $config with WORKOUTBUDDY_DEVELOPMENT_TEAM and WORKOUTBUDDY_DEVICE_UDID. See AGENTS.md." >&2
    exit 1
fi

# Read settings as data, without executing the local file as shell code.
team=$(sed -n 's/^WORKOUTBUDDY_DEVELOPMENT_TEAM=//p' "$config")
device=$(sed -n 's/^WORKOUTBUDDY_DEVICE_UDID=//p' "$config")
if [[ ! "$team" =~ ^[A-Z0-9]{10}$ || ! "$device" =~ ^([[:xdigit:]]{8}-[[:xdigit:]]{16}|[[:xdigit:]]{40})$ ]]; then
    echo "Set a valid signing team ID and iPhone UDID in $config, one unquoted assignment per line." >&2
    exit 1
fi

echo "Building WorkoutBuddy for iPhone…"
xcodebuild build \
    -project WorkoutBuddy.xcodeproj \
    -scheme WorkoutBuddy \
    -configuration Debug \
    -destination "id=$device" \
    -derivedDataPath DerivedData/device-install \
    -allowProvisioningUpdates \
    "DEVELOPMENT_TEAM=$team" \
    -quiet

echo "Installing WorkoutBuddy on iPhone…"
xcrun devicectl device install app --timeout 60 --device "$device" \
    DerivedData/device-install/Build/Products/Debug-iphoneos/WorkoutBuddy.app
