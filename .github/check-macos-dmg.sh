#!/usr/bin/env bash
# Checks that the Mozart2.app of the .dmg $1 runs on a Mac without Homebrew's
# libraries: hides the Homebrew packages $2... (until the script exits), then
# compiles and runs an Oz program and starts ozwish from the mounted image.
set -euo pipefail
dmg="$1"
shift

work="$(mktemp -d)"
mnt="$work/mnt"
hidden=()
cleanup() {
  hdiutil detach -quiet "$mnt" || true
  for cellar in "${hidden[@]+"${hidden[@]}"}"; do
    mv "$cellar.hidden" "$cellar"
  done
}
trap cleanup EXIT

mkdir "$mnt"
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mnt" "$dmg"
app="$mnt/Mozart2.app"
res="$app/Contents/Resources"
test -x "$app/Contents/MacOS/Mozart2"
test -f "$app/Contents/Info.plist"
test -L "$mnt/Applications"

# Every binary only uses system libraries and libraries of the bundle, and
# has a valid signature.
status=0
for f in "$res"/bin/* "$res"/lib/*.dylib; do
  file -b "$f" | grep -q Mach-O || continue
  codesign --verify "$f" || status=1
  foreign="$(otool -L "$f" | tail -n +2 \
    | grep -v -E '^[[:space:]]+(/usr/lib/|/System/|@loader_path/|@rpath/)' || true)"
  if [ -n "$foreign" ]; then
    echo "::error::$f uses libraries from outside the bundle:"
    echo "$foreign"
    status=1
  fi
done
[ "$status" -eq 0 ]

for package in "$@"; do
  cellar="$(brew --cellar "$package")"
  mv "$cellar" "$cellar.hidden"
  hidden+=("$cellar")
done

# Like timeout(1), which macOS does not have.
run() { perl -e 'alarm shift; exec @ARGV or die "$ARGV[0]: $!\n"' 120 "$@"; }

cd "$work"
cat > hello.oz <<'EOF'
functor
import
   System
   Application
define
   {System.showInfo 'Hello from '#{Value.toVirtualString 100000000000000000000+1 1 1}}
   {Application.exit 0}
end
EOF
run "$res/bin/ozc" -c hello.oz -o hello.ozf
output="$(run "$res/bin/ozengine" hello.ozf)"
echo "$output"
[ "$output" = "Hello from 100000000000000000001" ]

# ozwish evaluates its standard input; Tk_Init fails without tk.tcl.
output="$(printf '%s\n' 'puts "[info library] $tk_library"' 'exit' | run "$res/bin/ozwish")"
echo "$output"
# (Tcl may spell the path of the mount point differently: /var -> /private/var)
case "$output" in
  */Mozart2.app/Contents/Resources/lib/tcl8.6\ */Mozart2.app/Contents/Resources/lib/tk8.6) ;;
  *) echo "::error::ozwish does not use the Tcl/Tk scripts of the bundle"; exit 1 ;;
esac
