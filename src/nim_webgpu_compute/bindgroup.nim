## WebGPU Bind Group Management
##
## High-level API for bind groups that connect resources to shader bindings.
## Supports buffers with optional dynamic offsets.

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
    hasDynamicOffset*: bool  ## Whether this entry uses dynamic offset

  WgBindGroup* = ref object
    ## A bind group represents a set of resources bound to a shader.
    device*: WgpuDevice
    handle*: WGPUBindGroup
    layout*: WgBindGroupLayout
    entries*: seq[WgBindGroupEntry]
    label*: string
    dynamicOffsetCount*: int  ## Number of entries with dynamic offsets

  WgBindGroupBuilder* = ref object
    ## Builder for constructing bind groups with a fluent API.
    device*: WgpuDevice
    layout*: WgBindGroupLayout
    entries*: seq[WgBindGroupEntry]
    label*: string

  WgBindGroupSet* = ref object
    ## A set of multiple bind groups for multi-slot binding.
    groups*: seq[WgBindGroup]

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
                        offset: uint64 = 0, size: uint64 = 0,
                        hasDynamicOffset: bool = false): WgBindGroupEntry =
  ## Create a bind group entry for a buffer.
  ## If size is 0, the entire buffer is bound.
  ## Set hasDynamicOffset to true for buffers using dynamic offsets.
  WgBindGroupEntry(
    binding: binding,
    buffer: buffer,
    offset: offset,
    size: if size == 0: buffer.size else: size,
    hasDynamicOffset: hasDynamicOffset
  )

proc newDynamicBindGroupEntry*(binding: uint32, buffer: WgBuffer,
                                size: uint64 = 0): WgBindGroupEntry =
  ## Create a bind group entry for a buffer with dynamic offset.
  ## The actual offset is provided at bind time via setBindGroup.
  WgBindGroupEntry(
    binding: binding,
    buffer: buffer,
    offset: 0,
    size: if size == 0: buffer.size else: size,
    hasDynamicOffset: true
  )

proc newBindGroup*(device: WgpuDevice, layout: WgBindGroupLayout,
                   entries: openArray[WgBindGroupEntry],
                   label: string = ""): NwgResult[WgBindGroup] =
  ## Create a bind group from a layout and entries.
  if entries.len == 0:
    return err[WgBindGroup](ekBindGroupCreationFailed, "Bind group requires at least one entry")

  var ffiEntries: seq[WGPUBindGroupEntry]
  var dynamicCount = 0
  for e in entries:
    if e.hasDynamicOffset:
      inc dynamicCount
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
    label: if label.len > 0: cstring(label) else: nil,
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
    entries: @entries,
    label: label,
    dynamicOffsetCount: dynamicCount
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
  var s = "WgBindGroupEntry(binding=" & $entry.binding & ", offset=" & $entry.offset & ", size=" & $entry.size
  if entry.hasDynamicOffset:
    s &= ", dynamic=true"
  s & ")"

proc `$`*(bindGroup: WgBindGroup): string =
  var s = "WgBindGroup(entries=" & $bindGroup.entries.len
  if bindGroup.dynamicOffsetCount > 0:
    s &= ", dynamicOffsets=" & $bindGroup.dynamicOffsetCount
  if bindGroup.label.len > 0:
    s &= ", label=\"" & bindGroup.label & "\""
  s & ")"

# Builder pattern for bind groups

proc newBindGroupBuilder*(device: WgpuDevice, layout: WgBindGroupLayout): WgBindGroupBuilder =
  ## Create a new bind group builder.
  WgBindGroupBuilder(
    device: device,
    layout: layout,
    entries: @[],
    label: ""
  )

proc addBuffer*(builder: WgBindGroupBuilder, binding: uint32, buffer: WgBuffer,
                offset: uint64 = 0, size: uint64 = 0): WgBindGroupBuilder {.discardable.} =
  ## Add a buffer entry to the builder.
  builder.entries.add(newBindGroupEntry(binding, buffer, offset, size))
  builder

proc addDynamicBuffer*(builder: WgBindGroupBuilder, binding: uint32, buffer: WgBuffer,
                       size: uint64 = 0): WgBindGroupBuilder {.discardable.} =
  ## Add a buffer entry with dynamic offset to the builder.
  builder.entries.add(newDynamicBindGroupEntry(binding, buffer, size))
  builder

proc setLabel*(builder: WgBindGroupBuilder, label: string): WgBindGroupBuilder {.discardable.} =
  ## Set the label for the bind group.
  builder.label = label
  builder

proc build*(builder: WgBindGroupBuilder): NwgResult[WgBindGroup] =
  ## Build the bind group from accumulated entries.
  newBindGroup(builder.device, builder.layout, builder.entries, builder.label)

# Bind group set for multi-slot binding

proc newBindGroupSet*(groups: varargs[WgBindGroup]): WgBindGroupSet =
  ## Create a bind group set for multi-slot binding.
  WgBindGroupSet(groups: @groups)

proc add*(set: WgBindGroupSet, group: WgBindGroup): WgBindGroupSet {.discardable.} =
  ## Add a bind group to the set.
  set.groups.add(group)
  set

proc len*(set: WgBindGroupSet): int =
  ## Get the number of bind groups in the set.
  set.groups.len

proc `[]`*(set: WgBindGroupSet, index: int): WgBindGroup =
  ## Get a bind group by index.
  set.groups[index]

proc destroy*(set: WgBindGroupSet) =
  ## Destroy all bind groups in the set.
  for g in set.groups:
    g.destroy()
  set.groups.setLen(0)

proc `$`*(set: WgBindGroupSet): string =
  "WgBindGroupSet(groups=" & $set.groups.len & ")"

# Convenience functions for common patterns

proc hasDynamicOffsets*(bindGroup: WgBindGroup): bool =
  ## Check if this bind group has any entries with dynamic offsets.
  bindGroup.dynamicOffsetCount > 0

proc getDynamicEntries*(bindGroup: WgBindGroup): seq[WgBindGroupEntry] =
  ## Get all entries that use dynamic offsets.
  result = @[]
  for e in bindGroup.entries:
    if e.hasDynamicOffset:
      result.add(e)

proc validateDynamicOffsets*(bindGroup: WgBindGroup, offsets: openArray[uint32]): bool =
  ## Validate that the number of dynamic offsets matches the expected count.
  offsets.len == bindGroup.dynamicOffsetCount
