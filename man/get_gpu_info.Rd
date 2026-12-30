\name{get_gpu_info}
\alias{get_gpu_info}
\title{Native OpenCL device query}
\description{
Select the first OpenCL device with the highest compute-unit count across all
device types.
}
\usage{
get_gpu_info()
}
\value{
Rcpp list of scalar fields. Name, Vendor, PlatformName, DriverVersion and
DeviceVersion are strings. MaxComputeUnits and MaxConstArgs are counts.
MaxMemoryAllocSize, GlobalMemSize, GlobalMemCacheSize and MaxConstBufferSize are
sizes in bytes. LocalMemoryType is -1. Without a platform, all twelve fields are
the string "None". A platform without a usable device raises an R error.
}
\details{
PlatformName reads the platform identifier as bytes. The R wrapper appends the
single-allocation limit in decimal GB.
}
\note{Internal interface. Use \code{\link{GetGPUInfo}} for the public entry point.}
\keyword{internal}
