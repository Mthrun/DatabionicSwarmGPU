PswarmEpochsGPU_fast = function(AllDataBotsPosRe, AllDataBotsPosIm, MyDistanceMatrix, AllallowedDBPosR0,
                                GridRadii, GridAngle, JumpsPerRadius, NumFreeShape1,
                                NumJumps, NumAllDB, Lines, Columns, Origin, Happiness,
                                RadiusVector, Debug, pp, Verbose = 0, Eps = 0.0001){
  # DESCRIPTION
  # Run the full radius schedule in C++ without plotting intermediate positions.
  #
  # INPUT
  # AllDataBotsPosRe   Numeric vector [1:N] of initial one-based line indices.
  # AllDataBotsPosIm   Numeric vector [1:N] of initial one-based column indices.
  # MyDistanceMatrix   Numeric matrix [1:N,1:N] of input distances in DataBot order.
  # AllallowedDBPosR0  Numeric radius lookup table flattened in column order, length
  #                    NumFreeShape1 squared.
  # GridRadii          Numeric matrix [1:Lines,1:Columns] of polar radii. Unused on this
  #                    route.
  # GridAngle          Numeric matrix [1:Lines,1:Columns] of angles in degrees. Unused on
  #                    this route.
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
  # RadiusVector       Numeric vector [1:m] of positive radii in execution order.
  # Debug              Required logical flag passed to the native routine, currently unused.
  # pp                 Numeric vector with at least m movement fractions in (0,1], one per
  #                    active radius. Each selected count must fit the corresponding pool of
  #                    offsets.
  # Verbose            (Optional) Integer scalar. 0 (default) suppresses messages, positive
  #                    values announce computation.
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
  
  if(Verbose > 0){
    print("Starting Simulated Annealing Scheme on GPU")
  }
  
  NumEpochs        = length(RadiusVector)
  JumpsPerRadiusRe = lapply(JumpsPerRadius, Re)
  JumpsPerRadiusIm = lapply(JumpsPerRadius, Im)
  
  #----------------------------------------------------------------------------#
  # Simulated Annealing Scheme
  #----------------------------------------------------------------------------#
  List = PswarmRadiusScheme(RadiusVector, NumEpochs, JumpsPerRadiusRe, JumpsPerRadiusIm,
                            pp, DataBotsPos, DataDists, AllallowedDBPosR0,
                            Lines, Columns, NumAllDB, NumFreeShape1, NumJumps,
                            Origin[1], Origin[2], Happiness, Eps, Debug)
  
  #print(List$Feedback)
  
  if(List$NumberPlatforms == 0){
    stop("PswarmEpochsGPU.R: Error: No OpenCL platform found.")
  }
  
  if(List$Feedback != "success"){
    warning(List$Feedback)
    stop("PswarmEpochsGPU_fast.R: Internal OpenCL Error!")
  }
  
  DataBotsPos         = List$AllDataBotsPos
  CourseOfHappiness   = List$HappinessCourse
  IterationsPerEpochs = List$IterationsPerEpochs
  
  AllDataBotsPosRe = DataBotsPos[IdxRe1:IdxRe2]
  AllDataBotsPosIm = DataBotsPos[IdxIm1:IdxIm2]
  
  return(list("AllDataBotsPosRe"  = AllDataBotsPosRe,
              "AllDataBotsPosIm"  = AllDataBotsPosIm,
              "CourseOfHappiness" = CourseOfHappiness,
              "RadiusPerEpoch"    = IterationsPerEpochs))
}

