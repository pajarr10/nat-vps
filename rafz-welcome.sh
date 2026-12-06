
#!/bin/bash
# ==========================================
#  0xP4J∆R | DYNAMIC SSH SYSTEM DASHBOARD
#  Telegram: https://t.me/jarsgosling
# ==========================================

[ -t 1 ] || return 0 2>/dev/null || exit 0

# COLORS
R=$'\e[0m'
B=$'\e[1m'
CY=$'\e[38;5;51m'
BL=$'\e[38;5;39m'
PU=$'\e[38;5;141m'
GR=$'\e[38;5;46m'
YL=$'\e[38;5;220m'
RD=$'\e[38;5;203m'
GY=$'\e[38;5;245m'
WH=$'\e[38;5;255m'

# SYSTEM INFORMATION
OS=$(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-Linux}")
HOST=$(hostname 2>/dev/null)
USER_NAME=$(whoami 2>/dev/null)
KERNEL=$(uname -r 2>/dev/null)
ARCH=$(uname -m 2>/dev/null)
VIRT=$(systemd-detect-virt 2>/dev/null || echo "unknown")

# TIME / RUNTIME
TIME=$(date '+%d %b %Y %H:%M:%S')
TIMEZONE=$(date '+%Z (%z)')
UPTIME=$(uptime -p 2>/dev/null | sed 's/^up //')
BOOT=$(uptime -s 2>/dev/null)

# CPU
CPU=$(awk -F: '/model name|Hardware/ {
    sub(/^[ \t]+/, "", $2); print $2; exit
}' /proc/cpuinfo)

CPU_CORES=$(nproc 2>/dev/null || echo 1)
LOAD=$(awk '{print $1 " / " $2 " / " $3}' /proc/loadavg)

# CPU USAGE (SHORT SAMPLE)
read_cpu() {
    awk '/^cpu / {
        idle=$5+$6
        total=0
        for(i=2;i<=NF;i++) total+=$i
        print total, idle
    }' /proc/stat
}

CPU1=$(read_cpu)
sleep 0.2
CPU2=$(read_cpu)

CPU_USAGE=$(awk -v a="$CPU1" -v b="$CPU2" 'BEGIN {
    split(a,x," "); split(b,y," ")
    total=y[1]-x[1]
    idle=y[2]-x[2]
    if(total>0) printf "%.1f%%", (total-idle)*100/total
    else print "n/a"
}')

# MEMORY
RAM=$(free -m | awk '/^Mem:/ {
    printf "%d MB / %d MB", $3, $2
}')

RAM_PERCENT=$(free | awk '/^Mem:/ {
    if($2>0) printf "%.1f%%", $3*100/$2
    else print "n/a"
}')

RAM_AVAILABLE=$(free -h | awk '/^Mem:/ {print $7}')

SWAP=$(free -h | awk '/^Swap:/ {
    print $3 " / " $2
}')

SWAP_PERCENT=$(free | awk '/^Swap:/ {
    if($2>0) printf "%.1f%%", $3*100/$2
    else print "0%"
}')

# STORAGE
DISK=$(df -hP / | awk 'NR==2 {
    print $3 " / " $2
}')

DISK_FREE=$(df -hP / | awk 'NR==2 {print $4}')
DISK_PERCENT=$(df -hP / | awk 'NR==2 {print $5}')

# NETWORK
PRIVATE_IP=$(hostname -I 2>/dev/null | xargs)
INTERFACE=$(ip route show default 2>/dev/null |
    awk 'NR==1 {
        for(i=1;i<=NF;i++) if($i=="dev") print $(i+1)
    }')

GATEWAY=$(ip route show default 2>/dev/null |
    awk 'NR==1 {print $3}')

PUBLIC_IP="unavailable"

if command -v curl >/dev/null 2>&1; then
    PUBLIC_IP=$(curl -4 -fsS --max-time 2 \
        https://api.ipify.org 2>/dev/null || echo "unavailable")
elif command -v wget >/dev/null 2>&1; then
    PUBLIC_IP=$(wget -qO- -T 2 \
        https://api.ipify.org 2>/dev/null || echo "unavailable")
fi

# PROCESSES
PROCESSES=$(ps -e --no-headers 2>/dev/null | wc -l | xargs)
SESSIONS=$(who 2>/dev/null | wc -l | xargs)
LOAD_USERS=$(awk '{print $4}' /proc/loadavg)

# DEVELOPMENT
NODE=$(node -v 2>/dev/null || echo "not installed")
NPM=$(npm -v 2>/dev/null || echo "not installed")
PYTHON=$(python3 --version 2>/dev/null | awk '{print $2}')
[ -n "$PYTHON" ] || PYTHON="not installed"

PM2=$(pm2 -v 2>/dev/null | tail -n 1)
[ -n "$PM2" ] || PM2="not installed"

DOCKER="not installed"
if command -v docker >/dev/null 2>&1; then
    DOCKER=$(docker ps -q 2>/dev/null | wc -l | xargs)
    DOCKER="$DOCKER running containers"
fi

# SERVICES
service_status() {
    if command -v systemctl >/dev/null 2>&1; then
        systemctl is-active "$1" 2>/dev/null || echo "inactive"
    else
        echo "unknown"
    fi
}

SSH=$(service_status ssh)
[ "$SSH" = "inactive" ] && SSH=$(service_status sshd)

NGINX=$(service_status nginx)
APACHE=$(service_status apache2)
UFW=$(command -v ufw >/dev/null 2>&1 &&
    ufw status 2>/dev/null | head -n 1 || echo "not installed")

PORTS=$(ss -H -lntu 2>/dev/null | wc -l | xargs)

# HELPERS
section() {
    printf '\n  %s%s[ %s ]%s\n' "$PU" "$B" "$1" "$R"
    printf '  %s────────────────────────────────────────────%s\n' "$GY" "$R"
}

item() {
    printf '  %s%-15s%s : %s%s%s\n' "$CY" "$1" "$R" "$WH" "$2" "$R"
}

status_color() {
    case "$1" in
        active|running|enabled)
            printf '%s%s%s' "$GR" "$1" "$R"
            ;;
        *)
            printf '%s%s%s' "$RD" "$1" "$R"
            ;;
    esac
}

# DISPLAY
clear

printf '\n'
printf '  %s%s██████╗  ██╗  ██╗██████╗  ██╗ █████╗ ██████╗%s\n' "$CY" "$B" "$R"
printf '  %s%s██╔═████╗ ╚██╗██╔╝╚════██╗███║██╔══██╗██╔══██╗%s\n' "$BL" "$B" "$R"
printf '  %s%s██║██╔██║  ╚███╔╝  █████╔╝╚██║╚█████╔╝██████╔╝%s\n' "$PU" "$B" "$R"
printf '  %s%s████╔╝██║  ██╔██╗  ╚═══██╗ ██║██╔══██╗██╔══██╗%s\n' "$BL" "$B" "$R"
printf '  %s%s╚██████╔╝ ██╔╝ ██╗██████╔╝ ██║╚█████╔╝██║  ██║%s\n' "$CY" "$B" "$R"
printf '  %s%s ╚═════╝  ╚═╝  ╚═╝╚═════╝  ╚═╝ ╚════╝ ╚═╝  ╚═╝%s\n' "$PU" "$B" "$R"

printf '\n'
printf '  %s%s0xP4J∆R%s  %sSYSTEM MONITORING INTERFACE%s\n' "$CY" "$B" "$R" "$GY" "$R"
printf '  %s%s%s\n' "$YL" "https://t.me/jarsgosling" "$R"

printf '\n  %s┌────────────────────────────────────────────┐%s\n' "$BL" "$R"
printf '  %s│%s  %sSYSTEM STATUS: ONLINE%s                    %s│%s\n' "$BL" "$R" "$GR" "$B" "$BL" "$R"
printf '  %s│%s  %s%s%s  %s│%s\n' "$BL" "$R" "$WH" "$TIME" "$R" "$BL" "$R"
printf '  %s└────────────────────────────────────────────┘%s\n' "$BL" "$R"

section "IDENTITY"
item "Username" "$USER_NAME"
item "Hostname" "$HOST"
item "Operating OS" "$OS"
item "Kernel" "$KERNEL"
item "Architecture" "$ARCH"
item "Virtualization" "$VIRT"

section "RUNTIME"
item "Server Time" "$TIME"
item "Timezone" "$TIMEZONE"
item "Uptime" "${UPTIME:-unknown}"
item "Last Boot" "${BOOT:-unknown}"
item "Processes" "$PROCESSES"
item "Sessions" "$SESSIONS"

section "CPU MONITOR"
item "Processor" "${CPU:-unknown}"
item "CPU Cores" "$CPU_CORES"
item "CPU Usage" "$CPU_USAGE"
item "Load Average" "$LOAD"

section "MEMORY MONITOR"
item "RAM Usage" "$RAM"
item "RAM Usage %" "$RAM_PERCENT"
item "RAM Available" "$RAM_AVAILABLE"
item "Swap Usage" "$SWAP"
item "Swap Usage %" "$SWAP_PERCENT"

section "STORAGE MONITOR"
item "Root Storage" "$DISK"
item "Disk Free" "$DISK_FREE"
item "Disk Usage" "$DISK_PERCENT"

section "NETWORK INFORMATION"
item "Public IPv4" "$PUBLIC_IP"
item "Private IPv4" "$PRIVATE_IP"
item "Interface" "${INTERFACE:-unknown}"
item "Gateway" "${GATEWAY:-unknown}"
item "Listening Ports" "$PORTS"

section "SERVICE STATUS"
printf '  %-15s : %s\n' "SSH" "$(status_color "$SSH")"
printf '  %-15s : %s\n' "Nginx" "$(status_color "$NGINX")"
printf '  %-15s : %s\n' "Apache" "$(status_color "$APACHE")"
item "UFW Firewall" "$UFW"

section "DEVELOPMENT ENVIRONMENT"
item "Node.js" "$NODE"
item "NPM" "$NPM"
item "Python" "$PYTHON"
item "PM2" "$PM2"
item "Docker" "$DOCKER"

printf '\n'
printf '  %s%s➜%s  Telegram : %shttps://t.me/jarsgosling%s\n' "$GR" "$B" "$R" "$YL" "$R"
printf '  %s%s➜%s  Host     : %s%s%s\n' "$GR" "$B" "$R" "$CY" "$HOST" "$R"
printf '  %s%s➜%s  Status   : %sALL SYSTEMS MONITORED%s\n' "$GR" "$B" "$R" "$GR" "$R"

printf '\n'
printf '  %s%s0xP4J∆R WAS HERE.%s\n' "$PU" "$B" "$R"
printf '  %s────────────────────────────────────────────%s\n\n' "$GY" "$R"
