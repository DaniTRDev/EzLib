# Installation and CMake package export helpers.

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

#[[
  Configures install rules and generates <Project>Config.cmake / <Project>ConfigVersion.cmake.
  Arguments:
    TARGETS           (required) Targets to install and export.
    PROJECT           (optional) Project name for config files; defaults to current bootstrapped project.
    NAMESPACE         (optional) Export namespace (e.g. "EzLib::").
    VERSION           (optional) Package version (default: 0.1.0).
    COMPATIBILITY     (optional) Version compatibility (default: SameMajorVersion).
    INCLUDE_DIR       (optional) Directory of public headers to install.
    EXPORT_NAME       (optional) Export target set name (default: <PROJECT>Targets).
    DESTINATION_CMAKE (optional) CMake package dir (default: ${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT}).
]]
function(EzCMK_ConfigureInstall)
    set(options)
    set(oneValueArgs
            PROJECT
            NAMESPACE
            VERSION
            COMPATIBILITY
            INCLUDE_DIR
            EXPORT_NAME
            DESTINATION_CMAKE
    )
    set(multiValueArgs TARGETS)
    cmake_parse_arguments("ARG" "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    if (NOT DEFINED ARG_TARGETS)
        message(FATAL_ERROR "EzCMK_ConfigureInstall: TARGETS is required")
    endif ()

    if (DEFINED ARG_PROJECT AND NOT ARG_PROJECT STREQUAL "")
        set(_proj "${ARG_PROJECT}")
    else ()
        get_property(_proj GLOBAL PROPERTY EZCMK_CURRENT_PROJECT)
        if (NOT _proj)
            set(_proj "${PROJECT_NAME}")
        endif ()
    endif ()

    set(_version "0.1.0")
    if (DEFINED ARG_VERSION AND NOT ARG_VERSION STREQUAL "")
        set(_version "${ARG_VERSION}")
    endif ()

    set(_compat "SameMajorVersion")
    if (DEFINED ARG_COMPATIBILITY AND NOT ARG_COMPATIBILITY STREQUAL "")
        set(_compat "${ARG_COMPATIBILITY}")
    endif ()

    set(_export_name "${_proj}Targets")
    if (DEFINED ARG_EXPORT_NAME AND NOT ARG_EXPORT_NAME STREQUAL "")
        set(_export_name "${ARG_EXPORT_NAME}")
    endif ()

    set(_cmake_dest "${CMAKE_INSTALL_LIBDIR}/cmake/${_proj}")
    if (DEFINED ARG_DESTINATION_CMAKE AND NOT ARG_DESTINATION_CMAKE STREQUAL "")
        set(_cmake_dest "${ARG_DESTINATION_CMAKE}")
    endif ()

    set(_ns "")
    if (DEFINED ARG_NAMESPACE AND NOT ARG_NAMESPACE STREQUAL "")
        set(_ns "${ARG_NAMESPACE}")
    else ()
        EzCMK_GetNamespace(OUT_VAR _raw_ns PROJECT "${_proj}")
        if (_raw_ns)
            set(_ns "${_raw_ns}::")
        endif ()
    endif ()

    install(TARGETS ${ARG_TARGETS}
            EXPORT "${_export_name}"
            RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
            LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
            ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
            INCLUDES DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
    )

    if (DEFINED ARG_INCLUDE_DIR AND NOT ARG_INCLUDE_DIR STREQUAL "")
        install(DIRECTORY "${ARG_INCLUDE_DIR}/"
                DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}"
        )
    endif ()

    set(_install_export_args
            EXPORT "${_export_name}"
            FILE "${_export_name}.cmake"
            DESTINATION "${_cmake_dest}"
    )
    if (_ns)
        list(APPEND _install_export_args NAMESPACE "${_ns}")
    endif ()
    install(${_install_export_args})

    set(_config_in "${CMAKE_CURRENT_BINARY_DIR}/${_proj}Config.cmake.in")
    set(_config_out "${CMAKE_CURRENT_BINARY_DIR}/${_proj}Config.cmake")
    set(_version_out "${CMAKE_CURRENT_BINARY_DIR}/${_proj}ConfigVersion.cmake")

    file(WRITE "${_config_in}"
            "@PACKAGE_INIT@\ninclude(\"\${CMAKE_CURRENT_LIST_DIR}/${_export_name}.cmake\")\ncheck_required_components(${_proj})\n")

    configure_package_config_file(
            "${_config_in}"
            "${_config_out}"
            INSTALL_DESTINATION "${_cmake_dest}"
    )
    write_basic_package_version_file(
            "${_version_out}"
            VERSION "${_version}"
            COMPATIBILITY "${_compat}"
    )

    install(FILES "${_config_out}" "${_version_out}"
            DESTINATION "${_cmake_dest}"
    )
endfunction()
