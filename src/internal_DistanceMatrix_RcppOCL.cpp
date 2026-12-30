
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
Rcpp::List internal_error_handler_distmat(int numPlatforms, int numDevices, const char* dev_name, cl_int Error){
  const char* message = getErrorString(Error);
  return Rcpp::List::create(Rcpp::Named("DistanceMatrix")  = 0,
                            Rcpp::Named("NumberPlatforms") = numPlatforms,
                            Rcpp::Named("NumberDevices")   = numDevices,
                            Rcpp::Named("DeviceName")      = std::string(dev_name),
                            Rcpp::Named("Feedback")        = std::string(message)); 
}

// DESCRIPTION
// Compute pairwise row distances with OpenCL using Euclidean distance, the square root
// of the sum of squared differences.
//
// INPUT
// input  Read-only NumericMatrix reference [1:N,1:d] of N observations with d features.
//        The device reads a single-precision copy in column-major order.
//
// OUTPUT
// Rcpp list with DistanceMatrix [1:N,1:N] of numeric distances, NumberPlatforms and
// NumberDevices (counts), DeviceName and Feedback (strings). Reported failures may set
// DistanceMatrix to scalar zero.
//
// DETAILS
// The distance_matrix kernel reads float input [N*d], N and DIM = d. It writes both
// triangles and the zero diagonal of float output [N*N]. The host copies this matrix
// to R doubles.
// [[Rcpp::export]]
Rcpp::List internal_DistanceMatrix_RcppOCL(const Rcpp::NumericMatrix& input) {
  
  // Process input
  int N   = input.nrow();
  int DIM = input.ncol();
  
  cl_int Error = 0;
  const char* msg2;
  const char* no_dev_name = "No device";
  //const char* dev_name;
  cl_uint numDevices = 0;
  cl_uint numPlatforms = 0;
  int DeviceCounter = 0;
  
  // OpenCL device search ------------------------------------------------------
  clGetPlatformIDs(0, nullptr, &numPlatforms);
  
  if(numPlatforms == 0){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, no_dev_name, Error));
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
    
    if(numDevicesSearch > 0){
      for(cl_uint d = 0; d < numDevicesSearch; ++d){
        cl_uint compute_units = 0;
        clGetDeviceInfo(deviceSearch[d], CL_DEVICE_MAX_COMPUTE_UNITS, sizeof(compute_units), &compute_units, NULL);
        if(compute_units > MaxCU){
          MaxCU        = compute_units;
          PlatformIdx  = i;
          DeviceNumber = d;
        }
        DeviceCounter = DeviceCounter + 1;
      }
    }
  }
  
  if(DeviceCounter == 0){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, no_dev_name, Error));
  }
  
  // OpenCL device search END --------------------------------------------------
  
  clGetDeviceIDs(platforms[PlatformIdx], CL_DEVICE_TYPE_ALL, 0, nullptr, &numDevices);
  std::vector<cl_device_id> devices(numDevices);
  clGetDeviceIDs(platforms[PlatformIdx], CL_DEVICE_TYPE_ALL, numDevices, devices.data(), nullptr);
  
  const char* dev_name = get_device_info_string(devices[DeviceNumber], CL_DEVICE_NAME);
  //char *dev_vend = get_device_info_string(devices[DeviceNumber], CL_DEVICE_VENDOR);
  
  //std::cout << "Chosen device: " << dev_name << "\n";
  //std::cout << "Chosen vendor: " << dev_vend << "\n";
  
  //std::cout << "Chosen device: " << cl_device.getInfo<CL_DEVICE_NAME>() << "\n";
  //std::cout << "Device Version: " << cl_device.getInfo<CL_DRIVER_VERSION>() << "\n";
  
  
  std::string mykernel1 = R"(
    __kernel void distance_matrix(
        __global float* output,
        __global float* input,
        const int N,
        const int DIM){
      
      size_t i = get_global_id(0);
      size_t j = get_global_id(1);
      
      if((i < N) && (j < N)){
        if(j < i){
          
          float tmpRes = 0;
          
          for(int k = 0; k < DIM; ++k){
            float diff = input[i+k*N] - input[j+k*N];
            tmpRes += diff * diff;
          }
          
          tmpRes = sqrt(tmpRes);
          output[j * N + i] = tmpRes;
          output[i * N + j] = tmpRes;
          
        }else if(i == j){
          output[j * N + i] = 0.0f;
        }
      }else{
        return;
      }
    }
  )";
  
  
  // Context
  cl_context MyOCLContext = clCreateContext(nullptr, 1, &devices[DeviceNumber], nullptr, nullptr, &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  // CommandQueue
  cl_command_queue MyOCLQueue = clCreateCommandQueue(MyOCLContext, devices[DeviceNumber], 0, &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  // Build and compile the kernel
  const char* Code1 = mykernel1.c_str();
  size_t CodeLength1 = mykernel1.size();
  cl_program Program_DistMat = clCreateProgramWithSource(MyOCLContext, 1, &Code1, &CodeLength1, &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  Error = clBuildProgram(Program_DistMat, 1, &devices[DeviceNumber], nullptr, nullptr, nullptr);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  cl_kernel Kernel_DistMat = clCreateKernel(Program_DistMat, "distance_matrix", &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  size_t SizeDistMat[2] = {(size_t) N, (size_t) N};
  
  // Prepare input and output buffers
  int outputSize = N * N;
  std::vector<float> inputVec(input.begin(), input.end());
  std::vector<float> outputVec(outputSize, 0);
  
  cl_mem inputBuffer  = clCreateBuffer(MyOCLContext, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR, sizeof(float) * N * DIM, inputVec.data(), &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  cl_mem outputBuffer = clCreateBuffer(MyOCLContext, CL_MEM_READ_WRITE, sizeof(float) * N*N, nullptr, &Error);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
  }
  
  // Set kernel arguments
  clSetKernelArg(Kernel_DistMat, 0, sizeof(cl_mem), &outputBuffer);
  clSetKernelArg(Kernel_DistMat, 1, sizeof(cl_mem), &inputBuffer);
  clSetKernelArg(Kernel_DistMat, 2, sizeof(int), &N);
  clSetKernelArg(Kernel_DistMat, 3, sizeof(int), &DIM);
  
  // Execute the kernel
  clEnqueueNDRangeKernel(MyOCLQueue, Kernel_DistMat, 2, nullptr, SizeDistMat, nullptr, 0, nullptr, nullptr);
  
  // Ensure finishing the kernel and catch errors
  //Error = clFinish(MyOCLQueue);
  //if(Error != CL_SUCCESS){
  //  return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
  //}
  
  // Read results from GPU (finishing)
  Error = clEnqueueReadBuffer(MyOCLQueue, outputBuffer, CL_TRUE, 0, sizeof(float) * N*N, outputVec.data(), 0, NULL, NULL);
  if(Error != CL_SUCCESS){
    return(internal_error_handler_distmat(numPlatforms, DeviceCounter, dev_name, Error));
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
