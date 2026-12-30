\name{findPossiblePositionsCsingle}
\alias{findPossiblePositionsCsingle}
\title{Candidate offsets within a radius}
\description{
Enumerate possible offsets inside a jump radius.
}
\usage{
findPossiblePositionsCsingle(RadiusPositionsschablone, jumplength, alpha,
    Lines)
}
\arguments{
\item{RadiusPositionsschablone}{Read-only NumericMatrix [1:S,1:S] of radii, S normally Columns + 1.}
\item{jumplength}{Nonnegative double, inclusive upper bound for allowed radii.}
\item{alpha}{Required double retained for the former annulus rule. The current disk test ignores
it.}
\item{Lines}{Positive even grid height as a double. Both index offsets use Lines/2.}
}
\value{
ComplexVector [1:J] in row scan order for J accepted sites. Real and imaginary
parts are zero-based row and column indices minus Lines/2.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
