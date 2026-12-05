#!/usr/bin/env bash
# =============================================================================
# MediBook service virtual-environment manager
#
# This file must be SOURCED so that activation persists in your current shell:
#
#   source services/manage-venvs.sh
#   mbvenv                     # interactive menu
#
# Direct commands:
#   mbvenv list                # show all services and their state
#   mbvenv status              # show active services and python path
#   mbvenv activate <name>     # activate one service
#   mbvenv activate all        # activate every service
#   mbvenv deactivate <name>   # deactivate one service
#   mbvenv deactivate all      # deactivate everything
#   mbvenv <name>              # toggle one service on/off
#
# Menu shortcuts:
#   <number> or <name>         toggle a service
#   a                          activate all
#   d                          deactivate all
#   q                          quit the menu
# =============================================================================

# ---------------------------------------------------------------------------
# Locate this file and detect whether it was sourced (bash or zsh)
# ---------------------------------------------------------------------------
if [ -n "${ZSH_VERSION-}" ]; then
    _mbvenv_self="${(%):-%N}"
    case "${ZSH_EVAL_CONTEXT-}" in
        *:file*) _mbvenv_sourced=1 ;;
        *)       _mbvenv_sourced=0 ;;
    esac
else
    _mbvenv_self="${BASH_SOURCE[0]:-$0}"
    if [ "${BASH_SOURCE[0]:-}" != "$0" ]; then
        _mbvenv_sourced=1
    else
        _mbvenv_sourced=0
    fi
fi

_mbvenv_root="$(cd "$(dirname "$_mbvenv_self")" 2>/dev/null && pwd)"

if [ "$_mbvenv_sourced" -ne 1 ]; then
    cat <<EOF
The MediBook venv manager must be sourced so activation persists.

    source $_mbvenv_self

Then run:

    mbvenv

For the service list without activating anything:

    bash $_mbvenv_self list
EOF
    if [ "${1-}" = "list" ]; then
        for _mbvenv_dir in "$_mbvenv_root"/*/; do
            [ -d "$_mbvenv_dir" ] || continue
            [ -x "$_mbvenv_dir/.venv/bin/python" ] || continue
            printf '  %s\n' "$(basename "$_mbvenv_dir")"
        done
    fi
    exit 0
fi

# ---------------------------------------------------------------------------
# State (only initialised on the first source; re-sourcing is safe)
# ---------------------------------------------------------------------------
if [ -z "${_MBVENV_LOADED-}" ]; then
    _MBVENV_LOADED=1
    _MBVENV_ORIG_PATH="$PATH"
    _MBVENV_ORIG_PS1="${PS1-}"
    _MBVENV_ACTIVE=()
fi

# Discover services that actually have a .venv
_MBVENV_ALL=()
for _mbvenv_dir in "$_mbvenv_root"/*/; do
    [ -d "$_mbvenv_dir" ] || continue
    if [ -x "$_mbvenv_dir/.venv/bin/python" ]; then
        _MBVENV_ALL+=("$(basename "$_mbvenv_dir")")
    fi
done

if [ "${#_MBVENV_ALL[@]}" -eq 0 ]; then
    echo "No service .venv directories found under: $_mbvenv_root" >&2
    echo "Create them with: python3 -m venv services/<service>/.venv" >&2
fi

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
_mbvenv_is_active() {
    local _mbvenv_s
    for _mbvenv_s in "${_MBVENV_ACTIVE[@]}"; do
        [ "$_mbvenv_s" = "$1" ] && return 0
    done
    return 1
}

_mbvenv_exists() {
    local _mbvenv_s
    for _mbvenv_s in "${_MBVENV_ALL[@]}"; do
        [ "$_mbvenv_s" = "$1" ] && return 0
    done
    return 1
}

_mbvenv_update_prompt() {
    local _mbvenv_count="${#_MBVENV_ACTIVE[@]}"
    local _mbvenv_s
    local _mbvenv_only=""

    if [ "$_mbvenv_count" -eq 0 ]; then
        PS1="$_MBVENV_ORIG_PS1"
    elif [ "$_mbvenv_count" -eq 1 ]; then
        for _mbvenv_s in "${_MBVENV_ACTIVE[@]}"; do
            _mbvenv_only="$_mbvenv_s"
        done
        PS1="${_MBVENV_ORIG_PS1}[venv:${_mbvenv_only}] "
    else
        PS1="${_MBVENV_ORIG_PS1}[venv:${_mbvenv_count} active] "
    fi
}

_mbvenv_apply() {
    local _mbvenv_s
    local _mbvenv_path="$_MBVENV_ORIG_PATH"
    local _mbvenv_primary=""

    # Last activated service wins for python / VIRTUAL_ENV.
    for _mbvenv_s in "${_MBVENV_ACTIVE[@]}"; do
        _mbvenv_path="$_mbvenv_root/$_mbvenv_s/.venv/bin:$_mbvenv_path"
        _mbvenv_primary="$_mbvenv_s"
    done

    export PATH="$_mbvenv_path"

    if [ -n "$_mbvenv_primary" ]; then
        export VIRTUAL_ENV="$_mbvenv_root/$_mbvenv_primary/.venv"
        export VIRTUAL_ENV_PROMPT="($_mbvenv_primary) "
    else
        unset VIRTUAL_ENV VIRTUAL_ENV_PROMPT 2>/dev/null || true
    fi

    hash -r 2>/dev/null || true
    _mbvenv_update_prompt
}

_mbvenv_name_by_index() {
    local _mbvenv_i=0
    local _mbvenv_s
    for _mbvenv_s in "${_MBVENV_ALL[@]}"; do
        _mbvenv_i=$((_mbvenv_i + 1))
        if [ "$_mbvenv_i" -eq "$1" ]; then
            printf '%s\n' "$_mbvenv_s"
            return 0
        fi
    done
    return 1
}

# ---------------------------------------------------------------------------
# Public actions
# ---------------------------------------------------------------------------
mbvenv_list() {
    local _mbvenv_i=0
    local _mbvenv_s
    local _mbvenv_state

    echo "Services under $_mbvenv_root"
    if [ "${#_MBVENV_ALL[@]}" -eq 0 ]; then
        echo "  (none)"
        return
    fi

    for _mbvenv_s in "${_MBVENV_ALL[@]}"; do
        _mbvenv_i=$((_mbvenv_i + 1))
        if _mbvenv_is_active "$_mbvenv_s"; then
            _mbvenv_state="active"
        else
            _mbvenv_state="inactive"
        fi
        printf '  %d) %-26s [%s]\n' "$_mbvenv_i" "$_mbvenv_s" "$_mbvenv_state"
    done
}

mbvenv_status() {
    local _mbvenv_count="${#_MBVENV_ACTIVE[@]}"
    local _mbvenv_s
    local _mbvenv_primary=""

    if [ "$_mbvenv_count" -eq 0 ]; then
        echo "No MediBook service environments are active."
        return
    fi

    for _mbvenv_s in "${_MBVENV_ACTIVE[@]}"; do
        _mbvenv_primary="$_mbvenv_s"
    done

    echo "Active service environments ($_mbvenv_count):"
    for _mbvenv_s in "${_MBVENV_ACTIVE[@]}"; do
        if [ "$_mbvenv_s" = "$_mbvenv_primary" ]; then
            printf '  - %s (python)\n' "$_mbvenv_s"
        else
            printf '  - %s\n' "$_mbvenv_s"
        fi
    done

    echo "VIRTUAL_ENV: ${VIRTUAL_ENV-<none>}"
    echo "python:      $(command -v python 2>/dev/null || echo '<not found>')"
}

mbvenv_activate() {
    local _mbvenv_target="$1"
    local _mbvenv_s

    if [ -z "$_mbvenv_target" ]; then
        echo "Usage: mbvenv activate <service|all>" >&2
        return 2
    fi

    if [ "$_mbvenv_target" = "all" ]; then
        for _mbvenv_s in "${_MBVENV_ALL[@]}"; do
            _mbvenv_is_active "$_mbvenv_s" || _MBVENV_ACTIVE+=("$_mbvenv_s")
        done
        _mbvenv_apply
        echo "Activated all service environments."
        return 0
    fi

    if ! _mbvenv_exists "$_mbvenv_target"; then
        echo "Unknown service: $_mbvenv_target" >&2
        echo "Run 'mbvenv list' to see available services." >&2
        return 1
    fi

    if _mbvenv_is_active "$_mbvenv_target"; then
        echo "$_mbvenv_target is already active."
        return 0
    fi

    _MBVENV_ACTIVE+=("$_mbvenv_target")
    _mbvenv_apply
    echo "Activated $_mbvenv_target"
    echo "  python -> $(command -v python 2>/dev/null || echo '<not found>')"
}

mbvenv_deactivate() {
    local _mbvenv_target="$1"
    local _mbvenv_s
    local _mbvenv_next=()

    if [ -z "$_mbvenv_target" ] || [ "$_mbvenv_target" = "all" ]; then
        _MBVENV_ACTIVE=()
        _mbvenv_apply
        echo "Deactivated all service environments."
        return 0
    fi

    if ! _mbvenv_exists "$_mbvenv_target"; then
        echo "Unknown service: $_mbvenv_target" >&2
        return 1
    fi

    if ! _mbvenv_is_active "$_mbvenv_target"; then
        echo "$_mbvenv_target is not active."
        return 0
    fi

    _mbvenv_next=()
    for _mbvenv_s in "${_MBVENV_ACTIVE[@]}"; do
        [ "$_mbvenv_s" = "$_mbvenv_target" ] || _mbvenv_next+=("$_mbvenv_s")
    done
    _MBVENV_ACTIVE=("${_mbvenv_next[@]}")
    _mbvenv_apply
    echo "Deactivated $_mbvenv_target"
}

mbvenv_toggle() {
    local _mbvenv_target="$1"

    if _mbvenv_is_active "$_mbvenv_target"; then
        mbvenv_deactivate "$_mbvenv_target"
    else
        mbvenv_activate "$_mbvenv_target"
    fi
}

mbvenv_usage() {
    cat <<'EOF'
Usage:
  mbvenv                       Interactive menu
  mbvenv list                  List services and their state
  mbvenv status                Show active services and python path
  mbvenv activate <name|all>   Activate one service or all
  mbvenv deactivate <name|all> Deactivate one service or all
  mbvenv <name>                Toggle one service

The active service's bin directory is prepended to PATH. If several are
active, the last one activated provides `python` and VIRTUAL_ENV.
EOF
}

mbvenv_menu() {
    local _mbvenv_choice
    local _mbvenv_name

    while :; do
        printf '\n========================================\n'
        printf ' MediBook virtual environments\n'
        printf '========================================\n'
        mbvenv_list
        printf '\n  a) Activate all\n'
        printf '  d) Deactivate all\n'
        printf '  q) Quit\n'
        printf '\nEnter a number/name to toggle, or an action: '
        IFS= read -r _mbvenv_choice || break

        case "$_mbvenv_choice" in
            q|Q|quit|exit)
                break
                ;;
            a|A|all)
                mbvenv_activate all
                ;;
            d|D|deactivate-all|none)
                mbvenv_deactivate all
                ;;
            off\ *|deactivate\ *|remove\ *)
                _mbvenv_name="${_mbvenv_choice#* }"
                mbvenv_deactivate "$_mbvenv_name"
                ;;
            on\ *|activate\ *)
                _mbvenv_name="${_mbvenv_choice#* }"
                mbvenv_activate "$_mbvenv_name"
                ;;
            ''|*[!0-9]*)
                if [ -z "$_mbvenv_choice" ]; then
                    :
                elif _mbvenv_exists "$_mbvenv_choice"; then
                    mbvenv_toggle "$_mbvenv_choice"
                else
                    printf 'Unknown choice: %s\n' "$_mbvenv_choice" >&2
                fi
                ;;
            *)
                if _mbvenv_name="$(_mbvenv_name_by_index "$_mbvenv_choice")"; then
                    mbvenv_toggle "$_mbvenv_name"
                else
                    printf 'No service number %s\n' "$_mbvenv_choice" >&2
                fi
                ;;
        esac
    done
}

mbvenv() {
    local _mbvenv_command="${1-}"
    local _mbvenv_name

    if [ "$#" -gt 0 ]; then
        shift
    fi

    case "$_mbvenv_command" in
        ''|menu)
            mbvenv_menu
            ;;
        list|ls)
            mbvenv_list
            ;;
        status|active)
            mbvenv_status
            ;;
        activate|on)
            if [ "$#" -eq 0 ]; then
                echo "Usage: mbvenv activate <service|all>" >&2
                return 2
            fi
            for _mbvenv_name in "$@"; do
                mbvenv_activate "$_mbvenv_name"
            done
            ;;
        deactivate|off|remove)
            if [ "$#" -eq 0 ]; then
                mbvenv_deactivate all
            else
                for _mbvenv_name in "$@"; do
                    mbvenv_deactivate "$_mbvenv_name"
                done
            fi
            ;;
        all)
            mbvenv_activate all
            ;;
        none)
            mbvenv_deactivate all
            ;;
        help|-h|--help|usage)
            mbvenv_usage
            ;;
        *)
            if _mbvenv_exists "$_mbvenv_command"; then
                mbvenv_toggle "$_mbvenv_command"
            else
                printf 'Unknown command or service: %s\n\n' "$_mbvenv_command" >&2
                mbvenv_usage >&2
                return 1
            fi
            ;;
    esac
}

# Remove temporary variables from the caller's shell namespace.
unset _mbvenv_self _mbvenv_sourced _mbvenv_dir

printf 'MediBook venv manager loaded. Run "mbvenv" to choose an environment.\n'
