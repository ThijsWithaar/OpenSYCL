if(NOT CPACK_GENERATOR STREQUAL "DEB")
  return()
endif()

if(DEFINED android_package_name)
  set(CPACK_DEBIAN_PACKAGE_SHLIBDEPS OFF)
  set(CPACK_DEBIAN_PACKAGE_DEPENDS "")
  return()
endif()

set(CPACK_DEBIAN_PACKAGE_SHLIBDEPS OFF)

set(acpp_debian_depends
  python3
  libc6
  libgcc-s1
  libllvm19
  libnuma1
  libstdc++6)

if(DEFINED LLVM_VERSION_MAJOR)
  list(APPEND acpp_debian_depends
    "clang-${LLVM_VERSION_MAJOR}"
    "libclang-cpp${LLVM_VERSION_MAJOR}"
    "libclang-rt-${LLVM_VERSION_MAJOR}-dev"
    "libomp-${LLVM_VERSION_MAJOR}-dev"
    "libomp5-${LLVM_VERSION_MAJOR}")
endif()

if(WITH_OPENCL_BACKEND)
  list(APPEND acpp_debian_depends ocl-icd-libopencl1)
endif()

list(REMOVE_DUPLICATES acpp_debian_depends)
set(CPACK_DEBIAN_PACKAGE_DEPENDS "${acpp_debian_depends}")
list(JOIN CPACK_DEBIAN_PACKAGE_DEPENDS ", " CPACK_DEBIAN_PACKAGE_DEPENDS)
