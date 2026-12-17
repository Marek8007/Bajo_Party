#!/bin/sh
set -eu
cd "$(dirname "$0")/mando-web"
for direccion in $(hostname -I); do
    case "$direccion" in
        *:*) continue ;;
    esac
    echo "Safari · http://$direccion:8765/"
done
exec python3 -m http.server 8765 --bind 0.0.0.0
