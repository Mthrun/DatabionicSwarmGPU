DBS_Predict_AdaptedkNN = function(TrainData = NULL, TrainCls, TestData = NULL,
                                  TrainAndTestDistance = NULL,
                                  DistanceMeasure = "euclidean", Parallel = FALSE){
  # DESCRIPTION
  # Train and adapt a supervised DBS model on one internal validation split, then
  # classify test cases. Supply TrainCls and TestData together with either TrainData or
  # TrainAndTestDistance.
  #
  # INPUT
  # TrainCls and TestData plus either TrainData or TrainAndTestDistance.
  # TrainData             Required for feature input. Numeric matrix [1:N,1:d] of training
  #                       cases without missing values. A numeric vector is converted to one
  #                       column. NULL (default) requires joint distances.
  # TrainCls              Numeric vector [1:N] of training class labels in row order. Use at
  #                       least 50 cases, at least 10 per class and no missing labels.
  #                       Integer codes such as 1 to k identify the classes.
  # TestData              Required for both routes in this version. Numeric matrix [1:T,1:d]
  #                       with test cases in output order. For joint distances the code
  #                       still reads its row count. The default NULL does not supply that
  #                       count.
  # TrainAndTestDistance  Required if TrainData is NULL. A symmetric numeric matrix
  #                       [1:(N+T),1:(N+T)] without missing entries, training cases first on
  #                       both axes. It overrides TrainData. NULL (default) uses features.
  #                       Supply at least two test rows on the distance route.
  # DistanceMeasure       (Optional) Character string passed to BIDistances::DistanceMatrix
  #                       for feature rows. "euclidean" (default) uses straight-line
  #                       distance, "manhattan" sums absolute differences, "maximum" takes
  #                       the largest difference in magnitude, "sqeuclidean" squares
  #                       Euclidean distance and "minkowski" uses exponent 2. Use
  #                       "minkowski_p_3" for exponent 3 or replace 3 by a positive
  #                       exponent. "lorentzian" sums log(1 + absolute difference) via
  #                       philentropy when installed. Other names depend on BIDistances and
  #                       must yield finite, symmetric, nonnegative distances between rows
  #                       without extra arguments. Precomputed distances take precedence.
  # Parallel              (Optional) Logical scalar. FALSE (default) votes sequentially.
  #                       TRUE uses a cluster with detectCores() - 1 workers for batches of
  #                       more than 20 test rows.
  #
  # OUTPUT
  # Named list with the following fields.
  # PredCls              Numeric vector [1:T] of predicted class labels in TestData order.
  # Model                List returned by DBS_Train_kNN for the selected inner training
  #                      subset. It excludes the validation rows.
  # BestkNN              Integer-valued scalar giving the selected neighbor count (3, 5, 7
  #                      or 9).
  # TimeDiff_Training    A difftime value for model fitting and selection.
  # TrainingTimeUnit     Character scalar giving the units of TimeDiff_Training.
  # TimeDiff_Prediction  A difftime value for final prediction.
  # PredictionTimeUnit   Character scalar giving the units of TimeDiff_Prediction.
  #
  # DETAILS
  # On the feature route, a random sample of 5,000 training rows is taken when N exceeds
  # 5,000. The distance route uses the supplied training block. The local splitQuoted
  # function reserves about 20 percent of each class for validation. Both candidate
  # maps use the same split.
  #
  # For each map, compare validation accuracy at 3, 5, 7 and 9 neighbors. Choose the
  # largest count whose accuracy differs from the maximum by strictly less than 0.005.
  # Compare maps by their maximum accuracy and retain the second map in a tie.
  # Prediction uses that fitted subset directly.
  #
  # Feature prediction duplicates a single test row and retains the first result. Above
  # 2,000 test cases, batches contain up to 2,000 rows. Avoid a final batch of one row.
  # Set the R seed before the call to repeat the sampling.
  #
  # Author: Quirin Stier
  
  FixK = 0
  Adaptation = "Distances"
  
  if((missing(TrainData) & missing(TrainAndTestDistance)) | (missing(TestData) & missing(TrainAndTestDistance))){
    stop("DBS_Predict_AdaptedkNN.R: Mandatory parameters need to be given. Either pass training data as 'TrainCls' and 'TestData' or combined as distance matrix within 'TrainAndTestDistance.'")
  }
  
  if((is.null(TrainData) | is.null(TestData)) & is.null(TrainAndTestDistance)){
    stop("DBS_Predict_AdaptedkNN.R: Either pass both TrainData and TestData or the distance matrix TrainAndTestDistance encompassing both.")
  }
  
  if(!is.numeric(TrainCls) | !is.vector(TrainCls)){
    stop("DBS_Predict_AdaptedkNN.R: TrainCls must be numeric vector")
  }
  
  if(any(is.na(TrainCls))){
    stop("DBS_Predict_AdaptedkNN.R: TrainCls is not allowed to contain any 'NA' values.")
  }
  
  TableCls = table(TrainCls)
  
  if(!all(TableCls > 9)){
    stop("DBS_Predict_AdaptedkNN.R: TrainCls needs to contain at least 10 members of each class.")
  }
  
  NTrainY = length(TrainCls)
  
  if(NTrainY < 50){
    stop("DBS_Predict_AdaptedkNN.R: Training Data needs to ecompass at least 50 cases.")
  }
  
  # If input too large, then break it down
  # That ultimately means breaking down the training data
  # And that leads to overwriting of TrainData for later use
  # so that new data can be classified => rbind(TrainData, TestData) later ...
  
  #Internal Test Data:
  #DistanceMatrix=DatabionicSwarmGPU::DistanceMatrix
  #TrainData = EngyTime$Data
  #TrainCls  = EngyTime$Cls
  #TestData  = EngyTime$Data
  
  Debug = FALSE
  DistInfoGiven = FALSE
  
  if(!is.null(TrainAndTestDistance)){
    if(dim(TrainAndTestDistance)[1] != dim(TrainAndTestDistance)[2]){
      stop("Parameter TrainAndTestDistance is not square.")
    }
    if(!isSymmetric.matrix(TrainAndTestDistance)){
      stop("Parameter TrainAndTestDistance is not symmetric.")
    }
    
    if(any(is.na(TrainAndTestDistance))){
      stop("DBS_Predict_AdaptedkNN.R: TrainAndTestDistance is not allowed to contain any 'NA' values.")
    }
    
    DistInfoGiven       = TRUE
    NTrainTest          = dim(TrainAndTestDistance)[1]
    TrainDistanceMatrix = TrainAndTestDistance[1:NTrainY, 1:NTrainY]
    
    # Internal evaluation of parameter k for k Nearest Neighbor (kNN)
    VSQ2                  = splitQuoted(Cls = TrainCls, Data = TrainDistanceMatrix, Percentage = 80)
    TrainIdx              = VSQ2$TrainInd
    TrainData2            = TrainDistanceMatrix[TrainIdx, TrainIdx]
    TrainMSIdx            = c(TrainIdx, VSQ2$TestInd)
    TrainDistance2        = TrainDistanceMatrix[TrainMSIdx, TrainMSIdx]
    TrainAndTestIdx       = c(TrainIdx, (NTrainY + 1):NTrainTest)
    TrainAndTestDistance3 = TrainAndTestDistance[TrainAndTestIdx, TrainAndTestIdx]
    TrainCls2             = VSQ2$TrainCls
    TestY2                = VSQ2$TestCls
    
    if(dim(TrainDistance2)[1] != dim(TrainDistance2)[2]){
      stop("Error! TrainDistance2 dimensionality.") # squared matrix
    }
    
  }else{
    
    if(!is.numeric(TrainData) | (!is.vector(TrainData) & !is.matrix(TrainData))){
      stop("DBS_Predict_AdaptedkNN.R: TrainData must be numeric vector or matrix.")
    }
    if(any(is.na(TrainData))){
      stop("DBS_Predict_AdaptedkNN.R: TrainData is not allowed to contain any 'NA' values.")
    }
    if(is.vector(TrainData)){
      TrainData = as.matrix(TrainData)
    }
    
    NTrainX   = dim(TrainData)[1]
    DIMTrainX = dim(TrainData)[2]
    DIMTestX  = dim(TestData)[2]
    
    if(NTrainX < 50){
      stop("DBS_Predict_AdaptedkNN.R: Training Data needs to ecompass at least 50 cases.")
    }
    
    if(DIMTrainX != DIMTestX){
      stop("Training and test data need to have the same number of features.")
    }
    if(NTrainX != NTrainY){
      stop("Training data and classification need to have the same number of samples.")
    }
    
    #if(NTrainX > 4999){
    if(NTrainX > 5000){
      
      SampleIdx = sample(x = 1:NTrainX, size = 5000)
      TrainCls  = TrainCls[SampleIdx]
      TrainData = TrainData[SampleIdx, ]
      
      # Not useful for very large dimensions such as TCGA with ~20k features
      # if(NTrainX > 20000){
      #   BigDataSampleIdx = sample(x = 1:NTrainX, size = 20000)
      #   TrainCls         = TrainCls[BigDataSampleIdx]
      #   TrainData        = TrainData[BigDataSampleIdx, ]
      #   kMeansPar_k      = 5000
      # }else{
      #   kMeansPar_k      = 4000
      # }
      # 
      # VKC              = kmeansClustering(DataOrDistances = TrainData, ClusterNo = kMeansPar_k)
      # Centroids0       = VKC$Centroids
      # tmpRes           = apply(Centroids0, 1, function(x) all(!is.na(x)))
      # Centroids        = Centroids0[which(tmpRes == TRUE),]
      # tmpDM            = as.matrix(parallelDist::parallelDist(x = rbind(Centroids, TrainData)))
      # DMOperation      = tmpDM[1:dim(Centroids)[1], (dim(Centroids)[1]+1):dim(tmpDM)[2]]
      # NewDataIdx       = apply(DMOperation, 1, function(x) which.min(x)[1])
      # TrainCls         = TrainCls[NewDataIdx]
      # TrainData        = Centroids
    }
    
    # Internal evaluation of parameter k for k Nearest Neighbor (kNN)
    VSQ2       = splitQuoted(Cls = TrainCls, Data = TrainData, Percentage = 80)
    TrainData2 = VSQ2$TrainData
    TestData2  = VSQ2$TestData
    TrainCls2  = VSQ2$TrainCls
    TestY2     = VSQ2$TestCls
  }
  
  x1 = Sys.time()
  
  listBestDBS = list()
  listBestkNN = list()
  listBestQM  = c()
  
  for(i in 1:2){
    # Create a model (Training phase)
    Model = DBS_Train_kNN(TrainDataOrDistance = TrainData2, TrainCls = TrainCls2,
                          VDBS = NULL, DistanceMeasure = DistanceMeasure)
    
    # Test kNN parameter on nested evaluation
    
    #AllkNNs  = c(3, 5, 7, 9, 11, 13)
    #AllkNNs  = c(3, 5, 7, 9, 11, 13, 15, 17, 19, 21)
    if(FixK == 0){ # Selection of kNN
      # Kein 1-NN erlauben, da es nicht generalisiert und grundsätzlich overfitted!
      #AllkNNs  = c(3, 5, 7, 9)
      AllkNNs  = c(3, 5, 7, 9)
      #AllkNNs  = c(5, 7, 9) # Vielleicht kategorisch 1 und 3 ausschließen?
    }else{ # Fixed parameter k: one k - no selection
      AllkNNs = FixK
    }
    
    #AllkNNs  = c(7, 9)
    NestedQM = c()
    
    for(kNN in AllkNNs){
      
      if(isTRUE(DistInfoGiven)){
        VX = DBS_Predict_kNN(TrainAndTestDistance = TrainDistance2, Model = Model, kNN = kNN, Parallel = Parallel)
      }else{
        VX = DBS_Predict_kNN(TestData = TestData2, Model = Model, kNN = kNN, Parallel = Parallel)
      }
      
      tmpQM = sum(VX == TestY2)/length(TestY2)
      NestedQM = c(NestedQM, tmpQM)
    }
    
    # Choose best k
    #BestkNN = AllkNNs[which.max(NestedQM)] # Choose first k with max value
    BestkNN = AllkNNs[tail(which(abs(NestedQM - max(NestedQM)) < 0.005), 1)] # Choose largest k with close to max value: Error < 0.5%
    
    listBestDBS[[i]] = Model
    listBestkNN[[i]] = BestkNN
    listBestQM       = c(listBestQM, max(NestedQM))
  }
  
  #BestIdx = which.max(listBestQM) # Choose max, in order of appearance
  BestIdx = tail(which(listBestQM == max(listBestQM)), 1) # Choose max with higest neighbor count
  Model   = listBestDBS[[BestIdx]]
  BestkNN = listBestkNN[[BestIdx]]
  
  y1 = Sys.time()
  TimeDiff1 = y1-x1
  TimeUnit1 = units(TimeDiff1)
  
  # Predict on test set (Testing phase)
  #PredCls = DBS_Test_kNN(TestData = TestData, Model = Model, kNN = BestkNN)
  
  NTest = dim(TestData)[1]
  
  if(NTest == 1){
    TestData = rbind(TestData, TestData)
  }
  
  x3 = Sys.time()
  if(isTRUE(DistInfoGiven)){
    PredCls = DBS_Predict_kNN(TrainAndTestDistance = TrainAndTestDistance3, Model = Model, kNN = BestkNN, Parallel = Parallel)
  }else{
    # Too big for RAM!!!
    # => Estimate RAM (or put parameter) and compute rule ...
    # TODO
    if(NTest > 2000){
      
      PredCls = c()
      
      NumIter = ceiling(NTest/2000)
      for(i in 1:NumIter){
        if(i < NumIter){
          tmpVar  = DBS_Predict_kNN(TestData = TestData[((i-1) * 2000 + 1):(i*2000), ], Model = Model, kNN = BestkNN, Parallel = Parallel)
          PredCls = c(PredCls, tmpVar)
        }else{
          tmpVar  = DBS_Predict_kNN(TestData = TestData[((i-1) * 2000 + 1):NTest, ], Model = Model, kNN = BestkNN, Parallel = Parallel)
          PredCls = c(PredCls, tmpVar)
        }
      }
      
    }else{
      PredCls = DBS_Predict_kNN(TestData = TestData, Model = Model, kNN = BestkNN, Parallel = Parallel)
    }
  }
  y3 = Sys.time()
  
  TimeDiff3 = y3-x3
  TimeUnit3 = units(TimeDiff3)
  
  if(NTest == 1){
    PredCls = PredCls[1]
  }
  
  #Acc = sum(PredCls == TestCls)/length(TestCls)
  
  Output = list("PredCls" = PredCls, "Model" = Model, "BestkNN" = BestkNN,
                "TimeDiff_Training"    = TimeDiff1,
                "TrainingTimeUnit"     = TimeUnit1,
                "TimeDiff_Prediction"  = TimeDiff3,
                "PredictionTimeUnit"   = TimeUnit3)
  
  return(Output)
}
