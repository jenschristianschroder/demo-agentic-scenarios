#!/bin/sh
set -eu

escaped_url="$(printf '%s' "$API_BACKEND_URL" | sed 's/[\\&|]/\\&/g')"
sed "s|\${API_BACKEND_URL}|$escaped_url|g" /tmp/default.conf.template > /etc/nginx/conf.d/default.conf
exec nginx -g 'daemon off;'
