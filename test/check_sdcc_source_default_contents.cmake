if(NOT DEFINED TREECC_EXECUTABLE OR NOT DEFINED FIXTURES_DIR OR
   NOT DEFINED DEFINITIONS OR NOT DEFINED WORKING_DIRECTORY)
  message(FATAL_ERROR "Missing required SDCC default-contents test parameter")
endif()

file(REMOVE_RECURSE "${WORKING_DIRECTORY}")
file(MAKE_DIRECTORY "${WORKING_DIRECTORY}")

# Case 1: no contents -> defaults to <name>.c
configure_file("${FIXTURES_DIR}/sdcc_source_default_contents.rec"
  "${WORKING_DIRECTORY}/main.rec" COPYONLY)
configure_file("${FIXTURES_DIR}/sdcc_source_default_contents.c"
  "${WORKING_DIRECTORY}/main.c" COPYONLY)
execute_process(
  COMMAND "${TREECC_EXECUTABLE}" "${WORKING_DIRECTORY}/main.rec" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "Case 1 failed (${result}):\n${stdout}\n${stderr}")
endif()
file(READ "${WORKING_DIRECTORY}/out/main.c" generated_c)
string(FIND "${generated_c}" "int main(void) { return 0; }" found_c)
if(found_c EQUAL -1)
  message(FATAL_ERROR "Case 1 did not include default .c contents:\n${generated_c}")
endif()

# Case 2: no contents and no .c -> falls back to <name>.asm
file(REMOVE_RECURSE "${WORKING_DIRECTORY}/out")
configure_file("${FIXTURES_DIR}/sdcc_source_default_contents_asm.rec"
  "${WORKING_DIRECTORY}/main_asm.rec" COPYONLY)
configure_file("${FIXTURES_DIR}/sdcc_source_default_contents_asm.asm"
  "${WORKING_DIRECTORY}/main_asm.asm" COPYONLY)
execute_process(
  COMMAND "${TREECC_EXECUTABLE}" "${WORKING_DIRECTORY}/main_asm.rec" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "Case 2 failed (${result}):\n${stdout}\n${stderr}")
endif()
file(READ "${WORKING_DIRECTORY}/out/main_asm.asm" generated_asm)
string(FIND "${generated_asm}" "main_asm:" found_asm)
if(found_asm EQUAL -1)
  message(FATAL_ERROR "Case 2 did not include default .asm contents:\n${generated_asm}")
endif()

# Case 3: language c + no contents -> only .c is considered (ignore .asm)
file(REMOVE_RECURSE "${WORKING_DIRECTORY}/out")
configure_file("${FIXTURES_DIR}/sdcc_source_default_contents_language.rec"
  "${WORKING_DIRECTORY}/main_lang.rec" COPYONLY)
configure_file("${FIXTURES_DIR}/sdcc_source_default_contents_language.c"
  "${WORKING_DIRECTORY}/main_lang.c" COPYONLY)
configure_file("${FIXTURES_DIR}/sdcc_source_default_contents_language.asm"
  "${WORKING_DIRECTORY}/main_lang.asm" COPYONLY)
execute_process(
  COMMAND "${TREECC_EXECUTABLE}" "${WORKING_DIRECTORY}/main_lang.rec" "${DEFINITIONS}"
  WORKING_DIRECTORY "${WORKING_DIRECTORY}"
  RESULT_VARIABLE result
  OUTPUT_VARIABLE stdout
  ERROR_VARIABLE stderr
)
if(NOT result EQUAL 0)
  message(FATAL_ERROR "Case 3 failed (${result}):\n${stdout}\n${stderr}")
endif()
file(READ "${WORKING_DIRECTORY}/out/main_lang.c" generated_lang)
string(FIND "${generated_lang}" "int main_lang(void) { return 1; }" found_lang_c)
string(FIND "${generated_lang}" "main_lang:" found_lang_asm)
if(found_lang_c EQUAL -1)
  message(FATAL_ERROR "Case 3 did not include default .c contents:\n${generated_lang}")
endif()
if(NOT found_lang_asm EQUAL -1)
  message(FATAL_ERROR "Case 3 incorrectly included .asm contents when language c was specified:\n${generated_lang}")
endif()
