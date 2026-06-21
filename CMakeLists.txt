cmake_minimum_required(VERSION 3.25)

project(xmonad_miral VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

include(FindPkgConfig)
pkg_check_modules(MIRAL REQUIRED IMPORTED_TARGET miral)

add_executable(xmonad-miral
  src/cpp/main.cpp
)

target_link_libraries(xmonad-miral
  PRIVATE
    PkgConfig::MIRAL
)
