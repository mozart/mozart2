cmake_minimum_required(VERSION 3.16)

# This needs to be before "project(..)".
if(NOT DEFINED CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE "Release" CACHE STRING "Choose the type of build, options are: Debug Release")
endif()
message(STATUS "Build type: ${CMAKE_BUILD_TYPE}")


project(MOZART CXX)

# Recent Boost releases require C++14.  GNU extensions are kept on (the
# default), as MinGW needs them.
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

ENABLE_TESTING()
add_custom_target(check COMMAND ${CMAKE_CTEST_COMMAND})

# Check or update the generated files committed in the source tree:
# the `cached` C++ sources of the VM (this needs LLVM and Clang, even when the
# build itself does not) and the tests of platform-test/doc.
add_custom_target(check-generated)
add_custom_target(update-generated)

# Custom CMake modules
set(CMAKE_MODULE_PATH ${CMAKE_CURRENT_SOURCE_DIR}/cmake_local ${CMAKE_MODULE_PATH})
include(MozartProperties)

# Set variables that the submodules will need to find me
set(MOZART_DIR "${CMAKE_CURRENT_SOURCE_DIR}")
set(MOZART_BUILD_DIR "${CMAKE_CURRENT_BINARY_DIR}")

set(DEFAULT_MOZART_GENERATOR_FLAGS
      "--std=c++0x"
      "-Wno-invalid-noreturn"
      "-Wno-return-type"
      "-Wno-braced-scalar-init" # Silence warning for macro ATOMIC_FLAG_INIT in atomic_base.h
   )

# Some helpers when using MinGW
if(MINGW)
  get_filename_component(CMAKE_MAKE_PROGRAM_PATH "${CMAKE_MAKE_PROGRAM}" PATH)
  get_filename_component(CMAKE_MAKE_PROGRAM_PATH_PARENT "${CMAKE_MAKE_PROGRAM_PATH}" PATH)

  set(MINGW_ROOT "${CMAKE_MAKE_PROGRAM_PATH_PARENT}"
      CACHE PATH "Path where MinGW is installed")
  set(MINGW_COMPILER_VERSION "4.9.1"
      CACHE STRING "Version of GCC in your MinGW installation")

  set(CMAKE_CXX_FLAGS "${CMAKE_CXX_FLAGS} -Wno-format -Wno-format-extra-args")
  # Linking mingw libs statically
  set(CMAKE_CXX_STANDARD_LIBRARIES "-Wl,-Bstatic,--whole-archive -lwinpthread -Wl,--no-whole-archive -static-libgcc -static-libstdc++ -lwsock32 -lws2_32 -lmswsock -lbcrypt ${CMAKE_CXX_STANDARD_LIBRARIES}")

  # Check for gcc target architecture
  execute_process(COMMAND ${CMAKE_C_COMPILER} -dumpmachine OUTPUT_VARIABLE GCC_ARCH)
  string(STRIP "${GCC_ARCH}" GCC_ARCH_TRIPLE)
  message(STATUS "Target architecture : ${GCC_ARCH_TRIPLE}")

  set(DEFAULT_MOZART_GENERATOR_FLAGS
        "-I${MINGW_ROOT}/${GCC_ARCH_TRIPLE}/include/c++"
        "-I${MINGW_ROOT}/${GCC_ARCH_TRIPLE}/include/c++/${GCC_ARCH_TRIPLE}"
        "-I${MINGW_ROOT}/${GCC_ARCH_TRIPLE}/include"
        ${DEFAULT_MOZART_GENERATOR_FLAGS}
     )
  
  set(BOOST_ROOT "${MINGW_ROOT}"
      CACHE PATH "Path where Boost is installed")

  # Configuration for resources files
    set(CMAKE_RC_COMPILER_INIT windres)
      enable_language(RC)
        set(CMAKE_RC_COMPILE_OBJECT
	    "<CMAKE_RC_COMPILER> <FLAGS> -O coff <DEFINES> -i <SOURCE> -o <OBJECT>")
endif()

# Some configuration

if(WIN32)
  add_definitions(-DMOZART_WINDOWS=1)
  set(DEFAULT_MOZART_GENERATOR_FLAGS "-DMOZART_WINDOWS=1" ${DEFAULT_MOZART_GENERATOR_FLAGS})
endif()

# CMake does not allow to add dependencies to "builtin" targets like package_source.
# We therefore wrap package_source in our own dist target.

if("${MOZART_BUILD_DIR}/" MATCHES "${MOZART_DIR}/.*")
    message(STATUS "Building inside the source tree: 'dist' target disabled")
    set(DIST_TARGET_ENABLED FALSE)
else()
    message(STATUS "Building outside the source tree: 'dist' target enabled")
    add_custom_target(dist COMMAND ${CMAKE_MAKE_PROGRAM} package_source)
    set(DIST_TARGET_ENABLED TRUE)
    configure_file(cmake_local/MozartConfigVersion.cmake.in
        ${CMAKE_CURRENT_BINARY_DIR}/cmake_local/MozartConfigVersion.cmake @ONLY)
    define_property(GLOBAL PROPERTY SRCS_INSTALLED_DIRS
        BRIEF_DOCS "List of source files"
        FULL_DOCS "List of source/dest pairs of path to be included in the source archive")
    set_property(GLOBAL APPEND PROPERTY SRCS_INSTALLED_DIRS
        "${CMAKE_CURRENT_SOURCE_DIR}" "/"
        "${CMAKE_CURRENT_BINARY_DIR}/cmake_local/" "/cmake_local/")
endif()

# The subdirectories which contain the real thing

add_subdirectory(vm)
add_subdirectory(bootcompiler)
add_subdirectory(boosthost)
add_subdirectory(lib)
add_subdirectory(opi)
add_subdirectory(wish)
add_subdirectory(stdlib)
add_subdirectory(platform-test EXCLUDE_FROM_ALL)

option(MOZART_BUNDLE_DEPENDENCIES
  "Install the libraries from outside the system that Mozart needs (macOS)"
  OFF)
add_subdirectory(macos) # last: works on the installed executables

# Add launcher and icons
if(UNIX)
  install(DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/distrib/share/" DESTINATION share)
endif()

# General CPack configuration

string(TOLOWER "${CMAKE_SYSTEM_NAME}" MOZART_SYSTEM_NAME)

set(CPACK_PACKAGE_FILE_NAME
    "mozart2-${MOZART_PROP_OZ_VERSION}-${MOZART_PROP_PLATFORM_ARCH}-${MOZART_SYSTEM_NAME}")
set(CPACK_PACKAGE_NAME "mozart2")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "Mozart Programming System v2")
set(CPACK_PACKAGE_VERSION "${MOZART_PROP_OZ_VERSION}")
set(CPACK_PACKAGE_VENDOR "Université catholique de Louvain")
set(CPACK_RESOURCE_FILE_LICENSE
    "${CMAKE_CURRENT_SOURCE_DIR}/LICENSE.txt")
set(CPACK_PACKAGE_CONTACT "Sébastien Doeraene <sjrdoeraene@gmail.com>")

# Configuration of the Bundle generator

set(MACOS_RESOURCES_DIR "${CMAKE_CURRENT_SOURCE_DIR}/macos")

# macOS wants a version made of numbers only: drop -beta.1, +build... etc.
if(MOZART_PROP_OZ_VERSION MATCHES "^[0-9]+(\\.[0-9]+)*")
  set(MACOS_BUNDLE_VERSION "${CMAKE_MATCH_0}")
else()
  set(MACOS_BUNDLE_VERSION "0")
endif()
configure_file("${MACOS_RESOURCES_DIR}/Info.plist.in"
               "${CMAKE_CURRENT_BINARY_DIR}/macos/Info.plist" @ONLY)

set(CPACK_BUNDLE_NAME "Mozart2")
set(CPACK_BUNDLE_PLIST "${CMAKE_CURRENT_BINARY_DIR}/macos/Info.plist")
set(CPACK_BUNDLE_STARTUP_COMMAND "${MACOS_RESOURCES_DIR}/startup")
set(CPACK_BUNDLE_ICON "${MACOS_RESOURCES_DIR}/mozart.icns")
# Do not show LICENSE.txt as a license agreement when opening the .dmg.
if(POLICY CMP0133)
  cmake_policy(SET CMP0133 NEW)
endif()

# Configuration of the DEB generator

if(${MOZART_PROP_PLATFORM_ARCH} MATCHES "x86_64")
  set(CPACK_DEBIAN_PACKAGE_ARCHITECTURE "amd64")
elseif(${MOZART_PROP_PLATFORM_ARCH} MATCHES "aarch64")
  set(CPACK_DEBIAN_PACKAGE_ARCHITECTURE "arm64")
else()
  set(CPACK_DEBIAN_PACKAGE_ARCHITECTURE "${MOZART_PROP_PLATFORM_ARCH}")
endif()
string(REGEX REPLACE "-(alpha|beta|rc)\\." "~\\1"
       CPACK_DEBIAN_PACKAGE_VERSION "${MOZART_PROP_OZ_VERSION}")
set(CPACK_DEBIAN_PACKAGE_SECTION "devel")
set(CPACK_DEBIAN_PACKAGE_PRIORITY "optional")
set (CPACK_DEBIAN_PACKAGE_SHLIBDEPS ON)
set(CPACK_DEBIAN_PACKAGE_DEPENDS "emacs")

# Configuration of the RPM generator

set(CPACK_RPM_PACKAGE_ARCHITECTURE "${MOZART_PROP_PLATFORM_ARCH}")
set(CPACK_RPM_PACKAGE_AUTOREQ yes)
set(CPACK_RPM_PACKAGE_REQUIRES "emacs")
set(CPACK_RPM_PACKAGE_GROUP "Development/Languages")

# Configuration of the Source generator

set(CPACK_SOURCE_GENERATOR "TGZ")
set(CPACK_SOURCE_PACKAGE_FILE_NAME "mozart2-${MOZART_PROP_OZ_VERSION}-source")
get_property(CPACK_SOURCE_INSTALLED_DIRECTORIES GLOBAL PROPERTY SRCS_INSTALLED_DIRS)
set(CPACK_SOURCE_IGNORE_FILES
    "/\\\\.git"
    "\\\\.astbi$"
    "\\\\.ast$"
    "/bootcompiler/project/project/"
    "/bootcompiler/project/target/"
    "/bootcompiler/target/"
)

# Configuration of Inno Setup files

if(WIN32)
  find_program(ISS_COMPILER NAMES iscc ISCC
               HINTS "C:/Program Files (x86)/Inno Setup 6" "C:/Program Files/Inno Setup 6"
                     "C:/Program Files (x86)/Inno Setup 5" "C:/Program Files/Inno Setup 5")

  if(NOT ISS_COMPILER)
    message(WARNING "Inno Setup Compiler not found. You won't be able to build setup files.")
  else()
    message(STATUS "Using Inno Setup Compiler from: ${ISS_COMPILER}")
    file(COPY "${CMAKE_CURRENT_SOURCE_DIR}/distrib/windows"
         DESTINATION "${CMAKE_CURRENT_BINARY_DIR}/distrib")

    # Compute Tcl/Tk install path, from the library that ozwish is linked with.
    # The tclsh that CMake finds may be another one, such as that of Git.
    get_filename_component(ISS_TCL_LIB_PARENT "${TCL_LIBRARY}" DIRECTORY)
    get_filename_component(ISS_TCL_PATH "${ISS_TCL_LIB_PARENT}" DIRECTORY)
    message(STATUS "Tcl/Tk for the installer: ${ISS_TCL_PATH}")

    # Compute emacs install path
    get_filename_component(ISS_EMACS_EXEC_PARENT "${ISS_EMACS_EXEC}" DIRECTORY)
    get_filename_component(ISS_EMACS_PATH "${ISS_EMACS_EXEC_PARENT}" DIRECTORY)

    # Parse Inno Setup config file
    configure_file("${CMAKE_CURRENT_SOURCE_DIR}/distrib/windows/MozartConfig.iss"
                   "${CMAKE_CURRENT_BINARY_DIR}/distrib/windows/MozartConfig.iss")

    # Add installer target
    add_custom_target(installer
                      COMMAND ${CMAKE_MAKE_PROGRAM} install
                      COMMAND ${ISS_COMPILER} "${CMAKE_CURRENT_BINARY_DIR}/distrib/windows/MozartSetup.iss"
                      VERBATIM)
  endif()
endif()

# Finally include CPack
include(CPack)
