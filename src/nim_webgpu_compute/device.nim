## WebGPU Device Management
##
## High-level API for WebGPU adapter and device management.

import ffi/types
import ffi/wgpu
import errors

type
  WgpuAdapterInfo* = object
    backendType*: WGPUBackendType
    adapterType*: WGPUAdapterType
    vendorId*: uint32
    deviceId*: uint32
    name*: string
    limits*: WGPULimits
    hasTimestampQuery*: bool
    hasShaderF16*: bool

  WgpuDeviceInfo* = object
    limits*: WGPULimits

  WgpuInstance* = ref object
    handle*: WGPUInstance

  WgpuAdapter* = ref object
    instance*: WgpuInstance
    handle*: WGPUAdapter
    info*: WgpuAdapterInfo

  WgpuDevice* = ref object
    adapter*: WgpuAdapter
    handle*: WGPUDevice
    queue*: WGPUQueue
    info*: WgpuDeviceInfo

proc wgpuCreateInstanceSimple*(): NwgResult[WgpuInstance] =
  ## Create a WebGPU instance with default settings.
  let handle = wgpuCreateInstance(nil)
  if handle == WGPU_INSTANCE_NULL:
    return err[WgpuInstance](ekInstanceCreationFailed, "wgpuCreateInstance returned null")
  ok(WgpuInstance(handle: handle))

proc destroy*(instance: WgpuInstance) =
  ## Destroy a WebGPU instance.
  if instance.handle != WGPU_INSTANCE_NULL:
    wgpuInstanceDrop(instance.handle)

proc getAdapterLimits(adapter: WGPUAdapter): WGPULimits =
  ## Get adapter limits.
  var limits: WGPULimits
  discard wgpuAdapterGetLimits(adapter, addr limits)
  limits

proc hasFeature(adapter: WGPUAdapter, feature: WGPUFeatureName): bool =
  wgpuAdapterHasFeature(adapter, feature) != 0

proc getDeviceLimits(device: WGPUDevice): WGPULimits =
  ## Get device limits.
  var limits: WGPULimits
  discard wgpuDeviceGetLimits(device, addr limits)
  limits

proc isDiscreteGPU*(adapter: WgpuAdapter): bool =
  adapter.info.adapterType == WGPUAdapterType_DiscreteGPU

proc isIntegratedGPU*(adapter: WgpuAdapter): bool =
  adapter.info.adapterType == WGPUAdapterType_IntegratedGPU

proc isCPU*(adapter: WgpuAdapter): bool =
  adapter.info.adapterType == WGPUAdapterType_CPU

proc backendName*(adapter: WgpuAdapter): string =
  $adapter.info.backendType

proc maxBufferSize*(adapter: WgpuAdapter): uint64 =
  adapter.info.limits.maxBufferSize

proc maxComputeWorkgroupSizeX*(adapter: WgpuAdapter): uint32 =
  adapter.info.limits.maxComputeWorkgroupSizeX

proc maxComputeWorkgroupSizeY*(adapter: WgpuAdapter): uint32 =
  adapter.info.limits.maxComputeWorkgroupSizeY

proc maxComputeWorkgroupSizeZ*(adapter: WgpuAdapter): uint32 =
  adapter.info.limits.maxComputeWorkgroupSizeZ

proc maxComputeInvocationsPerWorkgroup*(adapter: WgpuAdapter): uint32 =
  adapter.info.limits.maxComputeInvocationsPerWorkgroup

proc maxStorageBufferBindingSize*(adapter: WgpuAdapter): uint64 =
  adapter.info.limits.maxStorageBufferBindingSize

proc destroy*(adapter: WgpuAdapter) =
  ## Destroy a WebGPU adapter.
  if adapter.handle != WGPU_ADAPTER_NULL:
    wgpuAdapterDrop(adapter.handle)

proc destroy*(device: WgpuDevice) =
  ## Destroy a WebGPU device.
  if device.queue != WGPU_QUEUE_NULL:
    wgpuQueueDrop(device.queue)
  if device.handle != WGPU_DEVICE_NULL:
    wgpuDeviceDrop(device.handle)

proc `$`*(info: WgpuAdapterInfo): string =
  result = "WgpuAdapter: " & info.name & "\n"
  result &= "  Backend: " & $info.backendType & "\n"
  result &= "  Type: " & $info.adapterType & "\n"
  result &= "  Max Buffer Size: " & $(info.limits.maxBufferSize div (1024 * 1024)) & " MiB\n"
  result &= "  Max Workgroup Size: " & $info.limits.maxComputeWorkgroupSizeX & "x" &
            $info.limits.maxComputeWorkgroupSizeY & "x" & $info.limits.maxComputeWorkgroupSizeZ & "\n"
  result &= "  Max Invocations/Workgroup: " & $info.limits.maxComputeInvocationsPerWorkgroup

proc `$`*(adapter: WgpuAdapter): string =
  $adapter.info

proc `$`*(device: WgpuDevice): string =
  "WgpuDevice(adapter=" & device.adapter.info.name & ")"

# Queue Operations
proc submitCommands*(device: WgpuDevice, commandBuffer: WGPUCommandBuffer): NwgResult[void] =
  ## Submit a command buffer to the device queue.
  if device.queue == WGPU_QUEUE_NULL:
    return err[void](ekQueueOperationFailed, "Device has no queue")
  wgpuQueueSubmit(device.queue, 1, addr commandBuffer)
  ok()

proc writeBuffer*(device: WgpuDevice, buffer: WGPUBuffer, offset: uint64,
                  data: pointer, size: csize_t): NwgResult[void] =
  ## Write data to a buffer through the device queue.
  if device.queue == WGPU_QUEUE_NULL:
    return err[void](ekQueueOperationFailed, "Device has no queue")
  wgpuQueueWriteBuffer(device.queue, buffer, offset, data, size)
  ok()
