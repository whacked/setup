#!/usr/bin/env bash
#
# Read one CO2 (ppm) + temperature (degC) sample from the USB CO2 monitor
# (Holtek / Zytemp "USB-zyTemp", USB 04d9:a052) and publish it to MQTT.
#
# Nothing here is host-specific: all configuration comes from the environment
# (the systemd unit supplies it via EnvironmentFile=<install_dir>/relay.env):
#   BROKER_HOST      (required) MQTT broker host/IP
#   BROKER_PORT      (default 1883)
#   TOPIC            (default environment/sensors/co2meter)
#   LOCATION         (default unknown) placement label included in the payload
#   INTERVAL_SECONDS (default 900) seconds between samples in loop mode
#   CO2METER_PYTHON  (default /opt/co2meter/venv/bin/python)
#   CO2METER_READ    (default /opt/co2meter/co2meter_read.py)
#
# Usage:
#   co2meter-relay.sh          loop forever, publishing every INTERVAL_SECONDS
#   co2meter-relay.sh --once   publish a single sample and exit

broker_host=${BROKER_HOST}
[ -z "$broker_host" ] && { echo "BROKER_HOST is not set" >&2; exit 1; }
broker_port=${BROKER_PORT:-1883}
topic=${TOPIC:-environment/sensors/co2meter}
location=${LOCATION:-unknown}
interval=${INTERVAL_SECONDS:-900}
reader_python=${CO2METER_PYTHON:-/opt/co2meter/venv/bin/python}
reader_script=${CO2METER_READ:-/opt/co2meter/co2meter_read.py}

publish_once() {
	# Reading looks like: "792 ppm  26.4 C"
	local reading co2 temperature timestamp payload
	reading=$("$reader_python" "$reader_script")
	co2=$(echo "$reading" | awk '{print $1}')
	temperature=$(echo "$reading" | awk '{print $3}')

	if [ -z "$co2" ] || [ -z "$temperature" ]; then
		echo "could not parse reading: '$reading'" >&2
		return 1
	fi

	timestamp=$(date +%s)
	payload='{"location":"'"$location"'","co2.ppm":'"$co2"',"temperature.C":'"$temperature"',"timestamp":'"$timestamp"'}'
	echo "$payload" | jq .

	mosquitto_pub -h "$broker_host" -p "$broker_port" -t "$topic" -m "$payload"
}

if [ "${1:-}" = "--once" ]; then
	publish_once
	exit $?
fi

while true; do
	publish_once || true
	sleep "$interval"
done
