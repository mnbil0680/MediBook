#!/usr/bin/env bash
# =============================================================================
# MediBook — frontend management menu
#
# Builds the Maven WAR and deploys it to the local Tomcat 10 installation.
# Run from anywhere:  ./manage-frontend.sh
# =============================================================================

set -u

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WEBAPP_DIR="${WEBAPP_DIR:-$SCRIPT_DIR/web-app}"
WAR_FILE="$WEBAPP_DIR/target/medibook.war"

TOMCAT_SERVICE="${TOMCAT_SERVICE:-tomcat10}"
TOMCAT_WEBAPPS="${TOMCAT_WEBAPPS:-/var/lib/tomcat10/webapps}"
APP_URL="${APP_URL:-http://localhost:8080/medibook/}"

if [[ ! -f "$WEBAPP_DIR/pom.xml" ]]; then
    echo "Error: cannot find $WEBAPP_DIR/pom.xml" >&2
    echo "Set WEBAPP_DIR to the web-app directory and try again." >&2
    exit 1
fi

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
    read -r -p "Press Enter to return to the menu..." _ || true
}

# -----------------------------------------------------------------------------
# Tomcat helpers
# -----------------------------------------------------------------------------
has_tomcat_unit() {
    systemctl cat "$TOMCAT_SERVICE" >/dev/null 2>&1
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

    printf '\n%sApplication%s\n' "$C_BOLD" "$C_RESET"
    if curl -fsS --max-time 4 "$APP_URL" >/dev/null 2>&1; then
        ok "Responding at $APP_URL"
    else
        warn "No response at $APP_URL (Tomcat may be stopped or still deploying)."
    fi
}

# -----------------------------------------------------------------------------
# Build / deploy
# -----------------------------------------------------------------------------
build_frontend() {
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

    local restart_choice
    read -r -p "Restart Tomcat now to apply the update? [y/N]: " restart_choice || true
    case "${restart_choice:-}" in
        y|Y|yes|YES)
            tomcat_restart
            ;;
        *)
            warn "Restart skipped. Choose 'Restart Tomcat' when you are ready."
            ;;
    esac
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
    check_command sudo "sudo"
    check_command systemctl "systemctl"
    check_command curl "curl"
    check_command timeout "timeout"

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

    printf '\n%sMaven dependencies%s\n' "$C_BOLD" "$C_RESET"
    if command -v mvn >/dev/null 2>&1; then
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
        ok "Systemd unit found: $TOMCAT_SERVICE"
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
        if curl -fsS --max-time 3 "$APP_URL" >/dev/null 2>&1; then
            ok "App responds at $APP_URL"
        else
            warn "App is not responding at $APP_URL (Tomcat may be stopped)."
        fi
    fi

    printf '\n'
    if (( DEPS_FAILED == 0 )); then
        ok "All checks passed. You are ready to build and deploy."
        return 0
    fi

    error "Some checks failed. Fix the items marked above."
    return 1
}

# -----------------------------------------------------------------------------
# Menu
# -----------------------------------------------------------------------------
print_header() {
    local war_state="not built"
    local tomcat_now

    [[ -f "$WAR_FILE" ]] && war_state="built ($(du -h "$WAR_FILE" | cut -f1))"
    tomcat_now="$(tomcat_state)"

    printf '\n%s================================================%s\n' "$C_BLUE" "$C_RESET"
    printf '%s            MediBook Frontend Manager          %s\n' "$C_BOLD" "$C_RESET"
    printf '%s================================================%s\n' "$C_BLUE" "$C_RESET"
    printf '  Web app : %s\n' "$WEBAPP_DIR"
    printf '  WAR     : %s\n' "$war_state"
    printf '  Tomcat  : %s (%s)\n' "$tomcat_now" "$TOMCAT_SERVICE"
    printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
    printf '  1) Build frontend only\n'
    printf '  2) Build and deploy WAR to Tomcat\n'
    printf '  3) Start Tomcat\n'
    printf '  4) Stop Tomcat\n'
    printf '  5) Restart Tomcat\n'
    printf '  6) Check all dependencies\n'
    printf '  7) Show Tomcat / app status\n'
    printf '  0) Exit\n'
    printf '%s------------------------------------------------%s\n' "$C_DIM" "$C_RESET"
}

main() {
    while true; do
        print_header

        local choice
        if ! read -r -p "Select an option [0-7]: " choice; then
            printf '\n'
            break
        fi

        printf '\n'
        case "$choice" in
            1) build_frontend ;;
            2) deploy_frontend ;;
            3) tomcat_start ;;
            4) tomcat_stop ;;
            5) tomcat_restart ;;
            6) check_dependencies ;;
            7) tomcat_status ;;
            0|q|Q|exit|quit)
                printf 'Goodbye.\n'
                break
                ;;
            *)
                warn "Invalid option '$choice'. Choose 0-7."
                ;;
        esac

        pause_menu
    done
}

main
