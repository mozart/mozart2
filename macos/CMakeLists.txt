# Self-contained installation, for the macOS packages.
#
# With MOZART_BUNDLE_DEPENDENCIES, installing also copies into lib/ the
# libraries from outside the system that ozemulator and ozwish need (GMP,
# Tcl/Tk, ... from Homebrew), and the Tcl/Tk script libraries, and makes the
# executables use these copies.  The installation can then be moved to a Mac
# without these libraries, as Mozart2.app.
#
# This directory is added last, so that the executables are installed first.

if(NOT MOZART_BUNDLE_DEPENDENCIES)
  return()
endif()

if(NOT APPLE)
  message(FATAL_ERROR "MOZART_BUNDLE_DEPENDENCIES is only supported on macOS")
endif()
if(CMAKE_VERSION VERSION_LESS 3.16)
  message(FATAL_ERROR "MOZART_BUNDLE_DEPENDENCIES needs CMake 3.16 or later")
endif()

# Tcl finds init.tcl in ../lib/tcl8.6 from the executable, and Tk finds
# tk.tcl in ../lib/tk8.6, so they are installed next to the libraries.
function(mozart_find_tcl_scripts var library script)
  get_filename_component(dir "${library}" DIRECTORY)
  file(GLOB found "${dir}/*/${script}")
  list(LENGTH found count)
  if(NOT count EQUAL 1)
    message(FATAL_ERROR
      "Cannot find ${script} next to ${library}. MOZART_BUNDLE_DEPENDENCIES "
      "needs a Tcl/Tk that is not part of macOS, such as Homebrew's tcl-tk@8.")
  endif()
  get_filename_component(found "${found}" DIRECTORY)
  set(${var} "${found}" PARENT_SCOPE)
endfunction()

mozart_find_tcl_scripts(TCL_SCRIPTS_DIR "${TCL_LIBRARY}" init.tcl)
mozart_find_tcl_scripts(TK_SCRIPTS_DIR "${TK_LIBRARY}" tk.tcl)
# Tcl modules, such as msgcat, which Tk uses, are in ../tcl8 from init.tcl.
get_filename_component(TCL_MODULES_DIR "${TCL_SCRIPTS_DIR}" DIRECTORY)
set(TCL_MODULES_DIR "${TCL_MODULES_DIR}/tcl8")
if(NOT IS_DIRECTORY "${TCL_MODULES_DIR}")
  set(TCL_MODULES_DIR)
endif()
install(DIRECTORY "${TCL_SCRIPTS_DIR}" "${TK_SCRIPTS_DIR}" ${TCL_MODULES_DIR}
        DESTINATION lib USE_SOURCE_PERMISSIONS)

install(CODE "set(MOZART_BUNDLED_EXECUTABLES ozemulator ozwish)")
install(SCRIPT "${CMAKE_CURRENT_SOURCE_DIR}/BundleDependencies.cmake")
