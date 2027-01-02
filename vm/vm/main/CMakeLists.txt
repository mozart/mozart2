
separate_arguments(SPLIT_CXX_FLAGS UNIX_COMMAND "${CMAKE_CXX_FLAGS}")
set(MOZART_GENERATOR_FLAGS "${MOZART_GENERATOR_FLAGS}" "${SPLIT_CXX_FLAGS}")

# properties-config.cc

include_directories(${CMAKE_CURRENT_BINARY_DIR})
configure_file(
  "${CMAKE_CURRENT_SOURCE_DIR}/properties-config.cc.in"
  "${CMAKE_CURRENT_BINARY_DIR}/properties-config.cc"
  ESCAPE_QUOTES @ONLY)

# Generated sources

set(GENERATED_SOURCES_CACHED_DIR ${CMAKE_CURRENT_SOURCE_DIR}/cached/)
set(GENERATED_SOURCES_BINARY_DIR ${CMAKE_CURRENT_BINARY_DIR}/generated/)

find_program(clang_bin clang++)

# IMPLICIT_DEPENDS below only works with Makefile generators; list the headers
# the generator reads explicitly so that Ninja regenerates when they change.
file(GLOB GENERATOR_INPUT_HEADERS CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.hh ${CMAKE_CURRENT_SOURCE_DIR}/modules/*.hh)

add_custom_command(
  OUTPUT ${GENERATED_SOURCES_BINARY_DIR}/mozart.gen

  # Do not keep files that are no longer generated
  COMMAND ${CMAKE_COMMAND} -E remove_directory ${GENERATED_SOURCES_BINARY_DIR}
  COMMAND ${CMAKE_COMMAND} -E make_directory ${GENERATED_SOURCES_BINARY_DIR}

  # First pass: generate data types and interfaces
  COMMAND ${clang_bin} -emit-ast
    -o ${GENERATED_SOURCES_BINARY_DIR}/mozart.ast
    -DMOZART_GENERATOR
    ${MOZART_GENERATOR_FLAGS}
    ${CMAKE_CURRENT_SOURCE_DIR}/mozart.hh
  COMMAND generator intfimpl
    ${GENERATED_SOURCES_BINARY_DIR}/mozart.ast
    ${GENERATED_SOURCES_BINARY_DIR}/

  # Second pass: generate builtin information
  COMMAND ${clang_bin} -emit-ast
    -o ${GENERATED_SOURCES_BINARY_DIR}/coremodules.astbi
    -I ${GENERATED_SOURCES_BINARY_DIR}
    -DMOZART_BUILTIN_GENERATOR
    ${MOZART_GENERATOR_FLAGS}
    ${CMAKE_CURRENT_SOURCE_DIR}/coremodules.hh
  COMMAND generator builtins
    ${GENERATED_SOURCES_BINARY_DIR}/coremodules.astbi
    ${GENERATED_SOURCES_BINARY_DIR}/
    mozartbuiltins

  COMMAND ${CMAKE_COMMAND} -E remove
    ${GENERATED_SOURCES_BINARY_DIR}/mozart.ast
    ${GENERATED_SOURCES_BINARY_DIR}/coremodules.astbi

  # Tag
  COMMAND ${CMAKE_COMMAND} -E touch ${GENERATED_SOURCES_BINARY_DIR}/mozart.gen

  DEPENDS generator ${GENERATOR_INPUT_HEADERS}
  IMPLICIT_DEPENDS CXX "${CMAKE_CURRENT_SOURCE_DIR}/coremodules.hh"
  WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
  COMMENT "Generate sources for mozart"
  VERBATIM)


# Use the cached files if they exist, unless asked to regenerate them
# (-DMOZART_CACHED_BUILD=OFF, which needs LLVM and Clang development files).

if(MOZART_CACHED_BUILD AND EXISTS ${GENERATED_SOURCES_CACHED_DIR}/mozart.gen)
    set(GENERATED_SOURCES_DIR ${GENERATED_SOURCES_CACHED_DIR})
else()
    set(GENERATED_SOURCES_DIR ${GENERATED_SOURCES_BINARY_DIR})
    file(MAKE_DIRECTORY ${GENERATED_SOURCES_BINARY_DIR})
endif()
set_property(GLOBAL PROPERTY GENERATED_SOURCES_DIR "${GENERATED_SOURCES_DIR}")

add_custom_target(gensources
  DEPENDS ${GENERATED_SOURCES_DIR}/mozart.gen
  VERBATIM)


# Include the generated files in the source archive.

set_property(GLOBAL APPEND PROPERTY SRCS_INSTALLED_DIRS
    "${GENERATED_SOURCES_DIR}" "/vm/vm/main/cached/")

if (DIST_TARGET_ENABLED)
    add_dependencies(dist gensources)
endif()


# Build the library
include_directories(${GENERATED_SOURCES_DIR})
add_library(mozartvm emulate.cc memmanager.cc gcollect.cc
  unify.cc sclone.cc vm.cc coredatatypes.cc coders.cc properties.cc
  coremodules.cc unpickler.cc serializer.cc pickler.cc)
target_precompile_headers(mozartvm PRIVATE mozart.hh)
if(NOT MOZART_CACHED_BUILD)
    add_dependencies(mozartvm gensources)
endif()
