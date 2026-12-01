#!/bin/sh
# Copies index.html to the web server's document root, and optionally the
# install media to sandy/ and i586/ below it, each with its .sha256.
#
#   ./deploy.sh [-s <sandy .iso>] [-i <i586 .img>]
#
# WIGNIX_WEB names another login or document root.
set -eu
DEST=${WIGNIX_WEB:-root@wignix.net:/var/www/html}
here=$(cd "$(dirname "$0")" && pwd)
sandy= i586=

usage() { echo "usage: $0 [-s <sandy .iso>] [-i <i586 .img>]" >&2; exit 1; }
while getopts s:i: o; do
	case $o in
	s) sandy=$OPTARG ;;
	i) i586=$OPTARG ;;
	*) usage ;;
	esac
done
shift $((OPTIND - 1))
[ $# -eq 0 ] || usage
for f in "$sandy" "$i586"; do
	[ -z "$f" ] || [ -f "$f" ] || { echo "$f: no such file" >&2; exit 1; }
done

rsync -a --chmod=F644 "$here/index.html" "$DEST/"
echo "page: $DEST/index.html"

# media <file> <directory below the document root>
media() {
	[ -n "$1" ] || return 0
	sum=$1.sha256
	if [ ! -f "$sum" ]; then
		sum=$(mktemp -d)/$(basename "$1").sha256
		(cd "$(dirname "$1")" && sha256sum "$(basename "$1")") > "$sum"
	fi
	rsync -a --partial --info=progress2 --chmod=D755,F644 \
	    "$1" "$sum" "$DEST/$2/"
	echo "$2: $DEST/$2/$(basename "$1")"
}
media "$sandy" sandy
media "$i586" i586
