# Functions used to create and configure executable targets.

#[[
  Returns the standard EzCMK alias target name ("EzCMK_${NAME}_Executable") in OUT_VAR.
]]
function(EzCMK_GetExecutableTargetName NAME OUT_VAR)
    set(${OUT_VAR} "EzCMK_${NAME}_Executable" PARENT_SCOPE)
endfunction()

#[[
  Creates and configures an executable target with aliases and full customization support.
  Supports boolean switches: WIN32, MACOSX_BUNDLE, EXCLUDE_FROM_ALL.
  Supports all visibility-scoped options, PROFILES, warnings, sanitizers, IPO, PCH, and properties.
]]
function(EzCMK_AddExecutable)
    set(options WIN32 MACOSX_BUNDLE EXCLUDE_FROM_ALL)
    set(oneValueArgs
            NAME
            FORCE_CREATION
            NAMESPACE
            ALIAS
            OUTPUT_NAME
            PRECOMPILED_HEADER
            PCH_VISIBILITY
            REUSE_PCH_FROM
            CXX_STANDARD
            CXX_EXTENSIONS
            PIC
            WARNING_LEVEL
            WARNINGS_AS_ERRORS
            ENABLE_IPO
            FOLDER
            RUNTIME_OUTPUT_DIR
    )
    set(multiValueArgs
            FILE_LIST
            PROFILES
            LINKED_LIBRARIES
            PUBLIC_LINKED_LIBRARIES
            PRIVATE_LINKED_LIBRARIES
            INTERFACE_LINKED_LIBRARIES
            INCLUDED_DIRS
            PUBLIC_INCLUDED_DIRS
            PRIVATE_INCLUDED_DIRS
            INTERFACE_INCLUDED_DIRS
            SYSTEM_INCLUDED_DIRS
            DEFINITIONS
            PUBLIC_DEFINITIONS
            PRIVATE_DEFINITIONS
            INTERFACE_DEFINITIONS
            COMPILE_OPTIONS
            PUBLIC_COMPILE_OPTIONS
            PRIVATE_COMPILE_OPTIONS
            INTERFACE_COMPILE_OPTIONS
            LINK_OPTIONS
            PUBLIC_LINK_OPTIONS
            PRIVATE_LINK_OPTIONS
            INTERFACE_LINK_OPTIONS
            COMPILE_FEATURES
            PUBLIC_COMPILE_FEATURES
            PRIVATE_COMPILE_FEATURES
            INTERFACE_COMPILE_FEATURES
            SANITIZERS
            PROPERTIES
    )
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_NAME OR ARG_NAME STREQUAL "")
        message(FATAL_ERROR "EzCMK_AddExecutable: NAME is required")
    endif ()

    if (DEFINED ARG_FORCE_CREATION AND ARG_FORCE_CREATION)
        EzCMK_CreateTarget(
                NAME "${ARG_NAME}"
                TARGET_DIR_PATH "${CMAKE_CURRENT_SOURCE_DIR}"
        )
    endif ()

    EzCMK_GetExecutableTargetName("${ARG_NAME}" TARGET_NAME)
    message(STATUS "Configuring executable ${ARG_NAME} (target: ${TARGET_NAME})")

    set(_exe_flags "")
    if (ARG_WIN32)
        list(APPEND _exe_flags WIN32)
    endif ()
    if (ARG_MACOSX_BUNDLE)
        list(APPEND _exe_flags MACOSX_BUNDLE)
    endif ()
    if (ARG_EXCLUDE_FROM_ALL)
        list(APPEND _exe_flags EXCLUDE_FROM_ALL)
    endif ()

    add_executable("${ARG_NAME}" ${_exe_flags} ${ARG_FILE_LIST})

    if (NOT TARGET "${TARGET_NAME}")
        add_executable("${TARGET_NAME}" ALIAS "${ARG_NAME}")
    endif ()

    # Namespace alias (<Namespace>::<Name>).
    set(_ns "")
    if (DEFINED ARG_NAMESPACE AND NOT ARG_NAMESPACE STREQUAL "")
        set(_ns "${ARG_NAMESPACE}")
    else ()
        EzCMK_GetNamespace(OUT_VAR _ns)
    endif ()
    if (_ns AND NOT TARGET "${_ns}::${ARG_NAME}")
        add_executable("${_ns}::${ARG_NAME}" ALIAS "${ARG_NAME}")
    endif ()

    if (DEFINED ARG_ALIAS AND NOT ARG_ALIAS STREQUAL "" AND NOT TARGET "${ARG_ALIAS}")
        add_executable("${ARG_ALIAS}" ALIAS "${ARG_NAME}")
    endif ()

    set(_out_name "${ARG_NAME}")
    if (DEFINED ARG_OUTPUT_NAME AND NOT ARG_OUTPUT_NAME STREQUAL "")
        set(_out_name "${ARG_OUTPUT_NAME}")
    endif ()

    set(_cfg_args TARGET "${ARG_NAME}" IS_INTERFACE OFF OUTPUT_NAME "${_out_name}")

    foreach (_opt IN ITEMS
            PRECOMPILED_HEADER PCH_VISIBILITY REUSE_PCH_FROM CXX_STANDARD CXX_EXTENSIONS
            PIC WARNING_LEVEL WARNINGS_AS_ERRORS ENABLE_IPO FOLDER RUNTIME_OUTPUT_DIR)
        if (DEFINED "ARG_${_opt}")
            list(APPEND _cfg_args "${_opt}" "${ARG_${_opt}}")
        endif ()
    endforeach ()

    foreach (_list_opt IN ITEMS
            PROFILES
            LINKED_LIBRARIES PUBLIC_LINKED_LIBRARIES PRIVATE_LINKED_LIBRARIES INTERFACE_LINKED_LIBRARIES
            INCLUDED_DIRS PUBLIC_INCLUDED_DIRS PRIVATE_INCLUDED_DIRS INTERFACE_INCLUDED_DIRS SYSTEM_INCLUDED_DIRS
            DEFINITIONS PUBLIC_DEFINITIONS PRIVATE_DEFINITIONS INTERFACE_DEFINITIONS
            COMPILE_OPTIONS PUBLIC_COMPILE_OPTIONS PRIVATE_COMPILE_OPTIONS INTERFACE_COMPILE_OPTIONS
            LINK_OPTIONS PUBLIC_LINK_OPTIONS PRIVATE_LINK_OPTIONS INTERFACE_LINK_OPTIONS
            COMPILE_FEATURES PUBLIC_COMPILE_FEATURES PRIVATE_COMPILE_FEATURES INTERFACE_COMPILE_FEATURES
            SANITIZERS PROPERTIES)
        if (DEFINED "ARG_${_list_opt}")
            list(APPEND _cfg_args "${_list_opt}" ${ARG_${_list_opt}})
        endif ()
    endforeach ()

    EzCMK_ConfigureTarget(${_cfg_args})
endfunction()

#[[
  Adds a compile option to an executable target.
  OPTION_NAME may be a build config (e.g. Debug, Release) or "ALL" to apply unconditionally.
  Optional 4th argument VISIBILITY defaults to PRIVATE.
]]
function(EzCMK_ExecutableCompileOption NAME OPTION_NAME CONTENT)
    set(_vis "PRIVATE")
    if (${ARGC} GREATER 3)
        set(_vis "${ARGV3}")
    endif ()

    if (OPTION_NAME STREQUAL "ALL")
        message(STATUS "Defined compile option for ${NAME} (${_vis}): ${CONTENT}")
        target_compile_options("${NAME}" "${_vis}" "${CONTENT}")
    else ()
        message(STATUS "Defined compile option for ${NAME} (${_vis}) config ${OPTION_NAME}: ${CONTENT}")
        target_compile_options("${NAME}" "${_vis}" "$<$<CONFIG:${OPTION_NAME}>:${CONTENT}>")
    endif ()
endfunction()
