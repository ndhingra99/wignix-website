#!/bin/sh
# Copies index.html to the web server's document root, and the
# install media to sandy/, ivy/, tiger/ and i586/ below it, each with its
# .sha256. The three x86_64 discs (W520, Mac Pro 6,1, X1 Nano) come from
# wignix-mklive's build-iso.sh <machine>, the i586 image from its tree.
# The download link of each medium given is set to that file's name in
# index.html here first, so the page always names what was uploaded.
#
#   ./deploy.sh -s <sandy .iso> -v <ivy .iso> -t <tiger .iso> -i <i586 .img>
#
# WIGNIX_WEB names another login or document root.
set -eu
DEST=${WIGNIX_WEB:-root@wignix.net:/var/www/html}
here=$(cd "$(dirname "$0")" && pwd)
sandy= ivy= tiger= i586=

usage() { echo "usage: $0 -s <sandy .iso> -v <ivy .iso> -t <tiger .iso> -i <i586 .img>" >&2; exit 1; }
while getopts s:v:t:i: o; do
	case $o in
	s) sandy=$OPTARG ;;
	v) ivy=$OPTARG ;;
	t) tiger=$OPTARG ;;
	i) i586=$OPTARG ;;
	*) usage ;;
	esac
done
shift $((OPTIND - 1))
[ $# -eq 0 ] || usage
[ -n "$sandy" ] && [ -n "$ivy" ] && [ -n "$tiger" ] && [ -n "$i586" ] || usage
for f in "$sandy" "$ivy" "$tiger" "$i586"; do
	[ -f "$f" ] || { echo "$f: no such file" >&2; exit 1; }
done

# link <file> <directory>: point the page's link for that directory at it.
link() {
	n=$(basename "$1")
	case $n in *[!A-Za-z0-9._-]*)
		echo "$n: use only letters, digits, . _ - in the name" >&2
		exit 1 ;;
	esac
	grep -q "<a href=\"/$2/[^\"]*\">" "$here/index.html" || {
		echo "index.html has no link under /$2/" >&2; exit 1; }
	sed -i "s|<a href=\"/$2/[^\"]*\">[^<]*</a>|<a href=\"/$2/$n\">$n</a>|" \
	    "$here/index.html"
}
link "$sandy" sandy
link "$ivy" ivy
link "$tiger" tiger
link "$i586" i586

rsync -a --chmod=F644 "$here/index.html" "$DEST/"
echo "page: $DEST/index.html"

# media <file> <directory below the document root>
media() {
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
media "$ivy" ivy
media "$tiger" tiger
media "$i586" i586
