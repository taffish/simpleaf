#!/bin/sh
set -eu
# Retain the upstream parser and algorithm. Only enforce the opt-in cache boundary.
if [ "${TAFFISH_SIMPLEAF_ALLOW_NETWORK:-0}" = 1 ]; then
    if [ "${ALEVIN_FRY_HOME:-/opt/simpleaf/home}" = /opt/simpleaf/home ]; then
        case "${1:-}" in
            --help|-h|--version|-V) ;;
            *) printf >&2 'simpleaf: network opt-in requires a persistent writable ALEVIN_FRY_HOME; initialize a host-mounted home first (see README).\n'; exit 2 ;;
        esac
    fi
fi
if [ -e /simpleaf-resources ] || [ -L /simpleaf-resources ]; then
    python3 -I -B /opt/simpleaf/share/resource_validation.py /simpleaf-resources
fi
exec /opt/simpleaf/bin/simpleaf "$@"
