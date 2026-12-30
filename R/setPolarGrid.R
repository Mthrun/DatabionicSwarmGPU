setPolarGrid = function(Lines, Columns, QuadOrHexa = "Hexa", PlotIt = FALSE,
                        global = TRUE){
  # V = setPolarGrid (Lines, Columns)
  # V = setPolarGrid (Lines, Columns, QuadOrHexa = F, PlotIt = F)
  # DESCRIPTION
  # Construct absolute and relative polar coordinate tables for a two-dimensional
  # DataBot grid.
  #
  # INPUT
  # Lines       Positive even integer giving the first grid extent.
  # Columns     Positive integer giving the second extent, at least Lines and divisible by
  #             four for the hexagonal grid.
  # QuadOrHexa  (Optional) "Hexa" (default) or FALSE selects a hexagonal grid. "Quad" or
  #             TRUE selects a square lattice.
  # PlotIt      (Optional) Logical scalar. TRUE draws a polar plot with plotrix. FALSE
  #             (default) skips it.
  # global      (Optional) Logical scalar. TRUE (default) sets side length S = Columns + 1
  #             for the offset tables. FALSE uses Lines + 1 and is implemented only for
  #             "Quad".
  #
  # OUTPUT
  # Named list with the following fields.
  # GridRadii            Numeric matrix [1:Lines,1:Columns] of polar radii.
  # GridAngle            Numeric matrix [1:Lines,1:Columns] of angles in degrees.
  # AllallowedDBPosR0    Numeric matrix [1:S,1:S] of jump radii around the origin.
  # AllallowedDBPosPhi0  Numeric matrix [1:S,1:S] of corresponding angles in degrees.
  # Binary               Numeric zero matrix [1:Lines,1:Columns] for grid occupancy.
  #
  # 1st Author: MT 12/2014
  # 2nd Author: QS 2022
  # 
  # TODO
  # Achtung unter umstaenden darf auch Lines==Columns nicht gelten, muss ich noch pruefen
  
  if(Lines%%2!=0){stop('Lines has to be even')}
  if(Lines>Columns){stop('Number of Columns has to be higher than number of Lines')}
  
  if(isTRUE(QuadOrHexa)){
    QuadOrHexa = "Quad"
  }
  
  if(isFALSE(QuadOrHexa)){
    QuadOrHexa = "Hexa"
  }
  
  if(QuadOrHexa == "Quad"){
    #Generierung alles Moeglichen Position bezueglch Urpsrung in polaren Koordinaten
    #################
    if(global){
      
      xgrade2 = seq(by=1,from=-Columns/2,to=Columns/2)
      unitsx2 = rep(xgrade2,Columns+1)
      ygrade2 = seq(by=1,from=-Columns/2,to=Columns/2)
      unitsy2 = sort(na.last=T,rep(ygrade2,Columns+1))
    
      # Bestimmung aller moeglichen Positionen innerhalb der Karte
      posR2   = sqrt((unitsx2)^2+(unitsy2)^2)
      posPhi2 = atan2(y=unitsy2,x=unitsx2)*180/(pi)             # hier koennen auch negative Gradzahlen rauskommen, falls zwischen 180 und 360
      posPhi2[which(posPhi2<0)] = posPhi2[which(posPhi2<0)]+360 # hier die negativen Gradzahlen in entsprechende zwischen 180 und 360 umrechnen
      
      PositionR0   = matrix(posR2,nrow=Columns+1,ncol=Columns+1,byrow=TRUE)
      PositionPhi0 = matrix(posPhi2,nrow=Columns+1,ncol=Columns+1,byrow=TRUE)
    }else{
      xgrade2 = seq(by=1,from=-Lines/2,to=Lines/2)
      unitsx2 = rep(xgrade2,Lines+1)
      ygrade2 = seq(by=1,from=-Lines/2,to=Lines/2)
      unitsy2 = sort(na.last=T,rep(ygrade2,Lines+1))
      
      # Bestimmung aller moeglichen Positionen innerhalb der Karte
      posR2   = sqrt((unitsx2)^2+(unitsy2)^2)
      posPhi2 = atan2(y=unitsy2,x=unitsx2)*180/(pi)             # hier koennen auch negative Gradzahlen rauskommen, falls zwischen 180 und 360
      posPhi2[which(posPhi2<0)]<-posPhi2[which(posPhi2<0)]+360  # hier die negativen Gradzahlen in entsprechende zwischen 180 und 360 umrechnen

      PositionR0   = matrix(posR2,nrow=Lines+1,ncol=Lines+1,byrow=TRUE)
      PositionPhi0 = matrix(posPhi2,nrow=Lines+1,ncol=Lines+1,byrow=TRUE)
    }

    ##################
    #Berechnen das eigentliche Gitter im polaren Koordinaten
    xgrade = seq(by=1,from=0,to=Columns-1)
    unitsx = rep(xgrade,Lines)
    ygrade = seq(by=1,from=0,to=Lines-1)
    unitsy = sort(na.last=T,rep(ygrade,Columns))
    ##################
    #Bestimmung aller moeglichen Positionen innerhalb der Karte
    posR = sqrt((unitsx)^2+(unitsy)^2)
    
    posPhi = atan2(y=unitsy,x=unitsx)*180/(pi)                # hier koennen auch negative Gradzahlen rauskommen, falls zwischen 180 und 360
    posPhi[which(posPhi<0)]<-posPhi[which(posPhi<0)]+360      # hier die negativen Gradzahlen in entsprechende zwischen 180 und 360 umrechnen
    ##Aus den Positionen werden drei Matrizen generiert 
    MatrixR = matrix(posR,nrow=Lines,ncol=Columns,byrow=TRUE)
    MatrixW = matrix(posPhi,nrow=Lines,ncol=Columns,byrow=TRUE)
    binary  = matrix(0,nrow=Lines,ncol=Columns)
    
    
  }else if (QuadOrHexa == "Hexa"){ #Or in Hexadiagonal
    #Generierung alles Moeglichen Position bezueglch Urpsrung in polaren Koordinaten
    #################
    if(global){
      if(Columns %%4 ==0){
      xgrade2   = seq(by=1,from=-Columns/2+0.5,to=Columns/2+1)
      xungrade2 = seq(by=1,from=-Columns/2,to=Columns/2+0.5)
      unitsx2   = c(rep(c(xungrade2,xgrade2),Columns/2),xungrade2)
      
      ygrade2   = seq(by=1,from=-Columns/2,to=Columns/2+0.5)

      unitsy2   = sort(na.last=T,rep(ygrade2,Columns+1))
      }else{
        stop('Hexadiagonal is not Implemented for number of Column length, which cannot be divided by four')
#         xgrade2=seq(by=1,from=-Columns/2,to=Columns/2)
#         xungrade2=seq(by=1,from=-Columns/2-0.5,to=Columns/2+0.5)
#         unitsx2=c(rep(c(xungrade2,xgrade2),Columns/2-0.5),xungrade2)
#       
#         ygrade2=seq(by=1,from=-Columns/2+0.5,to=Columns/2+1)
#       
#         unitsy2=sort(na.last=T,rep(ygrade2,Columns))
      }
      #Bestimmung aller moeglichen Positionen innerhalb der Karte
      posR2   = sqrt((unitsx2)^2+(unitsy2)^2)
      posPhi2 = atan2(y=unitsy2,x=unitsx2)*180/(pi)                # hier koennen auch negative Gradzahlen rauskommen, falls zwischen 180 und 360
      posPhi2[which(posPhi2<0)]<-posPhi2[which(posPhi2<0)]+360     # hier die negativen Gradzahlen in entsprechende zwischen 180 und 360 umrechnen

      PositionR0   = matrix(posR2,nrow=Columns+1,ncol=Columns+1,byrow=TRUE)
      PositionPhi0 = matrix(posPhi2,nrow=Columns+1,ncol=Columns+1,byrow=TRUE)
    }else{
      stop('not implemented yet')
#       xgrade2=seq(by=1,from=-Lines/2,to=Lines/2)
#       
#       unitsx2=rep(xgrade2,Lines+1)
#       
#       ygrade2=seq(by=1,from=-Lines/2,to=Lines/2)
#       
#       unitsy2=sort(na.last=T,rep(ygrade2,Lines+1))
#       
#       #Bestimmung aller moeglichen Positionen innerhalb der Karte
#       posR2=sqrt((unitsx2)^2+(unitsy2)^2)
#       
#       posPhi2=atan2(y=unitsy2,x=unitsx2)*180/(pi) #hier koennen auch negative Gradzahlen rauskommen, falls zwischen 180 und 360
#       posPhi2[which(posPhi2<0)]<-posPhi2[which(posPhi2<0)]+360 #hier die negativen Gradzahlen in entsprechende zwischen 180 und 360 umrechnen
#       
#       PositionR0=matrix(posR2,nrow=Lines+1,ncol=Lines+1,byrow=TRUE)
#       PositionPhi0=matrix(posPhi2,nrow=Lines+1,ncol=Lines+1,byrow=TRUE)
    }
    
    ##################
    #Berechnen das eigentliche Gitter im polaren Koordinaten
    xgrade   = seq(by=1,from=0.5,to=Columns)
    xungrade = seq(by=1,from=0,to=Columns-0.5)
    
    unitsx   = rep(c(xungrade,xgrade),Lines/2)
    #unitsx=rep(xgrade,Lines)
    ygrade   = seq(by=1,from=0,to=Lines-0.5)
    
    unitsy   = sort(na.last=T,rep(ygrade,Columns))
    
    posR     = sqrt((unitsx)^2+(unitsy)^2)
    
    posPhi   = atan2(y=unitsy,x=unitsx)*180/(pi)            # hier koennen auch negative Gradzahlen rauskommen, falls zwischen 180 und 360
    posPhi[which(posPhi<0)]<-posPhi[which(posPhi<0)]+360    # hier die negativen Gradzahlen in entsprechende zwischen 180 und 360 umrechnen
        
    MatrixR  = matrix(posR,nrow=Lines,ncol=Columns,byrow=TRUE)
    MatrixW  = matrix(posPhi,nrow=Lines,ncol=Columns,byrow=TRUE)
    binary   = matrix(0,nrow=Lines,ncol=Columns)
  }else{
    stop("Undefined input for QuadOrHexa")
  }
  
  if(PlotIt){   
   # tryCatch({requireNamespace('plotrix')},error=function(ex) {})#zum plotten     
    requireNamespace('plotrix')
    Rdiag    = sqrt((Lines)^2+(Columns)^2)
    gLines   = Lines-0.25#nur fuer Rahmen der Karte=Rechteck
    gColumns = Columns-0.25#nur fuer Rahmen der Karte
    
    x      = c(gColumns/2, gColumns, gColumns, gColumns, gColumns/2, 0, 0, 0, gColumns/2)
    y      = c(0, 0, gLines/2, gLines, gLines, gLines, gLines/2, 0, 0)
    points = cbind("x" = x, "y" = y)      
    Rvec   = sqrt((points[,'x'])^2+(points[,'y'])^2) 
    phivec = atan2(y = points[,'y'], x = points[,'x'])*180/(pi)  # hier koennen auch negative Gradzahlen rauskommen, falls zwischen 180 und 360
    phivec[which(phivec<0)]<-phivec[which(phivec<0)]+360         # hier die negativen Gradzahlen in entsprechende zwischen 180 und 360 umrechnen
    
    oldpar = plotrix::polar.plot(Rvec,phivec,main="Gitter",
                       radial.lim=c(0,Rdiag),point.symbols=4,start=0, rp.type='p',show.grid=TRUE) 
    
    oldpar = plotrix::polar.plot(posR2,posPhi2,main="Gitter",
                       radial.lim=c(0,Rdiag),point.symbols=1,start=0, rp.type='s',show.grid=TRUE,add=T) 
    
    oldpar = plotrix::polar.plot(posR,posPhi,main="Gitter",
                       radial.lim=c(0,Rdiag),point.symbols=1,start=0, rp.type='s',show.grid=TRUE,add=TRUE)   
  }
  
  return(list("GridRadii"           = MatrixR,
              "GridAngle"           = MatrixW,
              "AllallowedDBPosR0"   = PositionR0,
              "AllallowedDBPosPhi0" = PositionPhi0,
              "Binary"              = binary))
  
}
