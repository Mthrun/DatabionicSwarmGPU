\name{DBS_Predict_kNN_SemiSL}
\alias{DBS_Predict_kNN_SemiSL}
\title{
Select and apply a semi-supervised DBS classifier
}
\description{
Fit two semi-supervised DBS models and predict new cases. Supply labeled training
rows, their classes, unlabeled training rows and a separate test matrix.
}
\usage{
DBS_Predict_kNN_SemiSL(TrainData, TrainCls, UnlabeledData, TestData,
DistanceMeasure = "euclidean", Verbose = 0, Parallel = FALSE)
}
\arguments{
\item{TrainData}{Numeric matrix [1:L,1:d] of at least 50 labeled training cases with d features.}
\item{TrainCls}{Numeric vector [1:L] of class labels in training order, at least nine cases per
class, with no missing values. Use integer codes such as 1 to k.}
\item{UnlabeledData}{Numeric matrix [1:U,1:d] of at least two unlabeled training cases. Use the same
feature order as in \code{TrainData}.}
\item{TestData}{Numeric matrix [1:T,1:d] of at least two test rows in training feature order.}
\item{DistanceMeasure}{(Optional) Character string passed to \code{BIDistances::DistanceMatrix} for feature
rows. \code{"euclidean"} (default) uses straight-line distance, \code{"manhattan"}
sums absolute differences, \code{"maximum"} takes the largest difference in
magnitude, \code{"sqeuclidean"} squares Euclidean distance and \code{"minkowski"}
uses exponent 2. Use \code{"minkowski_p_3"} for exponent 3 or replace 3 by a positive
exponent. \code{"lorentzian"} sums log(1 + absolute difference) via philentropy when
installed. Other names depend on BIDistances and must yield finite, symmetric,
nonnegative distances between rows without extra arguments.}
\item{Verbose}{(Optional) Integer scalar. 0 (default) suppresses progress messages from
\code{Pswarm}. Values of 1 or more request timing, values above 3 add grid details.
The grid dimensions are printed even at 0.}
\item{Parallel}{(Optional) Logical scalar. \code{FALSE} (default) votes sequentially. \code{TRUE}
uses a cluster with detectCores() - 1 workers for batches of more than 20 test rows.}
}
\details{
Each training group is independently sampled down to 5,000 rows if larger. Each of
two projections supplies labels for the unlabeled cases using five labeled graph
neighbors.

The selection score is agreement on the combined training rows with the known and
estimated labels of that model. These rows participate in their own prediction. There
is no independent validation fold. Counts of 3, 5, 7 and 9 neighbors are compared.
The first maximum wins for both the count and the map. Only the final prediction uses
\code{TestData}. Above 2,000 test rows avoid a final batch of one row.
}
\value{
A list with the following fields.
\item{PredCls}{Numeric vector [1:T] of predicted class labels in \code{TestData} order.}
\item{Model}{Selected \code{DBS_Train_kNN_SemiSL} list with known and estimated training labels.}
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
\code{\link{DBS_Train_kNN_SemiSL}}, \code{\link{DBS_Predict_kNN}},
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

LabeledIdx = c(105, 43, 78, 42, 68, 76, 54, 55, 81, 72, 4, 7, 100, 89, 75, 
74, 118, 21, 91, 117, 108, 97, 69, 36, 93, 23, 112, 57, 99, 35, 
13, 65, 101, 115, 34, 38, 3, 22, 90, 1, 25, 96, 45, 9, 19, 119, 
82, 15, 28, 5, 109, 120, 116, 86, 61, 12, 37, 103, 24, 17, 85, 
67, 56, 66, 79, 62, 73, 47, 10, 106, 77, 41, 63, 84, 113, 2, 
94, 104, 95, 6, 53, 33, 8, 60, 110, 64, 58, 49, 20, 31, 88, 59, 
27, 48, 32, 51)

UnlabeledIdx = c(46, 50, 111, 83, 70, 107, 30, 16, 29, 98, 39, 102, 87, 26, 
44, 92, 80, 52, 40, 114, 14, 11, 71, 18)

LabeledTrainData = TrainData[LabeledIdx, ]
UnlabeledData    = TrainData[UnlabeledIdx, ]
LabeledTrainCls  = TrainCls[LabeledIdx]
UnlabeledTestCls = TrainCls[UnlabeledIdx]

# Train and classify with semi-supervised DBS model
P_x = DBS_Predict_kNN_SemiSL(TrainData = LabeledTrainData, TrainCls = LabeledTrainCls,
UnlabeledData = UnlabeledData, TestData = TestData)
PredCls = P_x$PredCls

# Accuracy
sum(PredCls == TestCls)/length(TestCls)

# Contingency table
table(PredCls, TestCls)
}
}
\keyword{DatabionicSwarm}
\keyword{DatabionicSwarmGPU}
\keyword{Classification}
\concept{Semi-supervised learning}
