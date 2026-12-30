\name{GetGPUInfo}
\alias{GetGPUInfo}
\title{
Inspect the selected OpenCL device
}
\description{
Query available OpenCL devices and report the first device with the largest number of
compute units. The search includes CPU devices.
}
\usage{
GetGPUInfo()
}
\details{
Requires a functioning OpenCL runtime. If no platform or usable device is
accessible, the function stops with an R error. Check that the OpenCL
driver is installed and that the R process has device access.
}
\value{
A list with twelve named fields and a final unnamed element.
\item{Name}{Character string identifying the device.}
\item{Vendor}{Character string identifying its vendor.}
\item{PlatformName}{Character field obtained from the platform identifier. It is not a reliable
human-readable platform name.}
\item{DriverVersion}{Character string for the device driver version.}
\item{DeviceVersion}{Character string for the device version.}
\item{MaxComputeUnits}{Numeric scalar giving the maximum number of compute units.}
\item{MaxMemoryAllocSize}{Numeric scalar giving the maximum size in bytes of one allocation.}
\item{GlobalMemSize}{Numeric scalar giving global memory in bytes.}
\item{GlobalMemCacheSize}{Numeric scalar giving cache size in bytes.}
\item{MaxConstBufferSize}{Numeric scalar giving the largest constant buffer in bytes.}
\item{MaxConstArgs}{Numeric scalar giving the maximum number of constant arguments.}
\item{LocalMemoryType}{Numeric placeholder with value -1.}
\item{Unnamed final element}{Numeric scalar giving MaxMemoryAllocSize in decimal GB. This limit differs from total
device memory.}
}
\seealso{
\code{\link{Pswarm}}, \code{\link{ShortestPathsOCL}}
}
\examples{
\donttest{
GetGPUInfo()
}
}
