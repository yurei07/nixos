# The deck: a device opens things on the computer

[NIHIL for Android](https://github.com/poligle/Nihil-Launcher), the launcher, can be a deck for a NIHIL computer: it opens the computer's
apps and web pages, plays and skips its music, turns its volume, locks it, is its
trackpad and carries things to it and from it (Vector). This is what the computer offers,
for whoever writes the device's side.

The computer's side is `nihil-deck` ([`home/deck/deck.py`](../home/deck/deck.py)), a
service in the user's session. Preferences, Devices turns it on (`settings.json`'s
`"deck": { "enable": true }`, a rebuild) and pairs phones with a QR.

Its port is open to the networks the computer joins: on one that isn't yours (a café,
eduroam), anyone there reaches it, and Preferences says to turn it off there. To keep it to
some interfaces (a desk's Ethernet, a VPN), `"deck": { "interfaces": ["enp3s0"] }`
(`nihil.deck.interfaces`) opens the port and announces it there only.

It does only what is listed here. There is no way to run a command, read a file or type
on the computer: an app can only be one the launcher shows, a page only `http` or
`https`, Vector gives only what was sent to it and keeps what comes in its own folder, and
the trackpad points and clicks as a touchpad there would, nothing more.

## Pairing

Preferences, Devices, "Pair a device" shows a QR with this URI:

```
nihil-deck://pair?v=1&name=nihil&hosts=192.168.1.20,100.64.0.7&port=64445&code=7JTX39F4&pin=8-eMVPli0fpzjeUBe-b_bmRtjDMwo1bNYXaVTyPSbVc
```

| Parameter | What it is |
|-----------|------------|
| `v`       | The protocol, `1` |
| `name`    | The computer's name (its host name) |
| `hosts`   | Its IPv4 addresses, comma-separated, the one with the default route first; not those of containers' and virtual machines' bridges (Docker, libvirt), which a phone can't reach. A VPN's (Tailscale) stays |
| `port`    | Its port, `64445` unless the machine sets `nihil.deck.port` |
| `code`    | The one-time code: 8 characters of `ABCDEFGHJKLMNPQRSTUVWXYZ23456789` |
| `pin`     | SHA-256 of the certificate's public key (SubjectPublicKeyInfo, DER), base64url without padding |
| `ble`     | The pin's UUID, which the computer announces over Bluetooth LE while a code is open, when it's on Bluetooth (below) |
| `psm`     | The LE channel it takes connections on over Bluetooth: `129` |

The code pairs **one** device, for **five minutes**, and a watch being installed gets its
own, open at the same time. Wrong codes don't close it: past thirty in a minute, from anyone,
every try waits. The QR in Preferences makes a new one before it runs out, and goes away
once a device pairs.

1. Connect to each of `hosts` in order, on `port`, over TLS (see below), until one
   answers `GET /v1/hello`.
2. `POST /v1/pair` with the code and the phone's name. The computer asks first, in
   Preferences, Devices, and answers when it's allowed, within 8 seconds; denied or
   unanswered, `403 {"error": "declined"}`.
3. Keep what it returns, the token above all, with the pin, the name, the port and the
   address that answered.

The computer shows a notification when a phone pairs, and lists it in Preferences, Devices,
where it can be forgotten. One not seen in 90 days is forgotten by itself: Devices shows the
day in its last month.

## TLS and the pin

The computer has its own certificate (EC P-256, self-signed, made the first time the
service starts). The phone accepts it only when the SHA-256 of its public key is the
`pin` from the QR, and otherwise closes the connection **before sending anything**, the
token least of all. Host names are not checked: the pin is the check, and addresses
change.

```kotlin
class PinnedTrust(private val pin: String) : X509TrustManager {
    override fun checkServerTrusted(chain: Array<X509Certificate>, authType: String) {
        val hash = MessageDigest.getInstance("SHA-256").digest(chain[0].publicKey.encoded)
        val seen = Base64.encodeToString(hash, Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP)
        if (seen != pin) throw CertificateException("not this computer")
    }
    override fun checkClientTrusted(chain: Array<X509Certificate>, authType: String) =
        throw CertificateException("no clients")
    override fun getAcceptedIssuers(): Array<X509Certificate> = arrayOf()
}

val tls = SSLContext.getInstance("TLS").apply { init(null, arrayOf(PinnedTrust(pin)), null) }
(connection as HttpsURLConnection).apply {
    sslSocketFactory = tls.socketFactory
    hostnameVerifier = HostnameVerifier { _, _ -> true }   // the pin decides
}
```

`publicKey.encoded` is the SubjectPublicKeyInfo in DER, the same bytes the computer
hashes. TLS 1.2 or 1.3.

From a computer, curl checks the same pin (it wants standard base64, with its `=`):

```bash
pin=8-eMVPli0fpzjeUBe-b_bmRtjDMwo1bNYXaVTyPSbVc
curl --insecure --pinnedpubkey "sha256//$(printf '%s=' "$pin" | tr '_-' '/+')" https://192.168.1.20:64445/v1/hello
```

## Finding the computer again

Its address may change. The phone tries the address that last answered, then the others
from the QR, then looks on the local network: the computer announces itself with mDNS
(Avahi) as `_nihil-deck._tcp`, named `NIHIL` and on the host `nihil.local`, with a TXT
record `v=1`: not by the computer's name, which would go with it from network to network
(`services.avahi.hostName` gives it back).
On Android, `NsdManager.discoverServices("_nihil-deck._tcp", NsdManager.PROTOCOL_DNS_SD, …)`.
Whatever it finds, the pin still decides whether it is the right computer. When no network
reaches it, Bluetooth may.

## Without a network: Bluetooth

A phone that reaches none of the computer's addresses can reach it over Bluetooth LE, with
nothing to pair in the system's Bluetooth settings. While the deck runs, the computer
announces itself and takes LE connection-oriented channels (L2CAP) on PSM `129` (0x81);
Preferences, Devices turns that off (`"deck": { "bluetooth": false }`,
`nihil.deck.bluetooth`). On a channel go the same TLS, checked by the same pin, and the same
HTTP as over the network: every request here, the trackpad's stream too.

The advertisement says a UUID and nothing else, no name, from a private address (BlueZ's
`Privacy`, in `modules/network.nix`). The UUID changes every 15 minutes, and the address with
it: at the turn of each epoch the computer withdraws the advertisement and registers another,
which the kernel gives a new address, so neither gives the other away. The UUID comes from a
key of the computer's own, 32 random bytes in `~/.local/state/nihil/deck/ble-key` that only
paired devices get, inside TLS: whoever sees one can't tell the next. Forgetting a device in
Devices, or one running out, makes another key, so the forgotten one can't follow the computer
for long; the others get it with their next `GET /v1/state`, over the network or the channel.
Until each has, the UUID of the key it has is announced too, from an advertisement of its own,
so one on Bluetooth alone still finds the computer; the forgotten one can follow it as long.
The keys before are kept in the same file, and each goes once no device has it. A device that
unpairs itself (`POST /v1/unpair`) leaves the key as it is.

```
epoch = floor(unix seconds / 900)
uuid  = HMAC-SHA256(key, "nihil-deck ble v2" 0x00 epoch), the epoch as 8 bytes big-endian:
        its first 16 bytes, with the version (8) and the variant set as RFC 9562 has them
```

```kotlin
fun bleUuid(key: ByteArray, epoch: Long): UUID {
    val mac = Mac.getInstance("HmacSHA256").apply { init(SecretKeySpec(key, "HmacSHA256")) }
    mac.update("nihil-deck ble v2\u0000".toByteArray())
    val hash = mac.doFinal(ByteBuffer.allocate(8).putLong(epoch).array())
    hash[6] = ((hash[6].toInt() and 0x0F) or 0x80).toByte()
    hash[8] = ((hash[8].toInt() and 0x3F) or 0x80).toByte()
    val bytes = ByteBuffer.wrap(hash, 0, 16)
    return UUID(bytes.long, bytes.long)
}
```

`ble` comes in the answer to `POST /v1/pair` and in `GET /v1/state`, when the computer is on
Bluetooth: `psm`, the `key` (base64url, 43 characters) and the `epoch` in seconds, `900`. A
device keeps the `key` of every answer, whatever asked for the state. A device looks for the UUIDs of the epoch before, this one and the next, on the computer's
clock: the `Date` of its last answer less the device's own time then, added to the device's
time. Clocks a quarter of an hour apart still meet, and a computer without NTP still works.
Each look makes its filters again, so a look after the turn of an epoch has the new ones. A
device found is kept until the epoch turns; one that takes the channel and then fails the pin
isn't the computer, and is passed over for a while.

The pin's UUID is the first 16 bytes of SHA-256 over `nihil-deck ble`, a zero byte and the pin
as the QR has it, version and variant set the same way. The pin is no secret, the certificate
going to whoever connects, so that UUID would tell the computer to whoever has seen it once.
It's announced too, from an advertisement of its own, only while:

- a code is open: the QR says it, as `ble`, and a phone that pairs over Bluetooth alone has
  nothing else to look for;
- a device paired before the rotating UUID hasn't taken the key. One that sends `"ble": 2`
  in `POST /v1/pair`, or asks `GET /v1/state?ble=2`, has; once every device has, it goes by
  itself. While it's announced, `ble` says it as `uuid`: a device not updated takes the
  computer as on Bluetooth only when that is its pin's.

Android 12 and later ask for `BLUETOOTH_SCAN` (with `neverForLocation`) and
`BLUETOOTH_CONNECT`:

```kotlin
val filters = uuids.map { ScanFilter.Builder().setServiceUuid(ParcelUuid(it)).build() }
val settings = ScanSettings.Builder().setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY).build()
scanner.startScan(filters, settings, found)             // found: the first result's device; then stop
val channel = device.createInsecureL2capChannel(psm)   // insecure: no bonding, TLS is the check
channel.connect()
```

The address changes with the UUID where the controller has extended advertising (Bluetooth
5), each advertisement a set with its own address. With legacy advertising the adapter keeps
one address until BlueZ's own 15 minutes run out, and that links the UUIDs. `sudo btmon` tells
which: `LE Set Extended Advertising Parameters`, and at each turn of an epoch `LE Set
Advertising Set Random Address` with a new address. The rotation hides the computer from
whoever listens to advertisements; whoever connects still reads the certificate, the same
every time.

TLS then goes over the channel's two streams, by an `SSLEngine` (the launcher's `TlsPipe`, in
`deck/Wire.kt`), and the pin is checked before anything is sent, as over the network. On top
goes HTTP/1.1 as over the network, a channel carrying one request after another until the
computer lets it go, 10 s after the last. It is slower than Wi-Fi: from a few hundred kilobits a
second to about a megabit, depending on the phone. That is enough for every request and the
trackpad, but a big file to Vector takes minutes, so the phone says so before sending.

The phone tries the network first, and Bluetooth when no address answers; once Bluetooth has
answered where the network didn't, it goes first for half a minute, so each request doesn't wait
for the network to fail. A watch tries its default network, then Bluetooth, then Wi-Fi asked
for. Preferences, Devices marks a device whose last request came over Bluetooth.

## Requests

HTTPS, HTTP/1.1, JSON in and out (`Content-Type: application/json`, a body of 4 KB at
most; Vector's and the probe's are the exceptions), read only once the token says who sends it. Connections
may be kept open; the computer closes them after 10 s idle, and after an answer that ends
one (a `401`, a `429`, a body too big), which then says `Connection: close`. It holds 32 at
once, from every phone together: one more is closed before its handshake.

Everything but `hello` and `pair` needs the token:

```
Authorization: Bearer <token>
```

### `GET /v1/hello`

No token. Whether it is there; which computer, the phone has from the QR.

```json
{ "deck": 1 }
```

### `POST /v1/pair`

No token.

```json
{ "code": "7JTX39F4", "device": "Phone", "ble": 2 }
```

```json
{ "token": "…43 characters…", "device": "3f9a1c2e", "name": "nihil",
  "ble": { "psm": 129, "key": "…43 characters…", "epoch": 900 } }
```

`device` is the phone's id on the computer; the name it sent is cut at 40 characters. `"ble":
2`: the phone looks for the rotating UUID. `ble` comes when the computer is on Bluetooth, with
`uuid` while the pin's is announced (Without a network: Bluetooth).
`403` `wrong` for a code that doesn't pair, wrong, run out or used alike: the answer says
nothing of when the computer is pairing. `429` `wait` past thirty wrong codes a minute.

### `GET /v1/apps`

The apps the launcher shows, by name.

```json
{ "apps": [ { "id": "zen-beta", "name": "Zen" }, { "id": "kitty", "name": "kitty" } ] }
```

### `GET /v1/apps/{id}/icon`

The app's icon as PNG (`Content-Type: image/png`), from the computer's icon theme: 128 px
when the theme draws it (SVG), or the theme's own PNG closest to 128, bigger ones first, so
scale it to fit. `404` when it has none. `{id}` percent-encoded. They change rarely: keep them.

### `GET /v1/favicon?url={url}`

The icon of a web's site, for the webs the phone keeps: the computer looks for it, so the
phone talks to no one else. `{url}` percent-encoded, http or https. On the site's home page
it takes an SVG (drawn at 128 px), the `apple-touch-icon` or the biggest icon it names, and
then `/favicon.ico` (the biggest PNG inside it). Only at public addresses, redirects too:
never this computer's network. `200` with the picture as it comes (`image/png`,
`image/jpeg`, `image/gif` or `image/webp`; scale it to fit), `404` when the site has none
the phone can draw (draw its letter), `400` for a URL that isn't one. The address is
checked where it connects, not only where the name pointed when looked up. The computer
keeps each site's icon, and each miss, a week, 500 sites at most: ask freely.

### `POST /v1/open`

An app, by its id:

```json
{ "app": "zen-beta" }
```

or a web page, in the computer's browser:

```json
{ "url": "https://nixos.org" }
```

`{ "ok": true }`; `404` an app the launcher doesn't have, `400` a page that is not
`http` or `https` (or has spaces, or is longer than 2048).

### `POST /v1/media`

What plays on the computer (the one playing, or the first player):

```json
{ "action": "toggle" }
```

`toggle`, `next` or `previous`. `{ "ok": true }`.

### `POST /v1/volume`

The output's volume, as the computer's keys turn it (with its OSD and sound):

```json
{ "action": "up" }
```

`up`, `down` (5 % each) or `mute` (on and off). It answers with the volume after:

```json
{ "level": 45, "muted": false }
```

### `POST /v1/lock`

Locks the screen. `{ "ok": true }`. Unlocking is only on the computer.

### Vector: `GET /v1/vector`, `GET /v1/vector/data`, `POST /v1/vector`

One thing at a time between the computer and the phone: a text, a picture, a video or any
file, 100 MB at most. Each side keeps only the last one it was sent, and a new one takes
its place.

The computer's is what was pasted or dropped on the dashboard's Vector, or sent with
`nihil-deck vector send`. `GET /v1/vector` describes it, `{ "id": "" }` with none:

```json
{ "id": "5c1e9a07d3b2f468", "kind": "image", "name": "image.png", "mime": "image/png", "size": 48213, "time": 1794012345, "now": 1794012410 }
```

`kind` is `text`, `image`, `video` or `file` (what came from a phone is an image, a video,
a text or a PDF only when its first bytes are, and otherwise `file`, with `mime`
`application/octet-stream`), and `time` when it came, by the computer's
clock (in seconds, as `now`, which the answer also has). With
`?since=<id>&wait=<seconds>` (50 at most) it answers when there is another than `since`, or
when the time is up: the phone keeps one open while it listens, and asks again with the id
it has. While one is open, and two minutes after, the phone counts as connected, and the
computer says it sent the thing to it.

`GET /v1/vector/data?id=<id>` gives the bytes, with their `Content-Type` and the name in
`Content-Disposition` (`filename*=UTF-8''…`); `404` `vector` when it is no longer that one.

`POST /v1/vector` gives the computer one: the bytes as the body, not JSON, with their
`Content-Type`, `Content-Length` and the name percent-encoded in `X-Vector-Name`
(`Vector_2026-11-14_09.30.00.txt` and the like without one; without control and format
characters, and cut at 240 bytes, keeping its extension). It answers with what it kept, as
`GET` does, and the dashboard shows it, with a notification of where it came from. `413`
`big` past 100 MB, `400` `body` without one, `409` `busy` while the same device sends another,
`507` `full` when it would leave the disk less than 1 GB; the connection closes after it.

On the computer they are in `~/.cache/nihil/vector/`, `out/` and `in/`, each with its
`.item.json`, and the shell uses them through the command:

```bash
nihil-deck vector send [FILE]   # a file, or what the clipboard holds (a file copied, a picture, a text)
nihil-deck vector text TEXT      # or -, to read it from stdin, as the shell does: no argument passes 128 KiB
nihil-deck vector copy          # what came, onto the clipboard: a text or a picture
nihil-deck vector save          # what came, into ~/Vector
nihil-deck vector open          # saved there, and opened: a picture, a video, a PDF or a text by its bytes and its name, the rest shown in its folder
nihil-deck vector clear
nihil-deck vector status
```

Copy, save, open and clear take what came out of `in/`. What a password manager copies
(`x-kde-passwordManagerHint`) is not sent.

### `POST /v1/caffeine`, `POST /v1/night`, `POST /v1/dnd`

Caffeine (the screen stays awake), night light and Do not disturb, as the quick settings turn
them:

```json
{ "action": "toggle" }
```

`on`, `off` or `toggle`. It answers with whether it is on after:

```json
{ "on": true }
```

### `GET /v1/state`

What plays and the volume, for the deck to show (each `null` when there is none), and
whether caffeine, night light and Do not disturb are on (left out when the shell doesn't say);
`ble`, as in `POST /v1/pair`, when the computer is on Bluetooth. `?ble=2`: the device looks for
the rotating UUID.

```json
{
  "media": { "title": "Song", "artist": "Someone", "player": "Spotify", "playing": true },
  "volume": { "level": 45, "muted": false },
  "caffeine": false,
  "night": true,
  "dnd": false,
  "ble": { "psm": 129, "key": "…43 characters…", "epoch": 900 }
}
```

### `GET /v1/probe?bytes={n}`, `POST /v1/probe`

For a device's network test, to measure how fast a way to the computer is. `GET` answers with
`n` zero bytes (`application/octet-stream`), 1 MB at most, whatever more it asks for; `POST`
reads a body of up to 1 MB and throws it away, `{ "bytes": 262144 }`. The connection stays
open after both. `400` `invalid` for an `n` that isn't a number, `413` `big` for a body past
1 MB.

### `POST /v1/unpair`

The phone forgets itself: its token stops working. `{ "ok": true }`.

## Errors

A status and `{ "error": "…" }`:

| Status | `error` | What to do |
|--------|---------|------------|
| 400 | `body`, `action`, `invalid` | A request it does not take |
| 401 | `unpaired` | The token is not known (forgotten in Preferences, or not seen in 90 days): drop it, offer to pair again |
| 403 | `wrong` | A code that doesn't pair (wrong, run out or used): show the QR again |
| 403 | `declined` | Pairing was not allowed, or not answered within 8 seconds, and its code is spent: say so, and pair again with a new one |
| 404 | `path`, `unknown`, `icon`, `cover`, `vector` | No such path, app, icon, cover or thing in Vector |
| 409 | `busy` | This device is already sending something to Vector |
| 413 | `big` | More than Vector takes, 100 MB, or the probe, 1 MB |
| 429 | `wait` | Ten failures (a token, a code) from that address in a minute, or thirty wrong codes from anyone: wait one. With IPv6, an address counts with the rest of its /64, which one device can take any of |
| 507 | `full` | The computer's disk has no room for it |
| 503 | `shell`, `volume`, `lock`, `trackpad`, `vector` | The shell (or the sound, the lock, the trackpad, Vector) is not answering |
| 503 | `access` | This session may not make the trackpad yet: log out and in once |

## On the device

- The token is a password: keep it encrypted (Android Keystore), never in logs.
- No pin, no request: a certificate that doesn't match is not the computer.
- A `401` means the computer forgot the phone: forget the token too.
- A device is the deck of one computer at a time. Once it pairs with another (or again with
  the same one), it sends `POST /v1/unpair` with the old token to the one before, when that
  one answers, and forgets it.

## The cover

`GET /v1/state` gives what plays a `cover`: a token that changes with its cover (empty
without one); the address stays on the computer. `GET /v1/cover?c=<token>` answers with the
image while that token is still the current one (404 otherwise): a local file the player
names, or an image fetched from a public address, 4 MB at most.

## The kanban

The dashboard's kanban (`services/Tasks.qml`, `~/.local/state/nihil/tasks.json`, version 3)
and the phone's are replicas of the same board. Each card is
`{ id, text, column, textStamp, placeStamp, rank }`: the stamps say when its text and its
place were last set, in the computer's milliseconds, and its place is its column and its
`rank` there, the number a column is in order by. A card put somewhere gets a rank between
its neighbours' (one less than the first, one more than the last); when two are too close for
one between, the whole column gets new ranks, as if moved then. A side from before ranks
leaves `rank` out, and its cards count as ranked by when they got to their column
(`placeStamp`). A removed card leaves `removed: { id: when }`, kept 60 days (the newest
10,000); a card a device brings that the computer doesn't know, and no one has changed in 60
days, stays out, as one removed before that, so a device that comes back from a drawer
doesn't bring back what was done with. Two boards merge
(`services/TaskMerge.js`, the same rules as the launcher's `core/TaskBoard.kt`): for each card
the text set last and the place set last win, and a removal wins over everything set before
it. With the same stamp, a place with a rank wins over one without, so a side from before
ranks doesn't undo an order. The merge gives the same board whichever way round and however
often, so two sides that both changed while apart each keep what the other did.

- `GET /v1/tasks`: the board, and `now`, the computer's clock.
- `POST /v1/tasks` with the phone's whole board (2 MB, 1000 cards and 10,000 removals at
  most, ids of 64 characters; a `rank`, when there is one, a finite number, and a whole one
  no further from 0 than 2^53; stamps whole milliseconds, a day ahead of the computer's clock
  at most, or `400`: one far ahead would win every merge from then on): the shell merges it
  in, through a file of the user's, and answers with the result and `now`. The phone merges
  that again (for what changed meanwhile) and stamps its own changes in the computer's time
  from then on.

## The trackpad

`GET /v1/trackpad?w=<width>&h=<height>&r=<resolution>`, with `Connection: Upgrade` and
`Upgrade: nihil-trackpad`, makes a touchpad on the computer (uinput, `NIHIL deck trackpad`)
`w` by `h` units, `r` of them a millimetre: the phone's screen as it is. `r` from 5 to 100,
each side from 10 to 500 mm. The computer's libinput takes it as any touchpad, with the
settings the laptop's has: a tap clicks, two fingers right-click and scroll, three
middle-click, a pinch zooms, and Hyprland's gestures run.

It answers `101 Switching Protocols` a quarter of a second later (libinput opens the new
touchpad meanwhile), and the connection is then the phone's frames, big-endian:

| Bytes | What |
|-------|------|
| 1 | The kind: `1` the fingers, `2` a keepalive |
| 4 | The phone's time, in milliseconds (a clock that only goes forward; it may wrap) |
| 1 | The fingers: how many touch now, 10 at most (kind `1` only) |
| 5 each | A finger: its id (Android's pointer id), then x and y in units, two bytes each |

A frame names every finger that touches: one it leaves out is up, and with none, all are.
The computer answers each keepalive with one byte, `2`. The phone sends one every second,
frames or not, so each side knows the other is there: after 4 s without either, the
computer lifts every finger and the touchpad goes, as when the connection closes. A new
stream from the same phone ends the one before.

The frames reach the touchpad 25 ms after the quickest of them came, as far apart as the
phone saw them: libinput reads speed from those times, and takes frames the network bunched
together for jumps. One that comes later still goes at once, and the ones after it close up
to their time again; none goes later than half a second after it came, and when 256 wait,
the oldest goes (each frame says where every finger is).

`400` `invalid` for a size it doesn't take or another protocol, `503` `access` when this
session may not make the touchpad yet (once after turning the deck on, until logging in
again), `503` `trackpad` when it can't.

The touchpad comes from `/dev/uinput`, which udev gives (`uaccess`) to the session at the
screen: to every program in it, not to the deck alone, as Steam's rules do for its
controllers. Any of them can make a keyboard and type into any window, past what Wayland keeps
apart, so with the deck on, a program run as the user is trusted as far as the user is.

## The watch

A watch has no camera for the QR. [NIHIL for Wear OS](https://github.com/poligle/Nihil-Wear)
takes the same invitation from `nihil-deck pair --json`, handed to it by adb (`nihil watch`,
or `tools/watch invite` in a checkout of the watch's repository), and pairs with
`POST /v1/pair` as the phone does, over the network or over Bluetooth straight to this
computer: to this computer it is one more device, listed and forgotten as a phone is. It
reaches the computer over its default network, usually the phone's Bluetooth, then over
Bluetooth straight to it, then over Wi-Fi asked for.
