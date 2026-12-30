\name{getCartesianCoordinates}
\alias{getCartesianCoordinates}
\title{Convert polar grid indices to Cartesian coordinates}
\description{
Transform DataBot indices to Cartesian best matching units on a two-dimensional
toroidal grid.
}
\usage{
getCartesianCoordinates(DataBotsPosRe, DataBotsPosIm, GridRadius, GridAngle,
    QuadOrHexa = TRUE)
}
\arguments{
\item{DataBotsPosRe}{Numeric vector [1:N] of one-based line indices.}
\item{DataBotsPosIm}{Numeric vector [1:N] of paired one-based column indices.}
\item{GridRadius}{Numeric matrix [1:Lines,1:Columns] of polar radii. See setPolarGrid.}
\item{GridAngle}{Numeric matrix [1:Lines,1:Columns] of angles in degrees.}
\item{QuadOrHexa}{(Optional) Logical scalar. TRUE (default) keeps square-grid coordinates. FALSE
rounds hexagonal coordinates to two decimals.}
}
\value{
BestMatchingUnits, numeric matrix [1:N,1:2] with bmX and bmY in DataBot order,
without keys. Use the coordinates as projected points in a generalized U-matrix
visualization.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
