# nim-webgpu-compute Implementation Tasks

## Version Strategy

- `v0.0.x`: Development versions (incremental feature additions)
- `v0.1.0`: Production-ready release

## v0.0.1 - FFI Types & Error Handling

### Tasks

- [ ] Create `src/nim_webgpu_compute/ffi/types.nim`
  - [ ] Define `WGPUInstance`, `WGPUAdapter`, `WGPUDevice` handles
  - [ ] Define `WGPUQueue` handle
  - [ ] Define `WGPUBuffer` handle
  - [ ] Define `WGPUShaderModule` handle
  - [ ] Define `WGPUBindGroupLayout`, `WGPUBindGroup` handles
  - [ ] Define `WGPUPipelineLayout`, `WGPUComputePipeline` handles
  - [ ] Define `WGPUCommandEncoder`, `WGPUComputePassEncoder` handles
  - [ ] Define `WGPUCommandBuffer` handle
  - [ ] Define `WGPUQuerySet` handle
  - [ ] Define `WGPUBool` as uint32
  - [ ] Define all callback types
  - [ ] Define all descriptor structures
  - [ ] Define `WGPUBufferUsage`, `WGPUMapMode` flags
  - [ ] Define `WGPUShaderStage` flags
  - [ ] Define `WGPUBufferBindingType`, `WGPUTextureFormat` enums

- [ ] Create `src/nim_webgpu_compute/errors.nim`
  - [ ] Define `NwgErrorKind` enum
  - [ ] Define `NwgError` object
  - [ ] Define `NwgResult[T]` Result type
  - [ ] Define `WgErrorType`, `WgDeviceLostReason` enums
  - [ ] Implement error handling utilities

- [ ] Create `tests/test_types.nim`
- [ ] Create `src/nim_webgpu_compute.nim` (main entry)

### Acceptance Criteria

- All types compile without errors
- Error handling works correctly

---

## v0.0.2 - FFI Bindings (Instance & Adapter)

### Tasks

- [ ] Create `src/nim_webgpu_compute/ffi/wgpu.nim`
  - [ ] Bind `wgpuCreateInstance`
  - [ ] Bind `wgpuInstanceRelease`
  - [ ] Bind `wgpuInstanceRequestAdapter`
  - [ ] Bind `wgpuAdapterRelease`
  - [ ] Bind `wgpuAdapterGetProperties`
  - [ ] Bind `wgpuAdapterGetLimits`
  - [ ] Bind `wgpuAdapterHasFeature`
  - [ ] Bind `wgpuAdapterEnumerateFeatures`

- [ ] Create `src/nim_webgpu_compute/instance.nim`
  - [ ] Define `WgInstance` ref object
  - [ ] Implement `newWgInstance(backends)`
  - [ ] Implement `destroy(instance)`

- [ ] Create `src/nim_webgpu_compute/adapter.nim`
  - [ ] Define `WgAdapter` ref object
  - [ ] Define `WgAdapterInfo` object
  - [ ] Define `WgLimits` object
  - [ ] Define `WgFeature` enum
  - [ ] Define `WgAdapterType`, `WgBackendType` enums
  - [ ] Define `WgPowerPreference` enum
  - [ ] Implement `requestAdapter` (async with callback)
  - [ ] Implement `requestAdapterSync`

- [ ] Create `tests/test_instance.nim`
- [ ] Create `tests/test_adapter.nim`

### Acceptance Criteria

- Instance creation works
- Adapter request works (async and sync)
- Properties and limits queried correctly

---

## v0.0.3 - Device & Queue

### Tasks

- [ ] Add to `ffi/wgpu.nim`
  - [ ] Bind `wgpuAdapterRequestDevice`
  - [ ] Bind `wgpuDeviceRelease`
  - [ ] Bind `wgpuDeviceGetQueue`
  - [ ] Bind `wgpuDeviceGetLimits`
  - [ ] Bind `wgpuDeviceHasFeature`
  - [ ] Bind `wgpuDevicePoll`
  - [ ] Bind `wgpuDeviceSetUncapturedErrorCallback`
  - [ ] Bind `wgpuDeviceSetDeviceLostCallback`

- [ ] Create `src/nim_webgpu_compute/device.nim`
  - [ ] Define `WgDevice` ref object
  - [ ] Define `WgQueue` ref object
  - [ ] Implement `requestDevice` (async)
  - [ ] Implement `requestDeviceSync`
  - [ ] Implement `destroy(device)`
  - [ ] Implement error callbacks

- [ ] Create `tests/test_device.nim`

### Acceptance Criteria

- Device creation works
- Queue obtained correctly
- Error callbacks work

---

## v0.0.4 - Buffer Management

### Tasks

- [ ] Add to `ffi/wgpu.nim`
  - [ ] Bind `wgpuDeviceCreateBuffer`
  - [ ] Bind `wgpuBufferRelease`
  - [ ] Bind `wgpuBufferMapAsync`
  - [ ] Bind `wgpuBufferGetMappedRange`
  - [ ] Bind `wgpuBufferUnmap`
  - [ ] Bind `wgpuBufferGetSize`
  - [ ] Bind `wgpuBufferGetUsage`
  - [ ] Bind `wgpuQueueWriteBuffer`

- [ ] Create `src/nim_webgpu_compute/buffer.nim`
  - [ ] Define `WgBuffer` ref object
  - [ ] Define `WgBufferUsage` enum
  - [ ] Define `WgMapMode` enum
  - [ ] Implement `newBuffer(dev, size, usage, mappedAtCreation)`
  - [ ] Implement `destroy(buffer)`
  - [ ] Implement `mapAsync` (with callback/future)
  - [ ] Implement `getMappedRange`, `unmap`
  - [ ] Implement `writeBuffer` (queue method)

- [ ] Create `tests/test_buffer.nim`

### Acceptance Criteria

- Buffer creation works
- Mapping works (async)
- Queue writes work

---

## v0.0.5 - Shader & Pipeline

### Tasks

- [ ] Add to `ffi/wgpu.nim`
  - [ ] Bind `wgpuDeviceCreateShaderModule`
  - [ ] Bind `wgpuShaderModuleRelease`
  - [ ] Bind `wgpuDeviceCreateBindGroupLayout`
  - [ ] Bind `wgpuBindGroupLayoutRelease`
  - [ ] Bind `wgpuDeviceCreatePipelineLayout`
  - [ ] Bind `wgpuPipelineLayoutRelease`
  - [ ] Bind `wgpuDeviceCreateComputePipeline`
  - [ ] Bind `wgpuDeviceCreateComputePipelineAsync`
  - [ ] Bind `wgpuComputePipelineRelease`
  - [ ] Bind `wgpuComputePipelineGetBindGroupLayout`

- [ ] Create `src/nim_webgpu_compute/shader.nim`
  - [ ] Define `WgShaderModule` ref object
  - [ ] Implement `newShaderModule(dev, wgslCode)`
  - [ ] Implement `destroy(shader)`

- [ ] Create `src/nim_webgpu_compute/pipeline.nim`
  - [ ] Define `WgBindGroupLayout` ref object
  - [ ] Define `WgBindGroupLayoutEntry` object
  - [ ] Define `WgPipelineLayout` ref object
  - [ ] Define `WgComputePipeline` ref object
  - [ ] Define `WgShaderStage`, `WgBindingType`, `WgBufferBindingType`
  - [ ] Implement layout and pipeline creation (async and sync)

- [ ] Create `tests/test_shader.nim`
- [ ] Create `tests/test_pipeline.nim`

### Acceptance Criteria

- WGSL shaders compile
- Layouts create correctly
- Compute pipelines work

---

## v0.0.6 - Bind Groups

### Tasks

- [ ] Add to `ffi/wgpu.nim`
  - [ ] Bind `wgpuDeviceCreateBindGroup`
  - [ ] Bind `wgpuBindGroupRelease`

- [ ] Create `src/nim_webgpu_compute/bindgroup.nim`
  - [ ] Define `WgBindGroup` ref object
  - [ ] Define `WgBindGroupEntry` object
  - [ ] Implement `newBindGroup(dev, layout, entries)`
  - [ ] Implement `destroy(bindGroup)`

- [ ] Create `tests/test_bindgroup.nim`

### Acceptance Criteria

- Bind groups create correctly
- Buffer bindings work

---

## v0.0.7 - Command Encoding

### Tasks

- [ ] Add to `ffi/wgpu.nim`
  - [ ] Bind `wgpuDeviceCreateCommandEncoder`
  - [ ] Bind `wgpuCommandEncoderFinish`
  - [ ] Bind `wgpuCommandEncoderRelease`
  - [ ] Bind `wgpuCommandBufferRelease`
  - [ ] Bind `wgpuCommandEncoderBeginComputePass`
  - [ ] Bind `wgpuComputePassEncoderEnd`
  - [ ] Bind `wgpuComputePassEncoderRelease`
  - [ ] Bind `wgpuComputePassEncoderSetPipeline`
  - [ ] Bind `wgpuComputePassEncoderSetBindGroup`
  - [ ] Bind `wgpuComputePassEncoderDispatchWorkgroups`
  - [ ] Bind `wgpuComputePassEncoderDispatchWorkgroupsIndirect`
  - [ ] Bind `wgpuCommandEncoderCopyBufferToBuffer`
  - [ ] Bind `wgpuCommandEncoderClearBuffer`

- [ ] Create `src/nim_webgpu_compute/command.nim`
  - [ ] Define `WgCommandEncoder` ref object
  - [ ] Define `WgComputePassEncoder` ref object
  - [ ] Define `WgCommandBuffer` ref object
  - [ ] Implement encoder creation and finish
  - [ ] Implement compute pass operations
  - [ ] Implement buffer copy/clear

- [ ] Create `tests/test_command.nim`

### Acceptance Criteria

- Command encoding works
- Compute passes work
- Dispatch works

---

## v0.0.8 - Queue Submission & Synchronization

### Tasks

- [ ] Add to `ffi/wgpu.nim`
  - [ ] Bind `wgpuQueueSubmit`
  - [ ] Bind `wgpuQueueOnSubmittedWorkDone`
  - [ ] Bind `wgpuDeviceCreateQuerySet`
  - [ ] Bind `wgpuQuerySetRelease`
  - [ ] Bind `wgpuCommandEncoderWriteTimestamp`
  - [ ] Bind `wgpuCommandEncoderResolveQuerySet`

- [ ] Add queue submission to device.nim
  - [ ] Implement `submit(queue, commands)`
  - [ ] Implement `onSubmittedWorkDone` (async)
  - [ ] Implement `waitSubmittedWorkDone` (sync poll)

- [ ] Create `src/nim_webgpu_compute/query.nim`
  - [ ] Define `WgQuerySet` ref object
  - [ ] Define `WgQueryType` enum
  - [ ] Implement query set creation
  - [ ] Implement timestamp resolution

- [ ] Create `tests/test_submission.nim`
- [ ] Create `tests/test_query.nim`

### Acceptance Criteria

- Queue submission works
- Work-done callbacks work
- Timestamps work

---

## v0.0.9 - Integration Tests & Polish

### Tasks

- [ ] Create `tests/test_all.nim`
- [ ] Create integration tests
  - [ ] Vector addition with WGSL
  - [ ] Matrix multiplication
  - [ ] Async buffer mapping workflow

- [ ] Implement helper utilities
- [ ] Documentation
- [ ] Performance benchmarks

### Acceptance Criteria

- All tests pass with 100% coverage

---

## v0.1.0 - Production Release

### Tasks

- [ ] Final review and testing
- [ ] Update version to 0.1.0
- [ ] Tag release

### Acceptance Criteria

- All tests pass
- Works with wgpu-native
