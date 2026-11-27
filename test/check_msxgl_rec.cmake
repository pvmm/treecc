if(NOT DEFINED TREECC_EXECUTABLE OR NOT DEFINED RECIPE OR
   NOT DEFINED MSXGL_RECIPE OR NOT DEFINED DEFINITIONS OR
   NOT DEFINED WORKING_DIRECTORY OR NOT DEFINED FUNCTION_DIR)
  message(FATAL_ERROR "Missing required MSXGL recipe test parameter")
endif()

file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")
execute_process(
  COMMAND "${TREECC_EXECUTABLE}" "${RECIPE}" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "TreeCC failed (${result}):\n${stdout}\n${stderr}")
endif()

file(GLOB_RECURSE function_files "${FUNCTION_DIR}/*.c")
list(LENGTH function_files expected)
file(READ "${MSXGL_RECIPE}" recipe_text)

string(REGEX MATCHALL "sdcc::function [A-Za-z_][A-Za-z0-9_]*" declarations
  "${recipe_text}")
string(REGEX MATCHALL "signature \"" signatures "${recipe_text}")
string(REGEX MATCHALL "contents: [.]INCLUDE[(]" includes "${recipe_text}")
string(REGEX MATCHALL "sdcc::function: registered " registered "${stdout}")

list(LENGTH declarations declared)
list(LENGTH signatures signature_count)
list(LENGTH includes include_count)
list(LENGTH registered registered_count)

if(NOT declared EQUAL expected)
  message(FATAL_ERROR "Expected ${expected} function declarations, found ${declared}")
endif()
if(NOT signature_count EQUAL expected)
  message(FATAL_ERROR "Expected ${expected} signatures, found ${signature_count}")
endif()
if(NOT include_count EQUAL expected)
  message(FATAL_ERROR "Expected ${expected} contents includes, found ${include_count}")
endif()
if(NOT registered_count EQUAL expected)
  message(FATAL_ERROR "Expected ${expected} registered functions, found ${registered_count}")
endif()
