DBSclustering = function(k, DataOrDistance, BestMatches, LC, StructureType=TRUE,
                         PlotIt = FALSE, ylab, main, method = "euclidean",
                         CalcUStarDistances = FALSE, Verbose = 0, ...){
  # Cls = DBSclustering(k,Data,BestMatches,LC,StructureType=TRUE,PlotIt=F,method='euclidean')
  # DESCRIPTION
  # Automated clustering with abstract U or U* distances. Supply the desired number of
  # clusters, feature rows or pairwise distances, projected coordinates and the
  # corresponding grid size.
  #
  # INPUT
  # Supply k, BestMatches and LC with features or distances.
  # k                   Integer from 1 to N giving the requested number of clusters. Use the
  #                     topographic map to assess the number of groups.
  # DataOrDistance      Numeric matrix [1:N,1:d] with observations in rows or symmetric
  #                     distance matrix [1:N,1:N]. Symmetric input is used directly.
  # BestMatches         Numeric matrix [1:N,1:2] with one projected point or best match per
  #                     input row. A three-column layout [1:N,1:3] must contain key, first
  #                     coordinate, second coordinate. The key is discarded.
  # LC                  Numeric vector [1:2] giving the grid periods in coordinate order.
  #                     For Pswarm use the returned c(Lines, Columns).
  # StructureType       (Optional) Logical scalar. TRUE (default) assumes compact clusters
  #                     and uses Ward linkage ("ward.D"). FALSE assumes connected clusters
  #                     and uses single linkage with nonedges set to twice the largest path
  #                     cost. See [Thrun, 2018] and Handl et al. (2006).
  # PlotIt              (Optional) Logical scalar. TRUE plots the dendrogram. FALSE
  #                     (default) skips it.
  # ylab                (Optional) Character string for the vertical axis. Omission selects
  #                     "Ultrametric Portion of Distance". Explicit NULL is passed to the
  #                     plot.
  # main                (Optional) Character string for the plot title. Omission selects
  #                     "Compact DBS Clustering" or "Connected DBS Clustering" according to
  #                     StructureType. Explicit NULL is passed through.
  # method              (Optional) Character string passed to BIDistances::DistanceMatrix
  #                     for feature rows. "euclidean" (default) uses straight-line distance,
  #                     "manhattan" sums absolute differences, "maximum" takes the largest
  #                     difference in magnitude, "sqeuclidean" squares Euclidean distance
  #                     and "minkowski" uses exponent 2. Use "minkowski_p_3" for exponent 3
  #                     or replace 3 by a positive exponent. "lorentzian" sums log(1 +
  #                     absolute difference) via philentropy when installed. Other names
  #                     depend on BIDistances and must yield finite, symmetric, nonnegative
  #                     distances between rows without extra arguments. Ignored for
  #                     symmetric input.
  # CalcUStarDistances  (Optional) Logical scalar. FALSE (default) uses input distances as U
  #                     edge weights. TRUE uses approximate U* weights based on an ABC
  #                     threshold.
  # Verbose             (Optional) Integer scalar. 0 (default) is quiet. Positive values
  #                     request the device name for U* paths only.
  # ...                 (Optional) Further graphical arguments passed to the dendrogram plot
  #                     when PlotIt is TRUE.
  #
  # OUTPUT
  # Numeric vector [1:N] of arbitrary cluster labels in input order. With k = 1 all
  # labels are 1. For k > 1, if one group contains more than 95 percent of cases, the
  # function may cut the tree into additional groups and pool small groups under label
  # 99. The number of distinct labels can then differ from k. Use
  # plotTopographicMap(Umatrix, Bestmatches, Cls) for visual verification.
  #
  # DETAILS
  # The grid periods must cover the corresponding coordinate maxima. Use the LC returned
  # by Pswarm directly. For best matches from a self-organizing map, check whether their
  # axes are stored in the reverse order and align LC with those columns. The Delaunay
  # graph connects points across opposite boundaries. ShortestPathsOCL computes the
  # minimum sum of edge costs between each pair. The U* option downweights short edges
  # with a logistic function centered on the B/C limit of ABCanalysis.
  #
  # Author: Quirin Stier 2025 - based on the work of Michael C. Thrun 2016
  #  
  # NOTE: Das ist eine eigene Idee: Nehme die Distantz in LoetschUltsch2014 definiert und stecke sie in
  #		    Distanz = ShortestGraphPaths -> Cluster sind immer in sich geschlossen in 2D
  #							    -> Politische Karte irrelevant -> Nachteil: Falls Projektion Fehler hat (Punke des einen Clusters innerhalb des anderen Clusters)
  #							    -> Hat Clusterung fehler und CLusterung ist nichtmehr dichte basiert
  # Alus 2016 IDEE ueber die Distanz ist in AUstarDist.R implementiert
  # requireRpackage('deldir')
  # requireRpackage('geometry')
  
  DataOrDistance = checkInputDistancesOrData(DataOrDistance, funname = "DBSclustering")
  
  if(missing(ylab)){
    ylab="Ultrametric Portion of Distance"
  }
  
  if(missing(main)){
    if(isTRUE(StructureType)){
      StructureTypeStr = "Compact"
    }else{
      StructureTypeStr = "Connected"
    }
    main = paste0(StructureTypeStr," DBS Clustering")
  }
  
  if(isSymmetric(unname(DataOrDistance))){
    InputD = DataOrDistance
    rnames = 1:nrow(DataOrDistance)
  }else{
    InputD = DistanceMatrix(DataOrDistance, method = method)
  }
  
  GOutput = Delaunay4Points(Points = BestMatches, LC = LC, IsToroid = TRUE, PlotIt = FALSE)
  
  if(!is.matrix(GOutput)){
    GOutput = GOutput[[1]]
  }
  
  if(isTRUE(CalcUStarDistances)){ # Use the distances derived from PHeights (only approximate solution!)
    
    #stop("Not implemented yet!")
    
    # Get rid of zero distances, since only true connections defined by adjacency are allowed!
    # Get index selecting only distances between neighboring nodes (from Delaunay graph)
    UHeightIdx = which(GOutput == 1, arr.ind = TRUE)
    # UHeights: Select high dimensional distances
    UHeights   = InputD[UHeightIdx]
    # PDEplot(UHeights)
    #LowDistThreshold = quantile(UHeights, 0.2)
    VABC             = ABCanalysis(Data = UHeights)
    LowDistThreshold = VABC$BCLimit
    MaxUHeights      = max(UHeights)
    # Model UHeights as GMM with two classes: Low and high distances
    # Assumption: There is a peak for low distances and a long and fat tail with high distances
    # Use Bayes for decision boundary, representing the density radius "t_AU"
    
    #Debug = FALSE
    #if(isTRUE(Debug)){
    #  V = PDEplot(UHeights)
    #  X = seq(0, 6, 0.1)
    #  plot(V$kernels, V$paretoDensity, type = "l", ylim = c(0, 1))
    #  lines(X, 0.5*exp(LowDistThreshold-X))
    #}
    
    #0.5*exp(LowDistThreshold-X)
    #1-0.5*exp(LowDistThreshold-0)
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
      # Numeric scalar in [0,1] with slope parameter 4.
      Vals = 1/(1+exp(-(4*MaxUHeights)*(-x/MaxUHeights + LowDistThreshold/MaxUHeights)))
      Vals[Vals > 1] = 1
      Vals[Vals < 0] = 0
      return(Vals)
    }
    PHeights = sapply(UHeights, PMatrix_Function, LowDistThreshold, MaxUHeights)
    #if(isTRUE(Debug)){
    #  plot(UHeights, PHeights)
    #  abline(v = LowDistThreshold)
    #}
    PHeights = 1-PHeights
    # For PMatrix:
    # Apply rule of thumb for r:
    # r = 0.8 t_AU
    # Apply density measure with radius * count
    # Normalize density
    # Pheights!
    
    # P(PMatrix is low)
    # Assign probability from GMM via Posteriori
    # Low distances have high PMatrix-Value, high distances have low PMatrix-Value
    
    #Debug = FALSE
    #if(isTRUE(Debug)){
    #  min(PHeights)
    #  max(PHeights)
    #  min(UHeights)
    #  max(UHeights)
    #}
    
    UStarValues = UHeights * PHeights
    UStarValues[UStarValues < 0] = 0
    UStarMatrix = GOutput
    UStarMatrix[UHeightIdx] = UStarValues
    
    #max(UStarMatrix)
    
    Dist = ShortestPathsOCL(AdjacencyMatrix = GOutput, WeightMatrix = UStarMatrix, Verbose = Verbose)
    
    #Debug = FALSE
    #if(isTRUE(Debug)){
    #  UMatrix = GOutput
    #  UMatrix[UHeightIdx] = UHeights
    #  PMatrix = GOutput
    #  PMatrix[UHeightIdx] = PHeights
    #  all(UMatrix >= UStarMatrix)
    #  DataVisualizations::Heatmap(Dist, Cls = Cls)
    #}
    
    # Take UHeights and estimate density radius
    #UHeights = GOutput * InputD
    #UHVec   = UHeights[upper.tri(UHeights)]
    #DIM     = dim(UHeights)[2]
    #VX      = AdaptGauss::AdaptGauss(Data = UHVec, Means = GMM$Means, SDs = GMM$SDs, Weights = GMM$SDs)
    #GMM = DistributionOptimization::DistributionOptimization(Data = UHVec, Modes = 2)
    #GMM = mixtools::(x = UHVec, k = 2, mu = c(0, max(UHVec)/2), sigma = c(0.1, max(UHVec)/2))
    #GMM$Weights
    #GMM$SDs
    #GMM$Means
    #Tau = AdaptGauss::BayesDecisionBoundaries(Means = VX$Means, SDs = VX$SDs, Weights = VX$Weights)
    #Radius = 0.8 * Tau
    #DIM = dim(Dist)[2]
    # Estimate PHeights by computing the densities for each point
    #RawDensityCount = c()
    #for(i in 1:DIM){
    #  tmpVar = length(which(Dist[i,] < Radius))-1
    #  RawDensityCount = c(RawDensityCount, tmpVar)
    #}
    #RawDensityCount/sum(RawDensityCount)
    # Estimate 2 component GMM and compute likelihood for having low density
    # Compute UStar = Uheight * Probability(Pheight is low)
    #Posteriori = AdaptGauss::Bayes4Mixtures(Data = DistVec, Means = VX$Means, SDs = VX$SDs, Weights = VX$Weights)
    #PLow       = Posteriori$Posteriors[, which.min(VX$Means)]
    #PMatrix = matrix(0, nrow = DIM, ncol = DIM)
    #PMatrix[upper.tri(PMatrix)] = PLow
    #PMatrix[lower.tri(PMatrix)] = PLow
    #UStarMatrix = PMatrix * PMatrix
    
  }else{ # Use the distances derived from UHeights
    # Take UHeights as weighted edges of the Delaunay graph, where the input
    # distances are the weights
    Dist = ShortestPathsOCL(AdjacencyMatrix = GOutput, WeightMatrix = InputD)
  }
  
  if(StructureType){
    pDist      = as.dist(Dist)
    hc         = hclust(d = pDist, method = "ward.D") # Ward clustering
  }else{
    ind        = which(GOutput == 0, arr.ind = T)
    Dist2      = Dist * GOutput
    Dist2[ind] = max(Dist) * 2
    pDist      = as.dist(Dist2)
    hc         = hclust(d = pDist, method = "single") # Single Linkage clustering
  }
  
  if(k>1){
    
    Cls     = cutree(hc,k)
    counter = 0
    bool    = T
    
    NumberOfClassesSet = k
    
    while (counter < 0.05 * length(Cls)) {
      counter = counter + 1
      uniqueClasses <- sort(na.last = T, unique(Cls))
      numberOfClasses <- length(uniqueClasses)
      countPerClass <- rep(0, numberOfClasses)
      for (i in 1:numberOfClasses) {
        inClassI <-
          sum(Cls == uniqueClasses[i]) # counts all occurances of uniqueClass[i] in cls
        countPerClass[i] = inClassI
      }
      
      if (max(countPerClass) > 0.95 * length(Cls)) {
        k = k + 1
        Cls = cutree(hc, k)
        uniqueClasses <- sort(na.last = T, unique(Cls))
        numberOfClasses <- length(uniqueClasses)
        countPerClass <- rep(0, numberOfClasses)
        for (i in 1:numberOfClasses) {
          inClassI <-
            sum(Cls == uniqueClasses[i]) # counts all occurances of uniqueClass[i] in cls
          countPerClass[i] = inClassI
        }
        ind = order(countPerClass, decreasing = F, na.last = T)
        n = numberOfClasses - NumberOfClassesSet
        for (l in 1:n) {
          indc = which(Cls == uniqueClasses[ind[l]])
          Cls[indc] = 99
        }
      } else{
        bool = FALSE
      }
      if (!bool)
        break
      # print(counter)
    }
  }else{#no clustering was performed
    Cls=rep(1, dim(DataOrDistance)[1])
  }
  
  if(PlotIt){
    x=as.dendrogram(hc)
    if(requireNamespace('dendextend',quietly = TRUE)){
      #what is the ordering of the cluster in dendrogram
      # from left to right
      Cls_tmp=Cls[order.dendrogram(x)]
      #count frequency in that ordering
      uniqueClasses <- unique(Cls_tmp)
      numberOfClasses <- length(uniqueClasses)
      
      #countPerClass <- rep(0, numberOfClasses)
      countPerClass=list()
      for (i in uniqueClasses) {
        inClassI <- sum(Cls_tmp == uniqueClasses[i])
        countPerClass[[i]] = inClassI
      }
      names(countPerClass)=uniqueClasses
      countPerClass=unlist(countPerClass)
      #get the right number of colors
      if(numberOfClasses>1)
        cols=DefaultColorSequence[1:numberOfClasses]
      else
        cols="black"
      #what would be the ordering of datra based on frequency
      data_order=order(countPerClass,decreasing = TRUE) #from highest frequency
      #what would be the orders of the branches
      unique_reordered=uniqueClasses[data_order]
      # fit that order to the colors
      cols_order = match(table = unique_reordered,uniqueClasses)
      cols=cols[cols_order]
      #branch colors with specific set of colors based on cluster frequency
      x=dendextend::set(x,"branches_k_color", k = k,cols)
    }
    plot(x, main=main,xlab="No. of Data Points N", ylab=ylab,sub=" ",leaflab ="none", ...)
    axis(1,col="black",las=1)
  }
  
  return(Cls)
}
