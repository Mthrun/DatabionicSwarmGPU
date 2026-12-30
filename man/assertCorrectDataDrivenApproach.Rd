\name{assertCorrectDataDrivenApproach}
\alias{assertCorrectDataDrivenApproach}
\title{Check swarm grid constraints}
\description{
Check the grid dimensions and capacity before initializing DataBots.
}
\usage{
assertCorrectDataDrivenApproach(Lines, Columns, NumDataBots)
}
\arguments{
\item{Lines}{Positive even integer giving the first grid extent.}
\item{Columns}{Positive integer giving the second extent, at least Lines and divisible by four for
the hexagonal grid.}
\item{NumDataBots}{Integer N, the number of occupied cells required.}
}
\value{
NULL on success. Warns for odd Lines. Stops if Columns is not divisible by four,
Lines exceeds Columns or there are fewer than N cells. The hexagonal grid also
rejects odd Lines.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
