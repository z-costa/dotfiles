#!/usr/bin/env bash
# Saves or applies Rex's appearance settings (macOS).
#
# Rex keeps them in its preferences next to window positions, session history
# and server settings, so only the keys listed here are saved.
set -euo pipefail

domain=com.superlogical.rex
file="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/settings.plist"

keys='Workspace.animationStyle
Workspace.appIcon
Workspace.appearance
Workspace.customThemes
Workspace.darkThemeID
Workspace.experiments.isAdvancedAppearanceEnabled
Workspace.interfaceStyle
Workspace.lightThemeID
Workspace.paneDensity
Workspace.prefersSampledPaneRim
Workspace.quickTerminalStyle
Workspace.quickTerminalTransparencyPercent
Workspace.sidebarPosition
Workspace.tabBarEdge
Workspace.tabIconTintMode
Workspace.tabStyle
Workspace.terminalFallbackFontNames
Workspace.terminalFontName
Workspace.terminalFontPointSize
Workspace.toolbarBehavior
Workspace.usesAdvancedCustomization
Workspace.usesPaneGlass
Workspace.windowBlurPercent
Workspace.windowTransparencyPercent'

top_level_keys() {
  plutil -convert xml1 -o - "$1" | sed -n $'s/^\t<key>\\(.*\\)<\\/key>$/\\1/p'
}

case ${1:-} in
  export)
    tmp=$(mktemp)
    trap 'rm -f "$tmp"' EXIT
    defaults export "$domain" "$tmp"
    top_level_keys "$tmp" | while IFS= read -r key; do
      if ! grep -qxF -- "$key" <<<"$keys"; then
        /usr/libexec/PlistBuddy -c "Delete ':$key'" "$tmp"
      fi
    done
    if extra=$(top_level_keys "$tmp" | grep -vxF -- "$keys"); then
      echo "Not saved, unexpected keys left: $extra" >&2
      exit 1
    fi
    plutil -convert xml1 -o "$file" "$tmp"
    echo "Saved $(top_level_keys "$file" | wc -l | tr -d ' ') settings to $file"
    ;;
  import)
    if pgrep -xq Rex; then
      echo "Quit Rex first, or it may overwrite the settings." >&2
      exit 1
    fi
    defaults import "$domain" "$file"
    echo "Applied Rex settings. Open Rex to see them."
    ;;
  *)
    echo "Usage: $0 export|import" >&2
    exit 2
    ;;
esac
