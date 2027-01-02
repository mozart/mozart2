# Tests generated from the Mozart 1.4 documentation

`doc/mozart-1.4` holds the SGML sources of the Mozart 1.4 reference
documentation (base environment, system modules, Open Programming and
Application Programming tutorials).  `generate.py` reads them and writes the
tests of this directory:

| File             | Checks                                                     |
|------------------|------------------------------------------------------------|
| `api_surface.oz` | every documented procedure, value and class method exists, with the documented arity; every documented base environment variable exists; unsupported modules say so |
| `properties.oz`  | every documented property exists                           |
| `examples.oz`    | the documented examples give the documented results       |
| `api_tk.oz`      | the same as `api_surface.oz` for Tk and TkTools            |
| `tutorials.oz`   | the code of the Open Programming and Application Programming tutorials runs and gives the documented results |

`api_tk.oz` needs a display and `<home>/bin/ozwish`, so ctest does not run
it.  Run it by hand (see "Running the tests").

The generated files are committed.  Do not edit them: edit `known-gaps.txt`,
`examples.txt` or `tutorials.txt` and run

    python3 platform-test/doc/generate.py

CI builds the target `check-generated`, which runs `generate.py --check` and
fails if the committed files are out of date.  `generate.py --list` prints
everything it extracts from the documentation.

## Known gaps: `known-gaps.txt`

Every difference between Mozart2 and the documentation is listed in
`known-gaps.txt`, with one of these statuses:

- `missing`: not implemented yet.  The test is an expected failure (xfail).
- `unsupported`: deliberately not implemented.  The test checks that the item
  is absent; a module must raise a `notSupported` error when it is linked.
- `unsupported-pending`: deliberately not implemented, but not explicit yet.
  The `unsupported` test is an xfail.
- `erratum arity=N`: the documentation is wrong.  Also fix the SGML if the
  error breaks the extraction, and list the fix in `doc/mozart-1.4/README.md`.
- `skip`: no test, for a reason given in the file.

`platform-test/base/known_stubs.oz` holds the same kind of xfail tests, written
by hand, for behaviours that the generator cannot check: procedures that
exist but do not do what the documentation says.

## Tutorials: `tutorials.txt`

`generate.py` extracts the code of the tutorials of `doc/mozart-1.4/op` and
`doc/mozart-1.4/apptut`: the chunks of their literate programs (named
pieces of code, assembled into whole programs by `<chunk.ref/Name/`), the
`<<<...>>>` and `<code display>` blocks, and the files shown with
`<code.extern>`.  `tutorials.txt` turns them into tests: a test is Oz code
that may refer to snippets with `<chunk.ref/Name/`, runs in a temporary
directory, and must browse values matching an Oz pattern.  A snippet that
cannot run here (Tk, network, distribution, Search, native functors) is
skipped with a reason; one that should run but fails is an `xfail` with the
reason.  Every snippet must be tested, used by a test, or skipped: the
header of `tutorials.txt` explains the format.  Shell commands, program
outputs, other languages and schemas with placeholders are skipped
automatically.

## Expected failures

A test with a field `xfail:Reason` is an expected failure.  The runner,
`platform-test/simple_runner.oz`, prints for each test one of

- `OK`: passed
- `FAIL`: failed, or blocked longer than its timeout (120 s, or the field
  `timeout:Milliseconds`)
- `XFAIL`: an expected failure failed, with the exception it got
- `XPASS`: an expected failure passed

and fails if any test is `FAIL` or `XPASS`.  An `XPASS` means that a gap was
closed: remove its line from `known-gaps.txt` (or its `xfail` field) and
regenerate.

## Closing a gap

1. Delete the line of the gap in `known-gaps.txt`, or the `xfail:` field of
   the test in `platform-test/base/known_stubs.oz`.
2. Run `python3 platform-test/doc/generate.py`.
3. Build and run the test: it must fail.
4. Implement, following the Mozart 1.4 documentation in `doc/mozart-1.4`.
   The Mozart 1.x implementation, at https://github.com/mozart/mozart
   (`share/lib`, `platform/emulator`), shows what it did when the
   documentation is not precise.
5. Build and run the tests: they must pass, with no `FAIL` and no `XPASS`.
6. Add tests of the behaviour (not only of the presence) next to the related
   tests, for example in `platform-test/base/`.

## Building

Mozart2 builds with CMake and Ninja; the tools can come from Nix:

    nix-shell <shell.nix> --arg pkgs 'import <nixpkgs> {}' --run \
      'cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release \
         -DMOZART_BOOST_USE_STATIC_LIBS=OFF -DBoost_USE_STATIC_LIBS=OFF &&
       ninja -C build'

A full build takes about 20 minutes; after a change, `ninja -C build` only
rebuilds what depends on it.

The C++ code of the builtins (`vm/vm/main/modules/*.hh`,
`vm/boostenv/main/modos.hh`) goes through a generator, whose output is
committed in `vm/*/main/cached`.  After adding or changing a builtin, update
it from a build directory configured with `-DMOZART_CACHED_BUILD=OFF` (this
needs clang and LLVM):

    cmake -S . -B build-gen -G Ninja -DMOZART_CACHED_BUILD=OFF ...
    ninja -C build-gen update-cached-sources

and commit the changes of `vm/*/main/cached`.

## Running the tests

    ninja -C build platform-test
    ctest --test-dir build --output-on-failure -R 'doc|known_stubs'

or one file, with its output:

    build/boosthost/emulator/ozemulator --home build \
      build/platform-test/simple_runner.ozf build/platform-test/doc/api_surface.ozf

`api_tk.oz` is not compiled by the build:

    mkdir -p build/bin && ln -sf ../wish/ozwish build/bin/ozwish
    build/boosthost/emulator/ozemulator --home build x-oz://system/Compile.ozf \
      -c platform-test/doc/api_tk.oz -o /tmp/api_tk.ozf
    build/boosthost/emulator/ozemulator --home build \
      build/platform-test/simple_runner.ozf /tmp/api_tk.ozf
