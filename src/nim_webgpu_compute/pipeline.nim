## WebGPU Pipeline Management
##
## High-level API for bind group layouts, pipeline layouts, and compute pipelines.

import ffi/types
import ffi/wgpu
import errors
import device
import shader

type
  WgBindingType* = enum
    wbtBuffer = 0
    wbtSampler = 1
    wbtTexture = 2
    wbtStorageTexture = 3

  WgBufferBindingType* = enum
    wbbtUniform = 1
    wbbtStorage = 2
    wbbtReadOnlyStorage = 3

  WgShaderStageFlags* = distinct uint32

  WgBindGroupLayoutEntry* = object
    binding*: uint32
    visibility*: WgShaderStageFlags
    bufferType*: WgBufferBindingType
    hasDynamicOffset*: bool
    minBindingSize*: uint64

  WgBindGroupLayout* = ref object
    device*: NwgDevice
    handle*: WGPUBindGroupLayout
    entries*: seq[WgBindGroupLayoutEntry]

  WgPipelineLayout* = ref object
    device*: NwgDevice
    handle*: WGPUPipelineLayout
    bindGroupLayouts*: seq[WgBindGroupLayout]

  WgComputePipeline* = ref object
    device*: NwgDevice
    handle*: WGPUComputePipeline
    layout*: WgPipelineLayout
    shader*: WgShaderModule

  ## Internal FFI descriptor types
  WGPUChainedStruct = object
    next: pointer
    sType: uint32

  WGPUBufferBindingLayout = object
    nextInChain: pointer
    bindingType: uint32
    hasDynamicOffset: WGPUBool
    minBindingSize: uint64

  WGPUSamplerBindingLayout = object
    nextInChain: pointer
    samplerType: uint32

  WGPUTextureBindingLayout = object
    nextInChain: pointer
    sampleType: uint32
    viewDimension: uint32
    multisampled: WGPUBool

  WGPUStorageTextureBindingLayout = object
    nextInChain: pointer
    access: uint32
    format: uint32
    viewDimension: uint32

  WGPUBindGroupLayoutEntry = object
    nextInChain: pointer
    binding: uint32
    visibility: uint32
    buffer: WGPUBufferBindingLayout
    sampler: WGPUSamplerBindingLayout
    texture: WGPUTextureBindingLayout
    storageTexture: WGPUStorageTextureBindingLayout

  WGPUBindGroupLayoutDescriptor = object
    nextInChain: pointer
    label: cstring
    entryCount: csize_t
    entries: ptr WGPUBindGroupLayoutEntry

  WGPUPipelineLayoutDescriptor = object
    nextInChain: pointer
    label: cstring
    bindGroupLayoutCount: csize_t
    bindGroupLayouts: ptr WGPUBindGroupLayout

  WGPUProgrammableStageDescriptor = object
    nextInChain: pointer
    module: WGPUShaderModule
    entryPoint: cstring

  WGPUComputePipelineDescriptor = object
    nextInChain: pointer
    label: cstring
    layout: WGPUPipelineLayout
    compute: WGPUProgrammableStageDescriptor

const
  WGPU_BIND_GROUP_LAYOUT_NULL* = WGPUBindGroupLayout(nil)
  WGPU_PIPELINE_LAYOUT_NULL* = WGPUPipelineLayout(nil)

# Shader stage flags
const
  wssNone* = WgShaderStageFlags(0x00000000)
  wssVertex* = WgShaderStageFlags(0x00000001)
  wssFragment* = WgShaderStageFlags(0x00000002)
  wssCompute* = WgShaderStageFlags(0x00000004)

proc `or`*(a, b: WgShaderStageFlags): WgShaderStageFlags =
  WgShaderStageFlags(uint32(a) or uint32(b))

proc `==`*(a, b: WgShaderStageFlags): bool =
  uint32(a) == uint32(b)

proc newBindGroupLayoutEntry*(binding: uint32, visibility: WgShaderStageFlags,
                               bufferType: WgBufferBindingType,
                               hasDynamicOffset: bool = false,
                               minBindingSize: uint64 = 0): WgBindGroupLayoutEntry =
  WgBindGroupLayoutEntry(
    binding: binding,
    visibility: visibility,
    bufferType: bufferType,
    hasDynamicOffset: hasDynamicOffset,
    minBindingSize: minBindingSize
  )

proc storageBufferEntry*(binding: uint32, readOnly: bool = false): WgBindGroupLayoutEntry =
  ## Create a storage buffer bind group layout entry for compute shaders.
  WgBindGroupLayoutEntry(
    binding: binding,
    visibility: wssCompute,
    bufferType: if readOnly: wbbtReadOnlyStorage else: wbbtStorage,
    hasDynamicOffset: false,
    minBindingSize: 0
  )

proc uniformBufferEntry*(binding: uint32): WgBindGroupLayoutEntry =
  ## Create a uniform buffer bind group layout entry for compute shaders.
  WgBindGroupLayoutEntry(
    binding: binding,
    visibility: wssCompute,
    bufferType: wbbtUniform,
    hasDynamicOffset: false,
    minBindingSize: 0
  )

proc newBindGroupLayout*(device: NwgDevice,
                         entries: openArray[WgBindGroupLayoutEntry]): NwgResult[WgBindGroupLayout] =
  ## Create a bind group layout from entries.
  var ffiEntries: seq[WGPUBindGroupLayoutEntry]
  for e in entries:
    var ffiEntry = WGPUBindGroupLayoutEntry(
      nextInChain: nil,
      binding: e.binding,
      visibility: uint32(e.visibility),
      buffer: WGPUBufferBindingLayout(
        nextInChain: nil,
        bindingType: uint32(e.bufferType),
        hasDynamicOffset: if e.hasDynamicOffset: 1'u32 else: 0'u32,
        minBindingSize: e.minBindingSize
      ),
      sampler: WGPUSamplerBindingLayout(),
      texture: WGPUTextureBindingLayout(),
      storageTexture: WGPUStorageTextureBindingLayout()
    )
    ffiEntries.add(ffiEntry)

  var desc = WGPUBindGroupLayoutDescriptor(
    nextInChain: nil,
    label: nil,
    entryCount: csize_t(ffiEntries.len),
    entries: if ffiEntries.len > 0: addr ffiEntries[0] else: nil
  )

  let handle = wgpuDeviceCreateBindGroupLayout(device.raw, addr desc)
  if handle == WGPU_BIND_GROUP_LAYOUT_NULL:
    return err[WgBindGroupLayout](ekLayoutCreationFailed, "wgpuDeviceCreateBindGroupLayout failed")

  ok(WgBindGroupLayout(
    device: device,
    handle: handle,
    entries: @entries
  ))

proc destroy*(layout: WgBindGroupLayout) =
  ## Destroy a bind group layout.
  if layout.handle != WGPU_BIND_GROUP_LAYOUT_NULL:
    wgpuBindGroupLayoutDrop(layout.handle)

proc isValid*(layout: WgBindGroupLayout): bool =
  layout.handle != WGPU_BIND_GROUP_LAYOUT_NULL

proc newPipelineLayout*(device: NwgDevice,
                        bindGroupLayouts: openArray[WgBindGroupLayout]): NwgResult[WgPipelineLayout] =
  ## Create a pipeline layout from bind group layouts.
  var layoutHandles: seq[WGPUBindGroupLayout]
  for layout in bindGroupLayouts:
    layoutHandles.add(layout.handle)

  var desc = WGPUPipelineLayoutDescriptor(
    nextInChain: nil,
    label: nil,
    bindGroupLayoutCount: csize_t(layoutHandles.len),
    bindGroupLayouts: if layoutHandles.len > 0: addr layoutHandles[0] else: nil
  )

  let handle = wgpuDeviceCreatePipelineLayout(device.raw, addr desc)
  if handle == WGPU_PIPELINE_LAYOUT_NULL:
    return err[WgPipelineLayout](ekLayoutCreationFailed, "wgpuDeviceCreatePipelineLayout failed")

  ok(WgPipelineLayout(
    device: device,
    handle: handle,
    bindGroupLayouts: @bindGroupLayouts
  ))

proc destroy*(layout: WgPipelineLayout) =
  ## Destroy a pipeline layout.
  if layout.handle != WGPU_PIPELINE_LAYOUT_NULL:
    wgpuPipelineLayoutDrop(layout.handle)

proc isValid*(layout: WgPipelineLayout): bool =
  layout.handle != WGPU_PIPELINE_LAYOUT_NULL

proc newComputePipeline*(device: NwgDevice, layout: WgPipelineLayout,
                         shader: WgShaderModule): NwgResult[WgComputePipeline] =
  ## Create a compute pipeline.
  var desc = WGPUComputePipelineDescriptor(
    nextInChain: nil,
    label: nil,
    layout: layout.handle,
    compute: WGPUProgrammableStageDescriptor(
      nextInChain: nil,
      module: shader.handle,
      entryPoint: cstring(shader.entryPoint)
    )
  )

  let handle = wgpuDeviceCreateComputePipeline(device.raw, addr desc)
  if handle == WGPU_PIPELINE_NULL:
    return err[WgComputePipeline](ekPipelineCreationFailed, "wgpuDeviceCreateComputePipeline failed")

  ok(WgComputePipeline(
    device: device,
    handle: handle,
    layout: layout,
    shader: shader
  ))

proc destroy*(pipeline: WgComputePipeline) =
  ## Destroy a compute pipeline.
  if pipeline.handle != WGPU_PIPELINE_NULL:
    wgpuComputePipelineDrop(pipeline.handle)

proc isValid*(pipeline: WgComputePipeline): bool =
  pipeline.handle != WGPU_PIPELINE_NULL

proc getBindGroupLayout*(pipeline: WgComputePipeline, groupIndex: uint32): WGPUBindGroupLayout =
  ## Get a bind group layout from the pipeline.
  wgpuComputePipelineGetBindGroupLayout(pipeline.handle, groupIndex)

proc `$`*(layout: WgBindGroupLayout): string =
  "WgBindGroupLayout(entries=" & $layout.entries.len & ")"

proc `$`*(layout: WgPipelineLayout): string =
  "WgPipelineLayout(bindGroupLayouts=" & $layout.bindGroupLayouts.len & ")"

proc `$`*(pipeline: WgComputePipeline): string =
  "WgComputePipeline(entry=" & pipeline.shader.entryPoint & ")"
