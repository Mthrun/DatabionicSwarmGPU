\name{PswarmEpochsGPU}
\alias{PswarmEpochsGPU}
\title{Run a swarm schedule one radius at a time}
\description{
Run the OpenCL annealing schedule one radius at a time and optionally display each
configuration.
}
\usage{
PswarmEpochsGPU(AllDataBotsPosRe, AllDataBotsPosIm, MyDistanceMatrix,
    AllallowedDBPosR0, GridRadii, GridAngle, JumpsPerRadius, NumFreeShape1,
    NumJumps, NumAllDB, Lines, Columns, Origin, Happiness, QuadOrHexa,
    RadiusVector, Rmin, Rmax, Cls, Debug, pp, PlotIt = FALSE, Verbose = 0,
    Eps = 0.0001)
}
\arguments{
\item{AllDataBotsPosRe}{Numeric vector [1:N] of initial one-based line indices.}
\item{AllDataBotsPosIm}{Numeric vector [1:N] of initial one-based column indices.}
\item{MyDistanceMatrix}{Numeric matrix [1:N,1:N] of input distances in DataBot order.}
\item{AllallowedDBPosR0}{Numeric radius lookup table flattened in column order, length NumFreeShape1
squared.}
\item{GridRadii}{Numeric matrix [1:Lines,1:Columns] of polar radii.}
\item{GridAngle}{Numeric matrix [1:Lines,1:Columns] of angles in degrees.}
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
\item{QuadOrHexa}{Required logical flag. TRUE for a square grid, FALSE for a hexagonal grid.}
\item{RadiusVector}{Numeric vector [1:m] of positive radii in execution order.}
\item{Rmin}{Numeric lower radius bound for the schedule, retained for diagnostics.}
\item{Rmax}{Numeric upper radius bound, normally Lines/2. RadiusVector controls the actual
schedule.}
\item{Cls}{Numeric labels [1:N] in DataBot order for plot colors.}
\item{Debug}{Required logical flag passed to the native routine, currently unused.}
\item{pp}{Numeric vector with at least m movement fractions in (0,1], one per active radius.
Each selected count must fit the corresponding pool of offsets.}
\item{PlotIt}{(Optional) Logical scalar. TRUE draws the initialization and each epoch. FALSE
(default) skips plotting.}
\item{Verbose}{(Optional) Integer scalar. 0 (default) is quiet, 1 prints status, 2 adds a progress
bar and 3 adds per-epoch information.}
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
\details{
Checks the stopping criterion after ceiling(1/pp[i]) + 5 iterations. The fast route
omits the five additional iterations.
}
\note{Internal interface. Use \code{\link{Pswarm}} for the public entry point.}
\keyword{internal}
