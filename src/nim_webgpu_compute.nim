## nim-webgpu-compute
##
## WebGPU compute backend for Nim ML framework (wgpu-native).

import nim_webgpu_compute/ffi/types
import nim_webgpu_compute/ffi/wgpu
import nim_webgpu_compute/errors
import nim_webgpu_compute/device
import nim_webgpu_compute/buffer
import nim_webgpu_compute/shader
import nim_webgpu_compute/pipeline
import nim_webgpu_compute/bindgroup
import nim_webgpu_compute/command
import nim_webgpu_compute/query
import nim_webgpu_compute/indirect

export types
export wgpu
export errors
export device
export buffer
export shader
export pipeline
export bindgroup
export command
export query
export indirect
