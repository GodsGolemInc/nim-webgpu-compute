## WebGPU Device Management
##
## High-level API for WebGPU adapter and device management.

import ffi/types
import ffi/wgpu
import errors

type
  NwgAdapterInfo* = object
    backendType*: WGPUBackendType
    adapterType*: WGPUAdapterType
    vendorId*: uint32
    deviceId*: uint32
    name*: string
    limits*: WGPULimits
    hasTimestampQuery*: bool
    hasShaderF16*: bool

  NwgDeviceInfo* = object
    limits*: WGPULimits

  NwgInstance* = ref object
    raw*: WGPUInstance

  NwgAdapter* = ref object
    instance*: NwgInstance
    raw*: WGPUAdapter
    info*: NwgAdapterInfo

  NwgDevice* = ref object
    adapter*: NwgAdapter
    raw*: WGPUDevice
    queue*: WGPUQueue
    info*: NwgDeviceInfo

proc createInstance*(): NwgResult[NwgInstance] =
  ## Create a WebGPU instance with default settings.
  let rawHandle = wgpuCreateInstance(nil)
  if rawHandle == WGPU_INSTANCE_NULL:
    return err[NwgInstance](ekInstanceCreationFailed, "wgpuCreateInstance returned null")
  var inst = new(NwgInstance)
  inst.raw = rawHandle
  ok(inst)

proc destroy*(instance: NwgInstance) =
  ## Destroy a WebGPU instance.
  if instance.raw != WGPU_INSTANCE_NULL:
    wgpuInstanceDrop(instance.raw)

# Helper procs (must be defined before they're used)
proc getAdapterLimits(adapter: WGPUAdapter): WGPULimits =
  ## Get adapter limits.
  var limits: WGPULimits
  limits.nextInChain = nil
  discard wgpuAdapterGetLimits(adapter, addr limits)
  limits

proc hasFeature(adapter: WGPUAdapter, feature: WGPUFeatureName): bool =
  wgpuAdapterHasFeature(adapter, feature) != 0

proc getDeviceLimits(device: WGPUDevice): WGPULimits =
  ## Get device limits.
  var limits: WGPULimits
  limits.nextInChain = nil
  discard wgpuDeviceGetLimits(device, addr limits)
  limits

proc requestAdapter*(instance: NwgInstance, powerPreference: WGPUPowerPreference = WGPUPowerPreference_HighPerformance): NwgResult[NwgAdapter] =
  ## Request an adapter from the WebGPU instance.
  ## Uses the synchronous wgpuInstanceEnumerateAdapters API.

  # First call with nil to get the count
  let count = wgpuInstanceEnumerateAdapters(instance.raw, nil, nil)
  if count == 0:
    return err[NwgAdapter](ekAdapterNotFound, "No adapters available")

  # Allocate array and enumerate adapters
  var adapters = newSeq[WGPUAdapter](count)
  discard wgpuInstanceEnumerateAdapters(instance.raw, nil, addr adapters[0])

  # Use the first adapter (TODO: add selection logic based on powerPreference)
  let rawAdapter = adapters[0]
  if rawAdapter == WGPU_ADAPTER_NULL:
    return err[NwgAdapter](ekAdapterNotFound, "Adapter enumeration returned null")

  # Get adapter info
  let limits = getAdapterLimits(rawAdapter)
  let hasTimestamp = hasFeature(rawAdapter, WGPUFeatureName_TimestampQuery)
  let hasF16 = hasFeature(rawAdapter, WGPUFeatureName_ShaderF16)

  var adapter = new(NwgAdapter)
  adapter.instance = instance
  adapter.raw = rawAdapter
  adapter.info = NwgAdapterInfo(
    backendType: WGPUBackendType_Undefined,  # TODO: get from adapter info
    adapterType: WGPUAdapterType_Unknown,    # TODO: get from adapter info
    vendorId: 0,
    deviceId: 0,
    name: "WebGPU Adapter",  # TODO: get from adapter info
    limits: limits,
    hasTimestampQuery: hasTimestamp,
    hasShaderF16: hasF16
  )

  ok(adapter)

# Device request callback data (used for async device request)
type
  DeviceRequestData = object
    status: WGPURequestDeviceStatus
    device: WGPUDevice
    message: string
    completed: bool

proc deviceRequestCallback(status: WGPURequestDeviceStatus,
                           device: WGPUDevice,
                           message: WGPUStringView,
                           userdata1: pointer,
                           userdata2: pointer) {.cdecl.} =
  let data = cast[ptr DeviceRequestData](userdata1)
  data.status = status
  data.device = device
  if message.data != nil and message.length > 0:
    data.message = $message.data
  data.completed = true

proc requestDevice*(adapter: NwgAdapter): NwgResult[NwgDevice] =
  ## Request a device from the adapter.
  ## This is a synchronous blocking call using wgpu-native 27.x Future API.
  var requestData: DeviceRequestData
  requestData.completed = false

  var callbackInfo = WGPURequestDeviceCallbackInfo(
    nextInChain: nil,
    mode: WGPUCallbackMode_WaitAnyOnly,
    callback: deviceRequestCallback,
    userdata1: addr requestData,
    userdata2: nil
  )

  discard wgpuAdapterRequestDevice(adapter.raw, nil, callbackInfo)

  # Wait for callback (wgpu-native processes synchronously with WaitAnyOnly mode)
  while not requestData.completed:
    discard

  if requestData.status != WGPURequestDeviceStatus_Success:
    var msg = "Device request failed: " & $requestData.status
    if requestData.message.len > 0:
      msg &= " - " & requestData.message
    return err[NwgDevice](ekDeviceCreationFailed, msg)

  if requestData.device == WGPU_DEVICE_NULL:
    return err[NwgDevice](ekDeviceCreationFailed, "Device request returned null")

  # Get device queue
  let queue = wgpuDeviceGetQueue(requestData.device)
  if queue == WGPU_QUEUE_NULL:
    wgpuDeviceDrop(requestData.device)
    return err[NwgDevice](ekDeviceCreationFailed, "Failed to get device queue")

  let limits = getDeviceLimits(requestData.device)

  var device = new(NwgDevice)
  device.adapter = adapter
  device.raw = requestData.device
  device.queue = queue
  device.info = NwgDeviceInfo(limits: limits)

  ok(device)

proc isDiscreteGPU*(adapter: NwgAdapter): bool =
  adapter.info.adapterType == WGPUAdapterType_DiscreteGPU

proc isIntegratedGPU*(adapter: NwgAdapter): bool =
  adapter.info.adapterType == WGPUAdapterType_IntegratedGPU

proc isCPU*(adapter: NwgAdapter): bool =
  adapter.info.adapterType == WGPUAdapterType_CPU

proc backendName*(adapter: NwgAdapter): string =
  $adapter.info.backendType

proc maxBufferSize*(adapter: NwgAdapter): uint64 =
  adapter.info.limits.maxBufferSize

proc maxComputeWorkgroupSizeX*(adapter: NwgAdapter): uint32 =
  adapter.info.limits.maxComputeWorkgroupSizeX

proc maxComputeWorkgroupSizeY*(adapter: NwgAdapter): uint32 =
  adapter.info.limits.maxComputeWorkgroupSizeY

proc maxComputeWorkgroupSizeZ*(adapter: NwgAdapter): uint32 =
  adapter.info.limits.maxComputeWorkgroupSizeZ

proc maxComputeInvocationsPerWorkgroup*(adapter: NwgAdapter): uint32 =
  adapter.info.limits.maxComputeInvocationsPerWorkgroup

proc maxStorageBufferBindingSize*(adapter: NwgAdapter): uint64 =
  adapter.info.limits.maxStorageBufferBindingSize

proc destroy*(adapter: NwgAdapter) =
  ## Destroy a WebGPU adapter.
  if adapter.raw != WGPU_ADAPTER_NULL:
    wgpuAdapterDrop(adapter.raw)

proc destroy*(device: NwgDevice) =
  ## Destroy a WebGPU device.
  if device.queue != WGPU_QUEUE_NULL:
    wgpuQueueDrop(device.queue)
  if device.raw != WGPU_DEVICE_NULL:
    wgpuDeviceDrop(device.raw)

proc `$`*(info: NwgAdapterInfo): string =
  result = "NwgAdapter: " & info.name & "\n"
  result &= "  Backend: " & $info.backendType & "\n"
  result &= "  Type: " & $info.adapterType & "\n"
  result &= "  Max Buffer Size: " & $(info.limits.maxBufferSize div (1024 * 1024)) & " MiB\n"
  result &= "  Max Workgroup Size: " & $info.limits.maxComputeWorkgroupSizeX & "x" &
            $info.limits.maxComputeWorkgroupSizeY & "x" & $info.limits.maxComputeWorkgroupSizeZ & "\n"
  result &= "  Max Invocations/Workgroup: " & $info.limits.maxComputeInvocationsPerWorkgroup

proc `$`*(adapter: NwgAdapter): string =
  $adapter.info

proc `$`*(device: NwgDevice): string =
  "NwgDevice(adapter=" & device.adapter.info.name & ")"

# Queue Operations
proc submitCommands*(device: NwgDevice, commandBuffer: WGPUCommandBuffer): NwgResult[void] =
  ## Submit a command buffer to the device queue.
  if device.queue == WGPU_QUEUE_NULL:
    return err[void](ekQueueOperationFailed, "Device has no queue")
  wgpuQueueSubmit(device.queue, 1, addr commandBuffer)
  ok()

proc writeBuffer*(device: NwgDevice, buffer: WGPUBuffer, offset: uint64,
                  data: pointer, size: csize_t): NwgResult[void] =
  ## Write data to a buffer through the device queue.
  if device.queue == WGPU_QUEUE_NULL:
    return err[void](ekQueueOperationFailed, "Device has no queue")
  wgpuQueueWriteBuffer(device.queue, buffer, offset, data, size)
  ok()

# Buffer Operations
type
  NwgBuffer* = ref object
    device*: NwgDevice
    raw*: WGPUBuffer
    size*: uint64
    usage*: WGPUBufferUsageFlags

  BufferUsage* = enum
    buNone = 0x00000000
    buMapRead = 0x00000001
    buMapWrite = 0x00000002
    buCopySrc = 0x00000004
    buCopyDst = 0x00000008
    buIndex = 0x00000010
    buVertex = 0x00000020
    buUniform = 0x00000040
    buStorage = 0x00000080
    buIndirect = 0x00000100
    buQueryResolve = 0x00000200

proc toFlags*(usages: set[BufferUsage]): WGPUBufferUsageFlags =
  ## Convert set of BufferUsage to flags.
  result = 0
  for u in usages:
    result = result or ord(u).WGPUFlags

proc createBuffer*(device: NwgDevice, size: uint64, usage: WGPUBufferUsageFlags,
                   mappedAtCreation: bool = false, label: string = ""): NwgResult[NwgBuffer] =
  ## Create a GPU buffer.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  var desc = WGPUBufferDescriptor(
    nextInChain: nil,
    label: labelView,
    usage: usage,
    size: size,
    mappedAtCreation: if mappedAtCreation: 1 else: 0
  )

  let rawBuffer = wgpuDeviceCreateBuffer(device.raw, addr desc)
  if rawBuffer == WGPU_BUFFER_NULL:
    return err[NwgBuffer](ekBufferCreationFailed, "Buffer creation returned null")

  var buffer = new(NwgBuffer)
  buffer.device = device
  buffer.raw = rawBuffer
  buffer.size = size
  buffer.usage = usage

  ok(buffer)

proc createStorageBuffer*(device: NwgDevice, size: uint64, label: string = ""): NwgResult[NwgBuffer] =
  ## Create a storage buffer (commonly used for compute shaders).
  let usage = toFlags({buStorage, buCopySrc, buCopyDst})
  createBuffer(device, size, usage, false, label)

proc createUniformBuffer*(device: NwgDevice, size: uint64, label: string = ""): NwgResult[NwgBuffer] =
  ## Create a uniform buffer.
  let usage = toFlags({buUniform, buCopyDst})
  createBuffer(device, size, usage, false, label)

proc createMappableBuffer*(device: NwgDevice, size: uint64, forReading: bool, label: string = ""): NwgResult[NwgBuffer] =
  ## Create a buffer that can be mapped for CPU access.
  var usage: WGPUBufferUsageFlags
  if forReading:
    usage = toFlags({buMapRead, buCopyDst})
  else:
    usage = toFlags({buMapWrite, buCopySrc})
  createBuffer(device, size, usage, false, label)

proc destroy*(buffer: NwgBuffer) =
  ## Destroy a GPU buffer.
  if buffer.raw != WGPU_BUFFER_NULL:
    wgpuBufferDestroy(buffer.raw)
    wgpuBufferDrop(buffer.raw)

proc `$`*(buffer: NwgBuffer): string =
  "NwgBuffer(size=" & $buffer.size & " bytes)"

# Shader Module Operations
type
  NwgShaderModule* = ref object
    device*: NwgDevice
    raw*: WGPUShaderModule
    label*: string

proc createShaderModule*(device: NwgDevice, wgslCode: string, label: string = ""): NwgResult[NwgShaderModule] =
  ## Create a shader module from WGSL source code.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  # Create WGSL source chain
  var wgslSource = WGPUShaderSourceWGSL(
    chain: WGPUChainedStruct(
      next: nil,
      sType: ord(WGPUSType_ShaderSourceWGSL).uint32
    ),
    code: WGPUStringView(data: wgslCode.cstring, length: wgslCode.len.csize_t)
  )

  var desc = WGPUShaderModuleDescriptor(
    nextInChain: cast[ptr WGPUChainedStruct](addr wgslSource),
    label: labelView
  )

  let rawModule = wgpuDeviceCreateShaderModule(device.raw, addr desc)
  if rawModule == WGPU_SHADER_NULL:
    return err[NwgShaderModule](ekShaderCompilationFailed, "Shader module creation returned null")

  var module = new(NwgShaderModule)
  module.device = device
  module.raw = rawModule
  module.label = label

  ok(module)

proc destroy*(module: NwgShaderModule) =
  ## Destroy a shader module.
  if module.raw != WGPU_SHADER_NULL:
    wgpuShaderModuleDrop(module.raw)

proc `$`*(module: NwgShaderModule): string =
  if module.label.len > 0:
    "NwgShaderModule(label=" & module.label & ")"
  else:
    "NwgShaderModule()"

# Bind Group Layout Operations
type
  NwgBindGroupLayout* = ref object
    device*: NwgDevice
    raw*: WGPUBindGroupLayout

  BindGroupLayoutEntry* = object
    binding*: uint32
    visibility*: WGPUShaderStageFlags
    bufferType*: WGPUBufferBindingType
    minBindingSize*: uint64

proc createBindGroupLayout*(device: NwgDevice, entries: openArray[BindGroupLayoutEntry],
                            label: string = ""): NwgResult[NwgBindGroupLayout] =
  ## Create a bind group layout.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  var wgpuEntries = newSeq[WGPUBindGroupLayoutEntry](entries.len)
  for i, e in entries:
    wgpuEntries[i] = WGPUBindGroupLayoutEntry(
      nextInChain: nil,
      binding: e.binding,
      visibility: e.visibility,
      buffer: WGPUBufferBindingLayout(
        nextInChain: nil,
        `type`: e.bufferType,
        hasDynamicOffset: 0,
        minBindingSize: e.minBindingSize
      ),
      sampler: WGPUSamplerBindingLayout(
        nextInChain: nil,
        `type`: WGPUSamplerBindingType_BindingNotUsed
      ),
      texture: WGPUTextureBindingLayout(
        nextInChain: nil,
        sampleType: WGPUTextureSampleType_BindingNotUsed,
        viewDimension: WGPUTextureViewDimension_Undefined,
        multisampled: 0
      ),
      storageTexture: WGPUStorageTextureBindingLayout(
        nextInChain: nil,
        access: WGPUStorageTextureAccess_BindingNotUsed,
        format: WGPUTextureFormat_Undefined,
        viewDimension: WGPUTextureViewDimension_Undefined
      )
    )

  var desc = WGPUBindGroupLayoutDescriptor(
    nextInChain: nil,
    label: labelView,
    entryCount: entries.len.csize_t,
    entries: if entries.len > 0: addr wgpuEntries[0] else: nil
  )

  let rawLayout = wgpuDeviceCreateBindGroupLayout(device.raw, addr desc)
  if rawLayout == cast[WGPUBindGroupLayout](nil):
    return err[NwgBindGroupLayout](ekLayoutCreationFailed, "Bind group layout creation returned null")

  var layout = new(NwgBindGroupLayout)
  layout.device = device
  layout.raw = rawLayout

  ok(layout)

proc destroy*(layout: NwgBindGroupLayout) =
  if layout.raw != cast[WGPUBindGroupLayout](nil):
    wgpuBindGroupLayoutDrop(layout.raw)

# Bind Group Operations
type
  NwgBindGroup* = ref object
    device*: NwgDevice
    raw*: WGPUBindGroup

  BindGroupEntry* = object
    binding*: uint32
    buffer*: NwgBuffer
    offset*: uint64
    size*: uint64

proc createBindGroup*(device: NwgDevice, layout: NwgBindGroupLayout,
                      entries: openArray[BindGroupEntry], label: string = ""): NwgResult[NwgBindGroup] =
  ## Create a bind group.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  var wgpuEntries = newSeq[WGPUBindGroupEntry](entries.len)
  for i, e in entries:
    wgpuEntries[i] = WGPUBindGroupEntry(
      nextInChain: nil,
      binding: e.binding,
      buffer: e.buffer.raw,
      offset: e.offset,
      size: e.size,
      sampler: cast[WGPUSampler](nil),
      textureView: cast[WGPUTextureView](nil)
    )

  var desc = WGPUBindGroupDescriptor(
    nextInChain: nil,
    label: labelView,
    layout: layout.raw,
    entryCount: entries.len.csize_t,
    entries: if entries.len > 0: addr wgpuEntries[0] else: nil
  )

  let rawBindGroup = wgpuDeviceCreateBindGroup(device.raw, addr desc)
  if rawBindGroup == cast[WGPUBindGroup](nil):
    return err[NwgBindGroup](ekBindGroupCreationFailed, "Bind group creation returned null")

  var bindGroup = new(NwgBindGroup)
  bindGroup.device = device
  bindGroup.raw = rawBindGroup

  ok(bindGroup)

proc destroy*(bindGroup: NwgBindGroup) =
  if bindGroup.raw != cast[WGPUBindGroup](nil):
    wgpuBindGroupDrop(bindGroup.raw)

# Pipeline Layout Operations
type
  NwgPipelineLayout* = ref object
    device*: NwgDevice
    raw*: WGPUPipelineLayout

proc createPipelineLayout*(device: NwgDevice, bindGroupLayouts: openArray[NwgBindGroupLayout],
                           label: string = ""): NwgResult[NwgPipelineLayout] =
  ## Create a pipeline layout.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  var rawLayouts = newSeq[WGPUBindGroupLayout](bindGroupLayouts.len)
  for i, l in bindGroupLayouts:
    rawLayouts[i] = l.raw

  var desc = WGPUPipelineLayoutDescriptor(
    nextInChain: nil,
    label: labelView,
    bindGroupLayoutCount: bindGroupLayouts.len.csize_t,
    bindGroupLayouts: if bindGroupLayouts.len > 0: addr rawLayouts[0] else: nil
  )

  let rawLayout = wgpuDeviceCreatePipelineLayout(device.raw, addr desc)
  if rawLayout == cast[WGPUPipelineLayout](nil):
    return err[NwgPipelineLayout](ekLayoutCreationFailed, "Pipeline layout creation returned null")

  var layout = new(NwgPipelineLayout)
  layout.device = device
  layout.raw = rawLayout

  ok(layout)

proc destroy*(layout: NwgPipelineLayout) =
  if layout.raw != cast[WGPUPipelineLayout](nil):
    wgpuPipelineLayoutDrop(layout.raw)

# Compute Pipeline Operations
type
  NwgComputePipeline* = ref object
    device*: NwgDevice
    raw*: WGPUComputePipeline

proc createComputePipeline*(device: NwgDevice, shader: NwgShaderModule,
                            entryPoint: string = "main",
                            layout: NwgPipelineLayout = nil,
                            label: string = ""): NwgResult[NwgComputePipeline] =
  ## Create a compute pipeline.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  let entryPointView = WGPUStringView(data: entryPoint.cstring, length: entryPoint.len.csize_t)

  var desc = WGPUComputePipelineDescriptor(
    nextInChain: nil,
    label: labelView,
    layout: if layout != nil: layout.raw else: cast[WGPUPipelineLayout](nil),
    compute: WGPUProgrammableStageDescriptor(
      nextInChain: nil,
      module: shader.raw,
      entryPoint: entryPointView,
      constantCount: 0,
      constants: nil
    )
  )

  let rawPipeline = wgpuDeviceCreateComputePipeline(device.raw, addr desc)
  if rawPipeline == WGPU_PIPELINE_NULL:
    return err[NwgComputePipeline](ekPipelineCreationFailed, "Compute pipeline creation returned null")

  var pipeline = new(NwgComputePipeline)
  pipeline.device = device
  pipeline.raw = rawPipeline

  ok(pipeline)

proc destroy*(pipeline: NwgComputePipeline) =
  if pipeline.raw != WGPU_PIPELINE_NULL:
    wgpuComputePipelineDrop(pipeline.raw)

proc getBindGroupLayout*(pipeline: NwgComputePipeline, groupIndex: uint32): NwgResult[NwgBindGroupLayout] =
  ## Get the auto-generated bind group layout at the given index from the pipeline.
  let rawLayout = wgpuComputePipelineGetBindGroupLayout(pipeline.raw, groupIndex)
  if rawLayout == cast[WGPUBindGroupLayout](nil):
    return err[NwgBindGroupLayout](ekLayoutCreationFailed, "Failed to get bind group layout from pipeline")

  var layout = new(NwgBindGroupLayout)
  layout.device = pipeline.device
  layout.raw = rawLayout

  ok(layout)

proc `$`*(pipeline: NwgComputePipeline): string =
  "NwgComputePipeline()"

# Command Encoder Operations
type
  NwgCommandEncoder* = ref object
    device*: NwgDevice
    raw*: WGPUCommandEncoder

  NwgComputePass* = ref object
    encoder*: NwgCommandEncoder
    raw*: WGPUComputePassEncoder

proc createCommandEncoder*(device: NwgDevice, label: string = ""): NwgResult[NwgCommandEncoder] =
  ## Create a command encoder.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  var desc = WGPUCommandEncoderDescriptor(
    nextInChain: nil,
    label: labelView
  )

  let rawEncoder = wgpuDeviceCreateCommandEncoder(device.raw, addr desc)
  if rawEncoder == WGPU_COMMAND_ENCODER_NULL:
    return err[NwgCommandEncoder](ekCommandEncoderCreationFailed, "Command encoder creation returned null")

  var encoder = new(NwgCommandEncoder)
  encoder.device = device
  encoder.raw = rawEncoder

  ok(encoder)

proc beginComputePass*(encoder: NwgCommandEncoder, label: string = ""): NwgResult[NwgComputePass] =
  ## Begin a compute pass.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  var desc = WGPUComputePassDescriptor(
    nextInChain: nil,
    label: labelView,
    timestampWrites: nil
  )

  let rawPass = wgpuCommandEncoderBeginComputePass(encoder.raw, addr desc)
  if rawPass == WGPU_COMPUTE_PASS_ENCODER_NULL:
    return err[NwgComputePass](ekComputePassCreationFailed, "Compute pass creation returned null")

  var pass = new(NwgComputePass)
  pass.encoder = encoder
  pass.raw = rawPass

  ok(pass)

proc setPipeline*(pass: NwgComputePass, pipeline: NwgComputePipeline) =
  ## Set the compute pipeline for this pass.
  wgpuComputePassEncoderSetPipeline(pass.raw, pipeline.raw)

proc setBindGroup*(pass: NwgComputePass, groupIndex: uint32, bindGroup: NwgBindGroup) =
  ## Set a bind group for this pass.
  wgpuComputePassEncoderSetBindGroup(pass.raw, groupIndex, bindGroup.raw, 0, nil)

proc dispatchWorkgroups*(pass: NwgComputePass, x: uint32, y: uint32 = 1, z: uint32 = 1) =
  ## Dispatch compute workgroups.
  wgpuComputePassEncoderDispatchWorkgroups(pass.raw, x, y, z)

proc endPass*(pass: NwgComputePass) =
  ## End the compute pass.
  wgpuComputePassEncoderEnd(pass.raw)

proc finish*(encoder: NwgCommandEncoder, label: string = ""): NwgResult[WGPUCommandBuffer] =
  ## Finish encoding and get the command buffer.
  var labelView = WGPUStringView(data: nil, length: 0)
  if label.len > 0:
    labelView = WGPUStringView(data: label.cstring, length: label.len.csize_t)

  var desc = WGPUCommandBufferDescriptor(
    nextInChain: nil,
    label: labelView
  )

  let rawBuffer = wgpuCommandEncoderFinish(encoder.raw, addr desc)
  if rawBuffer == WGPU_COMMAND_BUFFER_NULL:
    return err[WGPUCommandBuffer](ekCommandBufferCreationFailed, "Command buffer creation returned null")

  ok(rawBuffer)
