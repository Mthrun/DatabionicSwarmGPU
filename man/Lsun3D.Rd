\name{Lsun3D}
\alias{Lsun3D}

\docType{data}
\title{
Lsun3D is part of the Fundamental Clustering Problem Suite (FCPS) [Thrun/Ultsch, 2020].
}
\description{
Clearly defined clusters with different variances.
}
\usage{data("Lsun3D")}

\format{
A list with two components.
\describe{
  \item{Data}{Numeric matrix [1:404,1:3] with one observation per row.}
  \item{Cls}{Numeric vector [1:404] with one reference label per row.
  The four groups have sizes 200, 100, 100 and 4.}
}
}
\details{
Size 404, Dimensions 3

The data contain discontinuities between clusters of different variances.
There are three main clusters and four outliers (class 4).
See [Thrun, 2018] for a detailed description.
}

\references{
[Thrun, 2018] Thrun, M. C. Projection Based Clustering through Self-Organization and Swarm Intelligence. Springer. \doi{10.1007/978-3-658-20540-9}.

[Thrun/Ultsch, 2020]	Thrun, M. C., & Ultsch, A.: Clustering Benchmark Datasets Exploiting the Fundamental Clustering Problems, Data in Brief, 30(C), 105501 (2020).\cr
\doi{10.1016/j.dib.2020.105501}.
}
\examples{
data(Lsun3D)
str(Lsun3D)
Cls=Lsun3D$Cls
Data=Lsun3D$Data
}
\keyword{datasets}
\keyword{Lsun3D}
\keyword{FCPS}
