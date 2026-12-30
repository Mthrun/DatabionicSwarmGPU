GetGPUInfo = function(){
  # DESCRIPTION
  # Query available OpenCL devices and report the first device with the largest number
  # of compute units. The search includes CPU devices.
  #
  # INPUT
  # None.
  #
  # OUTPUT
  # List with twelve named fields and a final unnamed element.
  # Name                   Character string identifying the device.
  # Vendor                 Character string identifying its vendor.
  # PlatformName           Character field obtained from the platform identifier. It is not
  #                        a reliable human-readable platform name.
  # DriverVersion          Character string for the device driver version.
  # DeviceVersion          Character string for the device version.
  # MaxComputeUnits        Numeric scalar giving the maximum number of compute units.
  # MaxMemoryAllocSize     Numeric scalar giving the maximum size in bytes of one
  #                        allocation.
  # GlobalMemSize          Numeric scalar giving global memory in bytes.
  # GlobalMemCacheSize     Numeric scalar giving cache size in bytes.
  # MaxConstBufferSize     Numeric scalar giving the largest constant buffer in bytes.
  # MaxConstArgs           Numeric scalar giving the maximum number of constant arguments.
  # LocalMemoryType        Numeric placeholder with value -1.
  # Unnamed final element  Numeric scalar giving MaxMemoryAllocSize in decimal GB. This
  #                        limit differs from total device memory.
  #
  # DETAILS
  # Requires a functioning OpenCL runtime. If no platform or usable device
  # can be queried the call stops with an R error.

  V = get_gpu_info()
  if(!is.numeric(V$MaxMemoryAllocSize)){
    stop("No accessible OpenCL platform.")
  }

  VRAM = V$MaxMemoryAllocSize/(1000**3) # in GB
  #V$MaxComputeUnits
  
  return(c(V, VRAM))
}
