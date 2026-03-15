

rm(list = ls())
gc()

# 尝试对 Program M19 进行可视化
library(Seurat)
library(dplyr)
library(Matrix) 

library(pheatmap)
library(ggplot2)
library(stringr)
library(openxlsx)
library(reshape2)
library(ComplexHeatmap)
library(colorspace)
library(grid)
library(circlize)



# 读取来自全部网络的全部 modules 
gene_modules <- read.table("data/census_human/gep.gene.annotation.txt",
                           header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
gene_modules <- gene_modules[,-11]
gc()


# 读取组织信息
tissue_origins <- read.table("data/census_human/tissue.origins.txt", 
                             header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA")
colnames(tissue_origins) <- c("run","organ")
table(tissue_origins$organ)
sort(unique(tissue_origins$organ))

# 人工矫正匹配
tissue_origins$organ <- dplyr::recode(
  tissue_origins$organ,
  "blood" = "Blood",
  "lung" = "Lung",
  "atlas" = "Others",
  "adipose" = "Adipose",
  "bladder" = "Others",
  "bone marrow" = "Bone marrow",
  "eye" = "Eye",
  "heart" = "Heart",
  "kidney" = "Kidney",
  "gut" = "Gut",
  "breast" = "Breast",
  "muscle" = "Muscle",
  "pancreas" = "Pancreas",
  "reproduction" = "Reproduction",
  "saliva" = "Others",
  "skin" = "Skin",
  "spleen" = "Spleen",
  "thymus" = "Thymus",
  "tongue" = "Others",
  "trachea" = "Others",
  "vasculature" = "Others",
  "brain" = "Brain",
  "lymph node" = "Lymph node",
  "adrenal gland" = "Others",
  "esophagus" = "Others",
  "gallbaldder" = "Others",
  "liver" = "Liver",
  "pleura" = "Others",
  "thyroid gland" = "Others",
  "tonsil" = "Others",
  "periodontitis" = "Others",
  "hamstring tendon" = "Others",
  "limb" = "Others",
  "submandibular gland" = "Others",
  "milk" = "Others",
  "reproductive system" = "Reproduction",
  "nose" = "Others",
  "exocrine gland" = "Others",
  "mucosa" = "Others",
  .default = "Others"  # 未匹配的归为 Others
)

# 查看矫正结果
table(tissue_origins$organ)

# 对器官按照从上到下排序
tissue_origins$organ <- factor(tissue_origins$organ, levels = c("Brain", "Eye", "Skin", "Heart", "Thymus", "Breast", 
                                                                "Liver", "Lung", "Kidney", "Spleen", "Gut", "Pancreas", 
                                                                "Reproduction", "Lymph node", "Adipose", "Muscle", "Blood", "Bone marrow", 
                                                                "Others")
)


# 为gene_moduels添加组织信息。
for (dataset in unique(gene_modules$Dataset)) {
  if (! dataset %in% tissue_origins$run) {
    cat(paste0("Warning: Dataset ", dataset, " not found in tissue_origins!\n"))
  }
  gene_modules$organ[gene_modules$Dataset == dataset] <- as.character(tissue_origins$organ[tissue_origins$run == dataset]) 
}
rm(dataset)
table(gene_modules$organ)


# 读取 modules 和 programs 的对应信息，仅使用图1中随机选择过的modules
gene_programs_top_modules <- read.table("data/Pannetwork.modules.top100_selected.txt",
                                        header = T,quote = "",sep = "\t")

# 读取 programs 的注释信息，仅前100的注释。
gene_programs_annotation <- read.xlsx("data/Human.GPD.xlsx", sheet = 4)
colnames(gene_programs_annotation)[3] <- "program"

# 读取 programs的基因组成信息
gene_programs <- read.table("data/census_human/Pannetwork.programs.txt",
                            header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_programs)[1] <- c("program")

gc()


# 分析 Program M19 pDC 的表达信息
Program_M19_modules <- gene_programs_top_modules[gene_programs_top_modules$program == "M0019",]
rownames(Program_M19_modules) <- 1:nrow(Program_M19_modules)
Program_M19_modules$Dataset<- "None"
for (i in 1:nrow(Program_M19_modules)) {
  Program_M19_modules$Dataset[i] <- gene_modules$Dataset[gene_modules$ModuleID == Program_M19_modules$module[i]][1]
}
rm(i)

Program_M19_modules <- gene_modules[gene_modules$ModuleID %in% Program_M19_modules$module,]

# 1，绘制Program M19 的 gene list (top 30) 弦图
Program_M19_genes <- gene_programs[gene_programs$program == "M0019",]
Program_M19_genes$Symbl[Program_M19_genes$Symbl == ''] <- Program_M19_genes$Gene[Program_M19_genes$Symbl == '']

Program_M19_genes_show <- Program_M19_genes[,c(6,3)]
colnames(Program_M19_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_2/Fig2A_Program_M19_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M19_genes_show[1:30,],
          title = "M19: pDC\n", 
          #cell_type = "pDC"
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()





