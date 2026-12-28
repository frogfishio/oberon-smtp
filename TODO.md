# SMTP: what remains

## Checks not done

- [ ] Real mail servers and mail programs. Only servers written for the tests have been used.
- [ ] Windows, and other processors than arm64 on macOS and x86-64 on Linux.
- [ ] A system that has no event handle left for a connection that stands. A refusal to watch the connection is tested, and takes the same way.

## Ideas

- [ ] A server that repeats the password leaves it in memory longer than the client itself does: in the table of its words on the stack, and in
  the last line of the session. Wipe both.
- [ ] A message is built after the connection stands, so a large one keeps the server waiting meanwhile. Build it before connecting, or let `Deliver`
  take one that is already built. This would add to the interface.
