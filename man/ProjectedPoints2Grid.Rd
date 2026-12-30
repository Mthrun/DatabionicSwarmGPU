\name{ProjectedPoints2Grid}
\alias{ProjectedPoints2Grid}
\title{
Transform projected Cartesian coordinates to integer grid positions
}
\description{
Quantize and center a matrix of two-dimensional projected points. Supply coordinates
alone or prepend a numeric key. Specify Lines and either supply Columns or let the
function estimate it.
}
\usage{
ProjectedPoints2Grid(ProjectedPoints, Lines, Columns, PlotIt=FALSE, Cls,
Verbose = 0)
}
\arguments{
\item{ProjectedPoints}{Numeric matrix [1:N,1:2] with Cartesian x and y, or [1:N,1:3] with a numeric key
followed by x and y. Use coordinates with nonzero ranges.}
\item{Lines}{Required positive integer giving the shorter side of the rectangular grid.}
\item{Columns}{(Optional) Positive integer giving the longer side. If omitted, estimate it from
Lines and the x to y range ratio and increase it until there are at least 4,096
cells. Explicit \code{NULL} does not request estimation.}
\item{PlotIt}{(Optional) Logical scalar. \code{TRUE} displays the original and quantized points
side by side. \code{FALSE} (default) skips plotting.}
\item{Cls}{(Optional) Numeric labels [1:N] from 1 to k for plot colors. Omission assigns label 1
to every row. Explicit \code{NULL} does not select this default.}
\item{Verbose}{(Optional) Integer scalar. Positive values report changes in coincident pairs. The
default 0 suppresses that diagnostic. Automatic column estimation prints its choice.}
}
\details{
See [Thrun, 2018, p. 47]. Two different points can round to one position. Increase
Lines and Columns if too many points coincide. Keep the original key separately if it
differs from row order. Check the coordinate order and grid extents before using the
result as best matches.
}
\value{
Numeric matrix \code{BestMatches} [1:N,1:3] of integer-valued entries in input order.
Column 1 is the new row index 1 to N, even if a key was supplied. Columns 2 and 3
give grid positions. The larger range is fitted along the long side and the initial
axis swap is reversed on return.
}
\author{
Michael Thrun
}
\references{
[Thrun, 2018]  Thrun, M. C.: Projection Based Clustering through Self-Organization and Swarm Intelligence, doctoral dissertation 2017, Springer, Heidelberg, ISBN: 978-3-658-20539-3, \doi{10.1007/978-3-658-20540-9}, 2018. 
}
\seealso{
\code{\link{Pswarm}}, \code{\link{plotSwarm}}
}
\examples{
P = matrix(c(1, 2, 4, 7, 2, 6, 3, 5), ncol = 2)
ProjectedPoints2Grid(P, Lines = 50, Columns = 80)
# With keys and automatic estimation of the longer side
ProjectedPoints2Grid(cbind(101:104, P), Lines = 50)
}
\keyword{GeneratePswarmVisualization}% use one of  RShowDoc("KEYWORDS")
\keyword{generalized Umatrix}% __ONLY ONE__ keyword per line
