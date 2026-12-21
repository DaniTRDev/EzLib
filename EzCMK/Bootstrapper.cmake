# Bootstraps EzCMK into a caller project and stores project-scoped configuration options.

#[[
  Sets a project-scoped configuration option stored as a global CMake property
  so nested subdirectories inherit it consistently.
  Arguments:
    KEY     (required) Option key name.
    VALUE   (required) Value to store.
    PROJECT (optional) Project name; defaults to current bootstrapped project.
]]
function(EzCMK_SetProjectOption)
    set(options)
    set(oneValueArgs KEY VALUE PROJECT)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_KEY OR ARG_KEY STREQUAL "")
        message(FATAL_ERROR "EzCMK_SetProjectOption: KEY is required")
    endif ()

    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        set(_ezcmk_proj "${ARG_PROJECT}")
    else ()
        get_property(_ezcmk_proj GLOBAL PROPERTY EZCMK_CURRENT_PROJECT)
        if (NOT _ezcmk_proj)
            set(_ezcmk_proj "${EZCMK_CALLER_PROJECT_NAME}")
        endif ()
    endif ()

    set_property(GLOBAL PROPERTY "EZCMK_OPT_${_ezcmk_proj}_${ARG_KEY}" "${ARG_VALUE}")
endfunction()

#[[
  Retrieves a project-scoped configuration option.
  Arguments:
    KEY     (required) Option key name.
    OUT_VAR (required) Output variable name set in parent scope.
    PROJECT (optional) Project name; defaults to current bootstrapped project.
    DEFAULT (optional) Fallback value if the option is not set.
]]
function(EzCMK_GetProjectOption)
    set(options)
    set(oneValueArgs KEY OUT_VAR PROJECT DEFAULT)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_KEY OR NOT DEFINED ARG_OUT_VAR)
        message(FATAL_ERROR "EzCMK_GetProjectOption: KEY and OUT_VAR are required")
    endif ()

    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        set(_ezcmk_proj "${ARG_PROJECT}")
    else ()
        get_property(_ezcmk_proj GLOBAL PROPERTY EZCMK_CURRENT_PROJECT)
        if (NOT _ezcmk_proj)
            set(_ezcmk_proj "${EZCMK_CALLER_PROJECT_NAME}")
        endif ()
    endif ()

    get_property(_ezcmk_val GLOBAL PROPERTY "EZCMK_OPT_${_ezcmk_proj}_${ARG_KEY}" SET)
    if (_ezcmk_val)
        get_property(_ezcmk_result GLOBAL PROPERTY "EZCMK_OPT_${_ezcmk_proj}_${ARG_KEY}")
        set(${ARG_OUT_VAR} "${_ezcmk_result}" PARENT_SCOPE)
    elseif (DEFINED ARG_DEFAULT)
        set(${ARG_OUT_VAR} "${ARG_DEFAULT}" PARENT_SCOPE)
    else ()
        set(${ARG_OUT_VAR} "" PARENT_SCOPE)
    endif ()
endfunction()

#[[
  Sets the alias namespace (e.g. "EzLib" -> "EzLib::<Target>") for a project.
  Arguments:
    VALUE   (required) Namespace prefix.
    PROJECT (optional) Project name; defaults to current bootstrapped project.
]]
function(EzCMK_SetNamespace VALUE)
    set(options)
    set(oneValueArgs PROJECT)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        EzCMK_SetProjectOption(KEY "NAMESPACE" VALUE "${VALUE}" PROJECT "${ARG_PROJECT}")
    else ()
        EzCMK_SetProjectOption(KEY "NAMESPACE" VALUE "${VALUE}")
    endif ()
endfunction()

#[[
  Retrieves the alias namespace for a project.
  Arguments:
    OUT_VAR (required) Output variable name.
    PROJECT (optional) Project name; defaults to current bootstrapped project.
]]
function(EzCMK_GetNamespace)
    set(options)
    set(oneValueArgs OUT_VAR PROJECT)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        EzCMK_GetProjectOption(KEY "NAMESPACE" OUT_VAR _ezcmk_ns PROJECT "${ARG_PROJECT}" DEFAULT "")
    else ()
        EzCMK_GetProjectOption(KEY "NAMESPACE" OUT_VAR _ezcmk_ns DEFAULT "")
    endif ()
    set(${ARG_OUT_VAR} "${_ezcmk_ns}" PARENT_SCOPE)
endfunction()

#[[
  Configures default output directories for targets created in a project.
  Arguments:
    BIN_DIR     (optional) Runtime output directory (executables, DLLs).
    LIB_DIR     (optional) Shared library output directory.
    ARCHIVE_DIR (optional) Static library / import library output directory.
    PROJECT     (optional) Project name.
]]
function(EzCMK_SetOutputDirectories)
    set(options)
    set(oneValueArgs BIN_DIR LIB_DIR ARCHIVE_DIR PROJECT)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    set(_ezcmk_proj_arg "")
    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        set(_ezcmk_proj_arg PROJECT "${ARG_PROJECT}")
    endif ()

    if (DEFINED ARG_BIN_DIR)
        EzCMK_SetProjectOption(KEY "RUNTIME_OUTPUT_DIR" VALUE "${ARG_BIN_DIR}" ${_ezcmk_proj_arg})
    endif ()
    if (DEFINED ARG_LIB_DIR)
        EzCMK_SetProjectOption(KEY "LIBRARY_OUTPUT_DIR" VALUE "${ARG_LIB_DIR}" ${_ezcmk_proj_arg})
    endif ()
    if (DEFINED ARG_ARCHIVE_DIR)
        EzCMK_SetProjectOption(KEY "ARCHIVE_OUTPUT_DIR" VALUE "${ARG_ARCHIVE_DIR}" ${_ezcmk_proj_arg})
    endif ()
endfunction()

#[[
  Bootstraps EzCMK into the caller project.
  Can be called with no arguments for backwards compatibility or with keyword options:
    PROJECT                 (optional) Overrides ${PROJECT_NAME}.
    NAMESPACE               (optional) Creates <NAMESPACE>::<Target> aliases on libraries/executables.
    CXX_STANDARD            (optional) Default C++ standard (e.g. 17, 20, 23, 26).
    CXX_EXTENSIONS          (optional) ON/OFF default for CXX_EXTENSIONS.
    LIBRARY_TYPE            (optional) Default library build type (STATIC or SHARED).
    WARNING_LEVEL           (optional) NONE | DEFAULT | STRICT | PEDANTIC.
    WARNINGS_AS_ERRORS      (optional) ON/OFF.
    PIC                     (optional) ON/OFF default for POSITION_INDEPENDENT_CODE.
    ENABLE_IPO              (optional) ON/OFF default for interprocedural optimization (LTO).
    OUTPUT_DIR              (optional) Base directory; sets bin/ and lib/ output directories.
    ENABLE_TESTS            (optional) ON/OFF to enable tests for this project.
    EXPORT_COMPILE_COMMANDS (optional) ON/OFF.
]]
function(EzCMK_Bootstrap)
    set(options)
    set(oneValueArgs
            PROJECT
            NAMESPACE
            CXX_STANDARD
            CXX_EXTENSIONS
            LIBRARY_TYPE
            WARNING_LEVEL
            WARNINGS_AS_ERRORS
            PIC
            ENABLE_IPO
            OUTPUT_DIR
            ENABLE_TESTS
            EXPORT_COMPILE_COMMANDS
    )
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        set(_ezcmk_proj "${ARG_PROJECT}")
    else ()
        set(_ezcmk_proj "${PROJECT_NAME}")
    endif ()

    set(EZCMK_CALLER_PROJECT_NAME "${_ezcmk_proj}" PARENT_SCOPE)
    set_property(GLOBAL PROPERTY EZCMK_CURRENT_PROJECT "${_ezcmk_proj}")

    # Detect platform and compiler once and expose as globals + parent-scope variables.
    set(_plat_win OFF)
    set(_plat_linux OFF)
    set(_plat_macos OFF)
    if (WIN32)
        set(_plat_win ON)
    elseif (APPLE)
        set(_plat_macos ON)
    elseif (UNIX)
        set(_plat_linux ON)
    endif ()

    set(_comp_msvc OFF)
    set(_comp_gcc OFF)
    set(_comp_clang OFF)
    if (MSVC)
        set(_comp_msvc ON)
    elseif (CMAKE_CXX_COMPILER_ID MATCHES "Clang")
        set(_comp_clang ON)
    elseif (CMAKE_CXX_COMPILER_ID STREQUAL "GNU")
        set(_comp_gcc ON)
    endif ()

    set_property(GLOBAL PROPERTY EZCMK_PLATFORM_WINDOWS "${_plat_win}")
    set_property(GLOBAL PROPERTY EZCMK_PLATFORM_LINUX "${_plat_linux}")
    set_property(GLOBAL PROPERTY EZCMK_PLATFORM_MACOS "${_plat_macos}")
    set_property(GLOBAL PROPERTY EZCMK_COMPILER_MSVC "${_comp_msvc}")
    set_property(GLOBAL PROPERTY EZCMK_COMPILER_GCC "${_comp_gcc}")
    set_property(GLOBAL PROPERTY EZCMK_COMPILER_CLANG "${_comp_clang}")

    set(EZCMK_PLATFORM_WINDOWS "${_plat_win}" PARENT_SCOPE)
    set(EZCMK_PLATFORM_LINUX "${_plat_linux}" PARENT_SCOPE)
    set(EZCMK_PLATFORM_MACOS "${_plat_macos}" PARENT_SCOPE)
    set(EZCMK_COMPILER_MSVC "${_comp_msvc}" PARENT_SCOPE)
    set(EZCMK_COMPILER_GCC "${_comp_gcc}" PARENT_SCOPE)
    set(EZCMK_COMPILER_CLANG "${_comp_clang}" PARENT_SCOPE)

    if (DEFINED ARG_NAMESPACE)
        EzCMK_SetProjectOption(KEY "NAMESPACE" VALUE "${ARG_NAMESPACE}" PROJECT "${_ezcmk_proj}")
    endif ()
    if (DEFINED ARG_CXX_STANDARD)
        EzCMK_SetProjectOption(KEY "CXX_STANDARD" VALUE "${ARG_CXX_STANDARD}" PROJECT "${_ezcmk_proj}")
    endif ()
    if (DEFINED ARG_CXX_EXTENSIONS)
        EzCMK_SetProjectOption(KEY "CXX_EXTENSIONS" VALUE "${ARG_CXX_EXTENSIONS}" PROJECT "${_ezcmk_proj}")
    endif ()
    if (DEFINED ARG_LIBRARY_TYPE)
        EzCMK_SetProjectOption(KEY "BUILD_TYPE" VALUE "${ARG_LIBRARY_TYPE}" PROJECT "${_ezcmk_proj}")
        set("EZCMK_PROJECT_${_ezcmk_proj}_BUILD_TYPE" "${ARG_LIBRARY_TYPE}" PARENT_SCOPE)
    endif ()
    if (DEFINED ARG_WARNING_LEVEL)
        EzCMK_SetProjectOption(KEY "WARNING_LEVEL" VALUE "${ARG_WARNING_LEVEL}" PROJECT "${_ezcmk_proj}")
    endif ()
    if (DEFINED ARG_WARNINGS_AS_ERRORS)
        EzCMK_SetProjectOption(KEY "WARNINGS_AS_ERRORS" VALUE "${ARG_WARNINGS_AS_ERRORS}" PROJECT "${_ezcmk_proj}")
    endif ()
    if (DEFINED ARG_PIC)
        EzCMK_SetProjectOption(KEY "PIC" VALUE "${ARG_PIC}" PROJECT "${_ezcmk_proj}")
    endif ()
    if (DEFINED ARG_ENABLE_IPO)
        EzCMK_SetProjectOption(KEY "ENABLE_IPO" VALUE "${ARG_ENABLE_IPO}" PROJECT "${_ezcmk_proj}")
    endif ()
    if (DEFINED ARG_OUTPUT_DIR)
        EzCMK_SetOutputDirectories(
                BIN_DIR "${ARG_OUTPUT_DIR}/bin"
                LIB_DIR "${ARG_OUTPUT_DIR}/lib"
                ARCHIVE_DIR "${ARG_OUTPUT_DIR}/lib"
                PROJECT "${_ezcmk_proj}"
        )
    endif ()
    if (DEFINED ARG_ENABLE_TESTS AND ARG_ENABLE_TESTS)
        EzCMK_EnableTestsForProject("${_ezcmk_proj}")
    endif ()
    if (DEFINED ARG_EXPORT_COMPILE_COMMANDS)
        set(CMAKE_EXPORT_COMPILE_COMMANDS "${ARG_EXPORT_COMPILE_COMMANDS}" PARENT_SCOPE)
    endif ()

    message(STATUS "Bootstrapping EzCMK into ${_ezcmk_proj}")
endfunction()
