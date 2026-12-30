\name{internal_DistanceMatrix_RcppOCL_pnorm}
\alias{internal_DistanceMatrix_RcppOCL_pnorm}
\title{Native p-norm distances}
\description{
Compute pairwise row distances with OpenCL using the p-norm, the p-th root of the
sum of absolute p-th powers.
}
\usage{
internal_DistanceMatrix_RcppOCL_pnorm(input, p)
}
\arguments{
\item{input}{Read-only NumericMatrix reference [1:N,1:d] of N observations with d features. The
device reads a single-precision copy in column-major order.}
\item{p}{Required positive integer exponent. Use p >= 1.}
}
\value{
Rcpp list with DistanceMatrix [1:N,1:N] of numeric distances, NumberPlatforms and
NumberDevices (counts), DeviceName and Feedback (strings). Reported failures may
set DistanceMatrix to scalar zero. Inspect Feedback for the OpenCL status
when platform or device discovery fails.
}
\details{
The distance_matrix kernel reads float input [N*d], N and DIM = d and integer p. It
writes both triangles and the zero diagonal of float output [N*N]. The host copies
this matrix to R doubles.

The public feature route computes distances with \code{DistanceMatrix}
from the \pkg{BIDistances} package. This kernel is internal.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
