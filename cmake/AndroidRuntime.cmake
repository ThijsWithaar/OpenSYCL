# Cross-builds and stages AdaptiveCpp with the CPU and Vulkan backends,
# placing the Android runtime and JIT tools into the final package layout.
set(android_runtime_build "${CMAKE_BINARY_DIR}/adaptivecpp-android")
set(android_runtime_install "${CMAKE_BINARY_DIR}/adaptivecpp-android-install")
set(android_llvm_tools "${ANDROID_NDK}/toolchains/llvm/prebuilt/linux-x86_64")
ExternalProject_Add(adaptivecpp-android
  SOURCE_DIR "${CMAKE_SOURCE_DIR}"
  BINARY_DIR "${android_runtime_build}"
  DEPENDS llvm-19-android spirv-tools-android clspv-android
  CMAKE_ARGS
    -DACPP_ANDROID_DEPENDENCIES_ONLY:BOOL=OFF
    -DCMAKE_BUILD_TYPE:STRING=Release
    -DCMAKE_TOOLCHAIN_FILE:FILEPATH=${ANDROID_NDK}/build/cmake/android.toolchain.cmake
    -DANDROID_ABI:STRING=${ANDROID_ABI}
    -DANDROID_PLATFORM:STRING=${ANDROID_PLATFORM}
    -DANDROID_STL:STRING=c++_shared
    -DANDROID_SUPPORT_FLEXIBLE_PAGE_SIZES:BOOL=ON
    -DCMAKE_C_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    -DCMAKE_CXX_COMPILER_LAUNCHER:FILEPATH=${CCACHE_EXECUTABLE}
    "-DCMAKE_SHARED_LINKER_FLAGS:STRING=-Wl,-z,max-page-size=16384,-rpath,'$ORIGIN:$ORIGIN/..:$ORIGIN/../..:$ORIGIN/hipSYCL/ext/llvm-19/lib:$ORIGIN/ext/llvm-19/lib:$ORIGIN/../ext/llvm-19/lib'"
    "-DCMAKE_EXE_LINKER_FLAGS:STRING=-Wl,-z,max-page-size=16384,-rpath,'$ORIGIN:$ORIGIN/../lib:$ORIGIN/../lib/hipSYCL/ext/llvm-19/lib'"
    -DCMAKE_INSTALL_PREFIX:PATH=${CMAKE_INSTALL_PREFIX}
    -DLLVM_DIR:PATH=${llvm19_build}/lib/cmake/llvm
    -DCLANG_AST_HEADER_DIR:PATH=${llvm19_source}/clang/include
    -DCLANG_LIBRARY:FILEPATH=${llvm19_build}/lib/libclang-cpp.so
    -DCLANG_EXECUTABLE_PATH:FILEPATH=${llvm19_host_bin}/clang++
    -DCLANG_INCLUDE_PATH:PATH=${android_llvm_tools}/lib/clang/19
    -DACPP_BITCODE_CLANG:FILEPATH=${llvm19_host_bin}/clang
    -DACPP_BITCODE_LLVM_LINK:FILEPATH=${llvm19_host_bin}/llvm-link
    -DACPP_LLC_PATH:FILEPATH=${CMAKE_INSTALL_PREFIX}/lib/hipSYCL/ext/llvm-19/bin/llc
    -DACPP_OPT_PATH:FILEPATH=${CMAKE_INSTALL_PREFIX}/lib/hipSYCL/ext/llvm-19/bin/opt
    -DACPP_LLD_PATH:FILEPATH=${CMAKE_INSTALL_PREFIX}/lib/hipSYCL/ext/llvm-19/bin/lld
    -DACPP_CLSPV_PATH:FILEPATH=${CMAKE_INSTALL_PREFIX}/lib/hipSYCL/ext/clspv/bin/clspv
    -DSPIRV-Tools_DIR:PATH=${spirv_install}/lib/cmake/SPIRV-Tools
    -DACPP_VULKAN_HPP_PATH:PATH=${vulkan_hpp_source}
    -DACPP_SPIRV_HEADER_PATH:PATH=${SPIRV-Headers_SOURCE_DIR}
    -DWITH_VULKAN_BACKEND:BOOL=ON
    -DWITH_OPENCL_BACKEND:BOOL=OFF
    -DWITH_CUDA_BACKEND:BOOL=OFF
    -DWITH_ROCM_BACKEND:BOOL=OFF
    -DACPP_INSTALL_LDCONF:BOOL=OFF
  BUILD_ALWAYS TRUE
  INSTALL_COMMAND ${CMAKE_COMMAND} --install <BINARY_DIR> --prefix ${android_runtime_install})

install(DIRECTORY "${android_runtime_install}/" DESTINATION . USE_SOURCE_PERMISSIONS)
install(FILES "${android_llvm_tools}/lib/clang/19/lib/linux/${android_omp_arch}/libomp.so"
  DESTINATION lib/hipSYCL/ext/llvm-19/lib)
