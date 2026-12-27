# Collects Android ELF/archive artifacts, strips them in batches with the
# NDK tools, and verifies target architecture and 16 KiB LOAD alignment.
set(android_elf_files)
set(android_archive_files)

foreach(installed_file IN LISTS CMAKE_INSTALL_MANIFEST_FILES)
  set(package_file "$ENV{DESTDIR}${installed_file}")
  if(IS_SYMLINK "${package_file}")
    continue()
  endif()
  if(package_file MATCHES "\\.a$")
    list(APPEND android_archive_files "${package_file}")
    continue()
  endif()
  if(package_file MATCHES "(/bin/|/sbin/|\\.so($|\\.))")
    execute_process(
      COMMAND "${android_llvm_tools}/bin/llvm-readelf" -h "${package_file}"
      RESULT_VARIABLE readelf_result
      OUTPUT_VARIABLE elf_header
      ERROR_QUIET)
    if(readelf_result STREQUAL "0" AND elf_header MATCHES "ELF Header")
      list(APPEND android_elf_files "${package_file}")
    endif()
  endif()
endforeach()

list(REMOVE_DUPLICATES android_elf_files)
list(REMOVE_DUPLICATES android_archive_files)

if(android_archive_files)
  execute_process(
    COMMAND "${android_llvm_tools}/bin/llvm-strip" --strip-debug ${android_archive_files}
    RESULT_VARIABLE strip_result)
  if(NOT strip_result STREQUAL "0")
    message(FATAL_ERROR "Failed to strip Android static archives")
  endif()
endif()

if(android_elf_files)
  execute_process(
    COMMAND "${android_llvm_tools}/bin/llvm-strip" --strip-unneeded ${android_elf_files}
    RESULT_VARIABLE strip_result)
  if(NOT strip_result STREQUAL "0")
    message(FATAL_ERROR "Failed to strip Android ELF files")
  endif()
endif()

foreach(package_file IN LISTS android_elf_files)
  execute_process(
    COMMAND "${android_llvm_tools}/bin/llvm-readelf" -hlW "${package_file}"
    RESULT_VARIABLE readelf_result
    OUTPUT_VARIABLE elf_headers
    ERROR_QUIET)
  if(NOT readelf_result STREQUAL "0")
    message(FATAL_ERROR "Failed to read stripped Android ELF: ${package_file}")
  endif()
  if(NOT elf_headers MATCHES "ELF Header")
    message(FATAL_ERROR "Not an ELF file after stripping: ${package_file}")
  endif()
  if(NOT elf_headers MATCHES "Machine:[ \t]+${android_elf_machine}")
    message(FATAL_ERROR "Not an Android ${android_elf_machine} ELF: ${package_file}")
  endif()

  string(REGEX MATCHALL "LOAD[^\r\n]*" load_segments "${elf_headers}")
  if(NOT load_segments)
    message(FATAL_ERROR "No load segments in ${package_file}")
  endif()
  foreach(segment IN LISTS load_segments)
    string(REGEX MATCH "0x[0-9a-fA-F]+[ \t]*$" alignment "${segment}")
    string(STRIP "${alignment}" alignment)
    if(NOT alignment MATCHES "^0x[0-9a-fA-F]+$")
      message(FATAL_ERROR "Cannot determine segment alignment in ${package_file}")
    endif()
    math(EXPR alignment_value "${alignment}")
    if(alignment_value LESS 16384)
      message(FATAL_ERROR "ELF segment alignment is less than 16 KiB in ${package_file}")
    endif()
  endforeach()
endforeach()
