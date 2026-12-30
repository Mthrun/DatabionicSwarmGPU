\name{setGridSize}
\alias{setGridSize}

\title{
Set the grid size for the Pswarm algorithm
}
\description{
Estimate grid dimensions from the range of pairwise distances, following [Thrun,
2018, pp. 93-94].
}
\usage{
setGridSize(InputDistances,minp=0.01,maxp=0.99,alpha=4, Verbose = 0)
}

\arguments{
\item{InputDistances}{Symmetric numeric distance matrix [1:N,1:N]. The upper triangle without the diagonal
supplies the distances. Use finite values with a positive lower quantile.}
\item{minp}{(Optional) Probability in [0,1] below maxp. The default 0.01 estimates a robust
minimum with quantile.}
\item{maxp}{(Optional) Probability in [0,1] above minp. The default 0.99 estimates a robust
maximum with quantile.}
\item{alpha}{(Optional) Positive numeric scalar for the target number of cells per case. Keep the
default 4. This parameter originated in the Java implementation and enters the grid
calculation here.}
\item{Verbose}{(Optional) Integer scalar. 0 (default) suppresses progress messages. Values of 1 or
more announce an approximation.}
}
\details{
The grid should accommodate both small and large distances. The ratio of the upper to
lower quantile sets a target diagonal. With the default alpha, the original design
aims at 4N to 16N cells. Rounding and approximations can change the area. If the
search fails it can retry at 0.05 and 0.95 and return a fixed grid with a warning. A
fallback can return the larger dimension first. Inspect the distribution before
choosing other quantiles.
}
\value{
Numeric vector \code{LC} [1:2], normally named Lines and Columns, for \code{Pswarm}.
Check Lines <= Columns, even Lines, Columns divisible by four and at least N cells
after a fallback warning.
}
\references{
[Thrun, 2018]  Thrun, M. C.: Projection Based Clustering through Self-Organization and Swarm Intelligence, doctoral dissertation 2017, Springer, Heidelberg, ISBN: 978-3-658-20539-3, \doi{10.1007/978-3-658-20540-9}, 2018. 
}
\author{
Michael Thrun, Florian Lerch
}
\examples{
data("Lsun3D")
Data=Lsun3D$Data
Cls=Lsun3D$Cls
InputDistances=as.matrix(dist(Data))
#If not called separately setGridSize() is called in Pswarm
LC=setGridSize(InputDistances)
}
\seealso{
automatic choice of LC for \code{\link{Pswarm}}
}
