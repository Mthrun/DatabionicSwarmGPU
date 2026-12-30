\name{PswarmEpochs_OpenCL}
\alias{PswarmEpochs_OpenCL}
\title{Native single-radius swarm game}
\description{
Run one radius of the swarm game on an OpenCL device.
}
\usage{
PswarmEpochs_OpenCL(IterIdx, DataBotsPos, DataDists, AllallowedDBPosR0,
    IndPossibleDBPosRe, IndPossibleDBPosIm, Lines, Columns, Radius,
    NumAllDB, NumChoDB, NumFreeShape1, NumJumps, Origin1, Origin2,
    Happiness, MinIterations, HappinessInclination, Eps, debug)
}
\arguments{
\item{IterIdx}{Zero-based integer epoch index, currently unused.}
\item{DataBotsPos}{NumericVector of length (2*(J+1)+1)*N. First J proposal blocks and one current
block of N line indices, then the same layout for column indices, then N scores.
Coordinates are one-based. Copied to shorts on the device.}
\item{DataDists}{NumericVector [1:N*N] of column-major distances, copied to float.}
\item{AllallowedDBPosR0}{NumericVector [1:S*S] of column-major radii, copied to short.}
\item{IndPossibleDBPosRe}{NumericVector [1:B] of candidate line offsets.}
\item{IndPossibleDBPosIm}{NumericVector [1:B] of paired column offsets.}
\item{Lines}{Positive even integer line count.}
\item{Columns}{Integer column count divisible by four, at least Lines.}
\item{Radius}{Positive integer neighborhood radius.}
\item{NumAllDB}{Integer N, the number of DataBots.}
\item{NumChoDB}{Integer number of movers sampled without replacement, at most min(N,B).}
\item{NumFreeShape1}{Integer S, side of the lookup table, normally Columns + 1.}
\item{NumJumps}{Positive integer J of proposals per agent.}
\item{Origin1}{One-based integer line of the origin in the table.}
\item{Origin2}{One-based integer column of the origin in the table.}
\item{Happiness}{Double baseline for local scores and initial trace entry.}
\item{MinIterations}{Integer iteration threshold before testing the slope.}
\item{HappinessInclination}{Positive integer window length for the regression slope.}
\item{Eps}{Required double tolerance parameter. The native implementation uses a fixed 0.00001
instead.}
\item{debug}{Required Boolean flag, currently unused.}
}
\value{
Rcpp list with AllDataBotsPos (new numeric vector in the packed input layout),
HappinessCourse (initial value plus one sum per iteration), fokussiertlaufind
(iteration count), NumberPlatforms (count), DeviceName and Feedback (strings).
Check platform count and feedback before reading the arrays.
}
\details{
Samples with the R random generator. Coordinates, radii and selected scores must
fit signed short storage. After the minimum, stop when the slope drops below the
fixed threshold or the iteration count exceeds 500.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
