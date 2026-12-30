\name{Hepta}
\alias{Hepta}

\docType{data}
\title{
Hepta is part of the Fundamental Clustering Problem Suite (FCPS) [Thrun/Ultsch, 2020].
}
\description{
Clearly defined clusters with different variances.
}
\usage{data("Hepta")}

\format{
A list with two components.
\describe{
  \item{Data}{Numeric matrix [1:212,1:3] with one observation per row.}
  \item{Cls}{Numeric vector [1:212] with one reference label per row.
  Seven groups have sizes 32, 30, 30, 30, 30, 30 and 30.}
}
}
\details{
Size 212, Dimensions 3, stored in \code{Hepta$Data}

Classes 7, stored in \code{Hepta$Cls}
}

\references{
[Thrun/Ultsch, 2020]	Thrun, M. C., & Ultsch, A.: Clustering Benchmark Datasets Exploiting the Fundamental Clustering Problems, Data in Brief, 30(C), 105501 (2020).\cr
\doi{10.1016/j.dib.2020.105501}.
}
\examples{
data(Hepta)
str(Hepta)
}
\keyword{Hepta}
\keyword{datasets}
\keyword{FCPS}
