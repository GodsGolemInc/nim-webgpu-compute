# nim-webgpu-compute

WebGPU compute backend for Nim ML framework (wgpu-native).

## Status

**Development Version (v0.0.11)** - Hardware testing completed on macOS.

### Hardware Testing Status

This library has been tested with wgpu-native 27.x on macOS (Metal backend):

**Verified:**
- WebGPU instance creation and destruction
- FFI bindings compatibility with wgpu-native 27.x
- Adapter enumeration and device creation
- Buffer allocation and data transfer
- WGSL shader compilation
- Compute pipeline creation
- Bind group operations
- Command encoding and queue submission

**Pending:**
- Indirect dispatch
- Buffer mapping for result readback

See [TODO.md](TODO.md) for the complete list of remaining tests.

## Requirements

- Nim >= 2.0.0
- wgpu-native library (for runtime)
- GPU with WebGPU support (via Vulkan, Metal, or D3D12 backend)

### Installing wgpu-native

On macOS (using Homebrew):
```bash
brew install AntoineBL/wgpu/wgpu-native
```

## Installation

```bash
nimble install nim_webgpu_compute
```

## Usage

```nim
import nim_webgpu_compute/device
import nim_webgpu_compute/errors

# Create WebGPU instance
let instRes = createInstance()
if instRes.isOk:
  let inst = instRes.get
  echo "WebGPU instance created"
  inst.destroy()
```

## Running Tests

```bash
# Without WebGPU hardware (type/error tests only)
nimble test

# With WebGPU hardware (requires wgpu-native)
nim c -d:testWithWebGPU -r tests/test_all.nim

# Hardware test only
nim c -r tests/test_hardware.nim
```

## License

Apache-2.0
