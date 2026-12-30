DBS_Train_kNN_SemiSL = function(TrainData, TrainCls, UnlabeledData,
                                VDBS = NULL, DistanceMeasure = "euclidean",
                                Verbose = 0){
  # DESCRIPTION
  # Train a semi-supervised DBS model from labeled and unlabeled feature rows. Supply
  # both groups and the labels of the first group.
  #
  # INPUT
  # TrainData        Numeric matrix [1:L,1:d] of labeled training cases, one case per row
  #                  and one feature per column. At least five labeled cases are required
  #                  for the five-neighbor vote.
  # TrainCls         Numeric vector [1:L] of known class labels in TrainData order. Use
  #                  integer codes such as 1 to k and no missing labels.
  # UnlabeledData    Numeric matrix [1:U,1:d] of at least two unlabeled training cases. Use
  #                  the same feature order as in TrainData.
  # VDBS             (Optional) Keep NULL (default) to project the combined data. The
  #                  argument is intended for a Pswarm projection list. In this version a
  #                  supplied list is checked against only the labeled row count and does
  #                  not initialize Lines or Columns. Reuse is unavailable.
  # DistanceMeasure  (Optional) Character string passed to BIDistances::DistanceMatrix for
  #                  feature rows. "euclidean" (default) uses straight-line distance,
  #                  "manhattan" sums absolute differences, "maximum" takes the largest
  #                  difference in magnitude, "sqeuclidean" squares Euclidean distance and
  #                  "minkowski" uses exponent 2. Use "minkowski_p_3" for exponent 3 or
  #                  replace 3 by a positive exponent. "lorentzian" sums log(1 + absolute
  #                  difference) via philentropy when installed. Other names depend on
  #                  BIDistances and must yield finite, symmetric, nonnegative distances
  #                  between rows without extra arguments.
  # Verbose          (Optional) Integer scalar. 0 (default) suppresses progress messages
  #                  from Pswarm. Values of 1 or more request timing, values above 3 add
  #                  grid details. The grid dimensions are printed even at 0.
  #
  # OUTPUT
  # Named list with the following fields.
  # ProjectedPoints  Numeric matrix [1:N,1:2] of grid positions in training row order, after
  #                  quantization.
  # Lines            Numeric scalar giving the first grid extent.
  # Columns          Numeric scalar giving the second grid extent.
  # TrainData        Numeric feature matrix [1:N,1:d] with labeled rows first and unlabeled
  #                  rows last, N = L + U.
  # TrainCls         Numeric vector [1:N] with the L supplied labels followed by U estimated
  #                  labels.
  # Dist             Numeric matrix [1:N,1:N] of shortest path costs along the weighted
  #                  graph.
  # GOoutput         Numeric 0/1 matrix [1:N,1:N] of toroidal Delaunay adjacencies.
  # UCls             Numeric vector [1:k] of distinct observed labels in ascending order.
  # NCls             Scalar count k of distinct observed classes.
  # DistanceMeasure  Character scalar retaining the requested distance method.
  # Model            Character scalar "Semi-supervised kNN".
  #
  # DETAILS
  # The graph contains all N = L + U training cases. Each unlabeled row receives the
  # most frequent label among the five nearest labeled rows by graph distance. Ties
  # favor the smallest tied class label. The original L labels remain fixed. Use
  # DBS_Predict_kNN with the resulting model for new cases.
  #
  # Author: Quirin Stier
  
  UCls = sort(unique(TrainCls))
  NCls = length(UCls)
  
  #if(!(all(UCls == (1:NCls)))){
  #  stop("DBS_Train_kNN: TrainCls must be an integer vector defined as consecutive series from 1 to the maximum number of classes without gaps.")
  #}
  
  N        = dim(TrainData)[1]
  DIM      = dim(TrainData)[2]
  AllData  = rbind(TrainData, UnlabeledData)
  DistMat  = DistanceMatrix(AllData, method = DistanceMeasure)
  
  if(is.null(VDBS)){
    
    tmpVarLC = setGridSize(InputDistances = DistMat)
    
    if(tmpVarLC[1] > tmpVarLC[2]){
      tmpVarLC[1] = tmpVarLC[2] - 2
    }
    
    if((tmpVarLC[1] %% 2) != 0){
      tmpVarLC[1] = tmpVarLC[1] + 1
    }
    if((tmpVarLC[2] %% 4) != 0){
      tmpVari = 0
      for(i in 1:3){
        if(((tmpVarLC[2] + i) %% 4) == 0){
          tmpVari = i
        }
      }
      tmpVarLC[2] = tmpVarLC[2] + tmpVari
    }
    
    print(paste0("SemiSL: L=", tmpVarLC[1], " C=", tmpVarLC[2]))
    
    VDBS     = Pswarm(DataOrDistance = DistMat, LC = tmpVarLC, Verbose = Verbose)
    Lines    = VDBS$LC[1]
    Columns  = VDBS$LC[2]
  }else{
    if(!is.list(VDBS)){
      stop("DBS_Train_kNN: parameter VDBS does not resemble a DatabionicSwarm model as given by method VDBS = Pswarm(Data).")
    }
    if(is.null(VDBS$ProjectedPoints)){
      stop("DBS_Train_kNN: parameter VDBS does not resemble a DatabionicSwarm model as given by method VDBS = Pswarm(Data).")
    }
    if(dim(VDBS$ProjectedPoints)[1] != length(TrainCls)){
      stop("DBS_Train_kNN: The number of projected points in VDBS$ProjectedPoints does not equal the number of classes.")
    }
  }
  
  PP       = ProjectedPoints2Grid(ProjectedPoints = VDBS$ProjectedPoints, Lines = Lines, Columns = Columns)
  
  if(max(PP[,2]) > Lines){
    #print("Triggered part which should not be triggered")
    #print(paste0("Points1=", max(PP[, 2]),"Points2=", max(PP[, 3]), " - LC=", LC[1], LC[2]))
    Lines = ceiling(max(PP[, 2]))
  }
  
  if(max(PP[,3]) > Columns){
    #print("Triggered part which should not be triggered")
    #print(paste0("Points1=", max(PP[, 2]),"Points2=", max(PP[, 3]), " - LC=", LC[1], LC[2]))
    Columns = ceiling(max(PP[, 3]))
  }
  
  Adaptation = "Distances"
  
  # Adjusted distances for high-dimensional data (Wedding: High-dim. distances + projected distances)
  GOoutput = Delaunay4Points(Points = PP[,2:3], LC = c(Lines, Columns), IsToroid = TRUE)
  # Distance adapted projection distances on Delaunay graph
  if(Adaptation == "Distances"){
    Dist = AdjustDistances(GOoutput = GOoutput, DistMat = DistMat, Adaptation = "Distances")
  }else{
    Dist = AdjustDistances(GOoutput = GOoutput, DistMat = DistMat, Adaptation = "Density", TrainCls = TrainCls)
  }
  
  N1    = dim(TrainData)[1]
  N2    = dim(UnlabeledData)[1]
  Dist1 = Dist[1:N1, 1:N1]
  Dist2 = Dist[(N1+1):(N1+N2), 1:N1]
  
  LabelledIdx   = 1:N1
  UnlabelledIdx = (N1+1):(N1+N2)
  
  tmpVar1 = Dist[UnlabelledIdx, LabelledIdx]                            # Distance Matrix Datapoints Unlabeled ~ Labeled 
  tmpVar2 = t(apply(tmpVar1, 1, order))[,1:5]                           # 5 nearest neighbor => class assignment of unlabeled datapoints
  tmpVar3 = matrix(TrainCls[tmpVar2], nrow = dim(tmpVar1)[1], ncol = 5) # Class of 5 neareast neighbor for all unlabeled points
  
  tmpCls = apply(tmpVar3, 1, function(x, UCls){
    # Return the modal class of five labels x, using sorted UCls for ties.
    UCls[which.max(table(c(x, UCls)))[1]]
  }, UCls)
  
  Cls = c(TrainCls, tmpCls)
  
  # Model definition
  Model = list("ProjectedPoints" = PP[,2:3], "Lines" = Lines, "Columns" = Columns,
               "TrainData" = AllData, "TrainCls" = Cls, "Dist" = Dist,
               "GOoutput" = GOoutput, "UCls" = UCls, "NCls" = NCls,
               "DistanceMeasure" = DistanceMeasure, "Model" = "Semi-supervised kNN")
  
  return(Model)
}
