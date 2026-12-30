DBS_Predict_kNN_SemiSL = function(TrainData, TrainCls, UnlabeledData, TestData,
                                  DistanceMeasure = "euclidean",
                                  Verbose = 0, Parallel = FALSE){
  # DESCRIPTION
  # Fit two semi-supervised DBS models and predict new cases. Supply labeled training
  # rows, their classes, unlabeled training rows and a separate test matrix.
  #
  # INPUT
  # TrainData        Numeric matrix [1:L,1:d] of at least 50 labeled training cases with d
  #                  features.
  # TrainCls         Numeric vector [1:L] of class labels in training order, at least nine
  #                  cases per class, with no missing values. Use integer codes such as 1 to
  #                  k.
  # UnlabeledData    Numeric matrix [1:U,1:d] of at least two unlabeled training cases. Use
  #                  the same feature order as in TrainData.
  # TestData         Numeric matrix [1:T,1:d] of at least two test rows in training feature
  #                  order.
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
  # Parallel         (Optional) Logical scalar. FALSE (default) votes sequentially. TRUE
  #                  uses a cluster with detectCores() - 1 workers for batches of more than
  #                  20 test rows.
  #
  # OUTPUT
  # Named list with the following fields.
  # PredCls              Numeric vector [1:T] of predicted class labels in TestData order.
  # Model                Selected DBS_Train_kNN_SemiSL list with known and estimated
  #                      training labels.
  # BestkNN              Integer-valued scalar giving the selected neighbor count (3, 5, 7
  #                      or 9).
  # TimeDiff_Training    A difftime value for model fitting and selection.
  # TrainingTimeUnit     Character scalar giving the units of TimeDiff_Training.
  # TimeDiff_Prediction  A difftime value for final prediction.
  # PredictionTimeUnit   Character scalar giving the units of TimeDiff_Prediction.
  #
  # DETAILS
  # Each training group is independently sampled down to 5,000 rows if larger. Each of
  # two projections supplies labels for the unlabeled cases using five labeled graph
  # neighbors.
  #
  # The selection score is agreement on the combined training rows with the known and
  # estimated labels of that model. These rows participate in their own prediction.
  # There is no independent validation fold. Counts of 3, 5, 7 and 9 neighbors are
  # compared. The first maximum wins for both the count and the map. Only the final
  # prediction uses TestData. Above 2,000 test rows avoid a final batch of one row.
  #
  # Author: Quirin Stier
  
  if(missing(TrainData)){
    stop("DBS_Predict_kNN_SemiSL.R: Parameter TrainData is mandatory.")
  }
  
  if(missing(TrainCls)){
    stop("DBS_Predict_kNN_SemiSL.R: Parameter TrainCls is mandatory.")
  }
  
  if(missing(UnlabeledData)){
    stop("DBS_Predict_kNN_SemiSL.R: Parameter UnlabeledData is mandatory.")
  }
  
  if(missing(TestData)){
    stop("DBS_Predict_kNN_SemiSL.R: Parameter TestData is mandatory.")
  }
  
  if(!is.numeric(TrainCls) | !is.vector(TrainCls)){
    stop("DBS_Predict_kNN_SemiSL.R: TrainCls must be numeric vector")
  }
  
  if(any(is.na(TrainCls))){
    stop("DBS_Predict_kNN_SemiSL.R: TrainCls is not allowed to contain any 'NA' values.")
  }
  
  TableCls = table(TrainCls)
  
  if(!all(TableCls > 8)){
    stop("DBS_Predict_kNN_SemiSL.R: TrainCls needs to contain at least 9 members of each class.")
  }
  
  NTrainY = length(TrainCls)
  
  if(NTrainY < 50){
    stop("DBS_Predict_kNN_SemiSL.R: Training Data needs to ecompass at least 50 cases.")
  }
  
  N1 = length(TrainCls)
  N2 = dim(TrainData)[1]
  
  DIM1 = dim(TrainData)[2]
  DIM2 = dim(UnlabeledData)[2]
  DIM3 = dim(TestData)[2]
  
  if(N1 > 5000){
    SampleIdx = sample(x = 1:N1, size = 5000)
    TrainCls  = TrainCls[SampleIdx]
    TrainData = TrainData[SampleIdx, ]
    N1        = length(TrainCls)
    N2        = dim(TrainData)[1]
  }
  
  if(dim(UnlabeledData)[1] > 5000){
    SampleIdx2    = sample(x = 1:dim(UnlabeledData)[1], size = 5000)
    UnlabeledData = UnlabeledData[SampleIdx2, ]
  }
  
  if(N1 != N2){
    stop("DBS_Predict_kNN_SemiSL.R: Number of samples in TrainData and TrainCls need to be equal.")
  }
  
  if(dim(UnlabeledData)[1] < 2){
    stop("DBS_Predict_kNN_SemiSL.R: Semi-supervised learning with less than two unlabeled training cases is irrelevant.")
  }
  
  if(dim(TrainData)[1] < 15){
    stop("DBS_Predict_kNN_SemiSL.R: Learning a DBS model with less than 15 labeled training cases is irrelevant. We recommend to have at least 100 cases. 15 cases are the minimum.")
  }
  
  if((DIM1 != DIM2) | (DIM1 != DIM3)){
    stop("DBS_Predict_kNN_SemiSL.R: Feature dimensions of TrainData, UnlabeledData and TestData need to be equal.")
  }
  
  x1 = Sys.time()
  listBestDBS = list()
  listBestkNN = list()
  listBestQM  = c()
  i = 1
  for(i in 1:2){
    #print(i)
    # Create a model (Training phase)
    Model = DBS_Train_kNN_SemiSL(TrainData = TrainData, TrainCls = TrainCls,
                                 UnlabeledData = UnlabeledData,
                                 DistanceMeasure = DistanceMeasure, Verbose = Verbose)

    EstimatedTrainCls = Model$TrainCls
    
    # Test kNN parameter on nested evaluation
    #AllkNNs  = c(1, 3, 5, 7, 9, 11, 13)
    AllkNNs  = c(3, 5, 7, 9)
    NestedQM = c()
    
    TrainData2 = rbind(TrainData, UnlabeledData)
    
    for(kNN in AllkNNs){
      PredCls_k = DBS_Predict_kNN(TestData = TrainData2, Model = Model, kNN = kNN, Parallel = Parallel)
      tmpQM     = sum(PredCls_k == EstimatedTrainCls)/length(EstimatedTrainCls)
      NestedQM  = c(NestedQM, tmpQM)
    }
    
    # Choose best k
    BestkNN = AllkNNs[which.max(NestedQM)]
    
    listBestDBS[[i]] = Model
    listBestkNN[[i]] = BestkNN
    listBestQM       = c(listBestQM, max(NestedQM))
  }
  
  BestIdx = which.max(listBestQM)
  Model   = listBestDBS[[BestIdx]]
  BestkNN = listBestkNN[[BestIdx]]
  
  y1        = Sys.time()
  TimeDiff1 = y1-x1
  TimeUnit1 = units(TimeDiff1)
  
  # Predict on test set (Testing phase)
  # PredCls = DBS_Test_kNN(TestData = TestData, Model = Model, kNN = BestkNN)
  #PredCls = DBS_Predict_kNN(TestData = TestData, Model = Model, kNN = BestkNN, Heuristic = Heuristic)
  
  NTest = dim(TestData)[1]
  
  x3 = Sys.time()
  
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
  
  y3 = Sys.time()
  TimeDiff3 = y3 - x3
  TimeUnit3 = units(TimeDiff3)
  
  #Acc = sum(PredCls == TestY)/length(TestY)
  
  Output = list("PredCls" = PredCls, "Model" = Model, "BestkNN" = BestkNN,
                "TimeDiff_Training"     = TimeDiff1,
                "TrainingTimeUnit"      = TimeUnit1,
                "TimeDiff_Prediction"   = TimeDiff3,
                "PredictionTimeUnit"    = TimeUnit3)
  
  return(Output)
}
