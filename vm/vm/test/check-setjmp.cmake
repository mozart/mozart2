# Checks that setjmp is only called by GlobalExceptionMechanism::runProtected()
# (vm/vm/main/exceptions-decl.hh), the implementation of mozartTry().  The
# locals of a function that calls setjmp and changes them after it are
# indeterminate after a longjmp: see the comment of mozartTry().
#
#   cmake -DSOURCE_DIR=<top of the source tree> -P check-setjmp.cmake

set(allowed "vm/vm/main/exceptions-decl.hh")
set(forbidden "setjmp\\(|MOZART_SETJMP|MOZART_TRY|MOZART_CATCH|MOZART_ENDTRY")

set(sources)
foreach(dir vm boosthost wish)
  file(GLOB_RECURSE found RELATIVE "${SOURCE_DIR}"
    "${SOURCE_DIR}/${dir}/*.cc" "${SOURCE_DIR}/${dir}/*.hh"
    "${SOURCE_DIR}/${dir}/*.cpp" "${SOURCE_DIR}/${dir}/*.h"
    "${SOURCE_DIR}/${dir}/*.c")
  list(APPEND sources ${found})
endforeach()

list(LENGTH sources nsources)
if(nsources LESS 100)
  message(FATAL_ERROR "Found only ${nsources} sources under ${SOURCE_DIR}")
endif()

set(errors 0)
foreach(source ${sources})
  if(NOT source STREQUAL allowed)
    file(STRINGS "${SOURCE_DIR}/${source}" lines REGEX "${forbidden}")
    foreach(line ${lines})
      message(SEND_ERROR "${source}: ${line}")
      math(EXPR errors "${errors} + 1")
    endforeach()
  endif()
endforeach()

# In exceptions-decl.hh: the definition of MOZART_SETJMP and its only call
file(STRINGS "${SOURCE_DIR}/${allowed}" lines REGEX "MOZART_SETJMP\\(")
list(LENGTH lines count)
if(NOT count EQUAL 3)
  message(SEND_ERROR "${allowed}: expected the two definitions of "
    "MOZART_SETJMP and one call, found ${count} lines:\n${lines}")
  math(EXPR errors "${errors} + 1")
endif()
file(STRINGS "${SOURCE_DIR}/${allowed}" lines
  REGEX "MOZART_TRY|MOZART_CATCH|MOZART_ENDTRY")
foreach(line ${lines})
  message(SEND_ERROR "${allowed}: ${line}")
  math(EXPR errors "${errors} + 1")
endforeach()

if(errors GREATER 0)
  message(FATAL_ERROR "setjmp outside mozartTry(): use mozartTry() instead "
    "(see vm/vm/main/exceptions-decl.hh)")
endif()
message(STATUS "setjmp is only called by mozartTry() (${nsources} sources checked)")
