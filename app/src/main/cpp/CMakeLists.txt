cmake_minimum_required(VERSION 3.22.1)
project(rp_native LANGUAGES C CXX)

set(NATIVE_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/native-src")
file(GLOB_RECURSE NATIVE_SOURCES CONFIGURE_DEPENDS
    "${NATIVE_ROOT}/*.c"
    "${NATIVE_ROOT}/*.cc"
    "${NATIVE_ROOT}/*.cpp"
    "${NATIVE_ROOT}/*.cxx"
)

# Ignore macOS AppleDouble metadata emitted by Finder archives.
list(FILTER NATIVE_SOURCES EXCLUDE REGEX "/__MACOSX/")
list(FILTER NATIVE_SOURCES EXCLUDE REGEX "/\\\\._[^/]*$")

if(NOT NATIVE_SOURCES)
    message(FATAL_ERROR "jni.zip contains no C/C++ source files (.c/.cc/.cpp/.cxx).")
endif()

add_library(rp_native SHARED ${NATIVE_SOURCES})

# Make every directory from the archive available for #include lookups.
file(GLOB_RECURSE HEADER_FILES LIST_DIRECTORIES false
    "${NATIVE_ROOT}/*.h"
    "${NATIVE_ROOT}/*.hpp"
    "${NATIVE_ROOT}/*.hh"
)
foreach(HEADER_FILE IN LISTS HEADER_FILES)
    get_filename_component(HEADER_DIR "${HEADER_FILE}" DIRECTORY)
    target_include_directories(rp_native PRIVATE "${HEADER_DIR}")
endforeach()

target_compile_features(rp_native PRIVATE cxx_std_17)
target_compile_options(rp_native PRIVATE
    $<$<COMPILE_LANGUAGE:CXX>:-fexceptions>
    $<$<COMPILE_LANGUAGE:CXX>:-frtti>
)
find_library(ANDROID_LOG_LIB log)
find_library(ANDROID_LIB android)
# Link the archive's ABI-matched Dobby static library used by the hook sources.
set(DOBBY_ARCHIVE "${NATIVE_ROOT}/jni/vendor/Dobby/${ANDROID_ABI}/libdobby.a")
if(NOT EXISTS "${DOBBY_ARCHIVE}")
    message(FATAL_ERROR "Missing Dobby archive for ${ANDROID_ABI}: ${DOBBY_ARCHIVE}")
endif()
add_library(dobby_prebuilt STATIC IMPORTED)
set_target_properties(dobby_prebuilt PROPERTIES IMPORTED_LOCATION "${DOBBY_ARCHIVE}")

target_link_libraries(rp_native PRIVATE ${ANDROID_LOG_LIB} ${ANDROID_LIB} dl dobby_prebuilt)
