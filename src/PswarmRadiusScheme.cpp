#include "PswarmEpochs_OpenCL.h"
#include <cmath>

using namespace Rcpp;

// DESCRIPTION
// Process the radius schedule in order, carrying the updated positions into the next
// epoch.
//
// INPUT
// RadiusVector       NumericVector [1:m] of positive integer radii.
// NumEpochs          Positive integer m, number of scheduled epochs.
// JumpsPerRadiusRe   List [1:m] of numeric line offset vectors.
// JumpsPerRadiusIm   List [1:m] of corresponding column offsets.
// pp                 NumericVector of at least m movement fractions in (0,1]. Each rounded
//                    mover count must fit its offset pool.
// DataBotsPos        NumericVector of length (2*(J+1)+1)*N. First J proposal blocks and
//                    one current block of N line indices, then the same layout for column
//                    indices, then N scores. Coordinates are one-based. Copied to shorts
//                    on the device.
// DataDists          NumericVector [1:N*N] of column-major distances, copied to float.
// AllallowedDBPosR0  NumericVector [1:S*S] of column-major radii, copied to short.
// Lines              Positive even integer line count.
// Columns            Integer column count divisible by four, at least Lines.
// NumAllDB           Integer N, number of DataBots.
// NumFreeShape1      Integer S, side of the lookup table, normally Columns + 1.
// NumJumps           Positive integer J of proposals per agent.
// Origin1            One-based integer line of the origin in the table.
// Origin2            One-based integer column of the origin in the table.
// Happiness          Double baseline for local scores and initial trace entry.
// Eps                Required double tolerance parameter. The native implementation uses a
//                    fixed 0.00001 instead.
// Debug              Required Boolean diagnostic flag passed through unchanged.
//
// OUTPUT
// Rcpp list with AllDataBotsPos (final packed numeric vector), HappinessCourse
// (concatenated numeric traces), IterationsPerEpochs [1:m] (counts), NumberPlatforms
// (count), DeviceName and Feedback (strings). On failure these fields describe the
// failed epoch only.
//
// DETAILS
// The minimum is ceil(1/pp[i]) iterations with a regression window of 30. The current
// R plotting route adds five to the minimum.
// [[Rcpp::export]]
Rcpp::List PswarmRadiusScheme(NumericVector RadiusVector, int NumEpochs,
                              List JumpsPerRadiusRe, List JumpsPerRadiusIm,
                              NumericVector pp, NumericVector DataBotsPos,
                              NumericVector DataDists, NumericVector AllallowedDBPosR0,
                              int Lines, int Columns, int NumAllDB,
                              int NumFreeShape1, int NumJumps,
                              int Origin1, int Origin2,
                              double Happiness, double Eps,
                              bool Debug){
  
  int Radius;
  int MinIterations;
  int HappinessInclination;
  int NumChoDB;
  
  NumericVector IndPossibleDBPosRe;
  NumericVector IndPossibleDBPosIm;
  
  NumericVector HappinessCourse;
  NumericVector FinalHappinessCourse;
  NumericVector IterationsPerEpochs(NumEpochs);
  
  List ListRes;
  
  const char* msg = "success";
  const char* feedback = "Init0";
  
  //float progress = 0.0;
  
  for(int i = 0; i < NumEpochs; i++){
    Radius               = RadiusVector[i];
    MinIterations        = ceil(1 / pp[i]);
    HappinessInclination = 30;
    NumChoDB             = round(pp[i] * NumAllDB);
    
    IndPossibleDBPosRe   = JumpsPerRadiusRe(i);
    IndPossibleDBPosIm   = JumpsPerRadiusIm(i);
    
    ListRes = PswarmEpochs_OpenCL(i, DataBotsPos, DataDists, AllallowedDBPosR0,
                                  IndPossibleDBPosRe, IndPossibleDBPosIm,
                                  Lines, Columns, Radius, NumAllDB, NumChoDB,
                                  NumFreeShape1, NumJumps, Origin1, Origin2,
                                  Happiness, MinIterations, HappinessInclination,
                                  Eps, Debug);
    
    feedback = ListRes["Feedback"];
    
    if(std::string(feedback) != (std::string(msg))){
      return Rcpp::List::create(Rcpp::Named("AllDataBotsPos")      = ListRes["AllDataBotsPos"],
                                Rcpp::Named("HappinessCourse")     = ListRes["HappinessCourse"],
                                Rcpp::Named("IterationsPerEpochs") = ListRes["fokussiertlaufind"],
                                Rcpp::Named("NumberPlatforms")     = ListRes["NumberPlatforms"],
                                Rcpp::Named("DeviceName")          = ListRes["DeviceName"],
                                Rcpp::Named("Feedback")            = feedback);//ListRes["Feedback"]);
    }
    
    DataBotsPos          = ListRes["AllDataBotsPos"];
    HappinessCourse      = ListRes["HappinessCourse"];
    
    for(int j = 0; j < HappinessCourse.length(); j++){
      FinalHappinessCourse.push_back(HappinessCourse[j]);
    }
    
    IterationsPerEpochs[i] = ListRes["fokussiertlaufind"];
    
    //progress = (float) (i+1) / (float) NumEpochs;
    //int barWidth = 70;
    //std::cout << "[";
    //int pos = barWidth * progress;
    //for (int j = 0; j < barWidth; j++) {
    //  if (j < pos) std::cout << "=";
    //  else if (j == pos) std::cout << ">";
    //  else std::cout << " ";
    //}
    //std::cout << "] " << int(progress * 100.0) << " %\r";
    //std::cout.flush();
  }
  
  //std::cout << "\n";
  //std::cout << "Computations on GPU have finished." << "\n";
  
  return Rcpp::List::create(Rcpp::Named("AllDataBotsPos")      = DataBotsPos,
                            Rcpp::Named("HappinessCourse")     = FinalHappinessCourse,
                            Rcpp::Named("IterationsPerEpochs") = IterationsPerEpochs,
                            Rcpp::Named("NumberPlatforms")     = ListRes["NumberPlatforms"],
                            Rcpp::Named("DeviceName")          = ListRes["DeviceName"],
                            Rcpp::Named("Feedback")            = std::string(feedback));
}
