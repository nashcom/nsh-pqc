#!/bin/sh
# Runs INSIDE the container of one distribution; check_distro.sh mounts the repository at /pqc.
# It installs the OpenSSL and OpenSSH client packages, checks what they offer, updates all packages
# and checks again. Nothing here is run on the host.
# Arguments: 1 = package manager (apt, dnf, tdnf, zypper, apk), 2 = title of the distribution.

PKG="$1"
TITLE="$2"

# print_header, verdict, check_grep, print_summary
. /pqc/lib.sh
. /pqc/testlib.sh

cd /tmp || exit 1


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


# base_packages: the packages for standard tools that a minimal image does not have, so that the
# checks never fail for a missing tr, awk, sed or grep. Only what is missing is installed.
base_packages()
{
  BASE_PKGS=""

  for TOOL in tr cut sort tail head wc sleep
  do
    if ! command -v $TOOL > /dev/null 2>&1
    then
      BASE_PKGS="$BASE_PKGS coreutils"
      break
    fi
  done

  command -v awk  > /dev/null 2>&1 || BASE_PKGS="$BASE_PKGS gawk"
  command -v sed  > /dev/null 2>&1 || BASE_PKGS="$BASE_PKGS sed"
  command -v grep > /dev/null 2>&1 || BASE_PKGS="$BASE_PKGS grep"

  echo "$BASE_PKGS"
}


# install_tools: the OpenSSL and OpenSSH client packages of the distribution, and the base tools
# that are missing (EXTRA is split into words on purpose)
install_tools()
{
  EXTRA=$(base_packages)

  case "$PKG" in
    apt)
      export DEBIAN_FRONTEND=noninteractive
      run_quiet apt-get update && run_quiet apt-get install -y openssh-client openssl $EXTRA
      ;;
    dnf)
      run_quiet dnf install -y openssh-clients openssl $EXTRA
      ;;
    tdnf)
      run_quiet tdnf install -y openssh-clients openssl $EXTRA
      ;;
    zypper)
      run_quiet zypper --non-interactive install openssh-clients openssl $EXTRA || run_quiet zypper --non-interactive install openssh-clients openssl-3 $EXTRA
      ;;
    apk)
      run_quiet apk add --no-cache openssh-client openssl $EXTRA
      ;;
    *)
      echo "Unknown package manager: $PKG"
      return 1
      ;;
  esac
}


# update_all: all packages of the image to the current versions of the distribution
update_all()
{
  case "$PKG" in
    apt)    run_quiet apt-get update && run_quiet apt-get upgrade -y ;;
    dnf)    run_quiet dnf upgrade -y ;;
    tdnf)   run_quiet tdnf update -y ;;
    zypper) run_quiet zypper --non-interactive update ;;
    apk)    run_quiet apk upgrade ;;
    *)      return 1 ;;
  esac
}


# libc_version: the C library as "glibc 2.39" or "musl 1.2.5"; "unknown" if the tools are not there.
# This only reads version texts: no program of the image is run except getconf and ldd.
libc_version()
{
  LIBC_TEXT=""

  if command -v getconf > /dev/null 2>&1
  then
    LIBC_TEXT=$(getconf GNU_LIBC_VERSION 2>/dev/null | head -n 1)
  fi

  if [ -z "$LIBC_TEXT" ] && command -v ldd > /dev/null 2>&1
  then
    LDD_TEXT=$(ldd --version 2>&1)
    case "$LDD_TEXT" in
      *musl*) LIBC_TEXT="musl $(echo "$LDD_TEXT" | grep -i "^Version" | head -n 1 | cut -d" " -f2)" ;;
      *)      LIBC_TEXT="glibc $(echo "$LDD_TEXT" | head -n 1 | sed "s/.* //")" ;;
    esac
  fi

  # Last resort, no tool needed: glibc prints a banner with its version when the library is run
  if [ -z "$LIBC_TEXT" ]
  then
    for LIBC_FILE in /lib64/libc.so.6 /lib/libc.so.6 /usr/lib64/libc.so.6 /usr/lib/libc.so.6 /lib/*-linux-gnu/libc.so.6 /usr/lib/*-linux-gnu/libc.so.6
    do
      if [ -x "$LIBC_FILE" ]
      then
        BANNER=$("$LIBC_FILE" 2>&1 | head -n 1)
        LIBC_NUMBER=$(echo "$BANNER" | sed -n 's/.*version \([0-9][0-9.]*[0-9]\).*/\1/p')
        [ -n "$LIBC_NUMBER" ] && LIBC_TEXT="glibc $LIBC_NUMBER"
        break
      fi
    done
  fi

  [ -z "$LIBC_TEXT" ] && LIBC_TEXT="unknown"
  echo "$LIBC_TEXT"
}


# install_libc_tools: getconf or ldd, if the image has neither, so that the libc version can be read.
# A failure here is not a result: the table then says "unknown".
install_libc_tools()
{
  command -v getconf > /dev/null 2>&1 && return 0
  command -v ldd > /dev/null 2>&1 && return 0

  case "$PKG" in
    apk)    run_quiet apk add --no-cache posix-libc-utils || run_quiet apk add --no-cache musl-utils ;;
    apt)    run_quiet apt-get install -y libc-bin ;;
    dnf)    run_quiet dnf install -y glibc-common ;;
    tdnf)   run_quiet tdnf install -y glibc-tools ;;
    zypper) run_quiet zypper --non-interactive install glibc ;;
  esac

  return 0
}


# tls_client [options]: one TLS 1.3 connection to the test server on localhost, trusting only the
# certificate of the test server. The answer is in client.out; exit code 0 if the handshake worked.
TLS_PORT=18443
tls_client()
{
  printf 'GET / HTTP/1.0\r\n\r\n' | openssl s_client -connect 127.0.0.1:$TLS_PORT -servername localhost \
    -verify_hostname localhost -tls1_3 -CAfile "$TLS_TRUST" -verify_return_error -brief "$@" > client.out 2>&1
}


# start_server cert key groups: openssl s_server on localhost in the background (SERVER_PID).
# The exit code is 1 if the server is gone a moment later, for example when it does not know a group.
start_server()
{
  openssl s_server -accept 127.0.0.1:$TLS_PORT -tls1_3 -groups "$3" -cert "$1" -key "$2" -www > server.log 2>&1 &
  SERVER_PID=$!
  sleep 1
  kill -0 $SERVER_PID 2> /dev/null
}


stop_server()
{
  kill $SERVER_PID 2> /dev/null
  wait $SERVER_PID 2> /dev/null
}


# tls_tests: real handshakes on localhost with throwaway test certificates (nothing leaves the
# container). Sets TLS_KEM (the hybrid group is negotiated) and TLS_DSA (a TLS connection that is
# authenticated with an ML-DSA-65 certificate). The first handshake is a plain classical one: it
# proves that the test server and client work, so a "no" below means the feature is missing.
tls_tests()
{
  TLS_KEM="no"
  TLS_DSA="no"

  print_header "$TITLE, TLS handshakes on localhost" \
    "What happens: openssl s_server and openssl s_client of this container connect to each other." \
    "The certificates are test certificates for localhost, made now and thrown away with the container." \
    "What to look for: the classical handshake works (the test itself is sound), then the hybrid" \
    "group X25519MLKEM768 (step 1), then a certificate with ML-DSA-65 (step 2)."

  SAN="subjectAltName=DNS:localhost,IP:127.0.0.1"

  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out ec.key > /dev/null 2>&1
  openssl req -new -x509 -key ec.key -sha256 -out ec.crt -days 1 -subj "/CN=localhost" -addext "$SAN" > /dev/null 2>&1
  [ -s ec.crt ]
  verdict ok $? "$TITLE, $STAGE: the test certificate (ECDSA P-256) is made"

  # 1. The classical handshake: the test itself works
  TLS_TRUST=ec.crt
  start_server ec.crt ec.key X25519
  SERVER_RC=$?
  verdict ok $SERVER_RC "$TITLE, $STAGE: the test server starts"
  tls_client -groups X25519
  CLASSIC_RC=$?
  cat client.out
  verdict ok $CLASSIC_RC "$TITLE, $STAGE: a classical TLS 1.3 handshake on localhost works"
  stop_server

  # 2. Step 1: the hybrid group. A server that does not know the group does not start: that is a "no"
  if start_server ec.crt ec.key X25519MLKEM768
  then
    tls_client -groups X25519MLKEM768
    cat client.out
    grep -q "Negotiated TLS1.3 group: X25519MLKEM768" client.out && TLS_KEM="yes"
    [ "$TLS_KEM" = "yes" ] || { echo "The server log:"; cat server.log; }
  else
    echo "The test server does not start with the group X25519MLKEM768."
    cat server.log
  fi
  stop_server

  # 3. Step 2: a certificate with ML-DSA-65
  if openssl genpkey -algorithm ML-DSA-65 -out mldsa.key > /dev/null 2>&1 && openssl req -new -x509 -key mldsa.key -out mldsa.crt -days 1 -subj "/CN=localhost" -addext "$SAN" > /dev/null 2>&1
  then
    TLS_TRUST=mldsa.crt
    if start_server mldsa.crt mldsa.key X25519
    then
      tls_client -groups X25519 -sigalgs mldsa65
      cat client.out
      grep -q "Verification: OK" client.out && TLS_DSA="yes"
    else
      echo "The test server does not start with the ML-DSA certificate."
    fi
    stop_server
  else
    echo "OpenSSL cannot make an ML-DSA-65 key or certificate."
  fi

  echo
  echo "Step 1, TLS handshake with X25519MLKEM768: $TLS_KEM"
  echo "Step 2, TLS handshake with an ML-DSA-65 certificate: $TLS_DSA"
}


# pqc_checks stage: asks the tools what they offer.
# The checks (PASSED or FAILED) say whether the question could be asked. The answer itself, what the
# distribution offers, is a result: it goes into the table as yes or no, never into a verdict.
pqc_checks()
{
  STAGE="$1"

  print_header "$TITLE, $STAGE" \
    "What happens: the OpenSSL and OpenSSH of this container are asked what they offer." \
    "What to look for: X25519MLKEM768 (TLS) and mlkem768x25519-sha256 (SSH) are step 1, ML-DSA key" \
    "types in OpenSSH are step 2. The answers are results for the table, not checks: a distribution" \
    "without them is not an error."

  OSSL_VERSION=$(openssl version 2>&1 | cut -d" " -f1-2)
  SSH_VERSION=$(ssh -V 2>&1 | cut -d"," -f1)
  echo "$OSSL_VERSION"
  echo "$SSH_VERSION"

  openssl list -tls-groups > tls.out 2>&1   # older OpenSSL has no such option: not an error
  openssl list -kem-algorithms > kem.out 2>&1
  KEM_RC=$?
  { tr ':' '\n' < tls.out; cat kem.out; } > groups.out
  ssh -Q kex > kex.out 2>&1
  KEX_RC=$?
  ssh -Q key > key.out 2>&1
  KEY_RC=$?

  echo
  echo "OpenSSL, TLS groups and KEMs with ML-KEM:"
  grep -i mlkem groups.out | sort -u || echo "(none)"
  echo
  echo "OpenSSH, key exchanges with ML-KEM:"
  grep -i mlkem kex.out || echo "(none)"
  echo
  echo "OpenSSH, key types with ML-DSA:"
  grep -i mldsa key.out || echo "(none)"

  grep -q mlkem768x25519-sha256 kex.out && SSH_KEM="yes" || SSH_KEM="no"
  grep -qi mldsa key.out && SSH_DSA="yes" || SSH_DSA="no"

  echo
  echo "Step 1, SSH key exchange mlkem768x25519-sha256 in OpenSSH: $SSH_KEM"
  echo "Step 2, ML-DSA key types in OpenSSH: $SSH_DSA"

  verdict ok $KEM_RC "$TITLE, $STAGE: OpenSSL lists its KEMs"
  verdict ok $((KEX_RC + KEY_RC)) "$TITLE, $STAGE: OpenSSH lists its key exchanges and key types"

  tls_tests
}


print_header "$TITLE: install the tools" \
  "What happens: the container image is a fresh, minimal system. The OpenSSL and OpenSSH client" \
  "packages of the distribution are installed, so that the check sees what the distribution ships."

install_tools
verdict ok $? "$TITLE: the OpenSSL and OpenSSH client packages install"

install_libc_tools

# curl is a client of its own: it uses the TLS library it was built with (mostly the OpenSSL of the
# system), so it is asked and tested as well. A system without curl is "N/A" in the table, not an error.
install_curl()
{
  case "$PKG" in
    apt)    run_quiet apt-get install -y curl ;;
    dnf)    run_quiet dnf install -y curl ;;
    tdnf)   run_quiet tdnf install -y curl ;;
    zypper) run_quiet zypper --non-interactive install curl ;;
    apk)    run_quiet apk add --no-cache curl ;;
  esac
}

install_curl

# The tools this script and the helper libraries use
MISSING=""
for TOOL in ssh openssl grep sed awk tr cut sort tail sleep
do
  command -v $TOOL > /dev/null 2>&1 || MISSING="$MISSING $TOOL"
done

if [ -n "$MISSING" ]
then
  verdict ok 1 "$TITLE: all tools are there (missing:$MISSING)"
  exit 1
fi

pqc_checks "installed"

print_header "$TITLE: update all packages" \
  "What happens: every package of the image is updated to the current version of the distribution." \
  "What to look for: a changed version below means the update brings something new."

update_all
verdict ok $? "$TITLE: the packages update"

pqc_checks "updated"

# curl_tests: curl against the same kind of test server on localhost. Sets CURL_NUMBER (version and the
# TLS library it reports) and CURL_KEM (yes, no, na). A classical handshake comes first (a check), then
# --curves X25519MLKEM768 against a server that accepts nothing else (a result).
curl_tests()
{
  CURL_KEM="na"
  CURL_NUMBER="-"

  print_header "$TITLE, curl" \
    "What happens: curl asks which TLS library it was built with and connects to a test server on" \
    "localhost. What to look for: the library (OpenSSL, GnuTLS, wolfSSL, ...) decides whether the hybrid" \
    "group works. curl follows its library; it has no post-quantum code of its own."

  if ! command -v curl > /dev/null 2>&1
  then
    echo "curl is not installed in this container (the package could not be installed)."
    return 0
  fi

  CURL_LINE=$(curl -V 2>&1 | head -n 1)
  echo "$CURL_LINE"
  CURL_VER=$(echo "$CURL_LINE" | sed -n 's/^curl \([^ ]*\).*/\1/p')
  CURL_LIB=$(echo "$CURL_LINE" | sed -n 's/.*libcurl\/[^ ]* \([^ ]*\).*/\1/p')
  CURL_NUMBER="$CURL_VER $CURL_LIB"
  CURL_KEM="no"

  # 1. The classical handshake: the test itself works
  start_server ec.crt ec.key X25519
  verdict ok $? "$TITLE: the curl test server starts"
  curl -sS -o /dev/null --cacert ec.crt --curves X25519 "https://127.0.0.1:$TLS_PORT/" > curl.out 2>&1
  CURL_RC=$?
  cat curl.out
  verdict ok $CURL_RC "$TITLE: curl makes a classical TLS 1.3 handshake on localhost"
  stop_server

  # 2. The hybrid group: a server that only accepts it, curl asked for it
  if start_server ec.crt ec.key X25519MLKEM768
  then
    curl -sS -o /dev/null --cacert ec.crt --curves X25519MLKEM768 "https://127.0.0.1:$TLS_PORT/" > curl.out 2>&1
    [ $? = 0 ] && CURL_KEM="yes"
    cat curl.out
  else
    echo "The test server does not start with the group X25519MLKEM768."
  fi
  stop_server

  echo
  echo "Step 1, curl with X25519MLKEM768: $CURL_KEM"
}

curl_tests

# The name of the distribution as the system itself says it, and the version numbers only
RELEASE=$( . /etc/os-release 2>/dev/null; echo "$PRETTY_NAME" )
[ -z "$RELEASE" ] && RELEASE="$TITLE"
OSSL_NUMBER=$(openssl version 2>&1 | cut -d" " -f2)
SSH_NUMBER=$(ssh -V 2>&1 | cut -d" " -f1 | cut -d"," -f1 | sed 's/^OpenSSH_//')
LIBC=$(libc_version)

# In the table "Yes" says the feature is there, "-" says: tested, and it is not there
mark()
{
  case "$1" in
    yes) echo "Yes" ;;
    na)  echo "N/A" ;;
    *)   echo "-" ;;
  esac
}

print_header "$TITLE: versions"
echo "  after the update : $RELEASE | $OSSL_NUMBER | $SSH_NUMBER | $LIBC | $(mark $TLS_KEM) | $(mark $SSH_KEM) | $(mark $TLS_DSA) | $(mark $SSH_DSA) | $CURL_NUMBER | $(mark $CURL_KEM)"
echo

