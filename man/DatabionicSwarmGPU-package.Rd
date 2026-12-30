\name{DatabionicSwarmGPU-package}
\alias{DatabionicSwarmGPU-package}
\alias{DatabionicSwarmGPU}
\docType{package}
\title{Projection, clustering and classification with the Databionic Swarm}
\description{
DatabionicSwarmGPU uses OpenCL to project high-dimensional data onto a
toroidal grid and to compute weighted paths between projected neighbors.
It provides clustering and supervised and semi-supervised classification.
}
\details{
\strong{Start with the input rows.}
A feature matrix has N observations in rows and d variables in columns.
A distance matrix is a full numeric matrix with N rows and N columns
in the same order. Convert a \code{dist} object with \code{as.matrix}.
For a square feature matrix compute distances explicitly before
\code{\link{Pswarm}}. Keep the row order when joining a projection to
class labels or when supplying distances for prediction.

\strong{Explore the structure.}
Use \code{\link{GetGPUInfo}} to inspect the OpenCL device.
\code{\link{Pswarm}} estimates the grid with \code{\link{setGridSize}}.
Retain its \code{ProjectedPoints} and \code{LC} together.
Use \code{\link{plotSwarm}} to inspect the saved points and
\code{\link{DBSclustering}} to assign clusters. To draw a topographic map,
use \code{GeneratePswarmVisualization} from \pkg{DatabionicSwarm}.
\code{\link{ProjectedPoints2Grid}} quantizes coordinates and
\code{\link{ShortestPathsOCL}} calculates path costs.

\strong{Predict class labels.}
Use \code{\link{DBS_Train_kNN}} and \code{\link{DBS_Predict_kNN}}
to keep the model and specify the number of input neighbors.
\code{\link{DBS_Predict_AdaptedkNN}} selects a projection and a neighbor
count on a validation split. Use \code{\link{splitQuoted}} to create a
separate stratified training and test split from class labels.
If some training rows have no labels,
use \code{\link{DBS_Train_kNN_SemiSL}} or
\code{\link{DBS_Predict_kNN_SemiSL}}. Their estimated labels belong
to the unlabeled training rows. Use a separate test set for evaluation.

\strong{Distance methods.}
The classifier argument \code{DistanceMeasure} and the clustering argument
\code{method} pass a single name to \code{DistanceMatrix} in \pkg{BIDistances}.
The available names depend on that package and its installed backends.
Use row dissimilarities that work with default backend settings.
In addition to Euclidean, Manhattan, maximum, squared Euclidean and
Minkowski methods, examples include \code{"canberra"} (sum of normalized
absolute differences), \code{"pearsond"}, \code{"spearmand"} and
\code{"kendalld"} (one minus the correlation), and
\code{"pearsonm"}, \code{"spearmanm"} and \code{"kendallm"} (metric
transforms of rescaled correlations). Correlation distances need variable
rows. Avoid similarity scores, asymmetric divergences, column-oriented
methods and methods that require additional parameters. When in doubt,
compute and inspect a distance matrix first. Training and test distances
must use the same features, preprocessing and scale.

\strong{Reproducibility.}
Set the R random seed before fitting. Save the input order, selected
model and device information. The OpenCL kernels use single precision
for path costs. See \code{\link{Pswarm}} for the effect of plotting
during fitting. A suitable OpenCL runtime is required.
}
\author{Quirin Stier and Michael Thrun}
\references{
Thrun, M. C. (2018). Projection Based Clustering through Self-Organization
and Swarm Intelligence. Springer. \doi{10.1007/978-3-658-20540-9}.

Thrun, M. C. and Ultsch, A. (2021). Swarm Intelligence for Self-Organized
Clustering. Artificial Intelligence, 290, 103237.
\doi{10.1016/j.artint.2020.103237}.
}
\seealso{\code{\link{Hepta}}, \code{\link{Lsun3D}},
\code{\link{DefaultColorSequence}}}
\examples{
data("Hepta")
D = as.matrix(dist(Hepta$Data))
setGridSize(D)
\donttest{
set.seed(42)
map = Pswarm(D)
plotSwarm(map$ProjectedPoints)
groups = DBSclustering(7, D, map$ProjectedPoints, map$LC)
table(groups, Hepta$Cls)
}
}
\keyword{package}
