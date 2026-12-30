\name{plotSwarm}
\alias{plotSwarm}
\title{
Plot a snapshot of the swarm
}
\description{
Draw a scatter plot with one point per DataBot. Use the function on saved projected
points or during \code{Pswarm} annealing to examine progress after each equilibrium.
Optional class labels determine point colors.
}
\usage{
plotSwarm(Points, Cls = rep(1, nrow(Points)), xlab = "X", ylab = "Y",
          main = "DataBots")
}
\arguments{
\item{Points}{Numeric matrix [1:N,1:2] of Cartesian positions, x followed by y.}
\item{Cls}{(Optional) Numeric vector [1:N] with consecutive class codes from 1 to k. The default
rep(1, nrow(Points)) gives every point the same color.}
\item{xlab}{(Optional) Character string for the horizontal axis, default \code{"X"}.}
\item{ylab}{(Optional) Character string for the vertical axis, default \code{"Y"}.}
\item{main}{(Optional) Character string for the title, default \code{"DataBots"}.}
}
\details{
Colors follow \code{DefaultColorSequence} and repeat after the end of the palette.
The plot compares original labels with consecutive indices. Gaps can hide or miscolor
points. Preserve the original labels and check the mapping before interpreting
colors.
}
\value{
Invisible \code{NULL} from the final box call. Draws on the active graphics device
and changes the plotting region and axis settings.
}
\author{
Michael Thrun
}
\seealso{
\code{\link{Pswarm}} with \code{PlotIt}=TRUE and \code{\link{DefaultColorSequence}}
}
\examples{
data("Hepta")
plotSwarm(Hepta$Data[, 1:2])
}
\keyword{Pswarm}
\keyword{swarm}
