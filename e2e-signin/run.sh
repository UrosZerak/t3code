#!/usr/bin/env bash
# Usage: run.sh <expect-stuck|expect-works> <path to .app> <output dir>
set -euo pipefail
expectation=$1
app=$2
out=$3
mkdir -p "$out"

udid=$(xcrun simctl list devices available -j | python3 -c '
import json, re, sys
runtimes = json.load(sys.stdin)["devices"]
version = lambda r: [int(p) for p in re.search(r"SimRuntime\.iOS-([\d-]+)$", r).group(1).split("-")]
ios = sorted((r for r in runtimes if re.search(r"SimRuntime\.iOS-[\d-]+$", r) and runtimes[r]), key=version)
phones = [d for d in runtimes[ios[-1]] if d["name"].startswith("iPhone") and "Pro" in d["name"]] or [d for d in runtimes[ios[-1]] if d["name"].startswith("iPhone")]
print(phones[0]["udid"])
')
echo "Simulator: $udid"
xcrun simctl shutdown "$udid" 2>/dev/null || true
xcrun simctl erase "$udid"
xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" -b
xcrun simctl install "$udid" "$app"

xcrun simctl io "$udid" recordVideo --codec=h264 --force "$out/simulator.mp4" &
recorder=$!
sleep 3

finish() {
  kill -INT "$recorder" 2>/dev/null || true
  wait "$recorder" 2>/dev/null || true
}
trap finish EXIT

maestro --device "$udid" test e2e-signin/1-open-github-sheet.yaml --test-output-dir "$out/maestro-1"

echo "Leaving T3 Code for another app, like switching to an authenticator"
xcrun simctl launch "$udid" com.apple.Preferences
sleep 20
xcrun simctl io "$udid" screenshot "$out/03b-in-other-app.png"

echo "Returning to T3 Code"
xcrun simctl launch "$udid" com.t3tools.t3code
sleep 8
xcrun simctl io "$udid" screenshot "$out/03c-just-returned.png"

maestro --device "$udid" test e2e-signin/2-retry-sign-in.yaml --test-output-dir "$out/maestro-2"
maestro --device "$udid" test "e2e-signin/$expectation.yaml" --test-output-dir "$out/maestro-3"
