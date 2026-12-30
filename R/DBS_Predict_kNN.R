DBS_Predict_kNN = DBS_Test_kNN = function(TestData = NULL,
                                          TrainAndTestDistance = NULL,
                                          Model, kNN = 5, Parallel = FALSE){
  # DESCRIPTION
  # Classify test cases with a supervised or semi-supervised DBS model. Supply TestData
  # for a feature model or TrainAndTestDistance for either model.
  #
  # INPUT
  # Model plus TestData or TrainAndTestDistance.
  # TestData              Required for feature prediction. Numeric matrix [1:T,1:d] in
  #                       training feature order. NULL (default) requires joint distances.
  #                       Use at least two test rows.
  # TrainAndTestDistance  Required if TestData is NULL or the model stores distances. The
  #                       default NULL selects feature prediction. Supply a symmetric
  #                       numeric matrix [1:(N+T),1:(N+T)] with the N model rows first and T
  #                       test rows last on both axes. It takes precedence over TestData.
  #                       Use T >= 2.
  # Model                 List returned by DBS_Train_kNN or DBS_Train_kNN_SemiSL. Its
  #                       TrainCls, TrainData, ProjectedPoints, GOoutput and Dist must use
  #                       the same N rows.
  # kNN                   (Optional) Integer from 1 to N. The default 5 selects the five
  #                       closest training cases in input space.
  # Parallel              (Optional) Logical scalar. FALSE (default) votes sequentially.
  #                       TRUE uses a cluster with detectCores() - 1 workers for batches of
  #                       more than 20 test rows.
  #
  # OUTPUT
  # Numeric vector [1:T] of predicted class labels in test row order.
  #
  # DETAILS
  # For each class, take the 20th percentile of the off-diagonal graph distances between
  # its training members. For a test case, order training rows by input distance and
  # take the smallest threshold among classes represented in its first kNN rows.
  #
  # Each of those neighbors casts one vote. Its vote is the most frequent label among
  # training rows strictly inside that graph radius around the neighbor. A tie favors
  # the smallest tied label. An empty neighborhood gives the first entry of UCls.
  # Overlapping neighborhoods vote separately. A tie in the final count returns the
  # label of the closest training row in input space.
  #
  # A single test row loses its matrix dimensions during subsetting. To classify one
  # case, duplicate its feature row before prediction and keep the first label.
  # DBS_Test_kNN is the internal alias of this function.
  #
  # Author: Quirin Stier
  
  if(missing(Model)){
    stop("Pass a Model to start prediction.")
  }
  if(!is.list(Model)){
    stop("Parameter Model must be of type list returned from >>Model = DBS_Train_kNN()<<.")
  }
  if(is.null(Model$TrainCls)){
    stop("Model must contain element 'TrainCls'.")
  }
  if(is.null(Model$TrainData)){
    stop("Model must contain element 'TrainData'.")
  }
  if(is.null(Model$UCls)){
    stop("Model must contain element 'UCls'.")
  }
  if(is.null(Model$NCls)){
    stop("Model must contain element 'NCls'.")
  }
  if(is.null(Model$ProjectedPoints)){
    stop("Model must contain element 'ProjectedPoints'.")
  }
  if(is.null(Model$Dist)){
    stop("Model must contain element 'Dist'.")
  }
  if(is.null(Model$GOoutput)){
    stop("Model must contain element 'GOoutput'.")
  }
  if(is.null(Model$DistanceMeasure)){
    stop("Model must contain element 'DistanceMeasure'.")
  }
  
  TrainCls        = Model$TrainCls
  TrainData       = Model$TrainData
  UCls            = Model$UCls
  NCls            = Model$NCls
  NTrain          = dim(TrainData)[1]
  PP              = Model$ProjectedPoints
  Dist            = Model$Dist
  GOoutput        = Model$GOoutput
  DistanceMeasure = Model$DistanceMeasure
  
  if(dim(PP)[2] != 2){
    stop("Model$PP must have exactly 2 dimensions.")
  }
  if(dim(PP)[1] != NTrain){
    stop("Model$PP must have same number of cases than TrainData.")
  }
  
  if(!is.null(TrainAndTestDistance)){
    if(!is.matrix(TrainAndTestDistance) | !is.numeric(TrainAndTestDistance)){
      stop("TrainAndTestDistance is not a numeric matrix.")
    }
    if(!(dim(TrainAndTestDistance)[1] == dim(TrainAndTestDistance)[2]) | (!isSymmetric.matrix(TrainAndTestDistance))){
      stop("TrainAndTestDistance is not a distance matrix (symmetric squared numeric matrix).")
    }
    if(dim(TrainAndTestDistance)[1] <= NTrain){
      stop("TrainAndTestDistance has less or equal entries than training cases.")
    }
    NTest    = dim(TrainAndTestDistance)[1] - NTrain
    DistMat0 = TrainAndTestDistance
    #DistMat1 = DistMat0[1:NTrain, 1:NTrain]
    DistMat2 = DistMat0[(NTrain+1):(NTrain+NTest), 1:NTrain]
  }else{
    if(is.null(TestData)){
      stop("Pass either TestData or TrainAndTestDistance to start the prediction.")
    }
    
    NTest    = dim(TestData)[1]
    if((dim(TrainData)[1] == dim(TrainData)[2]) & (isSymmetric.matrix(TrainData))){
      stop("Assuming a distance matrix is given as parameter for train data, which is unexpected.")
    }
    Data     = rbind(TrainData, TestData)
    N        = dim(Data)[1]
    DIM      = dim(Data)[2]
    #DistMat0 = DatabionicSwarmGPU::DistanceMatrix(Data)
    DistMat0 = DistanceMatrix(X = Data, method = DistanceMeasure)
    #DistMat1 = DistMat0[1:NTrain, 1:NTrain]
    DistMat2 = DistMat0[(NTrain+1):(NTrain+NTest), 1:NTrain]
  }
  
  if(dim(DistMat2)[1] != NTest){
    stop("Distance relation between test and training data failed (in 1st dimension).")
  }
  
  if(dim(DistMat2)[2] != NTrain){
    stop("Distance relation between test and training data failed (in 2nd dimension).")
  }
  
  PredCls  = dbs_predict_knn_ParetoMajorityVote(kNN = kNN, Dist = Dist, DistMat2 = DistMat2,
                                                GOoutput = GOoutput, NTest = NTest,
                                                TrainCls = TrainCls, UCls = UCls,
                                                Parallel)
  
  return(PredCls)
}

dbs_predict_knn_ParetoMajorityVote = function(kNN, Dist, DistMat2, GOoutput, NTest, TrainCls, UCls, Parallel){
  # DESCRIPTION
  # Classify each test row with one local graph vote per nearest input neighbor.
  #
  # INPUT
  # kNN       Integer number of input neighbors from 1 to N.
  # Dist      Numeric matrix [1:N,1:N] of training graph distances.
  # DistMat2  Numeric matrix [1:T,1:N] of test-to-training input distances.
  # GOoutput  Numeric adjacency matrix [1:N,1:N] used for the index bounds check.
  # NTest     Integer T, the number of test rows.
  # TrainCls  Numeric labels [1:N] in training order, at least two rows per class.
  # UCls      Sorted numeric vector [1:k] of distinct training labels.
  # Parallel  Logical scalar. TRUE uses a worker cluster when T > 20. FALSE votes
  #           sequentially.
  #
  # OUTPUT
  # Numeric vector [1:T] of class labels in test order.
  #
  # DETAILS
  # For each class, take the 20th percentile of the off-diagonal graph distances between
  # its training members. For a test case, order training rows by input distance and
  # take the smallest threshold among classes represented in its first kNN rows.
  #
  # Each of those neighbors casts one vote. Its vote is the most frequent label among
  # training rows strictly inside that graph radius around the neighbor. A tie favors
  # the smallest tied label. An empty neighborhood gives the first entry of UCls.
  # Overlapping neighborhoods vote separately. A tie in the final count returns the
  # label of the closest training row in input space.

  
  PredictedCls            = c()
  #TabTrainCls             = table(TrainCls)
  #ParetoDistanceThreshold = quantile(Dist[lower.tri(Dist)], 0.2)
  #TabTrainCls-max(TabTrainCls)
  ParetoDistanceThreshold = c()
  for(i in 1:length(UCls)){
    ClassIdx = which(TrainCls == UCls[i])
    tmpDM    = Dist[ClassIdx, ClassIdx]
    tmpPDT   = quantile(tmpDM[lower.tri(tmpDM)], 0.2)
    ParetoDistanceThreshold = c(ParetoDistanceThreshold, tmpPDT)
  }
  
  if((NTest > 20) & (isTRUE(Parallel))){ # Parallelize if there are more than 20 cases (Decision threshold not checked, where performance gain is optimal)
    
    #library(parallel)
    NumCores = detectCores() - 1
    
    cl = makeCluster(NumCores)
    
    OrderedDistMat2 = t(parApply(cl = cl, X = DistMat2, MARGIN = 1, FUN = order))
    
    if(dim(OrderedDistMat2)[1] != dim(OrderedDistMat2)[1]){
      OrderedDistMat2 = t(OrderedDistMat2)
      if(dim(OrderedDistMat2)[1] != dim(OrderedDistMat2)[1]){
        stop("Something went wrong ordering the distance matrix in DBS_Predict_kNN.R help function.")
      }
    }
    
    tmpRes = parLapply(cl = cl, X = 1:NTest, fun = function(i, kNN, OrderedDistMat2, GOoutput, Dist, ParetoDistanceThreshold, UCls, TrainCls){
      # For test row i, use the first kNN columns of OrderedDistMat2.
      # ParetoDistanceThreshold follows UCls order. Return one voted label.
      
      NearestNeighborIdx = OrderedDistMat2[i, 1:kNN]
      tmpIdx             = which((NearestNeighborIdx <= dim(GOoutput)[1]) & (NearestNeighborIdx > 0))
      if(length(tmpIdx) != length(NearestNeighborIdx)){
        warning("Something went wrong in prediction with the indices (NearestNeighborIdx).")
      }
      NearestNeighborIdx = NearestNeighborIdx[tmpIdx]
      if(length(which(NearestNeighborIdx <= 0))){
        stop("0 indices in NearestNeighborIdx during prediction!")
      }
      
      # Local neighborhood radius:
      # Compute Pareto radius for each class, choose the min radius depending on the neighboring classes...
      tmpClassIdx   = unlist(lapply(unique(TrainCls[NearestNeighborIdx]), function(x, UCls) which(UCls == x), UCls))
      MinNgbhRadius = min(ParetoDistanceThreshold[tmpClassIdx])
      
      MajorityVotedClsPerNeighbor = c()
      #ParetoNN = list()
      for(j in 1:kNN){
        tmpIdx2              = which(Dist[NearestNeighborIdx[j], ] < MinNgbhRadius) # Local class dependent pareto radius
        #ExtendedNeighborhood = c(ExtendedNeighborhood, tmpIdx2)
        #ParetoNN[[j]]               = tmpIdx2
        tmpMajorityVote             = UCls[which.max(table(c(UCls, TrainCls[tmpIdx2])) - 1)]
        MajorityVotedClsPerNeighbor = c(MajorityVotedClsPerNeighbor, tmpMajorityVote)
      }
      
      ## Set of extended neighborhood
      #Cleaned_ExtendedNeighborhood = unique(ExtendedNeighborhood)
      ## Class
      #ExtendedNeighborhoodClass = TrainCls[Cleaned_ExtendedNeighborhood]
      #ClassCount_ExtNgbh        = table(c(UCls, ExtendedNeighborhoodClass)) - 1
      #tmpMajorityVote           = UCls[which.max(ClassCount_ExtNgbh)]
      #NumMaxCount               = max(ClassCount_ExtNgbh)
      
      #if(length(which(ClassCount_ExtNgbh == NumMaxCount)) == 1){ # Majority Vote
      #  MajorityVote       = tmpMajorityVote
      #}else{                                                           # If there is a tie
      #  ClosestNeighborClass = TrainCls[NearestNeighborIdx][1]
      #  MajorityVote         = ClosestNeighborClass
      #}
      
      MajorityVoteRes    = table(c(UCls, MajorityVotedClsPerNeighbor)) - 1
      if(length(which(MajorityVoteRes == max(MajorityVoteRes))) == 1){ # Majority Vote
        MajorityVote       = UCls[which.max(MajorityVoteRes)]
      }else{                                                           # If there is a tie
        ClosestNeighborClass = TrainCls[NearestNeighborIdx][1]
        MajorityVote         = ClosestNeighborClass
      }
      
      return(MajorityVote)
    }, kNN, OrderedDistMat2, GOoutput, Dist, ParetoDistanceThreshold, UCls, TrainCls)
    
    PredictedCls = unlist(tmpRes)
    #PredictedCls2 = unlist(tmpRes)
    
    stopCluster(cl)
    
  }else{ # Sequential execution faster than parallelization
    for(i in 1:NTest){
      # Assignment to the k closest projected points based on the input distances
      #DistMatX_Ordered   = rbind(DistMatX_Ordered, order(DistMat2[i,]))
      tmpVarDistOrder = order(DistMat2[i,])
      # kNN (e.g., 5) nearest neighbor within the input distances
      #NearestNeighborIdx = DistMatX_Ordered[i, 1:kNN] # DistMatX_Ordered[i, 1:5]
      NearestNeighborIdx = tmpVarDistOrder[1:kNN] # DistMatX_Ordered[i, 1:5]
      
      #Dist[NearestNeighborIdx, NearestNeighborIdx]
      
      # Out-of-bounds error
      tmpIdx = which((NearestNeighborIdx <= dim(GOoutput)[1]) & (NearestNeighborIdx > 0))
      if(length(tmpIdx) != length(NearestNeighborIdx)){
        warning("Something went wrong in prediction with the indices (NearestNeighborIdx).")
      }
      NearestNeighborIdx = NearestNeighborIdx[tmpIdx]
      
      if(length(which(NearestNeighborIdx <= 0))){
        stop("0 indices in NearestNeighborIdx during prediction!")
      }
      
      # Local neighborhood radius:
      # Compute Pareto radius for each class, choose the min radius depending on the neighboring classes...
      tmpClassIdx   = unlist(lapply(unique(TrainCls[NearestNeighborIdx]), function(x, UCls) which(UCls == x), UCls))
      MinNgbhRadius = min(ParetoDistanceThreshold[tmpClassIdx])
      
      # Durch Nachbarschaftsanalyse positionelle Unsicherheiten an hand von Labelinformationen erkennen
      # und durch Erweiterung eine geschickte lokale Dichteschätzung ausführen
      # => Win!?
      # => Lose!?
      MajorityVotedClsPerNeighbor = c()
      #ExtendedNeighborhood = c()
      #ParetoNN = list()
      for(j in 1:kNN){
        #tmpIdx                      = which(Dist[NearestNeighborIdx[j], ] < ParetoDistanceThreshold) # Global Pareto Radius: 80/20 Rule
        tmpIdx               = which(Dist[NearestNeighborIdx[j], ] < MinNgbhRadius) # Local Pareto Radius: Class dependent - choose min pareto radius
        #ExtendedNeighborhood = c(ExtendedNeighborhood, tmpIdx)
        #ParetoNN[[j]]               = tmpIdx
        # 1. majority vote
        tmpMajorityVote             = UCls[which.max(table(c(UCls, TrainCls[tmpIdx])) - 1)]
        MajorityVotedClsPerNeighbor = c(MajorityVotedClsPerNeighbor, tmpMajorityVote)
        #gleichung 18
        #tmpCurrentVote = TrainCls[tmpIdx]
        #AllVotedClsPerNeighbor = c(AllVotedClsPerNeighbor, tmpCurrentVote)
      }
      # Set of extended neighborhood
      #Cleaned_ExtendedNeighborhood = unique(ExtendedNeighborhood)
      # Class
      #ExtendedNeighborhoodClass = TrainCls[Cleaned_ExtendedNeighborhood]
      #ClassCount_ExtNgbh        = table(c(UCls, ExtendedNeighborhoodClass)) - 1
      #tmpMajorityVote           = UCls[which.max(ClassCount_ExtNgbh)]
      #NumMaxCount               = max(ClassCount_ExtNgbh)
      
      #2.te major vote
      MajorityVoteRes    = table(c(UCls, MajorityVotedClsPerNeighbor)) - 1
      #nur eine major vote laut gleichung 18
      #MajorityVote = UCls[which.max(table(c(UCls, AllVotedClsPerNeighbor)) - 1)]
      
      MajorityVoteRes    = table(c(UCls, MajorityVotedClsPerNeighbor)) - 1
      if(length(which(MajorityVoteRes == max(MajorityVoteRes))) == 1){ # Majority Vote
        MajorityVote       = UCls[which.max(MajorityVoteRes)]
      }else{                                                           # If there is a tie
        ClosestNeighborClass = TrainCls[NearestNeighborIdx][1]
        MajorityVote         = ClosestNeighborClass
      }
      
      ##zudem intepretiert der leser vielleicht The extended neighborhood is denoted as N_k(x) als 
      # for(j in 1:kNN){
      #   
      #   tmpIdx = which(Dist[NearestNeighborIdx[j], ] < MinNgbhRadius)
      #   
      #   ExtendedIdx = union(ExtendedIdx, tmpIdx) #und nicht c()!
      # }
      
      #if(length(which(ClassCount_ExtNgbh == NumMaxCount)) == 1){ # Majority Vote
      #  MajorityVote       = tmpMajorityVote
      #}else{                                                           # If there is a tie
      #  ClosestNeighborClass = TrainCls[NearestNeighborIdx][1]
      #  MajorityVote         = ClosestNeighborClass
      #}
      
      #MajorityVote       = which.max(table(c(UCls, MajorityVotedClsPerNeighbor)) - 1)
      PredictedCls       = c(PredictedCls, MajorityVote)
    }
  }
  
  return(PredictedCls)
}
