#!/bin/zsh
set -eu
umask 077

package_dir=${0:A:h}
app_source="$package_dir/Floatnote.app"
app_dir="$HOME/Applications"
app_destination="$app_dir/Floatnote.app"
host_dir="$HOME/Library/Application Support/BraveSoftware/Brave-Browser/NativeMessagingHosts"
# Some Brave builds look up user-level hosts in Chromium's Chrome directory.
fallback_host_dir="$HOME/Library/Application Support/Google/Chrome/NativeMessagingHosts"
host_name="com.floatnote.bridge"

if [[ ! -x "$app_source/Contents/MacOS/FloatnoteBridge" ]]; then
  print -u2 "Unzip the complete Floatnote download and run the installer beside Floatnote.app."
  exit 1
fi

printf 'Paste the Floatnote extension ID shown in Brave and press Return: '
IFS= read -r extension_id
if [[ ! "$extension_id" =~ '^[a-p]{32}$' ]]; then
  print -u2 "The extension ID must be 32 lowercase letters from a through p. Copy it from Floatnote in Brave."
  exit 1
fi

mkdir -p "$app_dir" "$host_dir" "$fallback_host_dir"
staging_dir=$(/usr/bin/mktemp -d "$app_dir/.floatnote-install.XXXXXXXX")
manifest=$(/usr/bin/mktemp "$host_dir/.floatnote-manifest.XXXXXXXX")
fallback_manifest=$(/usr/bin/mktemp "$fallback_host_dir/.floatnote-manifest.XXXXXXXX")
installed_app=no
completed=no
cleanup() {
  /bin/rm -f "$manifest" "$fallback_manifest"
  if [[ "$completed" = no ]]; then
    if [[ "$installed_app" = yes ]]; then
      /bin/mv "$app_destination" "$staging_dir/failed.app"
    fi
    if [[ -d "$staging_dir/previous.app" ]]; then
      /bin/mv "$staging_dir/previous.app" "$app_destination"
    fi
  fi
  /bin/rm -rf "$staging_dir"
}
trap cleanup EXIT

/usr/bin/ditto "$app_source" "$staging_dir/Floatnote.app"
/usr/bin/codesign --verify --deep --strict "$staging_dir/Floatnote.app"

/usr/bin/plutil -create xml1 "$manifest"
/usr/bin/plutil -insert name -string "$host_name" "$manifest"
/usr/bin/plutil -insert description -string "Open the Floatnote Mac scratchpad" "$manifest"
/usr/bin/plutil -insert path -string "$app_destination/Contents/MacOS/FloatnoteBridge" "$manifest"
/usr/bin/plutil -insert type -string stdio "$manifest"
/usr/bin/plutil -insert allowed_origins -array "$manifest"
/usr/bin/plutil -insert allowed_origins.0 -string "chrome-extension://$extension_id/" "$manifest"
/usr/bin/plutil -convert json "$manifest"
/bin/cp "$manifest" "$fallback_manifest"

if [[ -e "$app_destination" ]]; then
  /bin/mv "$app_destination" "$staging_dir/previous.app"
fi
/bin/mv "$staging_dir/Floatnote.app" "$app_destination"
installed_app=yes
/bin/mv -f "$manifest" "$host_dir/$host_name.json"
/bin/mv -f "$fallback_manifest" "$fallback_host_dir/$host_name.json"
completed=yes

print "Floatnote is installed. Click its toolbar icon in Brave to open the floating note."
print "If macOS blocks the app, review the Floatnote entry in System Settings → Privacy & Security."
