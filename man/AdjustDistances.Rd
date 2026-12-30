\name{AdjustDistances}
\alias{AdjustDistances}
\title{Weight graph edges and calculate path costs}
\description{
Compute shortest paths on the projection graph with original or density-adjusted
weights.
}
\usage{
AdjustDistances(GOoutput, DistMat, TrainCls = NULL, Adaptation =
    "Distances")
}
\arguments{
\item{GOoutput}{Numeric adjacency matrix [1:N,1:N] with entries 0 and 1.}
\item{DistMat}{Numeric matrix [1:N,1:N] of distances between the same observations.}
\item{TrainCls}{Required for "Density". Numeric vector [1:N] of class labels. NULL (default) is
sufficient for "Distances".}
\item{Adaptation}{(Optional) Character string. "Distances" (default) uses input edge costs. "Density"
applies a logistic factor centered at 0.6 times the smallest cross-class edge cost.
Any other value enters the same second branch.}
}
\value{
Numeric matrix Dist [1:N,1:N] of path costs from ShortestPathsOCL. Off-diagonal
zero costs are treated as absent edges.
}
\note{Internal interface. Use \code{\link{DBS_Train_kNN}} for the public entry point.}
\keyword{internal}
