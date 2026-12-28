#!/bin/sh
# relay.sh OPENSSL PORT GREETING HEARD: a mail server behind `openssl s_server`, for one connection. GREETING: yes, no, or tunnel, which says a
# line of its own first, in one piece with the greeting
back=back.$2; rm -f "$back"; mkfifo "$back" || exit 1
say() { printf '%s\r\n' "$@"; }
talk() {
  [ "$2" = yes ] && say '220 relay ESMTP'
  [ "$2" = tunnel ] && printf 'go\n220 relay ESMTP\r\n'
  data= cr=$(printf "\r")
  while IFS= read -r line; do
    line=${line%"$cr"}; printf "%s\n" "$line" >&3
    if [ -n "$data" ]; then [ "$line" = . ] && { data=; say '250 queued'; }; continue; fi
    case $line in
      EHLO*) say 250-relay '250 AUTH PLAIN' ;;
      AUTH*) say '235 ok' ;;
      DATA) data=yes; say '354 go on' ;;
      QUIT) say '221 bye' ;;
      *) say '250 ok' ;;
    esac
  done 3>"$1"
}
: >"$4"
"$1" s_server -accept "127.0.0.1:$2" -naccept 1 -quiet -tls1_3 -cert cert.pem -key key.pem <"$back" 2>/dev/null | talk "$4" "$3" >"$back"
rm -f "$back"
