# Project instructions

## Goals & Architecture

- **VSCode & CMakePresets:** Configure `CMakePresets.json` and `.vscode/` files for [VSCode](https://code.visualstudio.com). Define three presets (`host-rocm`, `android-arm64`, and `android-x86_64`) that build and install cleanly side-by-side:
  - `host-rocm`: Debian Trixie host with ROCm backend (provides host `acpp` compiler and ROCm runtime).
  - `android-arm64`: Pixel 6a (`arm64-v8a`, `ANDROID_PLATFORM=37`) with Vulkan backend (provides target runtime libraries, headers, and JIT/clspv artifacts).
  - `android-x86_64`: Android emulator (`x86_64`, API 31) with Vulkan backend (provides the same target artifacts for the emulator).
- **Minimal Diff:** Keep all CMake and source changes relative to the `develop` branch as short and minimally invasive as possible. Extract helper functions in `cmake/` to avoid deeply nested conditionals.
- **Reference Implementation:** Inspect `../../gitrepo/frc/android_arc/README.md`, `../../gitrepo/frc/android_arc/AGENTS.md`, `../../gitrepo/frc/android_arc/cmake/AndroidSycl.cmake`, and `../../gitrepo/frc/android_arc/.devcontainer/build-adaptivecpp-android.sh` (including `adaptivecpp-android.patch` and `adaptivecpp-android-vulkan.patch`) to align paths, patches, and packaging conventions. Those patches should match commits in this git branch.
- **Clean coding:**: Keep track of any cleanups in [TODO.md](TODO.md), also note any technical debt you encounter during other work in there.


## Dependencies & SDK Setup

- **Host APT Packages:** Install Debian Trixie build requirements via `debian_add_package` in `cmake/debian.cmake` (guard calls so target Android libraries are not pulled from host APT during cross-compilation). Populate `CPACK_DEBIAN_PACKAGE_DEPENDS` from the `debian_packages` global property where appropriate.
- **Android SDK & NDK:** Install via `sdkmanager` with `--sdk_root=/usr/lib/android-sdk`. Put helper scripts in `cmake/` (handle `sudo` escalation cleanly when writing to `/usr/lib/android-sdk`).
- **Android Submodules:** Add heavy Android/Vulkan build dependencies (e.g., LLVM, `clspv`, SPIR-V tools) as git submodules under `android/`. Bundle any non-APT runtime dependencies inside the generated `.deb` under its `CMAKE_INSTALL_PREFIX`.

## CPack & Google Play Requirements

- **Side-by-Side `.deb` Packages:** Use CPack to generate independent `.deb` packages for all three presets (`adaptivecpp-host`, `adaptivecpp-android-arm64`, and `adaptivecpp-android-x86-64`).
  - Use distinct `CPACK_PACKAGE_NAME` values and non-overlapping `CMAKE_INSTALL_PREFIX` paths (`/opt/acpp` for host, `/opt/acpp-android-arm64-v8a` and `/opt/acpp-android-x86_64` for Android) so all three install and uninstall cleanly together without file collisions.
  - Cross-compile each Android ABI separately with the NDK; do not bundle either Android runtime in the host `.deb` or mix Android and host libraries. The Android runtime packages are installed on the Debian build host, not on Android devices; their Debian package architecture must describe the host installation environment, not the bundled Android ABI.
  - Parameterize the existing Android external builds and package checks by ABI: `arm64-v8a` uses AArch64, while `x86_64` uses X86, the `x86_64-linux-android` sysroot, and the NDK's `x86_64` OpenMP runtime. Validate the appropriate ELF machine and keep Android stripping and alignment checks scoped to Android artifacts.
  - Preserve the Android package layout consumed by [AndroidSycl.cmake](../../gitrepo/frc/android_arc/cmake/AndroidSycl.cmake), including the CPU and Vulkan backends, target JIT tools, libraries, headers, CMake exports, and bitcode. Keep native API level independent of the emulator image: the reference SYCL emulator uses API 35 and its runtime targets API 31; an API 37 runtime cannot be assumed to run on it.
  - Exclude debug symbols (`CPACK_STRIP_FILES=ON`), setting `CMAKE_STRIP` to the NDK's `llvm-strip` for the Android presets.
- **Google Play Store Compliance:** Both Android ABIs may be packaged into `.aab` app bundles for Google Play:
  - Enforce `>= 16 KiB` (`0x4000`) ELF `LOAD` segment alignment (`-Wl,-z,max-page-size=16384`) on all built and bundled `.so` libraries and verify alignment during packaging.
  - Ensure bitcode/runtime assets remain compatible with `.bc.asset` packaging in [AndroidSycl.cmake](../../gitrepo/frc/android_arc/cmake/AndroidSycl.cmake).
  - Validate package contents, installation and removal side-by-side, and run the actual Android application's CPU and Vulkan SYCL smoke test on the dedicated x86_64 emulator. Do not infer physical-device or Play Store validation from emulator success.

## Build Performance & Caching

- **CCache & Ninja:** Enable `ccache` using its default cache directory (`~/.ccache`) for both host and NDK cross-compilation (especially critical for LLVM and `clspv`). Use Ninja and let it pick the default thread count.
