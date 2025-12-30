# Package

version       = "0.0.11"
author        = "jasagiri"
description   = "WebGPU compute backend for Nim ML framework (wgpu-native)"
license       = "Apache-2.0"
srcDir        = "src"

# Dependencies

requires "nim >= 2.0.0"

# Tasks

task test, "Run all tests":
  exec "nim c -r tests/test_all.nim"

task docs, "Generate documentation":
  exec "nim doc --project --index:on --outdir:docs/api src/nim_webgpu_compute.nim"
