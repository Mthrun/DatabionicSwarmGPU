\name{ShortestPathsOCL}
\alias{ShortestPathsOCL}
\title{
Compute all-pairs shortest paths with OpenCL
}
\description{
Apply the Floyd-Warshall algorithm to a graph given by its adjacency matrix and edge
weights.
}
\usage{
ShortestPathsOCL(AdjacencyMatrix, WeightMatrix, Verbose = 0)
}
\arguments{
\item{AdjacencyMatrix}{Numeric 0/1 matrix [1:N,1:N] for N vertices, for example a Delaunay or Gabriel graph.
A 1 marks an edge.}
\item{WeightMatrix}{Numeric matrix [1:N,1:N] of costs such as pairwise distances in the same vertex
order. Use finite positive costs on edges.}
\item{Verbose}{(Optional) Integer scalar. 0 (default) suppresses output. Positive values print the
OpenCL device name.}
}
\details{
The elementwise product of adjacency and weights supplies the costs. Every
off-diagonal zero in that product is treated as a missing edge, including a zero-cost
edge marked present. Supply equal square dimensions. OpenCL is required.
}
\value{
Numeric matrix [1:N,1:N] of minimum path costs, with zero diagonal and \code{Inf} for
unreachable pairs. The device computes with single-precision floats.
}
\author{Quirin Stier}
\seealso{
\code{\link{DBSclustering}}, \code{\link{GetGPUInfo}}
}
\examples{
\donttest{
# Vertices 1 and 3 are connected through vertex 2.
A = matrix(c(0, 1, 0, 1, 0, 1, 0, 1, 0), 3, 3)
W = matrix(c(0, 2, 0, 2, 0, 3, 0, 3, 0), 3, 3)
D = ShortestPathsOCL(AdjacencyMatrix = A, WeightMatrix = W)
D[1, 3]  # 5
# A complete two-vertex graph with random positive edge weights
set.seed(42)
cost = runif(1)
ShortestPathsOCL(matrix(c(0, 1, 1, 0), 2), matrix(cost, 2, 2))
}
}
\keyword{Optimization}% __ONLY ONE__ keyword per line
\concept{Operations Research}
\concept{Graph Theory}
\concept{Shortest Paths}
