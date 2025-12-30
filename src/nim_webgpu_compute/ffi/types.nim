## WebGPU API FFI Types
##
## Low-level type definitions for wgpu-native bindings.

type
  # Opaque handle types
  WGPUInstance* = distinct pointer
  WGPUAdapter* = distinct pointer
  WGPUDevice* = distinct pointer
  WGPUQueue* = distinct pointer
  WGPUBuffer* = distinct pointer
  WGPUTexture* = distinct pointer
  WGPUTextureView* = distinct pointer
  WGPUSampler* = distinct pointer
  WGPUBindGroupLayout* = distinct pointer
  WGPUBindGroup* = distinct pointer
  WGPUPipelineLayout* = distinct pointer
  WGPUShaderModule* = distinct pointer
  WGPUComputePipeline* = distinct pointer
  WGPURenderPipeline* = distinct pointer
  WGPUCommandEncoder* = distinct pointer
  WGPUComputePassEncoder* = distinct pointer
  WGPURenderPassEncoder* = distinct pointer
  WGPURenderBundleEncoder* = distinct pointer
  WGPUCommandBuffer* = distinct pointer
  WGPUQuerySet* = distinct pointer
  WGPURenderBundle* = distinct pointer
  WGPUSurface* = distinct pointer

  WGPUBool* = uint32
  WGPUFlags* = uint32

  ## String view (wgpu-native 27.x)
  WGPUStringView* = object
    data*: cstring
    length*: csize_t

  ## Future (wgpu-native 27.x async API)
  WGPUFuture* = object
    id*: uint64

  ## Callback mode
  WGPUCallbackMode* {.size: sizeof(cint).} = enum
    WGPUCallbackMode_WaitAnyOnly = 0x00000001
    WGPUCallbackMode_AllowProcessEvents = 0x00000002
    WGPUCallbackMode_AllowSpontaneous = 0x00000003

  ## Chained struct (for extensions)
  WGPUChainedStruct* = object
    next*: pointer
    sType*: uint32

  ## Request status (wgpu-native 27.x values)
  WGPURequestAdapterStatus* {.size: sizeof(cint).} = enum
    WGPURequestAdapterStatus_Success = 0x00000001
    WGPURequestAdapterStatus_InstanceDropped = 0x00000002
    WGPURequestAdapterStatus_Unavailable = 0x00000003
    WGPURequestAdapterStatus_Error = 0x00000004
    WGPURequestAdapterStatus_Unknown = 0x00000005

  WGPURequestDeviceStatus* {.size: sizeof(cint).} = enum
    WGPURequestDeviceStatus_Success = 0x00000001
    WGPURequestDeviceStatus_InstanceDropped = 0x00000002
    WGPURequestDeviceStatus_Error = 0x00000003
    WGPURequestDeviceStatus_Unknown = 0x00000004

  ## Buffer map status
  WGPUBufferMapAsyncStatus* {.size: sizeof(cint).} = enum
    WGPUBufferMapAsyncStatus_Success = 0
    WGPUBufferMapAsyncStatus_ValidationError = 1
    WGPUBufferMapAsyncStatus_Unknown = 2
    WGPUBufferMapAsyncStatus_DeviceLost = 3
    WGPUBufferMapAsyncStatus_DestroyedBeforeCallback = 4
    WGPUBufferMapAsyncStatus_UnmappedBeforeCallback = 5
    WGPUBufferMapAsyncStatus_MappingAlreadyPending = 6
    WGPUBufferMapAsyncStatus_OffsetOutOfRange = 7
    WGPUBufferMapAsyncStatus_SizeOutOfRange = 8

  ## Error type
  WGPUErrorType* {.size: sizeof(cint).} = enum
    WGPUErrorType_NoError = 0
    WGPUErrorType_Validation = 1
    WGPUErrorType_OutOfMemory = 2
    WGPUErrorType_Internal = 3
    WGPUErrorType_Unknown = 4
    WGPUErrorType_DeviceLost = 5

  ## Device lost reason
  WGPUDeviceLostReason* {.size: sizeof(cint).} = enum
    WGPUDeviceLostReason_Unknown = 0
    WGPUDeviceLostReason_Destroyed = 1

  ## Adapter type
  WGPUAdapterType* {.size: sizeof(cint).} = enum
    WGPUAdapterType_DiscreteGPU = 0
    WGPUAdapterType_IntegratedGPU = 1
    WGPUAdapterType_CPU = 2
    WGPUAdapterType_Unknown = 3

  ## Backend type
  WGPUBackendType* {.size: sizeof(cint).} = enum
    WGPUBackendType_Undefined = 0
    WGPUBackendType_Null = 1
    WGPUBackendType_WebGPU = 2
    WGPUBackendType_D3D11 = 3
    WGPUBackendType_D3D12 = 4
    WGPUBackendType_Metal = 5
    WGPUBackendType_Vulkan = 6
    WGPUBackendType_OpenGL = 7
    WGPUBackendType_OpenGLES = 8

  ## Power preference
  WGPUPowerPreference* {.size: sizeof(cint).} = enum
    WGPUPowerPreference_Undefined = 0
    WGPUPowerPreference_LowPower = 1
    WGPUPowerPreference_HighPerformance = 2

  ## Buffer usage
  WGPUBufferUsage* {.size: sizeof(cuint).} = enum
    WGPUBufferUsage_None = 0x00000000
    WGPUBufferUsage_MapRead = 0x00000001
    WGPUBufferUsage_MapWrite = 0x00000002
    WGPUBufferUsage_CopySrc = 0x00000004
    WGPUBufferUsage_CopyDst = 0x00000008
    WGPUBufferUsage_Index = 0x00000010
    WGPUBufferUsage_Vertex = 0x00000020
    WGPUBufferUsage_Uniform = 0x00000040
    WGPUBufferUsage_Storage = 0x00000080
    WGPUBufferUsage_Indirect = 0x00000100
    WGPUBufferUsage_QueryResolve = 0x00000200

  WGPUBufferUsageFlags* = WGPUFlags

  ## Map mode
  WGPUMapMode* {.size: sizeof(cuint).} = enum
    WGPUMapMode_None = 0x00000000
    WGPUMapMode_Read = 0x00000001
    WGPUMapMode_Write = 0x00000002

  WGPUMapModeFlags* = WGPUFlags

  ## Shader stage
  WGPUShaderStage* {.size: sizeof(cuint).} = enum
    WGPUShaderStage_None = 0x00000000
    WGPUShaderStage_Vertex = 0x00000001
    WGPUShaderStage_Fragment = 0x00000002
    WGPUShaderStage_Compute = 0x00000004

  WGPUShaderStageFlags* = WGPUFlags

  ## Buffer binding type (wgpu-native 27.x values)
  WGPUBufferBindingType* {.size: sizeof(cint).} = enum
    WGPUBufferBindingType_BindingNotUsed = 0x00000000
    WGPUBufferBindingType_Undefined = 0x00000001
    WGPUBufferBindingType_Uniform = 0x00000002
    WGPUBufferBindingType_Storage = 0x00000003
    WGPUBufferBindingType_ReadOnlyStorage = 0x00000004

  ## Query type
  WGPUQueryType* {.size: sizeof(cint).} = enum
    WGPUQueryType_Occlusion = 0
    WGPUQueryType_Timestamp = 1

  ## Feature name (subset)
  WGPUFeatureName* {.size: sizeof(cint).} = enum
    WGPUFeatureName_Undefined = 0x00000000
    WGPUFeatureName_DepthClipControl = 0x00000001
    WGPUFeatureName_Depth32FloatStencil8 = 0x00000002
    WGPUFeatureName_TimestampQuery = 0x00000003
    WGPUFeatureName_TextureCompressionBC = 0x00000004
    WGPUFeatureName_TextureCompressionETC2 = 0x00000005
    WGPUFeatureName_TextureCompressionASTC = 0x00000006
    WGPUFeatureName_IndirectFirstInstance = 0x00000007
    WGPUFeatureName_ShaderF16 = 0x00000008
    WGPUFeatureName_RG11B10UfloatRenderable = 0x00000009
    WGPUFeatureName_BGRA8UnormStorage = 0x0000000A
    WGPUFeatureName_Float32Filterable = 0x0000000B

  ## Callback types (wgpu-native 27.x with 5 parameters)
  WGPURequestAdapterCallback* = proc(status: WGPURequestAdapterStatus,
                                      adapter: WGPUAdapter,
                                      message: WGPUStringView,
                                      userdata1: pointer,
                                      userdata2: pointer) {.cdecl.}

  WGPURequestDeviceCallback* = proc(status: WGPURequestDeviceStatus,
                                     device: WGPUDevice,
                                     message: WGPUStringView,
                                     userdata1: pointer,
                                     userdata2: pointer) {.cdecl.}

  WGPUBufferMapCallback* = proc(status: WGPUBufferMapAsyncStatus,
                                 userdata: pointer) {.cdecl.}

  ## Callback info structs (wgpu-native 27.x)
  WGPURequestDeviceCallbackInfo* = object
    nextInChain*: ptr WGPUChainedStruct
    mode*: WGPUCallbackMode
    callback*: WGPURequestDeviceCallback
    userdata1*: pointer
    userdata2*: pointer

  ## Descriptor structs
  WGPUBufferDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView
    usage*: WGPUBufferUsageFlags
    size*: uint64
    mappedAtCreation*: WGPUBool

  WGPUShaderModuleDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView

  WGPUShaderSourceWGSL* = object
    chain*: WGPUChainedStruct
    code*: WGPUStringView

  ## SType values for chained structs
  WGPUSType* {.size: sizeof(uint32).} = enum
    WGPUSType_ShaderSourceSPIRV = 0x00000001
    WGPUSType_ShaderSourceWGSL = 0x00000002

  ## Buffer binding layout
  WGPUBufferBindingLayout* = object
    nextInChain*: ptr WGPUChainedStruct
    `type`*: WGPUBufferBindingType
    hasDynamicOffset*: WGPUBool
    minBindingSize*: uint64

  ## Sampler binding type
  WGPUSamplerBindingType* {.size: sizeof(cint).} = enum
    WGPUSamplerBindingType_BindingNotUsed = 0x00000000
    WGPUSamplerBindingType_Undefined = 0x00000001
    WGPUSamplerBindingType_Filtering = 0x00000002
    WGPUSamplerBindingType_NonFiltering = 0x00000003

  ## Texture sample type
  WGPUTextureSampleType* {.size: sizeof(cint).} = enum
    WGPUTextureSampleType_BindingNotUsed = 0x00000000
    WGPUTextureSampleType_Undefined = 0x00000001
    WGPUTextureSampleType_Float = 0x00000002
    WGPUTextureSampleType_UnfilterableFloat = 0x00000003
    WGPUTextureSampleType_Depth = 0x00000004
    WGPUTextureSampleType_Sint = 0x00000005
    WGPUTextureSampleType_Uint = 0x00000006

  ## Texture view dimension
  WGPUTextureViewDimension* {.size: sizeof(cint).} = enum
    WGPUTextureViewDimension_Undefined = 0x00000000
    WGPUTextureViewDimension_1D = 0x00000001
    WGPUTextureViewDimension_2D = 0x00000002
    WGPUTextureViewDimension_2DArray = 0x00000003
    WGPUTextureViewDimension_Cube = 0x00000004
    WGPUTextureViewDimension_CubeArray = 0x00000005
    WGPUTextureViewDimension_3D = 0x00000006

  ## Storage texture access
  WGPUStorageTextureAccess* {.size: sizeof(cint).} = enum
    WGPUStorageTextureAccess_BindingNotUsed = 0x00000000
    WGPUStorageTextureAccess_Undefined = 0x00000001
    WGPUStorageTextureAccess_WriteOnly = 0x00000002
    WGPUStorageTextureAccess_ReadOnly = 0x00000003
    WGPUStorageTextureAccess_ReadWrite = 0x00000004

  ## Texture format (subset)
  WGPUTextureFormat* {.size: sizeof(cint).} = enum
    WGPUTextureFormat_Undefined = 0x00000000

  ## Sampler binding layout
  WGPUSamplerBindingLayout* = object
    nextInChain*: ptr WGPUChainedStruct
    `type`*: WGPUSamplerBindingType

  ## Texture binding layout
  WGPUTextureBindingLayout* = object
    nextInChain*: ptr WGPUChainedStruct
    sampleType*: WGPUTextureSampleType
    viewDimension*: WGPUTextureViewDimension
    multisampled*: WGPUBool

  ## Storage texture binding layout
  WGPUStorageTextureBindingLayout* = object
    nextInChain*: ptr WGPUChainedStruct
    access*: WGPUStorageTextureAccess
    format*: WGPUTextureFormat
    viewDimension*: WGPUTextureViewDimension

  ## Bind group layout entry
  WGPUBindGroupLayoutEntry* = object
    nextInChain*: ptr WGPUChainedStruct
    binding*: uint32
    visibility*: WGPUShaderStageFlags
    buffer*: WGPUBufferBindingLayout
    sampler*: WGPUSamplerBindingLayout
    texture*: WGPUTextureBindingLayout
    storageTexture*: WGPUStorageTextureBindingLayout

  ## Bind group layout descriptor
  WGPUBindGroupLayoutDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView
    entryCount*: csize_t
    entries*: ptr WGPUBindGroupLayoutEntry

  ## Bind group entry
  WGPUBindGroupEntry* = object
    nextInChain*: ptr WGPUChainedStruct
    binding*: uint32
    buffer*: WGPUBuffer
    offset*: uint64
    size*: uint64
    sampler*: WGPUSampler
    textureView*: WGPUTextureView

  ## Bind group descriptor
  WGPUBindGroupDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView
    layout*: WGPUBindGroupLayout
    entryCount*: csize_t
    entries*: ptr WGPUBindGroupEntry

  ## Pipeline layout descriptor
  WGPUPipelineLayoutDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView
    bindGroupLayoutCount*: csize_t
    bindGroupLayouts*: ptr WGPUBindGroupLayout

  ## Programmable stage descriptor
  WGPUProgrammableStageDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    module*: WGPUShaderModule
    entryPoint*: WGPUStringView
    constantCount*: csize_t
    constants*: pointer  # WGPUConstantEntry*

  ## Compute pipeline descriptor
  WGPUComputePipelineDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView
    layout*: WGPUPipelineLayout
    compute*: WGPUProgrammableStageDescriptor

  ## Command encoder descriptor
  WGPUCommandEncoderDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView

  ## Command buffer descriptor
  WGPUCommandBufferDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView

  ## Compute pass descriptor
  WGPUComputePassDescriptor* = object
    nextInChain*: ptr WGPUChainedStruct
    label*: WGPUStringView
    timestampWrites*: pointer  # WGPUComputePassTimestampWrites*

  ## Limits (matches wgpu-native 27.x WGPULimits struct)
  WGPULimits* = object
    nextInChain*: pointer  # WGPUChainedStructOut*
    maxTextureDimension1D*: uint32
    maxTextureDimension2D*: uint32
    maxTextureDimension3D*: uint32
    maxTextureArrayLayers*: uint32
    maxBindGroups*: uint32
    maxBindGroupsPlusVertexBuffers*: uint32
    maxBindingsPerBindGroup*: uint32
    maxDynamicUniformBuffersPerPipelineLayout*: uint32
    maxDynamicStorageBuffersPerPipelineLayout*: uint32
    maxSampledTexturesPerShaderStage*: uint32
    maxSamplersPerShaderStage*: uint32
    maxStorageBuffersPerShaderStage*: uint32
    maxStorageTexturesPerShaderStage*: uint32
    maxUniformBuffersPerShaderStage*: uint32
    maxUniformBufferBindingSize*: uint64
    maxStorageBufferBindingSize*: uint64
    minUniformBufferOffsetAlignment*: uint32
    minStorageBufferOffsetAlignment*: uint32
    maxVertexBuffers*: uint32
    maxBufferSize*: uint64
    maxVertexAttributes*: uint32
    maxVertexBufferArrayStride*: uint32
    maxInterStageShaderVariables*: uint32
    maxColorAttachments*: uint32
    maxColorAttachmentBytesPerSample*: uint32
    maxComputeWorkgroupStorageSize*: uint32
    maxComputeInvocationsPerWorkgroup*: uint32
    maxComputeWorkgroupSizeX*: uint32
    maxComputeWorkgroupSizeY*: uint32
    maxComputeWorkgroupSizeZ*: uint32
    maxComputeWorkgroupsPerDimension*: uint32

# Null handles
const
  WGPU_INSTANCE_NULL* = WGPUInstance(nil)
  WGPU_ADAPTER_NULL* = WGPUAdapter(nil)
  WGPU_DEVICE_NULL* = WGPUDevice(nil)
  WGPU_QUEUE_NULL* = WGPUQueue(nil)
  WGPU_BUFFER_NULL* = WGPUBuffer(nil)
  WGPU_PIPELINE_NULL* = WGPUComputePipeline(nil)
  WGPU_SHADER_NULL* = WGPUShaderModule(nil)
  WGPU_COMMAND_ENCODER_NULL* = WGPUCommandEncoder(nil)
  WGPU_COMPUTE_PASS_ENCODER_NULL* = WGPUComputePassEncoder(nil)
  WGPU_COMMAND_BUFFER_NULL* = WGPUCommandBuffer(nil)
  WGPU_QUERY_SET_NULL* = WGPUQuerySet(nil)

# Equality operators for all handle types
proc `==`*(a, b: WGPUInstance): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUAdapter): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUDevice): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUQueue): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUBuffer): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUTexture): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUTextureView): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUSampler): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUBindGroupLayout): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUBindGroup): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUPipelineLayout): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUShaderModule): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUComputePipeline): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPURenderPipeline): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUCommandEncoder): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUComputePassEncoder): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPURenderPassEncoder): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPURenderBundleEncoder): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUCommandBuffer): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUQuerySet): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPURenderBundle): bool = cast[pointer](a) == cast[pointer](b)
proc `==`*(a, b: WGPUSurface): bool = cast[pointer](a) == cast[pointer](b)

# String representation
proc `$`*(s: WGPURequestAdapterStatus): string =
  case s
  of WGPURequestAdapterStatus_Success: "Success"
  of WGPURequestAdapterStatus_InstanceDropped: "InstanceDropped"
  of WGPURequestAdapterStatus_Unavailable: "Unavailable"
  of WGPURequestAdapterStatus_Error: "Error"
  of WGPURequestAdapterStatus_Unknown: "Unknown"

proc `$`*(s: WGPURequestDeviceStatus): string =
  case s
  of WGPURequestDeviceStatus_Success: "Success"
  of WGPURequestDeviceStatus_InstanceDropped: "InstanceDropped"
  of WGPURequestDeviceStatus_Error: "Error"
  of WGPURequestDeviceStatus_Unknown: "Unknown"

proc `$`*(t: WGPUBackendType): string =
  case t
  of WGPUBackendType_Vulkan: "Vulkan"
  of WGPUBackendType_Metal: "Metal"
  of WGPUBackendType_D3D12: "D3D12"
  of WGPUBackendType_D3D11: "D3D11"
  of WGPUBackendType_OpenGL: "OpenGL"
  of WGPUBackendType_WebGPU: "WebGPU"
  else: "Unknown"

proc `$`*(e: WGPUErrorType): string =
  case e
  of WGPUErrorType_NoError: "NoError"
  of WGPUErrorType_Validation: "Validation"
  of WGPUErrorType_OutOfMemory: "OutOfMemory"
  of WGPUErrorType_Internal: "Internal"
  of WGPUErrorType_DeviceLost: "DeviceLost"
  of WGPUErrorType_Unknown: "Unknown"
