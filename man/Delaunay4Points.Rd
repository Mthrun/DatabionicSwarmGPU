\name{Delaunay4Points}
\alias{Delaunay4Points}
\title{Build a tiled Delaunay graph}
\description{
Calculate a Delaunay adjacency matrix for Cartesian best matches on four tiles of a
toroidal grid. Points need not be unique.
}
\usage{
Delaunay4Points(Points, IsToroid = TRUE, LC, PlotIt=FALSE)
}
\arguments{
\item{Points}{Numeric matrix [1:N,1:2] of coordinates or [1:N,1:3] with a leading BMKey that is
discarded. Duplicate sites share the triangulation of their unique locations.}
\item{IsToroid}{(Optional) Logical scalar. TRUE (default) checks upper bounds. FALSE skips the
checks. Both routes tile the points.}
\item{LC}{Required numeric vector [1:2] containing the line and column periods along the
first and second coordinate.}
\item{PlotIt}{(Optional) Logical scalar forwarded to the local helper, default FALSE. The current
helper does not draw the graph.}
}
\value{
Numeric DelaunayAdjazenzMatrix [1:N,1:N] with 0/1 entries in input order. An edge
on any tile contributes to the result.
}
\note{Internal interface. Use \code{\link{DBSclustering}} for the public entry point.}
\keyword{internal}
