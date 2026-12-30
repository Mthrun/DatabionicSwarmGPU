\name{setPolarGrid}
\alias{setPolarGrid}
\title{Construct polar lookup tables}
\description{
Construct absolute and relative polar coordinate tables for a two-dimensional
DataBot grid.
}
\usage{
setPolarGrid(Lines, Columns, QuadOrHexa = "Hexa", PlotIt = FALSE, global =
    TRUE)
}
\arguments{
\item{Lines}{Positive even integer giving the first grid extent.}
\item{Columns}{Positive integer giving the second extent, at least Lines and divisible by four for
the hexagonal grid.}
\item{QuadOrHexa}{(Optional) "Hexa" (default) or FALSE selects a hexagonal grid. "Quad" or TRUE
selects a square lattice.}
\item{PlotIt}{(Optional) Logical scalar. TRUE draws a polar plot with plotrix. FALSE (default)
skips it.}
\item{global}{(Optional) Logical scalar. TRUE (default) sets side length S = Columns + 1 for the
offset tables. FALSE uses Lines + 1 and is implemented only for "Quad".}
}
\value{
A named list.
\item{GridRadii}{Numeric matrix [1:Lines,1:Columns] of polar radii.}
\item{GridAngle}{Numeric matrix [1:Lines,1:Columns] of angles in degrees.}
\item{AllallowedDBPosR0}{Numeric matrix [1:S,1:S] of jump radii around the origin.}
\item{AllallowedDBPosPhi0}{Numeric matrix [1:S,1:S] of corresponding angles in degrees.}
\item{Binary}{Numeric zero matrix [1:Lines,1:Columns] for grid occupancy.}
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
