# croc

Yecatz uses the unmodified [schollz/croc](https://github.com/schollz/croc) executable
for cross-network file delivery. Encryption, rendezvous, integrity checks and
network transport are handled by croc, not a new Yecatz wire protocol.

The download fallback is pinned to **v11.6.7**. Its archive SHA-256 values in
`tools/bundle_croc.py` came from the official GitHub Release asset digests.
The builder first accepts a compatible locally installed executable of the same
version (or an explicitly selected `--source` / `YECATZ_CROC_PATH`), then the local vendor cache, then downloads from
the official Release URL only if `--download` was given. Downloaded archives are
verified before reading the single executable; no install script runs.

The MIT license is included alongside this notice. Source for the pinned release:
https://github.com/schollz/croc/tree/v11.6.7

## Integration

- macOS: `macos/CrocTransfer.swift`, executable at `Contents/Resources/croc`.
- Windows: `windows/croc_transfer.py`, executable in PyInstaller's resource root.
- A sender prepares a box, drops one regular file and receives a fresh eight-digit
  code. A receiver enters the code and selects a destination folder.
- Each operation has an isolated croc config directory. The code is supplied via
  `CROC_SECRET`; argv is a list and never interpolated into a shell command.
- Noninteractive stdin is closed, automatic file acceptance is explicit, croc
  clipboard writes and its update checks are disabled. Yecatz owns the cancel
  action and terminates the subprocess on cancel/quit or after 30 minutes.
- Receiving uses an empty temporary directory on the selected volume. Only one
  regular file is published, and an existing target is never overwritten.
- The default transport uses croc's public infrastructure. A campus can still
  block outbound traffic; successful LAN/local-relay tests do not establish that
  an arbitrary campus or a Windows machine has been tested.
- `YECATZ_CROC_RELAY=127.0.0.1:9009` is an optional override for developer tests or
  a self-hosted croc relay. Both peers must use the same override.

Official Tailcat alone exposes a `tc…` address (or DNS TXT name), not an eight-digit
pairing service. croc v11.6.7 can select its Tailcat-backed transport automatically
when available, while retaining croc's own relay fallback and short-code API.
Use matching current croc versions on both platforms when testing delivery.
