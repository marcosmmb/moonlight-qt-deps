This repository hosts automated CI jobs for compiling [Moonlight Qt](https://github.com/moonlight-stream/moonlight-qt) third-party dependencies for Windows, macOS, and Steam Link platforms.

The Windows x64 and universal macOS archives include a private `knightbus/`
directory for optional USB forwarding. To stage only this directory in a fresh
output tree, run `bash package-knightbus.sh macos-universal` on macOS or
`bash package-knightbus.sh windows-x64` in Git Bash on Windows. The optional
second argument selects the output directory (default `output`).

The script downloads the [KnightBus v0.2.0-rc.2 SDK](https://github.com/marcosmmb/knightbus/releases/tag/v0.2.0-rc.2)
and verifies each archive against its pinned SHA-256 checksum before extraction.
It packages the runtime, headers and license notices. On macOS it combines
the Intel and Apple silicon libraries and includes notices for both architectures.
Native USB permissions, drivers and privileged helpers may still be required.
