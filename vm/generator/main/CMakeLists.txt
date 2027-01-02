
find_package(LLVM REQUIRED CONFIG)
message(STATUS "Found LLVM ${LLVM_PACKAGE_VERSION}")
message(STATUS "Using LLVMConfig.cmake in: ${LLVM_DIR}")

find_package(Clang REQUIRED CONFIG)
message(STATUS "Found Clang using ClangConfig.cmake in: ${Clang_DIR}")

# The C++ API of Clang changes in every major version: the generator has to be
# ported to each.  After porting it, change the version here and in shell.nix,
# and build update-cached-sources.
set(GENERATOR_CLANG_VERSION 21)
set(GENERATOR_CLANG_HELP
  "The nix-shell of shell.nix provides the right one. Otherwise, set LLVM_DIR, \
Clang_DIR and clang_bin. Building Mozart itself does not need the generator: \
leave MOZART_CACHED_BUILD on.")

if(NOT LLVM_VERSION_MAJOR EQUAL GENERATOR_CLANG_VERSION)
  message(FATAL_ERROR
    "The source generator needs LLVM and Clang ${GENERATOR_CLANG_VERSION}, "
    "but found LLVM ${LLVM_PACKAGE_VERSION} in ${LLVM_DIR}. "
    "${GENERATOR_CLANG_HELP}")
endif()

# The generator reads the AST files that clang++ writes.  Clang does not keep
# them compatible between versions: require exactly the version of the library.
set(GENERATOR_CLANG_BIN_VERSION
  "${LLVM_VERSION_MAJOR}.${LLVM_VERSION_MINOR}.${LLVM_VERSION_PATCH}")
find_program(clang_bin clang++)
set(CLANG_BIN_VERSION "none")
if(clang_bin)
  execute_process(COMMAND ${clang_bin} -dumpversion
    OUTPUT_VARIABLE CLANG_BIN_VERSION OUTPUT_STRIP_TRAILING_WHITESPACE)
endif()
if(NOT CLANG_BIN_VERSION VERSION_EQUAL GENERATOR_CLANG_BIN_VERSION)
  message(FATAL_ERROR
    "The source generator needs clang++ ${GENERATOR_CLANG_BIN_VERSION}, like "
    "the LLVM libraries found in ${LLVM_DIR}, but found version "
    "${CLANG_BIN_VERSION} (${clang_bin}). "
    "${GENERATOR_CLANG_HELP}")
endif()

include_directories(${LLVM_INCLUDE_DIRS} ${CLANG_INCLUDE_DIRS})
add_definitions(${LLVM_DEFINITIONS})

add_executable(generator EXCLUDE_FROM_ALL generator.cc interfaces.cc implementations.cc builtins.cc utils.cc)
target_link_libraries(generator clangFrontend clangAST)

# LLVM/Clang headers require C++17; the rest of the tree still uses C++11.
target_compile_options(generator PRIVATE -std=c++17)
