
rm(list =ls())
gc()

# 提取各个模块的边，绘制网络图
library(pheatmap)
library(ggplot2)
library(stringr)
library(openxlsx)
library(reshape2)
library(ComplexHeatmap)
library(colorspace)
library(grid)
library(circlize)
library(dplyr)


# 读取以下模块：
# N1408_M2 N1411_M3 N0562_M1 N1060_M12 N1071_M10 N1639_M4 N1560_M5
list <- c("N1408_M2","N1411_M3","N0562_M1","N1060_M12","N1071_M10","N1639_M4","N1560_M5")
datasets <- c("N1408","N1411","N0562","N1060","N1071","N1639","N1560")

marker_genes <- c("LILRA4","CLEC4C","IL3RA","LAMP5")


# 读取数据
Modules_detail <- read.table(
  "data/census_human/gep.gene.annotation.txt",
  sep = "\t",
  header = TRUE,
  quote = "",
  fill = TRUE,  
  na.strings = NA,
)

N1408_M2_anno <- Modules_detail[Modules_detail$ModuleID == "N1408_M2", ]
rownames(N1408_M2_anno) <- seq_len(nrow(N1408_M2_anno))
N1408_M2_anno <- N1408_M2_anno[,3:8]
N1408_M2_anno <- N1408_M2_anno[1:30,]
N1408_M2_anno$marker <- FALSE
N1408_M2_anno$marker[N1408_M2_anno$Symbol %in% marker_genes] <- TRUE
table(N1408_M2_anno$marker)

N1408_M2_edges <- read.table(
  "data/census_human/networks/N1408.edges.txt",
  sep = "\t",
  header = FALSE,
)
colnames(N1408_M2_edges) <- c("GeneA","GeneB","Pcor")
N1408_M2_edges <- N1408_M2_edges[N1408_M2_edges$GeneA %in% N1408_M2_anno$Gene & N1408_M2_edges$GeneB %in% N1408_M2_anno$Gene, ]
write.table(N1408_M2_anno, file = "results/Fig_2/Fig2A_N1408_M2_anno.txt", sep = "\t", row.names = FALSE, quote = FALSE)
write.table(N1408_M2_edges, file = "results/Fig_2/Fig2A_N1408_M2_edges.txt", sep = "\t", row.names = FALSE, quote = FALSE)




N1411_M3_anno <- Modules_detail[Modules_detail$ModuleID == "N1411_M3", ]
rownames(N1411_M3_anno) <- seq_len(nrow(N1411_M3_anno))
N1411_M3_anno <- N1411_M3_anno[,3:8]
N1411_M3_anno <- N1411_M3_anno[1:30,]
N1411_M3_anno$marker <- FALSE
N1411_M3_anno$marker[N1411_M3_anno$Symbol %in% marker_genes] <- TRUE
table(N1411_M3_anno$marker)

M1411_M3_edges <- read.table(
  "data/census_human/networks/N1411.edges.txt",
  sep = "\t",
  header = FALSE,
)
colnames(M1411_M3_edges) <- c("GeneA","GeneB","Pcor")
M1411_M3_edges <- M1411_M3_edges[M1411_M3_edges$GeneA %in% N1411_M3_anno$Gene & M1411_M3_edges$GeneB %in% N1411_M3_anno$Gene, ]
write.table(N1411_M3_anno, file = "results/Fig_2/Fig2A_N1411_M3_anno.txt", sep = "\t", row.names = FALSE, quote = FALSE)
write.table(M1411_M3_edges, file = "results/Fig_2/Fig2A_N1411_M3_edges.txt", sep = "\t", row.names = FALSE, quote = FALSE)



N0562_M1_anno <- Modules_detail[Modules_detail$ModuleID == "N0562_M1", ]
rownames(N0562_M1_anno) <- seq_len(nrow(N0562_M1_anno))
N0562_M1_anno <- N0562_M1_anno[,3:8]
N0562_M1_anno <- N0562_M1_anno[1:30,]
N0562_M1_anno$marker <- FALSE
N0562_M1_anno$marker[N0562_M1_anno$Symbol %in% marker_genes] <- TRUE
table(N0562_M1_anno$marker)

N0562_M1_edges <- read.table(
  "data/census_human/networks/N0562.edges.txt",
  sep = "\t",
  header = FALSE,
)
colnames(N0562_M1_edges) <- c("GeneA","GeneB","Pcor")
N0562_M1_edges <- N0562_M1_edges[N0562_M1_edges$GeneA %in% N0562_M1_anno$Gene & N0562_M1_edges$GeneB %in% N0562_M1_anno$Gene, ]
write.table(N0562_M1_anno, file = "results/Fig_2/Fig2A_N0562_M1_anno.txt", sep = "\t", row.names = FALSE, quote = FALSE)
write.table(N0562_M1_edges, file = "results/Fig_2/Fig2A_N0562_M1_edges.txt", sep = "\t", row.names = FALSE, quote = FALSE)



N1060_M12_anno <- Modules_detail[Modules_detail$ModuleID == "N1060_M12", ]
rownames(N1060_M12_anno) <- seq_len(nrow(N1060_M12_anno))
N1060_M12_anno <- N1060_M12_anno[,3:8]
N1060_M12_anno <- N1060_M12_anno[1:30,]
N1060_M12_anno$marker <- FALSE
N1060_M12_anno$marker[N1060_M12_anno$Symbol %in% marker_genes] <- TRUE
table(N1060_M12_anno$marker)

N1060_M12_edges <- read.table(
  "data/census_human/networks/N1060.edges.txt",
  sep = "\t",
  header = FALSE,
)
colnames(N1060_M12_edges) <- c("GeneA","GeneB","Pcor")
N1060_M12_edges <- N1060_M12_edges[N1060_M12_edges$GeneA %in% N1060_M12_anno$Gene & N1060_M12_edges$GeneB %in% N1060_M12_anno$Gene, ]
write.table(N1060_M12_anno, file = "results/Fig_2/Fig2A_N1060_M12_anno.txt", sep = "\t", row.names = FALSE, quote = FALSE)
write.table(N1060_M12_edges, file = "results/Fig_2/Fig2A_N1060_M12_edges.txt", sep = "\t", row.names = FALSE, quote = FALSE)




N1071_M10_anno <- Modules_detail[Modules_detail$ModuleID == "N1071_M10", ]
rownames(N1071_M10_anno) <- seq_len(nrow(N1071_M10_anno))
N1071_M10_anno <- N1071_M10_anno[,3:8]
N1071_M10_anno <- N1071_M10_anno[1:30,]
N1071_M10_anno$marker <- FALSE
N1071_M10_anno$marker[N1071_M10_anno$Symbol %in% marker_genes] <- TRUE
table(N1071_M10_anno$marker)

N1071_M10_edges <- read.table(
  "data/census_human/networks/N1071.edges.txt",
  sep = "\t",
  header = FALSE,
)
colnames(N1071_M10_edges) <- c("GeneA","GeneB","Pcor")
N1071_M10_edges <- N1071_M10_edges[N1071_M10_edges$GeneA %in% N1071_M10_anno$Gene & N1071_M10_edges$GeneB %in% N1071_M10_anno$Gene, ]
write.table(N1071_M10_anno, file = "results/Fig_2/Fig2A_N1071_M10_anno.txt", sep = "\t", row.names = FALSE, quote = FALSE)
write.table(N1071_M10_edges, file = "results/Fig_2/Fig2A_N1071_M10_edges.txt", sep = "\t", row.names = FALSE, quote = FALSE)



N1639_M4_anno <- Modules_detail[Modules_detail$ModuleID == "N1639_M4", ]
rownames(N1639_M4_anno) <- seq_len(nrow(N1639_M4_anno))
N1639_M4_anno <- N1639_M4_anno[,3:8]
N1639_M4_anno <- N1639_M4_anno[1:30,]
N1639_M4_anno$marker <- FALSE
N1639_M4_anno$marker[N1639_M4_anno$Symbol %in% marker_genes] <- TRUE
table(N1639_M4_anno$marker)

N1639_M4_edges <- read.table(
  "data/census_human/networks/N1639.edges.txt",
  sep = "\t",
  header = FALSE,
)
colnames(N1639_M4_edges) <- c("GeneA","GeneB","Pcor")
N1639_M4_edges <- N1639_M4_edges[N1639_M4_edges$GeneA %in% N1639_M4_anno$Gene & N1639_M4_edges$GeneB %in% N1639_M4_anno$Gene, ]
write.table(N1639_M4_anno, file = "results/Fig_2/Fig2A_N1639_M4_anno.txt", sep = "\t", row.names = FALSE, quote = FALSE)
write.table(N1639_M4_edges, file = "results/Fig_2/Fig2A_N1639_M4_edges.txt", sep = "\t", row.names = FALSE, quote = FALSE)



N1560_M5_anno <- Modules_detail[Modules_detail$ModuleID == "N1560_M5", ]
rownames(N1560_M5_anno) <- seq_len(nrow(N1560_M5_anno))
N1560_M5_anno <- N1560_M5_anno[,3:8]
N1560_M5_anno <- N1560_M5_anno[1:30,]
N1560_M5_anno$marker <- FALSE
N1560_M5_anno$marker[N1560_M5_anno$Symbol %in% marker_genes] <- TRUE
table(N1560_M5_anno$marker)

N1560_M5_edges <- read.table(
  "data/census_human/networks/N1560.edges.txt",
  sep = "\t",
  header = FALSE,
)
colnames(N1560_M5_edges) <- c("GeneA","GeneB","Pcor")
N1560_M5_edges <- N1560_M5_edges[N1560_M5_edges$GeneA %in% N1560_M5_anno$Gene & N1560_M5_edges$GeneB %in% N1560_M5_anno$Gene, ]
write.table(N1560_M5_anno, file = "results/Fig_2/Fig2A_N1560_M5_anno.txt", sep = "\t", row.names = FALSE, quote = FALSE)
write.table(N1560_M5_edges, file = "results/Fig_2/Fig2A_N1560_M5_edges.txt", sep = "\t", row.names = FALSE, quote = FALSE)





# 读取程序
Program_M19_anno <- read.table(
  "data/census_human/Pannetwork.programs.txt",
  sep = "\t",
  header = TRUE,
  quote = "",
  fill = TRUE,
  na.strings = NA,
  check.names = FALSE,
  stringsAsFactors = FALSE
)

Program_M19_anno <- Program_M19_anno[Program_M19_anno$Group == "M0019", ]
rownames(Program_M19_anno) <- seq_len(nrow(Program_M19_anno))
Program_M19_anno <- Program_M19_anno[,2:6]
Program_M19_anno <- Program_M19_anno[1:30,]
Program_M19_anno$marker <- FALSE
Program_M19_anno$marker[Program_M19_anno$Symbol %in% marker_genes] <- TRUE
table(Program_M19_anno$marker)

Program_M19_edges <- read.table(
  "data/census_human/Pannetwork.edges.txt",
  sep = "\t",
  header = TRUE,
)
Program_M19_edges <- Program_M19_edges[Program_M19_edges$Program == "M0019",]
Program_M19_edges <- Program_M19_edges[Program_M19_edges$Gene1 %in% Program_M19_anno$Gene & Program_M19_edges$Gene2 %in% Program_M19_anno$Gene, ]
Program_M19_edges <- Program_M19_edges[,c("Gene1","Gene2","WeightSum")]

write.table(Program_M19_anno, file = "results/Fig_2/Fig2A_Program_M19_anno.txt", sep = "\t", row.names = FALSE, quote = FALSE)
write.table(Program_M19_edges, file = "results/Fig_2/Fig2A_Program_M19_edges.txt", sep = "\t", row.names = FALSE, quote = FALSE)

