#!/usr/bin/env bash
set -euo pipefail

dir=$(mktemp -d)
trap 'rm -f -- "$dir/curl" "$dir/archive.zip"; rmdir -- "$dir"' EXIT
cat >"$dir/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
for arg in "$@"; do
    [[ $arg != --location && $arg != *'p"ss\word'* ]] || exit 1
done
config=$(cat)
[[ $config == 'user = "test-user:p\"ss\\word"' ]] || exit 1
printf '%s\n%s' "$MOCK_STATUS" "$MOCK_LOCATION"
EOF
chmod +x "$dir/curl"
printf 'archive' >"$dir/archive.zip"
export PATH="$dir:$PATH"
export PGXN_USERNAME=test-user PGXN_PASSWORD='p"ss\word'
export MOCK_STATUS=303 MOCK_LOCATION=https://manager.pgxn.org/distributions/pglinter/2.0.1

bash .github/scripts/upload-pgxn.sh "$dir/archive.zip" 2.0.1 >/dev/null

export MOCK_STATUS=409
if output=$(bash .github/scripts/upload-pgxn.sh "$dir/archive.zip" 2.0.1 2>&1); then
    echo "A PGXN conflict was accepted" >&2
    exit 1
fi
grep -Fq 'HTTP 409' <<<"$output"

export MOCK_STATUS=200
if bash .github/scripts/upload-pgxn.sh "$dir/archive.zip" 2.0.1 >/dev/null 2>&1; then
    echo "An unexpected PGXN response was accepted" >&2
    exit 1
fi

export MOCK_STATUS=303 MOCK_LOCATION=https://manager.pgxn.org/login
if bash .github/scripts/upload-pgxn.sh "$dir/archive.zip" 2.0.1 >/dev/null 2>&1; then
    echo "An unexpected PGXN redirect was accepted" >&2
    exit 1
fi
