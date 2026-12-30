\name{splitQuoted}
\alias{splitQuoted}
\title{Split observations into training and test sets by class}

\description{
Randomly allocate a training quota within each class. Pass \code{Cls} alone
to obtain indices and labels. Supply \code{Data} as well to extract the
corresponding rows. No original row belongs to both sets.
}
\usage{
splitQuoted(Cls, Data = NULL, Percentage = 80, Key = NULL, LowLim = NULL,
Seed = NULL)
}
\arguments{
\item{Cls}{Required nonempty atomic vector [1:N] of class labels without
missing values. Numeric labels, character labels and factors are accepted.}
\item{Data}{(Optional) Matrix [1:N,1:d] of N observations and d features
in label order. With \code{NULL} (default), both data subsets are \code{NULL}.
A data frame is accepted with a warning. A matrix is preferred.}
\item{Percentage}{(Optional) Finite numeric scalar strictly between 0 and
100. The default is 80 percent. Values strictly below 1 are interpreted as
proportions with a warning. A value of 1 means one percent.}
\item{Key}{(Optional) Vector [1:N] of row identifiers. With \code{NULL}
(default), use the row names of \code{Data} if present, otherwise
\code{seq_len(N)}.}
\item{LowLim}{(Optional) Nonnegative integer minimum number of training
draws per class. The default \code{NULL} applies no minimum. Quotas above
the class size require sampling with replacement.}
\item{Seed}{(Optional) Nonnegative integer for a local random seed. With
\code{NULL} (default), draws advance the caller's random number stream.
A supplied seed restores the previous state on exit.}
}
\value{
A list with eight entries. A counts training draws and B counts original
rows that were never drawn. With replacement A can exceed N minus B.
\item{TrainInd}{Integer vector [1:A] of training row indices, possibly repeated.}
\item{TestInd}{Integer vector [1:B] of remaining row indices, each used once.}
\item{TrainCls}{Training labels [1:A] in \code{TrainInd} order.}
\item{TestCls}{Test labels [1:B] in \code{TestInd} order.}
\item{TrainData}{Training rows [1:A,1:d] or \code{NULL} if \code{Data} is \code{NULL}.}
\item{TestData}{Test rows [1:B,1:d] or \code{NULL} if \code{Data} is \code{NULL}.}
\item{TrainKey}{Row identifiers [1:A] in \code{TrainInd} order.}
\item{TestKey}{Row identifiers [1:B] in \code{TestInd} order.}
}
\details{
For each of k classes, multiply the class size by the requested training
fraction and round with \code{round}. The actual fraction can differ across
classes. A small class can be absent from one of the sets.

If \code{LowLim} raises a quota, the function reduces other quotas in
proportion to their excess above the minimum. It assigns any remaining
integer reductions by largest fractional remainder. A warning reports
an increase in the total training size if full compensation is impossible.

Sampling is without replacement unless the adjusted quota exceeds the
class size. In that case the function draws the entire quota with replacement.
The test set contains all original rows absent from the sample. The function
shuffles the two sets separately. Use the indices to split other data in the
same row order.
}

\author{
Michael Thrun
}

\seealso{\code{\link{DBS_Predict_AdaptedkNN}}}
\examples{
data("Hepta")
set.seed(42)
V = splitQuoted(Hepta$Cls, Percentage = 50)
table(V$TrainCls)
stopifnot(length(intersect(V$TrainInd, V$TestInd)) == 0L)

S = splitQuoted(Hepta$Cls, Data = Hepta$Data)
stopifnot(identical(S$TestData, Hepta$Data[S$TestInd, , drop = FALSE]))
}

\keyword{Split}
\keyword{Splitting}
\concept{Data preprocessing}
