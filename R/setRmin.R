setRmin <-
function(AllallowedDBPosR0,Lines,Columns,DataBots,p=0.05){
  # Rmin = setRmin(AllallowedDBPosR0, Lines, Columns, DataBots, p = 0.05)
  # DESCRIPTION
  # Estimate the minimum radius assuming uniformly distributed DataBots.
  #
  # INPUT
  # AllallowedDBPosR0  Numeric square matrix of possible jump radii around (0,0), normally
  #                    [1:S,1:S] with S = Columns + 1.
  # Lines              Positive even integer giving the first grid extent.
  # Columns            Positive integer giving the second extent, at least Lines and
  #                    divisible by four for the hexagonal grid.
  # DataBots           Positive integer N, the number of agents.
  # p                  (Optional) Fraction of sites to include near a DataBot, default 0.05.
  #                    Use a value between zero and one.
  #
  # OUTPUT
  # Numeric scalar Rmin. Among radii from 1 to Lines/2, take the first whose site count
  # is closest to p times the grid area.
  #
# Autor: MT 01/2015
  
Positions=Lines*Columns
PosPerDataBot=Positions/DataBots
AnzahlinNaehe=p*DataBots
Rmax=Lines/2
Rmin=1
rvec=seq(from=Rmin,by=1,to=Rmax)
#Zaehle Anzahl der Plaetze innerhalb von Radius
verlauf=c()
k=1;
for(r in rvec){
  verlauf[k]=length(which(AllallowedDBPosR0<=r))
  k=k+1
}
#Es sollen mindestens p Prozent der Bots (AnzahlinNaehe) in der Naehe eines anderen Bots beim
# letzten Radius vorhanden sein, wenn die Bots auf dem gitter gleichverteilt waeren
ind=which.min(abs(verlauf-PosPerDataBot*AnzahlinNaehe))
rvec[ind]
}
