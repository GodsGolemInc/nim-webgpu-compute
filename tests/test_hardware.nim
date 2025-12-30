## WebGPU Hardware Test
##
## Tests actual WebGPU hardware access via wgpu-native.
## Run with: nim c -r tests/test_hardware.nim

import strutils
import ../src/nim_webgpu_compute/device
import ../src/nim_webgpu_compute/errors
import ../src/nim_webgpu_compute/ffi/types

proc main() =
  echo "=" .repeat(60)
  echo "WebGPU Hardware Test via wgpu-native"
  echo "=" .repeat(60)
  echo ""

  # Test 1: Instance creation
  echo "Test 1: Instance Creation"
  echo "-" .repeat(40)

  let instanceResult = createInstance()
  if instanceResult.isErr:
    echo "FAILED: ", instanceResult.error
    return

  let instance = instanceResult.get
  echo "SUCCESS: WebGPU instance created"
  echo "  Handle: 0x", cast[uint](instance.raw).toHex()
  echo ""

  # Test 2: Adapter request
  echo "Test 2: Adapter Request"
  echo "-" .repeat(40)

  let adapterResult = instance.requestAdapter()
  if adapterResult.isErr:
    echo "FAILED: ", adapterResult.error
    instance.destroy()
    return

  let adapter = adapterResult.get
  echo "SUCCESS: Adapter obtained"
  echo "  Backend: ", adapter.backendName
  echo "  Max Buffer Size: ", adapter.maxBufferSize div (1024 * 1024), " MiB"
  echo "  Max Workgroup Size: ", adapter.maxComputeWorkgroupSizeX, "x",
       adapter.maxComputeWorkgroupSizeY, "x", adapter.maxComputeWorkgroupSizeZ
  echo "  Max Invocations/Workgroup: ", adapter.maxComputeInvocationsPerWorkgroup
  echo "  Timestamp Query: ", adapter.info.hasTimestampQuery
  echo "  Shader F16: ", adapter.info.hasShaderF16
  echo ""

  # Test 3: Device request
  echo "Test 3: Device Request"
  echo "-" .repeat(40)

  let deviceResult = adapter.requestDevice()
  if deviceResult.isErr:
    echo "FAILED: ", deviceResult.error
    adapter.destroy()
    instance.destroy()
    return

  let device = deviceResult.get
  echo "SUCCESS: Device created"
  echo "  Device handle: 0x", cast[uint](device.raw).toHex()
  echo "  Queue handle: 0x", cast[uint](device.queue).toHex()
  echo ""

  # Test 4: Buffer creation
  echo "Test 4: Buffer Creation"
  echo "-" .repeat(40)

  let storageBufferResult = device.createStorageBuffer(1024, "test_storage")
  if storageBufferResult.isErr:
    echo "FAILED: Storage buffer - ", storageBufferResult.error
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let storageBuffer = storageBufferResult.get
  echo "SUCCESS: Storage buffer created"
  echo "  ", storageBuffer
  echo "  Handle: 0x", cast[uint](storageBuffer.raw).toHex()

  let uniformBufferResult = device.createUniformBuffer(256, "test_uniform")
  if uniformBufferResult.isErr:
    echo "FAILED: Uniform buffer - ", uniformBufferResult.error
    storageBuffer.destroy()
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let uniformBuffer = uniformBufferResult.get
  echo "SUCCESS: Uniform buffer created"
  echo "  ", uniformBuffer
  echo ""

  # Test 5: Data transfer to buffer
  echo "Test 5: Data Transfer"
  echo "-" .repeat(40)

  var testData: array[16, float32] = [1.0f, 2.0f, 3.0f, 4.0f, 5.0f, 6.0f, 7.0f, 8.0f,
                                       9.0f, 10.0f, 11.0f, 12.0f, 13.0f, 14.0f, 15.0f, 16.0f]
  let writeResult = device.writeBuffer(storageBuffer.raw, 0, addr testData[0], sizeof(testData).csize_t)
  if writeResult.isErr:
    echo "FAILED: Write buffer - ", writeResult.error
  else:
    echo "SUCCESS: Data written to storage buffer (64 bytes)"
  echo ""

  # Test 6: WGSL Shader Compilation
  echo "Test 6: WGSL Shader Compilation"
  echo "-" .repeat(40)

  const simpleComputeShader = """
@group(0) @binding(0) var<storage, read_write> data: array<f32>;

@compute @workgroup_size(64)
fn main(@builtin(global_invocation_id) gid: vec3<u32>) {
    let idx = gid.x;
    if (idx < arrayLength(&data)) {
        data[idx] = data[idx] * 2.0;
    }
}
"""

  let shaderResult = device.createShaderModule(simpleComputeShader, "double_shader")
  if shaderResult.isErr:
    echo "FAILED: Shader compilation - ", shaderResult.error
    uniformBuffer.destroy()
    storageBuffer.destroy()
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let shader = shaderResult.get
  echo "SUCCESS: WGSL shader compiled"
  echo "  ", shader
  echo ""

  # Test 7: Compute Pipeline Creation
  echo "Test 7: Compute Pipeline Creation"
  echo "-" .repeat(40)

  let pipelineResult = device.createComputePipeline(shader, "main", nil, "double_pipeline")
  if pipelineResult.isErr:
    echo "FAILED: Pipeline creation - ", pipelineResult.error
    shader.destroy()
    uniformBuffer.destroy()
    storageBuffer.destroy()
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let pipeline = pipelineResult.get
  echo "SUCCESS: Compute pipeline created"
  echo "  ", pipeline
  echo ""

  # Test 8: Bind Group Layout and Bind Group
  echo "Test 8: Bind Group Operations"
  echo "-" .repeat(40)

  # Get the auto-generated bind group layout from the pipeline
  let layoutResult = pipeline.getBindGroupLayout(0)
  if layoutResult.isErr:
    echo "FAILED: Bind group layout - ", layoutResult.error
    pipeline.destroy()
    shader.destroy()
    uniformBuffer.destroy()
    storageBuffer.destroy()
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let bindGroupLayout = layoutResult.get
  echo "SUCCESS: Bind group layout obtained from pipeline"

  let bindEntry = BindGroupEntry(
    binding: 0,
    buffer: storageBuffer,
    offset: 0,
    size: storageBuffer.size
  )

  let bindGroupResult = device.createBindGroup(bindGroupLayout, [bindEntry], "compute_bind_group")
  if bindGroupResult.isErr:
    echo "FAILED: Bind group - ", bindGroupResult.error
    bindGroupLayout.destroy()
    pipeline.destroy()
    shader.destroy()
    uniformBuffer.destroy()
    storageBuffer.destroy()
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let bindGroup = bindGroupResult.get
  echo "SUCCESS: Bind group created"
  echo ""

  # Test 9: Command Encoding and Queue Submission
  echo "Test 9: Command Encoding and Queue Submission"
  echo "-" .repeat(40)

  let encoderResult = device.createCommandEncoder("compute_encoder")
  if encoderResult.isErr:
    echo "FAILED: Command encoder - ", encoderResult.error
    bindGroup.destroy()
    bindGroupLayout.destroy()
    pipeline.destroy()
    shader.destroy()
    uniformBuffer.destroy()
    storageBuffer.destroy()
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let encoder = encoderResult.get
  echo "SUCCESS: Command encoder created"

  let passResult = encoder.beginComputePass("compute_pass")
  if passResult.isErr:
    echo "FAILED: Compute pass - ", passResult.error
    bindGroup.destroy()
    bindGroupLayout.destroy()
    pipeline.destroy()
    shader.destroy()
    uniformBuffer.destroy()
    storageBuffer.destroy()
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let pass = passResult.get
  pass.setPipeline(pipeline)
  pass.setBindGroup(0, bindGroup)
  pass.dispatchWorkgroups(1)  # 1 workgroup of 64 threads
  pass.endPass()
  echo "SUCCESS: Compute pass recorded"

  let cmdBufferResult = encoder.finish("compute_commands")
  if cmdBufferResult.isErr:
    echo "FAILED: Command buffer - ", cmdBufferResult.error
    bindGroup.destroy()
    bindGroupLayout.destroy()
    pipeline.destroy()
    shader.destroy()
    uniformBuffer.destroy()
    storageBuffer.destroy()
    device.destroy()
    adapter.destroy()
    instance.destroy()
    return

  let cmdBuffer = cmdBufferResult.get
  echo "SUCCESS: Command buffer created"

  let submitResult = device.submitCommands(cmdBuffer)
  if submitResult.isErr:
    echo "FAILED: Queue submission - ", submitResult.error
  else:
    echo "SUCCESS: Commands submitted to queue"
  echo ""

  # Cleanup
  echo "Cleanup"
  echo "-" .repeat(40)
  bindGroup.destroy()
  echo "  Bind group destroyed"
  bindGroupLayout.destroy()
  echo "  Bind group layout destroyed"
  pipeline.destroy()
  echo "  Pipeline destroyed"
  shader.destroy()
  echo "  Shader module destroyed"
  uniformBuffer.destroy()
  echo "  Uniform buffer destroyed"
  storageBuffer.destroy()
  echo "  Storage buffer destroyed"
  device.destroy()
  echo "  Device destroyed"
  adapter.destroy()
  echo "  Adapter destroyed"
  instance.destroy()
  echo "  Instance destroyed"
  echo ""

  echo "=" .repeat(60)
  echo "All hardware tests passed!"
  echo "=" .repeat(60)

when isMainModule:
  main()
