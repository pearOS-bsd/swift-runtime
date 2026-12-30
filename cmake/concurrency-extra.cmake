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
endif()
