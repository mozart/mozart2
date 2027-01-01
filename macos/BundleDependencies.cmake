# Install-time script, see CMakeLists.txt in this directory.
#
# Copies into lib/ the libraries from outside the system that the installed
# executables MOZART_BUNDLED_EXECUTABLES (in bin/) need, and makes the
# executables and the copies load these copies, relative to their own path.
# The changed files are signed again (ad hoc): on Apple Silicon, macOS does
# not run a binary whose signature does not match.

set(prefix "$ENV{DESTDIR}${CMAKE_INSTALL_PREFIX}")

set(executables)
foreach(name IN LISTS MOZART_BUNDLED_EXECUTABLES)
  list(APPEND executables "${prefix}/bin/${name}")
endforeach()

file(GET_RUNTIME_DEPENDENCIES
  EXECUTABLES ${executables}
  RESOLVED_DEPENDENCIES_VAR libraries
  UNRESOLVED_DEPENDENCIES_VAR unresolved
  POST_EXCLUDE_REGEXES "^/usr/lib/" "^/System/")
if(unresolved)
  message(FATAL_ERROR "Cannot find these libraries: ${unresolved}")
endif()

# Copy the libraries, under the name of their install name.
set(copies)
set(names)
foreach(library IN LISTS libraries)
  get_filename_component(name "${library}" NAME)
  if(name IN_LIST names)
    message(FATAL_ERROR "Two libraries are named ${name}: ${libraries}")
  endif()
  list(APPEND names "${name}")
  get_filename_component(real "${library}" REALPATH)
  file(INSTALL "${real}" DESTINATION "${CMAKE_INSTALL_PREFIX}/lib"
       RENAME "${name}"
       PERMISSIONS OWNER_READ OWNER_WRITE GROUP_READ WORLD_READ)
  list(APPEND copies "${prefix}/lib/${name}")
endforeach()

# Rewrite the references to the copied libraries in `file`, as found by
# `otool -L`, to `dir`/<name>.
function(mozart_relink file dir)
  execute_process(COMMAND otool -L "${file}"
                  OUTPUT_VARIABLE output RESULT_VARIABLE result)
  if(NOT result EQUAL 0)
    message(FATAL_ERROR "otool -L ${file} failed")
  endif()
  string(REPLACE "\n" ";" lines "${output}")
  set(changes)
  foreach(line IN LISTS lines)
    if(line MATCHES "^\t(.+) \\(compatibility version")
      set(reference "${CMAKE_MATCH_1}")
      get_filename_component(name "${reference}" NAME)
      if(name IN_LIST names AND NOT reference STREQUAL "${dir}/${name}")
        list(APPEND changes -change "${reference}" "${dir}/${name}")
      endif()
    endif()
  endforeach()
  if(changes)
    execute_process(COMMAND install_name_tool ${changes} "${file}"
                    RESULT_VARIABLE result)
    if(NOT result EQUAL 0)
      message(FATAL_ERROR "install_name_tool failed on ${file}")
    endif()
  endif()
endfunction()

foreach(copy IN LISTS copies)
  get_filename_component(name "${copy}" NAME)
  execute_process(COMMAND install_name_tool -id "@rpath/${name}" "${copy}"
                  RESULT_VARIABLE result)
  if(NOT result EQUAL 0)
    message(FATAL_ERROR "install_name_tool failed on ${copy}")
  endif()
  mozart_relink("${copy}" "@loader_path")
endforeach()
foreach(executable IN LISTS executables)
  mozart_relink("${executable}" "@loader_path/../lib")
endforeach()

foreach(file IN LISTS copies executables)
  execute_process(COMMAND codesign --force --sign - "${file}"
                  RESULT_VARIABLE result)
  if(NOT result EQUAL 0)
    message(FATAL_ERROR "codesign failed on ${file}")
  endif()
endforeach()

list(LENGTH copies count)
message(STATUS "Bundled ${count} libraries: ${names}")
