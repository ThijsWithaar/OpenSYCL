# Builds clspv and libclc for the Android target, and validates clspv's
# pinned LLVM/SPIR-V submodule revisions before creating ExternalProjects.
include(ExternalProject)
include("${CMAKE_CURRENT_LIST_DIR}/AndroidABI.cmake")

set(clspv_source "${CMAKE_SOURCE_DIR}/android/clspv")
if(NOT EXISTS "${clspv_source}/deps.json")
  message(FATAL_ERROR "Initialize the android/clspv submodule before configuring")
endif()
if(NOT EXISTS "${ANDROID_NDK}/build/cmake/android.toolchain.cmake")
  message(FATAL_ERROR "ANDROID_NDK must point to an installed Android NDK")
endif()

set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS "${clspv_source}/deps.json")
file(READ "${clspv_source}/deps.json" clspv_deps)
string(JSON dependency_count LENGTH "${clspv_deps}" commits)
math(EXPR dependency_last "${dependency_count} - 1")

find_package(Git REQUIRED)
find_program(CCACHE_EXECUTABLE ccache REQUIRED)
foreach(index RANGE ${dependency_last})
  string(JSON name GET "${clspv_deps}" commits ${index} name)
  string(JSON revision GET "${clspv_deps}" commits ${index} commit)
  if(name STREQUAL "llvm")
    set(${name}_SOURCE_DIR "${CMAKE_SOURCE_DIR}/android/llvm-project")
  else()
    set(${name}_SOURCE_DIR "${CMAKE_SOURCE_DIR}/android/${name}")
  endif()
  execute_process(
    COMMAND ${GIT_EXECUTABLE} -C "${${name}_SOURCE_DIR}" rev-parse HEAD
    RESULT_VARIABLE git_result
    OUTPUT_VARIABLE actual_revision
    ERROR_QUIET
    OUTPUT_STRIP_TRAILING_WHITESPACE)
  if(NOT git_result EQUAL 0 OR NOT actual_revision STREQUAL revision)
    message(FATAL_ERROR "Initialize ${${name}_SOURCE_DIR} at clspv's required revision ${revision}")
  endif()
endforeach()

include("${llvm_SOURCE_DIR}/cmake/Modules/LLVMVersion.cmake")
set(libclc_build "${CMAKE_BINARY_DIR}/clspv-libclc-build")
set(libclc_dir "${libclc_build}/lib/clang/${LLVM_VERSION_MAJOR}/lib")

ExternalProject_Add(clspv-libclc
  SOURCE_DIR "${llvm_SOURCE_DIR}/llvm"
  BINARY_DIR "${libclc_build}"
  CMAKE_ARGS
    -DCMAKE_BUILD_TYPE:STRING=Release
    -DCMAKE_C_COMPILER:FILEPATH=${CMAKE_C_COMPILER}
    -DCMAKE_CXX_COMPILER:FILEPATH=${CMAKE_CXX_COMPILER}
    -DCMAKE_C_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    -DCMAKE_CXX_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    -DLLVM_ENABLE_PROJECTS:STRING=clang
    -DCLANG_ENABLE_CIR:BOOL=OFF
    -DLLVM_INCLUDE_TESTS:BOOL=OFF
    -DLLVM_INCLUDE_EXAMPLES:BOOL=OFF
    -DLLVM_INCLUDE_BENCHMARKS:BOOL=OFF
    -DLLVM_ENABLE_BINDINGS:BOOL=OFF
    -DRUNTIMES_spirv64-unknown-vulkan_LLVM_ENABLE_RUNTIMES:STRING=libclc
    -DRUNTIMES_spirv32-unknown-vulkan_LLVM_ENABLE_RUNTIMES:STRING=libclc
    -DLLVM_RUNTIME_TARGETS:STRING=spirv64-unknown-vulkan|spirv32-unknown-vulkan
    -DLLVM_TARGETS_TO_BUILD:STRING=Native
  LIST_SEPARATOR |
  BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR> --target libclc
  BUILD_ALWAYS TRUE
  INSTALL_COMMAND "")

set(clspv_build "${CMAKE_BINARY_DIR}/clspv-android")
ExternalProject_Add(clspv-android
  SOURCE_DIR "${clspv_source}"
  BINARY_DIR "${clspv_build}"
  DEPENDS clspv-libclc
  CMAKE_ARGS
    -DCMAKE_BUILD_TYPE:STRING=Release
    -DCMAKE_TOOLCHAIN_FILE:FILEPATH=${ANDROID_NDK}/build/cmake/android.toolchain.cmake
    -DANDROID_ABI:STRING=${ANDROID_ABI}
    -DANDROID_PLATFORM:STRING=${ANDROID_PLATFORM}
    -DANDROID_STL:STRING=c++_static
    -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES:BOOL=ON
    -DCMAKE_C_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    -DCMAKE_CXX_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    -DLLVM_NATIVE_TOOL_DIR:PATH=${libclc_build}/bin
    -DCLSPV_LLVM_SOURCE_DIR:PATH=${llvm_SOURCE_DIR}/llvm
    -DCLSPV_CLANG_SOURCE_DIR:PATH=${llvm_SOURCE_DIR}/clang
    -DSPIRV_HEADERS_SOURCE_DIR:PATH=${SPIRV-Headers_SOURCE_DIR}
    -DSPIRV_TOOLS_SOURCE_DIR:PATH=${SPIRV-Tools_SOURCE_DIR}
    -DCLSPV_EXTERNAL_LIBCLC_DIR:PATH=${libclc_dir}
  BUILD_COMMAND ${CMAKE_COMMAND} --build <BINARY_DIR> --target clspv
  BUILD_ALWAYS TRUE
  INSTALL_COMMAND "")

install(PROGRAMS "${clspv_build}/bin/clspv" DESTINATION lib/hipSYCL/ext/clspv/bin)

set(clspv_licenses share/licenses/clspv)
install(FILES "${clspv_source}/LICENSE" DESTINATION "${clspv_licenses}" RENAME clspv.txt)
install(FILES "${llvm_SOURCE_DIR}/llvm/LICENSE.TXT" DESTINATION "${clspv_licenses}" RENAME llvm.txt)
install(FILES "${llvm_SOURCE_DIR}/clang/LICENSE.TXT" DESTINATION "${clspv_licenses}" RENAME clang.txt)
install(FILES "${llvm_SOURCE_DIR}/libclc/LICENSE.TXT" DESTINATION "${clspv_licenses}" RENAME libclc.txt)
install(FILES "${SPIRV-Headers_SOURCE_DIR}/LICENSE" DESTINATION "${clspv_licenses}" RENAME spirv-headers.txt)
install(FILES "${SPIRV-Tools_SOURCE_DIR}/LICENSE" DESTINATION "${clspv_licenses}" RENAME spirv-tools.txt)
install(FILES "${ANDROID_NDK}/NOTICE" "${ANDROID_NDK}/NOTICE.toolchain" DESTINATION "${clspv_licenses}")

include("${CMAKE_CURRENT_LIST_DIR}/AndroidLLVM.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/AndroidVulkan.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/AndroidRuntime.cmake")

install(CODE "set(android_llvm_tools \"${android_llvm_tools}\")")
install(CODE "set(android_elf_machine \"${android_elf_machine}\")")
install(SCRIPT "${CMAKE_CURRENT_LIST_DIR}/AndroidPackage.cmake")
