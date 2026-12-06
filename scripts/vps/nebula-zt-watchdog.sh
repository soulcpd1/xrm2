#!/bin/bash
LOG="/var/log/nebula-zt-watchdog.log"
NEBULA_PEER="192.168.100.2"
ZT_PEER="10.147.17.73"
MAX_DOWN_TIME=300
RESTART_COOLDOWN=900
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOG"; }
check_peer() {
    if [ "$1" == "$NEBULA_PEER" ]; then
        ping -I nebula1 -c 2 -W 3 "$1" > /dev/null 2>&1
    else
        ping -I ztss4sxsjb -c 2 -W 3 "$1" > /dev/null 2>&1
    fi
}
check_and_restart() {
    local peer="$1" service="$2"
    local down_file="/var/run/${service}-down-since" cooldown_file="/var/run/${service}-last-restart"
    if check_peer "$peer"; then rm -f "$down_file" "$cooldown_file"; return 0; fi
    local now=$(date +%s)
    [ ! -f "$down_file" ] && { echo "$now" > "$down_file"; log "$service DOWN ($peer), grace 5m"; return 0; }
    local down_duration=$((now - $(cat "$down_file")))
    [ "$down_duration" -lt "$MAX_DOWN_TIME" ] && { log "$service still DOWN ${down_duration}s"; return 0; }
    if [ -f "$cooldown_file" ] && [ $((now - $(cat "$cooldown_file"))) -lt "$RESTART_COOLDOWN" ]; then
        log "$service DOWN ${down_duration}s, cooldown active"; return 0
    fi
    log "$service DOWN ${down_duration}s (>5m). Restarting $service..."
    echo "$now" > "$cooldown_file"
    systemctl restart "$service"; sleep 5
    check_peer "$peer" && { log "$service RESTORED"; rm -f "$down_file" "$cooldown_file"; } || log "ERROR: $service still DOWN (cooldown ${RESTART_COOLDOWN}s)"
}
check_and_restart "$NEBULA_PEER" "nebula"
check_and_restart "$ZT_PEER" "zerotier-one"
