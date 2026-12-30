\name{Pswarm}
\alias{Pswarm}
\title{
Project observations onto a toroidal grid with Polar Swarm
}
\description{
Project feature rows or a square matrix of pairwise distances to two dimensions with
OpenCL. Polar Swarm (\code{Pswarm}) represents observations by agents called
DataBots. At each radius, the agents search for a weak Nash equilibrium
[Thrun/Ultsch, 2021]. For the advantages of polar coordinates see [Thrun, 2018] and
[Thrun/Ultsch, 2021].
}
\usage{
Pswarm(DataOrDistance, Cls = NULL, LC = NULL, Verbose = 0, PlotIt = FALSE,
Debug = FALSE)
}
\arguments{
\item{DataOrDistance}{Numeric matrix [1:N,1:d] with one observation per row, or a full distance matrix
[1:N,1:N]. Every square input is treated as distances. For N = d, compute distances
explicitly. Otherwise feature rows use Euclidean distances.}
\item{Cls}{(Optional) Numeric vector [1:N] of labels for plot colors only. \code{NULL} (default)
assigns one color to all rows. Use consecutive labels from 1 to k.}
\item{LC}{(Optional) Numeric vector [1:2] giving c(Lines, Columns). \code{NULL} (default) calls
\code{setGridSize}. Choose positive even Lines, Columns divisible by four, Lines <=
Columns and at least N grid cells.}
\item{Verbose}{(Optional) Integer scalar. 0 (default) suppresses progress output. 1 prints phase
timings. With \code{PlotIt} = \code{TRUE}, 2 adds a progress bar and 3 reports
iterations. Values above 3 add grid details.}
\item{PlotIt}{(Optional) Logical scalar. \code{FALSE} (default) runs the full radius schedule in
C++. \code{TRUE} plots the initial positions and each equilibrium and runs the
schedule one radius at a time from R.}
\item{Debug}{(Optional) Logical scalar, default \code{FALSE}. Passed to the OpenCL routine. The
current native implementation does not emit extra output for \code{TRUE}.}
}
\details{
DBS is a flexible and robust clustering framework that consists of three
independent modules. The first module is the parameter-free projection method
Pswarm \code{\link{Pswarm}}, which exploits the concepts of self-organization
and emergence, game theory, swarm intelligence and symmetry considerations. The
second module is a parameter-free high-dimensional data visualization technique,
which generates projected points on a topographic map with hypsometric colors,
called the generalized U-matrix. The third module is a clustering method with no
sensitive parameters
\code{\link{DBSclustering}}. The clustering can be verified by the visualization
and vice versa. The term DBS refers to the method as a whole.

The map uses a hexagonal grid with periodic boundaries. Set the R seed before
projection to control initialization and sampled jumps. The call changes RcppParallel
thread settings. A working OpenCL device and sufficient allocation capacity are
required.

The plotting route checks convergence after five additional minimum iterations per
radius. The projection and subsequent random draws may therefore differ. To display
the selected result without recalculation, call \code{plotSwarm} on
\code{ProjectedPoints}.

}
\value{
A list with the following fields.
\item{ProjectedPoints}{Numeric matrix [1:N,1:2] of rounded Cartesian coordinates in input order. The first
coordinate corresponds to Lines and the second to Columns.}
\item{LC}{Numeric vector [1:2] giving c(Lines, Columns) after coordinate adjustment.}
\item{Control}{Diagnostic list. \code{CourseOfHappiness} contains the initial value and subsequent
sums for each epoch, concatenated. \code{IterationsPerEpoch} is a numeric vector
[1:m] of iteration counts for m radii. \code{HappinessLastEpoch} is the last value of
\code{CourseOfHappiness}.}
}
\references{
[Thrun, 2018]  Thrun, M. C.: Projection Based Clustering through
Self-Organization and Swarm Intelligence, doctoral dissertation 2017, Springer,
Heidelberg, ISBN: 978-3-658-20539-3, \doi{10.1007/978-3-658-20540-9}, 2018.

[Thrun/Ultsch, 2021]  Thrun, M. C., and Ultsch, A.: Swarm Intelligence for
Self-Organized Clustering, Artificial Intelligence, Vol. 290, pp. 103237,
\doi{10.1016/j.artint.2020.103237}, 2021.

[Stier/Thrun, 2024] Stier, Q. and Thrun, M. C.: An efficient multicore CPU
implementation of the DatabionicSwarm, 18th conference of the International
Federation of Classification Societies (IFCS), San José, Costa Rica, July 14-19,
2024.
}
\note{
With \code{LC = NULL}, \code{\link{setGridSize}} estimates the grid size.
Save the coordinates and the grid size together.
}
\author{
Quirin Stier, Michael Thrun
}
\seealso{
\code{\link{setGridSize}}, \code{\link{plotSwarm}}, \code{\link{DBSclustering}},
\code{\link{GetGPUInfo}}
}
\examples{
\donttest{
set.seed(42)
library(BIDistances)
data("Lsun3D")
Data = Lsun3D$Data
Cls  = Lsun3D$Cls
InputDistances = DistanceMatrix(Data)
#If not called separately setGridSize() is called in Pswarm
LC=setGridSize(InputDistances)
# The raw feature route computes distances internally.
rawMap = Pswarm(Data)
dim(rawMap$ProjectedPoints)
res=Pswarm(InputDistances, Cls = Cls, PlotIt = TRUE)
}
\donttest{
# A small example with a fixed grid requires OpenCL.
set.seed(42)
data=matrix(runif(n = 50),10,5)
res=Pswarm(DataOrDistance = data, LC = c(10,12))
}
}
\keyword{Clustering}
\keyword{Swarm}
\keyword{Swarms}
\keyword{Projection}
\keyword{Equilibrium}
\keyword{PSwarm}
\keyword{Visualization}
\keyword{Segregation}
\keyword{Databionic}
\keyword{Data-driven}
\keyword{Assumption-free}
\keyword{Parameter-free}

\concept{Machine Learning}
\concept{Databionic Swarm}
\concept{Swarm Intelligence}
\concept{Game Theory}
\concept{Simulated Annealing}
\concept{Projection Method}
\concept{Dimensionality Reduction}
\concept{Cluster Analysis}
\concept{Polar Swarm}
\concept{Visual Analytics}
\concept{Human in the Loop}
\concept{Pattern Recognition}
