\name{DBSclustering}
\alias{DBSclustering}
\title{
Databionic swarm clustering (DBS)
}
\description{
DBS is a flexible and robust clustering framework that consists
of three independent modules. The first module is the parameter-free
projection method Pswarm \code{\link{Pswarm}}, which exploits the concepts of
self-organization and emergence, game theory, swarm intelligence and symmetry
considerations [Thrun/Ultsch, 2021]. The second module is a parameter-free
high-dimensional data visualization technique, which generates projected points
on a topographic map with hypsometric colors, called the generalized U-matrix.
The third module is a clustering method with no sensitive parameters
\code{\link{DBSclustering}} (see [Thrun, 2018, p. 104 ff]). The clustering can
be verified by the visualization and vice versa. The term DBS refers to the
method as a whole.

The \code{\link{DBSclustering}} function applies the automated clustering
approach of the Databionic swarm using abstract U distances, which are the
geodesic distances based on high-dimensional distances combined with low-dimensional
graph paths using \code{\link{ShortestPathsOCL}}. Supply features or a full
distance matrix, projected points and the matching grid dimensions.
}
\usage{
DBSclustering(k, DataOrDistance, BestMatches, LC, StructureType = TRUE,
PlotIt = FALSE, ylab,main, method = "euclidean", CalcUStarDistances=FALSE,
Verbose = 0, ...)
}
%- maybe also 'usage' for other objects documented here.
\arguments{
\item{k}{Integer from 1 to N giving the requested number of clusters. Use the topographic map
to assess the number of groups.}
\item{DataOrDistance}{Numeric matrix [1:N,1:d] with observations in rows or symmetric distance matrix
[1:N,1:N]. Symmetric input is used directly.}
\item{BestMatches}{Numeric matrix [1:N,1:2] with one projected point or best match per input row. A
three-column layout [1:N,1:3] must contain key, first coordinate, second coordinate.
The key is discarded.}
\item{LC}{Numeric vector [1:2] giving the grid periods in coordinate order. For \code{Pswarm}
use the returned c(Lines, Columns).}
\item{StructureType}{(Optional) Logical scalar. \code{TRUE} (default) assumes compact clusters and uses
Ward linkage (\code{"ward.D"}). \code{FALSE} assumes connected clusters and uses
single linkage with nonedges set to twice the largest path cost. See [Thrun, 2018]
and Handl et al. (2006).}
\item{PlotIt}{(Optional) Logical scalar. \code{TRUE} plots the dendrogram. \code{FALSE} (default)
skips it.}
\item{ylab}{(Optional) Character string for the vertical axis. Omission selects
\code{"Ultrametric Portion of Distance"}. Explicit \code{NULL} is passed to the plot.}
\item{main}{(Optional) Character string for the plot title. Omission selects \code{"Compact DBS
Clustering"} or \code{"Connected DBS Clustering"} according to \code{StructureType}.
Explicit \code{NULL} is passed through.}
\item{method}{(Optional) Character string passed to \code{BIDistances::DistanceMatrix} for feature
rows. \code{"euclidean"} (default) uses straight-line distance, \code{"manhattan"}
sums absolute differences, \code{"maximum"} takes the largest difference in
magnitude, \code{"sqeuclidean"} squares Euclidean distance and \code{"minkowski"}
uses exponent 2. Use \code{"minkowski_p_3"} for exponent 3 or replace 3 by a positive
exponent. \code{"lorentzian"} sums log(1 + absolute difference) via philentropy when
installed. Other names depend on BIDistances and must yield finite, symmetric,
nonnegative distances between rows without extra arguments. Ignored for symmetric
input.}
\item{CalcUStarDistances}{(Optional) Logical scalar. \code{FALSE} (default) uses input distances as U edge
weights. \code{TRUE} uses approximate U* weights based on an ABC threshold.}
\item{Verbose}{(Optional) Integer scalar. 0 (default) is quiet. Positive values request the device
name for U* paths only.}
\item{\dots}{(Optional) Further graphical arguments passed to the dendrogram plot when
\code{PlotIt} is \code{TRUE}.}
}
\details{
The grid periods must cover the corresponding coordinate maxima. Use the \code{LC}
returned by \code{Pswarm} directly. For best matches from a self-organizing map,
check whether their axes are stored in the reverse order and align \code{LC} with
those columns. The Delaunay graph connects points across opposite boundaries.
\code{ShortestPathsOCL} computes the minimum sum of edge costs between each pair. The
U* option downweights short edges with a logistic function centered on the B/C limit
of \code{ABCanalysis}.

Manual review can improve a clustering, particularly when outliers are
present [Thrun/Ultsch, 2017]. See \doi{10.13140/RG.2.2.13124.53124}.
Use \code{plotTopographicMap} from \pkg{GeneralizedUmatrix} to inspect
the result.

The CRAN package \pkg{ProjectionBasedClustering} offers two ways to edit
the clustering. To mark outliers on the map, use \code{interactiveClustering()}
as shown in the second example. For fully interactive clustering, use
\code{IPBC()}.
}
\value{
Numeric vector [1:N] of arbitrary cluster labels in input order. With k = 1 all
labels are 1. For k > 1, if one group contains more than 95 percent of cases, the
function may cut the tree into additional groups and pool small groups under label
99. The number of distinct labels can then differ from k. Use
plotTopographicMap(Umatrix, Bestmatches, Cls) for visual verification.
}
\references{
[Thrun/Ultsch, 2021]  Thrun, M. C., and Ultsch, A.: Swarm Intelligence for
Self-Organized Clustering, Artificial Intelligence, Vol. 290, pp. 103237,
\doi{10.1016/j.artint.2020.103237}, 2021.
}
\author{
Michael Thrun. GPU implementation by Quirin Stier, based on the work of Michael Thrun.
}
\note{
If you want to verify your clustering result externally, you can use
\code{Heatmap} or \code{SilhouettePlot} of the package \pkg{DataVisualizations}
available on CRAN.
}
\seealso{
\code{\link{Pswarm}}, \code{\link{ShortestPathsOCL}},
\code{\link{ProjectedPoints2Grid}}
}
\examples{
set.seed(42)
data("Lsun3D")
Data=Lsun3D$Data
InputDistances=as.matrix(dist(Data))
\donttest{
projection=Pswarm(InputDistances)
}
## Example One
\donttest{
# Automatic clustering without the topographic map
Cls = DBSclustering(3, Data, projection$ProjectedPoints, projection$LC,
                    PlotIt = TRUE)
# Use the same coordinates with precomputed distances.
ClsD = DBSclustering(3, InputDistances, projection$ProjectedPoints, projection$LC)
table(Cls, ClsD)
}

\dontrun{
## Example Two
## Sometimes an automatic Clustering can be improved 
## through an interactive approach, 
## e.g. if Outliers exist (see [Thrun/Ultsch, 2017])
library(ProjectionBasedClustering)
genUmatrixList = DatabionicSwarm::GeneratePswarmVisualization(
  Data, projection$ProjectedPoints, projection$LC)
Cls2=ProjectionBasedClustering::interactiveClustering(genUmatrixList$Umatrix, 
genUmatrixList$Bestmatches, Cls)
}
\donttest{
# A small example with a fixed grid requires OpenCL.
set.seed(42)
data2=matrix(runif(n = 50),10,5)
distance=as.matrix(dist(data2))
res2=Pswarm(distance, LC = c(10,12))
Cls=DBSclustering(k=2, data2, res2$ProjectedPoints, res2$LC,
PlotIt=FALSE)
}
}
\keyword{DBS}
\keyword{Swarm}
\keyword{Clustering}% __ONLY ONE__ keyword per line
\keyword{Cluster}% __ONLY ONE__ keyword per line
\keyword{Projection}% __ONLY ONE__ keyword per line
\keyword{Emergence}% __ONLY ONE__ keyword per line
\keyword{Self-organization}% __ONLY ONE__ keyword per line
\concept{Cluster analysis}% __ONLY ONE__ keyword per line
\concept{Cluster Analysis}
\concept{Dimensionality Reduction}
\concept{Pattern Recognition}
\concept{Databionic swarm}
