#!/bin/sh
# Java lab on your own machine: tests the Java that is installed here (or the one you name), the one
# your application would use. The runtime is not pulled or updated: you measure what you have.
# Usage: local.sh              the java in the PATH (or JAVA_HOME)
#        local.sh -java PATH   a java command or a Java home directory of your choice
#        local.sh down         stop and remove the test server
# Needs: Java 17 or later with the compiler module (a JDK; java File.java must work), and Docker for
# the test server (NGINX, the same as run.sh). The server publishes three ports on 127.0.0.1 only.
# RESULTS.md is never written: this is the result of your machine, not of the lab.
. "$(dirname "$0")/env.sh"

RUN_START=$(date +%s)
LOCAL_SERVER="nginx-java-local-pqc"
LOCAL_PORT_BOTH="${LOCAL_PORT_BOTH:-38443}"
LOCAL_PORT_HYBRID="${LOCAL_PORT_HYBRID:-38444}"
LOCAL_PORT_MLDSA="${LOCAL_PORT_MLDSA:-38445}"

if [ "$1" = "down" ]
then
  print_header "Stop the test server"
  docker rm -f "$LOCAL_SERVER"
  exit $?
fi

JAVA_CMD=""

if [ "$1" = "-java" ]
then
  JAVA_CMD="$2"
  if [ -z "$JAVA_CMD" ]
  then
    echo "-java needs a java command or a Java home directory."
    exit 1
  fi
  # A directory is a Java home
  [ -d "$JAVA_CMD" ] && JAVA_CMD="$JAVA_CMD/bin/java"
elif [ -n "$JAVA_HOME" ] && [ -x "$JAVA_HOME/bin/java" ]
then
  JAVA_CMD="$JAVA_HOME/bin/java"
else
  JAVA_CMD="java"
fi

LOCAL_RESULT=$(mktemp)
RESULT_HEAD="Runtime|Java|JVM|Default hybrid|Forced hybrid|ML-DSA TLS|ML-KEM API|ML-DSA API"


# check_java: is there a Java 17 or later? Prints what was found.
check_java()
{
  print_header "Your Java" \
    "What happens: the java command is asked for its version. The tests start the programs from" \
    "their source files, which needs a JDK (the module jdk.compiler), Java 17 or later."

  "$JAVA_CMD" -version 2>&1
  verdict ok $? "The java command answers: $JAVA_CMD" || return 1

  LOCAL_MAJOR=$("$JAVA_CMD" -XshowSettings:properties -version 2>&1 | sed -n 's/^ *java.specification.version = //p' | head -n 1)
  [ "${LOCAL_MAJOR:-0}" -ge 17 ] 2> /dev/null
  verdict ok $? "Java 17 or later (this is $LOCAL_MAJOR)" || return 1

  "$JAVA_CMD" --list-modules 2>&1 | grep -q '^jdk.compiler'
  verdict ok $? "The compiler module is there (a JDK, not only a JRE)"
}


# start_server: NGINX with the configuration of the lab, on 127.0.0.1 only
start_server()
{
  # The test certificates are those of the https lab
  if [ ! -f ../https/tls/mldsa65.key ]
  then
    sh ../https/create_key_cert.sh
    [ -s ../https/tls/mldsa65.crt ] || return 1
  fi

  print_header "Start the test server" \
    "What happens: one NGINX starts in a container and listens on 127.0.0.1 only (ports $LOCAL_PORT_BOTH," \
    "$LOCAL_PORT_HYBRID and $LOCAL_PORT_MLDSA). It is removed when the run ends."

  docker rm -f "$LOCAL_SERVER" > /dev/null 2>&1
  docker run -d --name "$LOCAL_SERVER" \
    -p "127.0.0.1:$LOCAL_PORT_BOTH:8443" -p "127.0.0.1:$LOCAL_PORT_HYBRID:8444" -p "127.0.0.1:$LOCAL_PORT_MLDSA:8445" \
    -v "$SCRIPT_DIR/nginx.conf:/run/config/nginx/nginx.conf:ro" \
    -v "$SCRIPT_DIR/../https/tls:/tls:ro" \
    "$NGINX_IMAGE"
  verdict ok $? "Start the test server $LOCAL_SERVER" || return 1
  sleep 3
}


run_local()
{
  check_java || return 1
  start_server || return 1

  # The paths of the repository as the Java of this machine sees them (on Windows with Git Bash a native path)
  LAB_DIR=$(cd "$SCRIPT_DIR/.." && { pwd -W 2> /dev/null || pwd; })
  export LAB_DIR
  PORT_BOTH="$LOCAL_PORT_BOTH"
  PORT_HYBRID="$LOCAL_PORT_HYBRID"
  PORT_MLDSA="$LOCAL_PORT_MLDSA"
  export PORT_BOTH PORT_HYBRID PORT_MLDSA

  # The check script reads lib.sh and testlib.sh from LAB_DIR; its title is the first argument
  sh ./check_in_container.sh "Your Java" localhost none "" "$JAVA_CMD" "" | tee -a "$LOCAL_RESULT"
}

run_with_summary run_local
RC=$?

docker rm -f "$LOCAL_SERVER" > /dev/null 2>&1

print_header "Result" \
  "What your Java offers. Yes = the feature works, - = the test ran and the feature is not there," \
  "N/A = the API does not exist in this Java version."

ROW_FILE=$(mktemp)
sed -n 's/^  result : //p' "$LOCAL_RESULT" > "$ROW_FILE"

if [ -s "$ROW_FILE" ]
then
  make_table "$ROW_FILE" "$RESULT_HEAD"
  echo
  echo "Default hybrid: the Java is not configured and negotiates X25519MLKEM768 with a server that offers it."
  echo "Forced hybrid: the same with -Djdk.tls.namedGroups=X25519MLKEM768 against a server that accepts nothing else."
  echo "ML-DSA TLS: a verified TLS connection to a server with only an ML-DSA-65 certificate."
  echo "ML-KEM API and ML-DSA API: the Java classes (javax.crypto.KEM, Signature), not TLS."
else
  echo "No result row: the checks above say what failed."
fi
echo

print_runtime $(( $(date +%s) - RUN_START ))

rm -f "$LOCAL_RESULT" "$ROW_FILE"
exit $RC
