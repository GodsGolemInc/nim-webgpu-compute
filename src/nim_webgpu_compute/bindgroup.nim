## WebGPU Bind Group Management
##
## High-level API for bind groups that connect resources to shader bindings.

import ffi/types
import ffi/wgpu
import errors
import device
import buffer
import pipeline

type
  WgBindGroupEntry* = object
    ## Describes a single binding in a bind group.
    binding*: uint32
    buffer*: WgBuffer
    offset*: uint64
    size*: uint64

  WgBindGroup* = ref object
    ## A bind group represents a set of resources bound to a shader.
    device*: WgpuDevice
    handle*: WGPUBindGroup
    layout*: WgBindGroupLayout
    entries*: seq[WgBindGroupEntry]

  ## Internal FFI descriptor types
  WGPUBindGroupEntry = object
    nextInChain: pointer
    binding: uint32
    buffer: WGPUBuffer
    offset: uint64
    size: uint64
    sampler: pointer         ## WGPUSampler
    textureView: pointer     ## WGPUTextureView

  WGPUBindGroupDescriptor = object
    nextInChain: pointer
    label: cstring
    layout: WGPUBindGroupLayout
    entryCount: csize_t
    entries: ptr WGPUBindGroupEntry

const
  WGPU_BIND_GROUP_NULL* = WGPUBindGroup(nil)

proc `==`*(a, b: WGPUBindGroup): bool =
  cast[pointer](a) == cast[pointer](b)

proc newBindGroupEntry*(binding: uint32, buffer: WgBuffer,
                        offset: uint64 = 0, size: uint64 = 0): WgBindGroupEntry =
  ## Create a bind group entry for a buffer.
  ## If size is 0, the entire buffer is bound.
  WgBindGroupEntry(
    binding: binding,
    buffer: buffer,
    offset: offset,
    size: if size == 0: buffer.size else: size
  )

proc newBindGroup*(device: WgpuDevice, layout: WgBindGroupLayout,
                   entries: openArray[WgBindGroupEntry]): NwgResult[WgBindGroup] =
  ## Create a bind group from a layout and entries.
  if entries.len == 0:
    return err[WgBindGroup](ekBindGroupCreationFailed, "Bind group requires at least one entry")

  var ffiEntries: seq[WGPUBindGroupEntry]
  for e in entries:
    var ffiEntry = WGPUBindGroupEntry(
      nextInChain: nil,
      binding: e.binding,
      buffer: e.buffer.handle,
      offset: e.offset,
      size: e.size,
      sampler: nil,
      textureView: nil
    )
    ffiEntries.add(ffiEntry)

  var desc = WGPUBindGroupDescriptor(
    nextInChain: nil,
    label: nil,
    layout: layout.handle,
    entryCount: csize_t(ffiEntries.len),
    entries: addr ffiEntries[0]
  )

  let handle = wgpuDeviceCreateBindGroup(device.handle, addr desc)
  if handle == WGPU_BIND_GROUP_NULL:
    return err[WgBindGroup](ekBindGroupCreationFailed, "wgpuDeviceCreateBindGroup failed")

  ok(WgBindGroup(
    device: device,
    handle: handle,
    layout: layout,
    entries: @entries
  ))

proc newBindGroupFromBuffers*(device: WgpuDevice, layout: WgBindGroupLayout,
                              buffers: openArray[WgBuffer]): NwgResult[WgBindGroup] =
  ## Create a bind group by binding buffers to consecutive bindings (0, 1, 2, ...).
  var entries: seq[WgBindGroupEntry]
  for i, buf in buffers:
    entries.add(newBindGroupEntry(uint32(i), buf))
  newBindGroup(device, layout, entries)

proc destroy*(bindGroup: WgBindGroup) =
  ## Destroy a bind group.
  if bindGroup.handle != WGPU_BIND_GROUP_NULL:
    wgpuBindGroupDrop(bindGroup.handle)

proc isValid*(bindGroup: WgBindGroup): bool =
  ## Check if the bind group handle is valid.
  bindGroup.handle != WGPU_BIND_GROUP_NULL

proc entryCount*(bindGroup: WgBindGroup): int =
  ## Get the number of entries in the bind group.
  bindGroup.entries.len

proc getEntry*(bindGroup: WgBindGroup, index: int): WgBindGroupEntry =
  ## Get an entry by index.
  bindGroup.entries[index]

proc `$`*(entry: WgBindGroupEntry): string =
  "WgBindGroupEntry(binding=" & $entry.binding & ", offset=" & $entry.offset & ", size=" & $entry.size & ")"

proc `$`*(bindGroup: WgBindGroup): string =
  "WgBindGroup(entries=" & $bindGroup.entries.len & ")"
