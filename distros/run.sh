#!/bin/bash
# Distributions lab: which OpenSSL and OpenSSH do the distributions ship, and what do they offer?
# Usage: run.sh              all distributions; writes RESULTS.md (date and time, totals, table)
#        run.sh ID [ID ...]  only these (ids: see env.sh); RESULTS.md is not touched, because
#                            a table with a few rows would replace the full one
# At the end a summary lists the result of every check (see testlib.sh).
. "$(dirname "$0")/env.sh"

# Only a run of all distributions writes the report. DISTROS in the environment selects a subset.
REPORT=""
[ -z "$*" ] && [ -z "$DISTROS" ] && REPORT="1"

IDS="$*"
[ -z "$IDS" ] && IDS="${DISTROS:-$(distro_ids | tr '\n' ' ')}"

DISTROS_VERSIONS=$(mktemp)
export DISTROS_VERSIONS

# versions_table: the collected versions as an aligned Markdown table
versions_table()
{
  awk -F"|" '
    function pad(S, N)
    {
      while (length(S) < N) S = S " "
      return S
    }
    function dashes(N,   S)
    {
      S = ""
      while (length(S) < N) S = S "-"
      return S
    }
    BEGIN { split("Distribution|OpenSSL|OpenSSH|libc|Step 1 TLS|Step 1 SSH|Step 2 TLS|Step 2 SSH|curl|Step 1 curl", H, "|"); for (I = 1; I <= 10; I++) W[I] = length(H[I]) }
    { for (I = 1; I <= 10; I++) { R[NR, I] = $I; if (length($I) > W[I]) W[I] = length($I) } }
    END {
      LINE = "|"
      SEP = "|"
      for (I = 1; I <= 10; I++) { LINE = LINE " " pad(H[I], W[I]) " |"; SEP = SEP ":" dashes(W[I] + 1) "|" }
      print LINE
      print SEP
      for (N = 1; N <= NR; N++)
      {
        LINE = "|"
        for (I = 1; I <= 10; I++) LINE = LINE " " pad(R[N, I], W[I]) " |"
        print LINE
      }
    }
  ' "$DISTROS_VERSIONS"
}


# print_legend: the meaning of the columns, as a table (lines without a blank line between them would
# run together into one paragraph in Markdown)
print_legend()
{
  LEGEND_FILE=$(mktemp)

  cat > "$LEGEND_FILE" <<'LEGEND'
Distribution|The name the system gives itself, after updating all packages
OpenSSL, OpenSSH|The versions of the packages of the distribution
libc|The C library (information, not a check)
Step 1 TLS|A TLS handshake on localhost negotiates the hybrid group `X25519MLKEM768`
Step 1 SSH|OpenSSH offers the key exchange `mlkem768x25519-sha256`
Step 2 TLS|A TLS handshake on localhost works with an ML-DSA-65 certificate
Step 2 SSH|OpenSSH has ML-DSA key types
curl|The version of curl and the TLS library it reports
Step 1 curl|`curl --curves X25519MLKEM768` completes a handshake with a server that accepts only that group
LEGEND

  echo "## Legend"
  echo
  make_table "$LEGEND_FILE" "Column|Meaning"
  echo
  echo "\`Yes\` = the test ran and the feature works. \`-\` = the test ran and the feature is not there."
  echo "\`N/A\` = the test could not be made (curl is not installed in the image)."

  rm -f "$LEGEND_FILE"
}


# write_report: RESULTS.md with the date and time (UTC), the totals and the table of this run.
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
    echo "# Distributions: result of the last run"
    echo
    echo "Run on $(date -u "+%Y-%m-%d %H:%M") UTC. Distributions: $(echo $IDS)"
    echo
    print_runtime | head -n 1
    echo
    echo "$REPORT_TOTAL"
    echo
    versions_table
    echo
    print_legend
    echo
    echo "Produced by \`./run.sh\` (a run of all distributions); see [README.md](README.md)."
    echo
  } > "$SCRIPT_DIR/RESULTS.md"
}


run_all()
{
  for ID in $IDS
  do
    sh ./check_distro.sh "$ID"
  done
}

run_with_summary run_all
RC=$?

# The table comes last: it is the result to keep
print_header "Versions" \
  "OpenSSL and OpenSSH after updating all packages, with the name the system gives itself." \
  "The last three columns are what they offer: step 1 (TLS and SSH key exchange) and step 2" \
  "(ML-DSA keys in SSH). The table is Markdown: it can be pasted into the README."
if [ -n "$REPORT" ]
then
  # The file is written first and then shown, so the screen is exactly what was saved
  write_report
  cat "$SCRIPT_DIR/RESULTS.md"
  echo "Written: $SCRIPT_DIR/RESULTS.md"
else
  versions_table
  echo
  echo "RESULTS.md is written only by a run of all distributions: ./run.sh"
fi
echo

print_runtime
echo

rm -f "$DISTROS_VERSIONS"
exit $RC
