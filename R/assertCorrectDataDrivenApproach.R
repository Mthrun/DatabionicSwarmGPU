assertCorrectDataDrivenApproach = function(Lines, Columns, NumDataBots){
  # DESCRIPTION
  # Check the grid dimensions and capacity before initializing DataBots.
  #
  # INPUT
  # Lines        Positive even integer giving the first grid extent.
  # Columns      Positive integer giving the second extent, at least Lines and divisible by
  #              four for the hexagonal grid.
  # NumDataBots  Integer N, the number of occupied cells required.
  #
  # OUTPUT
  # NULL on success. Warns for odd Lines. Stops if Columns is not divisible by four,
  # Lines exceeds Columns or there are fewer than N cells. The hexagonal grid also
  # rejects odd Lines.

  if(Lines %% 2 != 0){
    warning('Lines has to be even')
  }
  if(Columns %% 4 != 0){
    stop('Columns has to be dividable by four')
  }
  #achtung unter umstaenden darf auch Lines==Columns nicht gelten, muss ich noch pruefen
  # in setPolarGrid
  if(Lines > Columns){
    stop('Number of Columns has to be higher than number of Lines')
  }
  if(Lines * Columns < NumDataBots){
    stop('Map is too small for the Number of DataBots, please chose higher Lines and Columns')
  }
  return()
}
