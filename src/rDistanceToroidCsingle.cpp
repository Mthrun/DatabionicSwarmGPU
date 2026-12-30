// #include <RcppArmadillo.h>
#include <Rcpp.h>

using namespace Rcpp;
using namespace std;
using namespace sugar;

// // [[Rcpp::depends(RcppArmadillo)]]
// DESCRIPTION
// Look up pairwise toroidal grid distances sequentially.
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
NumericMatrix rDistanceToroidCsingle(NumericVector AllDataBotsPosX, NumericVector AllDataBotsPosY,NumericMatrix AllallowedDBPosR0,double Lines,double Columns, NumericVector Nullpunkt){
// Fuer aufrufe in PswarmCPP (einmalig) und pswarm() damit es sich nicht mit der internen CPP fkt von PswarmCPP ueberschneidet
  
    double DBanzahl=AllDataBotsPosX.length();
    NumericMatrix Distances(DBanzahl,DBanzahl);
    NumericVector Dx(DBanzahl);
    NumericVector Dy(DBanzahl);
    NumericVector D1(DBanzahl);
    NumericVector D2(DBanzahl);
    for(int i=0;i<DBanzahl;i++){
      Dx=abs(AllDataBotsPosX-AllDataBotsPosX[i]);
      Dy=abs(AllDataBotsPosY-AllDataBotsPosY[i]);  

      D1=Lines-Dx+1;
      D2=Columns-Dy+1;
      // -1 da im Gegensatz zu R die MAtrixenindizes bei 0 beginnen!
      Dx = pmin(Dx,D1)+Nullpunkt[0]-1; //Toroid machen und an Nullpunkt der Schablone anpassen
      Dy = pmin(Dy,D2)+Nullpunkt[1]-1; //Toroid machen und an Nullpunkt der Schablone anpassen

      for(int j=0;j<DBanzahl;j++){
        Distances(i,j)=AllallowedDBPosR0(Dx[j],Dy[j]);
      }
    }
    return Distances;
}
