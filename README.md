This repository hosts automated CI jobs for compiling [Moonlight Qt](https://github.com/moonlight-stream/moonlight-qt) third-party dependencies for Windows, macOS, and Steam Link platforms.

The Windows x64 and universal macOS archives include a private `knightbus/`
directory for optional USB forwarding. To stage only this directory in a fresh
output tree, run `bash package-knightbus.sh macos-universal` on macOS or
`bash package-knightbus.sh windows-x64` in Git Bash on Windows. The optional
second argument selects the output directory (default `output`).

The script builds a pinned KnightBus commit with Python 3 and rustup, packages
the runtime, headers and license notices, and combines both Mac architectures.
Windows requires the x64 MSVC build tools and a native Python installation.
This revision supports USB activities inside Moonlight without a separate
KnightBus service. Native device permissions and platform drivers still apply.
