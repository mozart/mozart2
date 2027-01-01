# Mozart2 Continuous Integration

CI runs on GitHub Actions, see [.github/workflows/ci.yml](.github/workflows/ci.yml).
It runs on pull requests, on pushes to `master`, and on `v*` tags. Other branches
can be run by hand (*Run workflow* in the Actions tab, or `gh workflow run CI
--ref <branch>`).

Compiled Oz code (`.ozf` files) does not depend on the platform, so the
pipeline builds it only once:

1. **Linux x86_64** does a full build: bootcompiler, VM, the whole library,
   the platform tests, the VM unit tests (`vmtest`), and the `.deb`/`.tar.gz` packages. The `.ozf`, `.elc`
   and image files of its build tree are published as the `mozart2-ozf`
   artifact.
2. **Linux arm64, macOS arm64, macOS x86_64 and Windows x86_64** only build the
   native executables (`ozemulator`/`ozengine`, `ozwish`, the `vmtest` unit
   tests, and on Windows `ozc` and `oz`). They unpack `mozart2-ozf` into their build tree, run the
   platform tests with `ctest`, and package the result. They are configured
   with `CMAKE_SKIP_INSTALL_ALL_DEPENDENCY=ON`, so installing and packaging do
   not rebuild the `.ozf` files.

The macOS jobs also build a `.dmg` with the `Mozart2.app` application. They
configure with `MOZART_BUNDLE_DEPENDENCIES=ON`, so that the packages include
Homebrew's libraries and the Tcl/Tk scripts, and
[check-macos-dmg.sh](.github/check-macos-dmg.sh) then runs the application
from the `.dmg` with these Homebrew packages hidden.

Each job then runs a GUI smoke test of the package it made, installed as
users install it: the `.deb` with `apt`, `Mozart2.app` copied from the
`.dmg` into `/Applications` (with Emacs.app from Homebrew), and the Windows
installer run silently (with GNU Emacs from ftp.gnu.org). The test starts the
Oz Programming Interface, presses `C-. C-b` in a buffer that holds
`{Browse lol}`, and waits for the Oz Browser window. The key presses go
through the window system: `xdotool` under Xvfb on Linux, System Events on
macOS, `keybd_event` on the Windows desktop of the runner. Screenshots of
each step, the Oz buffers and a log of the Emacs commands are uploaded as
`gui-test-<os>-<arch>` artifacts. See [.github/gui-test](.github/gui-test);
on Linux, `xvfb-run bash .github/gui-test/gui-test.sh` runs it against the
`oz` in the `PATH` (with `GUI_TEST_OUT` set to a directory for the results).

Each job uploads its packages as artifacts named after the files, e.g.
`mozart2-2.0.2-aarch64-darwin.tar.gz`. The Linux x86_64 job also uploads the
bootcompiler it built, `mozart2-<version>-bootcompiler.jar`: it does not depend
on the platform, and lets one build Mozart from source without sbt (copy it to
`bootcompiler/bootcompiler.jar` in the build directory). On every run, the *Release files* job
gathers them, checks that each platform produced its packages, and uploads a
`SHA256SUMS` file. Pushing a `v*` tag then creates a draft GitHub release
with these files, to be reviewed and published by hand.

## Generated files

The *Generated files* job fails if the generated files committed in the
repository are out of date: the C++ sources in `vm/*/main/cached`, and the tests
in `platform-test/doc`. It uses the tools pinned in [shell.nix](shell.nix), as
the generator of the C++ sources only compiles with one major version of Clang.
To run the same check, in `nix-shell`:

    cmake -S . -B build -G Ninja \
      -DMOZART_BOOST_USE_STATIC_LIBS=OFF -DBoost_USE_STATIC_LIBS=OFF
    cmake --build build --target check-generated

To update the files:

    cmake --build build --target update-generated

The same job makes the source archive, `mozart2-<version>-source.tar.gz`, with
the target `dist`. Unlike the "Source code" archives that GitHub adds to
releases, it contains the submodules, the C++ sources that the job generated,
and the version, which a build otherwise asks git. There is no release if
generating the files fails, or if the committed ones are out of date. `dist`
packs every file of the source directory: use it on a clean clone, with a
build directory outside of it.

## Windows

Windows builds use [MSYS2](https://www.msys2.org/) with the UCRT64
(MinGW-w64 GCC) environment. MSVC is not supported. Tcl/Tk 8.6 is built from
source into `C:\tcltk` (and cached), so that the Inno Setup installer can
bundle it. The installer does not include Emacs.

## macOS on Intel

On macOS x86_64, Boost is built from source into `~/boost` (and cached), with
only the libraries that Mozart uses: Homebrew no longer provides packages for
Intel Macs, and takes an hour to compile its own.

## Reproducing a job locally

On Linux:

    cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
    cmake --build build
    cmake --build build --target platform-test vmtest
    ctest --test-dir build --output-on-failure

## Security

The workflow is written so that untrusted code cannot get write access:

- pull requests use the `pull_request` event (never `pull_request_target`),
  so code from forks runs with a read-only token and without secrets;
- the token is read-only (`permissions: contents: read`), except in the
  release job, which only runs for `v*` tags, which only people with write
  access can push;
- third-party actions are pinned to full commit SHAs, updated through
  Dependabot pull requests ([.github/dependabot.yml](.github/dependabot.yml)),
  and downloaded sources (Tcl/Tk on Windows) are checked against SHA-256
  hashes.

Some protections are repository settings, not part of the workflow
(Settings > Actions > General):

- *Approval for running fork pull request workflows from contributors*:
  choose *Require approval for all external contributors*, so that a
  maintainer reviews the changes, workflow included, before CI runs them;
- *Workflow permissions*: choose *Read repository contents and packages
  permissions*, the default for workflows that do not set `permissions`;
- optionally, *Require actions to be pinned to a full-length commit SHA*.
