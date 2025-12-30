## WebGPU Indirect Dispatch
##
## High-level API for indirect dispatch operations.
## Indirect dispatch allows workgroup counts to be read from a GPU buffer
## instead of being specified directly in CPU code.

import ffi/types
import ffi/wgpu
import errors
import device
import buffer

type
  WgDispatchIndirectArgs* = object
    ## Arguments for indirect dispatch (3 uint32 values).
    ## This structure matches the GPU layout for indirect dispatch.
    workgroupCountX*: uint32
    workgroupCountY*: uint32
    workgroupCountZ*: uint32

  WgIndirectBuffer* = ref object
    ## A buffer specifically for indirect dispatch commands.
    device*: WgpuDevice
    handle*: WGPUBuffer
    size*: uint64
    maxDispatches*: int
    label*: string

const
  INDIRECT_DISPATCH_SIZE* = 12'u32  ## 3 x uint32 = 12 bytes
  INDIRECT_DISPATCH_ALIGNMENT* = 4'u32  ## Alignment requirement

proc newDispatchIndirectArgs*(x: uint32, y: uint32 = 1, z: uint32 = 1): WgDispatchIndirectArgs =
  ## Create dispatch indirect arguments.
  WgDispatchIndirectArgs(
    workgroupCountX: x,
    workgroupCountY: y,
    workgroupCountZ: z
  )

proc toBytes*(args: WgDispatchIndirectArgs): array[12, byte] =
  ## Convert dispatch args to bytes for buffer upload.
  let xBytes = cast[array[4, byte]](args.workgroupCountX)
  let yBytes = cast[array[4, byte]](args.workgroupCountY)
  let zBytes = cast[array[4, byte]](args.workgroupCountZ)
  result[0..3] = xBytes
  result[4..7] = yBytes
  result[8..11] = zBytes

proc fromBytes*(data: openArray[byte], offset: int = 0): WgDispatchIndirectArgs =
  ## Parse dispatch args from bytes.
  var args: WgDispatchIndirectArgs
  if data.len >= offset + 12:
    var x: uint32
    var y: uint32
    var z: uint32
    copyMem(addr x, unsafeAddr data[offset], 4)
    copyMem(addr y, unsafeAddr data[offset + 4], 4)
    copyMem(addr z, unsafeAddr data[offset + 8], 4)
    args.workgroupCountX = x
    args.workgroupCountY = y
    args.workgroupCountZ = z
  args

proc createIndirectBuffer*(device: WgpuDevice, maxDispatches: int = 1,
                           label: string = ""): NwgResult[WgIndirectBuffer] =
  ## Create a buffer for indirect dispatch commands.
  if maxDispatches <= 0:
    return err[WgIndirectBuffer](ekInvalidSize, "Max dispatches must be > 0")

  let size = uint64(maxDispatches * int(INDIRECT_DISPATCH_SIZE))

  # Create buffer with Indirect and CopyDst usage
  let bufferResult = createBuffer(device, size, {wbuIndirect, wbuCopyDst, wbuStorage})
  if bufferResult.isErr:
    return err[WgIndirectBuffer](bufferResult.error)

  let buffer = bufferResult.get
  ok(WgIndirectBuffer(
    device: device,
    handle: buffer.handle,
    size: size,
    maxDispatches: maxDispatches,
    label: label
  ))

proc destroy*(buffer: WgIndirectBuffer) =
  ## Destroy an indirect buffer.
  if buffer.handle != WGPU_BUFFER_NULL:
    wgpuBufferDestroy(buffer.handle)
    wgpuBufferDrop(buffer.handle)

proc isValid*(buffer: WgIndirectBuffer): bool =
  ## Check if buffer is valid.
  buffer.handle != WGPU_BUFFER_NULL

proc getDispatchOffset*(dispatchIndex: int): uint64 =
  ## Get the byte offset for a specific dispatch index.
  uint64(dispatchIndex * int(INDIRECT_DISPATCH_SIZE))

proc writeDispatchArgs*(device: WgpuDevice, buffer: WgIndirectBuffer,
                        args: WgDispatchIndirectArgs, index: int = 0): NwgResult[void] =
  ## Write dispatch arguments to an indirect buffer at a specific index.
  if index < 0 or index >= buffer.maxDispatches:
    return err[void](ekIndirectOffsetInvalid,
      "Dispatch index " & $index & " out of range [0, " & $buffer.maxDispatches & ")")

  let offset = getDispatchOffset(index)
  let bytes = args.toBytes()
  wgpuQueueWriteBuffer(device.queue, buffer.handle, offset,
                       unsafeAddr bytes[0], csize_t(bytes.len))
  ok()

proc writeDispatchArgs*(device: WgpuDevice, buffer: WgIndirectBuffer,
                        allArgs: openArray[WgDispatchIndirectArgs]): NwgResult[void] =
  ## Write multiple dispatch arguments to an indirect buffer.
  if allArgs.len > buffer.maxDispatches:
    return err[void](ekIndirectOffsetInvalid,
      "Too many dispatch args: " & $allArgs.len & " > " & $buffer.maxDispatches)

  for i, args in allArgs:
    let res = writeDispatchArgs(device, buffer, args, i)
    if res.isErr:
      return res

  ok()

proc validateIndirectBuffer*(buffer: WgBuffer, offset: uint64 = 0): NwgResult[void] =
  ## Validate a buffer for indirect dispatch use.
  if buffer.handle == WGPU_BUFFER_NULL:
    return err[void](ekIndirectBufferInvalid, "Buffer handle is null")

  if wbuIndirect notin buffer.usage:
    return err[void](ekIndirectBufferUsageMissing,
      "Buffer must have Indirect usage flag")

  if offset mod uint64(INDIRECT_DISPATCH_ALIGNMENT) != 0:
    return err[void](ekIndirectOffsetInvalid,
      "Offset " & $offset & " must be aligned to " & $INDIRECT_DISPATCH_ALIGNMENT & " bytes")

  if offset + uint64(INDIRECT_DISPATCH_SIZE) > buffer.size:
    return err[void](ekIndirectOffsetInvalid,
      "Offset + dispatch size exceeds buffer size")

  ok()

proc totalWorkgroups*(args: WgDispatchIndirectArgs): uint64 =
  ## Calculate total number of workgroups.
  uint64(args.workgroupCountX) * uint64(args.workgroupCountY) * uint64(args.workgroupCountZ)

proc `$`*(args: WgDispatchIndirectArgs): string =
  "WgDispatchIndirectArgs(" & $args.workgroupCountX & ", " &
    $args.workgroupCountY & ", " & $args.workgroupCountZ & ")"

proc `$`*(buffer: WgIndirectBuffer): string =
  result = "WgIndirectBuffer(maxDispatches=" & $buffer.maxDispatches &
    ", size=" & $buffer.size
  if buffer.label.len > 0:
    result &= ", label=\"" & buffer.label & "\""
  result &= ")"

proc `==`*(a, b: WgDispatchIndirectArgs): bool =
  a.workgroupCountX == b.workgroupCountX and
  a.workgroupCountY == b.workgroupCountY and
  a.workgroupCountZ == b.workgroupCountZ
