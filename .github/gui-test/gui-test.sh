#!/usr/bin/env bash
# GUI smoke test of an installed Mozart, on Linux and macOS: starts the Oz
# Programming Interface (Emacs), presses C-. C-b in a buffer that holds
# {Browse lol}, and waits for the Oz Browser window.  Key presses go through
# the window system, as a user's would.
#
#   Linux:  gui-test.sh            runs `oz` from the PATH, on $DISPLAY
#                                  (use xvfb-run; needs openbox, xdotool,
#                                  imagemagick and a GUI Emacs)
#   macOS:  gui-test.sh APP        opens APP (Mozart2.app) as the Finder
#                                  would; needs /Applications/Emacs.app
#
# Screenshots and Emacs reports go to $GUI_TEST_OUT.
# Written for bash 3.2, which macOS still ships.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
: "${GUI_TEST_OUT:?}"
mkdir -p "$GUI_TEST_OUT"
work=$(mktemp -d)   # mode 700, as Emacs wants for its server file
cp "$here/test.oz" "$work/"
export GUI_TEST_SERVER="$work/server"

case "$(uname -s)" in
  Linux)
    emacsclient=emacsclient
    shot() { import -window root "$GUI_TEST_OUT/$1.png" || true; }
    windows() { xdotool search --onlyvisible --name . getwindowname %@ 2>/dev/null || true; }
    start() {
      openbox >/dev/null 2>&1 &
      sleep 2
      echo "oz: $(command -v oz)"
      oz -l "$here/harness.el" "$work/test.oz" &
    }
    focus_emacs() {
      xdotool windowactivate --sync "$(xdotool search --onlyvisible --class Emacs | head -n1)"
    }
    type_feed_buffer() { xdotool key --clearmodifiers ctrl+period ctrl+b; }
    ;;
  Darwin)
    app=${1:?usage: gui-test.sh Mozart2.app}
    emacsclient=/Applications/Emacs.app/Contents/MacOS/bin/emacsclient
    [ -x "$emacsclient" ] ||
      emacsclient=$(find /Applications/Emacs.app -name emacsclient -type f -perm -u+x | head -n1)
    shot() { screencapture -x "$GUI_TEST_OUT/$1.png" || true; }
    # Window titles from CoreGraphics (needs only the screen recording
    # permission, which screencapture needs too) and from System Events
    # (needs accessibility, which some runner images deny to osascript).
    windows() {
      {
        osascript -l JavaScript -e 'ObjC.import("CoreGraphics");
          ObjC.deepUnwrap(ObjC.castRefToObject(
            $.CGWindowListCopyWindowInfo($.kCGWindowListOptionOnScreenOnly, 0)))
            .map(w => w.kCGWindowName).filter(n => n).join("\n")' 2>&1
        osascript -e 'tell application "System Events" to get name of every window of every process' \
          2>&1 | tr ',' '\n'
      } | sed 's/^ *//' | grep . || true
    }
    start() {
      echo "app: $app"
      open -n -a "$app" --env "GUI_TEST_OUT=$GUI_TEST_OUT" --env "GUI_TEST_SERVER=$GUI_TEST_SERVER" \
        --args -l "$here/harness.el" "$work/test.oz"
    }
    focus_emacs() { osascript -e 'tell application "Emacs" to activate'; }
    type_feed_buffer() {
      osascript -e 'tell application "System Events"' \
        -e 'keystroke "." using control down' -e 'delay 0.3' \
        -e 'keystroke "b" using control down' -e 'end tell'
    }
    ;;
  *) echo "unsupported system: $(uname -s)" >&2; exit 2 ;;
esac

# Like timeout(1), which macOS does not have: a busy or blocked Emacs must
# not hang the test.
with_timeout() { perl -e 'alarm shift; exec @ARGV or die "$ARGV[0]: $!\n"' "$@"; }
ec() { with_timeout 15 "$emacsclient" -f "$GUI_TEST_SERVER" --eval "$1" 2>/dev/null; }
report() { ec "(gui-test-report \"$1\")" >/dev/null || true; }
fail() {
  echo "::error::$1"
  echo "Windows:"; windows
  exit 1
}
wait_for() { # seconds, then a command that must succeed
  local n=$1 i=0; shift
  while [ $i -lt "$n" ]; do "$@" && return 0; sleep 1; i=$((i + 1)); done
  return 1
}
# shellcheck disable=SC2329 # called through wait_for
emacs_up() { [ "$(ec t)" = t ]; }
# shellcheck disable=SC2329
compiler_ready() { [ "$(ec '(gui-test-ready)')" = t ]; }
# shellcheck disable=SC2329
browser_shown() { windows | grep -qx 'Oz Browser'; }

start

echo "Waiting for Emacs"
wait_for 90 emacs_up || { shot 01-no-emacs; fail "Emacs did not start"; }
echo "Waiting for the Oz compiler"
wait_for 120 compiler_ready ||
  { shot 01-no-compiler; report 01-no-compiler; fail "the Oz compiler did not connect"; }
shot 01-started; report 01-started

selected=$(ec '(gui-test-selected)')
echo "selected buffer: $selected"
if [ "$selected" != '"test.oz"' ]; then
  echo "::warning::Emacs opened $selected instead of test.oz; selecting test.oz"
  ec '(gui-test-select-file)' >/dev/null
fi

focus_emacs
sleep 1
echo "Typing C-. C-b"
type_feed_buffer
sleep 2
shot 02-keys-sent

if wait_for 90 browser_shown; then
  sleep 3
  shot 03-browser; report 03-browser
  echo "The Oz Browser opened"
  exit 0
fi

shot 03-no-browser; report 03-no-browser
if [ "$(ec '(gui-test-fed-p)')" = t ]; then
  fail "C-. C-b ran oz-feed-buffer, but no Browser window appeared"
fi
echo "::error::the key presses did not run oz-feed-buffer; trying from inside Emacs"
ec '(gui-test-fallback)' >/dev/null || true
if wait_for 60 browser_shown; then
  echo "::error::the Browser opens when Emacs replays C-. C-b itself: key delivery is at fault"
fi
shot 04-fallback; report 04-fallback
fail "no Browser window"
