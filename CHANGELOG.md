# Changelog

## 1.0.0

The first release.

- `SMTP.Mail` builds a message with text, a page, attachments and names in any script as a plain value.
- `SMTP` hands messages to one mail server, with a result for each receiver. To another computer it does so only through TLS 1.3, with STARTTLS or
  from the first byte, unless the options say otherwise.
- Your own authority or those of the system: if yours cannot be loaded, nobody is trusted, and never the system's in its place.
- A slow line and a slow server have time: `timeoutMillis` is for each step of a message, `leastRate` says how fast the message has to leave,
  `answerMillis` is for the answer after it, and `longestMillis` is a hard end, if you need one.
- `SMTP.Protocol` is the conversation without a connection.
- Reports and explanations leave out a password that the library recognizes, if the server repeats it, as it is or as Base64.
