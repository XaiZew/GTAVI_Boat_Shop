# Builds boat-dealer-helper.asi (Windows x64, Visual Studio 2022):
#   cmake -S . -B build -G "Visual Studio 17 2022" -A x64 -DVISE_SDK_INCLUDE_DIR=<VISE source>/sdk/include
#   cmake --build build --config Release
cmake_minimum_required(VERSION 3.22)
project(BoatDealerHelper LANGUAGES CXX)

set(VISE_SDK_INCLUDE_DIR "" CACHE PATH "VISE's sdk/include")
if(NOT EXISTS "${VISE_SDK_INCLUDE_DIR}/vise.hpp")
    message(FATAL_ERROR "Pass -DVISE_SDK_INCLUDE_DIR=<VISE source>/sdk/include")
endif()
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

add_library(boat_dealer_helper MODULE helper.cpp)
target_include_directories(boat_dealer_helper PRIVATE "${VISE_SDK_INCLUDE_DIR}")
target_compile_features(boat_dealer_helper PRIVATE cxx_std_20)
target_compile_options(boat_dealer_helper PRIVATE /W4 /WX /permissive- /utf-8)
set_target_properties(boat_dealer_helper PROPERTIES PREFIX "" OUTPUT_NAME "boat-dealer-helper" SUFFIX ".asi")
