\name{checkInputDistancesOrData}
\alias{checkInputDistancesOrData}
\title{Inspect features or a distance matrix}
\description{
Check an input matrix and identify it as features or distances for diagnostics.
}
\usage{
checkInputDistancesOrData(Data, funname='checkInputDistancesOrData')
}
\arguments{
\item{Data}{Required numeric matrix [1:N,1:d] of observations or symmetric matrix [1:N,1:N] of
distances.}
\item{funname}{(Optional) Character string identifying the caller in messages. Default
"checkInputDistancesOrData".}
}
\value{
Data with numeric mode requested if needed. Missing input stops the call. Nonfinite
entries trigger a warning. A conversion attempted for nonmatrices is stored
separately and is not returned.
}
\note{Internal interface. Use \code{\link{DBSclustering}} for the public entry point.}
\keyword{internal}
