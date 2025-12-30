## WebGPU Compute Error Handling

import ffi/types

type
  NwgErrorKind* = enum
    ekInstanceCreationFailed = "Instance creation failed"
    ekAdapterNotFound = "Adapter not found"
    ekDeviceCreationFailed = "Device creation failed"
    ekQueueOperationFailed = "Queue operation failed"
    ekOutOfMemory = "Out of memory"
    ekBufferCreationFailed = "Buffer creation failed"
    ekShaderCompilationFailed = "Shader compilation failed"
    ekPipelineCreationFailed = "Pipeline creation failed"
    ekLayoutCreationFailed = "Layout creation failed"
    ekBindGroupCreationFailed = "Bind group creation failed"
    ekCommandEncoderCreationFailed = "Command encoder creation failed"
    ekComputePassCreationFailed = "Compute pass creation failed"
    ekCommandBufferCreationFailed = "Command buffer creation failed"
    ekQuerySetCreationFailed = "Query set creation failed"
    ekInvalidWGSL = "Invalid WGSL code"
    ekBufferMapFailed = "Buffer map failed"
    ekBufferNotMapped = "Buffer not mapped"
    ekInvalidSize = "Invalid size"
    ekValidationError = "Validation error"
    ekDeviceLost = "Device lost"

    # Indirect dispatch errors
    ekIndirectBufferInvalid = "Invalid indirect buffer"
    ekIndirectOffsetInvalid = "Invalid indirect offset"
    ekIndirectBufferUsageMissing = "Buffer missing Indirect usage flag"

    ekUnknown = "Unknown WebGPU error"

  NwgError* = object
    kind*: NwgErrorKind
    message*: string

  NwgResult*[T] = object
    case isOk*: bool
    of true:
      value*: T
    of false:
      error*: NwgError

proc ok*[T](value: T): NwgResult[T] =
  NwgResult[T](isOk: true, value: value)

proc ok*(): NwgResult[void] =
  NwgResult[void](isOk: true)

proc err*[T](kind: NwgErrorKind, message: string = ""): NwgResult[T] =
  let msg = if message.len > 0: message else: $kind
  NwgResult[T](isOk: false, error: NwgError(kind: kind, message: msg))

proc err*[T](e: NwgError): NwgResult[T] =
  NwgResult[T](isOk: false, error: e)

proc isErr*[T](r: NwgResult[T]): bool = not r.isOk

proc get*[T](r: NwgResult[T]): T =
  if r.isOk: r.value
  else: raise newException(ValueError, "NwgResult error: " & r.error.message)

proc getOr*[T](r: NwgResult[T], default: T): T =
  if r.isOk: r.value else: default

proc map*[T, U](r: NwgResult[T], f: proc(v: T): U): NwgResult[U] =
  if r.isOk: ok(f(r.value)) else: err[U](r.error)

proc flatMap*[T, U](r: NwgResult[T], f: proc(v: T): NwgResult[U]): NwgResult[U] =
  if r.isOk: f(r.value) else: err[U](r.error)

proc errorTypeToNwg*(et: WGPUErrorType): NwgResult[void] =
  case et
  of WGPUErrorType_NoError: ok()
  of WGPUErrorType_Validation: err[void](ekValidationError)
  of WGPUErrorType_OutOfMemory: err[void](ekOutOfMemory)
  of WGPUErrorType_DeviceLost: err[void](ekDeviceLost)
  else: err[void](ekUnknown, "WebGPU error: " & $et)

proc adapterStatusToNwg*(s: WGPURequestAdapterStatus): NwgResult[void] =
  case s
  of WGPURequestAdapterStatus_Success: ok()
  of WGPURequestAdapterStatus_Unavailable: err[void](ekAdapterNotFound)
  of WGPURequestAdapterStatus_InstanceDropped: err[void](ekUnknown, "Instance was dropped")
  of WGPURequestAdapterStatus_Error: err[void](ekUnknown, "Adapter request error")
  of WGPURequestAdapterStatus_Unknown: err[void](ekUnknown, "Unknown adapter status")

proc deviceStatusToNwg*(s: WGPURequestDeviceStatus): NwgResult[void] =
  case s
  of WGPURequestDeviceStatus_Success: ok()
  of WGPURequestDeviceStatus_InstanceDropped: err[void](ekDeviceCreationFailed, "Instance was dropped")
  of WGPURequestDeviceStatus_Error: err[void](ekDeviceCreationFailed, "Device request error")
  of WGPURequestDeviceStatus_Unknown: err[void](ekDeviceCreationFailed, "Unknown device status")

proc bufferMapStatusToNwg*(s: WGPUBufferMapAsyncStatus): NwgResult[void] =
  case s
  of WGPUBufferMapAsyncStatus_Success: ok()
  of WGPUBufferMapAsyncStatus_ValidationError: err[void](ekValidationError)
  of WGPUBufferMapAsyncStatus_DeviceLost: err[void](ekDeviceLost)
  else: err[void](ekBufferMapFailed, "Buffer map failed: " & $s)

proc `$`*(e: NwgError): string =
  result = $e.kind
  if e.message.len > 0 and e.message != $e.kind:
    result &= ": " & e.message

proc `$`*[T](r: NwgResult[T]): string =
  if r.isOk:
    when T is void: "Ok()" else: "Ok(" & $r.value & ")"
  else: "Err(" & $r.error & ")"
