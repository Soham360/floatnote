# Floatnote

Floatnote is an always-on-top macOS scratchpad you can open from Brave in one click. The native panel keeps your note in view when you switch apps. It autosaves locally and can export plain text.

## Build and set up

1. On macOS, install Xcode or its command-line tools and run `./build-macos.sh` from the repository root. This builds an ad-hoc-signed app for Apple silicon and Intel Macs running macOS 13 or later.
2. In `brave://extensions`, enable Developer mode and load the repository's `Floatnote` folder as an unpacked extension. For an existing installation, update its original files and reload it to keep the original extension ID.
3. Click Floatnote in Brave and copy the extension ID shown on the setup page.
4. Run `./build/Floatnote-for-Brave/Install Floatnote.command` and paste the ID. Click the Floatnote toolbar button again to open your note.

The installer adds the app to your personal Applications folder and registers its native messaging host for the extension ID you enter. Note text stays on your Mac. The browser copy of a previous Floatnote scratchpad is available from the extension's options page.

The build also creates `build/Floatnote-for-Brave.zip`, which contains the app, extension, installer, and setup instructions.
