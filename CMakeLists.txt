cmake_minimum_required(VERSION 3.25)

project(xmonad_miral VERSION 0.1.0 LANGUAGES C CXX)

enable_testing()

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

include(FindPkgConfig)
pkg_check_modules(MIRAL IMPORTED_TARGET miral)

set(XM_MIRAL_GHC_LINK_OPTIONS)
if(MIRAL_FOUND)
  foreach(flag IN LISTS MIRAL_LDFLAGS)
    list(APPEND XM_MIRAL_GHC_LINK_OPTIONS "-optl${flag}")
  endforeach()
endif()

find_program(GHC_EXECUTABLE ghc REQUIRED)

execute_process(
  COMMAND "${GHC_EXECUTABLE}" --print-libdir
  OUTPUT_VARIABLE GHC_LIBDIR
  OUTPUT_STRIP_TRAILING_WHITESPACE
  COMMAND_ERROR_IS_FATAL ANY
)

execute_process(
  COMMAND "${GHC_EXECUTABLE}" --numeric-version
  OUTPUT_VARIABLE GHC_VERSION
  OUTPUT_STRIP_TRAILING_WHITESPACE
  COMMAND_ERROR_IS_FATAL ANY
)

file(GLOB_RECURSE GHC_RTS_CANDIDATES CONFIGURE_DEPENDS
  "${GHC_LIBDIR}/libHSrts*thr-ghc${GHC_VERSION}.so"
  "${GHC_LIBDIR}/*/libHSrts*thr-ghc${GHC_VERSION}.so"
)

if(NOT GHC_RTS_CANDIDATES)
  message(FATAL_ERROR "Could not find threaded GHC RTS library below ${GHC_LIBDIR}")
endif()

list(GET GHC_RTS_CANDIDATES 0 GHC_RTS_LIBRARY)
get_filename_component(GHC_RTS_LIBRARY_DIR "${GHC_RTS_LIBRARY}" DIRECTORY)

file(GLOB_RECURSE GHC_HSFFI_HEADERS CONFIGURE_DEPENDS
  "${GHC_LIBDIR}/include/HsFFI.h"
  "${GHC_LIBDIR}/*/include/HsFFI.h"
  "${GHC_LIBDIR}/*/*/include/HsFFI.h"
)

if(NOT GHC_HSFFI_HEADERS)
  message(FATAL_ERROR "Could not find HsFFI.h below ${GHC_LIBDIR}")
endif()

list(GET GHC_HSFFI_HEADERS 0 GHC_HSFFI_HEADER)
get_filename_component(GHC_HSFFI_INCLUDE_DIR "${GHC_HSFFI_HEADER}" DIRECTORY)

set(XM_HS_OBJECT_DIR "${CMAKE_BINARY_DIR}/hs-ffi")
set(XM_MODEL_SHARED_LIBRARY "${CMAKE_BINARY_DIR}/libxmonad_miral_model.so")
set(XM_MODEL_TEST_EXE "${CMAKE_BINARY_DIR}/model-test")
set(XM_CONFIG_TEST_EXE "${CMAKE_BINARY_DIR}/config-test")
set(XM_HOST_TEST_EXE "${CMAKE_BINARY_DIR}/host-test")

add_custom_command(
  OUTPUT "${XM_MODEL_TEST_EXE}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${CMAKE_BINARY_DIR}/hs-tests"
  COMMAND
    "${GHC_EXECUTABLE}"
    -dynamic
    "-i${CMAKE_SOURCE_DIR}/src/hs"
    "${CMAKE_SOURCE_DIR}/test/hs/ModelTest.hs"
    -outputdir "${CMAKE_BINARY_DIR}/hs-tests"
    -odir "${CMAKE_BINARY_DIR}/hs-tests"
    -hidir "${CMAKE_BINARY_DIR}/hs-tests"
    -o "${XM_MODEL_TEST_EXE}"
  DEPENDS
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Layout.hs"
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Model.hs"
    "${CMAKE_SOURCE_DIR}/test/hs/ModelTest.hs"
  VERBATIM
)

add_custom_target(model_test ALL
  DEPENDS "${XM_MODEL_TEST_EXE}"
)

add_test(NAME model-test COMMAND "${XM_MODEL_TEST_EXE}")

add_custom_command(
  OUTPUT "${XM_CONFIG_TEST_EXE}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${CMAKE_BINARY_DIR}/hs-config-tests"
  COMMAND
    "${GHC_EXECUTABLE}"
    -dynamic
    "-i${CMAKE_SOURCE_DIR}/src/hs"
    "${CMAKE_SOURCE_DIR}/test/hs/ConfigTest.hs"
    -outputdir "${CMAKE_BINARY_DIR}/hs-config-tests"
    -odir "${CMAKE_BINARY_DIR}/hs-config-tests"
    -hidir "${CMAKE_BINARY_DIR}/hs-config-tests"
    -o "${XM_CONFIG_TEST_EXE}"
  DEPENDS
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral.hs"
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Config.hs"
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Layout.hs"
    "${CMAKE_SOURCE_DIR}/test/hs/ConfigTest.hs"
  VERBATIM
)

add_custom_target(config_test ALL
  DEPENDS "${XM_CONFIG_TEST_EXE}"
)

add_test(NAME config-test COMMAND "${XM_CONFIG_TEST_EXE}")

add_custom_command(
  OUTPUT "${XM_HOST_TEST_EXE}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${CMAKE_BINARY_DIR}/hs-host-tests"
  COMMAND
    "${GHC_EXECUTABLE}"
    -dynamic
    "${CMAKE_SOURCE_DIR}/test/hs/HostSourceTest.hs"
    -outputdir "${CMAKE_BINARY_DIR}/hs-host-tests"
    -odir "${CMAKE_BINARY_DIR}/hs-host-tests"
    -hidir "${CMAKE_BINARY_DIR}/hs-host-tests"
    -o "${XM_HOST_TEST_EXE}"
  DEPENDS
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Host.hs"
    "${CMAKE_SOURCE_DIR}/test/hs/HostSourceTest.hs"
  VERBATIM
)

add_custom_target(host_test ALL
  DEPENDS "${XM_HOST_TEST_EXE}"
)

add_test(
  NAME host-test
  COMMAND "${XM_HOST_TEST_EXE}" "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Host.hs"
)

add_custom_command(
  OUTPUT "${XM_MODEL_SHARED_LIBRARY}"
  COMMAND "${CMAKE_COMMAND}" -E make_directory "${XM_HS_OBJECT_DIR}"
  COMMAND
    "${GHC_EXECUTABLE}"
    -dynamic
    -shared
    -fPIC
    -threaded
    -no-hs-main
    "-i${CMAKE_SOURCE_DIR}/src/hs"
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/FFI.hs"
    -outputdir "${XM_HS_OBJECT_DIR}"
    -odir "${XM_HS_OBJECT_DIR}"
    -hidir "${XM_HS_OBJECT_DIR}"
    "-optl-Wl,-rpath,${GHC_RTS_LIBRARY_DIR}"
    -o "${XM_MODEL_SHARED_LIBRARY}"
  DEPENDS
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Layout.hs"
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Model.hs"
    "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/FFI.hs"
  VERBATIM
)

add_custom_target(xmonad_miral_model_ffi ALL
  DEPENDS "${XM_MODEL_SHARED_LIBRARY}"
)

add_library(xmonad_miral_model SHARED IMPORTED GLOBAL)
set_target_properties(xmonad_miral_model PROPERTIES
  IMPORTED_LOCATION "${XM_MODEL_SHARED_LIBRARY}"
)
add_dependencies(xmonad_miral_model xmonad_miral_model_ffi)

add_executable(model-bridge-smoke
  src/cpp/model_bridge_smoke.cpp
)

target_include_directories(model-bridge-smoke
  PRIVATE
    include
    "${GHC_HSFFI_INCLUDE_DIR}"
)

target_link_libraries(model-bridge-smoke
  PRIVATE
    xmonad_miral_model
    "${GHC_RTS_LIBRARY}"
)

set_target_properties(model-bridge-smoke PROPERTIES
  BUILD_RPATH "${CMAKE_BINARY_DIR};${GHC_RTS_LIBRARY_DIR}"
)

if(MIRAL_FOUND)
  add_library(xmonad_miral_host STATIC
    src/cpp/HaskellModel.cpp
    src/cpp/XMonadMiralPolicy.cpp
    src/cpp/MiralHost.cpp
  )

  target_include_directories(xmonad_miral_host
    PUBLIC
      include
      "${GHC_HSFFI_INCLUDE_DIR}"
  )

  target_link_libraries(xmonad_miral_host
    PUBLIC
      PkgConfig::MIRAL
  )

  add_executable(xmonad-miral
    src/cpp/main.cpp
    src/cpp/HaskellRuntime.cpp
  )

  target_link_libraries(xmonad-miral
    PRIVATE
      xmonad_miral_host
      xmonad_miral_model
      "${GHC_RTS_LIBRARY}"
  )

  set_target_properties(xmonad-miral PROPERTIES
    BUILD_RPATH "${CMAKE_BINARY_DIR};${GHC_RTS_LIBRARY_DIR}"
  )

  set(XM_EXAMPLE_CONFIG_EXE "${CMAKE_BINARY_DIR}/example-xmonad-miral")

  add_custom_command(
    OUTPUT "${XM_EXAMPLE_CONFIG_EXE}"
    COMMAND "${CMAKE_COMMAND}" -E make_directory "${CMAKE_BINARY_DIR}/hs-example-config"
    COMMAND
      "${GHC_EXECUTABLE}"
      -dynamic
      -threaded
      "-i${CMAKE_SOURCE_DIR}/src/hs"
      "${CMAKE_SOURCE_DIR}/examples/xmonad.hs"
      "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/FFI.hs"
      -outputdir "${CMAKE_BINARY_DIR}/hs-example-config"
      -odir "${CMAKE_BINARY_DIR}/hs-example-config"
      -hidir "${CMAKE_BINARY_DIR}/hs-example-config"
      "-optl$<TARGET_FILE:xmonad_miral_host>"
      "-optl-lstdc++"
      ${XM_MIRAL_GHC_LINK_OPTIONS}
      "-optl-Wl,-rpath,${GHC_RTS_LIBRARY_DIR}"
      -o "${XM_EXAMPLE_CONFIG_EXE}"
    DEPENDS
      xmonad_miral_host
      "${CMAKE_SOURCE_DIR}/examples/xmonad.hs"
      "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral.hs"
      "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Config.hs"
      "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Host.hs"
      "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Layout.hs"
      "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/Model.hs"
      "${CMAKE_SOURCE_DIR}/src/hs/XMonadMiral/FFI.hs"
    VERBATIM
  )

  add_custom_target(example_config ALL
    DEPENDS "${XM_EXAMPLE_CONFIG_EXE}"
  )
else()
  message(STATUS "MirAL not found; skipping xmonad-miral executable")
endif()
