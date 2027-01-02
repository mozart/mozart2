# Boost library

find_package(Boost 1.70 CONFIG COMPONENTS random thread filesystem chrono REQUIRED)

link_directories(${Boost_LIBRARY_DIRS})
include_directories(${Boost_INCLUDE_DIRS})

separate_arguments(SPLIT_CXX_FLAGS UNIX_COMMAND "${CMAKE_CXX_FLAGS}")
set(MOZART_GENERATOR_FLAGS "${MOZART_GENERATOR_FLAGS}" "${SPLIT_CXX_FLAGS}")

# GMP (optional)
include(FindGMP)
if(GMP_FOUND)
  include_directories(${GMP_INCLUDE_DIR})
  # FindGMP finds the static library: tell gmp.h, or it declares the
  # functions as imported from a DLL on Windows (MSYS2's GMP since 6.3.0-3)
  add_definitions(-DUSE_GMP -DGMP_STATICLIB)
  set(MOZART_GENERATOR_FLAGS "${MOZART_GENERATOR_FLAGS}" -DUSE_GMP -DGMP_STATICLIB)
endif()

if(WIN32)
  # Target Windows 10, as Boost's own CMake package does on MSYS2 (through
  # Boost.Atomic).  All the code sharing Asio types must agree on it.
  add_definitions(-D_WIN32_WINNT=0x0A00)
  set(MOZART_GENERATOR_FLAGS "${MOZART_GENERATOR_FLAGS}" -D_WIN32_WINNT=0x0A00)
endif()

# Mozart VM library

get_property(GENERATED_SOURCES_DIR GLOBAL PROPERTY GENERATED_SOURCES_DIR)
include_directories("${MOZART_SOURCE_DIR}/vm/vm/main" "${GENERATED_SOURCES_DIR}")
link_directories("${MOZART_BINARY_DIR}/vm/vm/main")

set(GENERATED_BOOSTSOURCES_CACHED_DIR ${CMAKE_CURRENT_SOURCE_DIR}/cached/)
set(GENERATED_BOOSTSOURCES_BINARY_DIR ${CMAKE_CURRENT_BINARY_DIR}/generated/)

# Generate sources
find_program(clang_bin clang++)

# See vm/vm/main/CMakeLists.txt: IMPLICIT_DEPENDS is ignored by Ninja.
file(GLOB BOOSTENV_GENERATOR_INPUT_HEADERS CONFIGURE_DEPENDS
  ${CMAKE_CURRENT_SOURCE_DIR}/*.hh)

add_custom_command(
  OUTPUT ${GENERATED_BOOSTSOURCES_BINARY_DIR}/boostenv.gen

  # Do not keep files that are no longer generated
  COMMAND ${CMAKE_COMMAND} -E remove_directory ${GENERATED_BOOSTSOURCES_BINARY_DIR}
  COMMAND ${CMAKE_COMMAND} -E make_directory ${GENERATED_BOOSTSOURCES_BINARY_DIR}

  # First pass: generate data types and interfaces
  COMMAND ${clang_bin} -emit-ast
    -o ${GENERATED_BOOSTSOURCES_BINARY_DIR}/boostenv.ast
    -I ${Boost_INCLUDE_DIRS}
    -I ${CMAKE_CURRENT_SOURCE_DIR}/../../vm/main
    -DMOZART_GENERATOR
    ${MOZART_GENERATOR_FLAGS}
    ${CMAKE_CURRENT_SOURCE_DIR}/boostenv.hh
  COMMAND generator intfimpl
    ${GENERATED_BOOSTSOURCES_BINARY_DIR}/boostenv.ast
    ${GENERATED_BOOSTSOURCES_BINARY_DIR}/

  # Second pass: generate builtin information
  COMMAND ${clang_bin} -emit-ast
    -o ${GENERATED_BOOSTSOURCES_BINARY_DIR}/boostenvmodules.astbi
    -I ${Boost_INCLUDE_DIRS}
    -I ${GENERATED_BOOSTSOURCES_BINARY_DIR}
    -I ${CMAKE_CURRENT_SOURCE_DIR}/../../vm/main
    -I ${GENERATED_BOOSTSOURCES_BINARY_DIR}/../../vm/main
    -DMOZART_BUILTIN_GENERATOR
    ${MOZART_GENERATOR_FLAGS}
    ${CMAKE_CURRENT_SOURCE_DIR}/boostenvmodules.hh
  COMMAND generator builtins
    ${GENERATED_BOOSTSOURCES_BINARY_DIR}/boostenvmodules.astbi
    ${GENERATED_BOOSTSOURCES_BINARY_DIR}/
    boostenvbuiltins

  COMMAND ${CMAKE_COMMAND} -E remove
    ${GENERATED_BOOSTSOURCES_BINARY_DIR}/boostenv.ast
    ${GENERATED_BOOSTSOURCES_BINARY_DIR}/boostenvmodules.astbi

  # Tag
  COMMAND ${CMAKE_COMMAND} -E touch ${GENERATED_BOOSTSOURCES_BINARY_DIR}/boostenv.gen

  DEPENDS generator gensources ${BOOSTENV_GENERATOR_INPUT_HEADERS}
  IMPLICIT_DEPENDS CXX "${CMAKE_CURRENT_SOURCE_DIR}/boostenvmodules.hh"
  WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
  COMMENT "Generate sources for boostenv"
  VERBATIM)


# Use the cached files if they exist, unless asked to regenerate them
# (-DMOZART_CACHED_BUILD=OFF, which needs LLVM and Clang development files).

if(MOZART_CACHED_BUILD AND EXISTS ${GENERATED_BOOSTSOURCES_CACHED_DIR}/boostenv.gen)
    set(GENERATED_BOOSTSOURCES_DIR ${GENERATED_BOOSTSOURCES_CACHED_DIR})
else()
    set(GENERATED_BOOSTSOURCES_DIR ${GENERATED_BOOSTSOURCES_BINARY_DIR})
    file(MAKE_DIRECTORY ${GENERATED_BOOSTSOURCES_BINARY_DIR})
endif()
set_property(GLOBAL PROPERTY GENERATED_BOOSTSOURCES_DIR "${GENERATED_BOOSTSOURCES_DIR}")

add_custom_target(genboostsources
  DEPENDS ${GENERATED_BOOSTSOURCES_DIR}/boostenv.gen
  VERBATIM)


# Include the generated files in the source archive.

set_property(GLOBAL APPEND PROPERTY SRCS_INSTALLED_DIRS
    "${GENERATED_BOOSTSOURCES_DIR}" "/vm/boostenv/main/cached/")

if(DIST_TARGET_ENABLED)
    add_dependencies(dist genboostsources)
endif()

# Boost environment library
include_directories(${GENERATED_BOOSTSOURCES_DIR})

add_library(mozartvmboost boostvm.cc boostenvmodules.cc)
target_precompile_headers(mozartvmboost PRIVATE boostenv.hh)
add_dependencies(mozartvmboost genboostsources)

# We add bcrypt lib(dynamically) for Windows
if(WIN32)
    target_link_libraries(mozartvmboost bcrypt)
endif()

# Copy freshly generated sources over the `cached` directories of the source
# tree, so that builds without LLVM/Clang (the default) pick them up, or check
# that they are the same.
if(NOT MOZART_CACHED_BUILD)
  get_property(GENERATED_VM_SOURCES_DIR GLOBAL PROPERTY GENERATED_SOURCES_DIR)
  set(VM_CACHED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../vm/main/cached")
  add_custom_target(update-cached-sources
    COMMAND ${CMAKE_COMMAND} -E rm -rf "${VM_CACHED_DIR}"
    COMMAND ${CMAKE_COMMAND} -E copy_directory
      "${GENERATED_VM_SOURCES_DIR}" "${VM_CACHED_DIR}"
    COMMAND ${CMAKE_COMMAND} -E rm -rf "${GENERATED_BOOSTSOURCES_CACHED_DIR}"
    COMMAND ${CMAKE_COMMAND} -E copy_directory
      "${GENERATED_BOOSTSOURCES_BINARY_DIR}" "${GENERATED_BOOSTSOURCES_CACHED_DIR}"
    DEPENDS gensources genboostsources
    COMMENT "Updating the cached generated sources in the source tree"
    VERBATIM)

  # Fail if they differ from the freshly generated ones.
  add_custom_target(check-cached-sources
    COMMAND diff -ru "${VM_CACHED_DIR}" "${GENERATED_VM_SOURCES_DIR}"
    COMMAND diff -ru
      "${GENERATED_BOOSTSOURCES_CACHED_DIR}" "${GENERATED_BOOSTSOURCES_BINARY_DIR}"
    DEPENDS gensources genboostsources
    COMMENT "Checking the cached generated sources (to fix: build update-cached-sources)"
    VERBATIM)
else()
  # This build uses the cached sources and does not look for LLVM: do it in a
  # nested build, which only builds the generator and runs it.
  set(GENERATOR_BUILD_DIR "${MOZART_BUILD_DIR}/generator-build")
  set(GENERATOR_BUILD_OPTIONS "")
  foreach(OPTION CMAKE_MAKE_PROGRAM CMAKE_BUILD_TYPE CMAKE_CXX_COMPILER
          CMAKE_PREFIX_PATH LLVM_DIR Clang_DIR clang_bin BOOST_ROOT
          Boost_USE_STATIC_LIBS MOZART_BOOST_USE_STATIC_LIBS)
    if(DEFINED ${OPTION})
      # Keep lists, e.g. of paths, in one argument.
      string(REPLACE ";" "\\;" VALUE "${${OPTION}}")
      list(APPEND GENERATOR_BUILD_OPTIONS "-D${OPTION}=${VALUE}")
    endif()
  endforeach()
  foreach(TARGET update-cached-sources check-cached-sources)
    add_custom_target(${TARGET}
      COMMAND ${CMAKE_COMMAND} -S "${MOZART_DIR}" -B "${GENERATOR_BUILD_DIR}"
        -G "${CMAKE_GENERATOR}" ${GENERATOR_BUILD_OPTIONS}
        -DMOZART_CACHED_BUILD=OFF
      COMMAND ${CMAKE_COMMAND} --build "${GENERATOR_BUILD_DIR}" --target ${TARGET}
      COMMENT "Running ${TARGET} in ${GENERATOR_BUILD_DIR} (needs LLVM and Clang)"
      VERBATIM)
  endforeach()
endif()
add_dependencies(check-generated check-cached-sources)
add_dependencies(update-generated update-cached-sources)
