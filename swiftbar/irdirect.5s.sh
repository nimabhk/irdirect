#!/usr/bin/env bash
# <xbar.title>irdirect Proxy</xbar.title>
# <xbar.version>1.0</xbar.version>
# <xbar.desc>Toggle irdirect direct Iranian ISP proxy on 127.0.0.1:58888</xbar.desc>
# <swiftbar.hideAbout>true</swiftbar.hideAbout>
# <swiftbar.hideRunInTerminal>true</swiftbar.hideRunInTerminal>
# <swiftbar.hideDisablePlugin>true</swiftbar.hideDisablePlugin>
# <swiftbar.hideSwiftBar>false</swiftbar.hideSwiftBar>
# <swiftbar.refreshOnOpen>true</swiftbar.refreshOnOpen>

set -u

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

PORT=58888
HOST="127.0.0.1"
IRDIRECT_BIN="/usr/local/bin/irdirect"
STATE_DIR="$HOME/.cache/irdirect"
PID_FILE="$STATE_DIR/irdirect.pid"
LOG_FILE="$STATE_DIR/irdirect.log"
SESSION_FILE="$STATE_DIR/swiftbar.session"
SELF="$0"

mkdir -p "$STATE_DIR"

notify() {
    local msg="$1"
    /usr/bin/osascript -e "display notification \"$msg\" with title \"irdirect Proxy\"" >/dev/null 2>&1 || true
}

get_listener_pid() {
    /usr/sbin/lsof -nP -iTCP:"$PORT" -sTCP:LISTEN -t 2>/dev/null | head -n 1
}

is_irdirect_pid() {
    local pid="$1"
    [[ -z "$pid" ]] && return 1
    local cmd
    cmd="$(/bin/ps -p "$pid" -o command= 2>/dev/null || true)"
    [[ "$cmd" == *"irdirect"* ]]
}

do_start() {
    local existing_pid
    existing_pid="$(get_listener_pid)"
    if [[ -n "$existing_pid" ]]; then
        if is_irdirect_pid "$existing_pid"; then
            return 0
        else
            notify "Port $PORT is already used by PID $existing_pid"
            return 1
        fi
    fi

    if [[ ! -x "$IRDIRECT_BIN" ]]; then
        notify "irdirect binary not found at $IRDIRECT_BIN"
        return 1
    fi

    if [[ -s "$LOG_FILE" ]]; then
        mv -f "$LOG_FILE" "${LOG_FILE}.prev" 2>/dev/null || true
    fi
    : > "$LOG_FILE"
    /usr/bin/nohup "$IRDIRECT_BIN" --listen -p "$PORT" --idle-timeout 0 >> "$LOG_FILE" 2>&1 < /dev/null &
    local new_pid=$!
    disown "$new_pid" 2>/dev/null || true
    echo "$new_pid" > "$PID_FILE"

    # Wait up to 8s for port to open (pre-flight gateway check may take ~2.5s)
    local i
    for i in $(seq 1 32); do
        if [[ -n "$(get_listener_pid)" ]]; then
            notify "Connected on $HOST:$PORT"
            return 0
        fi
        if ! kill -0 "$new_pid" 2>/dev/null; then
            local err
            err="$(tail -n 1 "$LOG_FILE" 2>/dev/null | tr '"' "'")"
            notify "Failed to start: ${err:-exit early}"
            rm -f "$PID_FILE"
            return 1
        fi
        sleep 0.25
    done

    notify "Timed out waiting for port $PORT"
    return 1
}

do_stop() {
    local pid
    pid="$(get_listener_pid)"

    if [[ -z "$pid" && -f "$PID_FILE" ]]; then
        local file_pid
        file_pid="$(cat "$PID_FILE" 2>/dev/null || true)"
        if [[ -n "$file_pid" ]] && kill -0 "$file_pid" 2>/dev/null && is_irdirect_pid "$file_pid"; then
            pid="$file_pid"
        fi
    fi

    if [[ -z "$pid" ]]; then
        rm -f "$PID_FILE"
        return 0
    fi

    if ! is_irdirect_pid "$pid"; then
        notify "Refused to kill non-irdirect PID $pid on port $PORT"
        return 1
    fi

    kill -TERM "$pid" 2>/dev/null || true
    local i
    for i in $(seq 1 20); do
        if ! kill -0 "$pid" 2>/dev/null; then
            rm -f "$PID_FILE"
            notify "Disconnected"
            return 0
        fi
        sleep 0.15
    done

    kill -KILL "$pid" 2>/dev/null || true
    rm -f "$PID_FILE"
    notify "Force stopped (PID $pid)"
    return 0
}

do_restart() {
    do_stop
    sleep 0.3
    do_start
}

do_doctor() {
    clear
    echo "Running irdirect --doctor..."
    echo
    "$IRDIRECT_BIN" --doctor
    local rc=$?
    echo
    echo "Exit code: $rc"
    read -r -p "Press Enter to close..." _
}

case "${1:-}" in
    start)
        do_start
        exit $?
        ;;
    stop)
        do_stop
        exit $?
        ;;
    restart)
        do_restart
        exit $?
        ;;
    doctor)
        do_doctor
        exit 0
        ;;
    copy_hostport)
        printf '%s' "$HOST:$PORT" | /usr/bin/pbcopy
        notify "Copied $HOST:$PORT"
        exit 0
        ;;
    copy_http)
        printf '%s' "http://$HOST:$PORT" | /usr/bin/pbcopy
        notify "Copied http://$HOST:$PORT"
        exit 0
        ;;
    copy_socks)
        printf '%s' "socks5h://$HOST:$PORT" | /usr/bin/pbcopy
        notify "Copied socks5h://$HOST:$PORT"
        exit 0
        ;;
esac

get_swiftbar_session() {
    local sb_pid="${PPID:-}" sb_start
    [[ -z "$sb_pid" || "$sb_pid" -le 1 ]] && return 1
    sb_start="$(/bin/ps -p "$sb_pid" -o lstart= 2>/dev/null | awk '{$1=$1; print}' || true)"
    [[ -z "$sb_start" ]] && return 1
    printf '%s:%s' "$sb_pid" "$sb_start"
}

# Auto-start once per SwiftBar launch so manual "Turn Off" stays off until SwiftBar restarts
ensure_autostart() {
    [[ "${SWIFTBAR:-}" == "1" ]] || return 0
    local current_session saved_session
    current_session="$(get_swiftbar_session)" || return 0
    saved_session="$(cat "$SESSION_FILE" 2>/dev/null || true)"
    if [[ "$saved_session" != "$current_session" ]]; then
        printf '%s\n' "$current_session" > "$SESSION_FILE"
        do_start >/dev/null 2>&1 || true
    fi
}

# --- Render SwiftBar Menu ---
ensure_autostart
PID="$(get_listener_pid)"

if [[ -n "$PID" ]]; then
    if is_irdirect_pid "$PID"; then
        RSS_KB="$(/bin/ps -p "$PID" -o rss= 2>/dev/null | tr -d ' ' || echo 0)"
        MEM_MB="$(awk -v k="${RSS_KB:-0}" 'BEGIN { printf "%.1f MB", k/1024 }')"
        UPTIME="$(/bin/ps -p "$PID" -o etime= 2>/dev/null | tr -d ' ' || echo "-")"
        IFACE="$(grep -o 'Interface: [^)]*' "$LOG_FILE" 2>/dev/null | tail -n 1 | cut -d' ' -f2 || true)"

        echo "IR | sfimage=circle.fill sfcolor=#34C759 size=12"
        echo "---"
        echo "irdirect: Connected ($HOST:$PORT) | color=#34C759"
        if [[ -n "$IFACE" ]]; then
            echo "Interface: $IFACE  ·  RAM: $MEM_MB  ·  PID: $PID | size=11"
        else
            echo "RAM: $MEM_MB  ·  PID: $PID | size=11"
        fi
        echo "Uptime: $UPTIME | size=11"
        echo "---"
        echo "Turn Off | shell=$SELF param1=stop terminal=false refresh=true"
        echo "Restart | shell=$SELF param1=restart terminal=false refresh=true"
        echo "---"
        echo "Run Doctor (--doctor) | shell=$SELF param1=doctor terminal=true"
        echo "Copy Proxy ($HOST:$PORT) | shell=$SELF param1=copy_hostport terminal=false"
        echo "Copy HTTP URL | shell=$SELF param1=copy_http terminal=false"
        echo "Copy SOCKS5h URL | shell=$SELF param1=copy_socks terminal=false"
        if [[ -f "$LOG_FILE" ]]; then
            echo "View Log | shell=/usr/bin/open param1=-t param2=$LOG_FILE terminal=false"
        fi
        echo "---"
        echo "Open NeatDM | shell=/usr/bin/open param1=-a param2=NeatDownloadManager terminal=false"
        echo "Refresh | refresh=true"
    else
        OTHER_CMD="$(/bin/ps -p "$PID" -o comm= 2>/dev/null || echo unknown)"
        echo "IR! | sfimage=exclamationmark.triangle.fill sfcolor=#FF9500 size=12"
        echo "---"
        echo "Port $PORT in use by: $OTHER_CMD (PID $PID) | color=#FF9500"
        echo "---"
        echo "Run Doctor (--doctor) | shell=$SELF param1=doctor terminal=true"
        echo "Refresh | refresh=true"
    fi
else
    echo "IR | sfimage=circle sfcolor=#8E8E93 size=12"
    echo "---"
    echo "irdirect: Disconnected | color=#8E8E93"
    echo "Target: $HOST:$PORT | size=11"
    echo "---"
    echo "Turn On | shell=$SELF param1=start terminal=false refresh=true"
    echo "---"
    echo "Run Doctor (--doctor) | shell=$SELF param1=doctor terminal=true"
    if [[ -f "$LOG_FILE" ]]; then
        echo "View Log | shell=/usr/bin/open param1=-t param2=$LOG_FILE terminal=false"
    fi
    echo "---"
    echo "Open NeatDM | shell=/usr/bin/open param1=-a param2=NeatDownloadManager terminal=false"
    echo "Refresh | refresh=true"
fi
