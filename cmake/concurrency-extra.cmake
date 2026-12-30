# SPDX-License-Identifier: BSD-2-Clause
# Adds our sources to the Core and Concurrency libraries of the Swift project's Core build (CMAKE_PROJECT_INCLUDE; the checkout stays
# untouched): the target exists once the top CMakeLists has been read.
if(PROJECT_IS_TOP_LEVEL AND NOT PEAR_CONCURRENCY_EXTRA)
  set(PEAR_CONCURRENCY_EXTRA TRUE)
  # the path is expanded now, not when the deferred call runs
  cmake_language(EVAL CODE "cmake_language(DEFER CALL target_sources swift_Concurrency PRIVATE [[${CMAKE_CURRENT_LIST_DIR}/concurrency-extra.c]])")
  foreach(f PrespecializeApple.swift StringExtra.swift tagged.c)
    cmake_language(EVAL CODE "cmake_language(DEFER CALL target_sources swiftCore PRIVATE [[${CMAKE_CURRENT_LIST_DIR}/../overlays/core/${f}]])")
  endforeach()
  # the module keeps a table of which source belongs to which group: a copy of it with our files, given after the project's own
  file(READ "${PROJECT_SOURCE_DIR}/Core/GroupInfo.json" groups)
  string(REPLACE "\"Prespecialize.swift\"," "\"Prespecialize.swift\", \"PrespecializeApple.swift\", \"StringExtra.swift\"," groups "${groups}")
  file(WRITE "${PROJECT_BINARY_DIR}/GroupInfo-pear.json" "${groups}")
  cmake_language(EVAL CODE "cmake_language(DEFER CALL target_compile_options swiftCore PRIVATE [[$<$<COMPILE_LANGUAGE:Swift>:SHELL:-Xfrontend -group-info-path -Xfrontend ${PROJECT_BINARY_DIR}/GroupInfo-pear.json>]])")
  # RemoteMirror decodes whether a task of a runtime with priority escalation (Apple's) runs, and its async backtrace and thread,
  # only with libdispatch's lock header; the folder holds that header alone, for this one target
  file(COPY "${CMAKE_CURRENT_LIST_DIR}/../upstream/libdispatch/private/swift_concurrency_private.h" DESTINATION "${PROJECT_BINARY_DIR}/pear-mirror/dispatch")
  cmake_language(EVAL CODE "cmake_language(DEFER CALL target_include_directories swiftRemoteMirror PRIVATE [[${PROJECT_BINARY_DIR}/pear-mirror]] [[${CMAKE_CURRENT_LIST_DIR}/../overlays/private/mirror]])")
endif()
