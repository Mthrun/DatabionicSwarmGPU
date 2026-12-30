\name{PswarmEpochsGPU_fast}
\alias{PswarmEpochsGPU_fast}
\title{Run the complete swarm schedule in C++}
\description{
Run the full radius schedule in C++ without plotting intermediate positions.
}
\usage{
PswarmEpochsGPU_fast(AllDataBotsPosRe, AllDataBotsPosIm, MyDistanceMatrix,
    AllallowedDBPosR0, GridRadii, GridAngle, JumpsPerRadius, NumFreeShape1,
    NumJumps, NumAllDB, Lines, Columns, Origin, Happiness, RadiusVector,
    Debug, pp, Verbose = 0, Eps = 0.0001)
}
\arguments{
\item{AllDataBotsPosRe}{Numeric vector [1:N] of initial one-based line indices.}
\item{AllDataBotsPosIm}{Numeric vector [1:N] of initial one-based column indices.}
\item{MyDistanceMatrix}{Numeric matrix [1:N,1:N] of input distances in DataBot order.}
\item{AllallowedDBPosR0}{Numeric radius lookup table flattened in column order, length NumFreeShape1
squared.}
\item{GridRadii}{Numeric matrix [1:Lines,1:Columns] of polar radii. Unused on this route.}
\item{GridAngle}{Numeric matrix [1:Lines,1:Columns] of angles in degrees. Unused on this route.}
\item{JumpsPerRadius}{List [1:m] of complex offset vectors. Real and imaginary parts are line and column
shifts for each radius.}
\item{NumFreeShape1}{Integer side length of the square lookup table, normally Columns + 1.}
\item{NumJumps}{Positive integer number of proposals per agent (four in Pswarm).}
\item{NumAllDB}{Positive integer N, the number of DataBots.}
\item{Lines}{Positive even integer giving the first grid extent.}
\item{Columns}{Positive integer giving the second extent, at least Lines and divisible by four for
the hexagonal grid.}
\item{Origin}{Two one-based integer indices of the zero radius in the lookup table.}
\item{Happiness}{Numeric scalar baseline computed on the initial configuration.}
\item{RadiusVector}{Numeric vector [1:m] of positive radii in execution order.}
\item{Debug}{Required logical flag passed to the native routine, currently unused.}
\item{pp}{Numeric vector with at least m movement fractions in (0,1], one per active radius.
Each selected count must fit the corresponding pool of offsets.}
\item{Verbose}{(Optional) Integer scalar. 0 (default) suppresses messages, positive values
announce computation.}
\item{Eps}{(Optional) Numeric tolerance, default 0.0001. The native epoch currently uses its
own fixed threshold 0.00001.}
}
\value{
A named list.
\item{AllDataBotsPosRe}{Numeric vector [1:N] of final line indices.}
\item{AllDataBotsPosIm}{Numeric vector [1:N] of final column indices.}
\item{CourseOfHappiness}{Numeric trace across m epochs with one initial entry plus one sum per iteration in
each epoch.}
\item{RadiusPerEpoch}{Numeric vector [1:m] of iteration counts, exposed as Control$IterationsPerEpoch by
Pswarm.}
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
