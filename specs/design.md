# nim-webgpu-compute Design Specification

## Overview

WebGPU compute backend for Nim ML framework. Provides portable GPU compute using WebGPU API with WGSL shaders. Can run natively via wgpu-native or Dawn, and in browsers via WebAssembly.

## Architecture

```
┌─────────────────────────────────────────────┐
│            High-Level API                    │
│  WgDevice / WgBuffer / WgPipeline           │
│  WgCommandEncoder / WgQueue                 │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│           Mid-Level Wrappers                 │
│  Result types, Resource management          │
│  Async handling, Error mapping              │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│              WebGPU API FFI                  │
│  wgpu-native (libwgpu.so/dll/dylib)         │
└───────────────────┬─────────────────────────┘
                    │
┌───────────────────▼─────────────────────────┐
│           Native Backend                     │
│  Vulkan / Metal / DX12 / DX11              │
└─────────────────────────────────────────────┘
```

## Key Design Decisions

1. **Native-first**: Use wgpu-native for native applications
2. **WGSL shaders**: Native WebGPU shader language
3. **Async API**: WebGPU's async model via callbacks/futures
4. **Portability**: Same code runs on any GPU backend
5. **Browser compatible**: Same API works in WASM

## Core Types

### Instance & Adapter

```nim
type
  WgInstance* = ref object
    handle*: WGPUInstance
    valid*: bool

  WgAdapter* = ref object
    handle*: WGPUAdapter
    instance*: WgInstance
    info*: WgAdapterInfo
    limits*: WgLimits
    features*: set[WgFeature]
    valid*: bool

  WgAdapterInfo* = object
    vendorId*: uint32
    deviceId*: uint32
    name*: string
    driverDescription*: string
    adapterType*: WgAdapterType
    backendType*: WgBackendType

  WgAdapterType* = enum
    watDiscreteGpu
    watIntegratedGpu
    watCpu
    watUnknown

  WgBackendType* = enum
    wbtVulkan
    wbtMetal
    wbtDX12
    wbtDX11
    wbtGL
    wbtNull

  WgLimits* = object
    maxBindGroups*: uint32
    maxBindGroupsPlusVertexBuffers*: uint32
    maxBindingsPerBindGroup*: uint32
    maxUniformBufferBindingSize*: uint32
    maxStorageBufferBindingSize*: uint32
    maxBufferSize*: uint64
    maxComputeWorkgroupStorageSize*: uint32
    maxComputeInvocationsPerWorkgroup*: uint32
    maxComputeWorkgroupSizeX*: uint32
    maxComputeWorkgroupSizeY*: uint32
    maxComputeWorkgroupSizeZ*: uint32
    maxComputeWorkgroupsPerDimension*: uint32

  WgFeature* = enum
    wfTimestampQuery
    wfPipelineStatisticsQuery
    wfShaderFloat16
    wfFloat32Filterable
```

### Device & Queue

```nim
type
  WgDevice* = ref object
    handle*: WGPUDevice
    adapter*: WgAdapter
    queue*: WgQueue
    limits*: WgLimits
    features*: set[WgFeature]
    valid*: bool

  WgQueue* = ref object
    handle*: WGPUQueue
    device*: WgDevice
```

### Buffers

```nim
type
  WgBuffer* = ref object
    handle*: WGPUBuffer
    device*: WgDevice
    sizeBytes*: int
    usage*: set[WgBufferUsage]
    mappedAtCreation*: bool
    valid*: bool

  WgBufferUsage* = enum
    wbuMapRead           # Can be mapped for reading
    wbuMapWrite          # Can be mapped for writing
    wbuCopySrc           # Copy source
    wbuCopyDst           # Copy destination
    wbuIndex             # Index buffer
    wbuVertex            # Vertex buffer
    wbuUniform           # Uniform buffer
    wbuStorage           # Storage buffer
    wbuIndirect          # Indirect command buffer
    wbuQueryResolve      # Query resolve destination

  WgMapMode* = enum
    wmmRead
    wmmWrite
```

### Compute Pipeline

```nim
type
  WgShaderModule* = ref object
    handle*: WGPUShaderModule
    device*: WgDevice
    wgslCode*: string
    valid*: bool

  WgBindGroupLayout* = ref object
    handle*: WGPUBindGroupLayout
    device*: WgDevice
    entries*: seq[WgBindGroupLayoutEntry]
    valid*: bool

  WgBindGroupLayoutEntry* = object
    binding*: uint32
    visibility*: set[WgShaderStage]
    entryType*: WgBindingType
    # Buffer specific
    bufferType*: WgBufferBindingType
    hasDynamicOffset*: bool
    minBindingSize*: uint64

  WgShaderStage* = enum
    wssVertex
    wssFragment
    wssCompute

  WgBindingType* = enum
    wbtBuffer
    wbtSampler
    wbtTexture
    wbtStorageTexture

  WgBufferBindingType* = enum
    wbbtUniform
    wbbtStorage
    wbbtReadOnlyStorage

  WgPipelineLayout* = ref object
    handle*: WGPUPipelineLayout
    device*: WgDevice
    bindGroupLayouts*: seq[WgBindGroupLayout]
    valid*: bool

  WgComputePipeline* = ref object
    handle*: WGPUComputePipeline
    device*: WgDevice
    layout*: WgPipelineLayout
    valid*: bool
```

### Bind Groups

```nim
type
  WgBindGroup* = ref object
    handle*: WGPUBindGroup
    device*: WgDevice
    layout*: WgBindGroupLayout
    valid*: bool

  WgBindGroupEntry* = object
    binding*: uint32
    buffer*: WgBuffer
    offset*: uint64
    size*: uint64
```

### Command Encoding

```nim
type
  WgCommandEncoder* = ref object
    handle*: WGPUCommandEncoder
    device*: WgDevice
    valid*: bool

  WgComputePassEncoder* = ref object
    handle*: WGPUComputePassEncoder
    encoder*: WgCommandEncoder
    valid*: bool

  WgCommandBuffer* = ref object
    handle*: WGPUCommandBuffer
    device*: WgDevice
    valid*: bool

  WgQuerySet* = ref object
    handle*: WGPUQuerySet
    device*: WgDevice
    queryType*: WgQueryType
    count*: uint32
    valid*: bool

  WgQueryType* = enum
    wqtOcclusion
    wqtTimestamp
```

## API Design

### Instance & Adapter

```nim
# Instance
proc newWgInstance*(backends: set[WgBackendType] = {}): NwgResult[WgInstance]
proc destroy*(inst: WgInstance)

# Adapter request (async)
proc requestAdapter*(inst: WgInstance,
                     powerPreference: WgPowerPreference = wppHighPerformance,
                     forceFallbackAdapter: bool = false): Future[NwgResult[WgAdapter]]

# Sync version for convenience
proc requestAdapterSync*(inst: WgInstance,
                         powerPreference: WgPowerPreference = wppHighPerformance): NwgResult[WgAdapter]

type
  WgPowerPreference* = enum
    wppLowPower
    wppHighPerformance
```

### Device

```nim
# Device request (async)
proc requestDevice*(adapter: WgAdapter,
                    requiredFeatures: set[WgFeature] = {},
                    requiredLimits: WgLimits = WgLimits()): Future[NwgResult[WgDevice]]

# Sync version
proc requestDeviceSync*(adapter: WgAdapter,
                        requiredFeatures: set[WgFeature] = {}): NwgResult[WgDevice]

proc destroy*(dev: WgDevice)

# Error callback
proc setUncapturedErrorCallback*(dev: WgDevice,
                                  callback: proc(errType: WgErrorType, msg: string))

# Device lost callback
proc setDeviceLostCallback*(dev: WgDevice,
                            callback: proc(reason: WgDeviceLostReason, msg: string))
```

### Buffer Operations

```nim
# Buffer creation
proc newBuffer*(dev: WgDevice, size: int,
                usage: set[WgBufferUsage],
                mappedAtCreation: bool = false,
                label: string = ""): NwgResult[WgBuffer]
proc destroy*(buf: WgBuffer)

# Buffer mapping (async)
proc mapAsync*(buf: WgBuffer, mode: WgMapMode,
               offset: int = 0, size: int = -1): Future[NwgResult[void]]
proc getMappedRange*(buf: WgBuffer, offset: int = 0,
                     size: int = -1): NwgResult[pointer]
proc unmap*(buf: WgBuffer)

# Immediate write (via queue)
proc writeBuffer*(queue: WgQueue, buf: WgBuffer,
                  offset: int, data: pointer, size: int)
proc writeBuffer*[T](queue: WgQueue, buf: WgBuffer,
                     offset: int, data: openArray[T])
```

### Shader & Pipeline

```nim
# Shader module
proc newShaderModule*(dev: WgDevice, wgslCode: string,
                      label: string = ""): NwgResult[WgShaderModule]
proc destroy*(shader: WgShaderModule)

# Bind group layout
proc newBindGroupLayout*(dev: WgDevice,
                         entries: seq[WgBindGroupLayoutEntry],
                         label: string = ""): NwgResult[WgBindGroupLayout]
proc destroy*(layout: WgBindGroupLayout)

# Pipeline layout
proc newPipelineLayout*(dev: WgDevice,
                        bindGroupLayouts: seq[WgBindGroupLayout],
                        label: string = ""): NwgResult[WgPipelineLayout]
proc destroy*(layout: WgPipelineLayout)

# Compute pipeline (async)
proc createComputePipeline*(dev: WgDevice, shader: WgShaderModule,
                            entryPoint: string,
                            layout: WgPipelineLayout = nil,
                            constants: seq[tuple[key: string, value: float]] = @[]): Future[NwgResult[WgComputePipeline]]

# Sync version
proc createComputePipelineSync*(dev: WgDevice, shader: WgShaderModule,
                                entryPoint: string,
                                layout: WgPipelineLayout = nil): NwgResult[WgComputePipeline]
proc destroy*(pipeline: WgComputePipeline)
```

### Bind Groups

```nim
proc newBindGroup*(dev: WgDevice, layout: WgBindGroupLayout,
                   entries: seq[WgBindGroupEntry],
                   label: string = ""): NwgResult[WgBindGroup]
proc destroy*(bg: WgBindGroup)
```

### Command Encoding

```nim
# Command encoder
proc newCommandEncoder*(dev: WgDevice,
                        label: string = ""): NwgResult[WgCommandEncoder]
proc finish*(enc: WgCommandEncoder,
             label: string = ""): NwgResult[WgCommandBuffer]

# Compute pass
proc beginComputePass*(enc: WgCommandEncoder,
                       timestampWrites: WgComputePassTimestampWrites = nil): NwgResult[WgComputePassEncoder]
proc endPass*(pass: WgComputePassEncoder)
proc setPipeline*(pass: WgComputePassEncoder, pipeline: WgComputePipeline)
proc setBindGroup*(pass: WgComputePassEncoder, index: uint32,
                   bindGroup: WgBindGroup,
                   dynamicOffsets: seq[uint32] = @[])
proc dispatchWorkgroups*(pass: WgComputePassEncoder,
                         countX: uint32, countY: uint32 = 1, countZ: uint32 = 1)
proc dispatchWorkgroupsIndirect*(pass: WgComputePassEncoder,
                                 indirectBuffer: WgBuffer, offset: uint64)

# Buffer copy commands
proc copyBufferToBuffer*(enc: WgCommandEncoder,
                         src: WgBuffer, srcOffset: uint64,
                         dst: WgBuffer, dstOffset: uint64,
                         size: uint64)
proc clearBuffer*(enc: WgCommandEncoder, buffer: WgBuffer,
                  offset: uint64 = 0, size: uint64 = high(uint64))

# Query
proc writeTimestamp*(enc: WgCommandEncoder, querySet: WgQuerySet,
                     queryIndex: uint32)
proc resolveQuerySet*(enc: WgCommandEncoder, querySet: WgQuerySet,
                      firstQuery, queryCount: uint32,
                      destination: WgBuffer, destinationOffset: uint64)
```

### Queue Submission

```nim
proc submit*(queue: WgQueue, commands: seq[WgCommandBuffer])
proc submit*(queue: WgQueue, command: WgCommandBuffer)

# Work done callback (async)
proc onSubmittedWorkDone*(queue: WgQueue): Future[void]

# Sync version (poll until done)
proc waitSubmittedWorkDone*(queue: WgQueue, timeoutNs: uint64 = high(uint64)): bool
```

### Query & Timing

```nim
proc newQuerySet*(dev: WgDevice, queryType: WgQueryType,
                  count: uint32, label: string = ""): NwgResult[WgQuerySet]
proc destroy*(qs: WgQuerySet)

# Read results (requires mapping the result buffer)
proc readTimestamps*(buf: WgBuffer, offset: int,
                     count: int): NwgResult[seq[uint64]]

# Convert to time
proc getTimestampPeriod*(adapter: WgAdapter): float  # nanoseconds per tick
```

## FFI Bindings Required

### wgpu-native (libwgpu)

```nim
# Instance
proc wgpuCreateInstance*(descriptor: ptr WGPUInstanceDescriptor): WGPUInstance
proc wgpuInstanceRelease*(instance: WGPUInstance)

# Adapter
proc wgpuInstanceRequestAdapter*(instance: WGPUInstance,
                                  options: ptr WGPURequestAdapterOptions,
                                  callback: WGPUInstanceRequestAdapterCallback,
                                  userdata: pointer)
proc wgpuAdapterRelease*(adapter: WGPUAdapter)
proc wgpuAdapterGetProperties*(adapter: WGPUAdapter,
                                properties: ptr WGPUAdapterProperties)
proc wgpuAdapterGetLimits*(adapter: WGPUAdapter,
                            limits: ptr WGPUSupportedLimits): WGPUBool
proc wgpuAdapterHasFeature*(adapter: WGPUAdapter,
                            feature: WGPUFeatureName): WGPUBool

# Device
proc wgpuAdapterRequestDevice*(adapter: WGPUAdapter,
                                descriptor: ptr WGPUDeviceDescriptor,
                                callback: WGPUAdapterRequestDeviceCallback,
                                userdata: pointer)
proc wgpuDeviceRelease*(device: WGPUDevice)
proc wgpuDeviceGetQueue*(device: WGPUDevice): WGPUQueue
proc wgpuDeviceGetLimits*(device: WGPUDevice,
                          limits: ptr WGPUSupportedLimits): WGPUBool
proc wgpuDevicePoll*(device: WGPUDevice, wait: WGPUBool,
                     wrappedSubmissionIndex: ptr WGPUWrappedSubmissionIndex): WGPUBool

# Buffer
proc wgpuDeviceCreateBuffer*(device: WGPUDevice,
                              descriptor: ptr WGPUBufferDescriptor): WGPUBuffer
proc wgpuBufferRelease*(buffer: WGPUBuffer)
proc wgpuBufferMapAsync*(buffer: WGPUBuffer, mode: WGPUMapModeFlags,
                         offset, size: csize_t,
                         callback: WGPUBufferMapAsyncCallback,
                         userdata: pointer)
proc wgpuBufferGetMappedRange*(buffer: WGPUBuffer,
                                offset, size: csize_t): pointer
proc wgpuBufferUnmap*(buffer: WGPUBuffer)
proc wgpuQueueWriteBuffer*(queue: WGPUQueue, buffer: WGPUBuffer,
                           bufferOffset: uint64, data: pointer,
                           size: csize_t)

# Shader module
proc wgpuDeviceCreateShaderModule*(device: WGPUDevice,
                                    descriptor: ptr WGPUShaderModuleDescriptor): WGPUShaderModule
proc wgpuShaderModuleRelease*(shaderModule: WGPUShaderModule)

# Bind group layout
proc wgpuDeviceCreateBindGroupLayout*(device: WGPUDevice,
                                       descriptor: ptr WGPUBindGroupLayoutDescriptor): WGPUBindGroupLayout
proc wgpuBindGroupLayoutRelease*(bindGroupLayout: WGPUBindGroupLayout)

# Pipeline layout
proc wgpuDeviceCreatePipelineLayout*(device: WGPUDevice,
                                      descriptor: ptr WGPUPipelineLayoutDescriptor): WGPUPipelineLayout
proc wgpuPipelineLayoutRelease*(pipelineLayout: WGPUPipelineLayout)

# Compute pipeline
proc wgpuDeviceCreateComputePipeline*(device: WGPUDevice,
                                       descriptor: ptr WGPUComputePipelineDescriptor): WGPUComputePipeline
proc wgpuDeviceCreateComputePipelineAsync*(device: WGPUDevice,
                                            descriptor: ptr WGPUComputePipelineDescriptor,
                                            callback: WGPUDeviceCreateComputePipelineAsyncCallback,
                                            userdata: pointer)
proc wgpuComputePipelineRelease*(computePipeline: WGPUComputePipeline)

# Bind group
proc wgpuDeviceCreateBindGroup*(device: WGPUDevice,
                                 descriptor: ptr WGPUBindGroupDescriptor): WGPUBindGroup
proc wgpuBindGroupRelease*(bindGroup: WGPUBindGroup)

# Command encoder
proc wgpuDeviceCreateCommandEncoder*(device: WGPUDevice,
                                      descriptor: ptr WGPUCommandEncoderDescriptor): WGPUCommandEncoder
proc wgpuCommandEncoderFinish*(encoder: WGPUCommandEncoder,
                                descriptor: ptr WGPUCommandBufferDescriptor): WGPUCommandBuffer
proc wgpuCommandEncoderRelease*(encoder: WGPUCommandEncoder)
proc wgpuCommandBufferRelease*(commandBuffer: WGPUCommandBuffer)

# Compute pass
proc wgpuCommandEncoderBeginComputePass*(encoder: WGPUCommandEncoder,
                                          descriptor: ptr WGPUComputePassDescriptor): WGPUComputePassEncoder
proc wgpuComputePassEncoderEnd*(encoder: WGPUComputePassEncoder)
proc wgpuComputePassEncoderRelease*(encoder: WGPUComputePassEncoder)
proc wgpuComputePassEncoderSetPipeline*(encoder: WGPUComputePassEncoder,
                                        pipeline: WGPUComputePipeline)
proc wgpuComputePassEncoderSetBindGroup*(encoder: WGPUComputePassEncoder,
                                          groupIndex: uint32, group: WGPUBindGroup,
                                          dynamicOffsetCount: csize_t,
                                          dynamicOffsets: ptr uint32)
proc wgpuComputePassEncoderDispatchWorkgroups*(encoder: WGPUComputePassEncoder,
                                                workgroupCountX, workgroupCountY,
                                                workgroupCountZ: uint32)

# Queue
proc wgpuQueueSubmit*(queue: WGPUQueue, commandCount: csize_t,
                      commands: ptr WGPUCommandBuffer)
proc wgpuQueueOnSubmittedWorkDone*(queue: WGPUQueue,
                                    callback: WGPUQueueOnSubmittedWorkDoneCallback,
                                    userdata: pointer)
```

## Error Handling

```nim
type
  NwgErrorKind* = enum
    # Initialization
    ekInstanceCreationFailed
    ekAdapterNotFound
    ekDeviceCreationFailed
    # Resources
    ekOutOfMemory
    ekBufferCreationFailed
    ekShaderCompilationFailed
    ekPipelineCreationFailed
    # Mapping
    ekBufferMapFailed
    ekBufferNotMapped
    # Execution
    ekValidationError
    ekDeviceLost
    # General
    ekUnknown

  NwgError* = object
    kind*: NwgErrorKind
    message*: string

  NwgResult*[T] = object
    case isOk*: bool
    of true:
      value*: T
    of false:
      error*: NwgError
```

## WGSL Shader Example

```wgsl
// Simple vector addition compute shader
@group(0) @binding(0) var<storage, read> inputA: array<f32>;
@group(0) @binding(1) var<storage, read> inputB: array<f32>;
@group(0) @binding(2) var<storage, read_write> output: array<f32>;

@compute @workgroup_size(256)
fn main(@builtin(global_invocation_id) global_id: vec3<u32>) {
    let idx = global_id.x;
    output[idx] = inputA[idx] + inputB[idx];
}
```

## File Structure

```
nim-webgpu-compute/
├── src/nim_webgpu_compute/
│   ├── nim_webgpu_compute.nim  # Main entry, re-exports
│   ├── ffi/
│   │   ├── wgpu.nim            # wgpu-native bindings
│   │   └── types.nim           # WGPU types
│   ├── instance.nim            # WgInstance
│   ├── adapter.nim             # WgAdapter
│   ├── device.nim              # WgDevice, WgQueue
│   ├── buffer.nim              # WgBuffer
│   ├── shader.nim              # WgShaderModule
│   ├── pipeline.nim            # WgComputePipeline, layouts
│   ├── bindgroup.nim           # WgBindGroup
│   ├── command.nim             # WgCommandEncoder, passes
│   ├── query.nim               # WgQuerySet
│   ├── errors.nim              # Error types
│   └── utils.nim               # Utilities
├── tests/
│   ├── test_all.nim
│   ├── test_instance.nim
│   ├── test_device.nim
│   ├── test_buffer.nim
│   ├── test_pipeline.nim
│   └── test_compute.nim
├── specs/
│   ├── design.md               # This file
│   ├── tasks.md                # Implementation tasks
│   └── ffi.md                  # FFI details
└── nim_webgpu_compute.nimble
```

## Dependencies

- wgpu-native 0.19+ (native)
- Or: Browser WebGPU (WASM target)

## Platform Support

- Linux, Windows, macOS (via wgpu-native)
- Web browsers (via WebAssembly)
- Any GPU supported by Vulkan/Metal/DX12/DX11
