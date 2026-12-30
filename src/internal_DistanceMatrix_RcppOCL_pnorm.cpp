
#include "ocl.h"
#include "HelperFunctions.h"

#include <Rcpp.h>
#include <vector>
#include <cmath>
#include <iostream>

using namespace std;

// DESCRIPTION
// Report a device discovery or distance computation failure.
//
// INPUT
// numPlatforms  Integer number of OpenCL platforms found.
// numDevices    Integer count of devices encountered.
// dev_name      Borrowed non-null, null-terminated device name or fallback string. Copied
//               into the list.
// Error         cl_int status translated with getErrorString.
//
// OUTPUT
// Rcpp list with DistanceMatrix set to scalar zero, NumberPlatforms, NumberDevices,
// DeviceName and Feedback. Check the counts before using Feedback.
Rcpp::List internal_error_handler_distmat_pnorm(int numPlatforms, int numDevices, const char* dev_name, cl_int Error){
  const char* message = getErrorString(Error);
  return Rcpp::List::create(Rcpp::Named("DistanceMatrix")  = 0,
                            Rcpp::Named("NumberPlatforms") = numPlatforms,
                            Rcpp::Named("NumberDevices")   = numDevices,
                            Rcpp::Named("DeviceName")      = std::string(dev_name),
                            Rcpp::Named("Feedback")        = std::string(message)); 
}

// DESCRIPTION
// Compute pairwise row distances with OpenCL using the p-norm, the p-th root of the
// sum of absolute p-th powers.
//
// INPUT
// input  Read-only NumericMatrix reference [1:N,1:d] of N observations with d features.
//        The device reads a single-precision copy in column-major order.
// p      Required positive integer exponent. Use p >= 1.
//
// OUTPUT
// Rcpp list with DistanceMatrix [1:N,1:N] of numeric distances, NumberPlatforms and
// NumberDevices (counts), DeviceName and Feedback (strings). Reported failures may set
// DistanceMatrix to scalar zero.
//
// DETAILS
// The distance_matrix kernel reads float input [N*d], N and DIM = d and integer p. It
// writes both triangles and the zero diagonal of float output [N*N]. The host copies
// this matrix to R doubles.
// [[Rcpp::export]]
Rcpp::List internal_DistanceMatrix_RcppOCL_pnorm(const Rcpp::NumericMatrix& input, int p){
  
  const char* no_dev_name = "No device";
  int DeviceCounter = 0;
  const char* msg2;
  
  // Process input
  int N   = input.nrow();
  int DIM = input.ncol();
  
  // OpenCL device search ------------------------------------------------------
  cl_uint numPlatforms = 0;
  cl_int Error = clGetPlatformIDs(0, nullptr, &numPlatforms);
  
  if(Error != CL_SUCCESS || numPlatforms == 0){
    if(Error == CL_SUCCESS) Error = CL_DEVICE_NOT_FOUND;
    return(internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, no_dev_name, Error));
  }
  
  std::vector<cl_platform_id> platforms(numPlatforms);
  Error = clGetPlatformIDs(numPlatforms, platforms.data(), nullptr);
  if(Error != CL_SUCCESS){
    return internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, no_dev_name, Error);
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
    DeviceCounter += numDevicesSearch;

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
    return internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, no_dev_name, Error);
  }

  const char *dev_name = get_device_info_string(selected, CL_DEVICE_NAME);
  if(dev_name == nullptr){
    return internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, no_dev_name, CL_INVALID_DEVICE);
  }
  
  std::string mykernel1 = R"(
    __kernel void distance_matrix(
        __global float* output,
        __global float* input,
        const int p,
        const int N,
        const int DIM){
      
      size_t i = get_global_id(0);
      size_t j = get_global_id(1);
      
      if(i < N && j < N){
        if(j < i){
          
          float tmpRes = 0;
          
          for(int k = 0; k < DIM; ++k){
            float tmpVar = pow(input[i+k*N] - input[j+k*N], p);
            tmpRes += fabs(tmpVar);
          }
          
          float inverse = 1/((float) p);
          tmpRes = pow(tmpRes, inverse);
          output[j * N + i] = tmpRes;
          output[i * N + j] = tmpRes;
          
        }else if(i == j){
          output[j * N + i] = 0;
        }
      }else{
        return;
      }
    }
  )";
  
  
  
  // Context and CommandQueue
  cl_context MyOCLContext     = clCreateContext(nullptr, 1, &selected, nullptr, nullptr, &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, dev_name, Error));
  }
  cl_command_queue MyOCLQueue = clCreateCommandQueue(MyOCLContext, selected, 0, &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  // Build and compile the kernel
  const char* Code1 = mykernel1.c_str();
  size_t CodeLength1 = mykernel1.size();
  cl_program Program_DistMat = clCreateProgramWithSource(MyOCLContext, 1, &Code1, &CodeLength1, &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  clBuildProgram(Program_DistMat, 1, &selected, nullptr, nullptr, nullptr);
  cl_kernel Kernel_DistMat = clCreateKernel(Program_DistMat, "distance_matrix", &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  size_t SizeDistMat[2] = {(size_t) N, (size_t) N};
  
  // Prepare input and output buffers
  int outputSize = N * N;
  std::vector<float> inputVec(input.begin(), input.end());
  std::vector<float> outputVec(outputSize, 0);
  
  cl_mem inputBuffer  = clCreateBuffer(MyOCLContext, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR, sizeof(float) * N * DIM, inputVec.data(), &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, dev_name, Error));
  }
  cl_mem outputBuffer = clCreateBuffer(MyOCLContext, CL_MEM_READ_WRITE, sizeof(float) * N*N, nullptr, &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  // Set kernel arguments
  clSetKernelArg(Kernel_DistMat, 0, sizeof(cl_mem), &outputBuffer);
  clSetKernelArg(Kernel_DistMat, 1, sizeof(cl_mem), &inputBuffer);
  clSetKernelArg(Kernel_DistMat, 2, sizeof(int), &p);
  clSetKernelArg(Kernel_DistMat, 3, sizeof(int), &N);
  clSetKernelArg(Kernel_DistMat, 4, sizeof(int), &DIM);
  
  // Execute the kernel
  clEnqueueNDRangeKernel(MyOCLQueue, Kernel_DistMat, 2, nullptr, SizeDistMat, nullptr, 0, nullptr, nullptr);
  // Read results from GPU
  Error = clEnqueueReadBuffer(MyOCLQueue, outputBuffer, CL_TRUE, 0, sizeof(float) * N*N, outputVec.data(), 0, NULL, NULL);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat_pnorm(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  // Release
  clReleaseKernel(Kernel_DistMat);    // Release the kernel
  clReleaseProgram(Program_DistMat);  // Release the program
  clReleaseMemObject(inputBuffer);    // Release the memory
  clReleaseMemObject(outputBuffer);
  clReleaseCommandQueue(MyOCLQueue);  // Release the queue
  clReleaseContext(MyOCLContext);     // Release the context
  
  // Convert the output to Rcpp NumericMatrix
  Rcpp::NumericMatrix output(N, N);
  std::copy(outputVec.begin(), outputVec.end(), output.begin());
  
  msg2 = "success";
  
  return Rcpp::List::create(Rcpp::Named("DistanceMatrix")  = output,
                            Rcpp::Named("NumberPlatforms") = numPlatforms,
                            Rcpp::Named("NumberDevices")   = DeviceCounter,
                            Rcpp::Named("DeviceName")      = std::string(dev_name),
                            Rcpp::Named("Feedback")        = std::string(msg2));
}
