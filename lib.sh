#!/bin/sh
# Shared helper functions of all labs. Sourced by the env.sh of each area, setup.sh and about.sh.
# Nothing runs when it is sourced.

# Git Bash on Windows rewrites arguments that look like Unix paths (such as /keys/id_ed25519) before
# Docker sees them. This switches that off; it has no effect on Linux, macOS or WSL.
export MSYS_NO_PATHCONV=1
export MSYS2_ARG_CONV_EXCL="*"


# Prints a short header: empty line, line, title, line, empty line (80 columns).
# More arguments are the description, one line each, followed by an empty line, a short "---"
# and an empty line. Usage: print_header "Title" ["description line" ...]
print_header()
{
  local LINE TITLE COUNT
  # No external tool here: a minimal container image may not have tr or sed yet
  LINE=""
  COUNT=0
  while [ "$COUNT" -lt 80 ]
  do
    LINE="$LINE-"
    COUNT=$((COUNT + 1))
  done
  TITLE="$1"
  shift

  echo
  echo "$LINE"
  echo "$TITLE"
  echo "$LINE"
  echo

  if [ $# -gt 0 ]
  then
    for TEXT in "$@"
    do
      echo "$TEXT"
    done
    echo
    echo "---"
    echo
  fi
}


# The network "pqc-lab" is shared by all areas, so it is created once outside the compose
# projects (external in compose.yml). Creating it is safe to repeat.
ensure_network()
{
  if ! docker network inspect pqc-lab > /dev/null 2>&1
  then
    docker network create pqc-lab > /dev/null && print_header "Create the Docker network pqc-lab" "All labs share this private network. It is only created once."
  fi
}


# Stops with a message if the OpenSSL on the host is older than 3.5 (ML-KEM, ML-DSA)
check_host_openssl()
{
  local V MAJOR REST MINOR

  V=$(openssl version 2>/dev/null | awk '{print $2}')

  if [ -z "$V" ]
  then
    echo "openssl not found on the host. Install OpenSSL 3.5 or later or use RUN_MODE=container" >&2
    exit 1
  fi

  MAJOR="${V%%.*}"
  REST="${V#*.}"
  MINOR="${REST%%.*}"

  if [ "$MAJOR" -lt 3 ] || { [ "$MAJOR" -eq 3 ] && [ "$MINOR" -lt 5 ]; }
  then
    echo "Host OpenSSL is $V, ML-DSA and ML-KEM need 3.5 or later. Use RUN_MODE=container" >&2
    exit 1
  fi
}


# make_table FILE "Head 1|Head 2|...": the lines of the file (columns separated by |) as an aligned Markdown table
make_table()
{
  awk -F"|" -v HEAD="$2" '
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
    BEGIN { C = split(HEAD, H, "|"); for (I = 1; I <= C; I++) W[I] = length(H[I]) }
    { for (I = 1; I <= C; I++) { R[NR, I] = $I; if (length($I) > W[I]) W[I] = length($I) } }
    END {
      LINE = "|"
      SEP = "|"
      for (I = 1; I <= C; I++) { LINE = LINE " " pad(H[I], W[I]) " |"; SEP = SEP ":" dashes(W[I] + 1) "|" }
      print LINE
      print SEP
      for (N = 1; N <= NR; N++)
      {
        LINE = "|"
        for (I = 1; I <= C; I++) LINE = LINE " " pad(R[N, I], W[I]) " |"
        print LINE
      }
    }
  ' "$1"
}



# print_runtime [SECONDS]: "Completed in 1 hour, 12 minutes and 5 seconds" and an empty line (the standard routine
# of the Nash!Com images). Without an argument it uses the bash variable $SECONDS: only for scripts that run under bash
# (the run.sh scripts, started as ./run.sh). A script under plain sh (dash has no SECONDS) passes the seconds as an argument.
print_runtime()
{
  local total hours minutes seconds h m s

  total="${1:-$SECONDS}"
  hours=$((total / 3600))
  seconds=$((total % 3600))
  minutes=$((seconds / 60))
  seconds=$((seconds % 60))
  h=""; m=""; s=""
  if [ ! $hours = "1" ] ; then h="s"; fi
  if [ ! $minutes = "1" ] ; then m="s"; fi
  if [ ! $seconds = "1" ] ; then s="s"; fi
  if [ ! $hours = 0 ] ; then echo "Completed in $hours hour$h, $minutes minute$m and $seconds second$s"
  elif [ ! $minutes = 0 ] ; then echo "Completed in $minutes minute$m and $seconds second$s"
  else echo "Completed in $seconds second$s"; fi
  echo
}
