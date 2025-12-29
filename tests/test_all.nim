## nim-webgpu-compute Test Suite

import unittest
import strutils
import ../src/nim_webgpu_compute

suite "FFI Types":
  test "WGPURequestAdapterStatus values":
    check WGPURequestAdapterStatus_Success == WGPURequestAdapterStatus(0)
    check WGPURequestAdapterStatus_Unavailable == WGPURequestAdapterStatus(1)
    check WGPURequestAdapterStatus_Error == WGPURequestAdapterStatus(2)

  test "WGPUBackendType values":
    check WGPUBackendType_Vulkan == WGPUBackendType(6)
    check WGPUBackendType_Metal == WGPUBackendType(5)
    check WGPUBackendType_D3D12 == WGPUBackendType(4)

  test "WGPUBackendType string representation":
    check $WGPUBackendType_Vulkan == "Vulkan"
    check $WGPUBackendType_Metal == "Metal"
    check $WGPUBackendType_D3D12 == "D3D12"

  test "Handle null checks":
    check WGPU_INSTANCE_NULL == WGPUInstance(nil)
    check WGPU_ADAPTER_NULL == WGPUAdapter(nil)
    check WGPU_DEVICE_NULL == WGPUDevice(nil)
    check WGPU_BUFFER_NULL == WGPUBuffer(nil)

  test "WGPUBufferUsage flags":
    check WGPUBufferUsage_Storage == WGPUBufferUsage(0x80)
    check WGPUBufferUsage_Uniform == WGPUBufferUsage(0x40)
    check WGPUBufferUsage_CopySrc == WGPUBufferUsage(0x04)
    check WGPUBufferUsage_CopyDst == WGPUBufferUsage(0x08)

  test "WGPUShaderStage flags":
    check WGPUShaderStage_Compute == WGPUShaderStage(0x04)
    check WGPUShaderStage_Vertex == WGPUShaderStage(0x01)
    check WGPUShaderStage_Fragment == WGPUShaderStage(0x02)

  test "WGPUMapMode flags":
    check WGPUMapMode_Read == WGPUMapMode(0x01)
    check WGPUMapMode_Write == WGPUMapMode(0x02)

  test "WGPUBufferBindingType values":
    check WGPUBufferBindingType_Uniform == WGPUBufferBindingType(1)
    check WGPUBufferBindingType_Storage == WGPUBufferBindingType(2)
    check WGPUBufferBindingType_ReadOnlyStorage == WGPUBufferBindingType(3)

  test "WGPUAdapterType values":
    check WGPUAdapterType_DiscreteGPU == WGPUAdapterType(0)
    check WGPUAdapterType_IntegratedGPU == WGPUAdapterType(1)
    check WGPUAdapterType_CPU == WGPUAdapterType(2)

  test "WGPUErrorType string representation":
    check $WGPUErrorType_NoError == "NoError"
    check $WGPUErrorType_Validation == "Validation"
    check $WGPUErrorType_OutOfMemory == "OutOfMemory"
    check $WGPUErrorType_DeviceLost == "DeviceLost"

suite "Error Handling":
  test "Create Ok result":
    let r = ok(42)
    check r.isOk == true
    check r.get == 42

  test "Create Err result":
    let r = err[int](ekDeviceLost)
    check r.isOk == false
    check r.error.kind == ekDeviceLost

  test "getOr returns default on error":
    let r = err[int](ekDeviceLost)
    check r.getOr(100) == 100

  test "errorTypeToNwg converts NoError":
    let r = errorTypeToNwg(WGPUErrorType_NoError)
    check r.isOk == true

  test "errorTypeToNwg converts errors":
    let r1 = errorTypeToNwg(WGPUErrorType_Validation)
    check r1.isOk == false
    check r1.error.kind == ekValidationError

    let r2 = errorTypeToNwg(WGPUErrorType_OutOfMemory)
    check r2.isOk == false
    check r2.error.kind == ekOutOfMemory

    let r3 = errorTypeToNwg(WGPUErrorType_DeviceLost)
    check r3.isOk == false
    check r3.error.kind == ekDeviceLost

  test "adapterStatusToNwg converts success":
    let r = adapterStatusToNwg(WGPURequestAdapterStatus_Success)
    check r.isOk == true

  test "adapterStatusToNwg converts unavailable":
    let r = adapterStatusToNwg(WGPURequestAdapterStatus_Unavailable)
    check r.isOk == false
    check r.error.kind == ekAdapterNotFound

  test "bufferMapStatusToNwg converts success":
    let r = bufferMapStatusToNwg(WGPUBufferMapAsyncStatus_Success)
    check r.isOk == true

  test "bufferMapStatusToNwg converts errors":
    let r = bufferMapStatusToNwg(WGPUBufferMapAsyncStatus_ValidationError)
    check r.isOk == false
    check r.error.kind == ekValidationError

  test "NwgError string representation":
    let e = NwgError(kind: ekDeviceLost, message: "GPU lost")
    let s = $e
    check "Device lost" in s

echo "nim-webgpu-compute v0.0.1 - All tests passed!"
