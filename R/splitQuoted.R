splitQuoted = function(Cls,Data = NULL,Percentage = 80,Key = NULL,LowLim = NULL,Seed = NULL) {
  #   V = splitQuoted(Cls,Percentage=80)
  #   TrainInd=V$TrainInd
  #   TestInd=V$TestInd
  #   V = splitQuoted(Cls,Data,Percentage)
  #   TrainInd=V$TrainInd
  #   TestInd = V$TestInd
  #   TrainData=V$TrainData
  #   TestData=V$TestData
  #
  # DESCRIPTION
  # Randomly split observations by class into disjoint training and test sets.
  # Use Cls alone to split by row index, or also supply Data to extract the rows.
  # For each of k classes, round the requested training fraction times its size.
  #
  # INPUT
  # Cls          Required atomic vector [1:N] of class labels without missing values.
  #              Numeric labels, character labels and factors are accepted.
  # Data         (Optional) Matrix [1:N,1:d] in label order. NULL (default) omits
  #              the two data subsets. A data frame is accepted with a warning.
  # Percentage   (Optional) Finite numeric scalar strictly between 0 and 100.
  #              The default is 80 percent. Values below 1 are interpreted as
  #              fractions with a warning. A value of 1 means one percent.
  # Key          (Optional) Vector [1:N] of row identifiers. NULL (default) uses
  #              row names of Data when present and otherwise the indices 1:N.
  # LowLim       (Optional) Nonnegative integer minimum training draws per class.
  #              NULL (default) applies no minimum. See DETAILS for replacement.
  # Seed         (Optional) Nonnegative integer for a local random seed. NULL
  #              (default) draws from the caller's random number stream.
  #
  # OUTPUT
  # List of eight entries. A is the number of training draws and B the number
  # of original observations that do not occur in the training sample.
  # TrainInd     Integer vector [1:A] of training row indices, possibly repeated.
  # TestInd      Integer vector [1:B] of remaining row indices, each used once.
  # TrainCls     Class labels [1:A] in TrainInd order.
  # TestCls      Class labels [1:B] in TestInd order.
  # TrainData    Training rows [1:A,1:d] or NULL if Data is NULL.
  # TestData     Test rows [1:B,1:d] or NULL if Data is NULL.
  # TrainKey     Row identifiers [1:A] in TrainInd order.
  # TestKey      Row identifiers [1:B] in TestInd order.
  #
  # DETAILS
  # Draw without replacement unless the class quota exceeds the class size.
  # LowLim raises small quotas and reduces larger ones proportionally where
  # possible. A warning reports an increase in the total number of draws.
  # Shuffle the training and test indices separately. A supplied Seed restores
  # the previous random number state on exit. Invalid inputs stop the call.
  #
  # Author: MCT, 2014, rewritten 2023
  # First edit by MCT in July 2026 fixed the seed and added data frames.
  # Matrices are preferred.
  is_scalar_number = function(x) {
    # DESCRIPTION
    # Check whether x is a single finite number.
    # INPUT
    # x    Object to check.
    # OUTPUT
    # Logical scalar, TRUE for one finite numeric value.
    is.numeric(x) &&
      length(x) == 1L &&
      !is.na(x) &&
      is.finite(x)
  }

  # Input validation --------------------------------------------------------

  if (missing(Cls) || is.null(Cls) || length(Cls) == 0L) {
    stop("`Cls` must be a non-empty vector.", call. = FALSE)
  }

  if (!is.atomic(Cls) || !is.null(dim(Cls))) {
    stop("`Cls` must be a one-dimensional atomic vector.", call. = FALSE)
  }

  if (anyNA(Cls)) {
    stop("`Cls` must not contain NA or NaN values.", call. = FALSE)
  }

  n = length(Cls)

  if (!is_scalar_number(Percentage)) {
    stop("`Percentage` must be one finite numeric value.", call. = FALSE)
  }

  # Preserve the intended convenience of accepting Percentage = 0.8.
  if (Percentage > 0 && Percentage < 1) {
    Percentage = 100 * Percentage

    warning(
      "`Percentage` was below 1; interpreting it as a proportion.",
      call. = FALSE
    )
  }

  if (Percentage <= 0 || Percentage >= 100) {
    stop(
      "`Percentage` must be greater than 0 and less than 100.",
      call. = FALSE
    )
  }

  proportion = Percentage / 100

  if (!is.null(LowLim)) {
    if (
      !is_scalar_number(LowLim) ||
      LowLim < 0 ||
      LowLim > .Machine$integer.max ||
      LowLim != floor(LowLim)
    ) {
      stop(
        "`LowLim` must be NULL or a non-negative integer.",
        call. = FALSE
      )
    }

    LowLim = as.integer(LowLim)
  }

  if (!is.null(Data)) {
    if (is.null(dim(Data)) || length(dim(Data)) != 2L) {
      stop("`Data` must be a two-dimensional object.", call. = FALSE)
    }

    if (nrow(Data) != n) {
      stop("`nrow(Data)` must equal `length(Cls)`.", call. = FALSE)
    }
    if(!is.matrix(Data)){
      warning("Data is not a matrix")
    }
  }

  if (is.null(Key)) {
    data_names = if (!is.null(Data)) rownames(Data) else NULL
    Key = if (!is.null(data_names)) data_names else seq_len(n)
  }

  if (!is.null(dim(Key)) || length(Key) != n) {
    stop(
      "`Key` must be a vector with one value per element of `Cls`.",
      call. = FALSE
    )
  }

  # Optional reproducibility -----------------------------------------------

  # When Seed is supplied, make it local to this call so that the function
  # does not change the caller's random-number state.
  if (!is.null(Seed)) {
    if (
      !is_scalar_number(Seed) ||
      Seed < 0 ||
      Seed > .Machine$integer.max ||
      Seed != floor(Seed)
    ) {
      stop(
        "`Seed` must be NULL or a non-negative integer.",
        call. = FALSE
      )
    }

    had_seed = exists(
      ".Random.seed",
      envir = .GlobalEnv,
      inherits = FALSE
    )

    if (had_seed) {
      old_seed = get(
        ".Random.seed",
        envir = .GlobalEnv,
        inherits = FALSE
      )
    }

    on.exit({
      if (had_seed) {
        assign(
          ".Random.seed",
          old_seed,
          envir = .GlobalEnv
        )
      } else if (
        exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
      ) {
        rm(list = ".Random.seed", envir = .GlobalEnv)
      }
    }, add = TRUE)

    set.seed(as.integer(Seed))
  }

  # Construct class-specific index sets ------------------------------------

  classes = unique(Cls)
  class_id = match(Cls, classes)

  indices_by_class = lapply(
    seq_along(classes),
    function(i) which(class_id == i)
  )

  class_counts = lengths(indices_by_class)

  # Number of requested training draws per class.
  base_train_n = as.integer(round(class_counts * proportion))
  train_n = base_train_n

  # Apply LowLim ------------------------------------------------------------
  #set sample with replacement for classes with lower number of cases
  #than LowLim

  if (!is.null(LowLim)) {
    lower = rep.int(LowLim, length(train_n))
    raised = pmax(train_n, lower)

    # Raising small classes adds observations. Where possible, compensate
    # by proportionally reducing classes that are above LowLim.
    added = sum(raised) - sum(train_n)
    capacity = pmax(train_n - lower, 0L)
    removable = min(added, sum(capacity))

    reduction = numeric(length(train_n))

    if (removable > 0) {
      ideal_reduction = removable * capacity / sum(capacity)
      reduction = floor(ideal_reduction)

      # Largest-remainder allocation keeps the total exactly integral.
      remainder = as.integer(removable - sum(reduction))

      if (remainder > 0L) {
        available = which(reduction < capacity)
        fractional = ideal_reduction[available] - reduction[available]

        take = available[
          order(fractional, decreasing = TRUE)
        ][seq_len(remainder)]

        reduction[take] = reduction[take] + 1
      }
    }

    train_n = as.integer(raised - reduction)

    # This occurs when the requested overall training size is too small
    # to provide LowLim observations for every class.
    if (sum(train_n) > sum(base_train_n)) {
      warning(
        sprintf(
          "`LowLim` forces %.0f training draws instead of %.0f.",
          sum(train_n),
          sum(base_train_n)
        ),
        call. = FALSE
      )
    }
  }

  # Sampling ---------------------------------------------------------------

  draw_one_class = function(idx, size) {
    # DESCRIPTION
    # Draw row indices for one class.
    # INPUT
    # idx    Integer vector of original indices for this class.
    # size   Integer number of draws.
    # OUTPUT
    # Integer vector [1:size], with replacement only if size exceeds length(idx).
    if (size == 0L) {
      return(integer(0))
    }

    # Sample positions rather than idx itself. This avoids sample()'s
    # special behavior for a length-one numeric vector.
    return(idx[
      sample.int(
        n = length(idx),
        size = size,
        replace = size > length(idx)
      )
    ])
  }

  train_parts = Map(
    draw_one_class,
    indices_by_class,
    train_n
  )

  # Test rows are the original rows not represented in training.
  # Train indices may contain duplicates when replacement is used.
  test_parts = Map(
    function(idx, selected) {
      idx[!(idx %in% selected)]
    },
    indices_by_class,
    train_parts
  )

  collapse_indices = function(parts) {
    # DESCRIPTION
    # Concatenate class-specific indices and discard names.
    # INPUT
    # parts   List [1:k] of integer vectors, one per class.
    # OUTPUT
    # Integer vector of all indices in class order, possibly empty.
    result = unlist(parts, use.names = FALSE)

    if (is.null(result)) {
      return(integer(0))
    } else {
      return(result)
    }
  }

  shuffle = function(x) {
    # DESCRIPTION
    # Randomly permute the supplied indices.
    # INPUT
    # x    Integer vector of row indices.
    # OUTPUT
    # Integer vector of the same length. Empty and single entries are unchanged.
    if (length(x) > 1L) {
      return(x[sample.int(length(x), size = length(x))])
    } else {
      return(x)
    }
  }

  TrainInd = shuffle(collapse_indices(train_parts))
  TestInd = shuffle(collapse_indices(test_parts))

  # Construct output -------------------------------------------------------

  TrainCls = Cls[TrainInd]
  TestCls = Cls[TestInd]

  TrainKey = Key[TrainInd]
  TestKey = Key[TestInd]

  TrainData = if (is.null(Data)) {
    NULL
  } else {
    Data[TrainInd, , drop = FALSE]
  }

  TestData = if (is.null(Data)) {
    NULL
  } else {
    Data[TestInd, , drop = FALSE]
  }

  return(list(
    TrainInd = TrainInd,
    TestInd = TestInd,
    TrainCls = TrainCls,
    TestCls = TestCls,
    TrainData = TrainData,
    TestData = TestData,
    TrainKey = TrainKey,
    TestKey = TestKey
  ))
}
