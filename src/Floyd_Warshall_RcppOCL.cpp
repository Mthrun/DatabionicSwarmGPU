
#include "ocl.h"
#include "HelperFunctions.h"

#include <Rcpp.h>
#include <vector>
#include <cmath>
#include <iostream>

using namespace std;
using namespace Rcpp;

// DESCRIPTION
// Build the source for one Floyd-Warshall relaxation step.
//
// INPUT
// None.
//
// OUTPUT
// std::string containing the OpenCL kernel floyd_warshall.
//
// DETAILS
// Kernel arguments: dist is a writable float buffer [N*N] updated in place. k is the
// zero-based intermediate vertex and N the vertex count. Each work item tests the path
// through k for one ordered pair.
std::string get_Kernel_FloydWarshall(){
  
  std::string mykernel1 = R"(
    __kernel void floyd_warshall(
        __global float* dist,
        const int k,
        const int N){
      
      size_t i = get_global_id(0);
      size_t j = get_global_id(1);
      
      if(i < N && j < N){
        float ik = dist[i * N + k];
        float kj = dist[k * N + j];
        float ij = dist[i * N + j];
        
        if(ik + kj < ij){
          dist[i * N + j] = ik + kj;
        }
      }
    }
  )";
  
  return(mykernel1);
}

// DESCRIPTION
// Compute all-pairs shortest path costs on the selected OpenCL device.
//
// INPUT
// dist  NumericMatrix reference [1:N,1:N]. Supply zero diagonal and positive infinity for
//       missing edges. Copied to floats, leaving the R matrix unchanged.
//
// OUTPUT
// Rcpp list with AllSourceShortestPathMatrix [1:N,1:N] of numeric costs,
// NumberPlatforms (count), DeviceName and Feedback (strings). Check NumberPlatforms
// first. With no platform, the matrix is zero and Feedback is absent. Other reported
// failures may return scalar zero for the matrix.
//
// DETAILS
// The host launches one kernel per intermediate vertex, then copies the final costs
// back to doubles.
// [[Rcpp::export]]
Rcpp::List Floyd_Warshall_RcppOCL(Rcpp::NumericMatrix& dist) {
  
  int N    = dist.nrow();                                                       // Process input
  int Size = N * N;                                                             // Prepare input and output buffers
  
  const char* msg2 = "success";
  
  //----------------------------------------------------------------------------
  // Get OpenCL Device
  //----------------------------------------------------------------------------
  
  // OpenCL device search ------------------------------------------------------
  cl_uint numPlatforms = 0;
  clGetPlatformIDs(0, nullptr, &numPlatforms);
  
  if(numPlatforms == 0){
    Rcpp::NumericMatrix outputOnError(N, N); // return zero matrix of dim NxN
    const char* msg = "No device found";
    return Rcpp::List::create(Rcpp::Named("AllSourceShortestPathMatrix")  = outputOnError,
                              Rcpp::Named("NumberPlatforms") = numPlatforms,
                              Rcpp::Named("DeviceName")      = std::string(msg)); 
  }
  
  std::vector<cl_platform_id> platforms(numPlatforms);
  clGetPlatformIDs(numPlatforms, platforms.data(), nullptr);
  cl_uint PlatformIdx = 0;
  cl_uint DeviceNumber = 0;
  cl_uint MaxCU = 0;
  
  for(cl_uint i = 0; i < numPlatforms; ++i){
    cl_uint numDevicesSearch = 0;
    clGetDeviceIDs(platforms[i], CL_DEVICE_TYPE_ALL, 0, NULL, &numDevicesSearch);
    std::vector<cl_device_id> deviceSearch(numDevicesSearch);
    clGetDeviceIDs(platforms[i], CL_DEVICE_TYPE_ALL, numDevicesSearch, deviceSearch.data(), nullptr);
    
    for(cl_uint d = 0; d < numDevicesSearch; ++d){
      cl_uint compute_units = 0;
      clGetDeviceInfo(deviceSearch[d], CL_DEVICE_MAX_COMPUTE_UNITS, sizeof(compute_units), &compute_units, NULL);
      if(compute_units > MaxCU){
        MaxCU        = compute_units;
        PlatformIdx  = i;
        DeviceNumber = d;
      }
    }
  }
  
  // OpenCL device search END --------------------------------------------------
  
  cl_uint numDevices = 0;
  clGetDeviceIDs(platforms[PlatformIdx], CL_DEVICE_TYPE_ALL, 0, nullptr, &numDevices);
  std::vector<cl_device_id> devices(numDevices);
  clGetDeviceIDs(platforms[PlatformIdx], CL_DEVICE_TYPE_ALL, numDevices, devices.data(), nullptr);
  
  char *dev_name = get_device_info_string(devices[DeviceNumber], CL_DEVICE_NAME);
  
  //----------------------------------------------------------------------------
  // Get OpenCL Device END
  //----------------------------------------------------------------------------
  
  std::string mykernel1 = get_Kernel_FloydWarshall();
  
  //----------------------------------------------------------------------------
  // Set up OpenCL context
  //----------------------------------------------------------------------------
  
  cl_int Error0, Error1;
  
  // Context and CommandQueue
  cl_context MyOCLContext     = clCreateContext(nullptr, 1, &devices[DeviceNumber], nullptr, nullptr, &Error0);
  cl_command_queue MyOCLQueue = clCreateCommandQueue(MyOCLContext, devices[DeviceNumber], 0, &Error1);
  
  if(Error0 != CL_SUCCESS){
    msg2 = getErrorString(Error0);
    return Rcpp::List::create(Rcpp::Named("AllSourceShortestPathMatrix") = 0,
                              Rcpp::Named("NumberPlatforms")             = numPlatforms,
                              Rcpp::Named("DeviceName")                  = std::string(dev_name),
                              Rcpp::Named("Feedback")                    = std::string(msg2));
  }
  if(Error1 != CL_SUCCESS){
    msg2 = getErrorString(Error1);
    return Rcpp::List::create(Rcpp::Named("AllSourceShortestPathMatrix") = 0,
                              Rcpp::Named("NumberPlatforms")             = numPlatforms,
                              Rcpp::Named("DeviceName")                  = std::string(dev_name),
                              Rcpp::Named("Feedback")                    = std::string(msg2));
  }
  
  const char* Code1 = mykernel1.c_str();
  size_t CodeLength1 = mykernel1.size();
  cl_program Program_Floyd = clCreateProgramWithSource(MyOCLContext, 1, &Code1, &CodeLength1, &Error0);
  clBuildProgram(Program_Floyd, 1, &devices[DeviceNumber], nullptr, nullptr, nullptr);
  cl_kernel Kernel_Floyd = clCreateKernel(Program_Floyd, "floyd_warshall", &Error1);
  size_t SizeFloyd[2] = {(size_t) N, (size_t) N};
  
  if(Error0 != CL_SUCCESS){
    msg2 = getErrorString(Error0);
    return Rcpp::List::create(Rcpp::Named("AllSourceShortestPathMatrix") = 0,
                              Rcpp::Named("NumberPlatforms")             = numPlatforms,
                              Rcpp::Named("DeviceName")                  = std::string(dev_name),
                              Rcpp::Named("Feedback")                    = std::string(msg2));
  }
  if(Error1 != CL_SUCCESS){
    msg2 = getErrorString(Error1);
    return Rcpp::List::create(Rcpp::Named("AllSourceShortestPathMatrix") = 0,
                              Rcpp::Named("NumberPlatforms")             = numPlatforms,
                              Rcpp::Named("DeviceName")                  = std::string(dev_name),
                              Rcpp::Named("Feedback")                    = std::string(msg2));
  }
  
  // Prepare input and output buffers
  std::vector<float> distVec(dist.begin(), dist.end());
  
  cl_mem clDist = clCreateBuffer(MyOCLContext, CL_MEM_READ_WRITE | CL_MEM_COPY_HOST_PTR, sizeof(float) * Size, distVec.data(), &Error0);
  if(Error0 != CL_SUCCESS){
    msg2 = getErrorString(Error0);
    return Rcpp::List::create(Rcpp::Named("AllSourceShortestPathMatrix") = 0,
                              Rcpp::Named("NumberPlatforms")             = numPlatforms,
                              Rcpp::Named("DeviceName")                  = std::string(dev_name),
                              Rcpp::Named("Feedback")                    = std::string(msg2));
  }
  
  for(int k = 0; k < N; k++){
    // Set kernel arguments
    clSetKernelArg(Kernel_Floyd, 0, sizeof(cl_mem), &clDist);
    clSetKernelArg(Kernel_Floyd, 1, sizeof(int), &k);
    clSetKernelArg(Kernel_Floyd, 2, sizeof(int), &N);
    
    // Execute the kernel
    clEnqueueNDRangeKernel(MyOCLQueue, Kernel_Floyd, 2, nullptr, SizeFloyd, nullptr, 0, nullptr, nullptr);
    Error0 = clFinish(MyOCLQueue);
    
    if(Error0 != CL_SUCCESS){
      msg2 = getErrorString(Error0);
      return Rcpp::List::create(Rcpp::Named("AllSourceShortestPathMatrix") = 0,
                                Rcpp::Named("NumberPlatforms")             = numPlatforms,
                                Rcpp::Named("DeviceName")                  = std::string(dev_name),
                                Rcpp::Named("Feedback")                    = std::string(msg2));
    }
  }
  // Read results from GPU
  clEnqueueReadBuffer(MyOCLQueue, clDist, CL_TRUE, 0, sizeof(float) * N*N, distVec.data(), 0, NULL, NULL);
  
  // Release
  clReleaseKernel(Kernel_Floyd);      // Release the kernel
  clReleaseProgram(Program_Floyd);    // Release the program
  clReleaseMemObject(clDist);         // Release the memory
  clReleaseCommandQueue(MyOCLQueue);  // Release the queue
  clReleaseContext(MyOCLContext);     // Release the context
  
  // Convert the output to Rcpp NumericMatrix
  Rcpp::NumericMatrix output(N, N);
  std::copy(distVec.begin(), distVec.end(), output.begin());
  
  return Rcpp::List::create(Rcpp::Named("AllSourceShortestPathMatrix") = output,
                            Rcpp::Named("NumberPlatforms")             = numPlatforms,
                            Rcpp::Named("DeviceName")                  = std::string(dev_name),
                            Rcpp::Named("Feedback")                    = std::string(msg2)); 
}
