
#include "ocl.h"
#include "HelperFunctions.h"

#include <Rcpp.h>
#include <vector>
#include <cmath>
#include <iostream>

using namespace std;
using namespace Rcpp;

//#include "utilities.hpp"


// Function to calculate the slope (inclination) of the regression line
// DESCRIPTION
// Estimate the least-squares slope of a recent happiness trace.
//
// INPUT
// x  Read-only reference to a float vector [1:M] of iteration indices.
// y  Read-only reference to a float vector [1:M] of corresponding scores.
//
// OUTPUT
// Float slope. Returns zero for different sizes, empty input or a zero denominator.
float linearRegressionSlope(const vector<float>& x, const vector<float>& y) {
  if (x.size() != y.size() || x.empty()) {
    //cerr << "Error: Input vectors must be of the same size and not empty." << endl;
    return 0.0f;
  }
  
  int n = x.size();
  float sumX = 0, sumY = 0, sumXY = 0, sumX2 = 0;
  
  for (int i = 0; i < n; ++i) {
    sumX += x[i];
    sumY += y[i];
    sumXY += x[i] * y[i];
    sumX2 += x[i] * x[i];
  }
  
  float numerator   = n * sumXY - sumX * sumY;
  float denominator = n * sumX2 - sumX * sumX;
  
  if (denominator == 0) {
    //cerr << "Error: Denominator is zero, cannot compute slope (vertical line?)." << endl;
    return 0.0f;
  }
  
  return numerator / denominator;
}


// DESCRIPTION
// Build OpenCL source to propose wrapped moves and reject occupied targets.
//
// INPUT
// None.
//
// OUTPUT
// std::string containing the new_positions kernel.
//
// DETAILS
// Kernel layout: NumAllDB = N agents, J proposals, NumBK1 = (J + 1)*N per coordinate,
// NumBK2 = J*N proposal entries. DataBotsPos is a writable short buffer of packed
// coordinates and scores. Read line and column shifts CoordsMoveRe and CoordsMoveIm
// (short, J*NumChoDB each) and ChosenForJump (int permutation of N zero-based
// indices). Lines and Columns are integer grid periods. NumChoDB is the selected
// count. The current configuration remains in the last coordinate blocks.
std::string get_KernelNewPositions(){
  
  std::string KernelNewPositions = R"(
    __kernel void new_positions(
        __global short int* DataBotsPos,
        __global short int* CoordsMoveRe,
        __global short int* CoordsMoveIm,
        __global int* ChosenForJump,
        const int Lines,
        const int Columns,
        const int NumBK1,
        const int NumBK2,
        const int NumAllDB,
        const int NumChoDB){
      
      size_t i = get_global_id(0);
      
      // Das muss hier nicht aktiv gesetzt werden:
      // if((i >= NumBK2) && (i < NumBK1)){ // Simply pass old positions
      //   DataBotsPos[i]          = DataBotsPos[i];
      //   DataBotsPos[i + NumBK1] = DataBotsPos[i + NumBK1];
      // }
      // 
      // if((i >= NumBK1) && (i < (NumBK1 + NumAllDB))){ // Simply pass happiness
      //   DataBotsPos[i + NumBK1] = DataBotsPos[i + NumBK1];
      // }
      
      if(i < NumBK2){ // Compute new positions for selected, pass old positions for remaining
        
        int Counter = 0;
        int Check   = i;
        
        while(Check >= NumAllDB){
          Check   = Check - NumAllDB;
          Counter = Counter + 1;
        }
        
        int db = (int) ChosenForJump[Check];
        
        if(Check < NumChoDB){
          int PosOldRe = (int) DataBotsPos[db + NumBK2];
          int PosOldIm = (int) DataBotsPos[db + NumBK2 + NumBK1];
          
          int PosNewRe = PosOldRe + (int) CoordsMoveRe[Check + Counter * NumChoDB];
          int PosNewIm = PosOldIm + (int) CoordsMoveIm[Check + Counter * NumChoDB];
          
          while(PosNewRe > Lines){
            PosNewRe = PosNewRe - Lines;
          }
          while(PosNewRe <= 0){
            PosNewRe = PosNewRe + Lines;
          }
          
          while(PosNewIm > Columns){
            PosNewIm = PosNewIm - Columns;
          }
          while(PosNewIm <= 0){
            PosNewIm = PosNewIm + Columns;
          }
          
          int Res = 0;
          
          for(int j = 0; j < NumAllDB; j++){
            if((PosNewRe == (int) DataBotsPos[j + NumBK2]) && (PosNewIm == (int) DataBotsPos[j + NumBK2 + NumBK1])){
              Res = 1;
            }
          }
          
          if(Res == 0){
            DataBotsPos[db + Counter * NumAllDB]          = (short int) PosNewRe;
            DataBotsPos[db + Counter * NumAllDB + NumBK1] = (short int) PosNewIm;
          }else{
            DataBotsPos[db + Counter * NumAllDB]          = (short int) PosOldRe;
            DataBotsPos[db + Counter * NumAllDB + NumBK1] = (short int) PosOldIm;
          }
        }else{
          DataBotsPos[db + Counter * NumAllDB]          = DataBotsPos[db + NumBK2];
          DataBotsPos[db + Counter * NumAllDB + NumBK1] = DataBotsPos[db + NumBK2 + NumBK1];
        }    
      }
    }
  
  )";
  
  return(KernelNewPositions);
}

// DESCRIPTION
// Build OpenCL source to score proposed and current positions.
//
// INPUT
// None.
//
// OUTPUT
// std::string containing the calc_happiness kernel.
//
// DETAILS
// Kernel layout: NumAllDB = N agents, J proposals, NumBK1 = (J + 1)*N per coordinate,
// NumBK2 = J*N proposal entries. Read short DataBotsPos, float DataDists [N*N], short
// radius table AllallowedDBPosR0 [S*S], Lines, Columns, one-based Origin1 and Origin2,
// Radius and NumFreeShape1 = S. For each position, subtract the weighted mean input
// distance from float Happiness. When the denominator is at most Eps, use Happiness.
// Write float output [NumBK1].
std::string get_KernelCalcHappiness(){
  std::string KernelCalcHappiness = R"(
    __kernel void calc_happiness(
        __global float* output,
        __global short int* DataBotsPos,
        __global float* DataDists,
        __global short int* AllallowedDBPosR0,
        const int Lines,
        const int Columns,
        const int Origin1,
        const int Origin2,
        const int Radius,
        const int NumAllDB,
        const int NumFreeShape1,
        const int NumBK1,
        const int NumBK2,
        const float Happiness,
        const float Eps){
      
      size_t i = get_global_id(0);
      
      if(i < NumBK1){
        
        int CurPosRe = (int) DataBotsPos[i];
        int CurPosIm = (int) DataBotsPos[i + NumBK1];
        int Counter = 0;
        int Check   = i;
        
        while(Check >= NumAllDB){
          Check   = Check - NumAllDB;
          Counter = Counter + 1;
        }
        
        float Sum1       = 0.0f;
        float Sum2       = 0.0f;
        float HappinessI = 0.0f;
        float pi         = 3.1416f; // floats: max 6 decimals - 3.141592
        float Inv        = 1/(pi * Radius * Radius);
        
        int Dx;
        int Dy;
        int D1;
        int D2;
        float tmpResD;
        float tmpRes1;
        
        for(int j = 0; j < NumAllDB; j++){
          Dx      = abs(CurPosRe - (int) DataBotsPos[j + Counter * NumAllDB]);
          Dy      = abs(CurPosIm - (int) DataBotsPos[j + Counter * NumAllDB + NumBK1]);
          D1      = Lines-Dx+1;
          D2      = Columns-Dy+1;
          Dx      = min(Dx, D1) + Origin1 - 1;
          Dy      = min(Dy, D2) + Origin2 - 1;
          tmpResD = (float) AllallowedDBPosR0[(Dx + Dy * NumFreeShape1)];
          tmpRes1 = fmax(0.0f, (1.0f - ((tmpResD*tmpResD)*Inv)));
          Sum1    = Sum1 + tmpRes1;
          Sum2    = Sum2 + tmpRes1 * DataDists[Check + j * NumAllDB];
        }
        
        if(Sum1 <= Eps){
          HappinessI = Happiness;
        }else{
          HappinessI = Happiness - (Sum2/Sum1);
        }
        
        output[i] = HappinessI;
      }
    }
  )";
  
  return(KernelCalcHappiness);
}

// DESCRIPTION
// Build OpenCL source to keep only strictly improving proposals.
//
// INPUT
// None.
//
// OUTPUT
// std::string containing the select_best_happiness kernel.
//
// DETAILS
// Kernel layout: NumAllDB = N agents, J proposals, NumBK1 = (J + 1)*N per coordinate,
// NumBK2 = J*N proposal entries. Read float LocalHappiness [NumBK1]. NumJumps = J.
// Update short DataBotsPos in place by copying the winning coordinates into every
// block and storing the selected score as a short in the final N entries.
std::string get_KernelSelectBestHappiness(){
  
  std::string KernelSelectBestHappiness = R"(
    __kernel void select_best_happiness(
        __global short int* DataBotsPos,
        __global float* LocalHappiness,
        const int NumAllDB,
        const int NumBK1,
        const int NumJumps){
      
      size_t i = get_global_id(0);
      
      if(i < NumAllDB){
        int ind = 0;
        float HappinessNew = LocalHappiness[i];
        
        for(int j = 1; j < NumJumps; j++){
          if(HappinessNew < LocalHappiness[i + j * NumAllDB]){
            HappinessNew = LocalHappiness[i + j * NumAllDB];
            ind = j;
          }
        }
        
        float HappinessOld = LocalHappiness[i + NumJumps * NumAllDB];
        
        if(HappinessNew > HappinessOld){
          for(int j = 0; j < (NumJumps+1); j++){
            DataBotsPos[i + j * NumAllDB]          = DataBotsPos[i + ind * NumAllDB];
            DataBotsPos[i + j * NumAllDB + NumBK1] = DataBotsPos[i + ind * NumAllDB + NumBK1];
          }
          DataBotsPos[2*NumBK1 + i] = HappinessNew;
        }else{
          for(int j = 0; j < (NumJumps+1); j++){
            DataBotsPos[i + j * NumAllDB]          = DataBotsPos[i + NumJumps * NumAllDB];
            DataBotsPos[i + j * NumAllDB + NumBK1] = DataBotsPos[i + NumJumps * NumAllDB + NumBK1];
          }
          DataBotsPos[2*NumBK1 + i] = HappinessOld;
        }
      }
    }
  )";
  
  return(KernelSelectBestHappiness);
}

// DESCRIPTION
// Package a failed OpenCL epoch for the caller.
//
// INPUT
// numPlatforms  Integer platform count.
// dev_name      Borrowed non-null, null-terminated device name, copied into the list.
// msg           Borrowed non-null, null-terminated diagnostic string, copied into the list.
//
// OUTPUT
// Rcpp list with scalar zeros for AllDataBotsPos, HappinessCourse and
// fokussiertlaufind, plus NumberPlatforms, DeviceName and Feedback.
Rcpp::List PswarmEpoch_OpenCL_ErrorHandler(int numPlatforms, char* dev_name, const char* msg){
  return Rcpp::List::create(Rcpp::Named("AllDataBotsPos")    = 0,
                            Rcpp::Named("HappinessCourse")   = 0,
                            Rcpp::Named("fokussiertlaufind") = 0,
                            Rcpp::Named("NumberPlatforms")   = numPlatforms,
                            Rcpp::Named("DeviceName")        = std::string(dev_name),
                            Rcpp::Named("Feedback")          = std::string(msg)); 
}

// DESCRIPTION
// Run one radius of the swarm game on an OpenCL device.
//
// INPUT
// IterIdx               Zero-based integer epoch index, currently unused.
// DataBotsPos           NumericVector of length (2*(J+1)+1)*N. First J proposal blocks and
//                       one current block of N line indices, then the same layout for
//                       column indices, then N scores. Coordinates are one-based. Copied
//                       to shorts on the device.
// DataDists             NumericVector [1:N*N] of column-major distances, copied to float.
// AllallowedDBPosR0     NumericVector [1:S*S] of column-major radii, copied to short.
// IndPossibleDBPosRe    NumericVector [1:B] of candidate line offsets.
// IndPossibleDBPosIm    NumericVector [1:B] of paired column offsets.
// Lines                 Positive even integer line count.
// Columns               Integer column count divisible by four, at least Lines.
// Radius                Positive integer neighborhood radius.
// NumAllDB              Integer N, the number of DataBots.
// NumChoDB              Integer number of movers sampled without replacement, at most
//                       min(N,B).
// NumFreeShape1         Integer S, side of the lookup table, normally Columns + 1.
// NumJumps              Positive integer J of proposals per agent.
// Origin1               One-based integer line of the origin in the table.
// Origin2               One-based integer column of the origin in the table.
// Happiness             Double baseline for local scores and initial trace entry.
// MinIterations         Integer iteration threshold before testing the slope.
// HappinessInclination  Positive integer window length for the regression slope.
// Eps                   Required double tolerance parameter. The native implementation
//                       uses a fixed 0.00001 instead.
// debug                 Required Boolean flag, currently unused.
//
// OUTPUT
// Rcpp list with AllDataBotsPos (new numeric vector in the packed input layout),
// HappinessCourse (initial value plus one sum per iteration), fokussiertlaufind
// (iteration count), NumberPlatforms (count), DeviceName and Feedback (strings). Check
// platform count and feedback before reading the arrays.
//
// DETAILS
// Samples with the R random generator. Coordinates, radii and selected scores must fit
// signed short storage. After the minimum, stop when the slope drops below the fixed
// threshold or the iteration count exceeds 500.
// [[Rcpp::export]]
Rcpp::List PswarmEpochs_OpenCL(int IterIdx,
                               Rcpp::NumericVector DataBotsPos,
                               Rcpp::NumericVector DataDists,
                               Rcpp::NumericVector AllallowedDBPosR0,
                               Rcpp::NumericVector IndPossibleDBPosRe,
                               Rcpp::NumericVector IndPossibleDBPosIm,
                               int Lines, int Columns,
                               int Radius,
                               int NumAllDB, int NumChoDB,
                               int NumFreeShape1, int NumJumps,
                               int Origin1, int Origin2,
                               double Happiness,
                               int MinIterations,
                               int HappinessInclination,
                               double Eps,
                               bool debug) {
  // 
  // Author: Quirin Stier 2022
  
  bool Jumping  = 1;
  int Iteration = 0;
  int NumBK1    = (NumJumps + 1) * NumAllDB; // Range of all positions
  int NumBK0    = 2*NumBK1+NumAllDB;    // Range of all positions and happiness
  int NumBK2    = NumJumps * NumAllDB; // Range of choosable positions
  int NumBK4    = NumJumps * NumChoDB;
  int KeyPossiblePositionLen = IndPossibleDBPosRe.length();
  
  //float Epsilon = 0.00001f;
  float Epsilon     = 0.00001f;
  float flHappiness = (float) Happiness;
  
  
  // TODO
  // 4. Local memory (-> fix NumJumps to 4?)
  // 5. for loop der PswarmEpochsGPU.R in C++ wie bei RcppParallel schon
  // 7. Samplen innerhalb von OpenCL statt Übergabe aus Rcpp nach GPU?
  // 
  
  // OpenCL device search ------------------------------------------------------
  cl_uint numPlatforms = 0;
  clGetPlatformIDs(0, nullptr, &numPlatforms);
  
  if(numPlatforms == 0){
    const char* msg  = "No device found";
    return Rcpp::List::create(Rcpp::Named("AllDataBotsPos")    = DataBotsPos,
                              Rcpp::Named("HappinessCourse")   = 0,
                              Rcpp::Named("fokussiertlaufind") = 0,
                              Rcpp::Named("NumberPlatforms")   = numPlatforms,
                              Rcpp::Named("DeviceName")        = std::string(msg),
                              Rcpp::Named("Feedback")          = std::string(msg));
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
  
  std::string KernelNewPositions        = get_KernelNewPositions();
  std::string KernelCalcHappiness       = get_KernelCalcHappiness();
  std::string KernelSelectBestHappiness = get_KernelSelectBestHappiness();
  
  NumericVector ChosenForJump(NumAllDB);
  NumericVector CoordsMoveRe(NumBK4);
  NumericVector CoordsMoveIm(NumBK4);
  NumericVector tmpVec(NumChoDB);
  
  //float slopeVec;
  
  NumericVector KeyPossiblePosition(KeyPossiblePositionLen);
  NumericVector KeyBot(NumAllDB); //dummy
  
  for(int i = 0; i < NumAllDB; i++){
    KeyBot(i) = i;
  }
  for(int i = 0; i < KeyPossiblePositionLen; i++){
    KeyPossiblePosition(i) = i;
  }
  
  NumericVector HappinessCourse;
  NumericVector KeySteigung(HappinessInclination);
  NumericVector HappinessTail(HappinessInclination);
  
  HappinessCourse.push_back(Happiness);
  
  for(int i = 0; i < HappinessInclination; i++){
    KeySteigung(i)=i;
  }
  
  // Convert from Rcpp to Cpp
  std::vector<short int> DataBotsPosVec(DataBotsPos.begin(), DataBotsPos.end());
  std::vector<float> DataDistsVec(DataDists.begin(), DataDists.end());
  std::vector<short int> AllallowedDBPosR0Vec(AllallowedDBPosR0.begin(), AllallowedDBPosR0.end());
  
  //std::vector<float> IndPossibleDBPosReVec(IndPossibleDBPosRe.begin(), IndPossibleDBPosRe.end());
  //std::vector<float> IndPossibleDBPosImVec(IndPossibleDBPosIm.begin(), IndPossibleDBPosIm.end());
  
  std::vector<short int> CoordsMoveReVec(NumBK4);
  std::vector<short int> CoordsMoveImVec(NumBK4);
  //std::vector<int> ChosenForJumpEnlarged(NumBK2);
  
  std::vector<int> ChosenForJumpVec(NumAllDB);
  
  
  //----------------------------------------------------------------------------
  // ---- OpenCL ----
  // Setup OpenCL
  cl_int Error0, Error1, Error2;
  
  // Context and CommandQueue
  cl_context MyOCLContext     = clCreateContext(nullptr, 1, &devices[DeviceNumber], nullptr, nullptr, &Error0);
  cl_command_queue MyOCLQueue = clCreateCommandQueue(MyOCLContext, devices[DeviceNumber], 0, &Error1);
  
  if(Error0 != CL_SUCCESS){
    // Release statements
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error0);
    return Rcpp::List::create(Rcpp::Named("AllDataBotsPos")    = 0,
                              Rcpp::Named("HappinessCourse")   = 0,
                              Rcpp::Named("fokussiertlaufind") = 0,
                              Rcpp::Named("NumberPlatforms")   = numPlatforms,
                              Rcpp::Named("DeviceName")        = std::string(dev_name),
                              Rcpp::Named("Feedback")          = std::string(msg2)); 
  }
  
  if(Error1 != CL_SUCCESS){
    // Release statements
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error1);
    return Rcpp::List::create(Rcpp::Named("AllDataBotsPos")    = 0,
                              Rcpp::Named("HappinessCourse")   = 0,
                              Rcpp::Named("fokussiertlaufind") = 0,
                              Rcpp::Named("NumberPlatforms")   = numPlatforms,
                              Rcpp::Named("DeviceName")        = std::string(dev_name),
                              Rcpp::Named("Feedback")          = std::string(msg2)); 
  }
  
  // Define kernel functions: New positions
  const char* Code1 = KernelNewPositions.c_str();
  size_t CodeLength1 = KernelNewPositions.size();
  cl_program Program_NewPosition = clCreateProgramWithSource(MyOCLContext, 1, &Code1, &CodeLength1, &Error0);
  clBuildProgram(Program_NewPosition, 1, &devices[DeviceNumber], nullptr, nullptr, nullptr);
  cl_kernel Kernel_NewPosition = clCreateKernel(Program_NewPosition, "new_positions", &Error0);
  //size_t SizeNewPosition = size_t(NumBK1 + NumAllDB);
  // Man muss das nur über alle Stellen drüberlaufen lassen, Happiness muss nicht aktiv mitübertragen werden!
  size_t SizeNewPosition = size_t(NumBK1);
  
  // Define kernel functions: Calculate happiness
  const char* Code2 = KernelCalcHappiness.c_str();
  size_t CodeLength2 = KernelCalcHappiness.size();
  cl_program Program_CalcHappiness = clCreateProgramWithSource(MyOCLContext, 1, &Code2, &CodeLength2, &Error1);
  clBuildProgram(Program_CalcHappiness, 1, &devices[DeviceNumber], nullptr, nullptr, nullptr);
  cl_kernel Kernel_CalcHappiness = clCreateKernel(Program_CalcHappiness, "calc_happiness", &Error1);
  size_t SizeCalcHappiness = size_t(NumBK1);
  
  // Define kernel functions: Select best happiness
  const char* Code3 = KernelSelectBestHappiness.c_str();
  size_t CodeLength3 = KernelSelectBestHappiness.size();
  cl_program Program_SelectBestHappiness = clCreateProgramWithSource(MyOCLContext, 1, &Code3, &CodeLength3, &Error2);
  clBuildProgram(Program_SelectBestHappiness, 1, &devices[DeviceNumber], nullptr, nullptr, nullptr);
  cl_kernel Kernel_SelectBestHappiness = clCreateKernel(Program_SelectBestHappiness, "select_best_happiness", &Error2);
  size_t SizeSelectBestHappiness = size_t(NumAllDB);
  
  if(Error0 != CL_SUCCESS){
    // Release statements
    clReleaseKernel(Kernel_NewPosition);             // Release the kernels
    clReleaseKernel(Kernel_CalcHappiness);           // 
    clReleaseKernel(Kernel_SelectBestHappiness);     // 
    
    clReleaseProgram(Program_NewPosition);           // Release the programs
    clReleaseProgram(Program_CalcHappiness);         // 
    clReleaseProgram(Program_SelectBestHappiness);   // 
    
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error0);
    return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
  }
  
  if(Error1 != CL_SUCCESS){
    // Release statements
    clReleaseKernel(Kernel_NewPosition);             // Release the kernels
    clReleaseKernel(Kernel_CalcHappiness);           // 
    clReleaseKernel(Kernel_SelectBestHappiness);     // 
    
    clReleaseProgram(Program_NewPosition);           // Release the programs
    clReleaseProgram(Program_CalcHappiness);         // 
    clReleaseProgram(Program_SelectBestHappiness);   // 
    
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error1);
    return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
  }
  if(Error2 != CL_SUCCESS){
    // Release statements
    clReleaseKernel(Kernel_NewPosition);             // Release the kernels
    clReleaseKernel(Kernel_CalcHappiness);           // 
    clReleaseKernel(Kernel_SelectBestHappiness);     // 
    
    clReleaseProgram(Program_NewPosition);           // Release the programs
    clReleaseProgram(Program_CalcHappiness);         // 
    clReleaseProgram(Program_SelectBestHappiness);   // 
    
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error2);
    return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
  }
  
  
  // Initiate/Instantiate OpenCL buffers:
  // Create OpenCL buffers for static/const variables
  cl_mem DataDistsBuffer         = clCreateBuffer(MyOCLContext, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR, sizeof(float) * NumAllDB*NumAllDB, DataDistsVec.data(), &Error0);
  if(Error0 != CL_SUCCESS){
    // Release statements
    clReleaseKernel(Kernel_NewPosition);             // Release the kernels
    clReleaseKernel(Kernel_CalcHappiness);           // 
    clReleaseKernel(Kernel_SelectBestHappiness);     // 
    
    clReleaseProgram(Program_NewPosition);           // Release the programs
    clReleaseProgram(Program_CalcHappiness);         // 
    clReleaseProgram(Program_SelectBestHappiness);   // 
    
    clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
    
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error0);
    return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
  }
  
  cl_mem AllallowedDBPosR0Buffer = clCreateBuffer(MyOCLContext, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR, sizeof(short int) * (NumFreeShape1*NumFreeShape1), AllallowedDBPosR0Vec.data(), &Error0);
  if(Error0 != CL_SUCCESS){
    // Release statements
    clReleaseKernel(Kernel_NewPosition);             // Release the kernels
    clReleaseKernel(Kernel_CalcHappiness);           // 
    clReleaseKernel(Kernel_SelectBestHappiness);     // 
    
    clReleaseProgram(Program_NewPosition);           // Release the programs
    clReleaseProgram(Program_CalcHappiness);         // 
    clReleaseProgram(Program_SelectBestHappiness);   // 
    
    
    clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
    clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
    
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error0);
    return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
  }
  // Create OpenCL buffers for changing variables
  cl_mem DataBotsPosBuffer = clCreateBuffer(MyOCLContext, CL_MEM_READ_WRITE | CL_MEM_COPY_HOST_PTR, sizeof(short int) * NumBK0, DataBotsPosVec.data(), &Error0);
  if(Error0 != CL_SUCCESS){
    // Release statements
    clReleaseKernel(Kernel_NewPosition);             // Release the kernels
    clReleaseKernel(Kernel_CalcHappiness);           // 
    clReleaseKernel(Kernel_SelectBestHappiness);     // 
    
    clReleaseProgram(Program_NewPosition);           // Release the programs
    clReleaseProgram(Program_CalcHappiness);         // 
    clReleaseProgram(Program_SelectBestHappiness);   // 
    
    
    clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
    clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
    clReleaseMemObject(DataBotsPosBuffer);           // 
    
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error0);
    return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
  }
  cl_mem clLocalHappiness  = clCreateBuffer(MyOCLContext, CL_MEM_READ_WRITE, sizeof(float) * NumBK1, nullptr, &Error0);
  if(Error0 != CL_SUCCESS){
    // Release statements
    clReleaseKernel(Kernel_NewPosition);             // Release the kernels
    clReleaseKernel(Kernel_CalcHappiness);           // 
    clReleaseKernel(Kernel_SelectBestHappiness);     // 
    
    clReleaseProgram(Program_NewPosition);           // Release the programs
    clReleaseProgram(Program_CalcHappiness);         // 
    clReleaseProgram(Program_SelectBestHappiness);   // 
    
    clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
    clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
    clReleaseMemObject(DataBotsPosBuffer);           // 
    clReleaseMemObject(clLocalHappiness);            // 
    
    clReleaseCommandQueue(MyOCLQueue);               // Release the queue
    clReleaseContext(MyOCLContext);                  // Release the context
    
    const char* msg2 = getErrorString(Error0);
    return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
  }
  
  cl_mem CoordsMoveReBuffer;
  cl_mem CoordsMoveImBuffer;
  cl_mem ChosenForJumpBuffer;
  
  while(Jumping){
    
    // Sample/Choose random data points/'databots'/'swarm agents' for moving/jumping around
    // ChosenForJump = Rcpp::sample(KeyBot, NumChoDB, 0);
    ChosenForJump = Rcpp::sample(KeyBot, NumAllDB, 0);
    
    for(int j = 0; j < NumAllDB; j++){
      ChosenForJumpVec[j] = (int) ChosenForJump[j];
    }
    
    // TODO
    // Es braucht kein ChosenForJumpEnlarged
    // Das muss man zurückentwickeln zu ChosenForJump
    // for(int k = 0; k < NumJumps; k++){
    //   for(int j = 0; j < NumAllDB; j++){
    //     ChosenForJumpEnlarged[j + k * NumAllDB] = (short int) ChosenForJump[j];
    //   }
    // }
    
    // Sample/Choose random points as new positions for the databots
    for(int k = 0; k < NumJumps; k++){
      tmpVec = Rcpp::sample(KeyPossiblePosition, NumChoDB, 0);
      for(int j = 0; j < NumChoDB; j++){
        CoordsMoveReVec[j + k * NumChoDB] = (short int) IndPossibleDBPosRe[tmpVec[j]];
        CoordsMoveImVec[j + k * NumChoDB] = (short int) IndPossibleDBPosIm[tmpVec[j]];
      }
    }
    
    CoordsMoveReBuffer = clCreateBuffer(MyOCLContext, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR, sizeof(short int) * NumBK4, CoordsMoveReVec.data(), &Error0);
    if(Error0 != CL_SUCCESS){
      // Release statements
      clReleaseKernel(Kernel_NewPosition);             // Release the kernels
      clReleaseKernel(Kernel_CalcHappiness);           // 
      clReleaseKernel(Kernel_SelectBestHappiness);     // 
      
      clReleaseProgram(Program_NewPosition);           // Release the programs
      clReleaseProgram(Program_CalcHappiness);         // 
      clReleaseProgram(Program_SelectBestHappiness);   // 
      
      
      clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
      clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
      clReleaseMemObject(DataBotsPosBuffer);           // 
      clReleaseMemObject(clLocalHappiness);            // 
      clReleaseMemObject(CoordsMoveReBuffer);          // 
      clReleaseMemObject(CoordsMoveImBuffer);          // 
      clReleaseMemObject(ChosenForJumpBuffer);         // 
      
      clReleaseCommandQueue(MyOCLQueue);               // Release the queue
      clReleaseContext(MyOCLContext);                  // Release the context
      
      const char* msg2 = getErrorString(Error0);
      return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
    }
    CoordsMoveImBuffer = clCreateBuffer(MyOCLContext, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR, sizeof(short int) * NumBK4, CoordsMoveImVec.data(), &Error0);
    if(Error0 != CL_SUCCESS){
      // Release statements
      clReleaseKernel(Kernel_NewPosition);             // Release the kernels
      clReleaseKernel(Kernel_CalcHappiness);           // 
      clReleaseKernel(Kernel_SelectBestHappiness);     // 
      
      clReleaseProgram(Program_NewPosition);           // Release the programs
      clReleaseProgram(Program_CalcHappiness);         // 
      clReleaseProgram(Program_SelectBestHappiness);   // 
      
      
      clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
      clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
      clReleaseMemObject(DataBotsPosBuffer);           // 
      clReleaseMemObject(clLocalHappiness);            // 
      clReleaseMemObject(CoordsMoveReBuffer);          // 
      clReleaseMemObject(CoordsMoveImBuffer);          // 
      clReleaseMemObject(ChosenForJumpBuffer);         // 
      
      clReleaseCommandQueue(MyOCLQueue);               // Release the queue
      clReleaseContext(MyOCLContext);                  // Release the context
      
      const char* msg2 = getErrorString(Error0);
      return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
    }
    ChosenForJumpBuffer = clCreateBuffer(MyOCLContext, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR, sizeof(int) * NumAllDB, ChosenForJumpVec.data(), &Error0);
    if(Error0 != CL_SUCCESS){
      // Release statements
      clReleaseKernel(Kernel_NewPosition);             // Release the kernels
      clReleaseKernel(Kernel_CalcHappiness);           // 
      clReleaseKernel(Kernel_SelectBestHappiness);     // 
      
      clReleaseProgram(Program_NewPosition);           // Release the programs
      clReleaseProgram(Program_CalcHappiness);         // 
      clReleaseProgram(Program_SelectBestHappiness);   // 
      
      
      clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
      clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
      clReleaseMemObject(DataBotsPosBuffer);           // 
      clReleaseMemObject(clLocalHappiness);            // 
      clReleaseMemObject(CoordsMoveReBuffer);          // 
      clReleaseMemObject(CoordsMoveImBuffer);          // 
      clReleaseMemObject(ChosenForJumpBuffer);         // 
      
      clReleaseCommandQueue(MyOCLQueue);               // Release the queue
      clReleaseContext(MyOCLContext);                  // Release the context
      
      const char* msg2 = getErrorString(Error0);
      return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
    }
    
    // Set kernel arguments
    clSetKernelArg(Kernel_NewPosition, 0, sizeof(cl_mem), &DataBotsPosBuffer);
    clSetKernelArg(Kernel_NewPosition, 1, sizeof(cl_mem), &CoordsMoveReBuffer);
    clSetKernelArg(Kernel_NewPosition, 2, sizeof(cl_mem), &CoordsMoveImBuffer);
    clSetKernelArg(Kernel_NewPosition, 3, sizeof(cl_mem), &ChosenForJumpBuffer);
    clSetKernelArg(Kernel_NewPosition, 4, sizeof(int), &Lines);
    clSetKernelArg(Kernel_NewPosition, 5, sizeof(int), &Columns);
    clSetKernelArg(Kernel_NewPosition, 6, sizeof(int), &NumBK1);
    clSetKernelArg(Kernel_NewPosition, 7, sizeof(int), &NumBK2);
    clSetKernelArg(Kernel_NewPosition, 8, sizeof(int), &NumAllDB);
    clSetKernelArg(Kernel_NewPosition, 9, sizeof(int), &NumChoDB);
    
    // Set kernel arguments
    clSetKernelArg(Kernel_CalcHappiness, 0, sizeof(cl_mem), &clLocalHappiness);
    clSetKernelArg(Kernel_CalcHappiness, 1, sizeof(cl_mem), &DataBotsPosBuffer);
    clSetKernelArg(Kernel_CalcHappiness, 2, sizeof(cl_mem), &DataDistsBuffer);
    clSetKernelArg(Kernel_CalcHappiness, 3, sizeof(cl_mem), &AllallowedDBPosR0Buffer);
    clSetKernelArg(Kernel_CalcHappiness, 4, sizeof(int), &Lines);
    clSetKernelArg(Kernel_CalcHappiness, 5, sizeof(int), &Columns);
    clSetKernelArg(Kernel_CalcHappiness, 6, sizeof(int), &Origin1);
    clSetKernelArg(Kernel_CalcHappiness, 7, sizeof(int), &Origin2);
    clSetKernelArg(Kernel_CalcHappiness, 8, sizeof(int), &Radius);
    clSetKernelArg(Kernel_CalcHappiness, 9, sizeof(int), &NumAllDB);
    clSetKernelArg(Kernel_CalcHappiness, 10, sizeof(int), &NumFreeShape1);
    clSetKernelArg(Kernel_CalcHappiness, 11, sizeof(int), &NumBK1);
    clSetKernelArg(Kernel_CalcHappiness, 12, sizeof(int), &NumBK2);
    clSetKernelArg(Kernel_CalcHappiness, 13, sizeof(float), &flHappiness);
    clSetKernelArg(Kernel_CalcHappiness, 14, sizeof(float), &Epsilon);
    
    // Set kernel arguments
    clSetKernelArg(Kernel_SelectBestHappiness, 0, sizeof(cl_mem), &DataBotsPosBuffer);
    clSetKernelArg(Kernel_SelectBestHappiness, 1, sizeof(cl_mem), &clLocalHappiness);
    clSetKernelArg(Kernel_SelectBestHappiness, 2, sizeof(int), &NumAllDB);
    clSetKernelArg(Kernel_SelectBestHappiness, 3, sizeof(int), &NumBK1);
    clSetKernelArg(Kernel_SelectBestHappiness, 4, sizeof(int), &NumJumps);
    
    // Execute the kernels
    clEnqueueNDRangeKernel(MyOCLQueue, Kernel_NewPosition, 1, nullptr, &SizeNewPosition, nullptr, 0, nullptr, nullptr);
    //clFinish(MyOCLQueue);
    Error0 = clFinish(MyOCLQueue);
    if(Error0 != CL_SUCCESS){
      // Release statements
      clReleaseKernel(Kernel_NewPosition);             // Release the kernels
      clReleaseKernel(Kernel_CalcHappiness);           // 
      clReleaseKernel(Kernel_SelectBestHappiness);     // 
      
      clReleaseProgram(Program_NewPosition);           // Release the programs
      clReleaseProgram(Program_CalcHappiness);         // 
      clReleaseProgram(Program_SelectBestHappiness);   // 
      
      
      clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
      clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
      clReleaseMemObject(DataBotsPosBuffer);           // 
      clReleaseMemObject(clLocalHappiness);            // 
      clReleaseMemObject(CoordsMoveReBuffer);          // 
      clReleaseMemObject(CoordsMoveImBuffer);          // 
      clReleaseMemObject(ChosenForJumpBuffer);         // 
      
      clReleaseCommandQueue(MyOCLQueue);               // Release the queue
      clReleaseContext(MyOCLContext);                  // Release the context
      
      const char* msg2 = getErrorString(Error0);
      return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
    }
    
    clEnqueueNDRangeKernel(MyOCLQueue, Kernel_CalcHappiness, 1, nullptr, &SizeCalcHappiness, nullptr, 0, nullptr, nullptr);
    clFinish(MyOCLQueue);
    Error0 = clFinish(MyOCLQueue);
    if(Error0 != CL_SUCCESS){
      // Release statements
      clReleaseKernel(Kernel_NewPosition);             // Release the kernels
      clReleaseKernel(Kernel_CalcHappiness);           // 
      clReleaseKernel(Kernel_SelectBestHappiness);     // 
      
      clReleaseProgram(Program_NewPosition);           // Release the programs
      clReleaseProgram(Program_CalcHappiness);         // 
      clReleaseProgram(Program_SelectBestHappiness);   // 
      
      
      clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
      clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
      clReleaseMemObject(DataBotsPosBuffer);           // 
      clReleaseMemObject(clLocalHappiness);            // 
      clReleaseMemObject(CoordsMoveReBuffer);          // 
      clReleaseMemObject(CoordsMoveImBuffer);          // 
      clReleaseMemObject(ChosenForJumpBuffer);         // 
      
      clReleaseCommandQueue(MyOCLQueue);               // Release the queue
      clReleaseContext(MyOCLContext);                  // Release the context
      
      const char* msg2 = getErrorString(Error0);
      return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
    }
    
    clEnqueueNDRangeKernel(MyOCLQueue, Kernel_SelectBestHappiness, 1, nullptr, &SizeSelectBestHappiness, nullptr, 0, nullptr, nullptr);
    clFinish(MyOCLQueue);
    Error0 = clFinish(MyOCLQueue);
    if(Error0 != CL_SUCCESS){
      // Release statements
      clReleaseKernel(Kernel_NewPosition);             // Release the kernels
      clReleaseKernel(Kernel_CalcHappiness);           // 
      clReleaseKernel(Kernel_SelectBestHappiness);     // 
      
      clReleaseProgram(Program_NewPosition);           // Release the programs
      clReleaseProgram(Program_CalcHappiness);         // 
      clReleaseProgram(Program_SelectBestHappiness);   // 
      
      
      clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
      clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
      clReleaseMemObject(DataBotsPosBuffer);           // 
      clReleaseMemObject(clLocalHappiness);            // 
      clReleaseMemObject(CoordsMoveReBuffer);          // 
      clReleaseMemObject(CoordsMoveImBuffer);          // 
      clReleaseMemObject(ChosenForJumpBuffer);         // 
      
      clReleaseCommandQueue(MyOCLQueue);               // Release the queue
      clReleaseContext(MyOCLContext);                  // Release the context
      
      const char* msg2 = getErrorString(Error0);
      return PswarmEpoch_OpenCL_ErrorHandler(numPlatforms, dev_name, msg2);
    }
    
    //clReleaseMemObject(CoordsMoveReBuffer);          // Release the memory buffers
    //clReleaseMemObject(CoordsMoveImBuffer);          // 
    //clReleaseMemObject(ChosenForJumpEnlargedBuffer); // 
    
    // Read results from GPU
    clEnqueueReadBuffer(MyOCLQueue, DataBotsPosBuffer, CL_TRUE, 0, sizeof(short int) * NumBK0, DataBotsPosVec.data(), 0, NULL, NULL);
    
    float HappinessSum = 0;
    for(int j = 0; j < NumAllDB; j++){
      HappinessSum = HappinessSum + DataBotsPosVec[2*NumBK1 + j];
    }
    
    //std::cout << "HappinessSum: " << HappinessSum << "\n";
    
    double doHappinessSum = (double) HappinessSum;
    HappinessCourse.push_back(doHappinessSum);
    
    //std::cout << "doHappinessSum: " << doHappinessSum << "\n";
    
    Iteration = Iteration+1;
    
    // Moved from the end to inside the while loop
    clReleaseMemObject(CoordsMoveReBuffer);          // 
    clReleaseMemObject(CoordsMoveImBuffer);          // 
    
    if(Iteration > MinIterations){ //if(Iteration > 2){
      
      int MinTail   = std::min(HappinessInclination, Iteration);
      HappinessTail = tail(HappinessCourse, MinTail);
      
      std::vector<float> VecX(MinTail, 0);
      std::vector<float> VecY(MinTail, 0);
      
      for(int j = 0; j < MinTail; j++){
        VecX[j] = j;
        VecY[j] = HappinessTail[j];
      }
      
      float slope = linearRegressionSlope(VecX, VecY);
      //std::cout << "slope: " << slope << "\n";
      
      if(slope < Epsilon){
        Jumping = 0;
      }
      
      if(Iteration > 500){
        //std::cout << "Forcing convergence after 500 Iterations." << "\n";
        Jumping = 0;
      }
    }
  }
  
  
  // Release statements
  clReleaseKernel(Kernel_NewPosition);             // Release the kernels
  clReleaseKernel(Kernel_CalcHappiness);           // 
  clReleaseKernel(Kernel_SelectBestHappiness);     // 
  
  clReleaseProgram(Program_NewPosition);           // Release the programs
  clReleaseProgram(Program_CalcHappiness);         // 
  clReleaseProgram(Program_SelectBestHappiness);   // 
  
  clReleaseMemObject(DataDistsBuffer);             // Release the memory buffers
  clReleaseMemObject(AllallowedDBPosR0Buffer);     // 
  clReleaseMemObject(DataBotsPosBuffer);           // 
  clReleaseMemObject(clLocalHappiness);            // 
  clReleaseMemObject(ChosenForJumpBuffer);         // 
  
  clReleaseCommandQueue(MyOCLQueue);               // Release the queue
  clReleaseContext(MyOCLContext);                  // Release the context
  
  // Convert the output to Rcpp NumericMatrix
  //Rcpp::IntegerVector DataBotsPosResult(NumBK0);
  Rcpp::NumericVector DataBotsPosResult(NumBK0);
  std::copy(DataBotsPosVec.begin(), DataBotsPosVec.end(), DataBotsPosResult.begin());
  
  const char* msg2 = "success";
  
  return Rcpp::List::create(Rcpp::Named("AllDataBotsPos")    = DataBotsPosResult,
                            Rcpp::Named("HappinessCourse")   = HappinessCourse,
                            Rcpp::Named("fokussiertlaufind") = Iteration,
                            Rcpp::Named("NumberPlatforms")   = numPlatforms,
                            Rcpp::Named("DeviceName")        = std::string(dev_name),
                            Rcpp::Named("Feedback")          = std::string(msg2));
}

//VDBS=DatabionicSwarmGPU::Pswarm(Hepta$Data, Cls = Hepta$Cls, PlotIt = T)
//VDBS=DatabionicSwarmGPU::Pswarm(Hepta$Data, Cls = Hepta$Cls, PlotIt = F, Verbose = 5)
//plot(VDBS$ProjectedPoints, col = DefaultColorSequence[Hepta$Cls])

