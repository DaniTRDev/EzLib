# Module/dependency importation wrapper using FetchContent and optional find_package.

include(FetchContent)

#[[
  Imports an external dependency.

  Legacy positional form (backwards compatible):
    EzCMK_AddVendor(<GIT_REPO> <GIT_TAG> <TARGET_NAME>)

  Keyword form:
    EzCMK_AddVendor(
        NAME <name>
        [GIT_REPOSITORY <url>] [GIT_TAG <tag>] [GIT_SHALLOW <ON|OFF>] [GIT_SUBMODULES <list>]
        [URL <url>] [URL_HASH <hash>]
        [SOURCE_DIR <local_path>]
        [FIND_PACKAGE <pkg>] [FIND_PACKAGE_VERSION <ver>]
        [CACHE_VARS <KEY=VALUE ...>]
        [SYSTEM]
        [EXCLUDE_FROM_ALL]
    )
]]
function(EzCMK_AddVendor)
    if (ARGC EQUAL 3 AND NOT "${ARGV0}" STREQUAL "NAME")
        set(_v_repo "${ARGV0}")
        set(_v_tag "${ARGV1}")
        set(_v_name "${ARGV2}")
        message(STATUS "Importing ${_v_repo}:${_v_tag} with name ${_v_name}")
        FetchContent_Declare(
                "${_v_name}"
                GIT_REPOSITORY "${_v_repo}"
                GIT_TAG "${_v_tag}"
        )
        FetchContent_MakeAvailable("${_v_name}")
        set("${_v_name}_SOURCE_DIR" "${${_v_name}_SOURCE_DIR}" PARENT_SCOPE)
        set("${_v_name}_BINARY_DIR" "${${_v_name}_BINARY_DIR}" PARENT_SCOPE)
        return()
    endif ()

    set(options SYSTEM EXCLUDE_FROM_ALL)
    set(oneValueArgs
            NAME
            GIT_REPOSITORY
            GIT_TAG
            GIT_SHALLOW
            URL
            URL_HASH
            SOURCE_DIR
            FIND_PACKAGE
            FIND_PACKAGE_VERSION
    )
    set(multiValueArgs GIT_SUBMODULES CACHE_VARS)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_NAME OR ARG_NAME STREQUAL "")
        message(FATAL_ERROR "EzCMK_AddVendor: NAME is required in keyword form")
    endif ()

    # Prefer system package if FIND_PACKAGE is requested.
    if (DEFINED ARG_FIND_PACKAGE AND NOT ARG_FIND_PACKAGE STREQUAL "")
        if (DEFINED ARG_FIND_PACKAGE_VERSION AND NOT ARG_FIND_PACKAGE_VERSION STREQUAL "")
            find_package("${ARG_FIND_PACKAGE}" "${ARG_FIND_PACKAGE_VERSION}" QUIET)
        else ()
            find_package("${ARG_FIND_PACKAGE}" QUIET)
        endif ()
        if ("${ARG_FIND_PACKAGE}_FOUND")
            message(STATUS "EzCMK_AddVendor: Using system package ${ARG_FIND_PACKAGE} for ${ARG_NAME}")
            set("${ARG_NAME}_FOUND_SYSTEM" ON PARENT_SCOPE)
            return()
        endif ()
    endif ()

    # Apply requested cache variables before configuring the fetched dependency.
    if (DEFINED ARG_CACHE_VARS)
        foreach (_kv IN LISTS ARG_CACHE_VARS)
            string(FIND "${_kv}" "=" _eq_pos)
            if (_eq_pos GREATER 0)
                string(SUBSTRING "${_kv}" 0 "${_eq_pos}" _k)
                math(EXPR _val_start "${_eq_pos} + 1")
                string(SUBSTRING "${_kv}" "${_val_start}" -1 _v)
                set("${_k}" "${_v}" CACHE INTERNAL "Set by EzCMK_AddVendor for ${ARG_NAME}" FORCE)
            endif ()
        endforeach ()
    endif ()

    set(_fc_args)
    if (DEFINED ARG_SOURCE_DIR AND NOT ARG_SOURCE_DIR STREQUAL "")
        list(APPEND _fc_args SOURCE_DIR "${ARG_SOURCE_DIR}")
    elseif (DEFINED ARG_URL AND NOT ARG_URL STREQUAL "")
        list(APPEND _fc_args URL "${ARG_URL}")
        if (DEFINED ARG_URL_HASH AND NOT ARG_URL_HASH STREQUAL "")
            list(APPEND _fc_args URL_HASH "${ARG_URL_HASH}")
        endif ()
    elseif (DEFINED ARG_GIT_REPOSITORY AND NOT ARG_GIT_REPOSITORY STREQUAL "")
        list(APPEND _fc_args GIT_REPOSITORY "${ARG_GIT_REPOSITORY}")
        if (DEFINED ARG_GIT_TAG AND NOT ARG_GIT_TAG STREQUAL "")
            list(APPEND _fc_args GIT_TAG "${ARG_GIT_TAG}")
        endif ()
        if (DEFINED ARG_GIT_SHALLOW)
            list(APPEND _fc_args GIT_SHALLOW "${ARG_GIT_SHALLOW}")
        endif ()
        if (DEFINED ARG_GIT_SUBMODULES)
            list(APPEND _fc_args GIT_SUBMODULES "${ARG_GIT_SUBMODULES}")
        endif ()
    else ()
        message(FATAL_ERROR "EzCMK_AddVendor(${ARG_NAME}): provide SOURCE_DIR, URL, or GIT_REPOSITORY")
    endif ()

    if (ARG_SYSTEM)
        list(APPEND _fc_args SYSTEM)
    endif ()
    if (ARG_EXCLUDE_FROM_ALL)
        list(APPEND _fc_args EXCLUDE_FROM_ALL)
    endif ()

    message(STATUS "Importing vendor ${ARG_NAME}")
    FetchContent_Declare("${ARG_NAME}" ${_fc_args})
    FetchContent_MakeAvailable("${ARG_NAME}")

    set("${ARG_NAME}_SOURCE_DIR" "${${ARG_NAME}_SOURCE_DIR}" PARENT_SCOPE)
    set("${ARG_NAME}_BINARY_DIR" "${${ARG_NAME}_BINARY_DIR}" PARENT_SCOPE)
    set("${ARG_NAME}_FOUND_SYSTEM" OFF PARENT_SCOPE)
endfunction()
