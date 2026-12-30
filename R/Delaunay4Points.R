Delaunay4Points <- function(Points, IsToroid = TRUE, LC, PlotIt=FALSE){
  # Delaunay = Delaunay4Points(Points, IsToroid, LC, PlotIt)
  # DESCRIPTION
  # Calculate a Delaunay adjacency matrix for Cartesian best matches on four tiles of a
  # toroidal grid. Points need not be unique.
  #
  # INPUT
  # Points    Numeric matrix [1:N,1:2] of coordinates or [1:N,1:3] with a leading BMKey that
  #           is discarded. Duplicate sites share the triangulation of their unique
  #           locations.
  # IsToroid  (Optional) Logical scalar. TRUE (default) checks upper bounds. FALSE skips the
  #           checks. Both routes tile the points.
  # LC        Required numeric vector [1:2] containing the line and column periods along the
  #           first and second coordinate.
  # PlotIt    (Optional) Logical scalar forwarded to the local helper, default FALSE. The
  #           current helper does not draw the graph.
  #
  # OUTPUT
  # Numeric DelaunayAdjazenzMatrix [1:N,1:N] with 0/1 entries in input order. An edge on
  # any tile contributes to the result.
  #
  # authors:  MT 03/16
  
  if(is.list(Points)){
    stop('Points is a list not a matrix')
  }
  if(!(ncol(Points) %in% c(2,3))){
    stop('Points have wrong number of dimensions')
  }

  if(ncol(Points) == 3) {
    Points = Points[, 2:3]
    message("Delaunay4Points.R: Points have dimensions 3 and therefore it is assumed the first column carries keys and the 2nd and 3rd columns the 2d projected points!")
  }
  
  if(IsToroid){
    if(floor(max(Points[, 1])) > floor(LC[1])){
      print(paste0("Points1=", max(Points[, 1]), " - LC=", LC[1]))
      print(paste0("Points2=", max(Points[, 2]), " - LC=", LC[2]))
      stop('LC[1]>max(Points[,1])')
    }
    if(round(max(Points[, 2])) > round(LC[2])){
      print(paste0("Points1=", max(Points[, 1]), " - LC=", LC[1]))
      print(paste0("Points2=", max(Points[, 2]), " - LC=", LC[2]))
      stop('LC[2]>max(Points[,2])')
    }
  }
  #####################################################################################
  DelaunayGraphMatrix_hlp <- function(X, Y, PlotIt = FALSE) {
    # D <- DelaunayGraphMatrix_hlp(X, Y, PlotIt)
    # DESCRIPTION
    # Construct planar Delaunay adjacency for the tiled coordinates.
    # INPUT
    # X       Numeric vector [1:M] of first coordinates, M = 4N.
    # Y       Numeric vector [1:M] of second coordinates, in the same order.
    # PlotIt  (Optional) Logical, default FALSE. No plot is drawn here.
    # OUTPUT
    # Delaunay, numeric [1:M,1:M] adjacency matrix. Triangulate unique sites
    # with deldir and expand to the original rows. Multiple duplicates receive
    # extra edges. A single duplicate instead adds a diagonal entry.
    #
    # uses packages deldir
    
    # Punkte unique machen
    unique           = UniquePoints(cbind(X, Y))
    UniqXY           = unique$Unique
    UniqueInd        = unique$UniqueInd
    Uniq2DataInd     = unique$Uniq2DatapointsInd
    Uniq2DataInd2    = unique$NewUniq2DataIdx
    IsDuplicate      = unique$IsDuplicate
    UniqX            = UniqXY[, 1]
    UniqY            = UniqXY[, 2]
    DeldirOutput     = deldir(UniqX , UniqY)                                    # Delaunay ausrechnen mit deldir
    PointsAndIndices = DeldirOutput$delsgs                                      # dadrin stecken die indices des Delaunays von -> Nach
    FromInd          = PointsAndIndices$ind1                                    # indices der Ausgangspunkte des Delanays
    ToInd            = PointsAndIndices$ind2                                    # indices der Endpunkte des Delanays
    UniqDelaunay     = matrix(0, length(UniqX), length(UniqY))                  # Adjazenzmatrix initialisieren
    for (i in c(1:length(FromInd))) {
      UniqDelaunay[FromInd[i], ToInd[i]] = 1                                    # Only Direct neighbours A and B get an one from A to B
      UniqDelaunay[ToInd[i], FromInd[i]] = 1                                    # Only Direct neighbours A and B get an one from A to B
    } # end for i neighbours
    
    Delaunay = matrix(0, length(X), length(Y))
    Delaunay = UniqDelaunay[Uniq2DataInd2, Uniq2DataInd2]
    #Delaunay = Delaunay + diag(IsDuplicate)
    if(sum(IsDuplicate)>1){ #Verstehe ich nicht, aber bei genau einem duplikat funktioniert es nicht
      Duplicates = which(IsDuplicate)
      UniqueNgbh = unique$Uniq2DatapointsInd[which(IsDuplicate)]
      #diag(Delaunay[Duplicates,UniqueNgbh]) = 1
      Delaunay[Duplicates,UniqueNgbh] = 1
      Delaunay[UniqueNgbh,Duplicates] = 1
    }
    #erstmal fallback auf urspruengliche version
    if(sum(IsDuplicate)==1){
      Delaunay = Delaunay + diag(IsDuplicate)
    }
    
    #Delaunay[IsDuplicate, ]
    # jetzt uniqe points wieder auf originale uebertragen
    #Delaunay = matrix(0, length(X), length(Y))
    #Delaunay = UniqDelaunay[RightIdx, RightIdx]
    #Delaunay = UniqDelaunay[Uniq2DataInd, Uniq2DataInd]
    #Delaunay = Delaunay + IsDuplicate # noch je eine Verbindung zwischen den Doubletten eintragen
    #Delaunay = Delaunay + diag(IsDuplicate)
    
    # ausgabe zusammenstellen
    return(Delaunay = Delaunay)
  }# end function  DelaunayGraphMatrix
  ###############################################################################################
  ##############################################################################################
  
  # behandlung eines pack-man (toroiden) MapSpaces
  
  TiledX         = Points[, 1]
  TiledY         = Points[, 2]
  TiledX         = c(TiledX, TiledX + LC[1], TiledX + LC[1], TiledX)
  TiledY         = c(TiledY, TiledY, TiledY + LC[2], TiledY + LC[2])
  Delaunay       = DelaunayGraphMatrix_hlp(TiledX, TiledY, PlotIt = PlotIt)
  TiledDelaunay  = Delaunay
  n              = nrow(Points)
  AnzBestMatches = nrow(Points)
  Idx            = 1:AnzBestMatches
  Offset = c(0, 1, 2, 3) * AnzBestMatches
  
  DelaunayAdjazenzMatrix = TiledDelaunay[Idx, Idx]  # initialisieren mit dem oberen viertel
  for (i in Offset) {
    for (j in Offset) {
      DelaunayAdjazenzMatrix = DelaunayAdjazenzMatrix + TiledDelaunay[Idx + i, Idx + j]
    }
  }
  # zurueckrechnen auf die ungekachelten werte
  DelaunayAdjazenzMatrix = (DelaunayAdjazenzMatrix > 0) * 1  # alles auf 0/1 reduzieren
  
  return(DelaunayAdjazenzMatrix)
}
