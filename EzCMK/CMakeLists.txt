# Entry point for EzCMK scripts exposed to the caller project and its subprojects.

cmake_minimum_required(VERSION 3.29)
project(EZCMK_PROJECT)

message(STATUS "Loading EzCMK with CMake ${CMAKE_VERSION}")

option(EZCMK_TESTING "Should EzCMK build ALL tests of every sub project?" OFF)
option(EZCMK_INTERNAL_TESTING "Should EzCMK run its own internal tests to ensure it works properly?" OFF)

include(Bootstrapper.cmake)
include(TargetProjectCreator.cmake)
include(Options.cmake)
include(Library.cmake)
include(Executable.cmake)
include(Vendor.cmake)
include(Testing.cmake)
include(Install.cmake)

if (EZCMK_TESTING)
    message(STATUS "Building TESTS for EVERY EzCMK target")
    enable_testing()
endif ()

if (EZCMK_INTERNAL_TESTING)
    enable_testing()
    add_subdirectory(tests)
endif ()
