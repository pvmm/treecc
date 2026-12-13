if(NOT DEFINED TREECC_EXECUTABLE OR NOT DEFINED FIXTURES_DIR OR
   NOT DEFINED DEFINITIONS OR NOT DEFINED WORKING_DIRECTORY)
  message(FATAL_ERROR "Missing required SDCC source-target test parameter")
endif()

file(REMOVE_RECURSE "${WORKING_DIRECTORY}")
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")

# Case 1: no contents => treated as target (no default-file lookup), registers ok
configure_file("${FIXTURES_DIR}/sdcc_source_target.rec"
  "${WORKING_DIRECTORY}/main.rec" COPYONLY)
execute_process(
  COMMAND "${TREECC_EXECUTABLE}" "${WORKING_DIRECTORY}/main.rec" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "Case 1 (target source parse) failed (${result}):\n${stdout}\n${stderr}")
endif()
string(FIND "${stdout}" "sdcc::source target: msxgl" found_target)
if(found_target EQUAL -1)
  message(FATAL_ERROR "Case 1 did not mark source as target:\n${stdout}\n${stderr}")
endif()
# Ensure no default content was loaded/written
if(EXISTS "${WORKING_DIRECTORY}/out/msxgl.c")
  message(FATAL_ERROR "Case 1 should not have written target source contents")
endif()

# Case 2: target not appended-to, no .TARGET => warning on compile
file(REMOVE_RECURSE "${WORKING_DIRECTORY}")
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")
configure_file("${FIXTURES_DIR}/sdcc_source_target_unused.rec"
  "${WORKING_DIRECTORY}/main.rec" COPYONLY)
file(WRITE "${WORKING_DIRECTORY}/orphan.c" "void orphan(void) {}\n")
execute_process(
  COMMAND "${CMAKE_COMMAND}" -E env
    "PATH=${FIXTURES_DIR}/fake-bin:$ENV{PATH}"
    "${TREECC_EXECUTABLE}" "${WORKING_DIRECTORY}/main.rec" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "Case 2 failed (${result}):\n${stdout}\n${stderr}")
endif()
string(FIND "${stderr}" "warning: target file not used:" found_warn)
if(found_warn EQUAL -1)
  message(FATAL_ERROR "Case 2 did not emit target-unused warning:\n${stdout}\n${stderr}")
endif()

# Case 3: .TARGET suppresses warning
file(REMOVE_RECURSE "${WORKING_DIRECTORY}")
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")
configure_file("${FIXTURES_DIR}/sdcc_source_target_suppressed.rec"
  "${WORKING_DIRECTORY}/main.rec" COPYONLY)
file(WRITE "${WORKING_DIRECTORY}/orphan.c" "void orphan(void) {}\n")
execute_process(
  COMMAND "${CMAKE_COMMAND}" -E env
    "PATH=${FIXTURES_DIR}/fake-bin:$ENV{PATH}"
    "${TREECC_EXECUTABLE}" "${WORKING_DIRECTORY}/main.rec" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "Case 3 failed (${result}):\n${stdout}\n${stderr}")
endif()
string(FIND "${stderr}" "warning: target file not used:" found_warn3)
if(NOT found_warn3 EQUAL -1)
  message(FATAL_ERROR "Case 3 should not emit target-unused warning:\n${stdout}\n${stderr}")
endif()
