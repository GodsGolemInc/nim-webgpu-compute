## WebGPU (wgpu-native) FFI Bindings
##
## Low-level bindings to wgpu-native API functions.

import types

const
  wgpuLib* = when defined(windows):
    "wgpu_native.dll"
  elif defined(macosx):
    "libwgpu_native.dylib"
  else:
    "libwgpu_native.so"

# Instance
proc wgpuCreateInstance*(descriptor: pointer): WGPUInstance {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuInstanceDrop*(instance: WGPUInstance) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuInstanceRequestAdapter*(instance: WGPUInstance, options: pointer, callback: pointer, userdata: pointer) {.cdecl, dynlib: wgpuLib, importc.}

# Adapter
proc wgpuAdapterDrop*(adapter: WGPUAdapter) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuAdapterRequestDevice*(adapter: WGPUAdapter, descriptor: pointer, callback: pointer, userdata: pointer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuAdapterGetLimits*(adapter: WGPUAdapter, limits: ptr WGPULimits): WGPUBool {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuAdapterHasFeature*(adapter: WGPUAdapter, feature: WGPUFeatureName): WGPUBool {.cdecl, dynlib: wgpuLib, importc.}

# Device
proc wgpuDeviceDrop*(device: WGPUDevice) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceGetQueue*(device: WGPUDevice): WGPUQueue {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceGetLimits*(device: WGPUDevice, limits: ptr WGPULimits): WGPUBool {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateBuffer*(device: WGPUDevice, descriptor: pointer): WGPUBuffer {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateShaderModule*(device: WGPUDevice, descriptor: pointer): WGPUShaderModule {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateBindGroupLayout*(device: WGPUDevice, descriptor: pointer): WGPUBindGroupLayout {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateBindGroup*(device: WGPUDevice, descriptor: pointer): WGPUBindGroup {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreatePipelineLayout*(device: WGPUDevice, descriptor: pointer): WGPUPipelineLayout {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateComputePipeline*(device: WGPUDevice, descriptor: pointer): WGPUComputePipeline {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateCommandEncoder*(device: WGPUDevice, descriptor: pointer): WGPUCommandEncoder {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateQuerySet*(device: WGPUDevice, descriptor: pointer): WGPUQuerySet {.cdecl, dynlib: wgpuLib, importc.}

# Queue
proc wgpuQueueDrop*(queue: WGPUQueue) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQueueSubmit*(queue: WGPUQueue, commandCount: csize_t, commands: ptr WGPUCommandBuffer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQueueWriteBuffer*(queue: WGPUQueue, buffer: WGPUBuffer, bufferOffset: uint64, data: pointer, size: csize_t) {.cdecl, dynlib: wgpuLib, importc.}

# Buffer
proc wgpuBufferDrop*(buffer: WGPUBuffer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferGetSize*(buffer: WGPUBuffer): uint64 {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferGetMappedRange*(buffer: WGPUBuffer, offset: csize_t, size: csize_t): pointer {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferMapAsync*(buffer: WGPUBuffer, mode: WGPUMapMode, offset: csize_t, size: csize_t, callback: pointer, userdata: pointer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferUnmap*(buffer: WGPUBuffer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferDestroy*(buffer: WGPUBuffer) {.cdecl, dynlib: wgpuLib, importc.}

# Shader Module
proc wgpuShaderModuleDrop*(shaderModule: WGPUShaderModule) {.cdecl, dynlib: wgpuLib, importc.}

# Bind Group Layout
proc wgpuBindGroupLayoutDrop*(bindGroupLayout: WGPUBindGroupLayout) {.cdecl, dynlib: wgpuLib, importc.}

# Bind Group
proc wgpuBindGroupDrop*(bindGroup: WGPUBindGroup) {.cdecl, dynlib: wgpuLib, importc.}

# Pipeline Layout
proc wgpuPipelineLayoutDrop*(pipelineLayout: WGPUPipelineLayout) {.cdecl, dynlib: wgpuLib, importc.}

# Compute Pipeline
proc wgpuComputePipelineDrop*(pipeline: WGPUComputePipeline) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePipelineGetBindGroupLayout*(pipeline: WGPUComputePipeline, groupIndex: uint32): WGPUBindGroupLayout {.cdecl, dynlib: wgpuLib, importc.}

# Command Encoder
proc wgpuCommandEncoderDrop*(encoder: WGPUCommandEncoder) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandEncoderBeginComputePass*(encoder: WGPUCommandEncoder, descriptor: pointer): WGPUComputePassEncoder {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandEncoderCopyBufferToBuffer*(encoder: WGPUCommandEncoder, source: WGPUBuffer, sourceOffset: uint64, destination: WGPUBuffer, destinationOffset: uint64, size: uint64) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandEncoderFinish*(encoder: WGPUCommandEncoder, descriptor: pointer): WGPUCommandBuffer {.cdecl, dynlib: wgpuLib, importc.}

# Compute Pass Encoder
proc wgpuComputePassEncoderDrop*(encoder: WGPUComputePassEncoder) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderSetPipeline*(encoder: WGPUComputePassEncoder, pipeline: WGPUComputePipeline) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderSetBindGroup*(encoder: WGPUComputePassEncoder, groupIndex: uint32, group: WGPUBindGroup, dynamicOffsetCount: csize_t, dynamicOffsets: ptr uint32) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderDispatchWorkgroups*(encoder: WGPUComputePassEncoder, workgroupCountX: uint32, workgroupCountY: uint32, workgroupCountZ: uint32) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderDispatchWorkgroupsIndirect*(encoder: WGPUComputePassEncoder, indirectBuffer: WGPUBuffer, indirectOffset: uint64) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderEnd*(encoder: WGPUComputePassEncoder) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderInsertDebugMarker*(encoder: WGPUComputePassEncoder, markerLabel: cstring) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderPushDebugGroup*(encoder: WGPUComputePassEncoder, groupLabel: cstring) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderPopDebugGroup*(encoder: WGPUComputePassEncoder) {.cdecl, dynlib: wgpuLib, importc.}

# Command Buffer
proc wgpuCommandBufferDrop*(commandBuffer: WGPUCommandBuffer) {.cdecl, dynlib: wgpuLib, importc.}

# Query Set
proc wgpuQuerySetDrop*(querySet: WGPUQuerySet) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQuerySetGetCount*(querySet: WGPUQuerySet): uint32 {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQuerySetGetType*(querySet: WGPUQuerySet): WGPUQueryType {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQuerySetDestroy*(querySet: WGPUQuerySet) {.cdecl, dynlib: wgpuLib, importc.}

# Command Encoder - Query operations
proc wgpuCommandEncoderWriteTimestamp*(encoder: WGPUCommandEncoder, querySet: WGPUQuerySet, queryIndex: uint32) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandEncoderResolveQuerySet*(encoder: WGPUCommandEncoder, querySet: WGPUQuerySet, firstQuery: uint32, queryCount: uint32, destination: WGPUBuffer, destinationOffset: uint64) {.cdecl, dynlib: wgpuLib, importc.}
