# Common testing interface across all EzCMK projects and targets.

#[[
  Determines whether tests are enabled for TARGET_NAME.
  Precedence: explicit disable -> explicit target enable -> project enable -> global EZCMK_TESTING.
]]
function(EzCMK_AreTestsEnabledForTarget TARGET_NAME OUT_VAR)
    get_property(_disabled GLOBAL PROPERTY "EZCMK_TESTS_DISABLED_FOR_TARGET_${TARGET_NAME}")
    if (_disabled)
        set(${OUT_VAR} OFF PARENT_SCOPE)
        return()
    endif ()

    get_property(_target_enabled GLOBAL PROPERTY "EZCMK_TESTS_ENABLED_FOR_TARGET_${TARGET_NAME}")
    if (_target_enabled)
        set(${OUT_VAR} ON PARENT_SCOPE)
        return()
    endif ()

    get_property(_proj GLOBAL PROPERTY EZCMK_CURRENT_PROJECT)
    if (NOT _proj)
        set(_proj "${EZCMK_CALLER_PROJECT_NAME}")
    endif ()

    get_property(_proj_enabled GLOBAL PROPERTY "EZCMK_TESTS_ENABLED_FOR_PROJECT_${_proj}")
    if (_proj_enabled)
        set(${OUT_VAR} ON PARENT_SCOPE)
    elseif (DEFINED "EZCMK_TESTS_ARE_ENABLED_FOR_PROJECT_${EZCMK_CALLER_PROJECT_NAME}")
        set(${OUT_VAR} ON PARENT_SCOPE)
    elseif (DEFINED "EZCMK_TESTS_ARE_ENABLED_FOR_TARGET_${TARGET_NAME}")
        set(${OUT_VAR} ON PARENT_SCOPE)
    elseif (EZCMK_TESTING)
        set(${OUT_VAR} ON PARENT_SCOPE)
    else ()
        set(${OUT_VAR} OFF PARENT_SCOPE)
    endif ()
endfunction()

#[[
  Enables tests for a named project and calls enable_testing().
]]
function(EzCMK_EnableTestsForProject PROJECT_NAME)
    message(STATUS "Enabled tests for ${PROJECT_NAME}")
    enable_testing()
    set_property(GLOBAL PROPERTY "EZCMK_TESTS_ENABLED_FOR_PROJECT_${PROJECT_NAME}" ON)
    set("EZCMK_TESTS_ARE_ENABLED_FOR_PROJECT_${PROJECT_NAME}" ON PARENT_SCOPE)
endfunction()

#[[
  Enables tests for the currently bootstrapped project.
]]
function(EzCMK_EnableTestsForCurrentProject)
    get_property(_proj GLOBAL PROPERTY EZCMK_CURRENT_PROJECT)
    if (NOT _proj)
        set(_proj "${EZCMK_CALLER_PROJECT_NAME}")
    endif ()
    message(STATUS "Enabled tests for ${_proj}")
    enable_testing()
    set_property(GLOBAL PROPERTY "EZCMK_TESTS_ENABLED_FOR_PROJECT_${_proj}" ON)
    set("EZCMK_TESTS_ARE_ENABLED_FOR_PROJECT_${_proj}" ON PARENT_SCOPE)
endfunction()

#[[
  Enables tests for a single target.
]]
function(EzCMK_EnableTestsForTarget TARGET_NAME)
    enable_testing()
    set_property(GLOBAL PROPERTY "EZCMK_TESTS_DISABLED_FOR_TARGET_${TARGET_NAME}" OFF)
    set_property(GLOBAL PROPERTY "EZCMK_TESTS_ENABLED_FOR_TARGET_${TARGET_NAME}" ON)
    set("EZCMK_TESTS_ARE_ENABLED_FOR_TARGET_${TARGET_NAME}" ON PARENT_SCOPE)
endfunction()

#[[
  Explicitly disables tests for a single target (overrides project and global flags).
]]
function(EzCMK_DisableTestsForTarget TARGET_NAME)
    set_property(GLOBAL PROPERTY "EZCMK_TESTS_ENABLED_FOR_TARGET_${TARGET_NAME}" OFF)
    set_property(GLOBAL PROPERTY "EZCMK_TESTS_DISABLED_FOR_TARGET_${TARGET_NAME}" ON)
endfunction()

#[[
  Adds a test executable and registers it with CTest if tests are enabled for TESTED_TARGET.
  TESTED_TARGET is automatically linked if provided.
  Supports CTest properties: ARGS, WORKING_DIRECTORY, LABELS, TIMEOUT, ENVIRONMENT,
  WILL_FAIL, PASS_REGEX, FAIL_REGEX, PROPERTIES.
]]
function(EzCMK_AddTest)
    set(options WILL_FAIL)
    set(oneValueArgs
            TESTED_TARGET
            TEST_NAME
            WORKING_DIRECTORY
            TIMEOUT
            PASS_REGEX
            FAIL_REGEX
            CXX_STANDARD
            WARNING_LEVEL
            PRECOMPILED_HEADER
            REUSE_PCH_FROM
            FOLDER
    )
    set(multiValueArgs
            TEST_FILES
            TEST_LIBRARIES
            INCLUDED_DIRS
            DEFINITIONS
            COMPILE_OPTIONS
            LINK_OPTIONS
            PROFILES
            SANITIZERS
            ARGS
            LABELS
            ENVIRONMENT
            PROPERTIES
    )
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    set(_target_key "")
    if (DEFINED ARG_TESTED_TARGET)
        set(_target_key "${ARG_TESTED_TARGET}")
    endif ()

    EzCMK_AreTestsEnabledForTarget("${_target_key}" ENABLE)
    if (NOT ENABLE)
        return()
    endif ()

    if (_target_key)
        set(TEST_TARGET_NAME "${_target_key}_${ARG_TEST_NAME}")
        set(_ctest_name "${_target_key}.${ARG_TEST_NAME}")
        message(STATUS "Adding test ${ARG_TEST_NAME} for ${_target_key}")
    else ()
        set(TEST_TARGET_NAME "${ARG_TEST_NAME}")
        set(_ctest_name "${ARG_TEST_NAME}")
        message(STATUS "Adding standalone test ${ARG_TEST_NAME}")
    endif ()

    set(_libs "")
    if (_target_key)
        list(APPEND _libs "${_target_key}")
    endif ()
    if (DEFINED ARG_TEST_LIBRARIES)
        foreach (_lib IN LISTS ARG_TEST_LIBRARIES)
            if (NOT _lib STREQUAL "")
                list(APPEND _libs "${_lib}")
            endif ()
        endforeach ()
    endif ()

    set(_exe_args NAME "${TEST_TARGET_NAME}" FILE_LIST ${ARG_TEST_FILES})
    if (_libs)
        list(APPEND _exe_args LINKED_LIBRARIES ${_libs})
    endif ()
    foreach (_opt IN ITEMS CXX_STANDARD WARNING_LEVEL PRECOMPILED_HEADER REUSE_PCH_FROM FOLDER)
        if (DEFINED "ARG_${_opt}")
            list(APPEND _exe_args "${_opt}" "${ARG_${_opt}}")
        endif ()
    endforeach ()
    foreach (_list_opt IN ITEMS INCLUDED_DIRS DEFINITIONS COMPILE_OPTIONS LINK_OPTIONS PROFILES SANITIZERS)
        if (DEFINED "ARG_${_list_opt}")
            list(APPEND _exe_args "${_list_opt}" ${ARG_${_list_opt}})
        endif ()
    endforeach ()

    EzCMK_AddExecutable(${_exe_args})

    if (DEFINED ARG_ARGS)
        add_test(NAME "${_ctest_name}" COMMAND "${TEST_TARGET_NAME}" ${ARG_ARGS})
    else ()
        add_test(NAME "${_ctest_name}" COMMAND "${TEST_TARGET_NAME}")
    endif ()

    set(_test_props "")
    if (DEFINED ARG_WORKING_DIRECTORY)
        list(APPEND _test_props WORKING_DIRECTORY "${ARG_WORKING_DIRECTORY}")
    endif ()
    if (DEFINED ARG_LABELS)
        set_property(TEST "${_ctest_name}" PROPERTY LABELS ${ARG_LABELS})
    endif ()
    if (DEFINED ARG_TIMEOUT)
        list(APPEND _test_props TIMEOUT "${ARG_TIMEOUT}")
    endif ()
    if (DEFINED ARG_ENVIRONMENT)
        list(APPEND _test_props ENVIRONMENT "${ARG_ENVIRONMENT}")
    endif ()
    if (ARG_WILL_FAIL)
        list(APPEND _test_props WILL_FAIL TRUE)
    endif ()
    if (DEFINED ARG_PASS_REGEX)
        list(APPEND _test_props PASS_REGULAR_EXPRESSION "${ARG_PASS_REGEX}")
    endif ()
    if (DEFINED ARG_FAIL_REGEX)
        list(APPEND _test_props FAIL_REGULAR_EXPRESSION "${ARG_FAIL_REGEX}")
    endif ()
    if (DEFINED ARG_PROPERTIES)
        list(APPEND _test_props ${ARG_PROPERTIES})
    endif ()

    if (_test_props)
        set_tests_properties("${_ctest_name}" PROPERTIES ${_test_props})
    endif ()
endfunction()
