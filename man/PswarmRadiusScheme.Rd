\name{PswarmRadiusScheme}
\alias{PswarmRadiusScheme}
\title{Native multi-radius swarm game}
\description{
Process the radius schedule in order, carrying the updated positions into the next
epoch.
}
\usage{
PswarmRadiusScheme(RadiusVector, NumEpochs, JumpsPerRadiusRe,
    JumpsPerRadiusIm, pp, DataBotsPos, DataDists, AllallowedDBPosR0, Lines,
    Columns, NumAllDB, NumFreeShape1, NumJumps, Origin1, Origin2, Happiness,
    Eps, Debug)
}
\arguments{
\item{RadiusVector}{NumericVector [1:m] of positive integer radii.}
\item{NumEpochs}{Positive integer m, number of scheduled epochs.}
\item{JumpsPerRadiusRe}{List [1:m] of numeric line offset vectors.}
\item{JumpsPerRadiusIm}{List [1:m] of corresponding column offsets.}
\item{pp}{NumericVector of at least m movement fractions in (0,1]. Each rounded mover count
must fit its offset pool.}
\item{DataBotsPos}{NumericVector of length (2*(J+1)+1)*N. First J proposal blocks and one current
block of N line indices, then the same layout for column indices, then N scores.
Coordinates are one-based. Copied to shorts on the device.}
\item{DataDists}{NumericVector [1:N*N] of column-major distances, copied to float.}
\item{AllallowedDBPosR0}{NumericVector [1:S*S] of column-major radii, copied to short.}
\item{Lines}{Positive even integer line count.}
\item{Columns}{Integer column count divisible by four, at least Lines.}
\item{NumAllDB}{Integer N, number of DataBots.}
\item{NumFreeShape1}{Integer S, side of the lookup table, normally Columns + 1.}
\item{NumJumps}{Positive integer J of proposals per agent.}
\item{Origin1}{One-based integer line of the origin in the table.}
\item{Origin2}{One-based integer column of the origin in the table.}
\item{Happiness}{Double baseline for local scores and initial trace entry.}
\item{Eps}{Required double tolerance parameter. The native implementation uses a fixed 0.00001
instead.}
\item{Debug}{Required Boolean diagnostic flag passed through unchanged.}
}
\value{
Rcpp list with AllDataBotsPos (final packed numeric vector), HappinessCourse
(concatenated numeric traces), IterationsPerEpochs [1:m] (counts), NumberPlatforms
(count), DeviceName and Feedback (strings). On failure these fields describe the
failed epoch only.
}
\details{
The minimum is ceil(1/pp[i]) iterations with a regression window of 30. The current
R plotting route adds five to the minimum.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
