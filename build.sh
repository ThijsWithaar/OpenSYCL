#!/bin/sh

set -e

for preset in host-rocm android-arm64 android-x86_64; do
  cmake --preset "$preset"
  cmake --build --preset "$preset" --target package
done
