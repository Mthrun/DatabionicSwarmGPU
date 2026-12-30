
#include "ocl.h"
#include "HelperFunctions.h"

#include <Rcpp.h>
#include <vector>
#include <cmath>
#include <iostream>

using namespace std;

// DESCRIPTION
// Select the first OpenCL device with the highest compute-unit count across all device
// types.
//
// INPUT
// None.
//
// OUTPUT
// Rcpp list of scalar fields. Name, Vendor, PlatformName, DriverVersion and
// DeviceVersion are strings. MaxComputeUnits and MaxConstArgs are counts.
// MaxMemoryAllocSize, GlobalMemSize, GlobalMemCacheSize and MaxConstBufferSize are
// sizes in bytes. LocalMemoryType is -1. Without a platform, all twelve fields are the
// string "None". A platform without a usable device raises an R error.
//
// DETAILS
// PlatformName reads the platform identifier as bytes. The R wrapper appends the
// single-allocation limit in decimal GB.
// [[Rcpp::export]]
Rcpp::List get_gpu_info() {
  
  cl_uint numPlatforms = 0;
  
  // OpenCL device search ------------------------------------------------------
  cl_int Error = clGetPlatformIDs(0, nullptr, &numPlatforms);
  
  if(Error != CL_SUCCESS || numPlatforms == 0){
    return Rcpp::List::create(Rcpp::Named("Name")               = std::string("None"),
                              Rcpp::Named("Vendor")             = std::string("None"),
                              Rcpp::Named("PlatformName")       = std::string("None"),
                              Rcpp::Named("DriverVersion")      = std::string("None"),
                              Rcpp::Named("DeviceVersion")      = std::string("None"),
                              Rcpp::Named("MaxComputeUnits")    = std::string("None"),
                              Rcpp::Named("MaxMemoryAllocSize") = std::string("None"),
                              Rcpp::Named("GlobalMemSize")      = std::string("None"),
                              Rcpp::Named("GlobalMemCacheSize") = std::string("None"),
                              Rcpp::Named("MaxConstBufferSize") = std::string("None"),
                              Rcpp::Named("MaxConstArgs")       = std::string("None"),
                              //Rcpp::Named("MaxGlobalVarSize")   = std::string("None"),
                              Rcpp::Named("LocalMemoryType")    = std::string("None"));
  }
  
  std::vector<cl_platform_id> platforms(numPlatforms);
  Error = clGetPlatformIDs(numPlatforms, platforms.data(), nullptr);
  if(Error != CL_SUCCESS){
    Rcpp::stop("OpenCL platform query failed: %s", getErrorString(Error));
  }

  // A platform can be visible even when no device can be queried.
  // Keep the selected handle so that a second enumeration cannot invalidate its index.
  cl_device_id selected = nullptr;
  cl_uint MaxCU = 0;
  for(cl_uint i = 0; i < numPlatforms; ++i){
    cl_uint numDevicesSearch = 0;
    Error = clGetDeviceIDs(platforms[i], CL_DEVICE_TYPE_ALL, 0, nullptr, &numDevicesSearch);
    if(Error != CL_SUCCESS || numDevicesSearch == 0) continue;
    std::vector<cl_device_id> deviceSearch(numDevicesSearch);
    Error = clGetDeviceIDs(platforms[i], CL_DEVICE_TYPE_ALL, numDevicesSearch, deviceSearch.data(), nullptr);
    if(Error != CL_SUCCESS) continue;

    for(cl_uint d = 0; d < numDevicesSearch; ++d){
      cl_uint compute_units = 0;
      Error = clGetDeviceInfo(deviceSearch[d], CL_DEVICE_MAX_COMPUTE_UNITS,
                              sizeof(compute_units), &compute_units, nullptr);
      if(Error == CL_SUCCESS && compute_units > MaxCU){
        MaxCU = compute_units;
        selected = deviceSearch[d];
      }
    }
  }
  if(selected == nullptr){
    if(Error == CL_SUCCESS) Error = CL_DEVICE_NOT_FOUND;
    Rcpp::stop("No accessible OpenCL device: %s", getErrorString(Error));
  }

  const char* dev_device_name    = get_device_info_string(selected, CL_DEVICE_NAME);
  const char *dev_device_vendor  = get_device_info_string(selected, CL_DEVICE_VENDOR);
  const char *dev_platform       = get_device_info_string(selected, CL_DEVICE_PLATFORM);
  const char *dev_driver_version = get_device_info_string(selected, CL_DRIVER_VERSION);
  const char *dev_device_version = get_device_info_string(selected, CL_DEVICE_VERSION);
  
  if(!dev_device_name || !dev_device_vendor || !dev_platform || !dev_driver_version || !dev_device_version){
    Rcpp::stop("Cannot read the selected OpenCL device properties.");
  }

  cl_uint dev_max_compute_units          = get_device_info_cl_uint(selected, CL_DEVICE_MAX_COMPUTE_UNITS);
  cl_ulong dev_device_max_mem_alloc_size = get_device_info_cl_ulong(selected, CL_DEVICE_MAX_MEM_ALLOC_SIZE);
  cl_ulong dev_global_mem_size           = get_device_info_cl_ulong(selected, CL_DEVICE_GLOBAL_MEM_SIZE);
  
  cl_ulong dev_global_mem_cache_size     = get_device_info_cl_ulong(selected, CL_DEVICE_GLOBAL_MEM_CACHE_SIZE);
  cl_ulong dev_max_const_buffer_size     = get_device_info_cl_ulong(selected, CL_DEVICE_MAX_CONSTANT_BUFFER_SIZE);
  cl_uint dev_max_const_args             = get_device_info_cl_uint(selected, CL_DEVICE_MAX_CONSTANT_ARGS);
  //const char *dev_max_global_var_size   = get_device_info_string(selected, CL_DEVICE_MAX_GLOBAL_VARIABLE_SIZE);
  //cl_device_local_mem_type dev_local_memory_type     = get_device_info_string(selected, CL_DEVICE_LOCAL_MEM_TYPE);
  
  return Rcpp::List::create(Rcpp::Named("Name")               = dev_device_name,
                            Rcpp::Named("Vendor")             = dev_device_vendor,
                            Rcpp::Named("PlatformName")       = dev_platform,
                            Rcpp::Named("DriverVersion")      = dev_driver_version,
                            Rcpp::Named("DeviceVersion")      = dev_device_version,
                            Rcpp::Named("MaxComputeUnits")    = dev_max_compute_units,
                            Rcpp::Named("MaxMemoryAllocSize") = dev_device_max_mem_alloc_size,
                            Rcpp::Named("GlobalMemSize")      = dev_global_mem_size,
                            Rcpp::Named("GlobalMemCacheSize") = dev_global_mem_cache_size,
                            Rcpp::Named("MaxConstBufferSize") = dev_max_const_buffer_size,
                            Rcpp::Named("MaxConstArgs")       = dev_max_const_args,
                            //Rcpp::Named("MaxGlobalVarSize")   = dev_max_global_var_size,
                            Rcpp::Named("LocalMemoryType")    = -1);
}
