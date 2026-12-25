#!/usr/bin/env bash
set -euo pipefail

dir=$(mktemp -d)
trap 'rm -f -- "$dir/pg_config" "$dir/error"; rmdir -- "$dir"' EXIT
cat >"$dir/pg_config" <<'EOF'
#!/usr/bin/env bash
case "$1" in
    --version) echo "PostgreSQL $MOCK_PG_VERSION" ;;
    --sharedir) echo /mock/share ;;
    --pkglibdir) echo /mock/lib ;;
    --libdir) echo /mock/libdir ;;
    --bindir) echo /mock/bin ;;
    *) exit 1 ;;
esac
EOF
chmod +x "$dir/pg_config"

output=$(MOCK_PG_VERSION=18.6 make -n install PGRX=false PG_CONFIG="$dir/pg_config")
grep -Fq 'target/release/pglinter-pg18/' <<<"$output"
grep -Fq "false package --pg-config $dir/pg_config" <<<"$output"

output=$(MOCK_PG_VERSION=15.19 make -n install PGRX=false PG_CONFIG="$dir/pg_config")
grep -Fq 'target/release/pglinter-pg15/' <<<"$output"

if MOCK_PG_VERSION=18.6 make -n install PGRX=false PGVER=pg15 \
    PG_CONFIG="$dir/pg_config" 2>"$dir/error"; then
    echo "A PGVER and PG_CONFIG mismatch was accepted" >&2
    exit 1
fi
grep -Fq 'PGVER=pg15 does not match PG_CONFIG PostgreSQL 18' "$dir/error"
