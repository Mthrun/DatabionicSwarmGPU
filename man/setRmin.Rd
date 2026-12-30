\name{setRmin}
\alias{setRmin}
\title{Estimate the final neighborhood radius}
\description{
Estimate the minimum radius assuming uniformly distributed DataBots.
}
\usage{
setRmin(AllallowedDBPosR0, Lines, Columns, DataBots, p=0.05)
}
\arguments{
\item{AllallowedDBPosR0}{Numeric matrix [1:S,1:S] of jump radii around (0,0). Normally S = Columns + 1.}
\item{Lines}{Positive even integer giving the first grid extent.}
\item{Columns}{Positive integer giving the second extent, at least Lines and divisible by four for
the hexagonal grid.}
\item{DataBots}{Positive integer N, the number of agents.}
\item{p}{(Optional) Fraction of sites to include near a DataBot, default 0.05. Use a value
between zero and one.}
}
\value{
Numeric scalar Rmin. Among radii from 1 to Lines/2, take the first whose site count
is closest to p times the grid area.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
