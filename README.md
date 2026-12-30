# DatabionicSwarmGPU

Project high-dimensional observations onto a two-dimensional map, cluster them along weighted graph paths, or predict class labels for new observations. The package uses OpenCL for swarm projection and shortest paths.

[Introduction](#1-introduction) · [Installation](#2-installation) · [Additional resources](#3-additional-resources) · [References](#4-references) · [Citation](#5-citation) · [License](#6-license)

## 1. Introduction

A DataBot represents one observation. During projection, each DataBot searches for a position near observations that are similar in the input space. The swarm moves on a grid whose opposite edges meet. A Delaunay graph connects neighboring positions across these edges. Distances in the original data determine the cost of following an edge.

| Task | Start with | Result |
| --- | --- | --- |
| Explore the data | [`Pswarm()`](man/Pswarm.Rd) | A two-dimensional projection, its grid size and the convergence history |
| Identify clusters | [`DBSclustering()`](man/DBSclustering.Rd) | A cluster label for each input row |
| Split observations by class | [`splitQuoted()`](man/splitQuoted.Rd) | Training and test indices, labels, keys and optional data subsets |
| Predict with a fixed neighbor count | [`DBS_Train_kNN()`](man/DBS_Train_kNN.Rd) and [`DBS_Predict_kNN()`](man/DBS_Predict_kNN.Rd) | A reusable training map and predicted labels |
| Select the projection and neighbor count | [`DBS_Predict_AdaptedkNN()`](man/DBS_Predict_AdaptedkNN.Rd) | A selected model, neighbor count, predictions and timings |
| Learn from partially labeled data | [`DBS_Train_kNN_SemiSL()`](man/DBS_Train_kNN_SemiSL.Rd) or [`DBS_Predict_kNN_SemiSL()`](man/DBS_Predict_kNN_SemiSL.Rd) | A model with estimated labels for the unlabeled training rows, or predictions for new rows |

### A projection and clustering example

[Install the package](#2-installation) and check the OpenCL device first. The Hepta dataset contains 212 observations measured on three features. The example uses its seven reference classes **only after clustering** to compare group membership.

```r
library(DatabionicSwarmGPU)
data("Hepta")
set.seed(42)
Map = Pswarm(Hepta$Data)
Groups = DBSclustering(7, Hepta$Data, Map$ProjectedPoints, Map$LC)
table(Groups, Hepta$Cls)
```

![Hepta projection colored by DBS cluster and the contingency table. Each of the seven reference groups occupies a separate cluster in this run.](Hepta.png)

The blue points near the four corners belong to the same group because the grid wraps around both axes. Empty cells in the table denote zero observations. Cluster numbers are arbitrary. A different run can permute the labels or change the projected positions.

To inspect a saved map, call `plotSwarm(Map$ProjectedPoints)`. Setting `PlotIt = TRUE` during projection switches to an epoch-by-epoch implementation with a different minimum number of iterations. See [the projection help](man/Pswarm.Rd) before comparing runs.

### Predict classes for new observations

Use every fifth iris observation for testing. The training matrix has 120 rows. The model stores the weighted graph and training labels. For each of the 30 test rows, the predictor finds five training neighbors in the input space. Each neighbor casts one vote based on a local region of the graph. The most frequent vote determines the class. If the final count is tied, the closest input neighbor decides.

```r
library(DatabionicSwarmGPU)
X = as.matrix(iris[, 1:4])
Y = as.numeric(iris$Species)
Test = seq(5, 150, 5)
set.seed(42)
Model = DBS_Train_kNN(X[-Test, ], Y[-Test])
Predicted = DBS_Predict_kNN(TestData = X[Test, ], Model = Model)
table(Reference = Y[Test], Predicted = Predicted)
```

For precomputed distances, place the training rows first and the test rows last on both axes. The [prediction example](man/DBS_Predict_kNN.Rd) shows how to reuse the model with a joint matrix. The [adaptive example](man/DBS_Predict_AdaptedkNN.Rd) shows how to select among 3, 5, 7 and 9 neighbors on one internal validation split. The semi-supervised selector evaluates agreement with known and estimated training labels. Use an external test set to measure predictive performance.

## 2. Installation

### OpenCL and the R toolchain

Install R, GNU make, a C++ compiler compatible with your R installation and an OpenCL runtime with access to a device. The device search includes CPU and GPU implementations. It selects the first device with the highest number of compute units.

| System | Build requirements |
| --- | --- |
| macOS | Install the Xcode command line tools. The configure script links the system OpenCL framework. |
| Linux | Install OpenCL development headers, the OpenCL loader and the driver for the device. The linker must be able to find `-lOpenCL`. |
| Windows | Install Rtools for your R version and an OpenCL SDK. Set `OCL` to the SDK root before installing. See the example below. |

<details>
<summary>Windows SDK paths and environment variables</summary>

SDK paths vary across AMD, NVIDIA and Intel installations. This example uses the AMD SDK layout. Replace the paths with your own. The settings below last for the current R session. You can also use the Windows environment variables panel to make them persistent. On Linux, use `export NAME=value` in the shell for any paths required by your toolchain.

```r
Sys.setenv(OCL = "C:/AMDAPPSDK/30/")
Sys.setenv(OCL64LIB = "C:/AMDAPPSDK/30/lib/x64/")
Sys.setenv(OCL32LIB = "C:/AMDAPPSDK/30/lib/x86/")
Sys.setenv(OCLINC = "-IC:/AMDAPPSDK/30/include/")
Sys.getenv(c("OCL", "OCL32LIB", "OCL64LIB", "OCLINC"))
```

The Windows script checks `OCL`, searches the SDK for the matching library and uses the bundled headers in `inst/include/CL`. Set `OCL64LIB` explicitly if the SDK uses a different library layout. `OCL32LIB` applies only to legacy 32-bit builds. The script reports `OCLINC` for diagnostics.

</details>

### Install from GitHub

The package includes its own stratified training and test split. Neither Classifiers nor its dbt dependencies are needed for installation or adaptive prediction.

```r
install.packages("remotes")
remotes::install_github("Mthrun/FCPS")
remotes::install_github("Mthrun/BIDistances")
remotes::install_github("Mthrun/DatabionicSwarmGPU")
```

With a local source archive and all imports already installed, you can also run `R CMD INSTALL DatabionicSwarmGPU_0.0.4.tar.gz` in a terminal.

### Check the installation

```r
library(DatabionicSwarmGPU)
Device = GetGPUInfo()
Device[c("Name", "Vendor", "MaxComputeUnits", "MaxMemoryAllocSize")]
```

If no device is accessible, check the OpenCL driver and the permissions of the process running R. The maximum allocation size is the limit for one buffer. Distance and graph matrices grow quadratically with the number of cases.

## 3. Additional resources

- Open the [package overview](man/DatabionicSwarmGPU-package.Rd) or run `help(package = "DatabionicSwarmGPU")`.
- Inspect the [grid dimensions](man/setGridSize.Rd), [point-to-grid conversion](man/ProjectedPoints2Grid.Rd) and [shortest path calculation](man/ShortestPathsOCL.Rd).
- To visualize a generalized U-matrix, pass the input data, projected points and grid size to `DatabionicSwarm::GeneratePswarmVisualization()`.
- See the [version history](inst/NEWS) and [package metadata](DESCRIPTION).

## 4. References

- Thrun MC, Ultsch A (2021). [Swarm Intelligence for Self-Organized Clustering](https://doi.org/10.1016/j.artint.2020.103237). *Artificial Intelligence*, 290, 103237.
- Thrun MC (2018). [Projection-Based Clustering through Self-Organization and Swarm Intelligence](https://doi.org/10.1007/978-3-658-20540-9). Springer.
- Thrun MC, Ultsch A (2020). [Clustering Benchmark Datasets Exploiting the Fundamental Clustering Problems](https://doi.org/10.1016/j.dib.2020.105501). *Data in Brief*, 30, 105501.

## 5. Citation

Stier Q, Thrun M (2026). *DatabionicSwarmGPU: Databionic Swarm Projection, Clustering and Classification with OpenCL*. R package version 0.0.4. [Deep Bionics](https://www.deepbionics.org/).

Run `toBibtex(citation("DatabionicSwarmGPU"))` in R for the software and method references. GitHub uses [CITATION.cff](CITATION.cff).

## 6. License

The [IAP Academic and Commercial License](LICENSE) permits independent
noncommercial research, teaching and reproduction of published results
free of charge. Companies need a separate paid license even for internal
use. This requirement also applies to commissioned research.

For commercial licensing, contact [IAP-GmbH](mailto:contact@iap-gmbh.de).
The bundled Khronos OpenCL headers retain their [Apache 2.0 license](inst/Apache-2.0.txt).
