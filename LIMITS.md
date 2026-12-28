# Limits

What a program meets is in the README under "Limits" and "How long a call takes". This page gives the reason for each number that stands in the code.

## fixed-by-the-standard
- Value: 255, 254, 64, 76, 500, 65535, 11, 4, 3, 2
- Why: these are the numbers of the standards themselves. RFC 5321: an address has at most 254 characters and 64 before the @, a domain 255, and an answer
  begins with three digits, of which the first is 5 if trying again does not help. RFC 1035: a part of a domain is shorter than 64. RFC 2047: a line with an encoded word has at most 76
  characters. RFC 4616: a user and a password have at most 255 bytes each. Ports have 16 bits, and a year has twelve months.
- At the limit: what you give is refused with `TooLarge`, `Syntax` or `InvalidRange`, and nothing is sent. An answer that breaks these rules ends the conversation as `Corrupt`.

## receivers
- Value: 100
- Why: every server must take 100 receivers of one message (RFC 5321, section 4.5.3.1.8), and need not take more. With this number the report has a fixed size.
- At the limit: `To`, `CC` and `BCC` give `TooLarge`. Send the same message again to the others.

## attachments
- Value: 100
- Why: the list of files stands in the message itself, so its length is fixed. A hundred is far more than people attach. The size of the files has no limit here.
- At the limit: `Attach` gives `TooLarge`. Put many files into one archive.

## names-and-subjects
- Value: 256, 4096, 255
- Why: a name has at most 256 characters, a subject 4,096 and a file name 255 bytes, as most file systems allow. All are far above what a person writes or a mail program shows, and stop a mistake, such as a whole text in place of a subject.
- At the limit: the call gives `TooLarge`, and the message stays as it was.

## other-headers
- Value: 65536, 60
- Why: all calls of `Header` together may add 64 KiB. Common servers stop at about 100 KiB of headers. A name of at most 60 characters leaves room for a value in the first line. The longest name in common use has about 40.
- At the limit: `Header` gives `TooLarge`, and the message stays as it was.

## longest-word
- Value: 900
- Why: a line may have 998 characters (RFC 5322), and a word without a blank cannot be broken. 900 leaves room for the name of the header.
- At the limit: `Header` gives `TooLarge`. In a subject or a name such a word is encoded and then broken.

## plain-names
- Value: 60
- Why: a name or a subject of ASCII stays readable in the source of the message as long as its words fit into one line of 76 characters. Above this it is encoded, which every mail program undoes.
- At the limit: the reader sees no difference.

## plain-file-name
- Value: 72
- Why: with the blank before it, the name of a file fits into one line of 76 characters. A longer one is cut into numbered pieces after RFC 2231.
- At the limit: the reader sees no difference.

## encoded-words
- Value: 45, 60, 12
- Why: 45 bytes become 60 characters of Base64, and with the 12 characters around them they fit into the 75 that RFC 2047 allows for one encoded word. A piece shorter than 12 bytes at the end of a line is not worth its frame, so a new line begins.
- At the limit: the next piece begins. Characters are never cut.

## content-type
- Value: 500
- Why: a content type with its parameters is rarely longer than 100 characters. The limit keeps the header lines short.
- At the limit: `Attach` gives `TooLarge`.

## message-id
- Value: 16, 15
- Why: 16 random bytes are 128 bits, so that two messages never get the same Message-ID by chance.
- At the limit: there is none to meet.

## answers
- Value: 2000, 100, 500
- Why: an answer of the server may have 100 lines of 2,000 bytes. RFC 5321 promises lines of at most 512, and real servers send some more. Without a limit a server could keep the program reading for ever. For the report 500 characters are kept, enough for any explanation.
- At the limit: a longer line, or more of them, ends the conversation as `Corrupt`. What is over 500 characters is not in the report. After the login only 496 of such an answer are, see coded-login.

## offers
- Value: 20, 1000000000000000
- Why: the names of the features that this library looks for have at most 8 characters, so of a longer word no more than 20 are read. The size that a server allows is read up to 16 digits, so that it fits a number.
- At the limit: a longer word is none that is looked for. A larger size counts as this one.

## coded-login
- Value: 700, 512, 6, 5, 4, 4096, 16
- Why: a user and a password of 255 bytes each, with the two bytes that AUTH PLAIN puts between them, are 512 bytes, and 684 as Base64. These arrays have a fixed size so that they can be wiped. Base64 has 6 bits in a character, and rounding up adds 5. An answer of the server that repeats four characters in a row of the password, or of its Base64, is not told: three are often chance. The runs of four characters in the answer go into a table of 4,096 places first, and then each form of the password is passed over once. In ordinary words hardly ever more than three different runs share a place.
- At the limit: longer users and passwords are refused before. A server can still show three characters of a password in a row. An answer of which more than 16 different runs share a place is not told either, since it is made for that. An answer that was cut at 500 characters loses 4 more: it could end in the beginning of the password, up to three characters of it, or four of its Base64 behind the user, since the first of those holds the end of the user and the first bits of the password. A password of less than four characters is told if the server splits its Base64 over two lines of one answer.

## pieces
- Value: 8192
- Why: bytes are moved and lines are converted in pieces of 8 KiB, so that neither needs room for a second whole message.
- At the limit: the next piece follows.

## usual-times
- Value: 60000, 1024, 1000
- Why: these are only the usual options. 60 seconds for each step is less than the minutes that RFC 5321 suggests, because a program that waits longer looks broken. After the last byte ten minutes are allowed, as the RFC says, since a message that is sent twice is worse than waiting. 1,024 bytes a second is slower than any line in use and stops a server that takes one byte now and then. The factor 1,000 turns seconds into milliseconds.
- At the limit: `TimedOut`, or `DeliveryUnknown` after the last byte. Set `timeoutMillis`, `answerMillis`, `leastRate` and `longestMillis` as you need them.

## sum-in-a-number
- Value: 1000000000
- Why: `leastRate` times `timeoutMillis` must fit a number. A gigabyte a second is faster than any mail server.
- At the limit: a larger `leastRate` gives `InvalidRange`.

## goodbye
- Value: 1000 ms
- Why: saying goodbye is a courtesy: the messages are delivered by then. A second is enough for a server that answers.
- At the limit: the connection is closed without the server's goodbye. Nothing is lost.
