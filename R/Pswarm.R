Pswarm = function(DataOrDistance, Cls = NULL, LC = NULL, Verbose = 0,
                  PlotIt = FALSE, Debug = FALSE){
  # V = Pswarm(DataOrDistance)
  # DESCRIPTION
  # Project feature rows or a square matrix of pairwise distances to two dimensions with
  # OpenCL. Polar Swarm (Pswarm) represents observations by agents called DataBots. At
  # each radius, the agents search for a weak Nash equilibrium [Thrun/Ultsch, 2021]. For
  # the advantages of polar coordinates see [Thrun, 2018] and [Thrun/Ultsch, 2021].
  #
  # INPUT
  # Supply features or a full distance matrix.
  # DataOrDistance  Numeric matrix [1:N,1:d] with one observation per row, or a full
  #                 distance matrix [1:N,1:N]. Every square input is treated as distances.
  #                 For N = d, compute distances explicitly. Otherwise feature rows use
  #                 Euclidean distances.
  # Cls             (Optional) Numeric vector [1:N] of labels for plot colors only. NULL
  #                 (default) assigns one color to all rows. Use consecutive labels from 1
  #                 to k.
  # LC              (Optional) Numeric vector [1:2] giving c(Lines, Columns). NULL (default)
  #                 calls setGridSize. Choose positive even Lines, Columns divisible by
  #                 four, Lines <= Columns and at least N grid cells.
  # Verbose         (Optional) Integer scalar. 0 (default) suppresses progress output. 1
  #                 prints phase timings. With PlotIt = TRUE, 2 adds a progress bar and 3
  #                 reports iterations. Values above 3 add grid details.
  # PlotIt          (Optional) Logical scalar. FALSE (default) runs the full radius schedule
  #                 in C++. TRUE plots the initial positions and each equilibrium and runs
  #                 the schedule one radius at a time from R.
  # Debug           (Optional) Logical scalar, default FALSE. Passed to the OpenCL routine.
  #                 The current native implementation does not emit extra output for TRUE.
  #
  # OUTPUT
  # Named list with the following fields.
  # ProjectedPoints  Numeric matrix [1:N,1:2] of rounded Cartesian coordinates in input
  #                  order. The first coordinate corresponds to Lines and the second to
  #                  Columns.
  # LC               Numeric vector [1:2] giving c(Lines, Columns) after coordinate
  #                  adjustment.
  # Control          Diagnostic list. CourseOfHappiness contains the initial value and
  #                  subsequent sums for each epoch, concatenated. IterationsPerEpoch is a
  #                  numeric vector [1:m] of iteration counts for m radii.
  #                  HappinessLastEpoch is the last value of CourseOfHappiness.
  #
  # DETAILS
  # The map uses a hexagonal grid with periodic boundaries. Set the R seed before
  # projection to control initialization and sampled jumps. The call changes
  # RcppParallel thread settings. A working OpenCL device and sufficient allocation
  # capacity are required.
  #
  # The plotting route checks convergence after five additional minimum iterations per
  # radius. The projection and subsequent random draws may therefore differ. To display
  # the selected result without recalculation, call plotSwarm on ProjectedPoints.
  #
  # 1st Author: Michael C. Thrun
  # 2nd Author: Quirin Stier
  
  #----------------------------------------------------------------------------#
  # Check if input is correct, otherwise return
  #----------------------------------------------------------------------------#
  T_init_1 = Sys.time()
  # DataOrDistance is numerical matrix
  if(!is.matrix(DataOrDistance) | !is.numeric(DataOrDistance)){
    stop("DataOrDistance is not a numeric matrix.")
  }
  
  # QuadOrHexa is one of "Option1" or "Option2"
  #if(!is.logical(QuadOrHexa)){
  #  stop("QuadOrHexa is not a logical (TRUE/FALSE.")
  #}
  #QuadOrHexa = "Hexa"
  QuadOrHexa = FALSE # == "Hexa"
  
  # LC is NULL or numerical vector of size 2 (if not, set LC = c(NULL,NULL)
  if(!is.null(LC)){
    if(!is.vector(LC) | (length(LC) != 2)){
      stop("LC is not a numeric vector of length 2.")
    }
  }
  
  NCores = defaultNumThreads() - 1
  setThreadOptions(numThreads = NCores)
  
  NumJumps = 4
  Eps = 0.0001
  
  #----------------------------------------------------------------------------#
  # Initialization phase
  #----------------------------------------------------------------------------#
  # Distance matrix of input/data space
  if(dim(DataOrDistance)[1] != dim(DataOrDistance)[2]){
    # Die Prüfung der Größe auf dem RAM wird in der Funktion DistanceMatrix
    # geprüft. Evtl. das allgemein schon gleich am Anfang für alle Fälle machen.
    # Das passiert aktuell auch nicht in PswarmEpochs_OpenCL.cpp oder anderen!
    MyDistanceMatrix = DistanceMatrix(DataOrDistance)
  }else{
    if(Verbose > 0){
      warning("Data matrix is square. Assuming a distance matrix!")
    }
    MyDistanceMatrix = DataOrDistance
  }
  
  NumAllDB = NumCases = dim(MyDistanceMatrix)[1]      # Number of cases/observations/...
  
  #----------------------------------------------------------------------------#
  # Grid size: Columns (x-axis) x Lines (y-axis)
  if(is.null(LC)){                # Global variable: Lines and Columns of grid; LC=[X,Y]
    if(Verbose > 3){
      print("Pswarm.R: Setting grid size")
    }
    LC = setGridSize(InputDistances = MyDistanceMatrix, minp = 0.01, maxp = 0.99, Verbose = Verbose)
  }else{
    if(Verbose > 3){
      print(paste0("Pswarm.R: Grid size is given. L=", LC[1], " C=", LC[2]))
    }
  }
  
  if(is.null(Cls)){
    Cls = rep(1, NumCases)                  # Classes for each case
  }
  
  Lines   = LC[1]             # Lines of grid
  Columns = LC[2]             # Columns of grid
  Rmax    = Lines/2           # Max radius for databots to move
  
  if(Verbose > 3){
    print(paste0("Lines: ", Lines))
    print(paste0("Columns: ", Columns))
    print(paste0("Rmax: ", Rmax))
  }
  
  assertCorrectDataDrivenApproach(Lines, Columns, NumAllDB)
  
  # Y Construct Databionicswarm setting for given data
  # Binary matrix of all free DataBotsPositions(=0), Positions of DataBots will be defined by 1
  V1 = setPolarGrid(Lines = Lines, Columns = Columns, QuadOrHexa = QuadOrHexa, PlotIt = FALSE)
  
  # Polar grid
  GridRadii      = V1$GridRadii               # Radii Matrix of all possible Positions of DataBots in Grid
  GridAngle      = V1$GridAngle               # Angle Matrix of all possible Positions of DataBots in Grid
  AllFreePosR0   = V1$AllallowedDBPosR0       # Radius-Matrix in polar coordinates respecting origin (0,0) of all allowed DataBots Positions in one jump
  AllFreePosPhi0 = V1$AllallowedDBPosPhi0     # Angle-Matrix in polar coordinates respecting origin (0,0) of all allowed DataBots Positions in one jump
  ## Geht schief wenn LC zu klein
  # Linear array index of 2 dimensional field/grid/matrix of possible positions of the databot for initialization
  init = sample(x = Lines * Columns, replace = F, size = NumAllDB) # Get NumCases many random indices
  #InitialLinearIndex
  
  binary      = matrix(0, nrow = Lines, ncol = Columns)    # Get zero filled grid field
  dballind    = which(binary == 0, arr.ind = T)            # Get index of empty fields
  DataBotsPos = dballind[init, ]                           # 
  
  # NOTA BENE
  # Es gibt eine Schablone um die Polarkoordinaten relativ fuer databot zu bestimmen
  # Es gibt eine tatsaechliche Position auf Matrix (Lines x Columns)
  # Dynamische Berechnung von IST Zustand der Databots aus beiden Datenstrukturen!
  
  AllDataBotsPosRe = DataBotsPos[, 1]
  AllDataBotsPosIm = DataBotsPos[, 2]
  
  Origin = which(AllFreePosR0 == 0, arr.ind = T) # PointZero within Polar grid
  
  # Rmin: minimum radius depending on grid size (LC) and p=0.05 (assuming uniform distribution of databots)
  if(QuadOrHexa){ #Bei quadratischen Gitter ist minimaler Radius groesser 3 noetig
    Rmin = setRmin(AllFreePosR0, Lines, Columns, NumAllDB, p = 0.05)
  } else{ # !QuadOrHexa #Rmin=1
    Rmin = setRmin(AllFreePosR0, Lines, Columns, NumAllDB, p = 0.05)
  }
  m                 = (0.5 - 0.05) / (Rmax - Rmin)
  b                 = 0.5 - m * Rmax
  pp                = Rmax:1 * m + b      # Number of bots which are allowed to move simultaneously
  jumpthreshold     = 0
  fokussiertlaufind = 1
  RadiusVector      = seq(from = Rmax, by = -1, to = Rmin)
  NumEpochs         = length(RadiusVector)
  
  if(NumEpochs > 35){
    tmpVar       = c(RadiusVector[1], RadiusVector[seq(1, NumEpochs, 2)], RadiusVector[NumEpochs])
    RadiusVector = sort(unique(tmpVar), decreasing = TRUE)
    pp           = c(pp[seq(1, NumEpochs, 2)], pp[NumEpochs])
  }
  
  Stress            = Inf
  alpha             = Rmax * 0.01
  
  #----------------------------------------------------------------------------#
  # End initialization phase
  #----------------------------------------------------------------------------#
  # Possible positions around a databot depending on radius range
  JumpsPerRadius = lapply(RadiusVector, function(Radius, AllPos, alpha, Lines){
    # For one Radius, return the complex line and column shifts in the
    # AllPos radius table. The native search ignores alpha and centers on Lines/2.
    findPossiblePositionsCsingle(AllPos, Radius, alpha, Lines)
  }, AllFreePosR0, alpha, Lines)
  
  NumFreeShape1      = dim(AllFreePosR0)[1]
  AllallowedDBPosR0  = as.vector(AllFreePosR0)
  
  # Distance Matrix of output/projection
  #OutputDistance = DistancedToroid_OpenCL(AllDataBotsPosRe, AllDataBotsPosIm,
  #                                        AllallowedDBPosR0, NumFreeShape1, Lines, Columns,
  #                                        as.vector(Origin)[1], as.vector(Origin)[2])
  OutputDistance = rcppPar_DistanceToroid(AllDataBotsPosX = AllDataBotsPosRe,
                                          AllDataBotsPosY = AllDataBotsPosIm,
                                          AllallowedDBPosR0 = AllFreePosR0,
                                          Lines = Lines, Columns = Columns, Nullpunkt = as.vector(Origin))
  
  # Happiness measure
  # NbghFUN = 1 - OutputDistance ^ 2 / (pi * Rmax ^ 2)
  # all(1 - OutputDistance ^ 2 / (pi * Rmax ^ 2) == 1 - ((OutputDistance ^ 2) / (pi * Rmax ^ 2)))
  NbghFUN   = 1 - ((OutputDistance^2)/(pi * Rmax ^ 2))
  NbghFUN[NbghFUN < 0] = 0
  N         = sum(NbghFUN)
  Happiness = sum(NbghFUN * MyDistanceMatrix) / N
  
  T_init_2 = Sys.time()
  
  if(Verbose >= 1){
    t_diff_1 = T_init_2 - T_init_1
    print(paste0("Initialization phase successful (Time: ", round(t_diff_1, 2), " ", units(t_diff_1), ")."))
    print("Starting swarm game ...")
    print("Pswarm: Call to PswarmEpochsGPU.R")
  }
  
  # Safeguard for VRAM overflow => leads to buffer errors
  SizeOfDistMat   = (NumAllDB**2)*32       # in float
  SizeOfDataBots  = 5*2*NumAllDB*16        # in short int
  SizeOfHappiness = NumAllDB*32            # in float
  SizeOfJumps     = NumAllDB*16            # in short int
  SizeOfPositions = NumFreeShape1**2*16    # in short int
  SizeOnGPU       = SizeOfDistMat + SizeOfDataBots + SizeOfHappiness + SizeOfJumps + SizeOfPositions
  V               = GetGPUInfo()
  
  if(SizeOnGPU > V$MaxMemoryAllocSize){
    stop("Demanded computation not feasible on GPU due to VRAM overflow. Required memory size is larger than the available physical memory size.")
  }
  
  T_DBS_1 = Sys.time()
  
  if(isTRUE(PlotIt)){
    tmpResPar = PswarmEpochsGPU(AllDataBotsPosRe, AllDataBotsPosIm, MyDistanceMatrix, AllallowedDBPosR0,
                                GridRadii, GridAngle, JumpsPerRadius, NumFreeShape1,
                                NumJumps, NumAllDB, Lines, Columns, Origin, Happiness,
                                QuadOrHexa, RadiusVector, Rmin, Rmax,
                                Cls, Debug, pp, PlotIt = PlotIt, Verbose = Verbose, Eps = Eps)
  }else{
    tmpResPar = PswarmEpochsGPU_fast(AllDataBotsPosRe, AllDataBotsPosIm, MyDistanceMatrix, AllallowedDBPosR0,
                                     GridRadii, GridAngle, JumpsPerRadius, NumFreeShape1,
                                     NumJumps, NumAllDB, Lines, Columns, Origin, Happiness,
                                     RadiusVector, Debug, pp, Eps = Eps)
  }
  
  AllDataBotsPosRe  = tmpResPar$AllDataBotsPosRe
  AllDataBotsPosIm  = tmpResPar$AllDataBotsPosIm
  CourseOfHappiness = tmpResPar$CourseOfHappiness
  RadiusPerEpoch    = tmpResPar$RadiusPerEpoch
  
  # Annomalies:
  # Zero indices are not allowed!
  # Indices larger than LC are not allowed
  # Take care of zeros
  ShiftReIdx = which(AllDataBotsPosRe == 0)
  ShiftImIdx = which(AllDataBotsPosIm == 0)
  if(length(ShiftReIdx) > 0){
    AllDataBotsPosRe[ShiftReIdx] = Lines
  }
  if(length(ShiftImIdx) > 0){
    AllDataBotsPosIm[ShiftImIdx] = Columns
  }
  # Take care of indices larger than LC
  ShiftReIdx = which(AllDataBotsPosRe > Lines)
  ShiftImIdx = which(AllDataBotsPosIm > Columns)
  if(length(ShiftReIdx) > 0){
    AllDataBotsPosRe[ShiftReIdx] = AllDataBotsPosRe[ShiftReIdx] - Lines
  }
  if(length(ShiftImIdx) > 0){
    AllDataBotsPosIm[ShiftImIdx] = AllDataBotsPosIm[ShiftImIdx] - Columns
  }
  
  T_DBS_2 = Sys.time()
  
  if(Verbose >= 1){
    t_diff_2 = T_DBS_2 - T_DBS_1
    print(paste0("Swarm computation ended (Time: ", round(t_diff_2, 2), " ", units(t_diff_2), ")."))
    print("Adjusting ...")
  }
  
  #----------------------------------------------------------------------------#
  # End of simulated annealing scheme
  #----------------------------------------------------------------------------#
  bmu = getCartesianCoordinates(DataBotsPosRe = AllDataBotsPosRe,
                                DataBotsPosIm = AllDataBotsPosIm,
                                GridRadius    = GridRadii,
                                GridAngle     = GridAngle,
                                QuadOrHexa    = QuadOrHexa)
  ShiftReIdx = which(bmu[,1] == 0)
  ShiftImIdx = which(bmu[,2] == 0)
  
  if(length(ShiftReIdx) > 0){
    bmu[ShiftReIdx, 1] = Lines # Columns
  }
  if(length(ShiftImIdx) > 0){
    bmu[ShiftImIdx, 2] = Columns # Lines
  }
  
  #print(paste0("max(bmu[,1])=", max(bmu[,1]), "Lines=", Lines, "max(bmu[,2])=", max(bmu[,2]), "Columns=", Columns))
  
  #----------------------------------------------------------------------------#
  # Possible Minor Rounding error
  if(max(bmu[,1])>Lines){
    Lines = ceiling(max(bmu[,1]))
  }
  if(max(bmu[,2])>Columns){
    Columns = ceiling(max(bmu[,2]))
  }
  
  #print(paste0("max(bmu[,1])=", max(bmu[,1]), "Lines=", Lines, "max(bmu[,2])=", max(bmu[,2]), "Columns=", Columns))
  
  #----------------------------------------------------------------------------#
  return(list("ProjectedPoints" = round(bmu, 0),
              "LC"              = c(Lines, Columns),
              "Control"         = list("CourseOfHappiness"  = CourseOfHappiness,
                                       "IterationsPerEpoch" = RadiusPerEpoch,
                                       "HappinessLastEpoch" = CourseOfHappiness[length(CourseOfHappiness)])))
}
