## WebGPU (wgpu-native) FFI Bindings
##
## Low-level bindings to wgpu-native API functions.

import types

const
  wgpuLib* = when defined(windows):
    "wgpu_native.dll"
  elif defined(macosx):
    "/opt/homebrew/lib/libwgpu_native.dylib"
  else:
    "libwgpu_native.so"

# Instance
proc wgpuCreateInstance*(descriptor: pointer): WGPUInstance {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuInstanceRelease*(instance: WGPUInstance) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuInstanceDrop*(instance: WGPUInstance) {.inline.} = wgpuInstanceRelease(instance)  ## Alias for backwards compatibility
proc wgpuInstanceRequestAdapter*(instance: WGPUInstance, options: pointer, callback: pointer, userdata: pointer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuInstanceEnumerateAdapters*(instance: WGPUInstance, options: pointer, adapters: ptr WGPUAdapter): csize_t {.cdecl, dynlib: wgpuLib, importc.}

# Adapter
proc wgpuAdapterRelease*(adapter: WGPUAdapter) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuAdapterDrop*(adapter: WGPUAdapter) {.inline.} = wgpuAdapterRelease(adapter)
proc wgpuAdapterRequestDevice*(adapter: WGPUAdapter, descriptor: pointer, callbackInfo: WGPURequestDeviceCallbackInfo): WGPUFuture {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuAdapterGetLimits*(adapter: WGPUAdapter, limits: ptr WGPULimits): WGPUBool {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuAdapterHasFeature*(adapter: WGPUAdapter, feature: WGPUFeatureName): WGPUBool {.cdecl, dynlib: wgpuLib, importc.}

# Device
proc wgpuDeviceRelease*(device: WGPUDevice) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceDrop*(device: WGPUDevice) {.inline.} = wgpuDeviceRelease(device)
proc wgpuDeviceGetQueue*(device: WGPUDevice): WGPUQueue {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceGetLimits*(device: WGPUDevice, limits: ptr WGPULimits): WGPUBool {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateBuffer*(device: WGPUDevice, descriptor: ptr WGPUBufferDescriptor): WGPUBuffer {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateShaderModule*(device: WGPUDevice, descriptor: ptr WGPUShaderModuleDescriptor): WGPUShaderModule {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateBindGroupLayout*(device: WGPUDevice, descriptor: ptr WGPUBindGroupLayoutDescriptor): WGPUBindGroupLayout {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateBindGroup*(device: WGPUDevice, descriptor: ptr WGPUBindGroupDescriptor): WGPUBindGroup {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreatePipelineLayout*(device: WGPUDevice, descriptor: ptr WGPUPipelineLayoutDescriptor): WGPUPipelineLayout {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateComputePipeline*(device: WGPUDevice, descriptor: ptr WGPUComputePipelineDescriptor): WGPUComputePipeline {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateCommandEncoder*(device: WGPUDevice, descriptor: ptr WGPUCommandEncoderDescriptor): WGPUCommandEncoder {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuDeviceCreateQuerySet*(device: WGPUDevice, descriptor: pointer): WGPUQuerySet {.cdecl, dynlib: wgpuLib, importc.}

# Queue
proc wgpuQueueRelease*(queue: WGPUQueue) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQueueDrop*(queue: WGPUQueue) {.inline.} = wgpuQueueRelease(queue)
proc wgpuQueueSubmit*(queue: WGPUQueue, commandCount: csize_t, commands: ptr WGPUCommandBuffer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQueueWriteBuffer*(queue: WGPUQueue, buffer: WGPUBuffer, bufferOffset: uint64, data: pointer, size: csize_t) {.cdecl, dynlib: wgpuLib, importc.}

# Buffer
proc wgpuBufferRelease*(buffer: WGPUBuffer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferDrop*(buffer: WGPUBuffer) {.inline.} = wgpuBufferRelease(buffer)
proc wgpuBufferGetSize*(buffer: WGPUBuffer): uint64 {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferGetMappedRange*(buffer: WGPUBuffer, offset: csize_t, size: csize_t): pointer {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferMapAsync*(buffer: WGPUBuffer, mode: WGPUMapMode, offset: csize_t, size: csize_t, callback: pointer, userdata: pointer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferUnmap*(buffer: WGPUBuffer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBufferDestroy*(buffer: WGPUBuffer) {.cdecl, dynlib: wgpuLib, importc.}

# Shader Module
proc wgpuShaderModuleRelease*(shaderModule: WGPUShaderModule) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuShaderModuleDrop*(shaderModule: WGPUShaderModule) {.inline.} = wgpuShaderModuleRelease(shaderModule)

# Bind Group Layout
proc wgpuBindGroupLayoutRelease*(bindGroupLayout: WGPUBindGroupLayout) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBindGroupLayoutDrop*(bindGroupLayout: WGPUBindGroupLayout) {.inline.} = wgpuBindGroupLayoutRelease(bindGroupLayout)

# Bind Group
proc wgpuBindGroupRelease*(bindGroup: WGPUBindGroup) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuBindGroupDrop*(bindGroup: WGPUBindGroup) {.inline.} = wgpuBindGroupRelease(bindGroup)

# Pipeline Layout
proc wgpuPipelineLayoutRelease*(pipelineLayout: WGPUPipelineLayout) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuPipelineLayoutDrop*(pipelineLayout: WGPUPipelineLayout) {.inline.} = wgpuPipelineLayoutRelease(pipelineLayout)

# Compute Pipeline
proc wgpuComputePipelineRelease*(pipeline: WGPUComputePipeline) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePipelineDrop*(pipeline: WGPUComputePipeline) {.inline.} = wgpuComputePipelineRelease(pipeline)
proc wgpuComputePipelineGetBindGroupLayout*(pipeline: WGPUComputePipeline, groupIndex: uint32): WGPUBindGroupLayout {.cdecl, dynlib: wgpuLib, importc.}

# Command Encoder
proc wgpuCommandEncoderRelease*(encoder: WGPUCommandEncoder) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandEncoderDrop*(encoder: WGPUCommandEncoder) {.inline.} = wgpuCommandEncoderRelease(encoder)
proc wgpuCommandEncoderBeginComputePass*(encoder: WGPUCommandEncoder, descriptor: ptr WGPUComputePassDescriptor): WGPUComputePassEncoder {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandEncoderCopyBufferToBuffer*(encoder: WGPUCommandEncoder, source: WGPUBuffer, sourceOffset: uint64, destination: WGPUBuffer, destinationOffset: uint64, size: uint64) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandEncoderFinish*(encoder: WGPUCommandEncoder, descriptor: ptr WGPUCommandBufferDescriptor): WGPUCommandBuffer {.cdecl, dynlib: wgpuLib, importc.}

# Compute Pass Encoder
proc wgpuComputePassEncoderRelease*(encoder: WGPUComputePassEncoder) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderDrop*(encoder: WGPUComputePassEncoder) {.inline.} = wgpuComputePassEncoderRelease(encoder)
proc wgpuComputePassEncoderSetPipeline*(encoder: WGPUComputePassEncoder, pipeline: WGPUComputePipeline) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderSetBindGroup*(encoder: WGPUComputePassEncoder, groupIndex: uint32, group: WGPUBindGroup, dynamicOffsetCount: csize_t, dynamicOffsets: ptr uint32) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderDispatchWorkgroups*(encoder: WGPUComputePassEncoder, workgroupCountX: uint32, workgroupCountY: uint32, workgroupCountZ: uint32) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderDispatchWorkgroupsIndirect*(encoder: WGPUComputePassEncoder, indirectBuffer: WGPUBuffer, indirectOffset: uint64) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderEnd*(encoder: WGPUComputePassEncoder) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderInsertDebugMarker*(encoder: WGPUComputePassEncoder, markerLabel: cstring) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderPushDebugGroup*(encoder: WGPUComputePassEncoder, groupLabel: cstring) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuComputePassEncoderPopDebugGroup*(encoder: WGPUComputePassEncoder) {.cdecl, dynlib: wgpuLib, importc.}

# Command Buffer
proc wgpuCommandBufferRelease*(commandBuffer: WGPUCommandBuffer) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandBufferDrop*(commandBuffer: WGPUCommandBuffer) {.inline.} = wgpuCommandBufferRelease(commandBuffer)

# Query Set
proc wgpuQuerySetRelease*(querySet: WGPUQuerySet) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQuerySetDrop*(querySet: WGPUQuerySet) {.inline.} = wgpuQuerySetRelease(querySet)
proc wgpuQuerySetGetCount*(querySet: WGPUQuerySet): uint32 {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQuerySetGetType*(querySet: WGPUQuerySet): WGPUQueryType {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuQuerySetDestroy*(querySet: WGPUQuerySet) {.cdecl, dynlib: wgpuLib, importc.}

# Command Encoder - Query operations
proc wgpuCommandEncoderWriteTimestamp*(encoder: WGPUCommandEncoder, querySet: WGPUQuerySet, queryIndex: uint32) {.cdecl, dynlib: wgpuLib, importc.}
proc wgpuCommandEncoderResolveQuerySet*(encoder: WGPUCommandEncoder, querySet: WGPUQuerySet, firstQuery: uint32, queryCount: uint32, destination: WGPUBuffer, destinationOffset: uint64) {.cdecl, dynlib: wgpuLib, importc.}
