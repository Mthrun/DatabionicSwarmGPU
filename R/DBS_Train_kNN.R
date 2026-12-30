DBS_Train_kNN = function(TrainDataOrDistance, TrainCls, VDBS = NULL,
                         DistanceMeasure = "euclidean"){
  # DESCRIPTION
  # Train a DBS model from feature rows or from their pairwise distances. Supply one
  # class label per row. The training graph can be reused for several test sets.
  #
  # INPUT
  # TrainCls plus either training features or a training distance matrix.
  # TrainDataOrDistance  Numeric matrix [1:N,1:d] with N training cases and d features, or a
  #                      symmetric distance matrix [1:N,1:N] in the same row and column
  #                      order. A symmetric square matrix is treated as distances.
  # TrainCls             Numeric vector [1:N] of training class labels in row order. Use
  #                      integer codes such as 1 to k. Prediction requires at least two
  #                      cases per represented class to estimate within-class distances.
  # VDBS                 (Optional) Projection list. NULL (default) computes a new Pswarm
  #                      projection. To reuse a map, supply ProjectedPoints [1:N,1:2] in
  #                      training order and scalar Lines and Columns. Copy these from LC[1]
  #                      and LC[2] of the Pswarm result. LC alone is insufficient.
  # DistanceMeasure      (Optional) Character string passed to BIDistances::DistanceMatrix
  #                      for feature rows. "euclidean" (default) uses straight-line
  #                      distance, "manhattan" sums absolute differences, "maximum" takes
  #                      the largest difference in magnitude, "sqeuclidean" squares
  #                      Euclidean distance and "minkowski" uses exponent 2. Use
  #                      "minkowski_p_3" for exponent 3 or replace 3 by a positive exponent.
  #                      "lorentzian" sums log(1 + absolute difference) via philentropy when
  #                      installed. Other names depend on BIDistances and must yield finite,
  #                      symmetric, nonnegative distances between rows without extra
  #                      arguments. Ignored when computing the graph from supplied
  #                      distances.
  #
  # OUTPUT
  # Named list with the following fields.
  # ProjectedPoints  Numeric matrix [1:N,1:2] of grid positions in training row order, after
  #                  quantization.
  # Lines            Numeric scalar giving the first grid extent.
  # Columns          Numeric scalar giving the second grid extent.
  # TrainData        Numeric matrix [1:N,1:d] or [1:N,1:N], the original training input.
  # TrainCls         Numeric vector [1:N] of training labels.
  # Dist             Numeric matrix [1:N,1:N] of shortest path costs along the weighted
  #                  graph.
  # GOoutput         Numeric 0/1 matrix [1:N,1:N] of toroidal Delaunay adjacencies.
  # UCls             Numeric vector [1:k] of distinct observed labels in ascending order.
  # NCls             Scalar count k of distinct observed classes.
  # Adaptation       Character scalar "Distances". Edge weights are input distances.
  # DistanceMeasure  Character scalar retaining the requested distance method.
  #
  # DETAILS
  # The training step maps the points to a grid, constructs the toroidal Delaunay graph
  # and weights each edge by the distance in the input space. Dist contains shortest
  # path costs. Class labels enter the voting rule at prediction time. Keep the training
  # order fixed when supplying joint distances to DBS_Predict_kNN.
  #
  # Author: Quirin Stier
  
  if((missing(TrainDataOrDistance)) | (missing(TrainCls))){
    stop("Mandatory parameters need to be given: TrainDataOrDistance, TrainCls.")
  }
  
  UCls = sort(unique(TrainCls))
  NCls = length(UCls)
  
  #if(!(all(UCls == (1:NCls)))){
  #  stop("DBS_Train_kNN: TrainCls must be an integer vector defined as consecutive series from 1 to the maximum number of classes without gaps.")
  #}
  N        = dim(TrainDataOrDistance)[1]
  DIM      = dim(TrainDataOrDistance)[2]
  
  NTrainCls = length(TrainCls)
  
  if(N != NTrainCls){
    stop("Vector TrainCls does not have same number of cases than TrainDataOrDistance (dim(x)[1])")
  }
  
  if((N == DIM) & (isSymmetric.matrix(TrainDataOrDistance))){
    print("Assuming a distance matrix is given because input is symmetric square matrix")
    DistMat = TrainDataOrDistance
  }else{
    DistMat = DistanceMatrix(X = TrainDataOrDistance, method = DistanceMeasure)
  }
  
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
    
    VDBS     = Pswarm(DataOrDistance = DistMat, LC = tmpVarLC)
    Lines    = VDBS$LC[1]
    Columns  = VDBS$LC[2]
  }else{
    if(!is.list(VDBS)){
      stop("DBS_Train_kNN: parameter VDBS does not resemble a DatabionicSwarm model as given by method VDBS = Pswarm(Data).")
    }
    if(is.null(VDBS$ProjectedPoints)){
      stop("DBS_Train_kNN: parameter VDBS does not resemble a DatabionicSwarm model as given by method VDBS = Pswarm(Data).")
    }
    if(dim(VDBS$ProjectedPoints)[1] != NTrainCls){
      stop("DBS_Train_kNN: The number of projected points in VDBS$ProjectedPoints does not equal the number of classes.")
    }
    Lines   = VDBS$Lines
    Columns = VDBS$Columns
  }
  
  PP       = ProjectedPoints2Grid(ProjectedPoints = VDBS$ProjectedPoints, Lines = Lines, Columns = Columns)
  
  if(max(PP[,2]) > Lines){
    #print("Triggered part which should not be triggered")
    #print(paste0("Points1=", max(PP[, 2]),"Points2=", max(PP[, 3]), " - LC=", Lines, "-", Columns))
    Lines = ceiling(max(PP[, 2]))
    #print(paste0(c(Lines, Columns)[1], c(Lines, Columns)[2]))
  }
  
  if(max(PP[,3]) > Columns){
    #print("Triggered part which should not be triggered")
    #print(paste0("Points1=", max(PP[, 2]),"Points2=", max(PP[, 3]), " - LC=", Lines, "-", Columns))
    Columns = ceiling(max(PP[, 3]))
    #print(paste0(c(Lines, Columns)[1], c(Lines, Columns)[2]))
  }
  
  # Adjusted distances to account for potentially high-dimensional structures: >>High-dim. distances<< + >>projected distances<<
  GOoutput = Delaunay4Points(Points = PP[,2:3], LC = c(Lines, Columns), IsToroid = TRUE)
  
  Adaptation = "Distances"
  
  # Distance adapted projection distances on Delaunay graph
  if(Adaptation == "Distances"){
    Dist = AdjustDistances(GOoutput = GOoutput, DistMat = DistMat, Adaptation = "Distances")
  }else{
    Dist = AdjustDistances(GOoutput = GOoutput, DistMat = DistMat, Adaptation = "Density", TrainCls = TrainCls)
  }
  
  if(Lines > Columns){
    stop("Lines > Columns is not allowed")
  }
  
  NPP  = dim(PP)[1]
  NGO  = dim(GOoutput)[1]
  NDM1 = dim(Dist)[1]
  NDM2 = dim(Dist)[1]
  
  if((NDM1 != NDM2)){
    stop("Dimensionalities across adjusted distances in training do not match.")
  }
  
  if((N != NTrainCls) | (NPP != NTrainCls) | (NGO != NTrainCls) | (NDM1 != NTrainCls)){
    stop("Dimensionalities across training data do not match.")
  }
  
  # Model definition
  Model = list("ProjectedPoints" = PP[,2:3], "Lines" = Lines, "Columns" = Columns,
               # ModelData = TrainDataOrDistance, ModelCls = TrainCls, ModelFit = PredCls # PredCls auf Model
               "TrainData"       = TrainDataOrDistance, "TrainCls" = TrainCls, "Dist" = Dist,
               "GOoutput"        = GOoutput, "UCls" = UCls, "NCls" = NCls,
               "Adaptation"      = Adaptation,
               "DistanceMeasure" = DistanceMeasure)
  
  return(Model)
}
