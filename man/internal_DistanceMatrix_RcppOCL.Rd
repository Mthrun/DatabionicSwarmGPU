\name{internal_DistanceMatrix_RcppOCL}
\alias{internal_DistanceMatrix_RcppOCL}
\title{Native Euclidean distances}
\description{
Compute pairwise row distances with OpenCL using Euclidean distance, the square
root of the sum of squared differences.
}
\usage{
internal_DistanceMatrix_RcppOCL(input)
}
\arguments{
\item{input}{Read-only NumericMatrix reference [1:N,1:d] of N observations with d features. The
device reads a single-precision copy in column-major order.}
}
\value{
Rcpp list with DistanceMatrix [1:N,1:N] of numeric distances, NumberPlatforms and
NumberDevices (counts), DeviceName and Feedback (strings). Reported failures may
set DistanceMatrix to scalar zero.
}
\details{
The distance_matrix kernel reads float input [N*d], N and DIM = d. It writes both
triangles and the zero diagonal of float output [N*N]. The host copies this matrix
to R doubles.

The public feature route computes distances with \code{DistanceMatrix}
from the \pkg{BIDistances} package. This kernel is internal.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
