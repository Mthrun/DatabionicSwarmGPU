
#include "ocl.h"
#include "HelperFunctions.h"

#include <Rcpp.h>
#include <vector>
#include <cmath>
#include <iostream>

using namespace std;

// DESCRIPTION
// Compute pairwise row distances with OpenCL using Lorentzian distance, the sum of
// log(1 + absolute difference).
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
Rcpp::List internal_DistanceMatrix_RcppOCL_ld(const Rcpp::NumericMatrix& input){
  // Lorentz distance
  
  // Process input
  int N   = input.nrow();
  int DIM = input.ncol();
  
  // OpenCL device search ------------------------------------------------------
  cl_uint numPlatforms = 0;
  clGetPlatformIDs(0, nullptr, &numPlatforms);
  int DeviceCounter = 0;
  
  const char* msg2;
  
  if(numPlatforms == 0){
    const char* msg  = "No OpenCL platform found";
    msg2 = "No OpenCL platform found";
    return Rcpp::List::create(Rcpp::Named("DistanceMatrix")  = 0,
                              Rcpp::Named("NumberPlatforms") = numPlatforms,
                              Rcpp::Named("NumberDevices")   = DeviceCounter,
                              Rcpp::Named("DeviceName")      = std::string(msg),
                              Rcpp::Named("Feedback")        = std::string(msg2)); 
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
      DeviceCounter = DeviceCounter + 1;
    }
  }
  
  if(DeviceCounter == 0){
    const char* msg  = "No device found";
    msg2 = "No device found";
    return Rcpp::List::create(Rcpp::Named("DistanceMatrix")  = 0,
                              Rcpp::Named("NumberPlatforms") = numPlatforms,
                              Rcpp::Named("NumberDevices")   = DeviceCounter,
                              Rcpp::Named("DeviceName")      = std::string(msg),
                              Rcpp::Named("Feedback")        = std::string(msg2)); 
  }
  
  // OpenCL device search END --------------------------------------------------
  
  cl_uint numDevices = 0;
  clGetDeviceIDs(platforms[PlatformIdx], CL_DEVICE_TYPE_ALL, 0, nullptr, &numDevices);
  std::vector<cl_device_id> devices(numDevices);
  clGetDeviceIDs(platforms[PlatformIdx], CL_DEVICE_TYPE_ALL, numDevices, devices.data(), nullptr);
  
  char *dev_name = get_device_info_string(devices[DeviceNumber], CL_DEVICE_NAME);
  
  std::string mykernel1 = R"(
    __kernel void distance_matrix(
        __global float* output,
        __global float* input,
        const int N,
        const int DIM){
      
      size_t i = get_global_id(0);
      size_t j = get_global_id(1);
      
      if(i < N && j < N){
        if(j < i){
          
          float tmpRes = 0;
          
          for(int k = 0; k < DIM; ++k){
            float tmpVar = log(1 + fabs(input[i+k*N] - input[j+k*N]));
            tmpRes += tmpVar;
          }
          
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
  
  cl_int Error0, Error1;
  
  // Context and CommandQueue
  cl_context MyOCLContext     = clCreateContext(nullptr, 1, &devices[DeviceNumber], nullptr, nullptr, &Error0);
  cl_command_queue MyOCLQueue = clCreateCommandQueue(MyOCLContext, devices[DeviceNumber], 0, &Error0);
  
  // Build and compile the kernel
  const char* Code1 = mykernel1.c_str();
  size_t CodeLength1 = mykernel1.size();
  cl_program Program_DistMat = clCreateProgramWithSource(MyOCLContext, 1, &Code1, &CodeLength1, &Error1);
  clBuildProgram(Program_DistMat, 1, &devices[DeviceNumber], nullptr, nullptr, nullptr);
  cl_kernel Kernel_DistMat = clCreateKernel(Program_DistMat, "distance_matrix", &Error1);
  size_t SizeDistMat[2] = {(size_t) N, (size_t) N};
  
  // Prepare input and output buffers
  int outputSize = N * N;
  std::vector<float> inputVec(input.begin(), input.end());
  std::vector<float> outputVec(outputSize, 0);
  
  cl_mem inputBuffer  = clCreateBuffer(MyOCLContext, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR, sizeof(float) * N * DIM, inputVec.data(), &Error0);
  cl_mem outputBuffer = clCreateBuffer(MyOCLContext, CL_MEM_READ_WRITE, sizeof(float) * N*N, nullptr, &Error0);
  
  // Set kernel arguments
  clSetKernelArg(Kernel_DistMat, 0, sizeof(cl_mem), &outputBuffer);
  clSetKernelArg(Kernel_DistMat, 1, sizeof(cl_mem), &inputBuffer);
  clSetKernelArg(Kernel_DistMat, 2, sizeof(int), &N);
  clSetKernelArg(Kernel_DistMat, 3, sizeof(int), &DIM);
  
  // Execute the kernel
  clEnqueueNDRangeKernel(MyOCLQueue, Kernel_DistMat, 2, nullptr, SizeDistMat, nullptr, 0, nullptr, nullptr);
  // Finish the kernel
  clFinish(MyOCLQueue);
  // Read results from GPU
  clEnqueueReadBuffer(MyOCLQueue, outputBuffer, CL_TRUE, 0, sizeof(float) * N*N, outputVec.data(), 0, NULL, NULL);
  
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
