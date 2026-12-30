#ifndef PSWARMEPOCHS_OPENCL_H
#define PSWARMEPOCHS_OPENCL_H

#include "ocl.h"
//#include "CL/cl.hpp"

#include <Rcpp.h>
#include <vector>
#include <cmath>
#include <iostream>

using namespace std;
using namespace Rcpp;

// DESCRIPTION
// Run one OpenCL epoch. The implementation calls the epoch index IterIdx.
//
// INPUT
// i                     Zero-based integer epoch index, currently unused.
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
List PswarmEpochs_OpenCL(int i, NumericVector DataBotsPos, NumericVector DataDists, NumericVector AllallowedDBPosR0,
NumericVector IndPossibleDBPosRe, NumericVector IndPossibleDBPosIm, int Lines,  int Columns, int Radius, int NumAllDB, int NumChoDB, int NumFreeShape1, int NumJumps, int Origin1, int Origin2, double Happiness, int MinIterations, int HappinessInclination, double Eps, bool debug);

#endif
