#ifndef HELPERFUNCTIONS_H
#define HELPERFUNCTIONS_H

#include "ocl.h"

#include <vector>
#include <cmath>
#include <iostream>

using namespace std;

// DESCRIPTION
// Read an OpenCL device property into a newly allocated character buffer.
//
// INPUT
// dev    Borrowed valid OpenCL device handle. Do not pass nullptr.
// param  cl_device_info selector. Use a string-valued property for readable text.
//
// OUTPUT
// Null-terminated char pointer. The caller must free it with free(). Returns nullptr
// on a query or allocation failure.
//
// DETAILS
// CL_DEVICE_PLATFORM returns a binary identifier, even when read through this helper.
char* get_device_info_string(cl_device_id dev, cl_device_info param);
// DESCRIPTION
// Query one unsigned OpenCL device property.
//
// INPUT
// dev    Borrowed valid OpenCL device handle. Do not pass nullptr.
// param  cl_device_info selector for a scalar cl_ulong result.
//
// OUTPUT
// The cl_ulong value, or -1 converted to cl_ulong on failure.
cl_ulong get_device_info_cl_ulong(cl_device_id dev, cl_device_info param);
// DESCRIPTION
// Query one unsigned OpenCL device property.
//
// INPUT
// dev    Borrowed valid OpenCL device handle. Do not pass nullptr.
// param  cl_device_info selector for a scalar cl_uint result.
//
// OUTPUT
// The cl_uint value, or -1 converted to cl_uint on failure.
cl_uint get_device_info_cl_uint(cl_device_id dev, cl_device_info param);
// DESCRIPTION
// Look up an OpenCL error code.
//
// INPUT
// error  cl_int status returned by an OpenCL call.
//
// OUTPUT
// Pointer to a static read-only string, including "Unknown OpenCL error" for an
// unmapped code. The caller must not free it.
const char *getErrorString(cl_int error);

#endif
