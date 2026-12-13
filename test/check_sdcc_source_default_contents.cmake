if(NOT DEFINED TREECC_EXECUTABLE OR NOT DEFINED FIXTURES_DIR OR
   NOT DEFINED DEFINITIONS OR NOT DEFINED WORKING_DIRECTORY)
  message(FATAL_ERROR "Missing required SDCC source-target test parameter")
endif()

file(REMOVE_RECURSE "${WORKING_DIRECTORY}")
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")

# Case 1: no contents but default <id>.c exists => default contents loaded (not target)
configure_file("${FIXTURES_DIR}/sdcc_source_default_exists.rec"
  "${WORKING_DIRECTORY}/main.rec" COPYONLY)
configure_file("${FIXTURES_DIR}/sdcc_source_default_exists.c"
  "${WORKING_DIRECTORY}/main.c" COPYONLY)
execute_process(
  COMMAND "${TREECC_EXECUTABLE}" "${WORKING_DIRECTORY}/main.rec" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "Case 1 (default contents) failed (${result}):\n${stdout}\n${stderr}")
endif()
file(READ "${WORKING_DIRECTORY}/main.c" generated_c)
string(FIND "${generated_c}" "int main(void) { return 0; }" found_c)
if(found_c EQUAL -1)
  message(FATAL_ERROR "Case 1 did not include default .c contents:\n${generated_c}")
endif()
string(FIND "${stdout}" "sdcc::source target:" found_target1)
if(NOT found_target1 EQUAL -1)
  message(FATAL_ERROR "Case 1 should not be treated as target:\n${stdout}\n${stderr}")
endif()

# Case 2: no contents and no default file => treated as target, registers ok
file(REMOVE_RECURSE "${WORKING_DIRECTORY}")
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")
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
  message(FATAL_ERROR "Case 2 (target source parse) failed (${result}):\n${stdout}\n${stderr}")
endif()
string(FIND "${stdout}" "sdcc::source target: msxgl" found_target)
if(found_target EQUAL -1)
  message(FATAL_ERROR "Case 2 did not mark source as target:\n${stdout}\n${stderr}")
endif()
if(EXISTS "${WORKING_DIRECTORY}/out/msxgl.c")
  message(FATAL_ERROR "Case 2 should not have written target source contents")
endif()

# Case 3: target not appended-to, no .TARGET => warning on compile
file(REMOVE_RECURSE "${WORKING_DIRECTORY}")
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")
configure_file("${FIXTURES_DIR}/sdcc_source_target_unused.rec"
  "${WORKING_DIRECTORY}/main.rec" COPYONLY)
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}/out")
file(WRITE "${WORKING_DIRECTORY}/out/orphan.c" "void orphan(void) {}\n")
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
string(FIND "${stderr}" "warning: target file not used:" found_warn)
if(found_warn EQUAL -1)
  message(FATAL_ERROR "Case 3 did not emit target-unused warning:\n${stdout}\n${stderr}")
endif()

# Case 4: .TARGET suppresses warning
file(REMOVE_RECURSE "${WORKING_DIRECTORY}")
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")
configure_file("${FIXTURES_DIR}/sdcc_source_target_suppressed.rec"
  "${WORKING_DIRECTORY}/main.rec" COPYONLY)
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}/out")
file(WRITE "${WORKING_DIRECTORY}/out/orphan.c" "void orphan(void) {}\n")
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
  message(FATAL_ERROR "Case 4 failed (${result}):\n${stdout}\n${stderr}")
endif()
string(FIND "${stderr}" "warning: target file not used:" found_warn4)
if(NOT found_warn4 EQUAL -1)
  message(FATAL_ERROR "Case 4 should not emit target-unused warning:\n${stdout}\n${stderr}")
endif()
