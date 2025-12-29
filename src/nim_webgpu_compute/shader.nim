## WebGPU Shader Module Management
##
## High-level API for creating and managing WebGPU shader modules.

import ffi/types
import ffi/wgpu
import errors
import device

type
  WgShaderModule* = ref object
    device*: WgpuDevice
    handle*: WGPUShaderModule
    source*: string
    entryPoint*: string

  ## Internal descriptor types for FFI
  WGPUShaderModuleWGSLDescriptor = object
    chain: WGPUChainedStruct
    code: cstring

  WGPUChainedStruct = object
    next: pointer
    sType: uint32

  WGPUShaderModuleDescriptor = object
    nextInChain: ptr WGPUChainedStruct
    label: cstring

const
  WGPUSType_ShaderModuleWGSLDescriptor = 6'u32

proc newShaderModule*(device: WgpuDevice, wgslCode: string,
                      entryPoint: string = "main"): NwgResult[WgShaderModule] =
  ## Create a shader module from WGSL source code.
  if wgslCode.len == 0:
    return err[WgShaderModule](ekInvalidWGSL, "Empty WGSL code")

  var wgslDesc = WGPUShaderModuleWGSLDescriptor(
    chain: WGPUChainedStruct(
      next: nil,
      sType: WGPUSType_ShaderModuleWGSLDescriptor
    ),
    code: cstring(wgslCode)
  )

  var desc = WGPUShaderModuleDescriptor(
    nextInChain: cast[ptr WGPUChainedStruct](addr wgslDesc),
    label: nil
  )

  let handle = wgpuDeviceCreateShaderModule(device.handle, addr desc)
  if handle == WGPU_SHADER_NULL:
    return err[WgShaderModule](ekShaderCompilationFailed, "wgpuDeviceCreateShaderModule failed")

  ok(WgShaderModule(
    device: device,
    handle: handle,
    source: wgslCode,
    entryPoint: entryPoint
  ))

proc destroy*(shader: WgShaderModule) =
  ## Destroy a shader module.
  if shader.handle != WGPU_SHADER_NULL:
    wgpuShaderModuleDrop(shader.handle)

proc isValid*(shader: WgShaderModule): bool =
  shader.handle != WGPU_SHADER_NULL

proc `$`*(shader: WgShaderModule): string =
  "WgShaderModule(entry=" & shader.entryPoint & ", sourceLen=" & $shader.source.len & ")"
