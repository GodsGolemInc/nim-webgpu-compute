## WebGPU Buffer Management
##
## High-level API for WebGPU buffer operations.

import strutils
import ffi/types
import ffi/wgpu
import errors
import device

type
  WgBufferUsage* = enum
    wbuMapRead = 0x0001      ## Buffer can be mapped for reading
    wbuMapWrite = 0x0002     ## Buffer can be mapped for writing
    wbuCopySrc = 0x0004      ## Buffer can be used as copy source
    wbuCopyDst = 0x0008      ## Buffer can be used as copy destination
    wbuIndex = 0x0010        ## Buffer can be used as index buffer
    wbuVertex = 0x0020       ## Buffer can be used as vertex buffer
    wbuUniform = 0x0040      ## Buffer can be used as uniform buffer
    wbuStorage = 0x0080      ## Buffer can be used as storage buffer
    wbuIndirect = 0x0100     ## Buffer can be used for indirect commands
    wbuQueryResolve = 0x0200 ## Buffer can be used for query resolve

  WgBuffer* = ref object
    device*: NwgDevice
    handle*: WGPUBuffer
    size*: uint64
    usage*: set[WgBufferUsage]
    mappedPtr*: pointer
    isMapped*: bool

proc usageToFlags(usage: set[WgBufferUsage]): WGPUBufferUsage =
  ## Convert buffer usage set to WebGPU flags.
  var flags: uint32 = 0
  if wbuMapRead in usage: flags = flags or 0x0001
  if wbuMapWrite in usage: flags = flags or 0x0002
  if wbuCopySrc in usage: flags = flags or 0x0004
  if wbuCopyDst in usage: flags = flags or 0x0008
  if wbuIndex in usage: flags = flags or 0x0010
  if wbuVertex in usage: flags = flags or 0x0020
  if wbuUniform in usage: flags = flags or 0x0040
  if wbuStorage in usage: flags = flags or 0x0080
  if wbuIndirect in usage: flags = flags or 0x0100
  if wbuQueryResolve in usage: flags = flags or 0x0200
  WGPUBufferUsage(flags)

proc createBuffer*(device: NwgDevice, size: uint64,
                   usage: set[WgBufferUsage]): NwgResult[WgBuffer] =
  ## Create a buffer with specified size and usage.
  if size == 0:
    return err[WgBuffer](ekInvalidSize, "Buffer size cannot be zero")

  # Note: Full implementation needs WGPUBufferDescriptor
  # This is a simplified version for structure verification
  var bufferHandle: WGPUBuffer = WGPU_BUFFER_NULL

  ok(WgBuffer(
    device: device,
    handle: bufferHandle,
    size: size,
    usage: usage,
    mappedPtr: nil,
    isMapped: false
  ))

proc createStorageBuffer*(device: NwgDevice, size: uint64): NwgResult[WgBuffer] =
  ## Create a storage buffer (readable/writable from shaders).
  createBuffer(device, size, {wbuStorage, wbuCopySrc, wbuCopyDst})

proc createUniformBuffer*(device: NwgDevice, size: uint64): NwgResult[WgBuffer] =
  ## Create a uniform buffer.
  createBuffer(device, size, {wbuUniform, wbuCopyDst})

proc createStagingBuffer*(device: NwgDevice, size: uint64,
                          forRead: bool = true): NwgResult[WgBuffer] =
  ## Create a staging buffer for CPU-GPU transfers.
  if forRead:
    createBuffer(device, size, {wbuMapRead, wbuCopyDst})
  else:
    createBuffer(device, size, {wbuMapWrite, wbuCopySrc})

proc destroy*(buffer: WgBuffer) =
  ## Destroy a buffer.
  if buffer.handle != WGPU_BUFFER_NULL:
    wgpuBufferDestroy(buffer.handle)
    wgpuBufferDrop(buffer.handle)

proc getSize*(buffer: WgBuffer): uint64 =
  ## Get the buffer size.
  buffer.size

proc getMappedRange*(buffer: WgBuffer, offset: csize_t = 0,
                     size: csize_t = 0): NwgResult[pointer] =
  ## Get mapped range pointer (buffer must be mapped first).
  if not buffer.isMapped:
    return err[pointer](ekBufferNotMapped, "Buffer is not mapped")

  let actualSize = if size == 0: csize_t(buffer.size) - offset else: size
  let p = wgpuBufferGetMappedRange(buffer.handle, offset, actualSize)
  if p == nil:
    return err[pointer](ekBufferMapFailed, "Failed to get mapped range")

  ok(p)

proc unmap*(buffer: WgBuffer) =
  ## Unmap a previously mapped buffer.
  if buffer.isMapped:
    wgpuBufferUnmap(buffer.handle)
    buffer.isMapped = false
    buffer.mappedPtr = nil

proc canRead*(buffer: WgBuffer): bool =
  wbuMapRead in buffer.usage

proc canWrite*(buffer: WgBuffer): bool =
  wbuMapWrite in buffer.usage

proc isStorageBuffer*(buffer: WgBuffer): bool =
  wbuStorage in buffer.usage

proc isUniformBuffer*(buffer: WgBuffer): bool =
  wbuUniform in buffer.usage

proc `$`*(buffer: WgBuffer): string =
  var usageStr: seq[string] = @[]
  if wbuMapRead in buffer.usage: usageStr.add("MapRead")
  if wbuMapWrite in buffer.usage: usageStr.add("MapWrite")
  if wbuCopySrc in buffer.usage: usageStr.add("CopySrc")
  if wbuCopyDst in buffer.usage: usageStr.add("CopyDst")
  if wbuStorage in buffer.usage: usageStr.add("Storage")
  if wbuUniform in buffer.usage: usageStr.add("Uniform")

  "WgBuffer(size=" & $buffer.size & ", usage=[" & usageStr.join(", ") & "])"
