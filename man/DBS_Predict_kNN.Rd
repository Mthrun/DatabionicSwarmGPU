\name{DBS_Predict_kNN}
\alias{DBS_Predict_kNN}
\alias{DBS_Test_kNN}
\title{
Predict classes with a fitted DBS model
}
\description{
Classify test cases with a supervised or semi-supervised DBS model. Supply
\code{TestData} for a feature model or \code{TrainAndTestDistance} for either model.
}
\usage{
DBS_Predict_kNN(TestData = NULL, TrainAndTestDistance = NULL, Model, kNN = 5,
Parallel=FALSE)
}
\arguments{
\item{TestData}{Required for feature prediction. Numeric matrix [1:T,1:d] in training feature order.
\code{NULL} (default) requires joint distances. Use at least two test rows.}
\item{TrainAndTestDistance}{Required if \code{TestData} is \code{NULL} or the model stores distances. The default
\code{NULL} selects feature prediction. Supply a symmetric numeric matrix
[1:(N+T),1:(N+T)] with the N model rows first and T test rows last on both axes. It
takes precedence over \code{TestData}. Use T >= 2.}
\item{Model}{List returned by \code{DBS_Train_kNN} or \code{DBS_Train_kNN_SemiSL}. Its
\code{TrainCls}, \code{TrainData}, \code{ProjectedPoints}, \code{GOoutput} and Dist
must use the same N rows.}
\item{kNN}{(Optional) Integer from 1 to N. The default 5 selects the five closest training cases
in input space.}
\item{Parallel}{(Optional) Logical scalar. \code{FALSE} (default) votes sequentially. \code{TRUE}
uses a cluster with detectCores() - 1 workers for batches of more than 20 test rows.}
}
\details{
For each class, take the 20th percentile of the off-diagonal graph distances between
its training members. For a test case, order training rows by input distance and take
the smallest threshold among classes represented in its first \code{kNN} rows.

Each of those neighbors casts one vote. Its vote is the most frequent label among
training rows strictly inside that graph radius around the neighbor. A tie favors the
smallest tied label. An empty neighborhood gives the first entry of \code{UCls}.
Overlapping neighborhoods vote separately. A tie in the final count returns the label
of the closest training row in input space.

A single test row loses its matrix dimensions during subsetting. To classify one
case, duplicate its feature row before prediction and keep the first label.
\code{DBS_Test_kNN} is the internal alias of this function.
}
\value{
Numeric vector [1:T] of predicted class labels in test row order.
}
\author{
Quirin Stier
}
\seealso{
\code{\link{DBS_Train_kNN}}, \code{\link{DBS_Train_kNN_SemiSL}},
\code{\link{DBS_Predict_AdaptedkNN}}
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
M_x = DBS_Train_kNN(TrainDataOrDistance = TrainData, TrainCls = TrainCls, VDBS = NULL,
DistanceMeasure = "euclidean")

# Classify with DBS model
P_x = DBS_Predict_kNN(TestData = TestData, Model = M_x, kNN = 5)

# Accuracy
sum(P_x == TestCls)/length(TestCls)

# Contingency table
table(P_x, TestCls)

# Precomputed distances must start with the rows of this model.
D = as.matrix(dist(rbind(M_x$TrainData, TestData)))
P_d = DBS_Predict_kNN(TrainAndTestDistance = D, Model = M_x)
table(P_d, TestCls)
}
}
\keyword{DatabionicSwarm}
\keyword{DatabionicSwarmGPU}
\keyword{Classification}
\concept{Supervised learning}
