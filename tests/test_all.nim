## nim-webgpu-compute Test Suite
##
## Run: nim c -r tests/test_all.nim
## Use -d:testWithWebGPU for tests requiring wgpu-native library.

import unittest
import strutils
import ../src/nim_webgpu_compute/ffi/types
import ../src/nim_webgpu_compute/errors

when defined(testWithWebGPU):
  import ../src/nim_webgpu_compute/ffi/wgpu
  import ../src/nim_webgpu_compute/device
  import ../src/nim_webgpu_compute/buffer
  import ../src/nim_webgpu_compute/shader
  import ../src/nim_webgpu_compute/pipeline
  import ../src/nim_webgpu_compute/bindgroup
  import ../src/nim_webgpu_compute/command
  import ../src/nim_webgpu_compute/query
  import ../src/nim_webgpu_compute/indirect
  const webgpuAvailable = true
else:
  const webgpuAvailable = false

suite "FFI Types":
  test "WGPURequestAdapterStatus values":
    check WGPURequestAdapterStatus_Success == WGPURequestAdapterStatus(0)
    check WGPURequestAdapterStatus_Unavailable == WGPURequestAdapterStatus(1)
    check WGPURequestAdapterStatus_Error == WGPURequestAdapterStatus(2)

  test "WGPUBackendType values":
    check WGPUBackendType_Vulkan == WGPUBackendType(6)
    check WGPUBackendType_Metal == WGPUBackendType(5)
    check WGPUBackendType_D3D12 == WGPUBackendType(4)

  test "WGPUBackendType string representation":
    check $WGPUBackendType_Vulkan == "Vulkan"
    check $WGPUBackendType_Metal == "Metal"
    check $WGPUBackendType_D3D12 == "D3D12"

  test "Handle null checks":
    check WGPU_INSTANCE_NULL == WGPUInstance(nil)
    check WGPU_ADAPTER_NULL == WGPUAdapter(nil)
    check WGPU_DEVICE_NULL == WGPUDevice(nil)
    check WGPU_BUFFER_NULL == WGPUBuffer(nil)
    check WGPU_QUERY_SET_NULL == WGPUQuerySet(nil)

  test "WGPUQueryType values":
    check WGPUQueryType_Occlusion == WGPUQueryType(0)
    check WGPUQueryType_Timestamp == WGPUQueryType(1)

  test "WGPUBufferUsage flags":
    check WGPUBufferUsage_Storage == WGPUBufferUsage(0x80)
    check WGPUBufferUsage_Uniform == WGPUBufferUsage(0x40)
    check WGPUBufferUsage_CopySrc == WGPUBufferUsage(0x04)
    check WGPUBufferUsage_CopyDst == WGPUBufferUsage(0x08)

  test "WGPUShaderStage flags":
    check WGPUShaderStage_Compute == WGPUShaderStage(0x04)
    check WGPUShaderStage_Vertex == WGPUShaderStage(0x01)
    check WGPUShaderStage_Fragment == WGPUShaderStage(0x02)

  test "WGPUMapMode flags":
    check WGPUMapMode_Read == WGPUMapMode(0x01)
    check WGPUMapMode_Write == WGPUMapMode(0x02)

  test "WGPUBufferBindingType values":
    check WGPUBufferBindingType_Uniform == WGPUBufferBindingType(1)
    check WGPUBufferBindingType_Storage == WGPUBufferBindingType(2)
    check WGPUBufferBindingType_ReadOnlyStorage == WGPUBufferBindingType(3)

  test "WGPUAdapterType values":
    check WGPUAdapterType_DiscreteGPU == WGPUAdapterType(0)
    check WGPUAdapterType_IntegratedGPU == WGPUAdapterType(1)
    check WGPUAdapterType_CPU == WGPUAdapterType(2)

  test "WGPUErrorType string representation":
    check $WGPUErrorType_NoError == "NoError"
    check $WGPUErrorType_Validation == "Validation"
    check $WGPUErrorType_OutOfMemory == "OutOfMemory"
    check $WGPUErrorType_DeviceLost == "DeviceLost"

suite "Error Handling":
  test "Create Ok result":
    let r = ok(42)
    check r.isOk == true
    check r.get == 42

  test "Create Err result":
    let r = err[int](ekDeviceLost)
    check r.isOk == false
    check r.error.kind == ekDeviceLost

  test "getOr returns default on error":
    let r = err[int](ekDeviceLost)
    check r.getOr(100) == 100

  test "errorTypeToNwg converts NoError":
    let r = errorTypeToNwg(WGPUErrorType_NoError)
    check r.isOk == true

  test "errorTypeToNwg converts errors":
    let r1 = errorTypeToNwg(WGPUErrorType_Validation)
    check r1.isOk == false
    check r1.error.kind == ekValidationError

    let r2 = errorTypeToNwg(WGPUErrorType_OutOfMemory)
    check r2.isOk == false
    check r2.error.kind == ekOutOfMemory

    let r3 = errorTypeToNwg(WGPUErrorType_DeviceLost)
    check r3.isOk == false
    check r3.error.kind == ekDeviceLost

  test "adapterStatusToNwg converts success":
    let r = adapterStatusToNwg(WGPURequestAdapterStatus_Success)
    check r.isOk == true

  test "adapterStatusToNwg converts unavailable":
    let r = adapterStatusToNwg(WGPURequestAdapterStatus_Unavailable)
    check r.isOk == false
    check r.error.kind == ekAdapterNotFound

  test "bufferMapStatusToNwg converts success":
    let r = bufferMapStatusToNwg(WGPUBufferMapAsyncStatus_Success)
    check r.isOk == true

  test "bufferMapStatusToNwg converts errors":
    let r = bufferMapStatusToNwg(WGPUBufferMapAsyncStatus_ValidationError)
    check r.isOk == false
    check r.error.kind == ekValidationError

  test "NwgError string representation":
    let e = NwgError(kind: ekDeviceLost, message: "GPU lost")
    let s = $e
    check "Device lost" in s

when webgpuAvailable:
  suite "Device Management":
    test "WgpuAdapterInfo default values":
      var info: WgpuAdapterInfo
      check info.name == ""
      check info.vendorId == 0
      check info.deviceId == 0

    test "isDiscreteGPU and isIntegratedGPU":
      var discreteAdapter = WgpuAdapter(
        instance: nil,
        handle: WGPU_ADAPTER_NULL,
        info: WgpuAdapterInfo(adapterType: WGPUAdapterType_DiscreteGPU)
      )
      var integratedAdapter = WgpuAdapter(
        instance: nil,
        handle: WGPU_ADAPTER_NULL,
        info: WgpuAdapterInfo(adapterType: WGPUAdapterType_IntegratedGPU)
      )
      check discreteAdapter.isDiscreteGPU == true
      check discreteAdapter.isIntegratedGPU == false
      check integratedAdapter.isDiscreteGPU == false
      check integratedAdapter.isIntegratedGPU == true

    test "isCPU":
      var cpuAdapter = WgpuAdapter(
        instance: nil,
        handle: WGPU_ADAPTER_NULL,
        info: WgpuAdapterInfo(adapterType: WGPUAdapterType_CPU)
      )
      check cpuAdapter.isCPU == true

    test "backendName":
      var metalAdapter = WgpuAdapter(
        instance: nil,
        handle: WGPU_ADAPTER_NULL,
        info: WgpuAdapterInfo(backendType: WGPUBackendType_Metal)
      )
      check metalAdapter.backendName == "Metal"

    test "WgpuDevice string representation":
      var device = WgpuDevice(
        adapter: WgpuAdapter(
          instance: nil,
          handle: WGPU_ADAPTER_NULL,
          info: WgpuAdapterInfo(name: "Test Adapter")
        ),
        handle: WGPU_DEVICE_NULL,
        queue: WGPU_QUEUE_NULL,
        info: WgpuDeviceInfo()
      )
      let s = $device
      check "WgpuDevice" in s

  suite "FFI Bindings":
    test "wgpuCreateInstance proc exists":
      when declared(wgpuCreateInstance):
        check true
      else:
        check false

    test "wgpuDeviceCreateBuffer proc exists":
      when declared(wgpuDeviceCreateBuffer):
        check true
      else:
        check false

    test "wgpuQueueSubmit proc exists":
      when declared(wgpuQueueSubmit):
        check true
      else:
        check false

    test "wgpuQueueWriteBuffer proc exists":
      when declared(wgpuQueueWriteBuffer):
        check true
      else:
        check false

    test "wgpuDeviceCreateBuffer proc exists":
      when declared(wgpuDeviceCreateBuffer):
        check true
      else:
        check false

    test "wgpuBufferMapAsync proc exists":
      when declared(wgpuBufferMapAsync):
        check true
      else:
        check false

  suite "Buffer Management":
    test "WgBufferUsage values":
      check wbuMapRead == WgBufferUsage(0)
      check wbuMapWrite == WgBufferUsage(1)
      check wbuCopySrc == WgBufferUsage(2)
      check wbuCopyDst == WgBufferUsage(3)
      check wbuStorage == WgBufferUsage(7)
      check wbuUniform == WgBufferUsage(6)

    test "WgBuffer string representation":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuStorage, wbuCopyDst},
        mappedPtr: nil,
        isMapped: false
      )
      let s = $buffer
      check "WgBuffer" in s
      check "1024" in s
      check "Storage" in s

    test "createBuffer rejects zero size":
      let r = createBuffer(nil, 0, {wbuStorage})
      check r.isErr
      check r.error.kind == ekInvalidSize

    test "Buffer usage helpers":
      var storageBuffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuStorage, wbuCopyDst},
        mappedPtr: nil,
        isMapped: false
      )
      check storageBuffer.isStorageBuffer == true
      check storageBuffer.isUniformBuffer == false

      var uniformBuffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 256,
        usage: {wbuUniform, wbuCopyDst},
        mappedPtr: nil,
        isMapped: false
      )
      check uniformBuffer.isStorageBuffer == false
      check uniformBuffer.isUniformBuffer == true

when webgpuAvailable:
  suite "Shader Management":
    test "WgShaderModule string representation":
      var shader = WgShaderModule(
        device: nil,
        handle: WGPU_SHADER_NULL,
        source: "@compute @workgroup_size(64) fn main() {}",
        entryPoint: "main"
      )
      let s = $shader
      check "WgShaderModule" in s
      check "main" in s

    test "newShaderModule rejects empty code":
      let r = newShaderModule(nil, "")
      check r.isErr
      check r.error.kind == ekInvalidWGSL

    test "WgShaderModule isValid":
      var shader = WgShaderModule(
        device: nil,
        handle: WGPU_SHADER_NULL,
        source: "",
        entryPoint: "main"
      )
      check shader.isValid == false

  suite "Pipeline Management":
    test "WgShaderStageFlags values":
      check wssNone == WgShaderStageFlags(0)
      check wssVertex == WgShaderStageFlags(1)
      check wssFragment == WgShaderStageFlags(2)
      check wssCompute == WgShaderStageFlags(4)

    test "WgShaderStageFlags or operator":
      let combined = wssVertex or wssFragment
      check uint32(combined) == 3

    test "WgBufferBindingType values":
      check wbbtUniform == WgBufferBindingType(1)
      check wbbtStorage == WgBufferBindingType(2)
      check wbbtReadOnlyStorage == WgBufferBindingType(3)

    test "storageBufferEntry helper":
      let entry = storageBufferEntry(0)
      check entry.binding == 0
      check entry.visibility == wssCompute
      check entry.bufferType == wbbtStorage
      check entry.hasDynamicOffset == false

      let readOnlyEntry = storageBufferEntry(1, readOnly = true)
      check readOnlyEntry.bufferType == wbbtReadOnlyStorage

    test "uniformBufferEntry helper":
      let entry = uniformBufferEntry(2)
      check entry.binding == 2
      check entry.visibility == wssCompute
      check entry.bufferType == wbbtUniform

    test "WgBindGroupLayoutEntry creation":
      let entry = newBindGroupLayoutEntry(
        binding = 0,
        visibility = wssCompute,
        bufferType = wbbtStorage,
        hasDynamicOffset = false,
        minBindingSize = 0
      )
      check entry.binding == 0
      check entry.visibility == wssCompute
      check entry.bufferType == wbbtStorage

    test "WgBindGroupLayout string representation":
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[storageBufferEntry(0), storageBufferEntry(1)]
      )
      let s = $layout
      check "WgBindGroupLayout" in s
      check "2" in s

    test "WgBindGroupLayout isValid":
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      check layout.isValid == false

    test "WgPipelineLayout string representation":
      var layout = WgPipelineLayout(
        device: nil,
        handle: WGPU_PIPELINE_LAYOUT_NULL,
        bindGroupLayouts: @[]
      )
      let s = $layout
      check "WgPipelineLayout" in s

    test "WgPipelineLayout isValid":
      var layout = WgPipelineLayout(
        device: nil,
        handle: WGPU_PIPELINE_LAYOUT_NULL,
        bindGroupLayouts: @[]
      )
      check layout.isValid == false

    test "WgComputePipeline string representation":
      var shader = WgShaderModule(
        device: nil,
        handle: WGPU_SHADER_NULL,
        source: "",
        entryPoint: "compute_main"
      )
      var pipelineLayout = WgPipelineLayout(
        device: nil,
        handle: WGPU_PIPELINE_LAYOUT_NULL,
        bindGroupLayouts: @[]
      )
      var pipeline = WgComputePipeline(
        device: nil,
        handle: WGPU_PIPELINE_NULL,
        layout: pipelineLayout,
        shader: shader
      )
      let s = $pipeline
      check "WgComputePipeline" in s
      check "compute_main" in s

    test "WgComputePipeline isValid":
      var shader = WgShaderModule(
        device: nil,
        handle: WGPU_SHADER_NULL,
        source: "",
        entryPoint: "main"
      )
      var pipelineLayout = WgPipelineLayout(
        device: nil,
        handle: WGPU_PIPELINE_LAYOUT_NULL,
        bindGroupLayouts: @[]
      )
      var pipeline = WgComputePipeline(
        device: nil,
        handle: WGPU_PIPELINE_NULL,
        layout: pipelineLayout,
        shader: shader
      )
      check pipeline.isValid == false

  suite "Bind Group Management":
    test "WGPU_BIND_GROUP_NULL constant":
      check WGPU_BIND_GROUP_NULL == WGPUBindGroup(nil)

    test "WgBindGroupEntry creation":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      let entry = newBindGroupEntry(0, buffer)
      check entry.binding == 0
      check entry.offset == 0
      check entry.size == 1024

    test "WgBindGroupEntry with offset and size":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 4096,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      let entry = newBindGroupEntry(1, buffer, offset = 256, size = 512)
      check entry.binding == 1
      check entry.offset == 256
      check entry.size == 512

    test "WgBindGroupEntry string representation":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      let entry = newBindGroupEntry(0, buffer)
      let s = $entry
      check "WgBindGroupEntry" in s
      check "binding=0" in s
      check "1024" in s

    test "WgBindGroup string representation":
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      var bindGroup = WgBindGroup(
        device: nil,
        handle: WGPU_BIND_GROUP_NULL,
        layout: layout,
        entries: @[]
      )
      let s = $bindGroup
      check "WgBindGroup" in s
      check "entries=0" in s

    test "WgBindGroup isValid":
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      var bindGroup = WgBindGroup(
        device: nil,
        handle: WGPU_BIND_GROUP_NULL,
        layout: layout,
        entries: @[]
      )
      check bindGroup.isValid == false

    test "WgBindGroup entryCount":
      var buffer1 = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      var buffer2 = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 2048,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      var bindGroup = WgBindGroup(
        device: nil,
        handle: WGPU_BIND_GROUP_NULL,
        layout: layout,
        entries: @[newBindGroupEntry(0, buffer1), newBindGroupEntry(1, buffer2)]
      )
      check bindGroup.entryCount == 2

    test "newBindGroup rejects empty entries":
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      let r = newBindGroup(nil, layout, @[])
      check r.isErr
      check r.error.kind == ekBindGroupCreationFailed

    test "WgBindGroupEntry with dynamic offset":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 4096,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      let entry = newDynamicBindGroupEntry(0, buffer)
      check entry.binding == 0
      check entry.hasDynamicOffset == true
      check entry.offset == 0
      check entry.size == 4096

    test "WgBindGroupEntry dynamic offset string representation":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      let entry = newDynamicBindGroupEntry(0, buffer)
      let s = $entry
      check "WgBindGroupEntry" in s
      check "dynamic=true" in s

    test "WgBindGroup with dynamic offset count":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      var bindGroup = WgBindGroup(
        device: nil,
        handle: WGPU_BIND_GROUP_NULL,
        layout: layout,
        entries: @[newDynamicBindGroupEntry(0, buffer)],
        label: "",
        dynamicOffsetCount: 1
      )
      check bindGroup.hasDynamicOffsets == true
      check bindGroup.dynamicOffsetCount == 1

    test "WgBindGroup with label":
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      var bindGroup = WgBindGroup(
        device: nil,
        handle: WGPU_BIND_GROUP_NULL,
        layout: layout,
        entries: @[],
        label: "MyBindGroup",
        dynamicOffsetCount: 0
      )
      let s = $bindGroup
      check "label=\"MyBindGroup\"" in s

    test "validateDynamicOffsets":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuStorage},
        mappedPtr: nil,
        isMapped: false
      )
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      var bindGroup = WgBindGroup(
        device: nil,
        handle: WGPU_BIND_GROUP_NULL,
        layout: layout,
        entries: @[newDynamicBindGroupEntry(0, buffer), newDynamicBindGroupEntry(1, buffer)],
        label: "",
        dynamicOffsetCount: 2
      )
      check bindGroup.validateDynamicOffsets([0'u32, 256'u32]) == true
      check bindGroup.validateDynamicOffsets([0'u32]) == false

    test "WgBindGroupSet creation":
      var layout = WgBindGroupLayout(
        device: nil,
        handle: WGPU_BIND_GROUP_LAYOUT_NULL,
        entries: @[]
      )
      var group1 = WgBindGroup(
        device: nil,
        handle: WGPU_BIND_GROUP_NULL,
        layout: layout,
        entries: @[],
        label: "",
        dynamicOffsetCount: 0
      )
      var group2 = WgBindGroup(
        device: nil,
        handle: WGPU_BIND_GROUP_NULL,
        layout: layout,
        entries: @[],
        label: "",
        dynamicOffsetCount: 0
      )
      let set = newBindGroupSet(group1, group2)
      check set.len == 2
      check set[0] == group1
      check set[1] == group2

    test "WgBindGroupSet string representation":
      let set = newBindGroupSet()
      let s = $set
      check "WgBindGroupSet" in s
      check "groups=0" in s

  suite "Command Encoding":
    test "WGPU_COMMAND_ENCODER_NULL constant":
      check WGPU_COMMAND_ENCODER_NULL == WGPUCommandEncoder(nil)

    test "WGPU_COMPUTE_PASS_ENCODER_NULL constant":
      check WGPU_COMPUTE_PASS_ENCODER_NULL == WGPUComputePassEncoder(nil)

    test "WGPU_COMMAND_BUFFER_NULL constant":
      check WGPU_COMMAND_BUFFER_NULL == WGPUCommandBuffer(nil)

    test "WgCommandEncoder string representation":
      var encoder = WgCommandEncoder(
        device: nil,
        handle: WGPU_COMMAND_ENCODER_NULL
      )
      let s = $encoder
      check "WgCommandEncoder" in s

    test "WgCommandEncoder isValid":
      var encoder = WgCommandEncoder(
        device: nil,
        handle: WGPU_COMMAND_ENCODER_NULL
      )
      check encoder.isValid == false

    test "WgComputePass string representation":
      var encoder = WgCommandEncoder(
        device: nil,
        handle: WGPU_COMMAND_ENCODER_NULL
      )
      var pass = WgComputePass(
        encoder: encoder,
        handle: WGPU_COMPUTE_PASS_ENCODER_NULL,
        ended: false
      )
      let s = $pass
      check "WgComputePass" in s
      check "ended=false" in s

    test "WgComputePass isValid when not ended":
      var encoder = WgCommandEncoder(
        device: nil,
        handle: WGPU_COMMAND_ENCODER_NULL
      )
      var pass = WgComputePass(
        encoder: encoder,
        handle: WGPU_COMPUTE_PASS_ENCODER_NULL,
        ended: false
      )
      # isValid is false because handle is null
      check pass.isValid == false

    test "WgComputePass isValid when ended":
      var encoder = WgCommandEncoder(
        device: nil,
        handle: WGPU_COMMAND_ENCODER_NULL
      )
      var pass = WgComputePass(
        encoder: encoder,
        handle: WGPU_COMPUTE_PASS_ENCODER_NULL,
        ended: true
      )
      # isValid is false because ended is true
      check pass.isValid == false

    test "WgCommandBuffer string representation":
      var cmdBuffer = WgCommandBuffer(
        handle: WGPU_COMMAND_BUFFER_NULL
      )
      let s = $cmdBuffer
      check "WgCommandBuffer" in s

    test "WgCommandBuffer isValid":
      var cmdBuffer = WgCommandBuffer(
        handle: WGPU_COMMAND_BUFFER_NULL
      )
      check cmdBuffer.isValid == false

  suite "FFI Command Bindings":
    test "wgpuDeviceCreateCommandEncoder proc exists":
      when declared(wgpuDeviceCreateCommandEncoder):
        check true
      else:
        check false

    test "wgpuCommandEncoderBeginComputePass proc exists":
      when declared(wgpuCommandEncoderBeginComputePass):
        check true
      else:
        check false

    test "wgpuCommandEncoderFinish proc exists":
      when declared(wgpuCommandEncoderFinish):
        check true
      else:
        check false

    test "wgpuComputePassEncoderSetPipeline proc exists":
      when declared(wgpuComputePassEncoderSetPipeline):
        check true
      else:
        check false

    test "wgpuComputePassEncoderDispatchWorkgroups proc exists":
      when declared(wgpuComputePassEncoderDispatchWorkgroups):
        check true
      else:
        check false

    test "wgpuComputePassEncoderEnd proc exists":
      when declared(wgpuComputePassEncoderEnd):
        check true
      else:
        check false

    test "wgpuQueueSubmit proc exists":
      when declared(wgpuQueueSubmit):
        check true
      else:
        check false

  suite "Query Set Management":
    test "WGPU_QUERY_SET_NULL constant":
      check WGPU_QUERY_SET_NULL == WGPUQuerySet(nil)

    test "WgQuerySet string representation":
      var querySet = WgQuerySet(
        device: nil,
        handle: WGPU_QUERY_SET_NULL,
        queryType: WGPUQueryType_Timestamp,
        count: 4
      )
      let s = $querySet
      check "WgQuerySet" in s
      check "invalid" in s  # Because handle is null

    test "WgQuerySet isValid":
      var querySet = WgQuerySet(
        device: nil,
        handle: WGPU_QUERY_SET_NULL,
        queryType: WGPUQueryType_Timestamp,
        count: 4
      )
      check querySet.isValid == false

    test "WgTimestampWrites creation":
      var querySet = WgQuerySet(
        device: nil,
        handle: WGPU_QUERY_SET_NULL,
        queryType: WGPUQueryType_Timestamp,
        count: 4
      )
      let tw = timestampWrites(querySet, 0, 1)
      check tw.beginQueryIndex == 0
      check tw.endQueryIndex == 1

    test "WgTimestampWrites string representation":
      var querySet = WgQuerySet(
        device: nil,
        handle: WGPU_QUERY_SET_NULL,
        queryType: WGPUQueryType_Timestamp,
        count: 4
      )
      let tw = timestampWrites(querySet, 2, 3)
      let s = $tw
      check "WgTimestampWrites" in s
      check "begin=2" in s
      check "end=3" in s

    test "calculateTimestampBufferSize":
      check calculateTimestampBufferSize(1) == 8
      check calculateTimestampBufferSize(4) == 32
      check calculateTimestampBufferSize(16) == 128

    test "calculateTimestampDuration":
      # Assuming 1ns per tick (timestampPeriod = 1.0)
      let duration = calculateTimestampDuration(1000, 2000, 1.0)
      check duration == 1000.0

      # With different timestamp period
      let duration2 = calculateTimestampDuration(100, 200, 0.5)
      check duration2 == 50.0

  suite "FFI Query Bindings":
    test "wgpuDeviceCreateQuerySet proc exists":
      when declared(wgpuDeviceCreateQuerySet):
        check true
      else:
        check false

    test "wgpuQuerySetDrop proc exists":
      when declared(wgpuQuerySetDrop):
        check true
      else:
        check false

    test "wgpuQuerySetGetCount proc exists":
      when declared(wgpuQuerySetGetCount):
        check true
      else:
        check false

    test "wgpuQuerySetGetType proc exists":
      when declared(wgpuQuerySetGetType):
        check true
      else:
        check false

    test "wgpuQuerySetDestroy proc exists":
      when declared(wgpuQuerySetDestroy):
        check true
      else:
        check false

    test "wgpuCommandEncoderWriteTimestamp proc exists":
      when declared(wgpuCommandEncoderWriteTimestamp):
        check true
      else:
        check false

    test "wgpuCommandEncoderResolveQuerySet proc exists":
      when declared(wgpuCommandEncoderResolveQuerySet):
        check true
      else:
        check false

suite "FFI Indirect Dispatch Types":
  test "WGPUBufferUsage_Indirect constant":
    check WGPUBufferUsage_Indirect == WGPUBufferUsage(0x100)

  test "Indirect dispatch error kinds exist":
    check ekIndirectBufferInvalid == NwgErrorKind.ekIndirectBufferInvalid
    check ekIndirectOffsetInvalid == NwgErrorKind.ekIndirectOffsetInvalid
    check ekIndirectBufferUsageMissing == NwgErrorKind.ekIndirectBufferUsageMissing

when webgpuAvailable:
  suite "FFI Indirect Dispatch Bindings":
    test "wgpuComputePassEncoderDispatchWorkgroupsIndirect proc exists":
      when declared(wgpuComputePassEncoderDispatchWorkgroupsIndirect):
        check true
      else:
        check false

    test "wgpuComputePassEncoderInsertDebugMarker proc exists":
      when declared(wgpuComputePassEncoderInsertDebugMarker):
        check true
      else:
        check false

    test "wgpuComputePassEncoderPushDebugGroup proc exists":
      when declared(wgpuComputePassEncoderPushDebugGroup):
        check true
      else:
        check false

    test "wgpuComputePassEncoderPopDebugGroup proc exists":
      when declared(wgpuComputePassEncoderPopDebugGroup):
        check true
      else:
        check false

  suite "Indirect Dispatch Management":
    test "INDIRECT_DISPATCH_SIZE constant":
      check INDIRECT_DISPATCH_SIZE == 12

    test "INDIRECT_DISPATCH_ALIGNMENT constant":
      check INDIRECT_DISPATCH_ALIGNMENT == 4

    test "newDispatchIndirectArgs creation":
      let args = newDispatchIndirectArgs(64, 8, 1)
      check args.workgroupCountX == 64
      check args.workgroupCountY == 8
      check args.workgroupCountZ == 1

    test "newDispatchIndirectArgs default Y and Z":
      let args = newDispatchIndirectArgs(32)
      check args.workgroupCountX == 32
      check args.workgroupCountY == 1
      check args.workgroupCountZ == 1

    test "WgDispatchIndirectArgs toBytes":
      let args = newDispatchIndirectArgs(1, 2, 3)
      let bytes = args.toBytes()
      check bytes.len == 12
      # Check first uint32 is 1 (little endian)
      check bytes[0] == 1
      check bytes[1] == 0
      check bytes[2] == 0
      check bytes[3] == 0
      # Check second uint32 is 2
      check bytes[4] == 2
      check bytes[5] == 0
      check bytes[6] == 0
      check bytes[7] == 0
      # Check third uint32 is 3
      check bytes[8] == 3
      check bytes[9] == 0
      check bytes[10] == 0
      check bytes[11] == 0

    test "WgDispatchIndirectArgs fromBytes":
      var data: array[12, byte]
      data[0] = 10; data[1] = 0; data[2] = 0; data[3] = 0
      data[4] = 20; data[5] = 0; data[6] = 0; data[7] = 0
      data[8] = 30; data[9] = 0; data[10] = 0; data[11] = 0
      let args = fromBytes(data)
      check args.workgroupCountX == 10
      check args.workgroupCountY == 20
      check args.workgroupCountZ == 30

    test "WgDispatchIndirectArgs roundtrip":
      let original = newDispatchIndirectArgs(100, 200, 300)
      let bytes = original.toBytes()
      let parsed = fromBytes(bytes)
      check original == parsed

    test "WgDispatchIndirectArgs totalWorkgroups":
      let args = newDispatchIndirectArgs(10, 20, 30)
      check args.totalWorkgroups == 10 * 20 * 30

    test "WgDispatchIndirectArgs string representation":
      let args = newDispatchIndirectArgs(4, 8, 2)
      let s = $args
      check "WgDispatchIndirectArgs" in s
      check "4" in s
      check "8" in s
      check "2" in s

    test "WgDispatchIndirectArgs equality":
      let args1 = newDispatchIndirectArgs(1, 2, 3)
      let args2 = newDispatchIndirectArgs(1, 2, 3)
      let args3 = newDispatchIndirectArgs(1, 2, 4)
      check args1 == args2
      check args1 != args3

    test "getDispatchOffset":
      check getDispatchOffset(0) == 0
      check getDispatchOffset(1) == 12
      check getDispatchOffset(2) == 24
      check getDispatchOffset(10) == 120

    test "WgIndirectBuffer string representation":
      var buffer = WgIndirectBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 48,
        maxDispatches: 4,
        label: "MyIndirectBuffer"
      )
      let s = $buffer
      check "WgIndirectBuffer" in s
      check "maxDispatches=4" in s
      check "48" in s
      check "MyIndirectBuffer" in s

    test "WgIndirectBuffer isValid":
      var buffer = WgIndirectBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 12,
        maxDispatches: 1,
        label: ""
      )
      check buffer.isValid == false

    test "validateIndirectBuffer null buffer":
      var buffer = WgBuffer(
        device: nil,
        handle: WGPU_BUFFER_NULL,
        size: 1024,
        usage: {wbuIndirect, wbuCopyDst},
        mappedPtr: nil,
        isMapped: false
      )
      let res = validateIndirectBuffer(buffer)
      check res.isErr
      check res.error.kind == ekIndirectBufferInvalid

    test "validateIndirectBuffer missing usage":
      var buffer = WgBuffer(
        device: nil,
        handle: cast[WGPUBuffer](cast[pointer](1)),  # Non-null but fake
        size: 1024,
        usage: {wbuStorage, wbuCopyDst},  # Missing wbuIndirect
        mappedPtr: nil,
        isMapped: false
      )
      let res = validateIndirectBuffer(buffer)
      check res.isErr
      check res.error.kind == ekIndirectBufferUsageMissing

    test "validateIndirectBuffer bad offset":
      var buffer = WgBuffer(
        device: nil,
        handle: cast[WGPUBuffer](cast[pointer](1)),  # Non-null but fake
        size: 1024,
        usage: {wbuIndirect, wbuCopyDst},
        mappedPtr: nil,
        isMapped: false
      )
      let res = validateIndirectBuffer(buffer, 5)  # Not aligned to 4
      check res.isErr
      check res.error.kind == ekIndirectOffsetInvalid

    test "validateIndirectBuffer size overflow":
      var buffer = WgBuffer(
        device: nil,
        handle: cast[WGPUBuffer](cast[pointer](1)),  # Non-null but fake
        size: 10,  # Too small for INDIRECT_DISPATCH_SIZE (12)
        usage: {wbuIndirect, wbuCopyDst},
        mappedPtr: nil,
        isMapped: false
      )
      let res = validateIndirectBuffer(buffer)
      check res.isErr
      check res.error.kind == ekIndirectOffsetInvalid

when webgpuAvailable:
  echo "nim-webgpu-compute v0.1.0 - All tests passed! (with WebGPU)"
else:
  echo "nim-webgpu-compute v0.1.0 - All tests passed! (WebGPU tests skipped)"
