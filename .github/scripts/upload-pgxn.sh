#!/usr/bin/env bash
set -euo pipefail
set +x

archive=$1
version=$2
: "${PGXN_USERNAME:?PGXN_USERNAME is required}"
: "${PGXN_PASSWORD:?PGXN_PASSWORD is required}"
if [[ ! -s $archive ]]; then
    echo "PGXN archive is missing or empty: $archive" >&2
    exit 1
fi

credentials="$PGXN_USERNAME:$PGXN_PASSWORD"
if [[ $credentials == *$'\n'* || $credentials == *$'\r'* ]]; then
    echo "PGXN credentials must not contain newlines" >&2
    exit 1
fi
credentials=${credentials//\\/\\\\}
credentials=${credentials//\"/\\\"}

response=$(mktemp)
trap 'rm -f -- "$response"' EXIT
result=$(
    printf 'user = "%s"\n' "$credentials" |
        curl --config - --silent --show-error --proto '=https' \
            --connect-timeout 30 --max-time 300 \
            --output "$response" --write-out '%{http_code}\n%{redirect_url}' \
            --form "archive=@$archive;type=application/zip" \
            https://manager.pgxn.org/upload
)
status=${result%%$'\n'*}
location=${result#*$'\n'}
if [[ $status != 303 || $location != "https://manager.pgxn.org/distributions/pglinter/$version" ]]; then
    echo "PGXN publication failed (HTTP $status); inspect the version and credentials before retrying." >&2
    exit 1
fi
echo "Published: $location"
