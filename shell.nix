# Development shell for building Mozart 2 with plain CMake.
#
# This only provides the toolchain and libraries; the build itself is not
# nixified:
#
#   nix-shell
#   cmake -S . -B build -G Ninja -DCMAKE_BUILD_TYPE=Release
#   ninja -C build
#
# Dependencies are taken from the nixpkgs `mozart2` package so that both stay
# in sync.  Pass `--arg pkgs 'import /path/to/nixpkgs {}'` to use a specific
# nixpkgs checkout.
{ pkgs ? import <nixpkgs> { } }:

let
  mozart = pkgs.mozart2;
  llvm = pkgs.llvmPackages;
in
(pkgs.mkShell.override { stdenv = llvm.stdenv; }) {
  inputsFrom = [ mozart ];

  packages = with pkgs; [
    ninja
    sbt            # rebuilds bootcompiler/bootcompiler.jar
    (pkgs.perf or linuxPackages.perf)
    hyperfine
  ];

  # Same reason as in the nixpkgs package: clang warns a lot about libstdc++.
  CXXFLAGS = "-Wno-braced-scalar-init";

  # The source generator (vm/generator) parses the VM headers with clang.  It
  # is only built with -DMOZART_CACHED_BUILD=OFF, to regenerate the `cached`
  # directories.  Its libraries are passed by path rather than added to the
  # packages: those would put the unwrapped clang++ first on PATH.
  LLVM_DIR = "${llvm.libllvm.dev}/lib/cmake/llvm";
  Clang_DIR = "${llvm.libclang.dev}/lib/cmake/clang";
}
