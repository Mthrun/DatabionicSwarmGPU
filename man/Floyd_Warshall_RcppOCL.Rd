\name{Floyd_Warshall_RcppOCL}
\alias{Floyd_Warshall_RcppOCL}
\title{Native all-pairs shortest paths}
\description{
Compute all-pairs shortest path costs on the selected OpenCL device.
}
\usage{
Floyd_Warshall_RcppOCL(dist)
}
\arguments{
\item{dist}{NumericMatrix reference [1:N,1:N]. Supply zero diagonal and positive infinity for
missing edges. Copied to floats, leaving the R matrix unchanged.}
}
\value{
Rcpp list with AllSourceShortestPathMatrix [1:N,1:N] of numeric costs,
NumberPlatforms (count), DeviceName and Feedback (strings). Check NumberPlatforms
first. With no platform, the matrix is zero and Feedback is absent. Other reported
failures may return scalar zero for the matrix.
}
\details{
The host launches one kernel per intermediate vertex, then copies the final costs
back to doubles.
}
\note{Internal interface. Use \code{\link{ShortestPathsOCL}} for the public entry point.}
\keyword{internal}
