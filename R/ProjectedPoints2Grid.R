ProjectedPoints2Grid = function(ProjectedPoints, Lines, Columns,PlotIt=FALSE, Cls, Verbose = 0){
  # ProjectedPoints2Grid(ProjectedPoints, Lines, Columns)
  # DESCRIPTION
  # Quantize and center a matrix of two-dimensional projected points. Supply coordinates
  # alone or prepend a numeric key. Specify Lines and either supply Columns or let the
  # function estimate it.
  #
  # INPUT
  # Supply Lines and coordinates with or without a leading key.
  # ProjectedPoints  Numeric matrix [1:N,1:2] with Cartesian x and y, or [1:N,1:3] with a
  #                  numeric key followed by x and y. Use coordinates with nonzero ranges.
  # Lines            Required positive integer giving the shorter side of the rectangular
  #                  grid.
  # Columns          (Optional) Positive integer giving the longer side. If omitted,
  #                  estimate it from Lines and the x to y range ratio and increase it until
  #                  there are at least 4,096 cells. Explicit NULL does not request
  #                  estimation.
  # PlotIt           (Optional) Logical scalar. TRUE displays the original and quantized
  #                  points side by side. FALSE (default) skips plotting.
  # Cls              (Optional) Numeric labels [1:N] from 1 to k for plot colors. Omission
  #                  assigns label 1 to every row. Explicit NULL does not select this
  #                  default.
  # Verbose          (Optional) Integer scalar. Positive values report changes in coincident
  #                  pairs. The default 0 suppresses that diagnostic. Automatic column
  #                  estimation prints its choice.
  #
  # OUTPUT
  # Numeric matrix BestMatches [1:N,1:3] of integer-valued entries in input order.
  # Column 1 is the new row index 1 to N, even if a key was supplied. Columns 2 and 3
  # give grid positions. The larger range is fitted along the long side and the initial
  # axis swap is reversed on return.
  #
  # DETAILS
  # See [Thrun, 2018, p. 47]. Two different points can round to one position. Increase
  # Lines and Columns if too many points coincide. Keep the original key separately if
  # it differs from row order. Check the coordinate order and grid extents before using
  # the result as best matches.
  #
  # author MT 07/2015
  # Note: Problem: Machmal  werden verschiedener Punkte werden an die gleiche Gitterstelle transformiert
  #       jetzige Loesung: Wenn es zuviele doppelte gibt, einfach Lines vergroessern!
  #       mögliche spaetere Loesung: Im speateren Verlauf könnten Voronoi-Nachbahrschaften verwendet werde statt einem Gitter
  #                         -> generalisierte Abstrakte Umatrix
    
    
  # Behandlungen verschiedener EingabeTypen
  if(!is.matrix(ProjectedPoints))
      stop('ProjectedPoints has to be a matrix')
  #if(!missing(Columns))
  #  if(Lines>Columns)
  #    stop('Lines has to be smaller or equal Columns')
  
  n=nrow(ProjectedPoints)
  c=ncol(ProjectedPoints)
  if(c>3 |c<2)
    stop(paste0('Wrong number of Columns of ProjectedPoints: ',c))
  
  if(missing(Cls)){
    Cls = rep(1,n)
  }
  if(c==3){
     coord=ProjectedPoints[,2:3]
     coordtmp=ProjectedPoints[,2:3]
  }else{
     coord=ProjectedPoints
     coordtmp=ProjectedPoints
  }
  
  # Define Range of Data
  minX <- min(coord[,1])
  minY <- min(coord[,2])
  maxX <- max(coord[,1])
  maxY <- max(coord[,2])
  RangeX=maxX-minX
  RangeY=maxY-minY
  
  # Per Definition: RangeY<RangeX because Linese<Columns, if not rotate
  if(RangeY>RangeX){ 
    coord=coord[,c(2,1)]
    drehen=T
    #print(RangeX)
    #print(RangeY)
  }else{
    drehen=F
  }
  # If Columns not chosen, Calculate it respectivly to the range of Data
  if(missing(Columns)){
    Columns =round(Lines/RangeY*RangeX,0)
    while(Columns*Lines<4096){ #Empirisch min 2500 Neuronen und Lines<Columns
      Columns=Columns+1
    }
    print(paste('Estimating Columnlength with',Columns))
  }
  # Make all coordinates positiv.
  if(minX < 1){
  	coord[,1] <- coord[,1]+(-minX+1) # +1 to get the minimum to 1 (not 0).
  }
  if(minY < 1){
  	coord[,2] <- coord[,2]+(-minY+1) # +1 to get the minimum to 1 (not 0).
  }
  
  # Update min and calculate max.
  maxX <- max(coord[,1])
  maxY <- max(coord[,2])
  
  minX <- min(coord[,1])
  minY <- min(coord[,2])
  
  # Subtract min to be sure that the coordinates start with 0 after scaling.
  if(minX<=minY){
  	rCoord <- coord-minX
  } else {
  	rCoord <- coord-minY
  }
  
  # Update min and calculate max.
  minX <- min(rCoord[,1])
  maxX <- max(rCoord[,1])
  minY <- min(rCoord[,2])
  maxY <- max(rCoord[,2])
  
  # Make sure the coordinates with the biggest value is on y-axis (Columns values!)
  # to use the maximum of the Grid.
  # Divide by maxX or maxY so all coordinates are scaled and are between 0 and 1.
  if(maxX>=maxY){
  	rCoord <- rCoord/maxX
  } else {
  	# Make sure the coordinates with the biggest value is on x-axis (Columns values!)
  	# to use the maximum of the Grid.
  	rCoord <- rCoord[,c(2,1)]
  	rCoord <- rCoord/maxY
  }
  
  # Update min and calculate max.
  minX <- min(rCoord[,1])
  maxX <- max(rCoord[,1])
  minY <- min(rCoord[,2])
  maxY <- max(rCoord[,2])
  
  # Calculate the max value to multiply with (to fit the Grid).
  fact1 <- min(Columns-1,Lines-1)/maxY # 
  fact2 <- max(Columns-1,Lines-1)/maxX
  # choose the smaller value to be sure not to extend the maximum gitter size.
  
  fact <- min(fact1,fact2)
  rCoord <- round(rCoord*fact)
  # To get the min value from 0 to 1.
  rCoord <- rCoord+1
  
  # Update min and calculate max.
  minX <- min(rCoord[,1])
  maxX <- max(rCoord[,1])
  minY <- min(rCoord[,2])
  maxY <- max(rCoord[,2])
  
  # Centering the points on the grid
  if((Columns-maxX)>=2){ # Otherwise you can't move the x-coordinates.
  	rCoord[,1] <- rCoord[,1]+floor((Columns-maxX)/2)
  }
  if((Lines-maxY)>=2){ # Otherwise you can't move the y-coordinates.
  	rCoord[,2] <- rCoord[,2]+floor((Lines-maxY)/2)
  }
  
  #Fehlerabfang, das zwei Punkte auf dem selben Gitterpukt leigen, welche vorher
  # nicht unique waren
  AnzPoints <- nrow(coordtmp)            # soviele punkte in den Daten
  dists <- as.matrix(dist(coordtmp))     # Distance with diagonal = 0.
  vecdists=dists[upper.tri(dists, diag = F)]
  nvorher=AnzPoints-length(which(vecdists==0)) #number of duplicates
  
  AnzPoints <- nrow(rCoord)            # soviele punkte in den Daten
  dists <- as.matrix(dist(rCoord))     # Distance with diagonal = 0.
  vecdists=dists[upper.tri(dists, diag = F)]
  nnachher=AnzPoints-length(which(vecdists==0))  #number of duplicates
  
  #nvorher=nrow(uniquePoints(coordtmp)$unique)
  #nnachher=nrow(uniquePoints(rCoord)$unique)
  if(Verbose > 0){
    if(nvorher!=nnachher){
      print(paste('Different Points are now on the same grid position. Sum of unique points (before) (after):', nvorher,nnachher))
    }
  }
  
  
  # If rotatet, rotate back
  if(drehen)
    BestMatches=cbind(1:n,rCoord[,c(2:1)]) #umgekehrt Definiert wie x,y koordinaten
  else
    BestMatches=cbind(1:n,rCoord[,c(1:2)]) #umgekehrt Definiert wie x,y koordina
  
  if(PlotIt){
    #windows()
    par(mfrow = c(1,2))
    plotSwarm(coordtmp, Cls = Cls, main='ProjectedPoints')
    plotSwarm(BestMatches[,2:3], Cls = Cls, main='Corresponding BestMatches')
  }
  return(BestMatches)
}
