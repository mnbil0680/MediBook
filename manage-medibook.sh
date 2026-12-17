#!/usr/bin/env bash
# =============================================================================
# MediBook — full-stack management menu
#
# One manager for the whole project:
#   • Frontend  — build the Maven WAR, deploy it, control Tomcat 10
#   • Services  — manage service venvs, requirements, and Flask processes
#   • Database  — control MySQL, load/reset the schema, open a shell
#   • DBeaver   — launch / close the GUI database client
#   • Testing   — run the Postman collection, seed fake data, write TESTING.md
#   • System    — start/stop everything, status, dependency checks, config
#
# Run interactively:   ./manage-medibook.sh
# Quick commands:      ./manage-medibook.sh status
#                      ./manage-medibook.sh start-all
#                      ./manage-medibook.sh stop-all
#                      ./manage-medibook.sh seed
#                      ./manage-medibook.sh postman
#                      ./manage-medibook.sh help
#
# Configuration is read from environment variables, optionally overridden by
# a local .medibook.env file next to this script (see the System menu).
#
# Note: venv activation performed here is scoped to this manager process and
# the services/shell it launches. To activate venvs in your own shell, use:
#   source services/manage-venvs.sh
# =============================================================================

set -u

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

# -----------------------------------------------------------------------------
# Optional local configuration file
# -----------------------------------------------------------------------------
ENV_FILE="${MEDIBOOK_ENV_FILE:-$SCRIPT_DIR/.medibook.env}"
if [[ -f "$ENV_FILE" ]]; then
    set -a
    # shellcheck disable=SC1090
    . "$ENV_FILE"
    set +a
fi

# -----------------------------------------------------------------------------
# Configuration (environment variables win over built-in defaults)
# -----------------------------------------------------------------------------
WEBAPP_DIR="${WEBAPP_DIR:-$SCRIPT_DIR/web-app}"
WAR_FILE="$WEBAPP_DIR/target/medibook.war"

SERVICES_DIR="${SERVICES_DIR:-$SCRIPT_DIR/services}"
DATABASE_DIR="${DATABASE_DIR:-$SCRIPT_DIR/database}"
RUN_DIR="${RUN_DIR:-$SCRIPT_DIR/.run}"
LOG_DIR="$RUN_DIR/logs"
PID_DIR="$RUN_DIR/pids"

TESTING_GUIDE="${TESTING_GUIDE:-$SCRIPT_DIR/TESTING.md}"
TESTING_SEED_SCRIPT="$SCRIPT_DIR/scripts/seed-testing-data.py"
TESTING_POSTMAN_COLLECTION="$SCRIPT_DIR/postman/medibook-24.postman_collection.json"
TESTING_SMOKE_SCRIPT="$SCRIPT_DIR/scripts/smoke-test.sh"
TESTING_BILLING_CHECK="$SCRIPT_DIR/scripts/verify-billing-formula.py"

TOMCAT_SERVICE="${TOMCAT_SERVICE:-tomcat10}"
TOMCAT_WEBAPPS="${TOMCAT_WEBAPPS:-/var/lib/tomcat10/webapps}"
APP_URL="${APP_URL:-http://localhost:8080/medibook/}"

DB_SERVICE="${DB_SERVICE:-mysql}"
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-3306}"
DB_NAME="${DB_NAME:-clinic_system}"
DB_USER="${DB_USER:-clinic_user}"
DB_PASSWORD="${DB_PASSWORD:-clinic_pass}"
DB_ADMIN_USER="${DB_ADMIN_USER:-root}"
DB_ADMIN_PASSWORD="${DB_ADMIN_PASSWORD:-}"
# auto = try direct mysql first, fall back to sudo mysql
DB_ADMIN_USE_SUDO="${DB_ADMIN_USE_SUDO:-auto}"
DB_ADMIN_MODE=""

DBEAVER_BIN="${DBEAVER_BIN:-dbeaver}"
DBEAVER_OPEN_SQL="${DBEAVER_OPEN_SQL:-0}"

HEALTH_TIMEOUT="${HEALTH_TIMEOUT:-20}"
STOP_TIMEOUT="${STOP_TIMEOUT:-10}"

mkdir -p "$RUN_DIR" "$LOG_DIR" "$PID_DIR" 2>/dev/null || true

# -----------------------------------------------------------------------------
# Output helpers
# -----------------------------------------------------------------------------
if [[ -t 1 ]]; then
    C_RESET=$'\033[0m'
    C_BOLD=$'\033[1m'
    C_BLUE=$'\033[1;34m'
    C_GREEN=$'\033[1;32m'
    C_YELLOW=$'\033[1;33m'
    C_RED=$'\033[1;31m'
    C_DIM=$'\033[2m'
else
    C_RESET="" C_BOLD="" C_BLUE="" C_GREEN="" C_YELLOW="" C_RED="" C_DIM=""
fi

info()  { printf '%s==>%s %s\n' "$C_BLUE" "$C_RESET" "$*"; }
ok()    { printf '%s[OK]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn()  { printf '%s[WARN]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
error() { printf '%s[ERROR]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }

pause_menu() {
    printf '\n'
    read -r -p "Press Enter to continue..." _ || true
}

confirm() {
    local prompt="$1" answer
    read -r -p "$prompt [y/N]: " answer || true
    case "${answer:-}" in
        y|Y|yes|YES) return 0 ;;
        *) return 1 ;;
    esac
}

# -----------------------------------------------------------------------------
# Service discovery
# -----------------------------------------------------------------------------
SERVICE_NAMES=()
if [[ -d "$SERVICES_DIR" ]]; then
    for _svc_dir in "$SERVICES_DIR"/*/; do
        [[ -f "$_svc_dir/app.py" ]] || continue
        SERVICE_NAMES+=("$(basename "$_svc_dir")")
    done
    unset _svc_dir
fi

service_exists() {
    local name="$1" s
    for s in ${SERVICE_NAMES[@]+"${SERVICE_NAMES[@]}"}; do
        [[ "$s" == "$name" ]] && return 0
    done
    return 1
}

service_dir() {
    printf '%s\n' "$SERVICES_DIR/$1"
}

service_venv_python() {
    printf '%s\n' "$SERVICES_DIR/$1/.venv/bin/python"
}

service_log() {
    printf '%s\n' "$LOG_DIR/$1.log"
}

service_pid_file() {
    printf '%s\n' "$PID_DIR/$1.pid"
}

service_port() {
    local name="$1"
    local dir
    dir="$(service_dir "$name")"
    local port=""

    if [[ -f "$dir/app.py" ]]; then
        port="$(grep -oE 'port=[0-9]+' "$dir/app.py" 2>/dev/null | tail -n 1 | cut -d= -f2)"
    fi

    if [[ -z "$port" ]]; then
        case "$name" in
            appointment-service)       port=5001 ;;
            doctor-schedule-service)   port=5002 ;;
            billing-service)           port=5003 ;;
            patient-service)           port=5004 ;;
            notification-service)      port=5005 ;;
        esac
    fi

    printf '%s\n' "${port:-}"
}

service_name_by_index() {
    local target="$1" i=0 s
    for s in ${SERVICE_NAMES[@]+"${SERVICE_NAMES[@]}"}; do
        i=$((i + 1))
        if (( i == target )); then
            printf '%s\n' "$s"
            return 0
        fi
    done
    return 1
}

service_venv_exists() {
    [[ -x "$(service_venv_python "$1")" ]]
}

service_pid() {
    local name="$1"
    local pidfile pid args cwd expected

    pidfile="$(service_pid_file "$name")"
    [[ -f "$pidfile" ]] || return 1

    pid="$(cat "$pidfile" 2>/dev/null || true)"
    [[ "$pid" =~ ^[0-9]+$ ]] || return 1
    kill -0 "$pid" 2>/dev/null || return 1

    # Guard against a stale PID being reused by an unrelated process.
    args="$(ps -p "$pid" -o args= 2>/dev/null || true)"
    [[ "$args" == *"app.py"* ]] || return 1

    if [[ -e "/proc/$pid/cwd" ]]; then
        cwd="$(readlink -f "/proc/$pid/cwd" 2>/dev/null || true)"
        expected="$(readlink -f "$(service_dir "$name")" 2>/dev/null || true)"
        [[ -z "$expected" || "$cwd" == "$expected" ]] || return 1
    fi

    printf '%s\n' "$pid"
    return 0
}

service_running() {
    service_pid "$1" >/dev/null 2>&1
}

port_in_use() {
    local port="$1"
    if [[ -z "$port" ]]; then
        return 1
    fi
    if command -v ss >/dev/null 2>&1; then
        [[ -n "$(ss -ltnH "sport = :$port" 2>/dev/null || true)" ]]
    else
        (exec 3<>"/dev/tcp/127.0.0.1/$port") >/dev/null 2>&1
    fi
}

http_ok() {
    local url="$1"
    if command -v curl >/dev/null 2>&1; then
        curl -fsS --max-time 2 "$url" >/dev/null 2>&1
    else
        local port="${url#*://}"; port="${port%%/*}"
        port="${port##*:}"
        port_in_use "$port" && return 0
    fi
}

service_health_ok() {
    local name="$1" port
    port="$(service_port "$name")"
    [[ -n "$port" ]] || return 1
    http_ok "http://127.0.0.1:$port/health"
}

# -----------------------------------------------------------------------------
# Virtual-environment activation (scoped to this manager process)
# -----------------------------------------------------------------------------
ORIG_PATH="$PATH"
ACTIVE_VENVS=()

venv_active() {
    local name="$1" s
    for s in ${ACTIVE_VENVS[@]+"${ACTIVE_VENVS[@]}"}; do
        [[ "$s" == "$name" ]] && return 0
    done
    return 1
}

apply_venvs() {
    local s
    local new_path="$ORIG_PATH"
    local primary=""

    for s in ${ACTIVE_VENVS[@]+"${ACTIVE_VENVS[@]}"}; do
        new_path="$SERVICES_DIR/$s/.venv/bin:$new_path"
        primary="$s"
    done

    export PATH="$new_path"

    if [[ -n "$primary" ]]; then
        export VIRTUAL_ENV="$SERVICES_DIR/$primary/.venv"
        export VIRTUAL_ENV_PROMPT="($primary) "
    else
        unset VIRTUAL_ENV VIRTUAL_ENV_PROMPT 2>/dev/null || true
    fi

    hash -r 2>/dev/null || true
}

activate_venv() {
    local name="$1"
    if ! service_exists "$name"; then
        error "Unknown service: $name"
        return 1
    fi
    if ! service_venv_exists "$name"; then
        error "No venv found for $name ($SERVICES_DIR/$name/.venv)"
        error "Create it with 'Create missing venvs' or: python3 -m venv $SERVICES_DIR/$name/.venv"
        return 1
    fi
    if venv_active "$name"; then
        info "$name venv is already active."
        return 0
    fi
    ACTIVE_VENVS+=("$name")
    apply_venvs
    ok "Activated $name venv"
    printf '     python -> %s\n' "$(command -v python 2>/dev/null || echo '<not found>')"
}

deactivate_venv() {
    local name="$1"
    local next=()
    local s

    if ! service_exists "$name"; then
        error "Unknown service: $name"
        return 1
    fi
    if ! venv_active "$name"; then
        info "$name venv is not active."
        return 0
    fi

    for s in ${ACTIVE_VENVS[@]+"${ACTIVE_VENVS[@]}"}; do
        [[ "$s" == "$name" ]] || next+=("$s")
    done
    ACTIVE_VENVS=()
    for s in ${next[@]+"${next[@]}"}; do
        ACTIVE_VENVS+=("$s")
    done
    apply_venvs
    ok "Deactivated $name venv"
}

toggle_venv() {
    if venv_active "$1"; then
        deactivate_venv "$1"
    else
        activate_venv "$1"
    fi
}

activate_all_venvs() {
    local s
    local activated=0

    if [[ "${#SERVICE_NAMES[@]}" -eq 0 ]]; then
        warn "No services found under $SERVICES_DIR"
        return 1
    fi

    for s in "${SERVICE_NAMES[@]}"; do
        if ! service_venv_exists "$s"; then
            warn "Skipping $s: no .venv (run 'Create missing venvs')"
            continue
        fi
        if ! venv_active "$s"; then
            ACTIVE_VENVS+=("$s")
            activated=$((activated + 1))
        fi
    done

    apply_venvs
    ok "Activated all available service environments ($activated newly activated, ${#ACTIVE_VENVS[@]} active)."
    printf '     python -> %s\n' "$(command -v python 2>/dev/null || echo '<not found>')"
    printf '     VIRTUAL_ENV -> %s\n' "${VIRTUAL_ENV-<none>}"
}

deactivate_all_venvs() {
    ACTIVE_VENVS=()
    apply_venvs
    ok "Deactivated all service environments."
}

show_venv_status() {
    local i=0 s state
    printf '\n%sService environments%s\n' "$C_BOLD" "$C_RESET"
    printf '  Root: %s\n' "$SERVICES_DIR"

    if [[ "${#SERVICE_NAMES[@]}" -eq 0 ]]; then
        printf '  (no services found)\n'
        return
    fi

    for s in "${SERVICE_NAMES[@]}"; do
        i=$((i + 1))
        if service_venv_exists "$s"; then
            if venv_active "$s"; then state="venv active"; else state="venv ready"; fi
        else
            state="missing venv"
        fi
        printf '  %d) %-26s [%s]\n' "$i" "$s" "$state"
    done

    printf '\n'
    if [[ "${#ACTIVE_VENVS[@]}" -gt 0 ]]; then
        printf '  Active in this manager (%d): %s\n' "${#ACTIVE_VENVS[@]}" "${ACTIVE_VENVS[*]}"
    else
        printf '  Active in this manager: none\n'
    fi
    printf '  VIRTUAL_ENV: %s\n' "${VIRTUAL_ENV-<none>}"
    printf '  python:      %s\n' "$(command -v python 2>/dev/null || echo '<not found>')"
    printf '  %sTip: to activate venvs in your own shell, run: source services/manage-venvs.sh%s\n' "$C_DIM" "$C_RESET"
}

open_activated_shell() {
    local shell_bin="${SHELL:-/bin/bash}"

    # Activate every available venv for the subshell.
    local s
    for s in ${SERVICE_NAMES[@]+"${SERVICE_NAMES[@]}"}; do
        if service_venv_exists "$s" && ! venv_active "$s"; then
            ACTIVE_VENVS+=("$s")
        fi
    done
    apply_venvs

    info "Opening $shell_bin with ${#ACTIVE_VENVS[@]} service environment(s) active."
    printf '     python -> %s\n' "$(command -v python 2>/dev/null || echo '<not found>')"
    printf "     Type 'exit' to return to the manager.\n\n"

    (
        cd "$SCRIPT_DIR" || exit 1
        "$shell_bin" -i
    ) || true
}

create_missing_venvs() {
    local s dir created=0
    if ! command -v python3 >/dev/null 2>&1; then
        error "python3 is not installed."
        return 1
    fi

    for s in ${SERVICE_NAMES[@]+"${SERVICE_NAMES[@]}"}; do
        dir="$(service_dir "$s")"
        if service_venv_exists "$s"; then
            info "$s: venv already exists."
        else
            info "Creating venv for $s..."
            if python3 -m venv "$dir/.venv"; then
                ok "$s: created $dir/.venv"
                created=$((created + 1))
            else
                error "$s: failed to create venv."
            fi
        fi
    done
    printf '     Created %d venv(s).\n' "$created"
}

install_service_requirements() {
    local name="$1" dir python
    dir="$(service_dir "$name")"
    python="$(service_venv_python "$name")"

    if [[ ! -f "$dir/requirements.txt" ]]; then
        return 0
    fi

    info "Installing requirements for $name..."
    if (cd "$dir" && "$python" -m pip install --disable-pip-version-check -r requirements.txt); then
        ok "$name: requirements installed."
        return 0
    fi
    error "$name: pip install failed."
    return 1
}

# Print missing requirement distributions (comma separated) and return 1 if any.
missing_service_requirements() {
    local name="$1" python req
    python="$(service_venv_python "$name")"
    req="$(service_dir "$name")/requirements.txt"

    [[ -f "$req" ]] || return 0

    "$python" - "$req" <<'PY'
import re
import sys
from importlib import metadata

req_path = sys.argv[1]
missing = []
with open(req_path, encoding="utf-8") as handle:
    for raw in handle:
        line = raw.split("#", 1)[0].strip()
        if not line or line.startswith("-"):
            continue
        name = re.split(r"[\s<>=!~;\[]", line, maxsplit=1)[0]
        if not name:
            continue
        try:
            metadata.version(name)
        except metadata.PackageNotFoundError:
            missing.append(name)
if missing:
    print(", ".join(missing))
    sys.exit(1)
PY
}

ensure_service_requirements() {
    local name="$1" missing

    if missing="$(missing_service_requirements "$name")"; then
        return 0
    fi

    warn "$name: missing Python packages: $missing"
    install_service_requirements "$name" || return 1

    if missing="$(missing_service_requirements "$name")"; then
        return 0
    fi
    error "$name: still missing Python packages: $missing"
    return 1
}

install_requirements() {
    local s dir python rc=0

    for s in ${SERVICE_NAMES[@]+"${SERVICE_NAMES[@]}"}; do
        dir="$(service_dir "$s")"
        python="$(service_venv_python "$s")"
        if [[ ! -x "$python" ]]; then
            warn "$s: no venv, skipping (create it first)."
            rc=1
            continue
        fi
        if [[ ! -f "$dir/requirements.txt" ]]; then
            info "$s: no requirements.txt, skipping."
            continue
        fi
        install_service_requirements "$s" || rc=1
    done

    return "$rc"
}

# -----------------------------------------------------------------------------
# Flask service processes
# -----------------------------------------------------------------------------
start_service() {
    local name="$1"
    local dir python port log pidfile pid cwd pid_out i

    if ! service_exists "$name"; then
        error "Unknown service: $name"
        return 1
    fi

    dir="$(service_dir "$name")"
    python="$(service_venv_python "$name")"
    port="$(service_port "$name")"
    log="$(service_log "$name")"
    pidfile="$(service_pid_file "$name")"

    if pid="$(service_pid "$name")"; then
        info "$name is already running (pid $pid)."
        return 0
    fi

    if [[ ! -x "$python" ]]; then
        error "$name: venv python not found at $python"
        error "Run 'Create missing venvs' and 'Install requirements' first."
        return 1
    fi

    # Make sure the venv has the packages listed in requirements.txt.
    ensure_service_requirements "$name" || return 1

    if port_in_use "$port"; then
        error "$name: port $port is already in use by another process."
        error "Stop it first (maybe a service started outside this manager)."
        return 1
    fi

    info "Starting $name on port $port..."
    printf '     Log: %s\n' "$log"

    # Start each run with a clean log so old tracebacks are not repeated.
    : >"$log"

    # Start detached; the command substitution waits only for the subshell,
    # not for the backgrounded service process.
    pid="$(
        cd "$dir" || exit 1
        nohup "$python" app.py >>"$log" 2>&1 < /dev/null &
        echo $!
    )"

    if [[ ! "$pid" =~ ^[0-9]+$ ]]; then
        error "$name: failed to launch process."
        return 1
    fi

    printf '%s\n' "$pid" >"$pidfile"

    # Wait briefly for the health endpoint.
    for ((i = 0; i < HEALTH_TIMEOUT; i++)); do
        if ! kill -0 "$pid" 2>/dev/null; then
            error "$name exited during startup. Last log lines:"
            tail -n 20 "$log" 2>/dev/null || true
            rm -f "$pidfile"
            return 1
        fi
        if service_health_ok "$name"; then
            ok "$name started (pid $pid, http://127.0.0.1:$port)"
            return 0
        fi
        sleep 1
    done

    warn "$name is running (pid $pid) but /health did not respond within ${HEALTH_TIMEOUT}s."
    printf '     Check the log: %s\n' "$log"
    return 0
}

stop_service() {
    local name="$1"
    local port pidfile pid i

    if ! service_exists "$name"; then
        error "Unknown service: $name"
        return 1
    fi

    port="$(service_port "$name")"
    pidfile="$(service_pid_file "$name")"

    if ! pid="$(service_pid "$name")"; then
        rm -f "$pidfile"
        if port_in_use "$port"; then
            warn "$name: no tracked process, but port $port is in use by another process."
            return 1
        fi
        info "$name is not running."
        return 0
    fi

    info "Stopping $name (pid $pid)..."
    kill -TERM "$pid" 2>/dev/null || true

    for ((i = 0; i < STOP_TIMEOUT; i++)); do
        kill -0 "$pid" 2>/dev/null || break
        sleep 1
    done

    if kill -0 "$pid" 2>/dev/null; then
        warn "$name did not stop within ${STOP_TIMEOUT}s, sending SIGKILL..."
        kill -KILL "$pid" 2>/dev/null || true
    fi

    rm -f "$pidfile"
    ok "$name stopped."
}

restart_service() {
    local name="$1"
    stop_service "$name" || return 1
    sleep 1
    start_service "$name"
}

start_all_services() {
    local s failed=0

    if [[ "${#SERVICE_NAMES[@]}" -eq 0 ]]; then
        warn "No services found under $SERVICES_DIR"
        return 1
    fi

    for s in "${SERVICE_NAMES[@]}"; do
        start_service "$s" || failed=$((failed + 1))
    done

    printf '\n'
    if (( failed == 0 )); then
        ok "All services are running."
        return 0
    fi
    warn "$failed service(s) failed to start. Check the logs under $LOG_DIR"
    return 1
}

stop_all_services() {
    local s

    if [[ "${#SERVICE_NAMES[@]}" -eq 0 ]]; then
        info "No services configured."
        return 0
    fi

    for s in "${SERVICE_NAMES[@]}"; do
        stop_service "$s" || true
    done
    ok "All Flask services stopped."
}

restart_all_services() {
    stop_all_services
    sleep 1
    start_all_services
}

show_service_status() {
    local s port pid venv_state health
    printf '\n%sFlask services%s\n' "$C_BOLD" "$C_RESET"
    printf '  %-26s %-6s %-8s %-12s %-10s %s\n' "SERVICE" "PORT" "VENV" "PROCESS" "HEALTH" "PID"
    printf '  %s\n' "------------------------------------------------------------------------------"

    if [[ "${#SERVICE_NAMES[@]}" -eq 0 ]]; then
        printf '  (no services found in %s)\n' "$SERVICES_DIR"
        return 1
    fi

    for s in "${SERVICE_NAMES[@]}"; do
        port="$(service_port "$s")"
        if service_venv_exists "$s"; then
            if venv_active "$s"; then venv_state="active"; else venv_state="ready"; fi
        else
            venv_state="missing"
        fi

        if pid="$(service_pid "$s")"; then
            if service_health_ok "$s"; then health="UP"; else health="starting?"; fi
        else
            pid="-"
            if port_in_use "$port"; then health="port-busy"; else health="DOWN"; fi
        fi

        printf '  %-26s %-6s %-8s %-12s %-10s %s\n' \
            "$s" "${port:-?}" "$venv_state" \
            "$( [[ "$pid" != "-" ]] && echo running || echo stopped )" \
            "$health" "$pid"
    done
}

show_service_log() {
    local name="$1" log
    log="$(service_log "$name")"
    if [[ ! -f "$log" ]]; then
        info "No log file yet: $log"
        return 0
    fi
    printf '\n%sLog: %s%s\n\n' "$C_BOLD" "$log" "$C_RESET"
    tail -n 60 "$log"
}

follow_service_log() {
    local name="$1" log
    log="$(service_log "$name")"
    if [[ ! -f "$log" ]]; then
        info "No log file yet: $log"
        return 0
    fi
    info "Following $log (press Ctrl+C to return)..."
    tail -n 30 -f "$log" || true
}

run_service_foreground() {
    local name="$1" dir python port
    dir="$(service_dir "$name")"
    python="$(service_venv_python "$name")"
    port="$(service_port "$name")"

    if service_running "$name"; then
        warn "$name is already running as a background service. Stop it first."
        return 1
    fi
    if port_in_use "$port"; then
        error "$name: port $port is already in use."
        return 1
    fi
    if [[ ! -x "$python" ]]; then
        error "$name: venv python not found."
        return 1
    fi
    ensure_service_requirements "$name" || return 1

    info "Running $name in the foreground (Ctrl+C stops it)..."
    printf '\n'
    (cd "$dir" && exec "$python" app.py) || true
    printf '\n'
    info "Returned to the manager."
}

manage_service_menu() {
    local choice name port

    show_venv_status
    printf '\n'
    read -r -p "Service name or number to manage (blank to cancel): " choice || return 0

    if [[ -z "${choice:-}" ]]; then
        return 0
    fi

    if [[ "$choice" =~ ^[0-9]+$ ]]; then
        if ! name="$(service_name_by_index "$choice")"; then
            warn "No service number $choice."
            return 1
        fi
    else
        name="$choice"
    fi

    if ! service_exists "$name"; then
        warn "Unknown service: $name"
        return 1
    fi

    while true; do
        port="$(service_port "$name")"
        printf '\n%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf ' Managing: %s\n' "$name"
        printf ' Port    : %s\n' "${port:-unknown}"
        printf '%s================================================%s\n' "$C_BLUE" "$C_RESET"
        if service_running "$name"; then
            printf ' State   : running (pid %s, health %s)\n' \
                "$(service_pid "$name")" "$(service_health_ok "$name" && echo UP || echo 'not responding')"
        else
            printf ' State   : stopped\n'
        fi
        printf ' Venv    : %s (%s)\n' \
            "$(service_venv_exists "$name" && echo present || echo missing)" \
            "$(venv_active "$name" && echo active || echo inactive)"
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
        printf '  1) Start\n'
        printf '  2) Stop\n'
        printf '  3) Restart\n'
        printf '  4) Show status / health\n'
        printf '  5) Show recent log\n'
        printf '  6) Follow log (Ctrl+C to stop)\n'
        printf '  7) Run in foreground (Ctrl+C to stop)\n'
        printf '  8) Install requirements\n'
        printf '  9) Toggle venv activation\n'
        printf '  0) Back\n'
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"

        read -r -p "Select an option [0-9]: " choice || break
        printf '\n'

        case "${choice:-}" in
            1) start_service "$name" ;;
            2) stop_service "$name" ;;
            3) restart_service "$name" ;;
            4)
                printf 'Service : %s\n' "$name"
                printf 'Dir     : %s\n' "$(service_dir "$name")"
                printf 'Port    : %s\n' "${port:-unknown}"
                printf 'Venv    : %s\n' "$(service_venv_python "$name")"
                printf 'Log     : %s\n' "$(service_log "$name")"
                if service_health_ok "$name"; then
                    ok "Health endpoint: http://127.0.0.1:$port/health"
                else
                    warn "Health endpoint not responding: http://127.0.0.1:$port/health"
                fi
                ;;
            5) show_service_log "$name" ;;
            6) follow_service_log "$name" ;;
            7) run_service_foreground "$name" ;;
            8)
                if [[ -x "$(service_venv_python "$name")" ]]; then
                    info "Installing requirements for $name..."
                    if (cd "$(service_dir "$name")" && "$(service_venv_python "$name")" -m pip install --disable-pip-version-check -r requirements.txt); then
                        ok "$name: requirements installed."
                    else
                        error "$name: pip install failed."
                    fi
                else
                    error "$name: venv python not found."
                fi
                ;;
            9) toggle_venv "$name" ;;
            0|q|Q|back)
                break
                ;;
            *)
                warn "Invalid option '${choice:-}'."
                ;;
        esac

        pause_menu
    done
}

services_menu() {
    while true; do
        printf '\n%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '%s            MediBook Services Manager          %s\n' "$C_BOLD" "$C_RESET"
        printf '%s================================================%s\n' "$C_BLUE" "$C_RESET"
        show_venv_status
        printf '\n%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
        printf '  1) List service environments\n'
        printf '  2) Activate all service venvs\n'
        printf '  3) Deactivate all service venvs\n'
        printf '  4) Toggle one service venv\n'
        printf '  5) Open shell with venvs activated\n'
        printf '  6) Create missing venvs\n'
        printf '  7) Install Python requirements (all)\n'
        printf '  8) Start all Flask services\n'
        printf '  9) Stop all Flask services\n'
        printf ' 10) Restart all Flask services\n'
        printf ' 11) Manage one service\n'
        printf ' 12) Show services status\n'
        printf '  0) Back\n'
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"

        local choice
        read -r -p "Select an option [0-12]: " choice || return 0
        printf '\n'

        case "${choice:-}" in
            1) show_venv_status ;;
            2) activate_all_venvs ;;
            3) deactivate_all_venvs ;;
            4)
                show_venv_status
                local target
                read -r -p "Service name or number to toggle venv: " target || true
                if [[ "${target:-}" =~ ^[0-9]+$ ]]; then
                    target="$(service_name_by_index "$target" || true)"
                fi
                if [[ -n "${target:-}" ]]; then
                    toggle_venv "$target"
                else
                    warn "No valid service selected."
                fi
                ;;
            5) open_activated_shell ;;
            6) create_missing_venvs ;;
            7) install_requirements ;;
            8) start_all_services ;;
            9) stop_all_services ;;
            10) restart_all_services ;;
            11) manage_service_menu ;;
            12) show_service_status ;;
            0|q|Q|back) return 0 ;;
            *) warn "Invalid option '${choice:-}'." ;;
        esac

        pause_menu
    done
}

# -----------------------------------------------------------------------------
# Tomcat helpers
# -----------------------------------------------------------------------------
has_unit() {
    command -v systemctl >/dev/null 2>&1 && systemctl cat "$1" >/dev/null 2>&1
}

has_tomcat_unit() {
    has_unit "$TOMCAT_SERVICE"
}

tomcat_state() {
    if has_tomcat_unit; then
        local state
        state="$(systemctl is-active "$TOMCAT_SERVICE" 2>/dev/null || true)"
        printf '%s\n' "${state:-inactive}"
    elif pgrep -f 'org.apache.catalina.startup.Bootstrap' >/dev/null 2>&1; then
        echo "running"
    else
        echo "inactive"
    fi
}

tomcat_start() {
    local state
    state="$(tomcat_state)"
    if [[ "$state" == "active" || "$state" == "running" ]]; then
        info "Tomcat ($TOMCAT_SERVICE) is already running."
        return 0
    fi

    info "Starting Tomcat ($TOMCAT_SERVICE)..."

    if has_tomcat_unit; then
        if sudo systemctl start "$TOMCAT_SERVICE"; then
            ok "Tomcat started."
        else
            error "Could not start $TOMCAT_SERVICE. Check: sudo systemctl status $TOMCAT_SERVICE"
            return 1
        fi
    elif [[ -x /opt/tomcat10/bin/startup.sh ]]; then
        if sudo /opt/tomcat10/bin/startup.sh; then
            ok "Tomcat started via /opt/tomcat10/bin/startup.sh."
        else
            error "Could not start Tomcat."
            return 1
        fi
    else
        error "No Tomcat service or startup script found. Set TOMCAT_SERVICE or install Tomcat 10."
        return 1
    fi

    printf '     State: %s\n' "$(tomcat_state)"
}

tomcat_stop() {
    local state
    state="$(tomcat_state)"
    if [[ "$state" != "active" && "$state" != "running" ]]; then
        info "Tomcat ($TOMCAT_SERVICE) is already stopped."
        return 0
    fi

    info "Stopping Tomcat ($TOMCAT_SERVICE)..."

    if has_tomcat_unit; then
        if sudo systemctl stop "$TOMCAT_SERVICE"; then
            ok "Tomcat stopped."
        else
            error "Could not stop $TOMCAT_SERVICE. Check: sudo systemctl status $TOMCAT_SERVICE"
            return 1
        fi
    elif [[ -x /opt/tomcat10/bin/shutdown.sh ]]; then
        if sudo /opt/tomcat10/bin/shutdown.sh; then
            ok "Tomcat stopped via /opt/tomcat10/bin/shutdown.sh."
        else
            error "Could not stop Tomcat."
            return 1
        fi
    else
        error "No Tomcat service or shutdown script found. Set TOMCAT_SERVICE or install Tomcat 10."
        return 1
    fi
}

tomcat_restart() {
    local state
    state="$(tomcat_state)"
    if [[ "$state" != "active" && "$state" != "running" ]]; then
        tomcat_start
        return $?
    fi

    info "Restarting Tomcat ($TOMCAT_SERVICE)..."

    if has_tomcat_unit; then
        if sudo systemctl restart "$TOMCAT_SERVICE"; then
            ok "Tomcat restarted."
        else
            error "Could not restart $TOMCAT_SERVICE. Check: sudo systemctl status $TOMCAT_SERVICE"
            return 1
        fi
    else
        tomcat_stop || return 1
        sleep 1
        tomcat_start || return 1
    fi

    printf '     State: %s\n' "$(tomcat_state)"
}

tomcat_status() {
    printf '\n%sTomcat%s\n' "$C_BOLD" "$C_RESET"
    printf '  Unit     : %s\n' "$TOMCAT_SERVICE"
    printf '  State    : %s\n' "$(tomcat_state)"
    printf '  Webapps  : %s\n' "$TOMCAT_WEBAPPS"

    if [[ -f "$TOMCAT_WEBAPPS/medibook.war" ]]; then
        printf '  WAR file : %s\n' "$(ls -lh "$TOMCAT_WEBAPPS/medibook.war" | awk '{print $5", "$6" "$7" "$8}')"
    else
        printf '  WAR file : not deployed\n'
    fi

    printf '  Build    : '
    if [[ -f "$WAR_FILE" ]]; then
        printf '%s (%s)\n' "$WAR_FILE" "$(du -h "$WAR_FILE" | cut -f1)"
    else
        printf 'not built\n'
    fi

    printf '\n%sApplication%s\n' "$C_BOLD" "$C_RESET"
    if http_ok "$APP_URL"; then
        ok "Responding at $APP_URL"
    else
        warn "No response at $APP_URL (Tomcat may be stopped or still deploying)."
    fi
}

# -----------------------------------------------------------------------------
# Build / deploy
# -----------------------------------------------------------------------------
build_frontend() {
    if [[ ! -f "$WEBAPP_DIR/pom.xml" ]]; then
        error "Cannot find $WEBAPP_DIR/pom.xml"
        error "Set WEBAPP_DIR (or edit $ENV_FILE) and try again."
        return 1
    fi

    info "Building MediBook frontend..."
    printf '     Directory: %s\n' "$WEBAPP_DIR"
    printf '     Command  : mvn -DskipTests clean package\n\n'

    if ! (cd "$WEBAPP_DIR" && mvn -DskipTests clean package); then
        error "Maven build failed."
        return 1
    fi

    if [[ ! -f "$WAR_FILE" ]]; then
        error "Build finished but $WAR_FILE was not created."
        return 1
    fi

    ok "WAR built: $WAR_FILE ($(du -h "$WAR_FILE" | cut -f1))"
}

deploy_frontend() {
    build_frontend || return 1

    if [[ ! -d "$TOMCAT_WEBAPPS" ]]; then
        error "Tomcat webapps directory not found: $TOMCAT_WEBAPPS"
        error "Set TOMCAT_WEBAPPS to your Tomcat webapps path."
        return 1
    fi

    info "Deploying to Tomcat..."
    printf '     sudo cp %s %s/\n\n' "$WAR_FILE" "$TOMCAT_WEBAPPS"

    if ! sudo cp -f "$WAR_FILE" "$TOMCAT_WEBAPPS/"; then
        error "Could not copy the WAR to $TOMCAT_WEBAPPS."
        return 1
    fi

    ok "WAR copied to $TOMCAT_WEBAPPS/medibook.war"

    if confirm "Restart Tomcat now to apply the update?"; then
        tomcat_restart
    else
        warn "Restart skipped. Choose 'Restart Tomcat' when you are ready."
    fi
}

frontend_menu() {
    while true; do
        printf '\n%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '%s            MediBook Frontend Manager          %s\n' "$C_BOLD" "$C_RESET"
        printf '%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '  Web app : %s\n' "$WEBAPP_DIR"
        printf '  WAR     : %s\n' "$( [[ -f "$WAR_FILE" ]] && echo "built ($(du -h "$WAR_FILE" | cut -f1))" || echo "not built" )"
        printf '  Tomcat  : %s (%s)\n' "$(tomcat_state)" "$TOMCAT_SERVICE"
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
        printf '  1) Build frontend only\n'
        printf '  2) Build and deploy WAR to Tomcat\n'
        printf '  3) Start Tomcat\n'
        printf '  4) Stop Tomcat\n'
        printf '  5) Restart Tomcat\n'
        printf '  6) Show Tomcat / app status\n'
        printf '  0) Back\n'
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"

        local choice
        read -r -p "Select an option [0-6]: " choice || return 0
        printf '\n'

        case "${choice:-}" in
            1) build_frontend ;;
            2) deploy_frontend ;;
            3) tomcat_start ;;
            4) tomcat_stop ;;
            5) tomcat_restart ;;
            6) tomcat_status ;;
            0|q|Q|back) return 0 ;;
            *) warn "Invalid option '${choice:-}'." ;;
        esac

        pause_menu
    done
}

# -----------------------------------------------------------------------------
# MySQL helpers
# -----------------------------------------------------------------------------
db_state() {
    if has_unit "$DB_SERVICE"; then
        local state
        state="$(systemctl is-active "$DB_SERVICE" 2>/dev/null || true)"
        printf '%s\n' "${state:-inactive}"
    elif pgrep -x mysqld >/dev/null 2>&1 || pgrep -x mariadbd >/dev/null 2>&1; then
        echo "running"
    else
        echo "inactive"
    fi
}

db_is_running() {
    local state
    state="$(db_state)"
    [[ "$state" == "active" || "$state" == "running" ]]
}

db_start() {
    if db_is_running; then
        info "MySQL ($DB_SERVICE) is already running."
        return 0
    fi

    info "Starting MySQL ($DB_SERVICE)..."

    if has_unit "$DB_SERVICE"; then
        if sudo systemctl start "$DB_SERVICE"; then
            ok "MySQL started."
        else
            error "Could not start $DB_SERVICE. Check: sudo systemctl status $DB_SERVICE"
            return 1
        fi
    elif command -v service >/dev/null 2>&1; then
        if sudo service "$DB_SERVICE" start; then
            ok "MySQL started."
        else
            error "Could not start MySQL via service $DB_SERVICE."
            return 1
        fi
    else
        error "No systemd unit or service command found for '$DB_SERVICE'."
        error "Set DB_SERVICE (mysql, mariadb, ...) or install MySQL 8."
        return 1
    fi

    local i
    for ((i = 0; i < 15; i++)); do
        if db_is_running && port_in_use "$DB_PORT"; then
            ok "MySQL is ready on port $DB_PORT."
            return 0
        fi
        sleep 1
    done
    warn "MySQL unit started but port $DB_PORT is not open yet."
    return 0
}

db_stop() {
    if ! db_is_running; then
        info "MySQL ($DB_SERVICE) is already stopped."
        return 0
    fi

    info "Stopping MySQL ($DB_SERVICE)..."

    if has_unit "$DB_SERVICE"; then
        if sudo systemctl stop "$DB_SERVICE"; then
            ok "MySQL stopped."
        else
            error "Could not stop $DB_SERVICE. Check: sudo systemctl status $DB_SERVICE"
            return 1
        fi
    elif command -v service >/dev/null 2>&1; then
        if sudo service "$DB_SERVICE" stop; then
            ok "MySQL stopped."
        else
            error "Could not stop MySQL via service $DB_SERVICE."
            return 1
        fi
    else
        error "No systemd unit or service command found for '$DB_SERVICE'."
        return 1
    fi
}

db_restart() {
    info "Restarting MySQL ($DB_SERVICE)..."

    if has_unit "$DB_SERVICE"; then
        if sudo systemctl restart "$DB_SERVICE"; then
            ok "MySQL restarted."
        else
            error "Could not restart $DB_SERVICE. Check: sudo systemctl status $DB_SERVICE"
            return 1
        fi
    else
        db_stop || return 1
        sleep 1
        db_start || return 1
    fi

    local i
    for ((i = 0; i < 15; i++)); do
        if port_in_use "$DB_PORT"; then
            ok "MySQL is ready on port $DB_PORT."
            return 0
        fi
        sleep 1
    done
    warn "MySQL restart completed but port $DB_PORT is not open yet."
    return 0
}

resolve_db_admin_mode() {
    if [[ -n "$DB_ADMIN_MODE" ]]; then
        return 0
    fi

    case "$DB_ADMIN_USE_SUDO" in
        always|1|yes|true)
            DB_ADMIN_MODE="sudo"
            ;;
        never|0|no|false)
            if [[ -n "$DB_ADMIN_PASSWORD" ]]; then
                DB_ADMIN_MODE="password"
            else
                DB_ADMIN_MODE="direct"
            fi
            ;;
        *)
            if [[ -n "$DB_ADMIN_PASSWORD" ]]; then
                DB_ADMIN_MODE="password"
            elif mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_ADMIN_USER" -e 'SELECT 1' >/dev/null 2>&1; then
                DB_ADMIN_MODE="direct"
            else
                DB_ADMIN_MODE="sudo"
            fi
            ;;
    esac
}

mysql_admin() {
    resolve_db_admin_mode
    case "$DB_ADMIN_MODE" in
        password)
            MYSQL_PWD="$DB_ADMIN_PASSWORD" mysql \
                -h "$DB_HOST" -P "$DB_PORT" -u "$DB_ADMIN_USER" "$@"
            ;;
        sudo)
            sudo mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_ADMIN_USER" "$@"
            ;;
        *)
            mysql -h "$DB_HOST" -P "$DB_PORT" -u "$DB_ADMIN_USER" "$@"
            ;;
    esac
}

mysql_app() {
    MYSQL_PWD="$DB_PASSWORD" mysql \
        -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USER" "$@"
}

db_test_connection() {
    if ! command -v mysql >/dev/null 2>&1; then
        error "mysql client is not installed."
        return 1
    fi

    if mysql_app -e 'SELECT 1' "$DB_NAME" >/dev/null 2>&1; then
        local tables
        tables="$(mysql_app -N -B -e 'SHOW TABLES' "$DB_NAME" 2>/dev/null | wc -l | tr -d ' ')"
        ok "Database connection OK: $DB_USER@$DB_HOST:$DB_PORT/$DB_NAME ($tables tables)"
        return 0
    fi

    error "Cannot connect as $DB_USER to $DB_HOST:$DB_PORT/$DB_NAME."
    if db_is_running; then
        warn "MySQL is running, but the database/user may not be initialized."
        warn "Choose 'Initialize database' to load schema + sample data + clinic_user."
    else
        warn "MySQL ($DB_SERVICE) is stopped. Start it first."
    fi
    return 1
}

db_status() {
    printf '\n%sDatabase (MySQL)%s\n' "$C_BOLD" "$C_RESET"
    printf '  Service  : %s\n' "$DB_SERVICE"
    printf '  State    : %s\n' "$(db_state)"
    printf '  Address  : %s:%s\n' "$DB_HOST" "$DB_PORT"
    printf '  Database : %s\n' "$DB_NAME"
    printf '  App user : %s\n' "$DB_USER"
    printf '  Admin    : %s (mode: %s)\n' "$DB_ADMIN_USER" \
        "$(resolve_db_admin_mode; printf '%s' "$DB_ADMIN_MODE")"
    printf '  SQL dir  : %s\n' "$DATABASE_DIR"

    if port_in_use "$DB_PORT"; then
        ok "Port $DB_PORT is listening."
    else
        warn "Port $DB_PORT is not listening."
    fi

    if command -v mysql >/dev/null 2>&1 && db_is_running; then
        if mysql_app -e 'SELECT 1' "$DB_NAME" >/dev/null 2>&1; then
            local tables
            tables="$(mysql_app -N -B -e 'SHOW TABLES' "$DB_NAME" 2>/dev/null | wc -l | tr -d ' ')"
            ok "App credentials work ($DB_USER@$DB_NAME, $tables tables)."
        else
            warn "App credentials do not work yet (database may need initialization)."
        fi
    fi
}

db_init() {
    local sql_file failed=0

    for sql_file in schema.sql sample_data.sql clinic_user.sql; do
        if [[ ! -f "$DATABASE_DIR/$sql_file" ]]; then
            error "Missing SQL file: $DATABASE_DIR/$sql_file"
            return 1
        fi
    done

    if ! db_is_running; then
        error "MySQL is stopped. Start it first."
        return 1
    fi

    # Warn if the schema is already loaded.
    if resolve_db_admin_mode 2>/dev/null; then
        local existing=""
        existing="$(mysql_admin -N -B -e \
            "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema='$DB_NAME'" 2>/dev/null || true)"
        if [[ "$existing" =~ ^[0-9]+$ ]] && (( existing > 0 )); then
            warn "Database '$DB_NAME' already has $existing table(s); schema.sql may fail."
            if ! confirm "Continue anyway? (use 'Reset database' to start clean)"; then
                info "Cancelled."
                return 0
            fi
        fi
    fi

    for sql_file in schema.sql sample_data.sql clinic_user.sql; do
        info "Applying $sql_file..."
        if mysql_admin <"$DATABASE_DIR/$sql_file"; then
            ok "$sql_file applied."
        else
            error "Failed while applying $sql_file."
            failed=1
            break
        fi
    done

    if (( failed == 0 )); then
        ok "Database initialized."
        db_test_connection || true
        return 0
    fi

    error "Database initialization failed. If tables already exist, use 'Reset database'."
    return 1
}

db_reset() {
    if [[ ! "$DB_NAME" =~ ^[A-Za-z0-9_]+$ ]]; then
        error "Refusing to drop database with unsafe name: $DB_NAME"
        return 1
    fi
    if ! db_is_running; then
        error "MySQL is stopped. Start it first."
        return 1
    fi

    warn "This will DROP the entire '$DB_NAME' database and all its data."
    local answer
    read -r -p "Type 'reset' to confirm: " answer || true
    if [[ "${answer:-}" != "reset" ]]; then
        info "Cancelled."
        return 0
    fi

    info "Dropping database $DB_NAME..."
    if ! mysql_admin -e "DROP DATABASE IF EXISTS \`$DB_NAME\`;"; then
        error "Could not drop database $DB_NAME."
        return 1
    fi
    ok "Database dropped."

    db_init
}

db_run_sql_file() {
    local -a files=()
    local file choice i

    for file in "$DATABASE_DIR"/*.sql; do
        [[ -f "$file" ]] && files+=("$file")
    done

    if [[ "${#files[@]}" -eq 0 ]]; then
        error "No .sql files found in $DATABASE_DIR"
        return 1
    fi
    if ! db_is_running; then
        error "MySQL is stopped. Start it first."
        return 1
    fi

    printf '\n%sSQL files in %s%s\n' "$C_BOLD" "$DATABASE_DIR" "$C_RESET"
    i=0
    for file in "${files[@]}"; do
        i=$((i + 1))
        printf '  %d) %s\n' "$i" "$(basename "$file")"
    done
    printf '  0) Back\n'

    read -r -p "Select a file (number or path): " choice || return 0
    if [[ "${choice:-}" =~ ^[0-9]+$ ]]; then
        if (( choice == 0 )); then
            return 0
        fi
        if (( choice < 1 || choice > ${#files[@]} )); then
            warn "No SQL file number $choice."
            return 1
        fi
        file="${files[$((choice - 1))]}"
    else
        file="${choice:-}"
    fi

    if [[ -z "$file" || ! -f "$file" ]]; then
        error "SQL file not found: ${file:-<none>}"
        return 1
    fi

    info "About to run $(basename "$file") against database '$DB_NAME'."
    if ! confirm "Continue?"; then
        info "Cancelled."
        return 0
    fi

    if mysql_admin <"$file"; then
        ok "Applied $(basename "$file")."
        return 0
    fi
    error "Failed while applying $file."
    return 1
}

db_shell() {
    if ! command -v mysql >/dev/null 2>&1; then
        error "mysql client is not installed."
        return 1
    fi
    if ! db_is_running; then
        error "MySQL is stopped. Start it first."
        return 1
    fi

    printf '\n%sMySQL shell%s\n' "$C_BOLD" "$C_RESET"
    printf '  1) Connect as app user (%s@%s)\n' "$DB_USER" "$DB_NAME"
    printf '  2) Connect as admin (%s@%s)\n' "$DB_ADMIN_USER" "$DB_NAME"
    printf '  0) Back\n'

    local choice
    read -r -p "Select an option [0-2]: " choice || return 0
    printf '\n'

    case "${choice:-}" in
        1)
            info "Connecting as $DB_USER (type 'exit' to return)..."
            mysql_app "$DB_NAME" || true
            ;;
        2)
            info "Connecting as $DB_ADMIN_USER (type 'exit' to return)..."
            mysql_admin "$DB_NAME" || true
            ;;
        0|q|Q|back) return 0 ;;
        *) warn "Invalid option '${choice:-}'." ;;
    esac
}

# -----------------------------------------------------------------------------
# DBeaver helpers
# -----------------------------------------------------------------------------
dbeaver_running() {
    pgrep -f '[d]beaver' >/dev/null 2>&1
}

dbeaver_state() {
    if dbeaver_running; then
        echo "running"
    else
        echo "stopped"
    fi
}

dbeaver_launch() {
    if ! command -v "$DBEAVER_BIN" >/dev/null 2>&1; then
        error "DBeaver not found (command: $DBEAVER_BIN)."
        error "Install DBeaver or set DBEAVER_BIN to its executable."
        return 1
    fi

    if dbeaver_running; then
        info "DBeaver is already running; bringing it to the front..."
        "$DBEAVER_BIN" -bringToFront=true >/dev/null 2>&1 &
        return 0
    fi

    local -a args=()
    if [[ "$DBEAVER_OPEN_SQL" == "1" && -f "$DATABASE_DIR/schema.sql" ]]; then
        args+=(-f "$DATABASE_DIR/schema.sql")
    fi

    info "Launching DBeaver..."
    nohup "$DBEAVER_BIN" ${args[@]+"${args[@]}"} \
        >>"$LOG_DIR/dbeaver.log" 2>&1 < /dev/null &
    disown 2>/dev/null || true

    printf '\n  Connection details for DBeaver (MySQL):\n'
    printf '    Host     : %s\n' "$DB_HOST"
    printf '    Port     : %s\n' "$DB_PORT"
    printf '    Database : %s\n' "$DB_NAME"
    printf '    Username : %s\n' "$DB_USER"
    printf '    Password : %s\n' "$DB_PASSWORD"
    printf '    URL      : jdbc:mysql://%s:%s/%s\n' "$DB_HOST" "$DB_PORT" "$DB_NAME"
    printf '\n'

    sleep 1
    if dbeaver_running; then
        ok "DBeaver launched."
    else
        warn "DBeaver was launched but no process was detected yet. Check: $LOG_DIR/dbeaver.log"
    fi
}

dbeaver_stop() {
    if ! dbeaver_running; then
        info "DBeaver is not running."
        return 0
    fi

    info "Closing DBeaver..."
    "$DBEAVER_BIN" -stop >/dev/null 2>&1 || true

    local i
    for ((i = 0; i < 10; i++)); do
        if ! dbeaver_running; then
            ok "DBeaver closed."
            return 0
        fi
        sleep 1
    done

    if confirm "DBeaver is still running. Force-close it?"; then
        pkill -f '[d]beaver' 2>/dev/null || true
        sleep 1
        if dbeaver_running; then
            warn "DBeaver may still be exiting."
        else
            ok "DBeaver closed."
        fi
    else
        warn "DBeaver left running."
    fi
}

database_menu() {
    while true; do
        printf '\n%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '%s         MediBook Database & Tools Manager     %s\n' "$C_BOLD" "$C_RESET"
        printf '%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '  MySQL   : %s (%s)  %s:%s/%s\n' "$(db_state)" "$DB_SERVICE" "$DB_HOST" "$DB_PORT" "$DB_NAME"
        printf '  DBeaver : %s (%s)\n' "$(dbeaver_state)" "$DBEAVER_BIN"
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
        printf '  1) Show database status\n'
        printf '  2) Start MySQL\n'
        printf '  3) Stop MySQL\n'
        printf '  4) Restart MySQL\n'
        printf '  5) Initialize database (schema + sample + user)\n'
        printf '  6) Reset database (drop + reinitialize)\n'
        printf '  7) Test app database connection\n'
        printf '  8) Open MySQL shell\n'
        printf '  9) Run a SQL file\n'
        printf ' 10) Launch DBeaver\n'
        printf ' 11) Close DBeaver\n'
        printf '  0) Back\n'
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"

        local choice
        read -r -p "Select an option [0-11]: " choice || return 0
        printf '\n'

        case "${choice:-}" in
            1) db_status ;;
            2) db_start ;;
            3)
                if confirm "Stop MySQL ($DB_SERVICE)? Services using it will fail."; then
                    db_stop
                else
                    warn "Cancelled."
                fi
                ;;
            4) db_restart ;;
            5) db_init ;;
            6) db_reset ;;
            7) db_test_connection ;;
            8) db_shell ;;
            9) db_run_sql_file ;;
            10) dbeaver_launch ;;
            11) dbeaver_stop ;;
            0|q|Q|back) return 0 ;;
            *) warn "Invalid option '${choice:-}'." ;;
        esac

        pause_menu
    done
}

# -----------------------------------------------------------------------------
# Testing: Postman collection, fake data seeding, manual testing guide
# -----------------------------------------------------------------------------
all_services_healthy() {
    local s
    [[ "${#SERVICE_NAMES[@]}" -gt 0 ]] || return 1
    for s in "${SERVICE_NAMES[@]}"; do
        service_health_ok "$s" || return 1
    done
    return 0
}

ensure_services_for_testing() {
    if all_services_healthy; then
        return 0
    fi

    warn "Not all Flask services are responding on their /health endpoints."
    if confirm "Start all Flask services now?"; then
        start_all_services
        return $?
    fi

    error "Start the services first (Services > Start all Flask services, or System > Start everything)."
    return 1
}

testing_python() {
    local python
    python="$(service_venv_python patient-service)"
    if [[ -x "$python" ]]; then
        printf '%s\n' "$python"
        return 0
    fi
    return 1
}

ensure_testing_python() {
    local python missing
    if ! service_venv_exists patient-service; then
        error "patient-service venv is missing. Create it in Services > Create missing venvs, then install requirements."
        return 1
    fi
    python="$(testing_python)"
    if ! "$python" -c 'import mysql.connector, werkzeug' >/dev/null 2>&1; then
        warn "patient-service venv is missing generator dependencies (mysql-connector-python, Werkzeug)."
        ensure_service_requirements patient-service || return 1
    fi
    if ! "$python" -c 'import mysql.connector, werkzeug' >/dev/null 2>&1; then
        error "Testing dependencies are still missing from $python"
        return 1
    fi
    return 0
}

run_seed_helper() {
    local python="$1"
    shift
    DB_HOST="$DB_HOST" DB_PORT="$DB_PORT" DB_NAME="$DB_NAME" \
        DB_USER="$DB_USER" DB_PASSWORD="$DB_PASSWORD" APP_URL="$APP_URL" \
        "$python" "$TESTING_SEED_SCRIPT" "$@"
}

testing_db_ready() {
    if ! command -v mysql >/dev/null 2>&1; then
        error "mysql client is not installed."
        return 1
    fi
    if ! db_is_running; then
        error "MySQL ($DB_SERVICE) is stopped. Start it first (Database & tools > Start MySQL)."
        return 1
    fi
    if ! mysql_app -e 'SELECT 1' "$DB_NAME" >/dev/null 2>&1; then
        error "Cannot connect as $DB_USER to $DB_NAME. Initialize the database first."
        return 1
    fi
    return 0
}

postman_test_patient_count() {
    local count
    count="$(mysql_app -N -B -e \
        "SELECT COUNT(*) FROM patients WHERE email IN ('noura@example.com','omar@example.com','salma@example.com')" \
        "$DB_NAME" 2>/dev/null || printf '0')"
    count="${count//[[:space:]]/}"
    printf '%s\n' "${count:-0}"
}

fake_seed_patient_count() {
    local count
    count="$(mysql_app -N -B -e \
        "SELECT COUNT(*) FROM patients WHERE email LIKE '%@medibook.test'" \
        "$DB_NAME" 2>/dev/null || printf '0')"
    count="${count//[[:space:]]/}"
    printf '%s\n' "${count:-0}"
}

cleanup_postman_test_data() {
    local count
    testing_db_ready || return 1
    count="$(postman_test_patient_count)"

    if [[ "$count" == "0" ]]; then
        info "No previous Postman/smoke-test patients found (noura/omar/salma@example.com)."
        return 0
    fi

    info "Cleaning previous Postman/smoke-test data ($count patients: noura/omar/salma@example.com)..."
    if mysql_admin "$DB_NAME" <<'SQL'
DELETE FROM notification_log
WHERE patient_id IN (SELECT patient_id FROM patients WHERE email IN ('noura@example.com','omar@example.com','salma@example.com'));

DELETE FROM invoices
WHERE patient_id IN (SELECT patient_id FROM patients WHERE email IN ('noura@example.com','omar@example.com','salma@example.com'));

UPDATE slots s
JOIN appointments a ON a.slot_id = s.slot_id
JOIN patients p ON p.patient_id = a.patient_id
SET s.status = 'AVAILABLE'
WHERE p.email IN ('noura@example.com','omar@example.com','salma@example.com');

DELETE FROM appointments
WHERE patient_id IN (SELECT patient_id FROM patients WHERE email IN ('noura@example.com','omar@example.com','salma@example.com'));

DELETE FROM patients
WHERE email IN ('noura@example.com','omar@example.com','salma@example.com');
SQL
    then
        ok "Postman/smoke-test data cleaned."
        return 0
    fi
    error "Could not clean Postman/smoke-test data (admin MySQL access failed)."
    return 1
}

cleanup_seeded_fake_data() {
    local python count cleanup_file
    testing_db_ready || return 1

    if [[ ! -f "$TESTING_SEED_SCRIPT" ]]; then
        error "Missing test data generator: $TESTING_SEED_SCRIPT"
        return 1
    fi

    count="$(fake_seed_patient_count)"
    if [[ "$count" == "0" ]]; then
        info "No seeded fake patients (@medibook.test) found."
        return 0
    fi

    ensure_testing_python || return 1
    python="$(testing_python)"
    cleanup_file="$RUN_DIR/seed-cleanup.sql"

    if ! run_seed_helper "$python" --cleanup-sql >"$cleanup_file"; then
        rm -f "$cleanup_file"
        error "Could not generate the seed cleanup SQL."
        return 1
    fi

    info "Removing seeded fake data ($count patients, SIM-* doctors and related rows)..."
    if mysql_admin <"$cleanup_file"; then
        rm -f "$cleanup_file"
        ok "Seeded fake data cleaned."
        return 0
    fi
    error "Could not clean seeded fake data. SQL kept at: $cleanup_file"
    return 1
}

seed_testing_data() {
    local python count
    testing_db_ready || return 1

    if [[ ! -f "$TESTING_SEED_SCRIPT" ]]; then
        error "Missing test data generator: $TESTING_SEED_SCRIPT"
        return 1
    fi
    ensure_testing_python || return 1
    python="$(testing_python)"

    count="$(fake_seed_patient_count)"
    if [[ "$count" =~ ^[0-9]+$ ]] && (( count > 0 )); then
        info "Existing seeded fake data found ($count patients); cleaning before reseed..."
        cleanup_seeded_fake_data || return 1
    fi

    info "Generating and seeding comprehensive fake data..."
    if ! run_seed_helper "$python" --seed --output "$TESTING_GUIDE"; then
        error "Generating/seeding fake data failed."
        return 1
    fi

    ok "Comprehensive fake data seeded."
    ok "Manual testing guide written to: $TESTING_GUIDE"
    if ! all_services_healthy; then
        warn "Some Flask services are not running; start them before manual browser testing."
    fi
    return 0
}

run_postman_collection() {
    local -a runner=()
    local log="$LOG_DIR/postman.log" rc=0

    if [[ ! -f "$TESTING_POSTMAN_COLLECTION" ]]; then
        error "Missing Postman collection: $TESTING_POSTMAN_COLLECTION"
        return 1
    fi
    if ! command -v node >/dev/null 2>&1; then
        error "Node.js is required to run the Postman collection with Newman."
        error "Install Node.js/npm or import the collection into the Postman desktop app."
        return 1
    fi

    testing_db_ready || return 1
    ensure_services_for_testing || return 1
    cleanup_postman_test_data || return 1

    if command -v newman >/dev/null 2>&1; then
        runner=(newman)
    elif command -v npx >/dev/null 2>&1; then
        info "Newman is not installed globally; using 'npx --yes newman' (first run downloads it)."
        runner=(npx --yes newman)
    else
        error "Neither newman nor npx is available. Install Node.js/npm, then retry."
        return 1
    fi

    info "Running Postman collection: $(basename "$TESTING_POSTMAN_COLLECTION")"
    printf '     Log: %s\n\n' "$log"
    "${runner[@]}" run "$TESTING_POSTMAN_COLLECTION" --reporters cli 2>&1 | tee "$log"
    rc=${PIPESTATUS[0]}

    if (( rc == 0 )); then
        ok "Postman collection passed (all requests and assertions green)."
    else
        error "Postman collection failed (exit $rc). Review: $log"
    fi
    return "$rc"
}

run_smoke_test() {
    local log="$LOG_DIR/smoke-test.log" rc=0

    if [[ ! -f "$TESTING_SMOKE_SCRIPT" ]]; then
        error "Missing smoke test script: $TESTING_SMOKE_SCRIPT"
        return 1
    fi

    testing_db_ready || return 1
    ensure_services_for_testing || return 1
    cleanup_postman_test_data || return 1

    if ! http_ok "$APP_URL"; then
        warn "Web app is not responding at $APP_URL; the JSP page checks in the smoke test may fail."
    fi

    info "Running API smoke test (scripts/smoke-test.sh)..."
    printf '     Log: %s\n\n' "$log"
    bash "$TESTING_SMOKE_SCRIPT" 2>&1 | tee "$log"
    rc=${PIPESTATUS[0]}

    if (( rc == 0 )); then
        ok "Smoke test passed."
    else
        error "Smoke test failed (exit $rc). Review: $log"
    fi
    return "$rc"
}

verify_billing_formula() {
    local python

    if [[ ! -f "$TESTING_BILLING_CHECK" ]]; then
        error "Missing billing verification script: $TESTING_BILLING_CHECK"
        return 1
    fi

    python="$(service_venv_python billing-service)"
    if [[ ! -x "$python" ]]; then
        python="python3"
    fi

    info "Running billing formula verification (8 documented cases)..."
    if "$python" "$TESTING_BILLING_CHECK"; then
        ok "Billing formula verification passed."
        return 0
    fi
    error "Billing formula verification failed."
    return 1
}

show_testing_guide() {
    if [[ ! -f "$TESTING_GUIDE" ]]; then
        warn "No testing guide yet: $TESTING_GUIDE"
        info "Generate one first: Testing > 4) Generate & seed comprehensive fake data."
        return 1
    fi
    printf '\n%sTesting guide: %s%s\n\n' "$C_BOLD" "$TESTING_GUIDE" "$C_RESET"
    if [[ -t 1 ]] && command -v less >/dev/null 2>&1; then
        less -R "$TESTING_GUIDE" || true
    else
        cat "$TESTING_GUIDE"
    fi
}

testing_menu() {
    while true; do
        local fake_count="?"
        if command -v mysql >/dev/null 2>&1 && db_is_running \
            && mysql_app -e 'SELECT 1' "$DB_NAME" >/dev/null 2>&1; then
            fake_count="$(fake_seed_patient_count)"
        fi

        printf '\n%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '%s              MediBook Testing Manager          %s\n' "$C_BOLD" "$C_RESET"
        printf '%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '  Postman collection : %s\n' \
            "$( [[ -f "$TESTING_POSTMAN_COLLECTION" ]] && basename "$TESTING_POSTMAN_COLLECTION" || echo 'missing' )"
        printf '  Seeded fake data   : %s patient(s) (@medibook.test)\n' "$fake_count"
        printf '  Testing guide      : %s (%s)\n' "$TESTING_GUIDE" \
            "$( [[ -f "$TESTING_GUIDE" ]] && echo present || echo 'not generated' )"
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
        printf '  1) Run Postman collection (Newman, auto-cleans old test data)\n'
        printf '  2) Run API smoke test (scripts/smoke-test.sh)\n'
        printf '  3) Verify billing formula (8 documented cases)\n'
        printf '  4) Generate & seed comprehensive fake data + write TESTING.md\n'
        printf '  5) Clean up Postman / smoke-test data (noura/omar/salma)\n'
        printf '  6) Show generated testing guide (TESTING.md)\n'
        printf '  7) Clean up seeded fake data (@medibook.test / SIM-*)\n'
        printf '  0) Back\n'
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"

        local choice
        read -r -p "Select an option [0-7]: " choice || return 0
        printf '\n'

        case "${choice:-}" in
            1) run_postman_collection ;;
            2) run_smoke_test ;;
            3) verify_billing_formula ;;
            4) seed_testing_data ;;
            5) cleanup_postman_test_data ;;
            6) show_testing_guide ;;
            7)
                if confirm "Remove all seeded fake data (@medibook.test patients, SIM-* doctors and related rows)?"; then
                    cleanup_seeded_fake_data
                else
                    warn "Cancelled."
                fi
                ;;
            0|q|Q|back) return 0 ;;
            *) warn "Invalid option '${choice:-}'." ;;
        esac

        pause_menu
    done
}

# -----------------------------------------------------------------------------
# System-wide actions
# -----------------------------------------------------------------------------
start_everything() {
    local launch_dbeaver="${1:-ask}"

    db_start || warn "Database did not start cleanly; continuing."
    tomcat_start || warn "Tomcat did not start cleanly; continuing."
    start_all_services || true

    if [[ "$launch_dbeaver" == "ask" ]]; then
        if confirm "Launch DBeaver too?"; then
            dbeaver_launch
        fi
    elif [[ "$launch_dbeaver" == "yes" ]]; then
        dbeaver_launch
    fi

    printf '\n'
    full_status
}

stop_everything() {
    local assume_yes="${1:-no}"

    if [[ "$assume_yes" != "yes" ]]; then
        printf 'This will stop:\n'
        printf '  • all Flask services\n'
        printf '  • Tomcat (%s)\n' "$TOMCAT_SERVICE"
        printf '  • DBeaver\n'
        printf '  • MySQL (%s)\n' "$DB_SERVICE"
        if ! confirm "Stop everything?"; then
            warn "Cancelled."
            return 0
        fi
    fi

    stop_all_services
    tomcat_stop || true
    dbeaver_stop || true
    db_stop || true
    printf '\n'
    ok "Everything requested has been stopped."
}

full_status() {
    printf '\n%s================ MediBook full status ================%s\n' "$C_BOLD" "$C_RESET"

    printf '\n%sFrontend%s\n' "$C_BOLD" "$C_RESET"
    printf '  Web app : %s\n' "$WEBAPP_DIR"
    printf '  WAR     : %s\n' "$( [[ -f "$WAR_FILE" ]] && echo "built ($(du -h "$WAR_FILE" | cut -f1))" || echo "not built" )"
    printf '  Tomcat  : %s (%s)\n' "$(tomcat_state)" "$TOMCAT_SERVICE"
    if http_ok "$APP_URL"; then
        ok "App responds at $APP_URL"
    else
        warn "App not responding at $APP_URL"
    fi

    printf '\n%sDatabase%s\n' "$C_BOLD" "$C_RESET"
    printf '  MySQL   : %s (%s)  %s:%s/%s\n' "$(db_state)" "$DB_SERVICE" "$DB_HOST" "$DB_PORT" "$DB_NAME"
    if command -v mysql >/dev/null 2>&1 && db_is_running; then
        if mysql_app -e 'SELECT 1' "$DB_NAME" >/dev/null 2>&1; then
            ok "App database connection OK ($DB_USER@$DB_NAME)"
        else
            warn "App database connection failed ($DB_USER@$DB_NAME)"
        fi
    else
        warn "Database connection not tested (MySQL stopped or mysql client missing)."
    fi

    printf '\n%sDBeaver%s\n' "$C_BOLD" "$C_RESET"
    printf '  State   : %s (%s)\n' "$(dbeaver_state)" "$DBEAVER_BIN"

    show_service_status

    printf '\n%sVirtual environments%s\n' "$C_BOLD" "$C_RESET"
    if [[ "${#ACTIVE_VENVS[@]}" -gt 0 ]]; then
        printf '  Active (%d): %s\n' "${#ACTIVE_VENVS[@]}" "${ACTIVE_VENVS[*]}"
    else
        printf '  Active: none in this manager\n'
    fi
    printf '  Ready     : %d/%d service venv(s) present\n' \
        "$(count_ready_venvs)" "${#SERVICE_NAMES[@]}"
    printf '  %sTo activate venvs in your own shell: source services/manage-venvs.sh%s\n' "$C_DIM" "$C_RESET"

    printf '\n%sTesting%s\n' "$C_BOLD" "$C_RESET"
    printf '  Guide    : %s (%s)\n' "$TESTING_GUIDE" \
        "$( [[ -f "$TESTING_GUIDE" ]] && echo present || echo 'not generated' )"
    if command -v mysql >/dev/null 2>&1 && db_is_running \
        && mysql_app -e 'SELECT 1' "$DB_NAME" >/dev/null 2>&1; then
        printf '  Seeded   : %s fake patient(s) (@medibook.test)\n' "$(fake_seed_patient_count)"
        printf '  Postman  : %s previous test patient(s) (noura/omar/salma)\n' "$(postman_test_patient_count)"
    fi
    printf '  Postman collection : %s\n' \
        "$( [[ -f "$TESTING_POSTMAN_COLLECTION" ]] && basename "$TESTING_POSTMAN_COLLECTION" || echo 'missing' )"
    printf '\n'
}

count_ready_venvs() {
    local s count=0
    for s in ${SERVICE_NAMES[@]+"${SERVICE_NAMES[@]}"}; do
        service_venv_exists "$s" && count=$((count + 1))
    done
    printf '%s' "$count"
}

# -----------------------------------------------------------------------------
# Dependency checks
# -----------------------------------------------------------------------------
DEPS_FAILED=0

check_command() {
    local name="$1" label="$2"
    if command -v "$name" >/dev/null 2>&1; then
        ok "$label: $(command -v "$name")"
    else
        error "$label is not installed."
        DEPS_FAILED=1
    fi
}

check_dependencies() {
    DEPS_FAILED=0
    printf '\n%sRequired commands%s\n' "$C_BOLD" "$C_RESET"
    check_command java "Java"
    check_command mvn "Maven"
    check_command python3 "Python 3"
    check_command mysql "MySQL client"
    check_command sudo "sudo"
    check_command systemctl "systemctl"
    check_command curl "curl"
    check_command timeout "timeout"
    check_command pgrep "pgrep"

    if command -v "$DBEAVER_BIN" >/dev/null 2>&1; then
        ok "DBeaver: $(command -v "$DBEAVER_BIN")"
    else
        warn "DBeaver not found (command: $DBEAVER_BIN). The manager works without it."
    fi

    printf '\n%sJava version%s\n' "$C_BOLD" "$C_RESET"
    if command -v java >/dev/null 2>&1; then
        local java_version java_major
        java_version="$(java -version 2>&1 | awk -F '"' '/version/ {print $2; exit}')"

        if [[ "$java_version" == 1.* ]]; then
            java_major="$(cut -d. -f2 <<< "$java_version")"
        else
            java_major="${java_version%%.*}"
        fi

        printf '  Version  : %s\n' "$java_version"

        if [[ "$java_major" =~ ^[0-9]+$ ]] && (( java_major >= 17 )); then
            ok "Java $java_major meets the Maven release 17 requirement."
        else
            error "Java 17 or newer is required by pom.xml (found: ${java_version:-unknown})."
            DEPS_FAILED=1
        fi
    fi

    if [[ ! -f "$WEBAPP_DIR/pom.xml" ]]; then
        error "Missing frontend project: $WEBAPP_DIR/pom.xml"
        DEPS_FAILED=1
    fi

    printf '\n%sMaven dependencies%s\n' "$C_BOLD" "$C_RESET"
    if command -v mvn >/dev/null 2>&1 && [[ -f "$WEBAPP_DIR/pom.xml" ]]; then
        printf '  Checking cached dependencies with an offline build...\n'
        if (cd "$WEBAPP_DIR" && timeout 120s mvn -o -q -DskipTests package); then
            ok "All required Maven dependencies are available (offline build passed)."
        else
            error "Maven dependency check failed."
            error "Run 'mvn -DskipTests dependency:resolve' once with network access, then retry."
            DEPS_FAILED=1
        fi
    fi

    printf '\n%sFrontend files%s\n' "$C_BOLD" "$C_RESET"
    local relative_file
    for relative_file in \
        src/main/webapp/index.jsp \
        src/main/webapp/login.jsp \
        src/main/webapp/register.jsp \
        src/main/webapp/slots.jsp \
        src/main/webapp/css/style.css \
        src/main/webapp/js/app.js \
        src/main/webapp/assets/favicon.svg \
        src/main/webapp/assets/logo-mark.svg
    do
        if [[ -f "$WEBAPP_DIR/$relative_file" ]]; then
            ok "$relative_file"
        else
            error "Missing: $relative_file"
            DEPS_FAILED=1
        fi
    done

    printf '\n%sTomcat%s\n' "$C_BOLD" "$C_RESET"
    if has_tomcat_unit; then
        ok "Systemd unit found: $TOMCAT_SERVICE (state: $(tomcat_state))"
    else
        warn "No systemd unit named '$TOMCAT_SERVICE'. Set TOMCAT_SERVICE if needed."
    fi

    if [[ -d "$TOMCAT_WEBAPPS" ]]; then
        ok "Webapps directory: $TOMCAT_WEBAPPS"
    else
        error "Webapps directory not found: $TOMCAT_WEBAPPS"
        DEPS_FAILED=1
    fi

    if command -v curl >/dev/null 2>&1; then
        if http_ok "$APP_URL"; then
            ok "App responds at $APP_URL"
        else
            warn "App is not responding at $APP_URL (Tomcat may be stopped)."
        fi
    fi

    printf '\n%sMySQL%s\n' "$C_BOLD" "$C_RESET"
    if has_unit "$DB_SERVICE"; then
        ok "Systemd unit found: $DB_SERVICE (state: $(db_state))"
    else
        warn "No systemd unit named '$DB_SERVICE'. Set DB_SERVICE if needed."
    fi
    if port_in_use "$DB_PORT"; then
        ok "MySQL port $DB_PORT is listening."
    else
        warn "MySQL port $DB_PORT is not listening."
    fi

    printf '\n%sFlask services%s\n' "$C_BOLD" "$C_RESET"
    if [[ "${#SERVICE_NAMES[@]}" -eq 0 ]]; then
        error "No Flask services found under $SERVICES_DIR"
        DEPS_FAILED=1
    else
        local s python
        for s in "${SERVICE_NAMES[@]}"; do
            printf '  %s\n' "$s"
            if [[ -f "$SERVICES_DIR/$s/app.py" ]]; then
                ok "  app.py present (port $(service_port "$s"))"
            else
                error "  app.py missing"
                DEPS_FAILED=1
            fi
            if [[ -f "$SERVICES_DIR/$s/requirements.txt" ]]; then
                ok "  requirements.txt present"
            else
                warn "  requirements.txt missing"
            fi
            python="$(service_venv_python "$s")"
            if [[ -x "$python" ]]; then
                ok "  venv present ($python)"
            else
                warn "  venv missing (use Services > Create missing venvs)"
            fi
        done
    fi

    printf '\n%sTesting tools%s\n' "$C_BOLD" "$C_RESET"
    if command -v newman >/dev/null 2>&1; then
        ok "Newman: $(command -v newman)"
    elif command -v npx >/dev/null 2>&1; then
        ok "npx available ($(command -v npx)); Postman runs via npx --yes newman"
    else
        warn "Node.js/npx not found; the Postman collection needs Newman (npx --yes newman)."
    fi
    for relative_file in \
        "scripts/seed-testing-data.py" \
        "scripts/smoke-test.sh" \
        "scripts/verify-billing-formula.py" \
        "postman/medibook-24.postman_collection.json"
    do
        if [[ -f "$SCRIPT_DIR/$relative_file" ]]; then
            ok "$relative_file"
        else
            error "Missing testing file: $relative_file"
            DEPS_FAILED=1
        fi
    done

    printf '\n%sDatabase schema files%s\n' "$C_BOLD" "$C_RESET"
    local sql_file
    for sql_file in schema.sql sample_data.sql clinic_user.sql; do
        if [[ -f "$DATABASE_DIR/$sql_file" ]]; then
            ok "$DATABASE_DIR/$sql_file"
        else
            error "Missing: $DATABASE_DIR/$sql_file"
            DEPS_FAILED=1
        fi
    done

    if command -v mysql >/dev/null 2>&1 && db_is_running; then
        if mysql_app -e 'SELECT 1' "$DB_NAME" >/dev/null 2>&1; then
            ok "Database connection OK ($DB_USER@$DB_NAME)"
        else
            warn "Database connection failed ($DB_USER@$DB_NAME). Initialize it from the Database menu."
        fi
    fi

    printf '\n'
    if (( DEPS_FAILED == 0 )); then
        ok "All required checks passed."
        return 0
    fi

    error "Some checks failed. Fix the items marked above."
    return 1
}

# -----------------------------------------------------------------------------
# Configuration display / editing
# -----------------------------------------------------------------------------
show_config() {
    printf '\n%sConfiguration%s\n' "$C_BOLD" "$C_RESET"
    printf '  Config file : %s (%s)\n' "$ENV_FILE" "$( [[ -f "$ENV_FILE" ]] && echo present || echo 'not created' )"
    printf '  Web app dir : %s\n' "$WEBAPP_DIR"
    printf '  WAR file    : %s\n' "$WAR_FILE"
    printf '  Tomcat unit : %s\n' "$TOMCAT_SERVICE"
    printf '  Tomcat apps : %s\n' "$TOMCAT_WEBAPPS"
    printf '  App URL     : %s\n' "$APP_URL"
    printf '  Services    : %s\n' "$SERVICES_DIR"
    printf '  Run/log dir : %s\n' "$RUN_DIR"
    printf '  Database dir: %s\n' "$DATABASE_DIR"
    printf '  DB service  : %s\n' "$DB_SERVICE"
    printf '  DB host/port: %s:%s\n' "$DB_HOST" "$DB_PORT"
    printf '  DB name     : %s\n' "$DB_NAME"
    printf '  DB app user : %s\n' "$DB_USER"
    printf '  DB admin    : %s (use sudo: %s)\n' "$DB_ADMIN_USER" "$DB_ADMIN_USE_SUDO"
    printf '  DBeaver bin : %s\n' "$DBEAVER_BIN"
    printf '  DBeaver SQL : %s (1=open schema.sql on launch)\n' "$DBEAVER_OPEN_SQL"
    printf '  Health wait : %ss\n' "$HEALTH_TIMEOUT"
    printf '  Stop wait   : %ss\n' "$STOP_TIMEOUT"
    printf '\n  %sOverride any of these in %s or via environment variables.%s\n' \
        "$C_DIM" "$ENV_FILE" "$C_RESET"
}

write_config_template() {
    cat >"$ENV_FILE" <<'EOF'
# =============================================================================
# MediBook manager settings — edit and restart ./manage-medibook.sh
# Uncomment and change any value you need.
# =============================================================================

# Frontend / Tomcat
# WEBAPP_DIR=/path/to/web-app
# TOMCAT_SERVICE=tomcat10
# TOMCAT_WEBAPPS=/var/lib/tomcat10/webapps
# APP_URL=http://localhost:8080/medibook/

# Services
# SERVICES_DIR=/path/to/services
# HEALTH_TIMEOUT=20
# STOP_TIMEOUT=10

# Database (MySQL)
# DB_SERVICE=mysql
# DB_HOST=localhost
# DB_PORT=3306
# DB_NAME=clinic_system
# DB_USER=clinic_user
# DB_PASSWORD=clinic_pass
# DB_ADMIN_USER=root
# DB_ADMIN_PASSWORD=
# auto | always | never
# DB_ADMIN_USE_SUDO=auto
# DATABASE_DIR=/path/to/database

# DBeaver
# DBEAVER_BIN=dbeaver
# DBEAVER_OPEN_SQL=0
EOF
}

edit_config() {
    if [[ ! -f "$ENV_FILE" ]]; then
        if write_config_template; then
            ok "Created config template: $ENV_FILE"
        else
            error "Could not write $ENV_FILE"
            return 1
        fi
    fi

    local editor="${EDITOR:-}"
    if [[ -z "$editor" ]]; then
        local candidate
        for candidate in nano vi vim; do
            if command -v "$candidate" >/dev/null 2>&1; then
                editor="$candidate"
                break
            fi
        done
    fi

    if [[ -z "$editor" ]]; then
        error "No editor found. Set EDITOR and retry."
        return 1
    fi

    info "Opening $ENV_FILE with $editor..."
    # shellcheck disable=SC2086
    $editor "$ENV_FILE" || true
    warn "Restart ./manage-medibook.sh to apply configuration changes."
}

delete_config() {
    if [[ ! -f "$ENV_FILE" ]]; then
        info "No config file to delete: $ENV_FILE"
        return 0
    fi
    if confirm "Delete $ENV_FILE and return to built-in defaults?"; then
        if rm -f "$ENV_FILE"; then
            ok "Deleted $ENV_FILE. Restart the manager to apply defaults."
        else
            error "Could not delete $ENV_FILE."
        fi
    else
        info "Cancelled."
    fi
}

system_menu() {
    while true; do
        printf '\n%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '%s             MediBook System Manager           %s\n' "$C_BOLD" "$C_RESET"
        printf '%s================================================%s\n' "$C_BLUE" "$C_RESET"
        printf '  Config  : %s (%s)\n' "$ENV_FILE" "$( [[ -f "$ENV_FILE" ]] && echo present || echo 'defaults' )"
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
        printf '  1) Start everything (DB + Tomcat + services)\n'
        printf '  2) Stop everything (services + Tomcat + DBeaver + DB)\n'
        printf '  3) Full status report\n'
        printf '  4) Check all dependencies\n'
        printf '  5) Show configuration\n'
        printf '  6) Create / edit configuration file\n'
        printf '  7) Delete configuration file\n'
        printf '  0) Back\n'
        printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"

        local choice
        read -r -p "Select an option [0-7]: " choice || return 0
        printf '\n'

        case "${choice:-}" in
            1) start_everything ask ;;
            2) stop_everything no ;;
            3) full_status ;;
            4) check_dependencies ;;
            5) show_config ;;
            6) edit_config ;;
            7) delete_config ;;
            0|q|Q|back) return 0 ;;
            *) warn "Invalid option '${choice:-}'." ;;
        esac

        pause_menu
    done
}

# -----------------------------------------------------------------------------
# Main menu
# -----------------------------------------------------------------------------
print_header() {
    local war_state="not built"
    local svc_running=0 svc_total="${#SERVICE_NAMES[@]}"
    local s

    [[ -f "$WAR_FILE" ]] && war_state="built ($(du -h "$WAR_FILE" | cut -f1))"

    for s in ${SERVICE_NAMES[@]+"${SERVICE_NAMES[@]}"}; do
        service_running "$s" && svc_running=$((svc_running + 1))
    done

    printf '\n%s================================================%s\n' "$C_BLUE" "$C_RESET"
    printf '%s          MediBook Full-Stack Manager           %s\n' "$C_BOLD" "$C_RESET"
    printf '%s================================================%s\n' "$C_BLUE" "$C_RESET"
    printf '  Web app : %s\n' "$APP_URL"
    printf '  WAR     : %s\n' "$war_state"
    printf '  Tomcat  : %s (%s)\n' "$(tomcat_state)" "$TOMCAT_SERVICE"
    printf '  MySQL   : %s (%s)\n' "$(db_state)" "$DB_SERVICE"
    printf '  Services: %d/%d running | venvs active: %d/%d\n' \
        "$svc_running" "$svc_total" "${#ACTIVE_VENVS[@]}" "$svc_total"
    printf '  DBeaver : %s\n' "$(dbeaver_state)"
    printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
    printf '  1) Frontend manager (build, deploy, Tomcat)\n'
    printf '  2) Services manager (venvs, Flask services)\n'
    printf '  3) Database & tools (MySQL, DBeaver)\n'
    printf '  4) Testing (Postman collection, fake data, TESTING.md)\n'
    printf '  5) System (start all, stop all, status, deps, config)\n'
    printf '  0) Exit\n'
    printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
}

usage() {
    cat <<EOF
MediBook full-stack manager

Usage:
  ./manage-medibook.sh                Interactive menu
  ./manage-medibook.sh status         Full status report
  ./manage-medibook.sh frontend       Frontend menu
  ./manage-medibook.sh services       Services menu
  ./manage-medibook.sh db             Database & tools menu
  ./manage-medibook.sh testing        Testing menu (Postman, fake data, guide)
  ./manage-medibook.sh postman        Run the Postman collection with Newman
  ./manage-medibook.sh seed           Seed comprehensive fake data + write TESTING.md
  ./manage-medibook.sh start-all      Start MySQL + Tomcat + all Flask services
  ./manage-medibook.sh stop-all       Stop services + Tomcat + DBeaver + MySQL
  ./manage-medibook.sh check          Run dependency checks
  ./manage-medibook.sh help           Show this help

Configuration file (optional): $ENV_FILE
Environment variables always override defaults; see System > Show configuration.
EOF
}

run_cli() {
    case "$1" in
        status|report)
            full_status
            ;;
        frontend)
            frontend_menu
            ;;
        services)
            services_menu
            ;;
        db|database)
            database_menu
            ;;
        testing|test)
            testing_menu
            ;;
        postman|postman-test)
            run_postman_collection
            ;;
        seed|seed-data)
            seed_testing_data
            ;;
        start-all|up)
            start_everything no
            ;;
        stop-all|down)
            stop_everything yes
            ;;
        check|deps)
            check_dependencies
            ;;
        help|-h|--help)
            usage
            ;;
        *)
            error "Unknown command: $1"
            usage >&2
            return 1
            ;;
    esac
}

main() {
    if [[ "$#" -gt 0 ]]; then
        run_cli "$@"
        return $?
    fi

    while true; do
        print_header

        local choice
        if ! read -r -p "Select an option [0-5]: " choice; then
            printf '\n'
            break
        fi

        printf '\n'
        case "${choice:-}" in
            1) frontend_menu ;;
            2) services_menu ;;
            3) database_menu ;;
            4) testing_menu ;;
            5) system_menu ;;
            0|q|Q|exit|quit)
                printf 'Goodbye.\n'
                break
                ;;
            *)
                warn "Invalid option '${choice:-}'. Choose 0-5."
                pause_menu
                ;;
        esac
    done
}

main "$@"
