# @oberon/smtp

Build an e-mail with text, a page, attachments and names in any script as a plain value, and hand it to one mail
server, the relay that delivers it. For Oberon-07z.

A message leaves this computer only through TLS 1.3, to a server whose certificate is valid for its name. If the server
does not offer that, nothing is sent. See [Another computer](#another-computer).

```oberon
MODULE Main;
(* Hand a message to a mail server on this computer. Port 1025 is that of the usual test servers, which deliver nothing. *)
IMPORT SMTP, Mail := SMTP.Mail, IO, IO.Console;

PROCEDURE main(): INTEGER;
VAR m: Mail.Message; options: SMTP.Options; report: SMTP.Report; status: INTEGER;
BEGIN
  ASSERT(Mail.Write(m, "harbour@example.org", "ann@example.org", "Low tide", "Today at 14:10.") = Mail.Ok);
  SMTP.Defaults(options); options.port := 1025;   (* on this computer nothing more is needed: no TLS *)
  status := SMTP.SendWith("localhost", m, options, report);
  IF status = SMTP.Ok THEN ASSERT(Console.PrintLine("The server has it.") = IO.Ok)
  ELSE ASSERT(Console.PrintLine("Not sent: " + SMTP.Describe(status) + ".") = IO.Ok) END
RETURN 0
END main;
END Main.
```

With a test server on port 1025 it prints `The server has it.` Without one:

```text
Not sent: there is no connection to the server, or the system could not try.
```

[examples/send](examples/send/src/Main.ob) is the same program, but it takes the name of the server as its argument and asks for one
if there is none.

That is all for a server on this computer: `options.protection` is `Automatic`, which means **in the clear on this computer**, the
login too, and only through TLS to any other. If you want TLS here as well, choose `StartTLS` or `FromStart`. For a server
elsewhere in your own network that has no TLS, write `options.protection := SMTP.Unprotected`.

With a provider, use the port and the login that it gave you:

```text
options.port := 587; options.user := "harbour"; options.password := password; options.helloName := "app.example.org";
status := SMTP.SendWith("smtp.example.org", m, options, report);
```

For a mail server on port 25 of this computer one call is enough:

```text
status := SMTP.Send("localhost", m, report);
```

## Install

The commands below use a Unix shell. Gritpack shows you the [Oberon](https://oberonlang.org) compiler licence and asks you to accept it.

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new demo
cd demo
gritpack add @oberon/smtp 1.0.0
gritpack add @oberon/stdlib 1.0.0
```

Then put the program above in `src/main.ob` and run it with `oberon run`.

On Linux add `--crt -l c` to `oberon build`, since the random numbers come from the C library there. macOS needs no such flag.

## Sending

| Call | What it does |
| --- | --- |
| `Send(host, m, report)` | connect, deliver one message, close |
| `SendWith(host, m, options, report)` | the same with your options |
| `Open(c, host, options, report)` | connect, protect and log in, for several messages |
| `OpenOver(c, stream, host, options, report)` | the same over a `TLS.Stream` that you connected, protected or not, such as a tunnel. Your own loop may not watch it any more: that gives `NoConnection` |
| `Deliver(c, m, report)` | hand over one message |
| `Close(c)` | say goodbye, for a second at most, and close |
| `Defaults(options)` | fill in the usual options. Call it first, then change what you need. |
| `Describe(status)` | a status in words |

**Look at each receiver.** That a server takes a message for one and not for another is normal. The status is then
`SomeRefused`, and the report says who:

```text
FOR i := 0 TO report.count - 1 DO
  IF report.recipients[i].status # SMTP.Ok THEN Log(report.recipients[i].address, report.recipients[i].answer) END
END
```

`report.code` and `report.answer` are the server's last words about the message. They are foreign text: at most 500
characters, and everything but printable ASCII is a question mark. `report.count` is 0 if the message was never offered.

**`Ok` means that this server has the message.** Whether it reaches the reader is up to that server.

**Nothing is ever sent again by itself.** After `DeliveryUnknown` the message may have arrived or not. If you send it
again, some readers may get it twice. Send the same value then, not a new one: many mail programs show two messages with
the same Message-ID only once. After `TryLater`, `Lost`, `TimedOut` and `Corrupt` the server has not taken it.

**After `Deliver` the connection is ready for the next message or closed.** Closed means that the next call gives
`Closed`, for every copy of the client. Close it, open a new one, and go on.

### Options

| Option | Default | Meaning |
| --- | --- | --- |
| `port` | 25 | where the server listens |
| `timeoutMillis` | 60000 | for connecting, TLS and the login together, and then for each step of a message, see below |
| `answerMillis` | 600000 | for the answer after the last byte of a message |
| `leastRate` | 1024 | bytes a second, on average over `timeoutMillis` |
| `longestMillis` | `Unlimited` | the call ends after this long, whatever moves on the connection. Building a message of many megabytes is not cut off |
| `user`, `password` | none | the login, with AUTH PLAIN or LOGIN, whichever the server offers |
| `helloName` | none | the domain of this computer. The server wants to hear it. |
| `nameServers` | those of the system | numeric addresses with spaces between |
| `protection` | `Automatic` | how the connection is protected: in the clear on this computer, through TLS to any other, see below |
| `roots` | those of the system | whom to trust, for a server with a certificate of your own. Load the file straight into it, see below. |
| `allowUnencryptedPassword` | `FALSE` | with `Unprotected`, let the password go to another computer too |

### How long a call takes

**You must be back within 5 s? `options.longestMillis := 5000`.** `SendWith` is one call for this, with connecting and
closing. By default there is no such end, and these rules hold:

- Connecting, TLS and the login share one `timeoutMillis`. Nothing extends it.
- The server has `timeoutMillis` for each answer that brings the message forward: to the sender, to each receiver, and
  before the message itself. There are at most 100 receivers.
- The message goes on as long as `leastRate` of it leaves in each `timeoutMillis`. A server that falls silent is noticed
  after less than twice that time. A message has no largest size here, so a large one may take as long as it needs.
- After the last byte the server has `answerMillis`, because it may look through the message first. If no answer comes, the
  status is `DeliveryUnknown`, not a failure: the message may have been delivered.

After a large message has gone out over a slow line, its last bytes, up to 4 MB on Linux, still wait in the system. The
time for the answer begins before they have arrived.

### Another computer

| `protection` | Meaning |
| --- | --- |
| `Automatic` | in the clear to a server on this computer, message and password, even if that server offers TLS. `StartTLS` to any other |
| `StartTLS` | ask the server for TLS first. Usual on ports 587 and 25. |
| `FromStart` | TLS from the first byte. Usual on port 465. |
| `Unprotected` | none |

**It is TLS with a valid certificate, or nothing.** If the server does not offer TLS, you get `NotEncrypted`. If TLS fails,
you get `NotSecure`, and `report.reason` says why, for example:

```text
The certificate for 127.0.0.1 is not valid for localhost.
```

**A server with a certificate of your own:** load the file of your authority straight into `options.roots`.

```text
status := Certificates.LoadFile("/etc/app/root.pem", options.roots, errorAt);
```

`Certificates` belongs to `@oberon/tls`, which your program must then name itself: run `gritpack add @oberon/tls 1.0.0` and write
`IMPORT SMTP, Certificates := TLS.Certificates;`. Without that line of Gritpack the compiler does not find the module.

If the file is missing or damaged, nobody is trusted, and never the system's authorities in place of yours.
The call then gives `NotSecure` before anything is tried, and `report.reason` says why, also if your program did not look at `status`. That holds
for a server on this computer too, unless you chose `Unprotected`, which uses no authorities. Do not load into another variable
and copy it only after success: then the system's stay.

Someone on the way can take the offer of TLS out of the server's answer. That does not help them, because then nothing
is sent. Servers that speak only TLS 1.2 cannot be used. Whether a certificate was revoked is not checked. The README of
`@oberon/tls` says more.

With `Unprotected` everyone on the way can read and change the message. If you accept that, for example inside your own
network, say so. A password then needs `allowUnencryptedPassword` as well.

```text
options.protection := SMTP.Unprotected;
options.helloName := "app.example.org";
```

What counts as this computer is the address that is connected to, not the name. Without
`helloName` you get `NoHelloName` before anything is said: this library does not guess, and `localhost` would be false.
A server on this computer gets `[127.0.0.1]` or `[IPv6:::1]`.

### The password

The library itself writes it into no report and no description. A server may repeat it in an answer. After the login has gone out, `answer` leaves out:

- four characters in a row of it, or a shorter password whole, as it is or in the Base64 of the login, and what stands before them in the same
  answer. Usually `answer` is empty then, and only the code is left;
- the last characters of an answer that was too long, since they could be the beginning of it;
- a line that has only arrived in part.

Told are:

- three characters in a row of it, and the password in another form: in capitals, in hexadecimal, with blanks between the characters or in place
  of tabs in it;
- all that a server says before the login. It is not compared with the password, since the time for that would tell something about it to a
  server that has proved nothing yet;
- the names in the certificate of the server, which `report.reason` can show.

The library keeps its own copies until the connection is closed, and then wipes them. It cannot wipe the text in your options, the copies that
the runtime makes of it, or what the system keeps of the bytes sent.

## Building a message

[examples/file](examples/file/src/Main.ob) writes this one to a file that most mail programs can open:

```oberon
MODULE Main;
(* Write a message with a page and a file to tide.eml, which most mail programs can open. *)
IMPORT Mail := SMTP.Mail, IO, IO.Console, IO.Files;

VAR status: INTEGER;   (* the first failure *)

PROCEDURE Check(result: INTEGER);
BEGIN IF status = Mail.Ok THEN status := result END
END Check;

PROCEDURE main(): INTEGER;
VAR m: Mail.Message; data: BYTES; report: Files.Report;
BEGIN
  Check(Mail.Start(m, "harbour@example.org", "Harbour Office"));
  Check(Mail.To(m, "ann@example.org", "Ann Müller"));
  Check(Mail.Subject(m, "Low tide at 14:10 ☂"));
  Check(Mail.Text(m, "Low tide is at 14:10.\nThe table is attached.\n"));
  Check(Mail.HTML(m, "<p>Low tide is at <b>14:10</b>. The table is attached.</p>\n"));
  Check(Mail.Attach(m, "tide.csv", "text/csv", BYTES("time,metres\n14:10,0.4\n"::bytes)));
  Check(Mail.Format(m, data));
  IF status # Mail.Ok THEN ASSERT(Console.PrintLine(Mail.Describe(status)) = IO.Ok)
  ELSIF Files.Replace("tide.eml", data, report) # IO.Ok THEN ASSERT(Console.PrintLine("tide.eml cannot be written") = IO.Ok); status := 1
  ELSE ASSERT(Console.PrintLine("tide.eml is ready") = IO.Ok) END
RETURN ORD(status # Mail.Ok)
END main;
END Main.
```

`Mail` is `SMTP.Mail`. Every call returns a status, and `Mail.Ok` is 0. A call that fails changes nothing, so you can
go on with the message as it was.

| Call | What it does |
| --- | --- |
| `Start(m, address, name)` | a new message from this sender, with the date of now and a new Message-ID |
| `To`, `CC`, `BCC(m, address, name)` | one more receiver. `name` is what readers see, or `""`. |
| `ReplyTo(m, address, name)` | where answers go, if not to the sender |
| `Subject(m, text)` | the subject, in any script |
| `Text(m, text)` | the text |
| `HTML(m, html)` | the same content as a page |
| `Attach(m, filename, contentType, data)` | a file. An empty content type means `application/octet-stream`. |
| `Header(m, name, value)` | any other header, such as `List-Unsubscribe` |
| `Format(m, data)` | the whole message as bytes |
| `Describe(status)` | a status in words |

**A message is a plain value.** Assign it to keep a copy, change the copy, send it twice. `Format` gives the same bytes
for the same message each time, because `Start` has fixed the date, the Message-ID and with them everything else.

**Give the text as well as the page.** `HTML` alone is allowed. But a reader without a display, a watch, a search and
many people read only the text, and filters against unwanted mail mistrust a message that has none.

**BCC receivers get the message, and nothing in it says so.** They are in `Mail.Recipient`, not in what `Format` gives.

**The same address twice is sent to once.** Upper and lower case count before the `@` and not behind it.

**A second call of `Subject`, `Text`, `HTML` or `ReplyTo` replaces the first.** `To`, `CC`, `BCC`, `Attach` and
`Header` add one more each time.

**Text and page end with a line end.** If yours do not, the reader may see one there.

## Statuses

| Status | Meaning |
| --- | --- |
| `Ok` 0 | done |
| `Syntax` 1 | a line end or another control character, or not an address, a header name or a content type |
| `Unsupported` 2 | an address outside ASCII, with quotes or with a number for a domain; a content type `multipart/…` or `message/…` |
| `TooLarge` 3 | over one of the limits below |
| `Missing` 4 | `Start` was not called, or failed |
| `Reserved` 5 | a header that this module writes itself, or that only servers write |
| `NoRandom` 6 | the system gave no random numbers for the Message-ID |
| `NoClock` 7 | the system does not know the date |
| `SomeRefused` 8 | the server took the message, but not for every receiver |
| `Refused` 9 | it took nothing, and trying again will not help |
| `TryLater` 10 | it took nothing now, and another time it may, or it is closing the connection |
| `DeliveryUnknown` 11 | the whole message was sent, and no answer to it came |
| `Denied` 12 | the user or the password is wrong |
| `NotEncrypted` 13 | it would leave this computer unprotected. No message and no password was sent. |
| `NoHost` 14 | the name of the server has no address |
| `NoConnection` 15 | no server took the connection, or the system could not try, for example without a free port or with too many open files |
| `TimedOut` 16 | the server took too long, or the call reached `longestMillis`, before the whole message was sent |
| `Lost` 17 | the connection broke before the whole message was sent |
| `Corrupt` 18 | the other side does not speak SMTP, or it said something that nobody asked for |
| `Closed` 19 | this client has no connection, or no longer |
| `InvalidRange` 20 | a port, a time or a name server that makes no sense |
| `InvalidState` 21 | this client already has a connection |
| `NoMemory` 22 | there is not enough memory, or the system has no room for one more connection |
| `NoHelloName` 23 | the server is not on this computer, and `helloName` is empty |
| `NotSecure` 24 | TLS failed, and `report.reason` says why. No message and no password was sent. |

Those up to 7 come from `SMTP.Mail` and mean the same in `SMTP`. There `Unsupported` also says that the server wants a
login that this library does not know, and `TooLarge` that the message is over the limit the server names.

## What is safe

- **Nobody can add a header or a receiver through your arguments.** An address, a name, a subject, a header or a file
  name with a line end, a NUL or any other control character is refused with `Syntax`. It is not cleaned silently.
- **Nobody can end the message early.** In the text and the page each CR LF, lone CR and lone LF becomes CR LF. A file
  goes out as Base64 and arrives byte for byte. The formatted message has no other line end than CR LF.
- **`Reserved` headers** are From, To, Cc, Bcc, Reply-To, Subject, Date, Message-ID, Sender, MIME-Version, Received,
  Return-Path and every name that starts with Content-.
- **The message does not tell which machine wrote it.** The Message-ID is 128 random bits and the domain of the sender,
  and the date is in UTC.
- **A page is not checked.** If you put other people's words into HTML, escape them before.

## Limits

| What | At most |
| --- | --- |
| Receivers in To, CC and BCC together | 100 |
| Attachments | 100 |
| An address | 254 characters, 64 before the `@` |
| The name of a person | 256 characters |
| The subject | 4,096 characters |
| A file name | 255 bytes in UTF-8 |
| All calls of `Header` together | 65,536 bytes, and no word over 900 characters |

The reason for each number is in [LIMITS.md](LIMITS.md). An answer of the server may have 100 lines of 2,000 bytes. The text, the page and the files are limited only by memory.
The message needs them there more than once. The time for building it is not counted in `timeoutMillis`, but `SendWith` counts it in `longestMillis`.
Building is not interrupted, so the end is noticed only when it is done: with 12 MB of text and `longestMillis` of 100, `SendWith` came back after 0.8 s,
in a debug build after 4.3 s, with `TimedOut` and nothing sent. That was on a busy Mac.

## Not supported

TLS 1.2, addresses with characters outside ASCII, pictures inside a page, signed or encrypted messages, and reading mail. To
read a message, start with `@oberon/mime`. The library sends to one server and does not look up the server of each
receiver, so it needs a relay.

## The protocol alone

`SMTP.Protocol` is the conversation without a connection. Hand in what arrives with `Feed`, send what `Output` gives, and
ask `Step` what comes next. With `startTLS` in its setup it asks the server for TLS and stops at `Upgrading`. Make the
TLS connection there and call `Secured`. It then forgets everything it was told before and starts again.

## What was checked

Tested on macOS arm64 and Linux x86-64 with Oberon 1.2.0 and 1.3.1, in debug and optimized builds.

The messages are read back by a second reader in `tests/mail/src/Reader.ob`. It was written from the RFCs, shares no code with this library or with
`@oberon/mime`, and is itself tried on examples printed in RFC 2045, 2046, 2047, 2183, 2231 and 5322. 300 random messages
made of pieces that hurt, such as `=?`, quotes, lone CR and `CR LF . CR LF`, come back unchanged.

The protocol gets ten different answers in each of its 14 states, all cut into single bytes. The client runs against a
scripted server in a second process on the same computer, which breaks off or falls silent at each step or never stops talking.
In place of `Net.TCP`, a stand-in held only 65,536 bytes of a message of 200,000 and then hung up, fell silent or refused it.
When it took the message slowly, longer than `timeoutMillis` on a clock of the test, the message went through. On Linux the same ran over a real connection
that took no more, with a message of megabytes.
For TLS the client sends a message of 215,000 characters both ways through OpenSSL to a small mail server written for the
test, and nothing but the greeting to one that offers no TLS, has an unknown certificate or another name.
No message was opened in a real mail program, and none was sent to a real mail server.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-smtp.git
cd oberon-smtp
gritpack sync
oberon run --member tests/client
oberon run --member tests/protocol
oberon run --member tests/mail
```

Exit status 0 means that every test that was tried passed. A failure names the line that failed. `tests/client` can also end with 3: then the
system holds more bytes that nobody reads than the tests may send, and nothing was tested. On macOS it leaves out what needs megabytes
that nobody reads. It says `LEFT OUT` then, and `tests/full` checks the same with a stand-in.

On Linux build each program first, for example
`oberon build --member tests/client --crt -l c -o build/client`, and then run it.

The test over TLS needs OpenSSL 3 or later. The `openssl` of macOS is LibreSSL and will not do. The script looks in your `PATH` and where
Homebrew puts it, and `OPENSSL=/path/to/openssl` before `sh` names another one:

```sh
oberon build --member tests/tls -o build/tls
sh tests/tls/judge.sh "$PWD/build/tls" "$(mktemp -d)"
```

`tests/full` needs stand-ins for `Net.TCP` and `Time`, which take the place of files of the standard library. This script puts them there in a copy
of the workspace, and builds and runs the test. On Linux add `--crt -l c` behind it:

```sh
sh tests/full/run.sh
```

`tests/system` is not in this list: it needs a clock and a source of random numbers that fail on purpose.

## Licence

[MIT](LICENSE). Copyright (c) 2026 Alexander R. Croft. Published by Frogfish LLC.
