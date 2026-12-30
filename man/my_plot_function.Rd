\name{my_plot_function}
\alias{my_plot_function}
\title{Draw the current DataBot configuration}
\description{
Convert one grid configuration to Cartesian coordinates and draw the swarm.
}
\usage{
my_plot_function(AllDataBotsPosRe, AllDataBotsPosIm, GridRadii, GridAngle,
    QuadOrHexa, Title, Cls)
}
\arguments{
\item{AllDataBotsPosRe}{Numeric vector [1:N] of initial one-based line indices.}
\item{AllDataBotsPosIm}{Numeric vector [1:N] of initial one-based column indices.}
\item{GridRadii}{Numeric matrix [1:Lines,1:Columns] of polar radii.}
\item{GridAngle}{Numeric matrix [1:Lines,1:Columns] of angles in degrees.}
\item{QuadOrHexa}{Required logical flag. TRUE for a square grid, FALSE for a hexagonal grid.}
\item{Title}{Character scalar giving the current epoch or initialization title.}
\item{Cls}{Numeric vector [1:N] of plot labels in point order.}
}
\value{
Invisible NULL from plotSwarm. Updates the active plot.
}
\note{Internal interface. Use \code{\link{plotSwarm}} for the public entry point.}
\keyword{internal}
