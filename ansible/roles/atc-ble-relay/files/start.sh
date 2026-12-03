#!/usr/bin/env bash
# Loop wrapper for gatt-relay.sh: sweep every configured BLE sensor, then wait
# INTERVAL_SECONDS and repeat. All config (BROKER_HOST, DEVICE_SETTINGS_FILE)
# comes from the environment, which the systemd unit supplies via
# EnvironmentFile=. Nothing here is host-specific.
cd "$(dirname "$0")" || exit 1
interval=${INTERVAL_SECONDS:-300}
while true; do
	./gatt-relay.sh
	sleep "$interval"
done
