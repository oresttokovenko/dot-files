#!/bin/sh
# Builds ~/Applications/Open in Neovim.app and makes it the default opener for
# .json and .txt files, so double-clicking one in Finder opens Neovim in Ghostty.
# Uses only tools that ship with macOS, so it works before setup.sh has run.
set -eu

APP="$HOME/Applications/Open in Neovim.app"
ID=local.open-in-neovim
PLIST="$APP/Contents/Info.plist"

mkdir -p "$HOME/Applications"
rm -rf "$APP"

# -e passes the paths through as arguments and quits that Ghostty instance when
# nvim exits. zsh -lic loads .zshrc, which puts bob's nvim on PATH.
osacompile -o "$APP" <<'EOF'
on open theFiles
	set args to ""
	repeat with f in theFiles
		set args to args & " " & quoted form of POSIX path of f
	end repeat
	do shell script "open -na Ghostty --args -e /bin/zsh -lic 'exec nvim \"$@\"' zsh" & args
end open
EOF

plutil -insert CFBundleIdentifier -string "$ID" "$PLIST"
plutil -insert LSUIElement -bool true "$PLIST"
plutil -replace CFBundleDocumentTypes -json '[{"CFBundleTypeRole":"Viewer","LSHandlerRank":"Alternate","LSItemContentTypes":["public.json","public.plain-text"]}]' "$PLIST"
codesign -fs - "$APP" # editing Info.plist broke osacompile's signature

LSR=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
"$LSR" -f "$APP"

# Same effect as Finder's Get Info > Open With > Change All.
osascript -l JavaScript - "$ID" <<'EOF'
ObjC.import('CoreServices')
function run([id]) {
  for (const uti of ['public.json', 'public.plain-text']) {
    const st = $.LSSetDefaultRoleHandlerForContentType($(uti), 0xFFFFFFFF, $(id))
    if (st) throw new Error(`setting default for ${uti} failed: ${st}`)
  }
}
EOF
