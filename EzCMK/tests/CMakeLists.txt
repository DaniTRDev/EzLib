# Internal tests for EzCMK. All generated files live inside ${CMAKE_CURRENT_BINARY_DIR}.

set(_ezcmk_test_root "${CMAKE_CURRENT_BINARY_DIR}/ezcmk_internal_tests")
file(REMOVE_RECURSE "${_ezcmk_test_root}")
file(MAKE_DIRECTORY "${_ezcmk_test_root}")

function(EzCMK_Test_CreateTarget)
    set(_target_dir "${_ezcmk_test_root}/NEW_TARGET")
    set(_pch "${_target_dir}/hdrs/PreCompiledHeader.h")

    EzCMK_CreateTarget(
            NAME "NEW_TARGET"
            TARGET_DIR_PATH "${_target_dir}"
            WAS_CREATED _created
            INCLUDE_DIR "hdrs"
            SRC_DIR "sources"
            TESTS_DIR "unit_tests"
            CREATE_INFO_MD
            PRECOMPILED_HEADER "${_pch}"
    )

    if (NOT _created)
        message(FATAL_ERROR "EzCMK_Test_CreateTarget: expected WAS_CREATED=ON on first call")
    endif ()
    foreach (_p IN ITEMS
            "${_target_dir}/hdrs"
            "${_target_dir}/sources"
            "${_target_dir}/unit_tests"
            "${_target_dir}/CMakeLists.txt"
            "${_target_dir}/Information.md"
            "${_pch}")
        if (NOT EXISTS "${_p}")
            message(FATAL_ERROR "EzCMK_Test_CreateTarget: missing expected path ${_p}")
        endif ()
    endforeach ()

    # Second call on the same directory must not report WAS_CREATED=ON.
    EzCMK_CreateTarget(
            NAME "NEW_TARGET"
            TARGET_DIR_PATH "${_target_dir}"
            WAS_CREATED _created_again
    )
    if (_created_again)
        message(FATAL_ERROR "EzCMK_Test_CreateTarget: expected WAS_CREATED=OFF on existing target")
    endif ()
endfunction()

function(EzCMK_Test_ProjectOptionsAndNamespace)
    EzCMK_Bootstrap(PROJECT "EzCMK_SelfTest" NAMESPACE "EzSelf" CXX_STANDARD 23 LIBRARY_TYPE STATIC)
    EzCMK_SetProjectOption(KEY "CUSTOM_FLAG" VALUE "HELLO")
    EzCMK_GetProjectOption(KEY "CUSTOM_FLAG" OUT_VAR _val)
    if (NOT _val STREQUAL "HELLO")
        message(FATAL_ERROR "EzCMK_Test_ProjectOptionsAndNamespace: expected HELLO, got '${_val}'")
    endif ()
    EzCMK_GetProjectOption(KEY "MISSING_KEY" OUT_VAR _def DEFAULT "FALLBACK")
    if (NOT _def STREQUAL "FALLBACK")
        message(FATAL_ERROR "EzCMK_Test_ProjectOptionsAndNamespace: expected FALLBACK, got '${_def}'")
    endif ()
    EzCMK_GetNamespace(OUT_VAR _ns)
    if (NOT _ns STREQUAL "EzSelf")
        message(FATAL_ERROR "EzCMK_Test_ProjectOptionsAndNamespace: expected namespace EzSelf, got '${_ns}'")
    endif ()
endfunction()

function(EzCMK_Test_ProfilesLibsExesAndTests)
    EzCMK_Bootstrap(PROJECT "EzCMK_SelfTest" NAMESPACE "EzSelf" CXX_STANDARD 23 LIBRARY_TYPE STATIC)

    # Header-only interface library.
    set(_hdr_dir "${_ezcmk_test_root}/hdr_lib/include")
    file(MAKE_DIRECTORY "${_hdr_dir}")
    file(WRITE "${_hdr_dir}/ez_hdr.hpp" "#pragma once\ninline constexpr int kEzVal = 42;\n")
    EzCMK_AddInterfaceLib(
            NAME "EzCMK_HdrLib"
            INCLUDED_DIRS "${_hdr_dir}"
            INTERFACE_DEFINITIONS "EZ_HDR_ENABLED=1"
    )
    if (NOT TARGET EzSelf::EzCMK_HdrLib)
        message(FATAL_ERROR "Expected alias target EzSelf::EzCMK_HdrLib")
    endif ()

    # Reusable profile.
    EzCMK_DefineProfile(
            NAME "EzCMK_TestProfile"
            CXX_STANDARD 23
            WARNING_LEVEL STRICT
            DEFINITIONS "EZ_PROFILE_DEF=7"
    )

    # Static library using profile + visibility-scoped options.
    set(_lib_dir "${_ezcmk_test_root}/static_lib")
    file(MAKE_DIRECTORY "${_lib_dir}/include" "${_lib_dir}/src")
    file(WRITE "${_lib_dir}/include/ez_static.hpp" "#pragma once\nint ez_compute();\n")
    file(WRITE "${_lib_dir}/src/ez_static.cpp" "#include \"ez_static.hpp\"\n#include \"ez_hdr.hpp\"\nint ez_compute() { return kEzVal + EZ_PROFILE_DEF; }\n")
    EzCMK_ConfigureLib(
            NAME "EzCMK_StaticLib"
            BUILD_TYPE STATIC
            FILE_LIST "${_lib_dir}/src/ez_static.cpp" "${_lib_dir}/include/ez_static.hpp"
            PROFILES "EzCMK_TestProfile"
            PUBLIC_INCLUDED_DIRS "${_lib_dir}/include"
            PUBLIC_LINKED_LIBRARIES EzSelf::EzCMK_HdrLib
    )
    EzCMK_LibCompileOption("EzCMK_StaticLib" ALL "-DEZ_OPT_UNUSED=0")
    if (NOT TARGET EzSelf::EzCMK_StaticLib)
        message(FATAL_ERROR "Expected alias target EzSelf::EzCMK_StaticLib")
    endif ()

    # Vendor keyword mode with local SOURCE_DIR and CACHE_VARS.
    set(_vendor_dir "${_ezcmk_test_root}/local_vendor")
    file(MAKE_DIRECTORY "${_vendor_dir}")
    file(WRITE "${_vendor_dir}/CMakeLists.txt"
            "cmake_minimum_required(VERSION 3.29)\n"
            "project(EzLocalVendor)\n"
            "option(EZ_VENDOR_OPT \"vendor opt\" OFF)\n"
            "add_library(EzLocalVendorLib INTERFACE)\n"
            "target_compile_definitions(EzLocalVendorLib INTERFACE EZ_VENDOR_ENABLED=1)\n"
    )
    EzCMK_AddVendor(
            NAME "EzLocalVendor"
            SOURCE_DIR "${_vendor_dir}"
            CACHE_VARS "EZ_VENDOR_OPT=ON"
    )
    if (NOT TARGET EzLocalVendorLib)
        message(FATAL_ERROR "Expected vendor target EzLocalVendorLib")
    endif ()

    # Per-target enable/disable precedence.
    EzCMK_EnableTestsForTarget("EzCMK_EnabledOnly")
    EzCMK_AreTestsEnabledForTarget("EzCMK_EnabledOnly" _en1)
    if (NOT _en1)
        message(FATAL_ERROR "Expected EzCMK_EnabledOnly tests to be ON")
    endif ()
    EzCMK_DisableTestsForTarget("EzCMK_EnabledOnly")
    EzCMK_AreTestsEnabledForTarget("EzCMK_EnabledOnly" _en2)
    if (_en2)
        message(FATAL_ERROR "Expected EzCMK_EnabledOnly tests to be OFF after disable")
    endif ()

    # Executable + CTest test using EzCMK_AddTest.
    set(_test_cpp "${_ezcmk_test_root}/selftest_main.cpp")
    file(WRITE "${_test_cpp}"
            "#include <iostream>\n"
            "#include \"ez_static.hpp\"\n"
            "int main(int argc, char **argv) {\n"
            "    int val = ez_compute();\n"
            "    if (val != 49) return 1;\n"
            "    std::cout << \"EZCMK_SELFTEST_OK:\" << val << (argc > 1 ? argv[1] : \"\") << std::endl;\n"
            "    return 0;\n"
            "}\n"
    )
    EzCMK_EnableTestsForTarget("EzCMK_StaticLib")
    EzCMK_AddTest(
            TESTED_TARGET "EzCMK_StaticLib"
            TEST_NAME "SelfTest"
            TEST_FILES "${_test_cpp}"
            TEST_LIBRARIES EzLocalVendorLib
            ARGS ":ARG"
            LABELS "ezcmk" "internal"
            TIMEOUT 30
            PASS_REGEX "EZCMK_SELFTEST_OK:49:ARG"
    )
endfunction()

EzCMK_Test_CreateTarget()
EzCMK_Test_ProjectOptionsAndNamespace()
EzCMK_Test_ProfilesLibsExesAndTests()
