if(NOT DEFINED TREECC_EXECUTABLE OR NOT DEFINED RECIPE OR
   NOT DEFINED DEFINITIONS OR NOT DEFINED WORKING_DIRECTORY)
  message(FATAL_ERROR "Missing required SDCC output-prefix test parameter")
endif()

file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")
execute_process(
  COMMAND "${TREECC_EXECUTABLE}" "${RECIPE}" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(result EQUAL 0)
  message(FATAL_ERROR "TreeCC unexpectedly succeeded:\n${stdout}\n${stderr}")
endif()
if(NOT stderr MATCHES "sdcc::output-prefix must not be")
  message(FATAL_ERROR "Expected output-prefix error, got:\n${stdout}\n${stderr}")
endif()
