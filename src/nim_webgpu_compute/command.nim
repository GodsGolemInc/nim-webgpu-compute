## WebGPU Command Encoding
##
## High-level API for command encoder and compute pass management.

import ffi/types
import ffi/wgpu
import errors
import device
import buffer
import pipeline
import bindgroup

type
  WgCommandEncoder* = ref object
    device*: WgpuDevice
    handle*: WGPUCommandEncoder

  WgComputePass* = ref object
    encoder*: WgCommandEncoder
    handle*: WGPUComputePassEncoder
    ended*: bool

  WgCommandBuffer* = ref object
    handle*: WGPUCommandBuffer

  ## Internal FFI descriptor types
  WGPUCommandEncoderDescriptor = object
    nextInChain: pointer
    label: cstring

  WGPUComputePassDescriptor = object
    nextInChain: pointer
    label: cstring
    timestampWrites: pointer

  WGPUCommandBufferDescriptor = object
    nextInChain: pointer
    label: cstring

proc newCommandEncoder*(device: WgpuDevice): NwgResult[WgCommandEncoder] =
  ## Create a new command encoder.
  var desc = WGPUCommandEncoderDescriptor(
    nextInChain: nil,
    label: nil
  )

  let handle = wgpuDeviceCreateCommandEncoder(device.handle, addr desc)
  if handle == WGPU_COMMAND_ENCODER_NULL:
    return err[WgCommandEncoder](ekCommandEncoderCreationFailed,
      "wgpuDeviceCreateCommandEncoder failed")

  ok(WgCommandEncoder(
    device: device,
    handle: handle
  ))

proc destroy*(encoder: WgCommandEncoder) =
  ## Destroy a command encoder (usually not needed - encoders are consumed on finish).
  if encoder.handle != WGPU_COMMAND_ENCODER_NULL:
    wgpuCommandEncoderDrop(encoder.handle)
    encoder.handle = WGPU_COMMAND_ENCODER_NULL

proc isValid*(encoder: WgCommandEncoder): bool =
  encoder.handle != WGPU_COMMAND_ENCODER_NULL

proc beginComputePass*(encoder: WgCommandEncoder): NwgResult[WgComputePass] =
  ## Begin a compute pass.
  var desc = WGPUComputePassDescriptor(
    nextInChain: nil,
    label: nil,
    timestampWrites: nil
  )

  let handle = wgpuCommandEncoderBeginComputePass(encoder.handle, addr desc)
  if handle == WGPU_COMPUTE_PASS_ENCODER_NULL:
    return err[WgComputePass](ekComputePassCreationFailed,
      "wgpuCommandEncoderBeginComputePass failed")

  ok(WgComputePass(
    encoder: encoder,
    handle: handle,
    ended: false
  ))

proc copyBufferToBuffer*(encoder: WgCommandEncoder,
                         source: WgBuffer, sourceOffset: uint64,
                         destination: WgBuffer, destinationOffset: uint64,
                         size: uint64) =
  ## Copy data between buffers.
  wgpuCommandEncoderCopyBufferToBuffer(
    encoder.handle,
    source.handle,
    sourceOffset,
    destination.handle,
    destinationOffset,
    size
  )

proc finish*(encoder: WgCommandEncoder): NwgResult[WgCommandBuffer] =
  ## Finish recording and create a command buffer.
  var desc = WGPUCommandBufferDescriptor(
    nextInChain: nil,
    label: nil
  )

  let handle = wgpuCommandEncoderFinish(encoder.handle, addr desc)
  if handle == WGPU_COMMAND_BUFFER_NULL:
    return err[WgCommandBuffer](ekCommandBufferCreationFailed,
      "wgpuCommandEncoderFinish failed")

  # Mark encoder as consumed
  encoder.handle = WGPU_COMMAND_ENCODER_NULL

  ok(WgCommandBuffer(handle: handle))

# Compute Pass operations

proc isValid*(pass: WgComputePass): bool =
  pass.handle != WGPU_COMPUTE_PASS_ENCODER_NULL and not pass.ended

proc setPipeline*(pass: WgComputePass, pipeline: WgComputePipeline) =
  ## Set the compute pipeline for this pass.
  wgpuComputePassEncoderSetPipeline(pass.handle, pipeline.handle)

proc setBindGroup*(pass: WgComputePass, groupIndex: uint32, bindGroup: WgBindGroup,
                   dynamicOffsets: openArray[uint32] = []) =
  ## Set a bind group for this pass.
  if dynamicOffsets.len == 0:
    wgpuComputePassEncoderSetBindGroup(pass.handle, groupIndex, bindGroup.handle, 0, nil)
  else:
    var offsets = @dynamicOffsets
    wgpuComputePassEncoderSetBindGroup(pass.handle, groupIndex, bindGroup.handle,
                                        csize_t(offsets.len), addr offsets[0])

proc dispatchWorkgroups*(pass: WgComputePass,
                         workgroupCountX: uint32,
                         workgroupCountY: uint32 = 1,
                         workgroupCountZ: uint32 = 1) =
  ## Dispatch compute work.
  wgpuComputePassEncoderDispatchWorkgroups(pass.handle, workgroupCountX, workgroupCountY, workgroupCountZ)

proc dispatchWorkgroupsIndirect*(pass: WgComputePass, indirectBuffer: WGPUBuffer,
                                 indirectOffset: uint64 = 0) =
  ## Dispatch compute work with workgroup counts read from a buffer.
  ## The buffer must contain 3 uint32 values at the specified offset:
  ## workgroupCountX, workgroupCountY, workgroupCountZ.
  wgpuComputePassEncoderDispatchWorkgroupsIndirect(pass.handle, indirectBuffer, indirectOffset)

proc dispatchWorkgroupsIndirect*(pass: WgComputePass, buffer: WgBuffer,
                                 indirectOffset: uint64 = 0) =
  ## Dispatch compute work with workgroup counts read from a WgBuffer.
  wgpuComputePassEncoderDispatchWorkgroupsIndirect(pass.handle, buffer.handle, indirectOffset)

proc insertDebugMarker*(pass: WgComputePass, label: string) =
  ## Insert a debug marker for debugging tools.
  wgpuComputePassEncoderInsertDebugMarker(pass.handle, label.cstring)

proc pushDebugGroup*(pass: WgComputePass, label: string) =
  ## Begin a debug group.
  wgpuComputePassEncoderPushDebugGroup(pass.handle, label.cstring)

proc popDebugGroup*(pass: WgComputePass) =
  ## End the current debug group.
  wgpuComputePassEncoderPopDebugGroup(pass.handle)

proc endPass*(pass: WgComputePass) =
  ## End the compute pass.
  if not pass.ended:
    wgpuComputePassEncoderEnd(pass.handle)
    pass.ended = true

proc destroy*(pass: WgComputePass) =
  ## Destroy a compute pass encoder.
  if pass.handle != WGPU_COMPUTE_PASS_ENCODER_NULL:
    wgpuComputePassEncoderDrop(pass.handle)
    pass.handle = WGPU_COMPUTE_PASS_ENCODER_NULL

# Command Buffer operations

proc isValid*(cmdBuffer: WgCommandBuffer): bool =
  cmdBuffer.handle != WGPU_COMMAND_BUFFER_NULL

proc destroy*(cmdBuffer: WgCommandBuffer) =
  ## Destroy a command buffer.
  if cmdBuffer.handle != WGPU_COMMAND_BUFFER_NULL:
    wgpuCommandBufferDrop(cmdBuffer.handle)
    cmdBuffer.handle = WGPU_COMMAND_BUFFER_NULL

# Queue submission

proc submit*(device: WgpuDevice, commandBuffers: openArray[WgCommandBuffer]): NwgResult[void] =
  ## Submit command buffers to the device queue.
  if commandBuffers.len == 0:
    return ok()

  var handles: seq[WGPUCommandBuffer]
  for cb in commandBuffers:
    handles.add(cb.handle)

  wgpuQueueSubmit(device.queue, csize_t(handles.len), addr handles[0])

  # Mark command buffers as consumed
  for cb in commandBuffers:
    cb.handle = WGPU_COMMAND_BUFFER_NULL

  ok()

proc submitOne*(device: WgpuDevice, commandBuffer: WgCommandBuffer): NwgResult[void] =
  ## Submit a single command buffer.
  submit(device, [commandBuffer])

proc `$`*(encoder: WgCommandEncoder): string =
  "WgCommandEncoder()"

proc `$`*(pass: WgComputePass): string =
  "WgComputePass(ended=" & $pass.ended & ")"

proc `$`*(cmdBuffer: WgCommandBuffer): string =
  "WgCommandBuffer()"
