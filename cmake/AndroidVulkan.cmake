# Packages Vulkan headers and the Android SPIR-V Tools build used by
# clspv and the AdaptiveCpp Vulkan backend.
set(vulkan_hpp_source "${CMAKE_SOURCE_DIR}/android/Vulkan-Hpp")
if(NOT EXISTS "${vulkan_hpp_source}/vulkan/vulkan.hpp" OR
   NOT EXISTS "${vulkan_hpp_source}/Vulkan-Headers/include/vulkan/vulkan.h")
  message(FATAL_ERROR "Initialize android/Vulkan-Hpp and its Vulkan-Headers submodule")
endif()

set(spirv_install "${CMAKE_BINARY_DIR}/spirv-tools-install")
ExternalProject_Add(spirv-tools-android
  SOURCE_DIR "${SPIRV-Tools_SOURCE_DIR}"
  BINARY_DIR "${CMAKE_BINARY_DIR}/spirv-tools-android"
  CMAKE_ARGS
    -DCMAKE_BUILD_TYPE:STRING=Release
    -DCMAKE_TOOLCHAIN_FILE:FILEPATH=${ANDROID_NDK}/build/cmake/android.toolchain.cmake
    -DANDROID_ABI:STRING=${ANDROID_ABI}
    -DANDROID_PLATFORM:STRING=${ANDROID_PLATFORM}
    -DANDROID_STL:STRING=c++_shared
    -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES:BOOL=ON
    -DCMAKE_C_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    -DCMAKE_CXX_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    "-DCMAKE_SHARED_LINKER_FLAGS:STRING=-Wl,-z,max-page-size=16384,-rpath,'$ORIGIN:$ORIGIN/../../llvm-19/lib'"
    -DCMAKE_INSTALL_PREFIX:PATH=${CMAKE_INSTALL_PREFIX}/lib/hipSYCL/ext/spirv-tools
    -DSPIRV-Headers_SOURCE_DIR:PATH=${SPIRV-Headers_SOURCE_DIR}
    -DSPIRV_SKIP_TESTS:BOOL=ON
    -DSPIRV_SKIP_EXECUTABLES:BOOL=ON
  BUILD_ALWAYS TRUE
  INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR> --prefix ${spirv_install})

install(DIRECTORY "${spirv_install}/" DESTINATION lib/hipSYCL/ext/spirv-tools
  USE_SOURCE_PERMISSIONS)
install(DIRECTORY "${vulkan_hpp_source}/vulkan"
  DESTINATION lib/hipSYCL/ext/vulkan-hpp)
install(DIRECTORY "${vulkan_hpp_source}/Vulkan-Headers/include/"
  DESTINATION lib/hipSYCL/ext/vulkan-hpp/Vulkan-Headers/include)
install(FILES "${vulkan_hpp_source}/LICENSE.txt"
  "${vulkan_hpp_source}/Vulkan-Headers/LICENSE.md" DESTINATION share/licenses/vulkan-hpp)
install(DIRECTORY "${vulkan_hpp_source}/Vulkan-Headers/LICENSES/"
  DESTINATION share/licenses/vulkan-hpp/Vulkan-Headers)
