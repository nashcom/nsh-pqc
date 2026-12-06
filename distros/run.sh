#!/bin/sh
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
    BEGIN { split("Distribution|OpenSSL|OpenSSH|libc|Step 1 TLS|Step 1 SSH|Step 2 TLS|Step 2 SSH", H, "|"); for (I = 1; I <= 8; I++) W[I] = length(H[I]) }
    { for (I = 1; I <= 8; I++) { R[NR, I] = $I; if (length($I) > W[I]) W[I] = length($I) } }
    END {
      LINE = "|"
      SEP = "|"
      for (I = 1; I <= 8; I++) { LINE = LINE " " pad(H[I], W[I]) " |"; SEP = SEP ":" dashes(W[I] + 1) "|" }
      print LINE
      print SEP
      for (N = 1; N <= NR; N++)
      {
        LINE = "|"
        for (I = 1; I <= 8; I++) LINE = LINE " " pad(R[N, I], W[I]) " |"
        print LINE
      }
    }
  ' "$DISTROS_VERSIONS"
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
    echo "$REPORT_TOTAL"
    echo
    versions_table
    echo
    echo "OpenSSL and OpenSSH after updating all packages, with the name the system gives itself."
    echo "Step 1 is the hybrid key exchange in TLS and in SSH, step 2 ML-DSA in TLS and in SSH."
    echo "Yes = the test ran and the feature works, - = the test ran and the feature is not there."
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

rm -f "$DISTROS_VERSIONS"
exit $RC
