PswarmEpochsGPU = function(AllDataBotsPosRe, AllDataBotsPosIm, MyDistanceMatrix, AllallowedDBPosR0,
                           GridRadii, GridAngle, JumpsPerRadius, NumFreeShape1,
                           NumJumps, NumAllDB, Lines, Columns, Origin, Happiness,
                           QuadOrHexa, RadiusVector, Rmin, Rmax,
                           Cls, Debug, pp, PlotIt = FALSE, Verbose = 0, Eps = 0.0001){
  # DESCRIPTION
  # Run the OpenCL annealing schedule one radius at a time and optionally display each
  # configuration.
  #
  # INPUT
  # AllDataBotsPosRe   Numeric vector [1:N] of initial one-based line indices.
  # AllDataBotsPosIm   Numeric vector [1:N] of initial one-based column indices.
  # MyDistanceMatrix   Numeric matrix [1:N,1:N] of input distances in DataBot order.
  # AllallowedDBPosR0  Numeric radius lookup table flattened in column order, length
  #                    NumFreeShape1 squared.
  # GridRadii          Numeric matrix [1:Lines,1:Columns] of polar radii.
  # GridAngle          Numeric matrix [1:Lines,1:Columns] of angles in degrees.
  # JumpsPerRadius     List [1:m] of complex offset vectors. Real and imaginary parts are
  #                    line and column shifts for each radius.
  # NumFreeShape1      Integer side length of the square lookup table, normally Columns + 1.
  # NumJumps           Positive integer number of proposals per agent (four in Pswarm).
  # NumAllDB           Positive integer N, the number of DataBots.
  # Lines              Positive even integer giving the first grid extent.
  # Columns            Positive integer giving the second extent, at least Lines and
  #                    divisible by four for the hexagonal grid.
  # Origin             Two one-based integer indices of the zero radius in the lookup table.
  # Happiness          Numeric scalar baseline computed on the initial configuration.
  # QuadOrHexa         Required logical flag. TRUE for a square grid, FALSE for a hexagonal
  #                    grid.
  # RadiusVector       Numeric vector [1:m] of positive radii in execution order.
  # Rmin               Numeric lower radius bound for the schedule, retained for
  #                    diagnostics.
  # Rmax               Numeric upper radius bound, normally Lines/2. RadiusVector controls
  #                    the actual schedule.
  # Cls                Numeric labels [1:N] in DataBot order for plot colors.
  # Debug              Required logical flag passed to the native routine, currently unused.
  # pp                 Numeric vector with at least m movement fractions in (0,1], one per
  #                    active radius. Each selected count must fit the corresponding pool of
  #                    offsets.
  # PlotIt             (Optional) Logical scalar. TRUE draws the initialization and each
  #                    epoch. FALSE (default) skips plotting.
  # Verbose            (Optional) Integer scalar. 0 (default) is quiet, 1 prints status, 2
  #                    adds a progress bar and 3 adds per-epoch information.
  # Eps                (Optional) Numeric tolerance, default 0.0001. The native epoch
  #                    currently uses its own fixed threshold 0.00001.
  #
  # OUTPUT
  # Named list with the following fields.
  # AllDataBotsPosRe   Numeric vector [1:N] of final line indices.
  # AllDataBotsPosIm   Numeric vector [1:N] of final column indices.
  # CourseOfHappiness  Numeric trace across m epochs with one initial entry plus one sum per
  #                    iteration in each epoch.
  # RadiusPerEpoch     Numeric vector [1:m] of iteration counts, exposed as
  #                    Control$IterationsPerEpoch by Pswarm.
  #
  # DETAILS
  # Checks the stopping criterion after ceiling(1/pp[i]) + 5 iterations. The fast route
  # omits the five additional iterations.

  
  if(Verbose > 0){
    print("PswarmEpochsGPU.R: Beginning the computations!")
  }
  
  DataDists          = as.vector(MyDistanceMatrix)
  DataBotsPos        = c(rep(AllDataBotsPosRe, NumJumps + 1), rep(AllDataBotsPosIm, NumJumps + 1))
  DataBotsPos        = c(DataBotsPos, rep(0, NumAllDB))
  #IndPossibleDBPosRe = Re(IndPossibleDBPosR)
  #IndPossibleDBPosIm = Im(IndPossibleDBPosR)
  
  IdxRe1 = (NumJumps * NumAllDB) + 1
  IdxRe2 = ((NumJumps + 1) * NumAllDB)
  IdxIm1 = (NumJumps * NumAllDB) + 1 + (NumJumps + 1) * NumAllDB
  IdxIm2 = ((NumJumps + 1) * NumAllDB) + (NumJumps + 1) * NumAllDB
  
  if(PlotIt){
    #print("Inside Plot routine")
    AllDataBotsPosRe = DataBotsPos[IdxRe1:IdxRe2]
    AllDataBotsPosIm = DataBotsPos[IdxIm1:IdxIm2]
    Title = "Random initialization"
    my_plot_function(AllDataBotsPosRe, AllDataBotsPosIm, GridRadii, GridAngle, QuadOrHexa, Title, Cls)
  }
  
  CourseOfHappiness = c()
  RadiusPerEpoch    = c()
  CurrEpoch         = 0
  NOfSteps          = length(RadiusVector)
  dummy             = 0
  
  # Z Start algorithm
  if(Verbose >= 2){
    progress = txtProgressBar(min = dummy, max = NOfSteps+1, style = 3)
    #ProzentualeZeitfolge=round(sort((RadiusVector-Rmin)/(Rmax-Rmin),decreasing=F)*100,0)
    #ProzentualeZeitfolge[NOfSteps]=99
  }
  
  if(Verbose > 0){
    print("Starting Simulated Annealing Scheme on GPU")
  }
  
  Radius = RadiusVector[1]
  #Radius=RadiusVector[2]
  #Radius=RadiusVector[3]
  #Radius=RadiusVector[4]
  
  NumEpochs = length(RadiusVector)
  
  #----------------------------------------------------------------------------#
  # Simulated Annealing Scheme
  #----------------------------------------------------------------------------#
  for(i in 1:NumEpochs){
    Radius = RadiusVector[i]
    #print(paste0("Radius: ", Radius))
    #readline("Press enter to continue")
    
    CurrEpoch = CurrEpoch + 1
    dummy = dummy+1
    if(Verbose >= 2){
      progressm = setTxtProgressBar(progress, dummy)
      #print(paste0('Operator: ', ProzentualeZeitfolge[dummy],'% calculated.'))
      #print(paste0('Operator: Current focus: ', Radius))
    }
    MinIterations = ceiling(1 / pp[i]) + 5    # Ab welcher Eppoche wird Abbruchbedingung geprueft
    #MinIterations = max(MinIterations, 5)
    #MinIterations = 200 # 200 Iterations, fastest and successful method for now!
    #MinIterations = 20
    steigungsverlaufind = 30                   # limit #wieviele zurueckliegende eppochen werden maximal geprueft
    
    #Zeitfaktor: Je naeher DataBots springen, desto schneller riechen sie erneut entspricht, weniger DBs springen pro Eppoche
    NumChoDB = round(pp[i] * NumAllDB)
    # nBots = round(0.05*NumDataBots)    # s. Fast and reliable ESOM learning
    
    IndPossibleDBPosRe = Re(JumpsPerRadius[[CurrEpoch]])
    IndPossibleDBPosIm = Im(JumpsPerRadius[[CurrEpoch]])
    List = PswarmEpochs_OpenCL(CurrEpoch-1, DataBotsPos, DataDists, AllallowedDBPosR0,
                               IndPossibleDBPosRe, IndPossibleDBPosIm,
                               Lines, Columns, Radius, NumAllDB, NumChoDB,
                               NumFreeShape1, NumJumps, Origin[1], Origin[2],
                               Happiness, MinIterations, steigungsverlaufind, Eps, Debug)
    
    #return(list("DataBotsPos" = DataBotsPos, "DataBotsPosNew" = List$AllDataBotsPos))
    if(List$NumberPlatforms == 0){
      stop("PswarmEpochsGPU.R: Error: No OpenCL platform found.")
    }
    if(sum(List$AllDataBotsPos) == 0){
      warning(List$Feedback)
      stop("PswarmEpochsGPU.R: Internal OpenCL Error!")
    }
    
    DataBotsPos       = List$AllDataBotsPos
    # all(DataBotsPos == List$AllDataBotsPos)
    CoursePerEpoch    = List$HappinessCourse
    
    #print(CoursePerEpoch) # delete me
    tmpIdx = which(is.na(CoursePerEpoch))
    
    if(length(tmpIdx) > 0){
      print("Created NaN during happiness search.")
      CoursePerEpoch[tmpIdx] = 0
    }
    
    tmpIdx2 = which(CoursePerEpoch < 0)
    
    if(length(tmpIdx2) > 0){
      print("Created negative values during happiness search.")
      CoursePerEpoch[tmpIdx2] = 0
    }
    
    Improvement       = signif(RelativeDifference(CoursePerEpoch[1], tail(CoursePerEpoch, 1)), 2)
    CourseOfHappiness = c(CourseOfHappiness, CoursePerEpoch)
    RadiusPerEpoch    = c(RadiusPerEpoch, List$fokussiertlaufind)
    
    if(PlotIt){
      AllDataBotsPosRe = DataBotsPos[IdxRe1:IdxRe2]
      AllDataBotsPosIm = DataBotsPos[IdxIm1:IdxIm2]
      
      strEpoch       = paste0("Epoch ", CurrEpoch)
      strRadius      = paste0("Radius ", Radius)
      strImprovement = paste0("Improvement ", Improvement, "%")
      strNumIter     = paste0("NumIter ", RadiusPerEpoch[CurrEpoch])
      Title          = paste0(strEpoch, " - ", strRadius, " - ", strImprovement, " - ", strNumIter)
      
      my_plot_function(AllDataBotsPosRe, AllDataBotsPosIm, GridRadii, GridAngle,
                       QuadOrHexa, Title, Cls)
    }
    
    if(Verbose >= 3){
      print(paste0('Operator: ', tail(RadiusPerEpoch, 1), '.iteration'))
      print(paste0('Operator: weak Nash equilibrium found. Payoff maximized with ', Improvement,' %'))
    }
  }
  #----------------------------------------------------------------------------#
  if(Verbose >= 2){
    progressm = setTxtProgressBar(progress, dummy+1)
    close(progress)
    #print(paste0('Operator: 100 % calculated.'))
  }
  
  AllDataBotsPosRe = DataBotsPos[IdxRe1:IdxRe2]
  AllDataBotsPosIm = DataBotsPos[IdxIm1:IdxIm2]
  
  return(list("AllDataBotsPosRe"  = AllDataBotsPosRe,
              "AllDataBotsPosIm"  = AllDataBotsPosIm,
              "CourseOfHappiness" = CourseOfHappiness,
              "RadiusPerEpoch"    = RadiusPerEpoch))
}

my_plot_function = function(AllDataBotsPosRe, AllDataBotsPosIm, GridRadii,
                            GridAngle, QuadOrHexa, Title, Cls){
  # DESCRIPTION
  # Convert one grid configuration to Cartesian coordinates and draw the swarm.
  #
  # INPUT
  # AllDataBotsPosRe  Numeric vector [1:N] of initial one-based line indices.
  # AllDataBotsPosIm  Numeric vector [1:N] of initial one-based column indices.
  # GridRadii         Numeric matrix [1:Lines,1:Columns] of polar radii.
  # GridAngle         Numeric matrix [1:Lines,1:Columns] of angles in degrees.
  # QuadOrHexa        Required logical flag. TRUE for a square grid, FALSE for a hexagonal
  #                   grid.
  # Title             Character scalar giving the current epoch or initialization title.
  # Cls               Numeric vector [1:N] of plot labels in point order.
  #
  # OUTPUT
  # Invisible NULL from plotSwarm. Updates the active plot.

  bmu = getCartesianCoordinates(DataBotsPosRe = AllDataBotsPosRe,
                                DataBotsPosIm = AllDataBotsPosIm,
                                GridRadius       = GridRadii,
                                GridAngle        = GridAngle,
                                QuadOrHexa       = QuadOrHexa)
  plotSwarm(bmu, Cls, main = Title)
}
