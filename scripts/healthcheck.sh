#!/usr/bin/env bash

# Generic host and service health check.
# Exit codes: 0 healthy, 1 warning, 2 critical.

set -uo pipefail
STATUS=0

ok()       { printf '[OK]       %s\n' "$1"; }
warning()  { printf '[WARNING]  %s\n' "$1"; (( STATUS < 1 )) && STATUS=1 || true; }
critical() { printf '[CRITICAL] %s\n' "$1"; STATUS=2; }

check_container() {
    local name="$1" state
    state=$(docker inspect --format '{{.State.Status}}' "$name" 2>/dev/null || true)
    if [[ "$state" == running ]]; then
        ok "$name container is running."
    elif [[ -z "$state" ]]; then
        critical "$name container does not exist."
    else
        critical "$name container state is $state."
    fi
}

check_http() {
    local name="$1" port="$2" path="${3:-/}" code
    code=$(curl --silent --output /dev/null --write-out '%{http_code}' --max-time 5 "http://127.0.0.1:$port$path" 2>/dev/null || true)
    case "$code" in
        2??|3??|401|403) ok "$name responds on port $port (HTTP $code)." ;;
        *) critical "$name did not return an expected HTTP response on port $port (HTTP ${code:-no response})." ;;
    esac
}

check_tcp() {
    local name="$1" port="$2"
    if timeout 5 bash -c "</dev/tcp/127.0.0.1/$port" 2>/dev/null; then
        ok "$name accepts TCP connections on port $port."
    else
        critical "$name is not accepting TCP connections on port $port."
    fi
}

echo "Docker"
echo "------"
if systemctl is-active --quiet docker; then
    ok "Docker service is active."
else
    critical "Docker service is not active."
fi

if docker info >/dev/null 2>&1; then
    for container in jellyfin sonarr radarr bazarr prowlarr seerr minecraft foundry immich_server immich_postgres immich_redis immich_machine_learning; do
        check_container "$container"
    done
else
    critical "Docker daemon is not responding."
fi

echo
echo "Service responsiveness"
echo "----------------------"
check_http "Jellyfin" 8096
check_http "Sonarr" 8989
check_http "Radarr" 7878
check_http "Bazarr" 6767
check_http "Prowlarr" 9696
check_http "Seerr" 5055
check_http "Foundry VTT" 30000
check_http "Immich" 2283 /api/server/ping
check_tcp "Minecraft" 25565

echo
echo "RAID"
echo "----"
arrays=$(awk '/^md[0-9]+ :/ {print $1}' /proc/mdstat)
if [[ -z "$arrays" ]]; then
    warning "No Linux md RAID arrays were found in /proc/mdstat."
else
    while IFS= read -r array; do
        [[ -z "$array" ]] && continue
        detail=$(grep -A1 "^$array :" /proc/mdstat | tail -n 1)
        if grep -q "^$array : active" /proc/mdstat && [[ "$detail" == *"[UU]"* ]]; then
            ok "$array is active with both expected members present."
        else
            critical "$array may be degraded or rebuilding: $detail"
        fi
    done <<< "$arrays"
fi

echo
echo "Filesystem usage"
echo "-----------------"
for path in / /srv; do
    if ! mountpoint -q "$path"; then
        critical "$path is not a mountpoint."
        continue
    fi
    usage=$(df --output=pcent "$path" | tail -n 1 | tr -dc '0-9')
    if (( usage >= 90 )); then
        critical "$path is $usage% full."
    elif (( usage >= 80 )); then
        warning "$path is $usage% full."
    else
        ok "$path is $usage% full."
    fi
done

echo
echo "System load and memory"
echo "----------------------"
load=$(awk '{print $1}' /proc/loadavg)
cpus=$(nproc)
if awk -v load="$load" -v cpus="$cpus" 'BEGIN {exit !(load >= cpus)}'; then
    warning "One-minute load is $load across $cpus logical CPUs."
else
    ok "One-minute load is $load across $cpus logical CPUs."
fi

total=$(awk '/MemTotal:/ {print $2}' /proc/meminfo)
available=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)
used=$(awk -v total="$total" -v available="$available" 'BEGIN {printf "%.0f", (total-available)/total*100}')
if (( used >= 90 )); then
    critical "Memory usage is approximately $used%."
elif (( used >= 80 )); then
    warning "Memory usage is approximately $used%."
else
    ok "Memory usage is approximately $used%."
fi

echo
case "$STATUS" in
    0) echo "Overall status: HEALTHY" ;;
    1) echo "Overall status: WARNING" ;;
    2) echo "Overall status: CRITICAL" ;;
esac

exit "$STATUS"
