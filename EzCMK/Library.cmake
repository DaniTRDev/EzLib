# Functions used to create and configure library targets (STATIC, SHARED, OBJECT, INTERFACE).

#[[
  Returns the standard EzCMK alias target name ("EzCMK_${NAME}_Library") in OUT_VAR.
]]
function(EzCMK_GetLibraryTargetName NAME OUT_VAR)
    set(${OUT_VAR} "EzCMK_${NAME}_Library" PARENT_SCOPE)
endfunction()

#[[
  Returns in OUT_VAR the library build type (STATIC, SHARED, OBJECT, or INTERFACE).
  If FORCE_VALUE is set and non-empty, returns FORCE_VALUE.
]]
function(EzCMK_GetLibraryBuildType)
    set(options)
    set(oneValueArgs OUT_VAR FORCE_VALUE PROJECT)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (DEFINED ARG_FORCE_VALUE AND NOT ARG_FORCE_VALUE STREQUAL "")
        set(${ARG_OUT_VAR} "${ARG_FORCE_VALUE}" PARENT_SCOPE)
        return()
    endif ()

    set(_proj_arg "")
    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        set(_proj_arg PROJECT "${ARG_PROJECT}")
    endif ()

    EzCMK_GetProjectOption(KEY "BUILD_TYPE" OUT_VAR _opt_val ${_proj_arg})
    if (NOT _opt_val STREQUAL "")
        set(${ARG_OUT_VAR} "${_opt_val}" PARENT_SCOPE)
        return()
    endif ()

    set(FULL_VAR_NAME "EZCMK_PROJECT_${EZCMK_CALLER_PROJECT_NAME}_BUILD_TYPE")
    if (DEFINED "${FULL_VAR_NAME}" AND NOT "${${FULL_VAR_NAME}}" STREQUAL "")
        set(${ARG_OUT_VAR} "${${FULL_VAR_NAME}}" PARENT_SCOPE)
    else ()
        set(${ARG_OUT_VAR} "STATIC" PARENT_SCOPE)
    endif ()
endfunction()

#[[
  Sets the default library build type for the bootstrapped project (or PROJECT if provided).
]]
function(EzCMK_SetLibraryBuildType VALUE)
    set(options)
    set(oneValueArgs PROJECT)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        set(_proj "${ARG_PROJECT}")
    else ()
        get_property(_proj GLOBAL PROPERTY EZCMK_CURRENT_PROJECT)
        if (NOT _proj)
            set(_proj "${EZCMK_CALLER_PROJECT_NAME}")
        endif ()
    endif ()

    EzCMK_SetProjectOption(KEY "BUILD_TYPE" VALUE "${VALUE}" PROJECT "${_proj}")
    set("EZCMK_PROJECT_${_proj}_BUILD_TYPE" "${VALUE}" PARENT_SCOPE)
    message(STATUS "Setting default lib build type of project ${_proj} to EZCMK_PROJECT_${_proj}_BUILD_TYPE = ${VALUE}")
endfunction()

#[[
  Creates and configures a library target with aliases and full customization support.
  Supports BUILD_TYPE: STATIC | SHARED | OBJECT | INTERFACE.
  Supports all visibility-scoped options, PROFILES, warnings, sanitizers, IPO, PCH, and properties.
]]
function(EzCMK_ConfigureLib)
    set(options)
    set(oneValueArgs
            NAME
            BUILD_TYPE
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
            LIBRARY_OUTPUT_DIR
            ARCHIVE_OUTPUT_DIR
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
        message(FATAL_ERROR "EzCMK_ConfigureLib: NAME is required")
    endif ()

    if (DEFINED ARG_FORCE_CREATION AND ARG_FORCE_CREATION)
        EzCMK_CreateTarget(
                NAME "${ARG_NAME}"
                TARGET_DIR_PATH "${CMAKE_CURRENT_SOURCE_DIR}"
        )
    endif ()

    EzCMK_GetLibraryTargetName("${ARG_NAME}" TARGET_NAME)
    EzCMK_GetLibraryBuildType(OUT_VAR TARGET_BUILD_TYPE FORCE_VALUE "${ARG_BUILD_TYPE}")

    message(STATUS "Configuring LIBRARY ${ARG_NAME} (target: ${TARGET_NAME}) (build type: ${TARGET_BUILD_TYPE})")

    set(_is_iface OFF)
    if (TARGET_BUILD_TYPE STREQUAL "INTERFACE")
        set(_is_iface ON)
        add_library("${ARG_NAME}" INTERFACE)
    else ()
        add_library("${ARG_NAME}" "${TARGET_BUILD_TYPE}" ${ARG_FILE_LIST})
    endif ()

    if (NOT TARGET "${TARGET_NAME}")
        add_library("${TARGET_NAME}" ALIAS "${ARG_NAME}")
    endif ()

    # Namespace alias (<Namespace>::<Name>).
    set(_ns "")
    if (DEFINED ARG_NAMESPACE AND NOT ARG_NAMESPACE STREQUAL "")
        set(_ns "${ARG_NAMESPACE}")
    else ()
        EzCMK_GetNamespace(OUT_VAR _ns)
    endif ()
    if (_ns AND NOT TARGET "${_ns}::${ARG_NAME}")
        add_library("${_ns}::${ARG_NAME}" ALIAS "${ARG_NAME}")
    endif ()

    # Optional explicit extra alias.
    if (DEFINED ARG_ALIAS AND NOT ARG_ALIAS STREQUAL "" AND NOT TARGET "${ARG_ALIAS}")
        add_library("${ARG_ALIAS}" ALIAS "${ARG_NAME}")
    endif ()

    # Automatically export symbols on Windows for SHARED libraries unless overridden.
    if (WIN32 AND TARGET_BUILD_TYPE STREQUAL "SHARED")
        set_target_properties("${ARG_NAME}" PROPERTIES WINDOWS_EXPORT_ALL_SYMBOLS ON)
    endif ()

    # Forward configuration options to EzCMK_ConfigureTarget.
    set(_cfg_args TARGET "${ARG_NAME}" IS_INTERFACE "${_is_iface}")
    if (NOT _is_iface)
        set(_out_name "${ARG_NAME}")
        if (DEFINED ARG_OUTPUT_NAME AND NOT ARG_OUTPUT_NAME STREQUAL "")
            set(_out_name "${ARG_OUTPUT_NAME}")
        endif ()
        list(APPEND _cfg_args OUTPUT_NAME "${_out_name}")
    endif ()

    foreach (_opt IN ITEMS
            PRECOMPILED_HEADER PCH_VISIBILITY REUSE_PCH_FROM CXX_STANDARD CXX_EXTENSIONS
            PIC WARNING_LEVEL WARNINGS_AS_ERRORS ENABLE_IPO FOLDER
            RUNTIME_OUTPUT_DIR LIBRARY_OUTPUT_DIR ARCHIVE_OUTPUT_DIR)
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
  Convenience wrapper for creating a header-only INTERFACE library target.
  Accepts the same options as EzCMK_ConfigureLib with BUILD_TYPE forced to INTERFACE.
]]
function(EzCMK_AddInterfaceLib)
    EzCMK_ConfigureLib(${ARGN} BUILD_TYPE INTERFACE)
endfunction()

#[[
  Adds a compile option to a library target.
  OPTION_NAME may be a build config (e.g. Debug, Release) or "ALL" to apply unconditionally.
  Optional 4th argument VISIBILITY defaults to PRIVATE (or INTERFACE for interface libraries).
]]
function(EzCMK_LibCompileOption NAME OPTION_NAME CONTENT)
    set(_vis "")
    if (${ARGC} GREATER 3)
        set(_vis "${ARGV3}")
    else ()
        get_target_property(_t_type "${NAME}" TYPE)
        if (_t_type STREQUAL "INTERFACE_LIBRARY")
            set(_vis "INTERFACE")
        else ()
            set(_vis "PRIVATE")
        endif ()
    endif ()

    if (OPTION_NAME STREQUAL "ALL")
        message(STATUS "Defining compile option for ${NAME} (${_vis}): ${CONTENT}")
        target_compile_options("${NAME}" "${_vis}" "${CONTENT}")
    else ()
        message(STATUS "Defining compile option for ${NAME} (${_vis}) config ${OPTION_NAME}: ${CONTENT}")
        target_compile_options("${NAME}" "${_vis}" "$<$<CONFIG:${OPTION_NAME}>:${CONTENT}>")
    endif ()
endfunction()
