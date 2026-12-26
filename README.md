This repository hosts automated CI jobs for compiling [Moonlight Qt](https://github.com/moonlight-stream/moonlight-qt) third-party dependencies for Windows, macOS, and Steam Link platforms.

The Windows x64 and universal macOS archives include a private `knightbus/`
directory for optional USB forwarding. To stage only this directory in a fresh
output tree, run `bash package-knightbus.sh macos-universal` on macOS or
`bash package-knightbus.sh windows-x64` in Git Bash on Windows. The optional
second argument selects the output directory (default `output`).

On Windows the script downloads the [KnightBus v0.2.0-rc.2 SDK](https://github.com/marcosmmb/knightbus/releases/tag/v0.2.0-rc.2)
and checks its pinned SHA-256 digest before extraction.

On macOS the script builds a pinned KnightBus revision until the SDK release
includes one-session storage approval. Install rustup, Python 3.11 or newer and
the Apple command line tools. The script installs the required Rust targets
and runtime license documentation, builds a universal library for Intel and
Apple silicon, and includes headers and license notices for both targets.
Native USB permissions, drivers and privileged helpers may still be required.
