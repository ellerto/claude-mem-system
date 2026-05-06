---
name: weather-station-fleet
description: Fictional example showing the project-manifest pattern — a fleet of low-power weather stations with central ingest
type: project
tags: [weather-station-fleet, hardware, ingest, mqtt, lorawan]
---

# weather-station-fleet (example)

> **This is a fictional example.** Use it as a template when writing your own `projects/<name>.md` manifest. None of the names, hosts, or details are real.

**Location:** `$HOME/Documents/Code/weather-station-fleet`
**Status:** active — fleet of 12 stations deployed; ingest service running on `ingest.example.local`.

## Core model

Twelve solar-powered stations report wind, temperature, humidity, and rainfall every 10 minutes over LoRaWAN. The gateway forwards readings to an MQTT broker, which a small Python ingest service drains into a PostgreSQL `readings` table. A nightly job rolls minute-level data up into hourly and daily aggregates.

Stations identify themselves by a 6-character `station_id` baked into firmware at provisioning. The provisioning script lives in `tools/provision_station.py` and must be run with the LoRaWAN dongle plugged in.

## Key facts

- **Time zone:** UTC at ingest; presentation layer converts to local on the dashboard.
- **Power budget:** stations expect ≥4 hours of direct sun per day; deployments below that latitude/season threshold need supplementary battery.
- **Firmware versions in the field:** mostly `v1.4.2`; three early units still on `v1.3.x` — flag for upgrade next site visit.
- **Calibration cadence:** quarterly on-site cup-anemometer cross-check; results recorded in `calibration_log.md`.

## Deep dives

- LoRaWAN gateway tuning and dropped-packet root cause → [details/weather_station_gateway.md](../details/weather_station_gateway.md)
- Rainfall tipping-bucket false-positive analysis → [details/weather_station_rainfall.md](../details/weather_station_rainfall.md)
- Provisioning script gotchas → [details/weather_station_provisioning.md](../details/weather_station_provisioning.md)

## Related

- Shared ingest patterns with the soil-moisture fleet → [shared/sensor_ingest.md](../shared/sensor_ingest.md)
- Same PostgreSQL host as the soil-moisture fleet → see [INDEX.md](../INDEX.md) "By host"
