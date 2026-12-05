#!/bin/sh
# Generates all host key types the installed OpenSSH supports (new each time the container is created),
# prints their fingerprints and runs sshd in the foreground.

ssh-keygen -A

for KEY in /etc/ssh/ssh_host_*_key.pub
do
  ssh-keygen -l -f "$KEY"
done

exec /usr/sbin/sshd -D -e
