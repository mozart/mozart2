# Mozart 1.4 documentation sources

This directory holds the SGML sources of part of the Mozart 1.4.0
documentation, copied from the Mozart 1.x repository:

- repository: https://github.com/mozart/mozart
- commit: 240ec61e71575eac3b7e25ae5124a79870ec1389 (2018-09-15)
- directories: `doc/base` (The Oz Base Environment), `doc/system`
  (System Modules), `doc/op` (Open Programming in Mozart) and `doc/apptut`
  (Application Programming), plus `doc/ozdoc.dtd` and `doc/ozdoc.dcl`.
  Images and Makefiles are left out.

The rendered HTML of these documents is at
http://mozart2.org/mozart-v1/doc-1.4.0/ (sources in
https://github.com/mozart/mozart.github.io).

These files are under the Mozart 1.x license, in `LICENSE`.

## Why they are here

They are the most precise definition of the Oz API that Mozart2 is meant to
implement.  `platform-test/doc/generate.py` reads them and generates tests
that check that every documented procedure, class method and property
exists in Mozart2, and that the documented examples give the documented
results.  Known differences are listed in `platform-test/doc/known-gaps.txt`.
See `platform-test/doc/README.md`.

## Editing

Do not edit these files, except to fix an error in the documentation.  When
you do, explain the fix in the commit message and add it to the list below,
so that the files can still be compared with the upstream ones.

### Errata

- `base/records.sgml`, `Record.waitOr`: the three examples opened with
  `<<<` but closed with `>>`.
- `apptut/conc-patterns.sgml`, the implementation of `ForAll`: the body
  applied `P` to `X`, a variable that is not declared, instead of to the
  head `H` of the list (`{P X}` is now `{P H}`).
