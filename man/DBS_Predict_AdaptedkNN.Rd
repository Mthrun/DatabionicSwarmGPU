\name{DBS_Predict_AdaptedkNN}
\alias{DBS_Predict_AdaptedkNN}
\title{
Select a DBS projection and a neighbor count for classification
}
\description{
Train and adapt a supervised DBS model on one internal validation split, then
classify test cases. Supply \code{TrainCls} and \code{TestData} together with either
\code{TrainData} or \code{TrainAndTestDistance}.
}
\usage{
DBS_Predict_AdaptedkNN(TrainData = NULL, TrainCls, TestData = NULL,
TrainAndTestDistance = NULL, DistanceMeasure = "euclidean", Parallel = FALSE)
}
\arguments{
\item{TrainData}{Required for feature input. Numeric matrix [1:N,1:d] of training cases without
missing values. A numeric vector is converted to one column. \code{NULL} (default)
requires joint distances.}
\item{TrainCls}{Numeric vector [1:N] of training class labels in row order. Use at least 50 cases, at
least 10 per class and no missing labels. Integer codes such as 1 to k identify the
classes.}
\item{TestData}{Required for both routes in this version. Numeric matrix [1:T,1:d] with test cases in
output order. For joint distances the code still reads its row count. The default
\code{NULL} does not supply that count.}
\item{TrainAndTestDistance}{Required if \code{TrainData} is \code{NULL}. A symmetric numeric matrix
[1:(N+T),1:(N+T)] without missing entries, training cases first on both axes. It
overrides \code{TrainData}. \code{NULL} (default) uses features. Supply at least two
test rows on the distance route.}
\item{DistanceMeasure}{(Optional) Character string passed to \code{BIDistances::DistanceMatrix} for feature
rows. \code{"euclidean"} (default) uses straight-line distance, \code{"manhattan"}
sums absolute differences, \code{"maximum"} takes the largest difference in
magnitude, \code{"sqeuclidean"} squares Euclidean distance and \code{"minkowski"}
uses exponent 2. Use \code{"minkowski_p_3"} for exponent 3 or replace 3 by a positive
exponent. \code{"lorentzian"} sums log(1 + absolute difference) via philentropy when
installed. Other names depend on BIDistances and must yield finite, symmetric,
nonnegative distances between rows without extra arguments. Precomputed distances
take precedence.}
\item{Parallel}{(Optional) Logical scalar. \code{FALSE} (default) votes sequentially. \code{TRUE}
uses a cluster with detectCores() - 1 workers for batches of more than 20 test rows.}
}
\details{
On the feature route, a random sample of 5,000 training rows is taken when N exceeds
5,000. The distance route uses the supplied training block. \code{\link{splitQuoted}} reserves
about 20 percent of each class for validation. Both candidate maps use the same
split.

For each map, compare validation accuracy at 3, 5, 7 and 9 neighbors. Choose the
largest count whose accuracy differs from the maximum by strictly less than 0.005.
Compare maps by their maximum accuracy and retain the second map in a tie. Prediction
uses that fitted subset directly.

Feature prediction duplicates a single test row and retains the first result. Above
2,000 test cases, batches contain up to 2,000 rows. Avoid a final batch of one row.
Set the R seed before the call to repeat the sampling.
}
\value{
A list with the following fields.
\item{PredCls}{Numeric vector [1:T] of predicted class labels in \code{TestData} order.}
\item{Model}{List returned by \code{DBS_Train_kNN} for the selected inner training subset. It
excludes the validation rows.}
\item{BestkNN}{Integer-valued scalar giving the selected neighbor count (3, 5, 7 or 9).}
\item{TimeDiff_Training}{A difftime value for model fitting and selection.}
\item{TrainingTimeUnit}{Character scalar giving the units of \code{TimeDiff_Training}.}
\item{TimeDiff_Prediction}{A difftime value for final prediction.}
\item{PredictionTimeUnit}{Character scalar giving the units of \code{TimeDiff_Prediction}.}
}
\author{
Quirin Stier
}
\seealso{
\code{\link{DBS_Train_kNN}}, \code{\link{DBS_Predict_kNN}},
\code{\link{DBS_Predict_kNN_SemiSL}}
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

# Select a DBS model on one validation split and classify with DBS model
P_x = DBS_Predict_AdaptedkNN(TrainData = TrainData, TrainCls = TrainCls,
TestData = TestData)
PredCls = P_x$PredCls

# Accuracy
sum(PredCls == TestCls)/length(TestCls)

# Contingency table
table(PredCls, TestCls)

# Joint distances supply all pairwise costs. TestData supplies T.
D = as.matrix(dist(rbind(TrainData, TestData)))
P_d = DBS_Predict_AdaptedkNN(TrainCls = TrainCls, TestData = TestData,
                            TrainAndTestDistance = D)
table(P_d$PredCls, TestCls)
}
}
\keyword{DatabionicSwarm}
\keyword{DatabionicSwarmGPU}
\keyword{Classification}
\concept{Supervised learning}
