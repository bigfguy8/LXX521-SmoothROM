#!/system/bin/sh
cmd appops set --user 0 --uid 1000 RUN_IN_BACKGROUND ignore 2>/dev/null || true
( while true; do sleep 60; cmd clipboard set "" 2>/dev/null || true; done ) &
settings put secure sensors_off_enabled 1 2>/dev/null || true
settings put secure show_sensor_privacy_indicator 1 2>/dev/null || true
( while true; do sleep 60; cmd clipboard set "" 2>/dev/null || true; done ) &
echo "Privacy guard configured"
