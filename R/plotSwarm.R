plotSwarm=function(Points,Cls=rep(1,nrow(Points)),xlab='X',ylab='Y',main="DataBots"){
  # DESCRIPTION
  # Draw a scatter plot with one point per DataBot. Use the function on saved projected
  # points or during Pswarm annealing to examine progress after each equilibrium.
  # Optional class labels determine point colors.
  #
  # INPUT
  # Points  Numeric matrix [1:N,1:2] of Cartesian positions, x followed by y.
  # Cls     (Optional) Numeric vector [1:N] with consecutive class codes from 1 to k. The
  #         default rep(1, nrow(Points)) gives every point the same color.
  # xlab    (Optional) Character string for the horizontal axis, default "X".
  # ylab    (Optional) Character string for the vertical axis, default "Y".
  # main    (Optional) Character string for the title, default "DataBots".
  #
  # OUTPUT
  # Invisible NULL from the final box call. Draws on the active graphics device and
  # changes the plotting region and axis settings.
  #
  # DETAILS
  # Colors follow DefaultColorSequence and repeat after the end of the palette. The plot
  # compares original labels with consecutive indices. Gaps can hide or miscolor points.
  # Preserve the original labels and check the mapping before interpreting colors.

  X=Points[,1]
  Y=Points[,2]
  #ColorSymbSequence <- DefaultColorSymbSequence()
  PlotSymbol <- 20#ColorSymbSequence[1]

  #DefaultColorSeq <- DefaultColorSequence()
  # if (missing(ColorSequence))
  ColorSequence <- DatabionicSwarmGPU::DefaultColorSequence
    
  NormalizeCls_hlp <- function(Cls) {
    # E <- NormalizeCls_hlp(Cls)
    #NormalizedCls    <- E$normalizedCls      #    Cls consistently recoded to positive consecutive integers
    #NormalizedClasses<- E$normalizedClasses  #    the different class numbers in NormalizedCls
    #UniqueCls        <- E$uniqueClasses      #    the different class numbers in Cls such that 
    #AnzClasses       <- E$numberOfClasses    #    the number of different classes
    # 
    # DESCRIPTION
    # Values in Cls are consistently recoded to positive consecutive integers
    # INPUT
    # Cls                 Numeric vector [1:N] of integer identifiers. Gaps and
    #                     negative values can be indexed here. Missing labels
    #                     do not match by equality.
    # OUTPUT list of 
    # normalizedCls       [1:N] Cls consistently recoded to positive consecutive integers
    # normalizedClasses   [1:k] the different class numbers in NormalizedCls
    # uniqueClasses       [1:k] the different class numbers in Cls such that 
    #                           NormalizedCls(i) <-> UniqueCls(i)
    # numberOfClasses     Scalar k, the number of different classes
    
    # ALU 2014
    # 1.Editor:MT 2016
    
    uniqueClasses <- sort(na.last=T,unique(Cls))
    numberOfClasses <- length(uniqueClasses)
    unique2Cls <- NULL #  initializing the vector
    
    for (i in 1:length(Cls) ) { # calculating the indexes of elements of Cls in uniqueClasses
      unique2Cls <- c( unique2Cls, which(uniqueClasses == Cls[i]))
    } 
    
    if (numberOfClasses > 0) {
      normalizedClasses <- c(1: numberOfClasses)
      normalizedCls <- normalizedClasses[unique2Cls]
    }
    else {
      normalizedClasses <- Cls
    }
    
    return(list(normalizedCls = normalizedCls, normalizedClasses = normalizedClasses, uniqueClasses = uniqueClasses, numberOfClasses = numberOfClasses))
  }
  
  E             = NormalizeCls_hlp(Cls)
  NormalizedCls = E$normalizedCls
  UniqueCls     = E$uniqueClasses
  AnzClasses    = E$numberOfClasses

  AnzColors = length(ColorSequence)
  ColorNR = c(1:AnzColors)
  
  if (AnzClasses > AnzColors) {
    ColorNR = (c(0:AnzClasses)%%AnzColors) + 1
  }
  
  MinX = min(X,na.rm=T)
  MaxX = max(X,na.rm=T)
  MinY = min(Y,na.rm=T)
  MaxY = max(Y,na.rm=T)
  xlim=c((MinX-abs(0.1*MinX)),(MaxX+abs(0.1*MaxX)))
  ylim=c((MinY-abs(0.1*MinY)),(MaxY+abs(0.1*MaxY)))

  #Initialisierungsplot
  plot.new()
  #par(usr=c(MinX,MaxX,MinY,MaxY))
  par(usr=c(xlim,ylim))
  par(xaxs='i')
  par(yaxs='i')
  # Plot der Punkte
  for (i in 1:AnzClasses) {
    C = UniqueCls[i]
    Ind = which(C == NormalizedCls)
    points(X[Ind], Y[Ind], pch = PlotSymbol,
           col = ColorSequence[ColorNR[i]], new = TRUE)
  }
  
  axis(1,xlim=xlim,col="black",las=1) #x-Achse
  axis(2,ylim=ylim,col="black",las=1) #y-Achse
  title(xlab=xlab,ylab=ylab,main=main)
  box()
}