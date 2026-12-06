#!/bin/sh
# Java packages of the distributions: which OpenJDK 17, 21 and 25 packages does each one offer?
# Nothing is installed: the package lists are refreshed and queried (see java_packages_in_container.sh).
# Usage: java_packages.sh              all distributions; writes JAVA_PACKAGES.md (date and time, totals, table)
#        java_packages.sh ID [ID ...]  only these (ids: distros.list); JAVA_PACKAGES.md is not touched
# At the end a summary lists the result of every check (see testlib.sh).
. "$(dirname "$0")/env.sh"

REPORT=""
[ -z "$*" ] && [ -z "$DISTROS" ] && REPORT="1"

RUN_START=$(date +%s)
IDS="$*"
[ -z "$IDS" ] && IDS="${DISTROS:-$(distro_ids | tr '\n' ' ')}"

JAVA_PACKAGES=$(mktemp)
RESULT_HEAD="Distribution|OpenJDK 17|OpenJDK 21|OpenJDK 25"


# print_legend: the meaning of the columns and cells, as a table (lines without a blank line between them
# would run together into one paragraph in Markdown)
print_legend()
{
  LEGEND_FILE=$(mktemp)

  cat > "$LEGEND_FILE" <<'LEGEND'
Distribution|The system image the package lists were read from
OpenJDK 17, OpenJDK 21, OpenJDK 25|The version of the OpenJDK package in the repositories the image is configured with, after refreshing the package lists
LEGEND

  echo "## Legend"
  echo
  make_table "$LEGEND_FILE" "Column|Meaning"
  echo
  echo "\`-\` = the distribution has no such package. \`ERROR\` = the query failed."
  echo "Nothing was installed. A package that is available says nothing about post-quantum features: see [java](../java)."

  rm -f "$LEGEND_FILE"
}


# write_report: JAVA_PACKAGES.md with the date and time (UTC), the totals and the table of this run.
write_report()
{
  if [ "$SUMMARY_FAILED" = "0" ]
  then
    REPORT_TOTAL="All $SUMMARY_PASSED tests passed"
  else
    REPORT_TOTAL="$SUMMARY_PASSED passed, $SUMMARY_FAILED failed"
  fi

  {
    echo "# Distributions: OpenJDK packages"
    echo
    echo "Run on $(date -u "+%Y-%m-%d %H:%M") UTC. Distributions: $(echo $IDS)"
    echo
    print_runtime $(( $(date +%s) - RUN_START )) | head -n 1
    echo
    echo "$REPORT_TOTAL"
    echo
    make_table "$JAVA_PACKAGES" "$RESULT_HEAD"
    echo
    print_legend
    echo
    echo "Produced by \`./java_packages.sh\` (a run of all distributions); see [README.md](README.md)."
    echo
  } > "$SCRIPT_DIR/JAVA_PACKAGES.md"
}


# check_java ID: one distribution
check_java()
{
  LINE=$(distro_line "$1")

  if [ -z "$LINE" ]
  then
    echo "Unknown distribution: $1. Known: $(distro_ids | tr '\n' ' ')" >&2
    return 1
  fi

  TITLE=$(echo "$LINE" | cut -d'|' -f2)
  IMAGE=$(echo "$LINE" | cut -d'|' -f3)
  PKG=$(echo "$LINE" | cut -d'|' -f4)

  print_header "$TITLE" \
    "What happens: the container $IMAGE is started and thrown away afterwards." \
    "Nothing is installed and nothing is changed on your machine."

  REPO_DIR=$(cd .. && pwd)

  LOG=$(mktemp)
  docker run --rm -v "$REPO_DIR:/pqc:ro" "$IMAGE" sh /pqc/distros/java_packages_in_container.sh "$PKG" "$TITLE" 2>&1 | tee "$LOG"

  if ! grep -q '^\[ ' "$LOG"
  then
    verdict ok 1 "$TITLE: the container ran (image $IMAGE)"
  fi

  grep '^  java :' "$LOG" | tail -n 1 | while IFS= read -r VLINE
  do
    echo "$VLINE" | cut -d: -f2- | sed 's/ *| */|/g; s/^ *//; s/ *$//' >> "$JAVA_PACKAGES"
  done

  rm -f "$LOG"
}


run_all()
{
  for ID in $IDS
  do
    check_java "$ID"
  done
}

run_with_summary run_all
RC=$?

print_header "OpenJDK packages" \
  "The OpenJDK 17, 21 and 25 packages each distribution offers. The table is Markdown."
if [ -n "$REPORT" ]
then
  write_report
  cat "$SCRIPT_DIR/JAVA_PACKAGES.md"
  echo "Written: $SCRIPT_DIR/JAVA_PACKAGES.md"
else
  make_table "$JAVA_PACKAGES" "$RESULT_HEAD"
  echo
  echo "JAVA_PACKAGES.md is written only by a run of all distributions: ./java_packages.sh"
fi
echo


print_runtime $(( $(date +%s) - RUN_START ))

rm -f "$JAVA_PACKAGES"
exit $RC

