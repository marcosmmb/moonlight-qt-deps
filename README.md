This repository hosts automated CI jobs for compiling [Moonlight Qt](https://github.com/moonlight-stream/moonlight-qt) third-party dependencies for Windows, macOS, and Steam Link platforms.

The Windows x64 and universal macOS archives include a private `knightbus/`
directory for optional USB forwarding. To stage only this directory in a fresh
output tree, run `bash package-knightbus.sh macos-universal` on macOS or
`bash package-knightbus.sh windows-x64` in Git Bash on Windows. The optional
second argument selects the output directory (default `output`).

The script verifies the pinned release archives and packages both Mac slices,
headers and redistribution notices. Update the version and hashes together.
The service and drivers are installed separately.
