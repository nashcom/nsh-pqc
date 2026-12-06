#!/bin/sh
# Runs INSIDE the container of one distribution; java_packages.sh mounts the repository at /pqc.
# It asks the package manager which OpenJDK packages (17, 21, 25) the distribution offers, with the
# exact version, and installs no Java. Only the package metadata is refreshed.
# Arguments: 1 = package manager (apt, dnf, tdnf, zypper, apk), 2 = title of the distribution.
# The last line is read by java_packages.sh:   java : Title | OpenJDK 17 | OpenJDK 21 | OpenJDK 25
# An empty answer is "-" (no such package), a failed query is "ERROR".

PKG="$1"
TITLE="$2"

# print_header, verdict
. /pqc/lib.sh
. /pqc/testlib.sh

cd /tmp || exit 1

CANDIDATES=/tmp/candidates.txt


# run_quiet command...: prints the command, hides its output, shows it only if the command fails
run_quiet()
{
  echo "+ $*"
  QUIET_OUT=$("$@" 2>&1)
  QUIET_RC=$?
  if [ "$QUIET_RC" != "0" ]
  then
    echo "$QUIET_OUT" | tail -n 15
    echo "exit code: $QUIET_RC"
  fi
  return $QUIET_RC
}


# refresh_metadata: the package lists of the distribution, as they are today. Nothing is installed.
refresh_metadata()
{
  case "$PKG" in
    apt)    run_quiet apt-get update ;;
    dnf)    run_quiet dnf makecache ;;
    tdnf)   run_quiet tdnf makecache ;;
    zypper) run_quiet zypper --non-interactive refresh ;;
    apk)    run_quiet apk update ;;
    *)      echo "Unknown package manager: $PKG"; return 1 ;;
  esac
}


# list_packages: all packages with openjdk or corretto in the name, one per line as name|version, into
# the file CANDIDATES. The exit code is the one of the query itself.
list_packages()
{
  case "$PKG" in
    apt)
      apt-cache search --names-only 'openjdk|corretto' | cut -d' ' -f1 > names.txt
      RC=$?
      while read -r NAME
      do
        VERSION=$(apt-cache policy "$NAME" | sed -n 's/^ *Candidate: //p')
        [ "$VERSION" = "(none)" ] && VERSION=""
        echo "$NAME|$VERSION"
      done < names.txt > "$CANDIDATES"
      ;;
    dnf)
      dnf -q repoquery --queryformat '%{name}|%{version}-%{release}\n' --latest-limit 1 '*openjdk*' '*corretto*' > "$CANDIDATES"
      RC=$?
      ;;
    tdnf)
      tdnf list available > list.txt
      RC=$?
      # grep -e twice: the toybox grep of the Photon image does not know \| in a pattern
      grep -i -e openjdk -e corretto list.txt | sed -n 's/^\([^ ]*\)  *\([^ ]*\).*/\1|\2/p' | sed 's/\.[a-z0-9_]*|/|/' > "$CANDIDATES"
      ;;
    zypper)
      zypper --non-interactive --quiet search -s -t package '*openjdk*' '*corretto*' > list.txt
      RC=$?
      # One line per version and repository (base and update repository), in no useful order: sorted by name
      # and then by version, so that the last line of a package is its newest version
      sed -n 's/^[^|]*| *\([^ |]*\) *| *package *| *\([^ |]*\) *|.*/\1|\2/p' list.txt | sort -t'|' -k1,1 -k2,2V > "$CANDIDATES"
      ;;
    apk)
      apk search -v '*openjdk*' '*corretto*' > list.txt
      RC=$?
      # apk search -v prints "name-version - description": the description is cut off first
      sed 's/ - .*$//' list.txt | sed -n 's/^\(.*[a-z0-9]\)-\([0-9][0-9._a-z]*-r[0-9][0-9]*\)$/\1|\2/p' > "$CANDIDATES"
      ;;
  esac

  return $RC
}


# pick MAJOR: the version of the best package for this Java version, from CANDIDATES, or nothing.
# The number must stand alone in the name (openjdk-21, java-21-openjdk, openjdk21-jdk). Packages for
# documentation, demos, sources, debugging and add-ons (maven, crac and so on) are left out. A headless
# JDK package counts most, then a headless package, then a JDK, then anything else.
pick()
{
  PICK_BEST=""
  PICK_NAME=""
  PICK_SCORE=0

  while IFS='|' read -r NAME VERSION
  do
    [ -z "$VERSION" ] && continue

    case "$NAME" in
      *[!0-9]"$1"|*[!0-9]"$1"[!0-9]*) ;;
      *) continue ;;
    esac

    case "$NAME" in
      *doc*|*demo*|*src*|*source*|*debug*|*dbg*|*jmods*|*static*|*zip*|*sample*) continue ;;
      *crac*|*maven*|ant-*|*jenkins*|*portable*|*adapter*|*zero*|*testsupport*|*mandrel*) continue ;;
      *wildfly*|*tomcat*|*oci-entrypoint*|*default-j*|*jre-base*) continue ;;
    esac

    case "$NAME" in
      *jdk*headless*)  SCORE=4 ;;
      *headless*)      SCORE=3 ;;
      *jdk*|*devel*)   SCORE=2 ;;
      *)               SCORE=1 ;;
    esac

    # The lists are in ascending order: on a tie the later line (the newer version) wins
    if [ "$SCORE" -ge "$PICK_SCORE" ]
    then
      PICK_SCORE=$SCORE
      PICK_BEST="$VERSION"
      PICK_NAME="$NAME"
    fi
  done < "$CANDIDATES"
}


print_header "$TITLE, OpenJDK packages" \
  "What happens: the package lists of the distribution are refreshed and asked for OpenJDK" \
  "17, 21 and 25 (and Amazon Corretto). Nothing is installed. A package that is listed is" \
  "available in the configured repositories; that is not a statement about its features."

# The package manager may need a tool that a minimal image does not have (the lists are read with sed and grep)
for TOOL in sed grep cut
do
  command -v $TOOL > /dev/null 2>&1 || echo "Missing tool in this image: $TOOL"
done

refresh_metadata
verdict ok $? "$TITLE: the package lists were refreshed" || echo "  java : $TITLE | ERROR | ERROR | ERROR"

list_packages
LIST_RC=$?
verdict ok $LIST_RC "$TITLE: the package query ran"

echo
echo "All packages found, as name | version:"
sort "$CANDIDATES" | sed 's/|/ | /' | head -n 80
echo

LINE="  java : $TITLE"

for MAJOR in 17 21 25
do
  pick $MAJOR

  if [ "$LIST_RC" != "0" ]
  then
    CELL="ERROR"
  elif [ -z "$PICK_BEST" ]
  then
    CELL="-"
    echo "OpenJDK $MAJOR: no package"
  else
    CELL="$PICK_BEST"
    echo "OpenJDK $MAJOR: $PICK_NAME $PICK_BEST"
  fi

  LINE="$LINE | $CELL"
done

echo
echo "$LINE"

