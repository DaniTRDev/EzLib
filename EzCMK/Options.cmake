# Central customization engine for warnings, sanitizers, IPO, reusable profiles, and target configuration.

include(CheckIPOSupported)

#[[
  Applies portable compiler warning flags to a target.
  Arguments:
    TARGET     (required) Real target name (not an ALIAS).
    LEVEL      (optional) NONE | DEFAULT | STRICT | PEDANTIC (default: DEFAULT).
    AS_ERRORS  (optional) ON/OFF to treat warnings as errors.
    VISIBILITY (optional) PRIVATE | PUBLIC | INTERFACE (default: PRIVATE).
]]
function(EzCMK_ApplyWarnings)
    set(options)
    set(oneValueArgs TARGET LEVEL AS_ERRORS VISIBILITY)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_TARGET)
        message(FATAL_ERROR "EzCMK_ApplyWarnings: TARGET is required")
    endif ()

    set(_level "DEFAULT")
    if (DEFINED ARG_LEVEL AND NOT ARG_LEVEL STREQUAL "")
        string(TOUPPER "${ARG_LEVEL}" _level)
    endif ()

    set(_vis "PRIVATE")
    if (DEFINED ARG_VISIBILITY AND NOT ARG_VISIBILITY STREQUAL "")
        set(_vis "${ARG_VISIBILITY}")
    endif ()

    set(_flags "")
    if (MSVC)
        if (_level STREQUAL "DEFAULT")
            list(APPEND _flags /W3)
        elseif (_level STREQUAL "STRICT")
            list(APPEND _flags /W4 /permissive-)
        elseif (_level STREQUAL "PEDANTIC")
            list(APPEND _flags /W4 /permissive- /w14242 /w14254 /w14263 /w14287)
        endif ()
        if (DEFINED ARG_AS_ERRORS AND ARG_AS_ERRORS)
            list(APPEND _flags /WX)
        endif ()
    else ()
        if (_level STREQUAL "DEFAULT")
            list(APPEND _flags -Wall)
        elseif (_level STREQUAL "STRICT")
            list(APPEND _flags -Wall -Wextra)
        elseif (_level STREQUAL "PEDANTIC")
            list(APPEND _flags -Wall -Wextra -Wpedantic -Wshadow -Wconversion)
        endif ()
        if (DEFINED ARG_AS_ERRORS AND ARG_AS_ERRORS)
            list(APPEND _flags -Werror)
        endif ()
    endif ()

    if (_flags)
        target_compile_options("${ARG_TARGET}" "${_vis}" ${_flags})
    endif ()
endfunction()

#[[
  Applies portable sanitizer compile and link flags to a target.
  Arguments:
    TARGET     (required) Real target name.
    ADDRESS    (switch)   Enable AddressSanitizer.
    UNDEFINED  (switch)   Enable UndefinedBehaviorSanitizer.
    THREAD     (switch)   Enable ThreadSanitizer.
    LEAK       (switch)   Enable LeakSanitizer.
    LIST       (optional) List of sanitizer names (address, undefined, thread, leak).
    VISIBILITY (optional) PRIVATE | PUBLIC | INTERFACE (default: PRIVATE).
]]
function(EzCMK_ApplySanitizers)
    set(options ADDRESS UNDEFINED THREAD LEAK)
    set(oneValueArgs TARGET VISIBILITY)
    set(multiValueArgs LIST)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_TARGET)
        message(FATAL_ERROR "EzCMK_ApplySanitizers: TARGET is required")
    endif ()

    set(_vis "PRIVATE")
    if (DEFINED ARG_VISIBILITY AND NOT ARG_VISIBILITY STREQUAL "")
        set(_vis "${ARG_VISIBILITY}")
    endif ()

    set(_sanitizers "")
    if (ARG_ADDRESS)
        list(APPEND _sanitizers "address")
    endif ()
    if (ARG_UNDEFINED)
        list(APPEND _sanitizers "undefined")
    endif ()
    if (ARG_THREAD)
        list(APPEND _sanitizers "thread")
    endif ()
    if (ARG_LEAK)
        list(APPEND _sanitizers "leak")
    endif ()
    if (DEFINED ARG_LIST)
        foreach (_s IN LISTS ARG_LIST)
            string(TOLOWER "${_s}" _s_lower)
            list(APPEND _sanitizers "${_s_lower}")
        endforeach ()
    endif ()

    list(REMOVE_DUPLICATES _sanitizers)
    if (NOT _sanitizers)
        return()
    endif ()

    if (MSVC)
        if ("address" IN_LIST _sanitizers)
            target_compile_options("${ARG_TARGET}" "${_vis}" /fsanitize=address)
        else ()
            message(WARNING "EzCMK_ApplySanitizers: MSVC only supports ADDRESS sanitizer (requested: ${_sanitizers})")
        endif ()
    else ()
        string(JOIN "," _san_csv ${_sanitizers})
        target_compile_options("${ARG_TARGET}" "${_vis}" "-fsanitize=${_san_csv}" -fno-omit-frame-pointer)
        target_link_options("${ARG_TARGET}" "${_vis}" "-fsanitize=${_san_csv}")
    endif ()
endfunction()

#[[
  Safely enables or disables interprocedural optimization (LTO) on a target if supported.
  Arguments:
    TARGET (required) Real target name.
    ENABLE (optional) ON/OFF (default: ON).
]]
function(EzCMK_ApplyIPO)
    set(options)
    set(oneValueArgs TARGET ENABLE)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_TARGET)
        message(FATAL_ERROR "EzCMK_ApplyIPO: TARGET is required")
    endif ()

    set(_enable ON)
    if (DEFINED ARG_ENABLE)
        set(_enable "${ARG_ENABLE}")
    endif ()

    if (NOT _enable)
        set_target_properties("${ARG_TARGET}" PROPERTIES INTERPROCEDURAL_OPTIMIZATION OFF)
        return()
    endif ()

    get_property(_checked GLOBAL PROPERTY EZCMK_IPO_CHECKED SET)
    if (NOT _checked)
        check_ipo_supported(RESULT _supported OUTPUT _err)
        set_property(GLOBAL PROPERTY EZCMK_IPO_CHECKED ON)
        set_property(GLOBAL PROPERTY EZCMK_IPO_SUPPORTED "${_supported}")
        if (NOT _supported)
            message(STATUS "EzCMK: IPO/LTO not supported by current toolchain (${_err})")
        endif ()
    endif ()

    get_property(_is_supported GLOBAL PROPERTY EZCMK_IPO_SUPPORTED)
    if (_is_supported)
        set_target_properties("${ARG_TARGET}" PROPERTIES INTERPROCEDURAL_OPTIMIZATION ON)
    endif ()
endfunction()

#[[
  Defines a reusable named build profile that can be applied to any library, executable, or test.
  Arguments:
    NAME               (required) Profile name.
    CXX_STANDARD       (optional) C++ standard.
    CXX_EXTENSIONS     (optional) ON/OFF.
    WARNING_LEVEL      (optional) NONE | DEFAULT | STRICT | PEDANTIC.
    WARNINGS_AS_ERRORS (optional) ON/OFF.
    PIC                (optional) ON/OFF.
    ENABLE_IPO         (optional) ON/OFF.
    SANITIZERS         (optional) List of sanitizer names.
    COMPILE_OPTIONS    (optional) List of compile options.
    LINK_OPTIONS       (optional) List of link options.
    DEFINITIONS        (optional) List of compile definitions.
    INCLUDED_DIRS      (optional) List of include directories.
    LINKED_LIBRARIES   (optional) List of linked libraries.
    COMPILE_FEATURES   (optional) List of compile features.
    PROPERTIES         (optional) Target property key-value pairs.
]]
function(EzCMK_DefineProfile)
    set(options)
    set(oneValueArgs
            NAME
            CXX_STANDARD
            CXX_EXTENSIONS
            WARNING_LEVEL
            WARNINGS_AS_ERRORS
            PIC
            ENABLE_IPO
    )
    set(multiValueArgs
            SANITIZERS
            COMPILE_OPTIONS
            LINK_OPTIONS
            DEFINITIONS
            INCLUDED_DIRS
            LINKED_LIBRARIES
            COMPILE_FEATURES
            PROPERTIES
    )
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_NAME OR ARG_NAME STREQUAL "")
        message(FATAL_ERROR "EzCMK_DefineProfile: NAME is required")
    endif ()

    set(_p "EZCMK_PROFILE_${ARG_NAME}")
    set_property(GLOBAL PROPERTY "${_p}_DEFINED" ON)

    foreach (_key IN ITEMS
            CXX_STANDARD CXX_EXTENSIONS WARNING_LEVEL WARNINGS_AS_ERRORS PIC ENABLE_IPO
            SANITIZERS COMPILE_OPTIONS LINK_OPTIONS DEFINITIONS INCLUDED_DIRS LINKED_LIBRARIES
            COMPILE_FEATURES PROPERTIES)
        if (DEFINED "ARG_${_key}")
            set_property(GLOBAL PROPERTY "${_p}_${_key}" "${ARG_${_key}}")
        endif ()
    endforeach ()
endfunction()

#[[
  Applies a previously defined profile to a target.
  Arguments:
    TARGET     (required) Real target name.
    PROFILE    (required) Profile name.
    VISIBILITY (optional) PRIVATE | PUBLIC | INTERFACE (default: PRIVATE for non-interface targets).
]]
function(EzCMK_ApplyProfile)
    set(options)
    set(oneValueArgs TARGET PROFILE VISIBILITY)
    set(multiValueArgs)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_TARGET OR NOT DEFINED ARG_PROFILE)
        message(FATAL_ERROR "EzCMK_ApplyProfile: TARGET and PROFILE are required")
    endif ()

    set(_p "EZCMK_PROFILE_${ARG_PROFILE}")
    get_property(_defined GLOBAL PROPERTY "${_p}_DEFINED")
    if (NOT _defined)
        message(FATAL_ERROR "EzCMK_ApplyProfile: Profile '${ARG_PROFILE}' is not defined")
    endif ()

    get_target_property(_target_type "${ARG_TARGET}" TYPE)
    set(_is_iface OFF)
    if (_target_type STREQUAL "INTERFACE_LIBRARY")
        set(_is_iface ON)
    endif ()

    if (DEFINED ARG_VISIBILITY AND NOT ARG_VISIBILITY STREQUAL "")
        set(_vis "${ARG_VISIBILITY}")
    elseif (_is_iface)
        set(_vis "INTERFACE")
    else ()
        set(_vis "PRIVATE")
    endif ()

    if (NOT _is_iface)
        get_property(_std GLOBAL PROPERTY "${_p}_CXX_STANDARD")
        if (_std)
            set_target_properties("${ARG_TARGET}" PROPERTIES CXX_STANDARD "${_std}" CXX_STANDARD_REQUIRED ON)
        endif ()

        get_property(_ext GLOBAL PROPERTY "${_p}_CXX_EXTENSIONS" SET)
        if (_ext)
            get_property(_ext_val GLOBAL PROPERTY "${_p}_CXX_EXTENSIONS")
            set_target_properties("${ARG_TARGET}" PROPERTIES CXX_EXTENSIONS "${_ext_val}")
        endif ()

        get_property(_pic GLOBAL PROPERTY "${_p}_PIC" SET)
        if (_pic)
            get_property(_pic_val GLOBAL PROPERTY "${_p}_PIC")
            set_target_properties("${ARG_TARGET}" PROPERTIES POSITION_INDEPENDENT_CODE "${_pic_val}")
        endif ()

        get_property(_ipo GLOBAL PROPERTY "${_p}_ENABLE_IPO" SET)
        if (_ipo)
            get_property(_ipo_val GLOBAL PROPERTY "${_p}_ENABLE_IPO")
            EzCMK_ApplyIPO(TARGET "${ARG_TARGET}" ENABLE "${_ipo_val}")
        endif ()
    endif ()

    get_property(_warn GLOBAL PROPERTY "${_p}_WARNING_LEVEL")
    get_property(_werr GLOBAL PROPERTY "${_p}_WARNINGS_AS_ERRORS")
    if (_warn OR _werr)
        EzCMK_ApplyWarnings(TARGET "${ARG_TARGET}" LEVEL "${_warn}" AS_ERRORS "${_werr}" VISIBILITY "${_vis}")
    endif ()

    get_property(_sans GLOBAL PROPERTY "${_p}_SANITIZERS")
    if (_sans)
        EzCMK_ApplySanitizers(TARGET "${ARG_TARGET}" LIST ${_sans} VISIBILITY "${_vis}")
    endif ()

    get_property(_opts GLOBAL PROPERTY "${_p}_COMPILE_OPTIONS")
    if (_opts)
        target_compile_options("${ARG_TARGET}" "${_vis}" ${_opts})
    endif ()

    get_property(_lopts GLOBAL PROPERTY "${_p}_LINK_OPTIONS")
    if (_lopts)
        target_link_options("${ARG_TARGET}" "${_vis}" ${_lopts})
    endif ()

    get_property(_defs GLOBAL PROPERTY "${_p}_DEFINITIONS")
    if (_defs)
        target_compile_definitions("${ARG_TARGET}" "${_vis}" ${_defs})
    endif ()

    get_property(_incs GLOBAL PROPERTY "${_p}_INCLUDED_DIRS")
    if (_incs)
        target_include_directories("${ARG_TARGET}" "${_vis}" ${_incs})
    endif ()

    get_property(_libs GLOBAL PROPERTY "${_p}_LINKED_LIBRARIES")
    if (_libs)
        target_link_libraries("${ARG_TARGET}" "${_vis}" ${_libs})
    endif ()

    get_property(_feats GLOBAL PROPERTY "${_p}_COMPILE_FEATURES")
    if (_feats)
        target_compile_features("${ARG_TARGET}" "${_vis}" ${_feats})
    endif ()

    get_property(_props GLOBAL PROPERTY "${_p}_PROPERTIES")
    if (_props)
        set_target_properties("${ARG_TARGET}" PROPERTIES ${_props})
    endif ()
endfunction()

#[[
  Shared target configuration helper invoked by EzCMK_ConfigureLib and EzCMK_AddExecutable.
  Applies project defaults first, then named PROFILES, then explicit per-target arguments.
]]
function(EzCMK_ConfigureTarget)
    set(options)
    set(oneValueArgs
            TARGET
            IS_INTERFACE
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

    set(_is_iface OFF)
    if (DEFINED ARG_IS_INTERFACE AND ARG_IS_INTERFACE)
        set(_is_iface ON)
    endif ()

    # 1. Apply project defaults from EzCMK_Bootstrap.
    if (NOT _is_iface)
        EzCMK_GetProjectOption(KEY "CXX_STANDARD" OUT_VAR _def_std)
        if (_def_std)
            set_target_properties("${ARG_TARGET}" PROPERTIES CXX_STANDARD "${_def_std}" CXX_STANDARD_REQUIRED ON)
        endif ()

        EzCMK_GetProjectOption(KEY "CXX_EXTENSIONS" OUT_VAR _def_ext)
        if (NOT _def_ext STREQUAL "")
            set_target_properties("${ARG_TARGET}" PROPERTIES CXX_EXTENSIONS "${_def_ext}")
        endif ()

        EzCMK_GetProjectOption(KEY "PIC" OUT_VAR _def_pic)
        if (NOT _def_pic STREQUAL "")
            set_target_properties("${ARG_TARGET}" PROPERTIES POSITION_INDEPENDENT_CODE "${_def_pic}")
        endif ()

        EzCMK_GetProjectOption(KEY "ENABLE_IPO" OUT_VAR _def_ipo)
        if (NOT _def_ipo STREQUAL "")
            EzCMK_ApplyIPO(TARGET "${ARG_TARGET}" ENABLE "${_def_ipo}")
        endif ()

        EzCMK_GetProjectOption(KEY "RUNTIME_OUTPUT_DIR" OUT_VAR _def_bin)
        if (_def_bin)
            set_target_properties("${ARG_TARGET}" PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${_def_bin}")
        endif ()
        EzCMK_GetProjectOption(KEY "LIBRARY_OUTPUT_DIR" OUT_VAR _def_lib)
        if (_def_lib)
            set_target_properties("${ARG_TARGET}" PROPERTIES LIBRARY_OUTPUT_DIRECTORY "${_def_lib}")
        endif ()
        EzCMK_GetProjectOption(KEY "ARCHIVE_OUTPUT_DIR" OUT_VAR _def_arc)
        if (_def_arc)
            set_target_properties("${ARG_TARGET}" PROPERTIES ARCHIVE_OUTPUT_DIRECTORY "${_def_arc}")
        endif ()
    endif ()

    EzCMK_GetProjectOption(KEY "WARNING_LEVEL" OUT_VAR _def_warn)
    EzCMK_GetProjectOption(KEY "WARNINGS_AS_ERRORS" OUT_VAR _def_werr)
    if ((_def_warn OR _def_werr) AND NOT DEFINED ARG_WARNING_LEVEL AND NOT DEFINED ARG_WARNINGS_AS_ERRORS)
        set(_w_vis "PRIVATE")
        if (_is_iface)
            set(_w_vis "INTERFACE")
        endif ()
        EzCMK_ApplyWarnings(TARGET "${ARG_TARGET}" LEVEL "${_def_warn}" AS_ERRORS "${_def_werr}" VISIBILITY "${_w_vis}")
    endif ()

    # 2. Apply named profiles (in order).
    if (DEFINED ARG_PROFILES)
        foreach (_prof IN LISTS ARG_PROFILES)
            EzCMK_ApplyProfile(TARGET "${ARG_TARGET}" PROFILE "${_prof}")
        endforeach ()
    endif ()

    # 3. Apply explicit per-target overrides.
    if (NOT _is_iface)
        if (DEFINED ARG_OUTPUT_NAME AND NOT ARG_OUTPUT_NAME STREQUAL "")
            set_target_properties("${ARG_TARGET}" PROPERTIES OUTPUT_NAME "${ARG_OUTPUT_NAME}")
        endif ()
        if (DEFINED ARG_CXX_STANDARD AND NOT ARG_CXX_STANDARD STREQUAL "")
            set_target_properties("${ARG_TARGET}" PROPERTIES CXX_STANDARD "${ARG_CXX_STANDARD}" CXX_STANDARD_REQUIRED ON)
        endif ()
        if (DEFINED ARG_CXX_EXTENSIONS)
            set_target_properties("${ARG_TARGET}" PROPERTIES CXX_EXTENSIONS "${ARG_CXX_EXTENSIONS}")
        endif ()
        if (DEFINED ARG_PIC)
            set_target_properties("${ARG_TARGET}" PROPERTIES POSITION_INDEPENDENT_CODE "${ARG_PIC}")
        endif ()
        if (DEFINED ARG_ENABLE_IPO)
            EzCMK_ApplyIPO(TARGET "${ARG_TARGET}" ENABLE "${ARG_ENABLE_IPO}")
        endif ()
        if (DEFINED ARG_RUNTIME_OUTPUT_DIR)
            set_target_properties("${ARG_TARGET}" PROPERTIES RUNTIME_OUTPUT_DIRECTORY "${ARG_RUNTIME_OUTPUT_DIR}")
        endif ()
        if (DEFINED ARG_LIBRARY_OUTPUT_DIR)
            set_target_properties("${ARG_TARGET}" PROPERTIES LIBRARY_OUTPUT_DIRECTORY "${ARG_LIBRARY_OUTPUT_DIR}")
        endif ()
        if (DEFINED ARG_ARCHIVE_OUTPUT_DIR)
            set_target_properties("${ARG_TARGET}" PROPERTIES ARCHIVE_OUTPUT_DIRECTORY "${ARG_ARCHIVE_OUTPUT_DIR}")
        endif ()
    endif ()

    if (DEFINED ARG_WARNING_LEVEL OR DEFINED ARG_WARNINGS_AS_ERRORS)
        set(_w_vis "PRIVATE")
        if (_is_iface)
            set(_w_vis "INTERFACE")
        endif ()
        EzCMK_ApplyWarnings(
                TARGET "${ARG_TARGET}"
                LEVEL "${ARG_WARNING_LEVEL}"
                AS_ERRORS "${ARG_WARNINGS_AS_ERRORS}"
                VISIBILITY "${_w_vis}"
        )
    endif ()

    if (DEFINED ARG_SANITIZERS)
        set(_s_vis "PRIVATE")
        if (_is_iface)
            set(_s_vis "INTERFACE")
        endif ()
        EzCMK_ApplySanitizers(TARGET "${ARG_TARGET}" LIST ${ARG_SANITIZERS} VISIBILITY "${_s_vis}")
    endif ()

    # Default visibility for legacy non-scoped arguments.
    if (_is_iface)
        set(_pub_vis "INTERFACE")
        set(_priv_vis "INTERFACE")
    else ()
        set(_pub_vis "PUBLIC")
        set(_priv_vis "PRIVATE")
    endif ()

    # Linked libraries.
    if (DEFINED ARG_LINKED_LIBRARIES)
        target_link_libraries("${ARG_TARGET}" "${_pub_vis}" ${ARG_LINKED_LIBRARIES})
    endif ()
    if (DEFINED ARG_PUBLIC_LINKED_LIBRARIES)
        target_link_libraries("${ARG_TARGET}" "${_pub_vis}" ${ARG_PUBLIC_LINKED_LIBRARIES})
    endif ()
    if (DEFINED ARG_PRIVATE_LINKED_LIBRARIES AND NOT _is_iface)
        target_link_libraries("${ARG_TARGET}" PRIVATE ${ARG_PRIVATE_LINKED_LIBRARIES})
    endif ()
    if (DEFINED ARG_INTERFACE_LINKED_LIBRARIES)
        target_link_libraries("${ARG_TARGET}" INTERFACE ${ARG_INTERFACE_LINKED_LIBRARIES})
    endif ()

    # Include directories.
    if (DEFINED ARG_INCLUDED_DIRS)
        target_include_directories("${ARG_TARGET}" "${_pub_vis}" ${ARG_INCLUDED_DIRS})
    endif ()
    if (DEFINED ARG_PUBLIC_INCLUDED_DIRS)
        target_include_directories("${ARG_TARGET}" "${_pub_vis}" ${ARG_PUBLIC_INCLUDED_DIRS})
    endif ()
    if (DEFINED ARG_PRIVATE_INCLUDED_DIRS AND NOT _is_iface)
        target_include_directories("${ARG_TARGET}" PRIVATE ${ARG_PRIVATE_INCLUDED_DIRS})
    endif ()
    if (DEFINED ARG_INTERFACE_INCLUDED_DIRS)
        target_include_directories("${ARG_TARGET}" INTERFACE ${ARG_INTERFACE_INCLUDED_DIRS})
    endif ()
    if (DEFINED ARG_SYSTEM_INCLUDED_DIRS)
        target_include_directories("${ARG_TARGET}" SYSTEM "${_pub_vis}" ${ARG_SYSTEM_INCLUDED_DIRS})
    endif ()

    # Compile definitions.
    if (DEFINED ARG_DEFINITIONS)
        target_compile_definitions("${ARG_TARGET}" "${_pub_vis}" ${ARG_DEFINITIONS})
    endif ()
    if (DEFINED ARG_PUBLIC_DEFINITIONS)
        target_compile_definitions("${ARG_TARGET}" "${_pub_vis}" ${ARG_PUBLIC_DEFINITIONS})
    endif ()
    if (DEFINED ARG_PRIVATE_DEFINITIONS AND NOT _is_iface)
        target_compile_definitions("${ARG_TARGET}" PRIVATE ${ARG_PRIVATE_DEFINITIONS})
    endif ()
    if (DEFINED ARG_INTERFACE_DEFINITIONS)
        target_compile_definitions("${ARG_TARGET}" INTERFACE ${ARG_INTERFACE_DEFINITIONS})
    endif ()

    # Compile options.
    if (DEFINED ARG_COMPILE_OPTIONS)
        target_compile_options("${ARG_TARGET}" "${_priv_vis}" ${ARG_COMPILE_OPTIONS})
    endif ()
    if (DEFINED ARG_PUBLIC_COMPILE_OPTIONS)
        target_compile_options("${ARG_TARGET}" "${_pub_vis}" ${ARG_PUBLIC_COMPILE_OPTIONS})
    endif ()
    if (DEFINED ARG_PRIVATE_COMPILE_OPTIONS AND NOT _is_iface)
        target_compile_options("${ARG_TARGET}" PRIVATE ${ARG_PRIVATE_COMPILE_OPTIONS})
    endif ()
    if (DEFINED ARG_INTERFACE_COMPILE_OPTIONS)
        target_compile_options("${ARG_TARGET}" INTERFACE ${ARG_INTERFACE_COMPILE_OPTIONS})
    endif ()

    # Link options.
    if (DEFINED ARG_LINK_OPTIONS)
        target_link_options("${ARG_TARGET}" "${_priv_vis}" ${ARG_LINK_OPTIONS})
    endif ()
    if (DEFINED ARG_PUBLIC_LINK_OPTIONS)
        target_link_options("${ARG_TARGET}" "${_pub_vis}" ${ARG_PUBLIC_LINK_OPTIONS})
    endif ()
    if (DEFINED ARG_PRIVATE_LINK_OPTIONS AND NOT _is_iface)
        target_link_options("${ARG_TARGET}" PRIVATE ${ARG_PRIVATE_LINK_OPTIONS})
    endif ()
    if (DEFINED ARG_INTERFACE_LINK_OPTIONS)
        target_link_options("${ARG_TARGET}" INTERFACE ${ARG_INTERFACE_LINK_OPTIONS})
    endif ()

    # Compile features.
    if (DEFINED ARG_COMPILE_FEATURES)
        target_compile_features("${ARG_TARGET}" "${_pub_vis}" ${ARG_COMPILE_FEATURES})
    endif ()
    if (DEFINED ARG_PUBLIC_COMPILE_FEATURES)
        target_compile_features("${ARG_TARGET}" "${_pub_vis}" ${ARG_PUBLIC_COMPILE_FEATURES})
    endif ()
    if (DEFINED ARG_PRIVATE_COMPILE_FEATURES AND NOT _is_iface)
        target_compile_features("${ARG_TARGET}" PRIVATE ${ARG_PRIVATE_COMPILE_FEATURES})
    endif ()
    if (DEFINED ARG_INTERFACE_COMPILE_FEATURES)
        target_compile_features("${ARG_TARGET}" INTERFACE ${ARG_INTERFACE_COMPILE_FEATURES})
    endif ()

    # Precompiled headers.
    if (NOT _is_iface)
        if (DEFINED ARG_REUSE_PCH_FROM AND NOT ARG_REUSE_PCH_FROM STREQUAL "")
            target_precompile_headers("${ARG_TARGET}" REUSE_FROM "${ARG_REUSE_PCH_FROM}")
        elseif (DEFINED ARG_PRECOMPILED_HEADER AND NOT ARG_PRECOMPILED_HEADER STREQUAL "")
            set(_pch_vis "PUBLIC")
            if (DEFINED ARG_PCH_VISIBILITY AND NOT ARG_PCH_VISIBILITY STREQUAL "")
                set(_pch_vis "${ARG_PCH_VISIBILITY}")
            endif ()
            target_precompile_headers("${ARG_TARGET}" "${_pch_vis}" ${ARG_PRECOMPILED_HEADER})
        endif ()
    endif ()

    # IDE folder and arbitrary properties.
    if (DEFINED ARG_FOLDER AND NOT ARG_FOLDER STREQUAL "")
        set_target_properties("${ARG_TARGET}" PROPERTIES FOLDER "${ARG_FOLDER}")
    endif ()
    if (DEFINED ARG_PROPERTIES)
        set_target_properties("${ARG_TARGET}" PROPERTIES ${ARG_PROPERTIES})
    endif ()
endfunction()
