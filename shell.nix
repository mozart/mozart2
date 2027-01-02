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
# in sync.  nixpkgs is pinned (to nixos-26.11), so that everyone and CI get the
# same tools.  Pass `--arg pkgs 'import <nixpkgs> {}'` to use another one.
{ pkgs ? import (fetchTarball {
    url = "https://github.com/NixOS/nixpkgs/archive/32495c760d5d963a175b0048d9447612acc3574f.tar.gz";
    sha256 = "03c502adaal1jwyas3812a7w56gg81b88wxgdc1l4wg6jjg3004x";
  }) { } }:

let
  mozart = pkgs.mozart2;
  # The source generator only compiles with this major version of Clang: port
  # vm/generator and regenerate the `cached` directories when changing it.
  llvm = pkgs.llvmPackages_21;
in
(pkgs.mkShell.override { stdenv = llvm.stdenv; }) {
  inputsFrom = [ mozart ];

  packages = with pkgs; [
    ninja
    python3        # generates platform-test/doc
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
