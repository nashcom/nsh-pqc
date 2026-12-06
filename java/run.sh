#!/bin/bash
# Java lab: which post-quantum features do Java runtimes offer? Real TLS handshakes against the NGINX
# of the lab and the crypto API of every runtime.
# Usage: run.sh              all runtimes; writes RESULTS.md (date and time, totals, table)
#        run.sh ID [ID ...]  only these (ids: see runtimes.list); RESULTS.md is not touched, because
#                            a table with a few rows would replace the full one
#        run.sh down         stop and remove the test server
# At the end a summary lists the result of every check (see testlib.sh).
. "$(dirname "$0")/env.sh"

if [ "$1" = "down" ]
then
  print_header "Stop the test server"
  docker rm -f "$SERVER_NAME"
  exit $?
fi

# Only a run of all runtimes writes the report. RUNTIMES in the environment selects a subset.
REPORT=""
[ -z "$*" ] && [ -z "$RUNTIMES" ] && REPORT="1"

IDS="$*"
[ -z "$IDS" ] && IDS="${RUNTIMES:-$(runtime_ids | tr '\n' ' ')}"

JAVA_RESULTS=$(mktemp)
export JAVA_RESULTS

RESULT_HEAD="Runtime|Java|JVM|Default hybrid|Forced hybrid|ML-DSA TLS|ML-KEM API|ML-DSA API"


# group_table "Heading" openj9|other [MAJOR]: the rows of one VM family (and, with MAJOR, of one Java version) as a table, ordered by Java version and then
# by name (so the same Java version of different systems stands together). Nothing is printed for an empty family.
group_table()
{
  GROUP_FILE=$(mktemp)

  awk -F"|" -v MODE="$2" -v MAJOR="$3" '
    {
      FAMILY = ($3 ~ /OpenJ9/) ? "openj9" : "other"
      split($2, V, ".")
      if (FAMILY == MODE && (MAJOR == "" || V[1] + 0 == MAJOR + 0))
      {
        printf "%03d|%s\n", V[1], $0
      }
    }
  ' "$JAVA_RESULTS" | sort -t"|" -k1,1 -k2,2 -s | cut -d"|" -f2- > "$GROUP_FILE"

  if [ -s "$GROUP_FILE" ]
  then
    echo "$1"
    echo
    make_table "$GROUP_FILE" "$RESULT_HEAD"
    echo
  fi

  rm -f "$GROUP_FILE"
}


# print_tables: one table per VM family. The VM decides which family a row belongs to (what the runtime
# says about itself), not the name in runtimes.list.
print_tables()
{
  group_table "## OpenJ9 VM: IBM Semeru and the Java of HCL Domino" openj9

  # One table per Java version for HotSpot (newest first): the answer follows the version
  for TABLE_MAJOR in $(awk -F"|" '$3 !~ /OpenJ9/ { split($2, V, "."); print V[1] + 0 }' "$JAVA_RESULTS" | sort -nru)
  do
    group_table "## HotSpot VM, Java $TABLE_MAJOR: the OpenJDK of the distributions and Oracle JDK" other "$TABLE_MAJOR"
  done
}


# print_legend: the meaning of the columns and of the words in the cells, as a table (the file must not
# run the lines together into one paragraph)
print_legend()
{
  LEGEND_FILE=$(mktemp)

  cat > "$LEGEND_FILE" <<'LEGEND'
Default hybrid|Not configured; negotiates `X25519MLKEM768` with a server that offers it
Forced hybrid|The same with `-Djdk.tls.namedGroups=X25519MLKEM768`, against a server that accepts only that group
ML-DSA TLS|A verified TLS connection to a server with only an ML-DSA-65 certificate
ML-KEM API|The Java class `javax.crypto.KEM` (Java 21 and later), not TLS
ML-DSA API|The Java class `Signature` with ML-DSA-65, not TLS
LEGEND

  echo "## Legend"
  echo
  make_table "$LEGEND_FILE" "Column|Meaning"
  echo
  echo "\`Yes\` = the test ran and the feature works. \`-\` = the test ran and the feature is not there."
  echo "\`N/A\` = the API does not exist in this Java version."
  echo "Every image was pulled and all its packages were updated before the tests."

  rm -f "$LEGEND_FILE"
}


# write_report: RESULTS.md with the date and time (UTC), the totals and the tables of this run.
# The file is overwritten; git keeps the earlier versions. The totals come from print_summary.
write_report()
{
  if [ "$SUMMARY_FAILED" = "0" ]
  then
    REPORT_TOTAL="All $SUMMARY_PASSED tests passed"
  else
    REPORT_TOTAL="$SUMMARY_PASSED passed, $SUMMARY_FAILED failed"
  fi

  {
    echo "# Java: result of the last run"
    echo
    echo "Run on $(date -u "+%Y-%m-%d %H:%M") UTC. Runtimes: $(echo $IDS)"
    echo
    print_runtime | head -n 1
    echo
    echo "$REPORT_TOTAL"
    echo
    print_tables
    print_legend
    echo
    echo "Produced by \`./run.sh\` (a run of all runtimes); see [README.md](README.md)."
    echo
  } > "$SCRIPT_DIR/RESULTS.md"
}


run_all()
{
  # The test certificates are those of the https lab
  if [ ! -f ../https/tls/mldsa65.key ]
  then
    sh ../https/create_key_cert.sh
    [ -s ../https/tls/mldsa65.crt ] || return 1
  fi

  print_header \
    "Start the test server" \
    "What happens: one NGINX starts on the private Docker network (the same image as the https lab," \
    "with its own configuration). It has three ports: 8443 offers the hybrid group and classic" \
    "groups, 8444 only the hybrid group, 8445 only an ML-DSA-65 certificate. No ports are opened" \
    "on your computer."

  docker rm -f "$SERVER_NAME" > /dev/null 2>&1
  docker run -d --name "$SERVER_NAME" --hostname "$SERVER_NAME" --network pqc-lab \
    -v "$SCRIPT_DIR/nginx.conf:/run/config/nginx/nginx.conf:ro" \
    -v "$SCRIPT_DIR/../https/tls:/tls:ro" \
    "$NGINX_IMAGE"
  verdict ok $? "Start the test server $SERVER_NAME" || return 1
  sleep 3

  docker ps --filter "name=$SERVER_NAME" --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"

  for ID in $IDS
  do
    sh ./check_runtime.sh "$ID"
  done

  print_header "The server's view" \
    "What happens: the log of the test server. Every request line shows the protocol, the" \
    "cipher and the curve (group) the server negotiated, and the port tells which scenario it was." \
    "Errors of nginx itself (a key it cannot read, a crashed worker) are shown first, with the state of the container."
  docker ps -a --filter "name=$SERVER_NAME" --format "table {{.Names}}\t{{.Status}}"
  echo
  echo "nginx errors:"
  docker logs "$SERVER_NAME" 2>&1 | grep -E '\[(emerg|alert|crit|error)\]' | tail -n 20
  echo
  echo "requests:"
  docker logs "$SERVER_NAME" 2>&1 | grep 'port=' | tail -n 60
}

run_with_summary run_all
RC=$?

docker rm -f "$SERVER_NAME" > /dev/null 2>&1

# The table comes last: it is the result to keep
print_header "Results" \
  "What each Java runtime offers: step 1 (hybrid key exchange in TLS, default and forced) and" \
  "step 2 (ML-DSA in TLS), then the Java API (ML-KEM, ML-DSA). The table is Markdown."
if [ -n "$REPORT" ]
then
  # The file is written first and then shown, so the screen is exactly what was saved
  write_report
  cat "$SCRIPT_DIR/RESULTS.md"
  echo "Written: $SCRIPT_DIR/RESULTS.md"
else
  print_tables
  echo "RESULTS.md is written only by a run of all runtimes: ./run.sh"
fi
echo

print_runtime
echo

rm -f "$JAVA_RESULTS"
exit $RC
