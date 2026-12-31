cmake_minimum_required(VERSION 3.16)
project(mmix VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

option(MMIX_BUILD_TESTS "Build MMIX regression test suite (3,614 assertions + 256 TAOCP programs)" ON)
option(MMIX_BUILD_DESKTOP "Build native single-file MMIX Studio desktop IDE (Win WebView2 / macOS WKWebView)" OFF)
option(MMIX_BUILD_WASM "Build Emscripten WebAssembly IDE target (web/mmix_wasm.js + .wasm)" OFF)

set(MMIX_CORE_SOURCES
    src/core/MMArith.cpp
    src/core/MMOpcodes.cpp
    src/core/MMMemory.cpp
    src/core/MMMachine.cpp
    src/core/MMAssembler.cpp
    src/core/MMObject.cpp
    src/core/MMStore.cpp
    src/core/MMTaocpPresets.cpp
    src/core/MMTaocpExercises.cpp
    src/core/MMTaocpExercises2.cpp
    src/core/MMTaocpExercises3.cpp
)

add_library(mmix_core STATIC ${MMIX_CORE_SOURCES})
target_include_directories(mmix_core PUBLIC
    ${CMAKE_CURRENT_SOURCE_DIR}/src
    ${CMAKE_CURRENT_SOURCE_DIR}/src/core
)

if(MSVC)
    target_compile_options(mmix_core PRIVATE /W4 /utf-8 /D_CRT_SECURE_NO_WARNINGS /wd4100 /wd4189 /wd4244 /wd4267)
else()
    target_compile_options(mmix_core PRIVATE -Wall -Wextra -Wno-unused-parameter)
endif()

if(MMIX_BUILD_WASM)
    add_executable(mmix_wasm src/wasm/mmix_wasm.cpp)
    target_link_libraries(mmix_wasm PRIVATE mmix_core)
    set_target_properties(mmix_wasm PROPERTIES
        RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/web"
        OUTPUT_NAME "mmix_wasm"
        SUFFIX ".js"
    )
    target_link_options(mmix_wasm PRIVATE
        -sMODULARIZE=1
        -sEXPORT_NAME=createMmixModule
        -sALLOW_MEMORY_GROWTH=1
        -sEXPORTED_RUNTIME_METHODS=ccall,cwrap,UTF8ToString,stringToUTF8
        -sEXPORTED_FUNCTIONS=_mmix_rpc_call,_mmix_export_mmo_b64,_mmix_load_mmo_b64
        -O2
    )
    return()
endif()

# ------------------------------------------------------------------------------
# CLI executable: mmix
# ------------------------------------------------------------------------------
add_executable(mmix src/cli/main.cpp)
target_link_libraries(mmix PRIVATE mmix_core)
if(MSVC)
    target_compile_options(mmix PRIVATE /W4 /utf-8 /D_CRT_SECURE_NO_WARNINGS /wd4100 /wd4244 /wd4267)
else()
    target_compile_options(mmix PRIVATE -Wall -Wextra -Wno-unused-parameter)
endif()

# ------------------------------------------------------------------------------
# Test suite: mmix_test
# ------------------------------------------------------------------------------
if(MMIX_BUILD_TESTS)
    enable_testing()
    add_executable(mmix_test tests/MMCoreTest.cpp)
    target_link_libraries(mmix_test PRIVATE mmix_core)
    if(MSVC)
        target_compile_options(mmix_test PRIVATE /W4 /utf-8 /D_CRT_SECURE_NO_WARNINGS /wd4100 /wd4244 /wd4267)
    else()
        target_compile_options(mmix_test PRIVATE -Wall -Wextra -Wno-unused-parameter)
    endif()
    add_test(NAME mmix_core_test COMMAND mmix_test)
    add_test(NAME mmix_cli_selftest COMMAND mmix --selftest)
endif()

# ------------------------------------------------------------------------------
# Optional Single-File Native Desktop IDE: mmix-studio
#   Windows: Win32 + Microsoft Official WebView2 (auto-fetched NuGet SDK)
#   macOS  : Cocoa + Apple WKWebView (zero external dependencies)
# ------------------------------------------------------------------------------
if(MMIX_BUILD_DESKTOP AND (WIN32 OR APPLE))
    set(_MMIX_EMBED_CPP "${CMAKE_CURRENT_BINARY_DIR}/generated/MMEmbeddedHtml.cpp")
    add_custom_command(
        OUTPUT "${_MMIX_EMBED_CPP}"
        COMMAND "${CMAKE_COMMAND}"
            "-DINPUT_HTML=${CMAKE_CURRENT_SOURCE_DIR}/web/index.html"
            "-DOUTPUT_CPP=${_MMIX_EMBED_CPP}"
            -P "${CMAKE_CURRENT_SOURCE_DIR}/cmake/embed_html.cmake"
        DEPENDS
            "${CMAKE_CURRENT_SOURCE_DIR}/cmake/embed_html.cmake"
            "${CMAKE_CURRENT_SOURCE_DIR}/web/index.html"
        COMMENT "Embedding web/index.html into single-file desktop binary"
        VERBATIM
    )

    if(WIN32)
        set(_WV2_VER "1.0.2903.40")
        set(_WV2_DIR "${CMAKE_BINARY_DIR}/_deps/webview2-${_WV2_VER}")
        if(NOT EXISTS "${_WV2_DIR}/build/native/include/WebView2.h")
            set(_WV2_ZIP "${CMAKE_BINARY_DIR}/_deps/webview2-${_WV2_VER}.nupkg")
            file(MAKE_DIRECTORY "${CMAKE_BINARY_DIR}/_deps")
            message(STATUS "Downloading official Microsoft.Web.WebView2 ${_WV2_VER} NuGet SDK...")
            file(DOWNLOAD
                "https://www.nuget.org/api/v2/package/Microsoft.Web.WebView2/${_WV2_VER}"
                "${_WV2_ZIP}"
                SHOW_PROGRESS
                STATUS _dl_status)
            list(GET _dl_status 0 _dl_code)
            if(NOT _dl_code EQUAL 0)
                message(FATAL_ERROR "Failed to download Microsoft.Web.WebView2: ${_dl_status}")
            endif()
            file(ARCHIVE_EXTRACT INPUT "${_WV2_ZIP}" DESTINATION "${_WV2_DIR}")
        endif()

        if(CMAKE_SIZEOF_VOID_P EQUAL 8)
            set(_WV2_ARCH "x64")
        else()
            set(_WV2_ARCH "x86")
        endif()

        add_executable(mmix-studio WIN32 src/desktop/win_main.cpp "${_MMIX_EMBED_CPP}")
        target_include_directories(mmix-studio PRIVATE "${_WV2_DIR}/build/native/include")
        target_link_libraries(mmix-studio PRIVATE
            mmix_core
            "${_WV2_DIR}/build/native/${_WV2_ARCH}/WebView2LoaderStatic.lib"
            ole32 comdlg32 shell32 dwmapi shlwapi user32 gdi32 version)
        if(MSVC)
            target_compile_options(mmix-studio PRIVATE /W4 /utf-8 /D_CRT_SECURE_NO_WARNINGS /wd4100)
        endif()
        if(MMIX_BUILD_TESTS)
            add_test(NAME mmix_studio_selftest COMMAND mmix-studio --selftest)
        endif()

    elseif(APPLE)
        enable_language(OBJCXX)
        add_executable(mmix-studio MACOSX_BUNDLE src/desktop/mac_main.mm "${_MMIX_EMBED_CPP}")
        set_target_properties(mmix-studio PROPERTIES
            OUTPUT_NAME "MMIX Studio"
            MACOSX_BUNDLE_BUNDLE_NAME "MMIX Studio"
            MACOSX_BUNDLE_GUI_IDENTIFIER "io.github.davidapp.mmix-studio"
            MACOSX_BUNDLE_BUNDLE_VERSION "${PROJECT_VERSION}"
            MACOSX_BUNDLE_SHORT_VERSION_STRING "${PROJECT_VERSION}"
        )
        target_link_libraries(mmix-studio PRIVATE
            mmix_core
            "-framework Cocoa"
            "-framework WebKit")
        if(MMIX_BUILD_TESTS)
            add_test(NAME mmix_studio_selftest COMMAND mmix-studio --selftest)
        endif()
    endif()
endif()
