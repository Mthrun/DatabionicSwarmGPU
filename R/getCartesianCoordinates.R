getCartesianCoordinates = function(DataBotsPosRe, DataBotsPosIm,
                                   GridRadius, GridAngle, QuadOrHexa = TRUE){
  # BMUs = getCartesianCoordinates(DataBotsPosRe, DataBotsPosIm, GridRadius, GridAngle)
  # DESCRIPTION
  # Transform DataBot indices to Cartesian best matching units on a two-dimensional
  # toroidal grid.
  #
  # INPUT
  # DataBotsPosRe  Numeric vector [1:N] of one-based line indices.
  # DataBotsPosIm  Numeric vector [1:N] of paired one-based column indices.
  # GridRadius     Numeric matrix [1:Lines,1:Columns] of polar radii. See setPolarGrid.
  # GridAngle      Numeric matrix [1:Lines,1:Columns] of angles in degrees.
  # QuadOrHexa     (Optional) Logical scalar. TRUE (default) keeps square-grid coordinates.
  #                FALSE rounds hexagonal coordinates to two decimals.
  #
  # OUTPUT
  # BestMatchingUnits, numeric matrix [1:N,1:2] with bmX and bmY in DataBot order,
  # without keys. Use the coordinates as projected points in a generalized U-matrix
  # visualization.
  #
  # author: MT 01/2015  
  # Example:
  # If Classification cls of Data is availible
  #
  # bmu=getCartesianCoordinates(DataBotsPosRe,DataBotsPosIm,GridRadius,GridAngle)
  # ClassPlot(bmu[,1],bmu[,2],cls)
  DataBotsPosInd = cbind(DataBotsPosRe, DataBotsPosIm)
  bmR            = GridRadius[DataBotsPosInd]
  bmPhi          = GridAngle[DataBotsPosInd]*pi/180    
  if(!QuadOrHexa){
    bmY = round(bmR*cos(bmPhi),2)
    bmX = round(bmR*sin(bmPhi),2)
  }else{
    bmY = bmR*cos(bmPhi)
    bmX = bmR*sin(bmPhi)
  }
  return(BestMatchingUnits=cbind(bmX, bmY))
}
