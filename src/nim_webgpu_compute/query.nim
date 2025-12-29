## WebGPU Query Set Management
##
## High-level API for query sets, particularly timestamp queries for profiling.

import ffi/types
import ffi/wgpu
import errors
import device
import buffer
import command

type
  WgQuerySet* = ref object
    device*: WgpuDevice
    handle*: WGPUQuerySet
    queryType*: WGPUQueryType
    count*: uint32

  WgTimestampWrites* = object
    querySet*: WgQuerySet
    beginQueryIndex*: uint32
    endQueryIndex*: uint32

  ## Internal FFI descriptor types
  WGPUQuerySetDescriptor = object
    nextInChain: pointer
    label: cstring
    queryType: WGPUQueryType
    count: uint32

proc newTimestampQuerySet*(device: WgpuDevice, count: uint32): NwgResult[WgQuerySet] =
  ## Create a new timestamp query set.
  ## Note: Requires TimestampQuery feature to be enabled.
  var desc = WGPUQuerySetDescriptor(
    nextInChain: nil,
    label: nil,
    queryType: WGPUQueryType_Timestamp,
    count: count
  )

  let handle = wgpuDeviceCreateQuerySet(device.handle, addr desc)
  if handle == WGPU_QUERY_SET_NULL:
    return err[WgQuerySet](ekQuerySetCreationFailed,
      "wgpuDeviceCreateQuerySet failed - ensure TimestampQuery feature is enabled")

  ok(WgQuerySet(
    device: device,
    handle: handle,
    queryType: WGPUQueryType_Timestamp,
    count: count
  ))

proc newOcclusionQuerySet*(device: WgpuDevice, count: uint32): NwgResult[WgQuerySet] =
  ## Create a new occlusion query set.
  var desc = WGPUQuerySetDescriptor(
    nextInChain: nil,
    label: nil,
    queryType: WGPUQueryType_Occlusion,
    count: count
  )

  let handle = wgpuDeviceCreateQuerySet(device.handle, addr desc)
  if handle == WGPU_QUERY_SET_NULL:
    return err[WgQuerySet](ekQuerySetCreationFailed,
      "wgpuDeviceCreateQuerySet failed for occlusion query")

  ok(WgQuerySet(
    device: device,
    handle: handle,
    queryType: WGPUQueryType_Occlusion,
    count: count
  ))

proc isValid*(querySet: WgQuerySet): bool =
  querySet.handle != WGPU_QUERY_SET_NULL

proc getCount*(querySet: WgQuerySet): uint32 =
  ## Get the number of queries in the set.
  if querySet.isValid:
    wgpuQuerySetGetCount(querySet.handle)
  else:
    0

proc getType*(querySet: WgQuerySet): WGPUQueryType =
  ## Get the query type.
  if querySet.isValid:
    wgpuQuerySetGetType(querySet.handle)
  else:
    WGPUQueryType_Occlusion

proc destroy*(querySet: WgQuerySet) =
  ## Destroy the query set.
  if querySet.handle != WGPU_QUERY_SET_NULL:
    wgpuQuerySetDestroy(querySet.handle)
    wgpuQuerySetDrop(querySet.handle)
    querySet.handle = WGPU_QUERY_SET_NULL

# Command Encoder operations for timestamps

proc writeTimestamp*(encoder: WgCommandEncoder, querySet: WgQuerySet, queryIndex: uint32) =
  ## Write a timestamp value to a query set at the given index.
  ## Must be called outside of a compute/render pass.
  wgpuCommandEncoderWriteTimestamp(encoder.handle, querySet.handle, queryIndex)

proc resolveQuerySet*(encoder: WgCommandEncoder, querySet: WgQuerySet,
                      firstQuery: uint32, queryCount: uint32,
                      destination: WgBuffer, destinationOffset: uint64 = 0) =
  ## Resolve query results into a buffer.
  ## Each timestamp query result is a uint64 (8 bytes).
  wgpuCommandEncoderResolveQuerySet(
    encoder.handle,
    querySet.handle,
    firstQuery,
    queryCount,
    destination.handle,
    destinationOffset
  )

proc timestampWrites*(querySet: WgQuerySet,
                      beginIndex: uint32,
                      endIndex: uint32): WgTimestampWrites =
  ## Create a timestamp writes configuration for a compute pass.
  WgTimestampWrites(
    querySet: querySet,
    beginQueryIndex: beginIndex,
    endQueryIndex: endIndex
  )

# Utility functions for timestamp calculations

const
  TIMESTAMP_BYTES_PER_QUERY* = 8'u64  # Each timestamp is a uint64

proc calculateTimestampBufferSize*(queryCount: uint32): uint64 =
  ## Calculate buffer size needed to store timestamp query results.
  uint64(queryCount) * TIMESTAMP_BYTES_PER_QUERY

proc calculateTimestampDuration*(startTimestamp: uint64, endTimestamp: uint64,
                                  timestampPeriod: float32): float64 =
  ## Calculate duration in nanoseconds from two timestamps.
  ## timestampPeriod is from adapter limits (nanoseconds per tick).
  float64(endTimestamp - startTimestamp) * float64(timestampPeriod)

proc `$`*(querySet: WgQuerySet): string =
  if querySet.isValid:
    "WgQuerySet(type=" & $querySet.queryType & ", count=" & $querySet.count & ")"
  else:
    "WgQuerySet(invalid)"

proc `$`*(tw: WgTimestampWrites): string =
  "WgTimestampWrites(begin=" & $tw.beginQueryIndex & ", end=" & $tw.endQueryIndex & ")"
