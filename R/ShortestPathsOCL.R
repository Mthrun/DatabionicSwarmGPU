ShortestPathsOCL = function(AdjacencyMatrix, WeightMatrix, Verbose = 0){
  # DESCRIPTION
  # Apply the Floyd-Warshall algorithm to a graph given by its adjacency matrix and edge
  # weights.
  #
  # INPUT
  # AdjacencyMatrix  Numeric 0/1 matrix [1:N,1:N] for N vertices, for example a Delaunay or
  #                  Gabriel graph. A 1 marks an edge.
  # WeightMatrix     Numeric matrix [1:N,1:N] of costs such as pairwise distances in the
  #                  same vertex order. Use finite positive costs on edges.
  # Verbose          (Optional) Integer scalar. 0 (default) suppresses output. Positive
  #                  values print the OpenCL device name.
  #
  # OUTPUT
  # Numeric matrix [1:N,1:N] of minimum path costs, with zero diagonal and Inf for
  # unreachable pairs. The device computes with single-precision floats.
  #
  # DETAILS
  # The elementwise product of adjacency and weights supplies the costs. Every
  # off-diagonal zero in that product is treated as a missing edge, including a
  # zero-cost edge marked present. Supply equal square dimensions. OpenCL is required.

  if(!is.numeric(AdjacencyMatrix) | !is.matrix(AdjacencyMatrix)){
    stop("Adjacency matrix needs to be a numeric matrix.")
  }
  
  N1   = dim(AdjacencyMatrix)[1]
  DIM1 = dim(AdjacencyMatrix)[2]
  
  if((N1 != DIM1)){
    stop("Adjacency matrix needs to be a >squared< numeric matrix.")
  }
  
  if(!is.numeric(WeightMatrix) | !is.matrix(WeightMatrix)){
    stop("Weight/cost matrix WeightMatrix needs to be a numeric matrix.")
  }
  
  N2   = dim(WeightMatrix)[1]
  DIM2 = dim(WeightMatrix)[2]
  
  if((N2 != DIM2)){
    stop("Weight/cost matrix WeightMatrix needs to be a >squared< numeric matrix.")
  }
  
  if(N1 != N2){
    stop("Dimensions of adjacency matrix AdjacencyMatrix and weight/cost matrix WeightMatrix must equal.")
  }
  
  WeightedAdjacencyMatrix = AdjacencyMatrix * WeightMatrix
  
  WeightedAdjacencyMatrix[which(WeightedAdjacencyMatrix == 0)] = Inf
  diag(WeightedAdjacencyMatrix) = 0
  
  V = Floyd_Warshall_RcppOCL(WeightedAdjacencyMatrix)
  
  if(V$NumberPlatforms == 0){
    stop("Error: No OpenCL platform found.")
  }else{
    
    if(V$Feedback != "success"){
      warning(V$Feedback)
      stop("DistanceMatrix.R: Internal OpenCL error!")
    }
    
    AllSourceShortestPathMatrix = V$AllSourceShortestPathMatrix
    
    if(Verbose > 0){
      print(paste0("Device name of OpenCL platform: ", V$DeviceName))
    }
    
    return(AllSourceShortestPathMatrix)
  }
}
