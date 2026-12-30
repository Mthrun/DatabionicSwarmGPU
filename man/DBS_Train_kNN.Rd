\name{DBS_Train_kNN}
\alias{DBS_Train_kNN}
\title{
Train a supervised DBS classifier
}
\description{
Train a DBS model from feature rows or from their pairwise distances. Supply one
class label per row. The training graph can be reused for several test sets.
}
\usage{
DBS_Train_kNN(TrainDataOrDistance, TrainCls, VDBS = NULL,
DistanceMeasure = "euclidean")
}
\arguments{
\item{TrainDataOrDistance}{Numeric matrix [1:N,1:d] with N training cases and d features, or a symmetric
distance matrix [1:N,1:N] in the same row and column order. A symmetric square matrix
is treated as distances.}
\item{TrainCls}{Numeric vector [1:N] of training class labels in row order. Use integer codes such as
1 to k. Prediction requires at least two cases per represented class to estimate
within-class distances.}
\item{VDBS}{(Optional) Projection list. \code{NULL} (default) computes a new \code{Pswarm}
projection. To reuse a map, supply \code{ProjectedPoints} [1:N,1:2] in training order
and scalar Lines and Columns. Copy these from \code{LC}[1] and \code{LC}[2] of the
\code{Pswarm} result. \code{LC} alone is insufficient.}
\item{DistanceMeasure}{(Optional) Character string passed to \code{BIDistances::DistanceMatrix} for feature
rows. \code{"euclidean"} (default) uses straight-line distance, \code{"manhattan"}
sums absolute differences, \code{"maximum"} takes the largest difference in
magnitude, \code{"sqeuclidean"} squares Euclidean distance and \code{"minkowski"}
uses exponent 2. Use \code{"minkowski_p_3"} for exponent 3 or replace 3 by a positive
exponent. \code{"lorentzian"} sums log(1 + absolute difference) via philentropy when
installed. Other names depend on BIDistances and must yield finite, symmetric,
nonnegative distances between rows without extra arguments. Ignored when computing
the graph from supplied distances.}
}
\details{
The training step maps the points to a grid, constructs the toroidal Delaunay graph
and weights each edge by the distance in the input space. Dist contains shortest path
costs. Class labels enter the voting rule at prediction time. Keep the training order
fixed when supplying joint distances to \code{DBS_Predict_kNN}.
}
\value{
A list with the following fields.
\item{ProjectedPoints}{Numeric matrix [1:N,1:2] of grid positions in training row order, after quantization.}
\item{Lines}{Numeric scalar giving the first grid extent.}
\item{Columns}{Numeric scalar giving the second grid extent.}
\item{TrainData}{Numeric matrix [1:N,1:d] or [1:N,1:N], the original training input.}
\item{TrainCls}{Numeric vector [1:N] of training labels.}
\item{Dist}{Numeric matrix [1:N,1:N] of shortest path costs along the weighted graph.}
\item{GOoutput}{Numeric 0/1 matrix [1:N,1:N] of toroidal Delaunay adjacencies.}
\item{UCls}{Numeric vector [1:k] of distinct observed labels in ascending order.}
\item{NCls}{Scalar count k of distinct observed classes.}
\item{Adaptation}{Character scalar \code{"Distances"}. Edge weights are input distances.}
\item{DistanceMeasure}{Character scalar retaining the requested distance method.}
}
\author{
Quirin Stier
}
\seealso{
\code{\link{DBS_Predict_kNN}}, \code{\link{DBS_Predict_AdaptedkNN}},
\code{\link{Pswarm}}, \code{\link{ShortestPathsOCL}}
}
\examples{
\donttest{
set.seed(42)
Data      = as.matrix(iris[,1:4])
Cls       = as.numeric(iris[,5])

TrainIdx = c(86, 140, 28, 120, 27, 11, 25, 149, 84, 15, 33, 146, 35, 147, 
136, 36, 42, 116, 93, 71, 104, 101, 91, 30, 66, 40, 87, 83, 75, 
96, 89, 74, 129, 105, 122, 130, 12, 52, 99, 80, 10, 8, 31, 108, 
18, 48, 78, 14, 55, 22, 76, 59, 19, 142, 21, 100, 144, 90, 73, 
138, 134, 13, 131, 121, 45, 4, 110, 88, 135, 128, 145, 38, 6, 
124, 69, 49, 77, 133, 95, 5, 50, 65, 72, 150, 57, 118, 79, 143, 
117, 32, 47, 112, 54, 111, 63, 67, 94, 56, 34, 70, 60, 3, 139, 
119, 125, 23, 113, 107, 16, 132, 26, 98, 7, 114, 1, 123, 85, 
17, 64, 41)

TestIdx = c(62, 115, 39, 9, 29, 103, 61, 51, 126, 141, 97, 127, 44, 82, 
37, 81, 24, 102, 137, 68, 20, 58, 106, 2, 43, 109, 92, 53, 46, 
148)

TrainData = Data[TrainIdx, ]
TestData  = Data[TestIdx, ]
TrainCls  = Cls[TrainIdx]
TestCls   = Cls[TestIdx]

# Train DBS model
M_x = DBS_Train_kNN(TrainDataOrDistance = TrainData, TrainCls = TrainCls,
VDBS = NULL, DistanceMeasure = "euclidean")

# Classify with DBS model
P_x = DBS_Predict_kNN(TestData = TestData, Model = M_x, kNN = 5)

# Accuracy
sum(P_x == TestCls)/length(TestCls)

# Contingency table
table(P_x, TestCls)


# Train directly on distances, then predict with training rows first.
D = as.matrix(dist(rbind(TrainData, TestData)))
I = seq_len(nrow(TrainData))
M_d = DBS_Train_kNN(D[I, I], TrainCls)
P_d = DBS_Predict_kNN(TrainAndTestDistance = D, Model = M_d)
table(P_d, TestCls)

# Reuse a projection. The supplied list needs both scalar dimensions.
map = Pswarm(TrainData)
map$Lines = map$LC[1]
map$Columns = map$LC[2]
M_map = DBS_Train_kNN(TrainData, TrainCls, VDBS = map)
dim(M_map$Dist)
}
}
\keyword{DatabionicSwarm}
\keyword{DatabionicSwarmGPU}
\keyword{Classification}
\concept{Supervised learning}
