\name{dbs_predict_knn_ParetoMajorityVote}
\alias{dbs_predict_knn_ParetoMajorityVote}
\title{Calculate one local vote per input neighbor}
\description{
Classify each test row with one local graph vote per nearest input neighbor.
}
\usage{
dbs_predict_knn_ParetoMajorityVote(kNN, Dist, DistMat2, GOoutput, NTest,
    TrainCls, UCls, Parallel)
}
\arguments{
\item{kNN}{Integer number of input neighbors from 1 to N.}
\item{Dist}{Numeric matrix [1:N,1:N] of training graph distances.}
\item{DistMat2}{Numeric matrix [1:T,1:N] of test-to-training input distances.}
\item{GOoutput}{Numeric adjacency matrix [1:N,1:N] used for the index bounds check.}
\item{NTest}{Integer T, the number of test rows.}
\item{TrainCls}{Numeric labels [1:N] in training order, at least two rows per class.}
\item{UCls}{Sorted numeric vector [1:k] of distinct training labels.}
\item{Parallel}{Logical scalar. TRUE uses a worker cluster when T > 20. FALSE votes sequentially.}
}
\value{
Numeric vector [1:T] of class labels in test order.
}
\details{
For each class, take the 20th percentile of the off-diagonal graph distances
between its training members. For a test case, order training rows by input
distance and take the smallest threshold among classes represented in its first kNN
rows.

Each of those neighbors casts one vote. Its vote is the most frequent label among
training rows strictly inside that graph radius around the neighbor. A tie favors
the smallest tied label. An empty neighborhood gives the first entry of UCls.
Overlapping neighborhoods vote separately. A tie in the final count returns the
label of the closest training row in input space.

DBS_Test_kNN is an internal alias of DBS_Predict_kNN with the same arguments and
result. See \code{\link{DBS_Predict_kNN}} for its interface.
}
\note{Internal interface. Use \code{\link{DBS_Predict_kNN}} for the public entry point.}
\keyword{internal}
