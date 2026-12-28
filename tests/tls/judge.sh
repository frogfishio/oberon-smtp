#!/bin/sh
# judge.sh PROGRAM FOLDER: run the test with an OpenSSL that is 3.0 or later. The certificates and what the servers heard are written to FOLDER.
# The program starts its children with an empty environment, so it gets the full path of that OpenSSL: a bare name would mean the first one of the
# system there, on macOS LibreSSL, which cannot make this certificate.
[ $# = 2 ] && [ -x "$1" ] && [ -d "$2" ] || { echo 'judge.sh PROGRAM FOLDER: the program has to be built, and the folder has to exist.' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd -P); program=$(cd "$(dirname "$1")" && pwd -P)/$(basename "$1")
for o in "${OPENSSL:-openssl}" openssl /opt/homebrew/bin/openssl /usr/local/bin/openssl; do
  o=$(command -v "$o") || continue
  case $o in /*) ;; *) o=$PWD/$o ;; esac
  case $("$o" version 2>/dev/null) in 'OpenSSL '[3-9]*|'OpenSSL '[1-9][0-9]*) cd "$2" && exec "$program" "$o" "$here" ;; esac
done
echo 'This test needs OpenSSL 3.0 or later; the openssl of macOS is LibreSSL and will not do. OPENSSL=PATH says where it is.' >&2; exit 1
