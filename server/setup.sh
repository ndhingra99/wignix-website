#!/bin/sh
# Sets up the WigNix package repository on the server (Debian). Run as root
# from this directory; running it again applies changes.
#
#   ./setup.sh <publisher's public key file>
#
# Afterwards:
#   ssh://repo@<host>/<branch>   read-only SFTP for enrolled keys
#   ssh enroll@<host>            enrols the key the client logs in with
#   publish@<host>               rsync into /srv/wignix, publisher key only
set -eu
ROOT=/srv/wignix
STATE=/var/lib/wignix
LIB=/usr/lib/wignix
here=$(cd "$(dirname "$0")" && pwd)

[ "$(id -u)" = 0 ] || { echo "run as root" >&2; exit 1; }
[ $# -eq 1 ] && [ -f "$1" ] || {
	echo "usage: $0 <publisher's public key file>" >&2; exit 1; }
pub=$(grep -E '^(ssh-|ecdsa-)' "$1" | head -n 1)
[ -n "$pub" ] || { echo "$1: no public key" >&2; exit 1; }

if ! command -v rrsync >/dev/null || ! command -v flock >/dev/null; then
	apt-get install -y rsync python3 util-linux
fi

# No passwords anywhere: '*' can never match, and keys still work.
mkuser() {	# name home shell
	id "$1" >/dev/null 2>&1 ||
	    useradd --system --user-group --home-dir "$2" --shell "$3" "$1"
	usermod -p '*' "$1"
}
mkuser repo "$ROOT" /usr/sbin/nologin
mkuser enroll "$STATE" /bin/sh
mkuser publish /home/publish /bin/sh

# The chroot of repo: sshd wants it and its parents owned by root.
install -d -o root -g root -m 755 "$ROOT"
# x86_64: every x86_64 machine; i586: the ThinkPad 770. sandy stays until
# the machines installed from it have moved to x86_64.
for b in x86_64 i586 sandy; do
	install -d -o publish -g publish -m 755 "$ROOT/$b"
done

install -d -o enroll -g enroll -m 700 "$STATE"
[ -e "$STATE/repo_keys" ] ||
    install -o enroll -g enroll -m 600 /dev/null "$STATE/repo_keys"

install -d -o root -g root -m 755 "$LIB"
install -o root -g root -m 755 "$here/wignix-keys" \
    "$here/wignix-enroll-add" "$LIB/"

install -d -o publish -g publish -m 700 /home/publish /home/publish/.ssh
printf 'restrict,command="rrsync -wo %s" %s\n' "$ROOT" "$pub" \
    > /home/publish/.ssh/authorized_keys
chown publish:publish /home/publish/.ssh/authorized_keys
chmod 600 /home/publish/.ssh/authorized_keys

install -o root -g root -m 644 "$here/sshd-wignix.conf" \
    /etc/ssh/sshd_config.d/wignix.conf
grep -qE '^[[:space:]]*Include[[:space:]].*sshd_config\.d' \
    /etc/ssh/sshd_config || {
	echo "/etc/ssh/sshd_config does not include sshd_config.d" >&2
	exit 1; }
sshd -t
systemctl reload ssh
echo "done: repo, enroll and publish are set up"
