#!/bin/sh
# Runs inside the container of one Java runtime (check_runtime.sh starts it).
# Usage: check_in_container.sh "Title" SERVER
# It updates all packages of the container, asks the runtime what it is, connects to the test server with TestTLS.java (four scenarios), and
# runs TestSig.java (ML-DSA) and TestKEM.java (ML-KEM, Java 21 and later). The programs are started
# from their source files: nothing is compiled. The tests run after the update.
#
# Checks:  [ PASSED ] / [ FAILED ] say whether the test itself worked.
# Results: Yes = the feature works, - = the test ran and the feature is not there, N/A = the
#          API does not exist in this Java version.
# LAB_DIR is where the repository is: /pqc in a container, the repository directory when local.sh
# runs this on your own machine (together with SERVER, the ports below, and PKG "none")
LAB_DIR="${LAB_DIR:-/pqc}"
. "$LAB_DIR/lib.sh"
. "$LAB_DIR/testlib.sh"

TITLE="$1"
SERVER="${2:-nginx-java-pqc}"
PKG="$3"
JDK_PACKAGE="$4"
JAVA="${5:-java}"
WORK_DIR="$6"
JAVA_DIR="$LAB_DIR/java"

# The ports of the test server: 8443 hybrid and classic, 8444 hybrid only, 8445 ML-DSA only
PORT_BOTH="${PORT_BOTH:-8443}"
PORT_HYBRID="${PORT_HYBRID:-8444}"
PORT_MLDSA="${PORT_MLDSA:-8445}"

# The Java of Domino runs from the data directory (and as the user notes, which the Domino container does itself)
if [ -n "$WORK_DIR" ]
then
  cd "$WORK_DIR" || exit 1

  # The Domino java wrapper stops without a notes.ini ("Could not find 'notes.ini'"). The container
  # was started without the Domino entrypoint, which would deploy the data directory, so a minimal
  # file is made in this throwaway container. An existing notes.ini is never touched.
  if [ ! -f notes.ini ]
  then
    printf '[Notes]\nDirectory=%s\n' "$WORK_DIR" > notes.ini
    echo "No notes.ini in $WORK_DIR: a minimal one was created for the Java tests (it is removed with the container)."
  fi
fi
TLS_DIR="$LAB_DIR/https/tls"
OUT=$(mktemp)
DBG=$(mktemp)


# mark YES|NO|NA|ERROR: the word for the table
mark()
{
  case "$1" in
    YES) echo "Yes" ;;
    NO)  echo "-" ;;
    NA)  echo "N/A" ;;
    *)   echo "ERROR" ;;
  esac
}


# prop NAME: a Java system property of this runtime
prop()
{
  "$JAVA" -XshowSettings:properties -version 2>&1 | sed -n "s/^ *$1 = //p" | head -n 1
}


# update_packages: updates all packages of the container with the package manager it has
update_packages()
{
  if command -v apt-get > /dev/null 2>&1
  then
    apt-get update && apt-get -y upgrade
  elif command -v microdnf > /dev/null 2>&1
  then
    microdnf -y update
  elif command -v dnf > /dev/null 2>&1
  then
    dnf -y update
  elif command -v yum > /dev/null 2>&1
  then
    yum -y update
  elif command -v tdnf > /dev/null 2>&1
  then
    tdnf -y update
  elif command -v zypper > /dev/null 2>&1
  then
    zypper --non-interactive update
  elif command -v apk > /dev/null 2>&1
  then
    apk update && apk upgrade
  else
    echo "No known package manager in this container."
    return 1
  fi
}


# install_jdk: the OpenJDK package of the distribution (the image of a distribution has no Java)
install_jdk()
{
  case "$PKG" in
    apt)    DEBIAN_FRONTEND=noninteractive apt-get install -y "$JDK_PACKAGE" ;;
    dnf)    dnf install -y "$JDK_PACKAGE" ;;
    tdnf)   tdnf install -y "$JDK_PACKAGE" ;;
    zypper) zypper --non-interactive install "$JDK_PACKAGE" ;;
    apk)    apk add --no-cache "$JDK_PACKAGE" ;;
    *)      echo "Unknown package manager: $PKG"; return 1 ;;
  esac
}


# run_tls SCENARIO PORT TRUSTFILE [java options]: one TestTLS run in its own JVM; sets RESULT
run_tls()
{
  TLS_SCENARIO="$1"
  TLS_PORT="$2"
  TLS_TRUST="$3"
  shift 3

  "$JAVA" "$@" -Djavax.net.debug=ssl:handshake "$JAVA_DIR/TestTLS.java" "$TLS_SCENARIO" "$SERVER" "$TLS_PORT" "$TLS_TRUST" > "$OUT" 2> "$DBG"
  cat "$OUT"

  RESULT=$(sed -n 's/^RESULT=//p' "$OUT")
  [ -z "$RESULT" ] && RESULT="ERROR"

  # What the client reports about its own groups, from the JSSE debug output
  grep -i -m 3 'named group\|supported_groups' "$DBG" | sed 's/^/client log: /'

  # The ML-DSA scenario: did the client offer an ML-DSA signature scheme, and what did the server answer?
  if [ "$TLS_SCENARIO" = "mldsa" ]
  then
    echo "client log: the signature schemes the client offered:"
    sed -n '/"signature_algorithms/,/\]/p' "$DBG" | head -n 30
    echo "client log: alerts and failures:"
    grep -i -m 5 'fatal alert\|no suitable\|handshake_failure\|no supported' "$DBG"
  fi

  # An answer of the runtime (Yes or -) is a result and needs no trace. Only a test error shows the end of the client log
  if [ "$RESULT" = "ERROR" ]
  then
    echo "The end of the client log:"
    tail -n 40 "$DBG"
  fi
}


# run_api PROGRAM: ML-DSA or ML-KEM test; sets RESULT
run_api()
{
  "$JAVA" "$JAVA_DIR/$1" > "$OUT" 2> "$DBG"
  cat "$OUT"

  RESULT=$(sed -n 's/^RESULT=//p' "$OUT")
  [ -z "$RESULT" ] && RESULT="ERROR"

  if [ "$RESULT" = "ERROR" ]
  then
    echo "The end of the error output:"
    tail -n 40 "$DBG"
  fi
}


print_header "$TITLE, update all packages" \
  "What happens: all packages of the container are updated with its package manager, the way an" \
  "administrator would patch the system. Everything below is measured after the update."

if [ "$PKG" = "none" ]
then
  echo "No package update: this runtime comes with its product (the image is the update)."
else
  update_packages
  verdict ok $? "$TITLE: all packages updated"
fi

# A distribution image has no Java: the OpenJDK package of the distribution is installed after the update
if [ -n "$JDK_PACKAGE" ]
then
  echo
  echo "Install the OpenJDK package of the distribution: $JDK_PACKAGE"
  install_jdk
  verdict ok $? "$TITLE: $JDK_PACKAGE installed" || exit 1
fi

print_header "$TITLE, the runtime" \
  "What happens: the runtime says what it is. The Java version is a number; vendors differ in" \
  "the JVM and in the crypto providers they ship, so these are recorded as well."

"$JAVA" -version 2>&1
verdict ok $? "$TITLE: java answers"

JAVA_VERSION=$(prop java.runtime.version)
JAVA_MAJOR=$(prop java.specification.version)
JVM_NAME=$(prop java.vm.name)

echo
echo "vendor   : $(prop java.vendor)"
echo "version  : $JAVA_VERSION"
echo "JVM      : $JVM_NAME"
echo "system   : $(prop os.name) $(prop os.arch)"

print_header "$TITLE, TLS handshakes with $SERVER" \
  "What happens: TestTLS.java connects to the test server (NGINX) with the standard Java TLS" \
  "classes. Certificate and host name are verified every time. The server reports the group it" \
  "negotiated, so the answer is not only the client's word. Every scenario runs in its own JVM."

echo "1. Classic baseline: ECDSA certificate, no special settings"
run_tls baseline "$PORT_BOTH" "$TLS_DIR/ecdsa384.crt"
verdict ok $([ "$RESULT" = "YES" ] && echo 0 || echo 1) "$TITLE: classic TLS 1.3 baseline works"

echo
echo "2. Default hybrid: the server offers both, the runtime is not configured"
run_tls hybrid-default "$PORT_BOTH" "$TLS_DIR/ecdsa384.crt"
HYBRID_DEFAULT="$RESULT"
verdict ok $([ "$RESULT" = "ERROR" ] && echo 1 || echo 0) "$TITLE: default hybrid test ran"

echo
echo "3. Forced hybrid: -Djdk.tls.namedGroups=X25519MLKEM768, the server accepts only the hybrid group"
run_tls hybrid-forced "$PORT_HYBRID" "$TLS_DIR/ecdsa384.crt" -Djdk.tls.namedGroups=X25519MLKEM768
HYBRID_FORCED="$RESULT"
verdict ok $([ "$RESULT" = "ERROR" ] && echo 1 || echo 0) "$TITLE: forced hybrid test ran"

echo
echo "4. ML-DSA: the server has only an ML-DSA-65 certificate"
run_tls mldsa "$PORT_MLDSA" "$TLS_DIR/mldsa65.crt"
MLDSA_TLS="$RESULT"
verdict ok $([ "$RESULT" = "ERROR" ] && echo 1 || echo 0) "$TITLE: ML-DSA TLS test ran"

print_header "$TITLE, the crypto API" \
  "What happens: TestSig.java signs a message with ML-DSA-65 and checks the signature, and" \
  "TestKEM.java does a key encapsulation with ML-KEM-768. This is the Java API, not TLS. No keys" \
  "or secrets are printed. The KEM API exists from Java 21."

echo "ML-DSA-65 signature"
run_api TestSig.java
SIG_API="$RESULT"
verdict ok $([ "$RESULT" = "ERROR" ] && echo 1 || echo 0) "$TITLE: ML-DSA API test ran"

echo
echo "ML-KEM-768 key encapsulation"

if [ "${JAVA_MAJOR:-0}" -ge 21 ]
then
  run_api TestKEM.java
  KEM_API="$RESULT"
  verdict ok $([ "$RESULT" = "ERROR" ] && echo 1 || echo 0) "$TITLE: ML-KEM API test ran"
else
  echo "Not applicable: javax.crypto.KEM needs Java 21 (this is Java $JAVA_MAJOR)."
  KEM_API="NA"
fi

rm -f "$OUT" "$DBG"

# The line for the table of run.sh
echo
echo "  result : $TITLE | $JAVA_VERSION | $JVM_NAME | $(mark $HYBRID_DEFAULT) | $(mark $HYBRID_FORCED) | $(mark $MLDSA_TLS) | $(mark $KEM_API) | $(mark $SIG_API)"

