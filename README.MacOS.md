# Mozart 2 on macOS

Mozart 2 runs natively on Apple Silicon (arm64) and Intel (x86_64) Macs.

## Installing

1.  Install an Emacs application: [Aquamacs](https://aquamacs.org/) or
    [Emacs for Mac OS X](https://emacsformacosx.com/). Put it in the
    *Applications* folder (or in *Applications* in your home folder): Mozart
    looks for `Aquamacs.app` or `Emacs.app` there.
2.  Download the `.dmg` file for your Mac from the
    [releases](https://github.com/mozart/mozart2/releases):
    `mozart2-<version>-aarch64-darwin.dmg` for Apple Silicon (M1 and later),
    `mozart2-<version>-x86_64-darwin.dmg` for Intel.
3.  Open it and drag *Mozart2* onto the *Applications* folder.
4.  Open *Mozart2*. It starts Emacs with the Oz Programming Interface.

The application is not signed with an Apple Developer ID, so macOS blocks it
the first time it is opened. Close the warning (do not move the application
to the trash), then open *System Settings*, *Privacy & Security*, and click
*Open Anyway* next to the message about Mozart2. Confirm, and open Mozart2
again. Alternatively, run once in a terminal:

    xattr -dr com.apple.quarantine /Applications/Mozart2.app

To check the installation, type `{Browse 'Hello, World!'}` in the Oz buffer,
select it and choose *Oz*, *Feed Region* in the menu: the Browser window
shows the message.

The Mozart tools are in `/Applications/Mozart2.app/Contents/Resources/bin`.
Add this directory to your `PATH` to use `ozc` and `ozengine` in a terminal.
With the [Oz extension](https://marketplace.visualstudio.com/items?itemName=mozart-oz.vscode-oz)
of Visual Studio Code, set the path of `ozengine` in its settings to
`/Applications/Mozart2.app/Contents/Resources/bin/ozengine`.

## Building

Install the Xcode command line tools (`xcode-select --install`),
[Homebrew](https://brew.sh/), a Java runtime (CI uses 17) and the
dependencies:

    brew install cmake ninja boost gmp tcl-tk@8 emacs

Mozart uses the Tcl/Tk 8 API, and the Tcl/Tk framework that comes with
macOS is too old: its windows stay blank. CMake must be told to use
Homebrew's `tcl-tk@8`:

    git clone --recursive https://github.com/mozart/mozart2.git
    cd mozart2
    tk="$(brew --prefix tcl-tk@8)"
    cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
      "-DCMAKE_PREFIX_PATH=$tk;$(brew --prefix)" \
      "-DTCL_INCLUDE_PATH=$tk/include/tcl-tk" \
      "-DTK_INCLUDE_PATH=$tk/include/tcl-tk" \
      "-DTCL_LIBRARY=$tk/lib/libtcl8.6.dylib" \
      "-DTK_LIBRARY=$tk/lib/libtk8.6.dylib" \
      "-DTCL_TCLSH=$tk/bin/tclsh8.6"
    cmake --build build
    cmake --build build --target platform-test vmtest
    ctest --test-dir build --output-on-failure

`cmake --install build` then installs Mozart in `/usr/local` (change it with
`-DCMAKE_INSTALL_PREFIX=...`). This installation uses the Homebrew libraries.

## Packaging

The `.dmg` contains `Mozart2.app`, made by the CPack *Bundle* generator from
the files in [macos](macos). Configure with `-DMOZART_BUNDLE_DEPENDENCIES=ON`
so that installing copies the libraries from Homebrew (GMP, Tcl/Tk) and the
Tcl/Tk scripts into the installation, which then works on Macs without
Homebrew:

    cmake -S . -B build -DMOZART_BUNDLE_DEPENDENCIES=ON ... # as above
    cmake --build build
    cd build && cpack -G Bundle

CI builds the `.dmg` of both architectures this way, and checks that it works
with Homebrew's libraries hidden, see [README.CI.md](README.CI.md).
