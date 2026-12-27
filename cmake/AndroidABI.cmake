# Resolves the supported Android ABI and derives the LLVM, NDK, ELF,
# OpenMP, and package-name values used by the other Android modules.
if(NOT ANDROID_ABI)
  set(ANDROID_ABI "arm64-v8a" CACHE STRING "Target Android ABI" FORCE)
endif()

set(_supported_android_abis "arm64-v8a" "x86_64")
list(FIND _supported_android_abis "${ANDROID_ABI}" _android_abi_index)
if(_android_abi_index EQUAL -1)
  list(JOIN _supported_android_abis ", " _supported_str)
  message(FATAL_ERROR "Unsupported ANDROID_ABI '${ANDROID_ABI}'. Supported values: ${_supported_str}")
endif()

if(ANDROID_ABI STREQUAL "arm64-v8a")
  set(android_llvm_target "AArch64")
  set(android_arch "aarch64")
  set(android_elf_machine "AArch64")
  set(android_package_name "adaptivecpp-android-arm64")
elseif(ANDROID_ABI STREQUAL "x86_64")
  set(android_llvm_target "X86")
  set(android_arch "x86_64")
  set(android_elf_machine "Advanced Micro Devices X86-64")
  set(android_package_name "adaptivecpp-android-x86-64")
endif()

set(android_triple "${android_arch}-linux-android")
set(android_llvm_triple "${android_arch}-unknown-linux-android")
set(android_omp_arch "${android_arch}")
