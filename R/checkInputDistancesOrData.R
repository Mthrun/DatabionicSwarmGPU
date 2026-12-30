checkInputDistancesOrData=function(Data,funname='checkInputDistancesOrData'){
  # DESCRIPTION
  # Check an input matrix and identify it as features or distances for diagnostics.
  #
  # INPUT
  # Data     Required numeric matrix [1:N,1:d] of observations or symmetric matrix [1:N,1:N]
  #          of distances.
  # funname  (Optional) Character string identifying the caller in messages. Default
  #          "checkInputDistancesOrData".
  #
  # OUTPUT
  # Data with numeric mode requested if needed. Missing input stops the call. Nonfinite
  # entries trigger a warning. A conversion attempted for nonmatrices is stored
  # separately and is not returned.

  

  if(missing(Data))
    stop(paste0(funname,': Input of Data or Distances is missing.'))
	
  if(!is.matrix(Data)){
    warning(funname,': Input of Data or Distances is not a matrix. Trying to transform it to a matrix')
    
          if (is.data.frame(Data))
            DataOrDistance = data.matrix(Data)
          else
            DataOrDistance = as.matrix(Data)
        
  }
  
  if (!isSymmetric(unname(Data)))
    string='Data'
  else
    string='Distances'
  

  if(sum(!is.finite(Data))!=0){
    warning(paste0(funname,': Some entries in ',string,' are not finite or missing values. Computations may not work'))
  }
  if(!is.numeric(Data)){
    warning(paste0(funname,': ',string,' is not numeric. Trying to transform it to a numeric type.'))
    mode(Data)='numeric'
  }
  return(Data)
}
