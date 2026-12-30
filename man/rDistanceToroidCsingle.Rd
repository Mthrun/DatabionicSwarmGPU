\name{rDistanceToroidCsingle}
\alias{rDistanceToroidCsingle}
\title{Sequential toroidal distance lookup}
\description{
Look up pairwise toroidal grid distances sequentially.
}
\usage{
rDistanceToroidCsingle(AllDataBotsPosX, AllDataBotsPosY, AllallowedDBPosR0,
    Lines, Columns, Nullpunkt)
}
\arguments{
\item{AllDataBotsPosX}{Read-only NumericVector [1:N] of one-based line indices.}
\item{AllDataBotsPosY}{Read-only NumericVector [1:N] of paired column indices.}
\item{AllallowedDBPosR0}{Read-only NumericMatrix [1:S,1:S] of polar radii, normally S = Columns + 1.}
\item{Lines}{Positive double giving the integer line period.}
\item{Columns}{Positive double giving the integer column period.}
\item{Nullpunkt}{Read-only NumericVector [1:2] of one-based origin indices in the radius table.}
}
\value{
New symmetric NumericMatrix [1:N,1:N] in DataBot order.
}
\details{
Use the smaller of the coordinate gap and period - gap + 1. Subtract one from the
supplied origin for zero-based C++ indexing.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
