#!/bin/sh
# testlib.sh: small helpers to run checks and report their results. Source it; nothing here is
# specific to this repository, so the file can be copied to other directories as it is.
#
# Every check prints one line:  [ PASSED ] name   or   [ FAILED ] name
#
#   verdict ok|fail EXIT_CODE "name"   report a result you already have
#   check_ok   "name" command...       run a command that has to work
#   check_fail "name" command...       run a command that has to fail (a refusal is PASSED)
#   check_grep "name" FILE PATTERN     PASSED if the pattern is in the file
#   run_with_summary function          run a function, collect all result lines, print a summary
#   print_summary LOGFILE              the result lines of a log and their count
#   function_source name...            the source of functions, to send them into a container
#
# A known limit of a version (for example "openssl cms cannot encrypt to ML-KEM") is a check_fail:
# PASSED while the limit exists, FAILED on the day it is gone, as a reminder to update the docs.
#
# Needs: print_header "Title" "text"... (for the summary), and the variable
# TESTLIB_FUNCTION_FILES with the files that function_source reads (space separated).


# verdict ok|fail EXIT_CODE "name": prints the result of one check as one line.
#   ok     the command was expected to work: exit code 0 is PASSED, anything else FAILED
#   fail   the command was expected to fail: a non-zero exit code is PASSED (the lab behaved
#          as it should), 0 is FAILED
# The exit code of verdict is 0 for PASSED and 1 for FAILED, so a setup step can stop on it.
verdict()
{
  VERDICT_MODE="$1"
  VERDICT_RC="$2"
  shift 2

  case "$VERDICT_MODE" in
    ok)    [ "$VERDICT_RC" = "0" ] && VERDICT_TAG="PASSED" || VERDICT_TAG="FAILED" ;;
    fail)  [ "$VERDICT_RC" != "0" ] && VERDICT_TAG="PASSED" || VERDICT_TAG="FAILED" ;;
    *)     VERDICT_TAG="FAILED" ;;
  esac

  echo
  echo "[ $VERDICT_TAG ] $*"

  [ "$VERDICT_TAG" = "PASSED" ]
}


# check_ok "name" command...: runs the command (its output is shown) and reports the result
check_ok()
{
  CHECK_NAME="$1"
  shift
  "$@"
  verdict ok $? "$CHECK_NAME"
}


# check_fail "name" command...: runs a command that has to fail and reports the result
check_fail()
{
  CHECK_NAME="$1"
  shift
  "$@"
  verdict fail $? "$CHECK_NAME"
}


# check_grep "name" FILE PATTERN: PASSED if the pattern (fixed text) is in the file
check_grep()
{
  grep -qF -- "$3" "$2"
  verdict ok $? "$1"
}


# print_summary LOGFILE: the result lines of a run and their count; exit code 1 if any FAILED
print_summary()
{
  SUMMARY_PASSED=$(grep -c '^\[ PASSED \]' "$1")
  SUMMARY_FAILED=$(grep -c '^\[ FAILED \]' "$1")

  print_header "Summary"

  grep -E '^\[ (PASSED|FAILED) \]' "$1"

  echo
  if [ "$SUMMARY_FAILED" = "0" ]
  then
    echo "All $SUMMARY_PASSED tests passed"
  else
    echo "$SUMMARY_PASSED passed, $SUMMARY_FAILED failed"
  fi
  echo

  [ "$SUMMARY_FAILED" = "0" ]
}


# run_with_summary function [arguments]: runs the function, shows its output, then the summary.
# The exit code is 1 if any check FAILED (a function that stops early reports a FAILED check itself).
run_with_summary()
{
  # docker compose needs a console for its fancy progress display; the output goes through tee here
  export COMPOSE_PROGRESS=plain
  SUMMARY_LOG=$(mktemp)
  "$@" | tee "$SUMMARY_LOG"
  print_summary "$SUMMARY_LOG"
  SUMMARY_RC=$?
  rm -f "$SUMMARY_LOG"
  return $SUMMARY_RC
}


# function_source name...: prints the source of the named functions, found in the files of
# TESTLIB_FUNCTION_FILES. A container has no copy of these files, so a script sends the functions
# it needs along:  docker run ... sh -c "$(function_source print_header verdict)
# <the commands>"
function_source()
{
  for FUNCTION_NAME in "$@"
  do
    sed -n "/^${FUNCTION_NAME}()/,/^}/p" $TESTLIB_FUNCTION_FILES
  done
}
