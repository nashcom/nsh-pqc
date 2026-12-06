#!/bin/sh
# Sourced by all scripts: works from any directory.
# The list of distributions is in distros.list.
# Set DISTROS in .env or the environment to a list of ids to test fewer (default: all).

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

# print_header
. "$SCRIPT_DIR/../lib.sh"

# verdict, check_grep, run_with_summary, function_source
TESTLIB_FUNCTION_FILES="$SCRIPT_DIR/../lib.sh $SCRIPT_DIR/../testlib.sh"
. "$SCRIPT_DIR/../testlib.sh"

cd "$SCRIPT_DIR" || exit 1

if [ -f .env ]
then
  set -a
  . ./.env
  set +a
fi

# The distributions are in distros.list (id|title|image|package manager), one per line.
# Comment lines and empty lines are left out.
DISTRO_LIST=$(grep -v '^#' "$SCRIPT_DIR/distros.list" | grep -v '^$')

# distro_ids: the ids of all distributions, one per line
distro_ids()
{
  echo "$DISTRO_LIST" | cut -d'|' -f1
}

# distro_line id: the line of one distribution; exit code 1 if the id is not known
distro_line()
{
  echo "$DISTRO_LIST" | grep "^$1|"
}

