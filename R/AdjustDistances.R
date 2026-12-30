AdjustDistances = function(GOoutput, DistMat, TrainCls = NULL, Adaptation = "Distances"){
  # DESCRIPTION
  # Compute shortest paths on the projection graph with original or density-adjusted
  # weights.
  #
  # INPUT
  # GOoutput    Numeric adjacency matrix [1:N,1:N] with entries 0 and 1.
  # DistMat     Numeric matrix [1:N,1:N] of distances between the same observations.
  # TrainCls    Required for "Density". Numeric vector [1:N] of class labels. NULL (default)
  #             is sufficient for "Distances".
  # Adaptation  (Optional) Character string. "Distances" (default) uses input edge costs.
  #             "Density" applies a logistic factor centered at 0.6 times the smallest
  #             cross-class edge cost. Any other value enters the same second branch.
  #
  # OUTPUT
  # Numeric matrix Dist [1:N,1:N] of path costs from ShortestPathsOCL. Off-diagonal zero
  # costs are treated as absent edges.
  #
  # Author: Quirin Stier
  
  if(!is.matrix(GOoutput) | !is.numeric(GOoutput) | !is.matrix(DistMat) | !is.numeric(DistMat)){
    stop("Parameters GOoutput and DistMat both must be numeric matrices.")
  }
  
  if((dim(GOoutput)[1] != dim(DistMat)[1]) | (dim(GOoutput)[2] != dim(DistMat)[2])){
    stop("Parameters GOoutput and DistMat (numeric matrices) must have the very same dimensionality.")
  }
  
  if(Adaptation == "Distances"){
    Dist = ShortestPathsOCL(AdjacencyMatrix = GOoutput, WeightMatrix = DistMat)
  }else{ # Density
    UHeightIdx       = which(GOoutput == 1, arr.ind = TRUE)
    UHeights         = DistMat[UHeightIdx] # UHeights: Select high dimensional distances
    tmpIdx           = which(TrainCls[UHeightIdx[,1]] != TrainCls[UHeightIdx[,2]])
    NeighborsOfDifferentClass = UHeightIdx[tmpIdx,]
    MaxUHeights      = max(UHeights)
    LowDistThreshold = min(DistMat[NeighborsOfDifferentClass])
    
    #DistMat[NeighborsOfDifferentClass]
    #PDEplot(UHeights)
    #PDEplot(DistMat[NeighborsOfDifferentClass])
    
    PMatrix_Function = function(x, LowDistThreshold, MaxUHeights){
      # DESCRIPTION
      # Compute the decreasing logistic factor before taking its complement.
      #
      # INPUT
      # x                 Numeric scalar input edge cost.
      # LowDistThreshold  Numeric midpoint of the logistic curve.
      # MaxUHeights       Positive numeric maximum edge cost.
      #
      # OUTPUT
      # Numeric scalar in [0,1] with slope parameter 20.
      Vals = 1/(1+exp(-(20*MaxUHeights)*(-x/MaxUHeights + LowDistThreshold/MaxUHeights)))
      Vals[Vals > 1] = 1
      Vals[Vals < 0] = 0
      return(Vals)
    }
    PHeights         = sapply(UHeights, PMatrix_Function, 0.6*LowDistThreshold, MaxUHeights)
    #plot(UHeights, PHeights)
    #abline(v=LowDistThreshold)
    
    PHeights         = 1-PHeights
    UStarValues      = UHeights * PHeights
    UStarValues[UStarValues < 0] = 0
    UStarMatrix      = GOoutput
    UStarMatrix[UHeightIdx] = UStarValues
    Dist = DatabionicSwarmGPU::ShortestPathsOCL(AdjacencyMatrix = GOoutput, WeightMatrix = UStarMatrix)
  }
  
  return(Dist)
}
