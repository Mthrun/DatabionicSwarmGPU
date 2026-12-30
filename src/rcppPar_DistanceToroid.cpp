// [[Rcpp::depends(RcppParallel)]]
#include <RcppParallel.h>
//#include <RcppArmadillo.h>
#include <Rcpp.h>

using namespace RcppParallel;
using namespace Rcpp;
using namespace std;

// [[Rcpp::depends(RcppParallel)]]
// Worker for parallelization
struct PolarDistance : public Worker {
  // inputs to read from
  const RVector<double> AllDataBotsPosX;
  const RVector<double> AllDataBotsPosY;
  const RMatrix<double> AllallowedDBPosR0;
  const double Lines;
  const double Columns;
  const RVector<double> Nullpunkt;
  const int DBanzahl;
  
  // output to write to
  RMatrix<double> Distances;
  
  // initialize from Rcpp input and output matrixes (the RMatrix class
  // can be automatically converted to form the Rcpp matrix type)
  // DESCRIPTION
  // Bind the R matrix views for a parallel toroidal distance worker.
  //
  // INPUT
  // AllDataBotsPosX    Read-only NumericVector [1:N] of one-based line indices.
  // AllDataBotsPosY    Read-only NumericVector [1:N] of paired column indices.
  // AllallowedDBPosR0  Read-only NumericMatrix [1:S,1:S] of polar radii, normally S =
  //                    Columns + 1.
  // Lines              Positive double giving the integer line period.
  // Columns            Positive double giving the integer column period.
  // Nullpunkt          Read-only NumericVector [1:2] of one-based origin indices in the
  //                    radius table.
  // DBanzahl           Integer N, number of DataBots.
  // Distances          Writable NumericMatrix [1:N,1:N], initially zero. The worker shares
  //                    this storage with its caller.
  //
  // OUTPUT
  // Constructs a worker referencing the supplied arrays for the duration of parallelFor.
  // Scalar dimensions are copied.
  PolarDistance(const NumericVector AllDataBotsPosX,
                const NumericVector AllDataBotsPosY,
                const NumericMatrix AllallowedDBPosR0,
                const double Lines,
                const double Columns,
                const NumericVector Nullpunkt,
                const int DBanzahl,
                NumericMatrix Distances):
    AllDataBotsPosX(AllDataBotsPosX),
    AllDataBotsPosY(AllDataBotsPosY),
    AllallowedDBPosR0(AllallowedDBPosR0),
    Lines(Lines),
    Columns(Columns),
    Nullpunkt(Nullpunkt),
    DBanzahl(DBanzahl),
    Distances(Distances) {}
  
  // function call operator that work for the specified range (begin/end)
  // DESCRIPTION
  // Evaluate the lower triangle for a range of rows and mirror its costs.
  //
  // INPUT
  // begin  First zero-based row index (std::size_t).
  // end    Exclusive upper row bound (std::size_t), at most N.
  //
  // OUTPUT
  // No return value. Writes Distances(i,j) and Distances(j,i) for begin <= i < end and 0
  // <= j < i. The diagonal is left unchanged.
  void operator()(std::size_t begin, std::size_t end) {
    for(std::size_t i = begin; i < end; i++){
      for(std::size_t j = 0; j < i; j++){
        double Dx = abs(AllDataBotsPosX[j]-AllDataBotsPosX[i]);
        double Dy = abs(AllDataBotsPosY[j]-AllDataBotsPosY[i]);
        double D1 = Lines-Dx+1;
        double D2 = Columns-Dy+1;
        //cout << D2;
        Dx = min(Dx, D1) + Nullpunkt[0]-1;
        Dy = min(Dy, D2) + Nullpunkt[1]-1;
        Distances(i,j) = AllallowedDBPosR0(Dx,Dy);
        Distances(j,i) = AllallowedDBPosR0(Dx,Dy);
        //Distances(i,j) = AllallowedDBPosR0(Dx[j],Dy[j]);
      }
    }
  }
};

// DESCRIPTION
// Look up pairwise toroidal grid distances in parallel.
//
// INPUT
// AllDataBotsPosX    Read-only NumericVector [1:N] of one-based line indices.
// AllDataBotsPosY    Read-only NumericVector [1:N] of paired column indices.
// AllallowedDBPosR0  Read-only NumericMatrix [1:S,1:S] of polar radii, normally S =
//                    Columns + 1.
// Lines              Positive double giving the integer line period.
// Columns            Positive double giving the integer column period.
// Nullpunkt          Read-only NumericVector [1:2] of one-based origin indices in the
//                    radius table.
//
// OUTPUT
// New symmetric NumericMatrix [1:N,1:N] in DataBot order.
//
// DETAILS
// Use the smaller of the coordinate gap and period - gap + 1. Subtract one from the
// supplied origin for zero-based C++ indexing.
// [[Rcpp::export]]
NumericMatrix rcppPar_DistanceToroid(NumericVector AllDataBotsPosX,
                                     NumericVector AllDataBotsPosY,
                                     NumericMatrix AllallowedDBPosR0,
                                     double Lines,
                                     double Columns,
                                     NumericVector Nullpunkt){
  // Fuer aufrufe in PswarmCPP (einmalig) und pswarm() damit es sich nicht mit
  // der internen CPP fkt von PswarmCPP ueberschneidet
  int DBanzahl = AllDataBotsPosX.length();
  NumericMatrix Distances(DBanzahl,DBanzahl);
  //std::size_t end = 10;//AllDataBotsPosX.length();
  // create the worker
  PolarDistance polarDistance(AllDataBotsPosX,
                              AllDataBotsPosY,
                              AllallowedDBPosR0,
                              Lines,
                              Columns,
                              Nullpunkt,
                              DBanzahl,
                              Distances);
  // call it with parallelFor
  parallelFor(0, DBanzahl, polarDistance);
  return Distances;
}

