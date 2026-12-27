# Builds the LLVM 19.1.7 runtime and Clang tools packaged for Android.
# It provides target llc, opt, lld, libLLVM, and libclang-cpp artifacts.
set(llvm19_source "${CMAKE_SOURCE_DIR}/android/llvm-project-19")
execute_process(COMMAND "${GIT_EXECUTABLE}" -C "${llvm19_source}" rev-parse HEAD
  RESULT_VARIABLE git_result OUTPUT_VARIABLE llvm19_revision
  ERROR_QUIET OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT git_result EQUAL 0 OR NOT llvm19_revision STREQUAL "cd708029e0b2869e80abe31ddb175f7c35361f90")
  message(FATAL_ERROR "Initialize ${llvm19_source} at llvmorg-19.1.7")
endif()

find_program(LLVM19_CONFIG NAMES llvm-config-19 REQUIRED)
execute_process(COMMAND "${LLVM19_CONFIG}" --version
  RESULT_VARIABLE llvm_config_result OUTPUT_VARIABLE llvm19_host_version
  OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT llvm_config_result EQUAL 0 OR NOT llvm19_host_version VERSION_EQUAL "19.1.7")
  message(FATAL_ERROR "Host LLVM 19.1.7 is required to build the Android LLVM runtime")
endif()
execute_process(COMMAND "${LLVM19_CONFIG}" --bindir
  RESULT_VARIABLE llvm_config_result OUTPUT_VARIABLE llvm19_host_bin
  OUTPUT_STRIP_TRAILING_WHITESPACE)
if(NOT llvm_config_result EQUAL 0 OR NOT EXISTS "${llvm19_host_bin}/llvm-tblgen"
    OR NOT EXISTS "${llvm19_host_bin}/clang-tblgen")
  message(FATAL_ERROR "Host LLVM 19 llvm-tblgen and clang-tblgen are required")
endif()

set(llvm19_build "${CMAKE_BINARY_DIR}/llvm-19-android")
ExternalProject_Add(llvm-19-android
  SOURCE_DIR "${llvm19_source}/llvm"
  BINARY_DIR "${llvm19_build}"
  CMAKE_ARGS
    -DCMAKE_BUILD_TYPE:STRING=Release
    -DCMAKE_TOOLCHAIN_FILE:FILEPATH=${ANDROID_NDK}/build/cmake/android.toolchain.cmake
    -DANDROID_ABI:STRING=${ANDROID_ABI}
    -DANDROID_PLATFORM:STRING=${ANDROID_PLATFORM}
    -DANDROID_STL:STRING=c++_shared
    -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES:BOOL=ON
    -DCMAKE_C_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    -DCMAKE_CXX_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    # CMake disables automatic RPATH flags on Android.
    "-DCMAKE_EXE_LINKER_FLAGS:STRING=-Wl,-rpath,'$ORIGIN:$ORIGIN/../lib'"
    "-DCMAKE_SHARED_LINKER_FLAGS:STRING=-Wl,-rpath,'$ORIGIN:$ORIGIN/../lib'"
    -DLLVM_TABLEGEN:FILEPATH=${llvm19_host_bin}/llvm-tblgen
    -DCLANG_TABLEGEN:FILEPATH=${llvm19_host_bin}/clang-tblgen
    -DLLVM_ENABLE_PROJECTS:STRING=clang|lld
    -DLLVM_TARGETS_TO_BUILD:STRING=${android_llvm_target}
    -DLLVM_HOST_TRIPLE:STRING=${android_llvm_triple}
    -DLLVM_DEFAULT_TARGET_TRIPLE:STRING=${android_llvm_triple}
    -DLLVM_TOOL_BUGPOINT_PASSES_BUILD:BOOL=OFF
    -DLLVM_INCLUDE_TESTS:BOOL=OFF
    -DLLVM_INCLUDE_EXAMPLES:BOOL=OFF
    -DLLVM_INCLUDE_BENCHMARKS:BOOL=OFF
    -DLLVM_ENABLE_BINDINGS:BOOL=OFF
    -DLLVM_PARALLEL_LINK_JOBS:STRING=1
    -DLLVM_BUILD_LLVM_DYLIB:BOOL=ON
    # Avoid duplicate LLVM global state in libclang-cpp and libLLVM.
    -DLLVM_LINK_LLVM_DYLIB:BOOL=ON
  LIST_SEPARATOR |
  BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR> --target LLVM clang-cpp llc opt lld
  BUILD_ALWAYS TRUE
  INSTALL_COMMAND "")

set(llvm19_install lib/hipSYCL/ext/llvm-19)
install(PROGRAMS "${llvm19_build}/bin/llc" "${llvm19_build}/bin/opt"
  "${llvm19_build}/bin/lld" DESTINATION "${llvm19_install}/bin")
install(FILES "${llvm19_build}/lib/libLLVM.so" "${llvm19_build}/lib/libclang-cpp.so"
  "${ANDROID_NDK}/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr/lib/${android_triple}/libc++_shared.so"
  DESTINATION "${llvm19_install}/lib")
install(FILES "${llvm19_source}/llvm/LICENSE.TXT" DESTINATION share/licenses/llvm-19)
