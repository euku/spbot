#!/bin/sh
# Daily at 23:59 UTC: move the bot logs of the day to logs/YYYY-MM-DD/,
# gzip the logs of earlier days (their jobs have finished writing by then) and
# delete the day directories older than KEEP_DAYS (today included).
set -u

LOGDIR="${LOGDIR:-$HOME/logs}"
KEEP_DAYS="${KEEP_DAYS:-14}"
cd "$LOGDIR" || exit 1

today=$(date -u +%F)
echo "== $today =="
mkdir -p "$today" || exit 1

# Own logs (daily-log-cleanup.*) stay in place: this run is still writing them.
moved=0
for f in archive-resolved-* bot-stats* pers-bek* mp-helper* bot-login*; do
    [ -f "$f" ] || continue
    # never overwrite a file of the same name from an earlier run today
    if [ -e "$today/$f" ]; then
        echo "skipped $f: $today/$f exists" >&2
        continue
    fi
    mv "$f" "$today/" && moved=$((moved + 1))
done
echo "moved $moved files to $today/"

# gzip non-empty logs in all older day directories; this also catches up after
# a failed or missed run. Files changed within the last hour are skipped.
find . -mindepth 2 -maxdepth 2 -path './20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]/*' \
    ! -path "./$today/*" -type f -size +0 ! -name '*.gz' -mmin +60 \
    -exec gzip -9 {} + || exit 1

# Only directories named exactly YYYY-MM-DD, compared as dates (ISO dates sort as text).
oldest=$(date -u -d "$((KEEP_DAYS - 1)) days ago" +%F) || exit 1
deleted=0
for d in 20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]; do
    [ -d "$d" ] || continue
    if expr "$d" \< "$oldest" >/dev/null; then
        rm -r -- "$d" && deleted=$((deleted + 1))
    fi
done
echo "deleted $deleted day directories older than $oldest"
echo "done"
