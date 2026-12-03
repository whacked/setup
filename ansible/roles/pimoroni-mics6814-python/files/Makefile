default:
	$(BASE_CMD)

.PHONY: abath abed dbath

BASE_CMD = python3 main.py \
           --display sh1106 \
           --height 128 \
           --rotate 2 \
           --interface spi \
           --gpio-data-command 9 \
           --spi-device 1

abath:
	LOCATION=alexh-bathroom $(BASE_CMD)

abed:
	LOCATION=alexh-bedroom $(BASE_CMD)

dbath:
	LOCATION=dad-bathroom $(BASE_CMD)

