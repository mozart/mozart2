include(CTest)
# Each .oz file in these folders is a test, unless it is in DISABLED_TESTS.
#
# These folders are left out:
# - fd, fs, scheduling: finite domains and sets are not implemented;
# - interactive, lib, tools: not tests for simple_runner.oz.
set(TEST_FOLDERS
    base
    bench
    debug
    doc
    dp
    dp-bench
    space
    unify
)

# One per line and sorted, so that branches that enable tests merge easily.
# To enable a test, remove its line.
set(DISABLED_TESTS
    "base/byneed.oz"
    "base/compiler.oz"
    "base/except.oz"
    "base/finalize.oz"
    "base/future.oz"
    "base/gc.oz"
    "base/gc2.oz"
    "base/guards.oz"
    "base/instruction.oz"
    "base/int.oz"
    "base/misc.oz"
    "base/ofs.oz" # blocks at t1: X^foo=100 suspends
    "base/pickles.oz"
    "base/record.oz"
    "base/unix.oz"
    "base/vm.oz" # the vm tests are buggy, see #313
    "base/weakdictionary.oz"
    "base/weakdictionaryGC.oz"
    "bench/bridge.oz"
    "bench/fd.oz"
    "bench/knights.oz"
    "bench/nrev.oz"
    "doc/api_tk.oz" # needs a display, see doc/README.md
    "dp-bench/Manager.oz"
    "dp-bench/copy.oz"
    "dp-bench/run.oz"
    "dp-bench/speed.oz"
    "dp/TestMisc.oz"
    "dp/basicfault.oz"
    "dp/caching.oz"
    "dp/cell.oz"
    "dp/cellAndLock.oz"
    "dp/credit.oz"
    "dp/credit_circle.oz"
    "dp/equality.oz"
    "dp/fault_state.oz"
    "dp/huge.oz"
    "dp/init_settings.oz"
    "dp/maxi.oz"
    "dp/mini.oz"
    "dp/object.oz"
    "dp/objectAndLock.oz"
    "dp/object_proc_port.oz"
    "dp/parallel-search.oz"
    "dp/port.oz"
    "dp/table.oz"
    "dp/template.oz"
    "dp/variable.oz"
    "dp/variable2.oz"
    "space/basic.oz"
    "space/lp.oz"
    "space/queens.oz"
    "space/sit-check.oz"
    "unify/cast.oz"
)

set(TEST_FUNCTORS "")
set(DEBUG_FUNCTORS_OZ "")
foreach(FOLDER ${TEST_FOLDERS})
  file(MAKE_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/${FOLDER}")
  file(GLOB FUNCTORS CONFIGURE_DEPENDS
       RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}"
       "${CMAKE_CURRENT_SOURCE_DIR}/${FOLDER}/*.oz")
  list(REMOVE_ITEM FUNCTORS ${DISABLED_TESTS})
  foreach(FUNCTOR ${FUNCTORS})
    # The debug folder is compiled with -g
    if(FOLDER STREQUAL "debug")
      list(APPEND DEBUG_FUNCTORS_OZ "/${FUNCTOR}")
    else()
      list(APPEND TEST_FUNCTORS "/${FUNCTOR}")
    endif()
  endforeach()
endforeach()
foreach(FUNCTOR ${DISABLED_TESTS})
  if(NOT EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${FUNCTOR}")
    message(SEND_ERROR "${FUNCTOR} is in DISABLED_TESTS but does not exist")
  endif()
endforeach()

set(TEST_FUNCTORS_OZF "")
foreach(FUNCTOR ${TEST_FUNCTORS})
    set(FUNCTOR_OZ "${CMAKE_CURRENT_SOURCE_DIR}${FUNCTOR}")
    set(FUNCTOR_OZF "${CMAKE_CURRENT_BINARY_DIR}${FUNCTOR}f")
    set(TEST_FUNCTORS_OZF ${TEST_FUNCTORS_OZF} "${FUNCTOR_OZF}")
    add_custom_command(
        OUTPUT "${FUNCTOR_OZF}"
        COMMAND ozemulator
            --home "${MOZART_BUILD_DIR}"
            x-oz://system/Compile.ozf
            -c "${FUNCTOR_OZ}"
            -o "${FUNCTOR_OZF}"
        DEPENDS library "${FUNCTOR_OZ}"
        COMMENT "(compiling platform-test) ${FUNCTOR_OZF}"
        VERBATIM)
endforeach()
foreach(FUNCTOR ${DEBUG_FUNCTORS_OZ})
    set(FUNCTOR_OZ "${CMAKE_CURRENT_SOURCE_DIR}${FUNCTOR}")
    set(FUNCTOR_OZF "${CMAKE_CURRENT_BINARY_DIR}${FUNCTOR}f")
    set(TEST_FUNCTORS_OZF ${TEST_FUNCTORS_OZF} "${FUNCTOR_OZF}")
    add_custom_command(
        OUTPUT "${FUNCTOR_OZF}"
        COMMAND ozemulator
            --home "${MOZART_BUILD_DIR}"
            x-oz://system/Compile.ozf
            -g -c "${FUNCTOR_OZ}"
            -o "${FUNCTOR_OZF}"
        DEPENDS library "${FUNCTOR_OZ}"
        COMMENT "(compiling platform-test) ${FUNCTOR_OZF}"
        VERBATIM)
endforeach()
set(RUNNER "/simple_runner.oz")
set(RUNNER_OZ "${CMAKE_CURRENT_SOURCE_DIR}${RUNNER}")
set(RUNNER_OZF "${CMAKE_CURRENT_BINARY_DIR}${RUNNER}f")
add_custom_command(
    OUTPUT "${RUNNER_OZF}"
        COMMAND ozemulator
            --home "${MOZART_BUILD_DIR}"
            x-oz://system/Compile.ozf
            -c "${RUNNER_OZ}"
            -o "${RUNNER_OZF}"
        DEPENDS library "${RUNNER_OZ}"
        COMMENT "(compiling platform-test runner) ${RUNNER_OZF}"
        VERBATIM)
set(TEST_FUNCTORS_OZF ${TEST_FUNCTORS_OZF} "${RUNNER_OZF}")
add_custom_target(
    platform-test ALL
    DEPENDS ${TEST_FUNCTORS_OZF})
# Run the tests when "make test" is executed
if(BUILD_TESTING)
    # running tests in platform-test
    if(NOT WIN32)
      set(OZEMULATOR "${CMAKE_CURRENT_BINARY_DIR}/../boosthost/emulator/ozemulator")
    else()
      set(OZEMULATOR "${CMAKE_CURRENT_BINARY_DIR}/../boosthost/emulator/ozengine")
    endif()
    foreach(FUNCTOR ${TEST_FUNCTORS} ${DEBUG_FUNCTORS_OZ})
        set(FUNCTOR_OZF "${CMAKE_CURRENT_BINARY_DIR}${FUNCTOR}f")
        set(TEST_FUNCTORS_OZF ${TEST_FUNCTORS_OZF} "${FUNCTOR_OZF}")
        add_test(${FUNCTOR} ${OZEMULATOR} --home "${MOZART_BUILD_DIR}" "${RUNNER_OZF}" "${FUNCTOR_OZF}")
    endforeach()
    add_dependencies(check platform-test)
endif(BUILD_TESTING)

# Check or update the tests generated from the documentation.
find_package(Python3 COMPONENTS Interpreter)
if(Python3_Interpreter_FOUND)
  set(GENERATE_DOC_TESTS Python3::Interpreter
      "${CMAKE_CURRENT_SOURCE_DIR}/doc/generate.py")
  add_custom_target(check-doc-tests
    COMMAND ${GENERATE_DOC_TESTS} --check
    COMMENT "Checking the tests generated from the documentation"
    VERBATIM)
  add_custom_target(update-doc-tests
    COMMAND ${GENERATE_DOC_TESTS}
    COMMENT "Updating the tests generated from the documentation"
    VERBATIM)
else()
  foreach(TARGET check-doc-tests update-doc-tests)
    add_custom_target(${TARGET}
      COMMAND ${CMAKE_COMMAND} -E echo "${TARGET} needs Python 3"
      COMMAND ${CMAKE_COMMAND} -E false
      VERBATIM)
  endforeach()
endif()
add_dependencies(check-generated check-doc-tests)
add_dependencies(update-generated update-doc-tests)
