#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
pg_config=$(cargo pgrx info pg-config pg15)
pg_bindir=$("$pg_config" --bindir)
pg_prefix=$(cd "$pg_bindir/.." && pwd)
pg_sharedir=$("$pg_config" --sharedir)
pg_pkglibdir=$("$pg_config" --pkglibdir)
stage=${PGLINTER_STAGE:-"$repo_root/target/release/pglinter-pg15"}

if [[ $("$pg_config" --version) != PostgreSQL\ 15* ||
      $pg_sharedir != "$pg_prefix/"* || $pg_pkglibdir != "$pg_prefix/"* ]]; then
    echo "Expected a relocatable pgrx PostgreSQL 15 installation" >&2
    exit 1
fi

new_share="$stage$pg_sharedir/extension"
new_lib="$stage$pg_pkglibdir/pglinter.so"
for file in "$new_lib" "$new_share/pglinter.control" \
    "$new_share/pglinter--2.0.1.sql" "$new_share/pglinter--2.0.0--2.0.1.sql"; do
    if [[ ! -f $file ]]; then
        echo "Missing staged extension file: $file" >&2
        exit 1
    fi
done

workdir=$(mktemp -d /tmp/pglinter-upgrade.XXXXXXXX)
data="$workdir/data"
cleanup() {
    result=$?
    trap - EXIT
    if [[ -f $data/postmaster.pid ]] &&
        "$workdir/pg/bin/pg_ctl" -D "$data" status >/dev/null 2>&1; then
        if ! "$workdir/pg/bin/pg_ctl" -D "$data" -m fast -w stop; then
            echo "Could not stop isolated PostgreSQL; data retained at $workdir" >&2
            exit 1
        fi
    fi
    rm -rf -- "$workdir" || result=1
    exit "$result"
}
trap cleanup EXIT

deb="$workdir/pglinter-2.0.0.deb"
if [[ -n ${PGLINTER_200_DEB:-} ]]; then
    cp -- "$PGLINTER_200_DEB" "$deb"
else
    curl --fail --silent --show-error --location --retry 3 \
        https://github.com/pmpetit/pglinter/releases/download/2.0.0/postgresql_pglinter_15_2.0.0_amd64.deb \
        -o "$deb"
fi
echo "2186f6333c14a85dc0568ec82947f0f0b77902c0a4d2663108c50e170dab99b6  $deb" | sha256sum --check
dpkg-deb -x "$deb" "$workdir/old"

cp -a -- "$pg_prefix" "$workdir/pg"
isolated_share="$workdir/pg/${pg_sharedir#"$pg_prefix"/}/extension"
isolated_lib="$workdir/pg/${pg_pkglibdir#"$pg_prefix"/}"
rm -f -- "$isolated_share/pglinter--2.0.1.sql" \
    "$isolated_share/pglinter--2.0.0--2.0.1.sql"
install -m 644 "$workdir/old/usr/share/postgresql/15/extension/pglinter.control" \
    "$workdir/old/usr/share/postgresql/15/extension/pglinter--2.0.0.sql" "$isolated_share/"
install -m 755 "$workdir/old/usr/lib/postgresql/15/lib/pglinter.so" "$isolated_lib/"

pg_bin="$workdir/pg/bin"
psql=("$pg_bin/psql" -X -h "$workdir" -p 28815 -d postgres -v ON_ERROR_STOP=1)
"$pg_bin/initdb" -D "$data" --auth=trust >/dev/null
"$pg_bin/pg_ctl" -D "$data" -o "-c listen_addresses='' -k $workdir -p 28815" \
    -l "$workdir/postgres.log" -w start >/dev/null
"${psql[@]}" -f "$repo_root/tests/sql/upgrade_200_setup.sql"
"$pg_bin/pg_ctl" -D "$data" -m fast -w stop >/dev/null

install -m 644 "$new_share/pglinter.control" "$new_share/pglinter--2.0.1.sql" \
    "$new_share/pglinter--2.0.0--2.0.1.sql" "$isolated_share/"
install -m 755 "$new_lib" "$isolated_lib/"
"$pg_bin/pg_ctl" -D "$data" -o "-c listen_addresses='' -k $workdir -p 28815" \
    -l "$workdir/postgres.log" -w start >/dev/null
"${psql[@]}" -f "$repo_root/tests/sql/upgrade_200_assert.sql"
