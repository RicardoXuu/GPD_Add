


rm(list = ls())
gc()


# 尝试对 DCs (树突状细胞 dendritic cells ) Programs 进行可视化 M41, M18, M21, M87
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


# 读取 modules 
gene_modules <- read.table("data/human_gene_programs/freeze6/gep.gene.annotation.txt",
                           header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
gene_modules <- gene_modules[,-11]
gc()


Raw_Run <- unique(gene_modules$Dataset)

# 读取组织信息
tissue_origins <- read.table("data/human_gene_programs/freeze6/tissue.origins.txt", 
                             header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA")
colnames(tissue_origins) <- c("run","organ")

# 添加共表达网络的全称
tissue_origins <- tissue_origins[tissue_origins$run%in%gsub("^(N[0-9]+)_.*$", "\\1", Raw_Run),]
for (i in 1:nrow(tissue_origins)) {
  tissue_origins$Dataset[i] <- grep(str_c("^",tissue_origins$run[i]), Raw_Run, value = TRUE)
  
}
rm(i, Raw_Run)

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
  "adrenal gland" = "Adrenal gland",
  "esophagus" = "Others",
  "gallbaldder" = "Others",
  "liver" = "Liver",
  "pleura" = "Others",
  "thyroid gland" = "Others",
  "tonsil" = "Tonsil",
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
tissue_origins$organ <- factor(tissue_origins$organ, levels = c("Brain", "Eye", "Skin", "Heart", "Tonsil", "Thymus",
                                                                "Breast", "Liver", "Lung", "Kidney", "Spleen", "Gut",
                                                                "Pancreas", "Reproduction", "Adrenal gland", "Lymph node",
                                                                "Adipose", "Muscle", "Blood", "Bone marrow", "Others")
)



# 读取 modules 和 programs 的对应信息
gene_modules2programs <- read.table("data/human_gene_programs/freeze6/Pannetwork.modules.txt",
                                    header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_modules2programs) <- c("module","program")

# 读取 programs (含注释信息的为Pannetwork.programs.txt, 不含的为 Pannetwork.clusters.txt）
gene_programs <- read.table("data/human_gene_programs/freeze6/Pannetwork.programs.txt",
                            header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
gene_programs <- gene_programs[,-9]
colnames(gene_programs)[1] <- c("program")
gc()
table(gene_programs$Group)

# 读取 programs 的注释信息
gene_programs_annotation <- read.xlsx("data/human_gene_programs/freeze6/Pannetwork.freeze6_Add_CatInfo.xlsx", sheet = 4)


# 读取针对每个 programs 提取的Top module
gene_programs_top_modules <- read.table("data/human_gene_programs/freeze6/reduced.top100.gep_network_0.15.txt",
                                        header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_programs_top_modules) <- c("moduleA","moduleB","jaccard_index")
gene_programs_top_modules <- unique(c(gene_programs_top_modules$moduleA, gene_programs_top_modules$moduleB))

# 将信息添加到 gene_modules2programs
gene_modules2programs$used_in_heatmap <- gene_modules2programs$module %in% gene_programs_top_modules
table(gene_modules2programs$used_in_heatmap)
rm(gene_programs_top_modules)


# 加入 器官信息
gene_modules2programs$run <- sub("_.*", "", gene_modules2programs$module)
for (i in 1:nrow(gene_modules2programs)) {
  gene_modules2programs$organ[i] <- as.character(tissue_origins$organ[tissue_origins$run == gene_modules2programs$run[i]])
}
rm(i)
table(gene_modules2programs$organ)


# 加入 programs 注释信息
sort_info <- gene_programs_annotation[gene_programs_annotation$Program %in% unique(gene_modules2programs$program),c(1:4)]
colnames(sort_info)[1] <- "program" 
gene_modules2programs <- merge(gene_modules2programs, sort_info, by = "program",sort = F)

gene_modules2programs$program <- factor(gene_modules2programs$program, levels = unique(gene_modules2programs$program)) 
gene_modules2programs$organ <- factor(gene_modules2programs$organ, levels = levels(tissue_origins$organ))

gene_modules2programs <- gene_modules2programs[order(
  as.numeric(gene_modules2programs$program),  # 先按 program 排序
  as.numeric(gene_modules2programs$organ) # 再按 organ 的因子顺序排序
), ]








# M41 : type 1 classical DCs (cDC1) 
Program_M41_modules2programs <- gene_modules2programs[gene_modules2programs$program == "M0041", ]
rownames(Program_M41_modules2programs) <- 1:nrow(Program_M41_modules2programs)
Program_M41_modules2programs$Dataset <- "None"
for (i in 1:nrow(Program_M41_modules2programs)) {
  Program_M41_modules2programs$Dataset[i] <- gene_modules$Dataset[gene_modules$ModuleID == Program_M41_modules2programs$module[i]][1]
}
rm(i)

Program_M41_modules <- gene_modules[gene_modules$ModuleID %in% Program_M41_modules2programs$module, ]

Program_M41_genes <- gene_programs[gene_programs$program == "M0041", ]
Program_M41_genes$Symbl[Program_M41_genes$Symbl == ''] <- Program_M41_genes$Gene[Program_M41_genes$Symbl == '']
Program_M41_genes_show <- Program_M41_genes[, c(6, 3)]
colnames(Program_M41_genes_show) <- c("id", "value")

source("src/demo/gp_circos.R")
pdf("figures/test/Program_M0041_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M41_genes_show[1:30, ],
          title = "M41 : cDC1\n")
dev.off()


M41_marker_symbol <- c("CLEC9A", "C1orf54", "WDFY4")
M41_marker_symbol_re <- paste0(" ", M41_marker_symbol)
M41_marker_ensembl <- M41_marker_symbol_re

for (i in 1:length(M41_marker_ensembl)) {
  M41_marker_ensembl[i] <- Program_M41_modules$Gene[Program_M41_modules$Symbol == M41_marker_symbol_re[i]][1]
}
rm(i)





# M18 : type 2 classical DCs (cDC2)
Program_M18_modules2programs <- gene_modules2programs[gene_modules2programs$program == "M0018", ]
rownames(Program_M18_modules2programs) <- 1:nrow(Program_M18_modules2programs)
Program_M18_modules2programs$Dataset <- "None"
for (i in 1:nrow(Program_M18_modules2programs)) {
  Program_M18_modules2programs$Dataset[i] <- gene_modules$Dataset[gene_modules$ModuleID == Program_M18_modules2programs$module[i]][1]
}
rm(i)

Program_M18_modules <- gene_modules[gene_modules$ModuleID %in% Program_M18_modules2programs$module, ]

Program_M18_genes <- gene_programs[gene_programs$program == "M0018", ]
Program_M18_genes$Symbl[Program_M18_genes$Symbl == ''] <- Program_M18_genes$Gene[Program_M18_genes$Symbl == '']
Program_M18_genes_show <- Program_M18_genes[, c(6, 3)]
colnames(Program_M18_genes_show) <- c("id", "value")

source("src/demo/gp_circos.R")
pdf("figures/test/Program_M0018_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M18_genes_show[1:30, ],
          title = "M18 : cDC2\n")
dev.off()


M18_marker_symbol <- c("CD1C", "FCER1A", "CLEC10A")
M18_marker_symbol_re <- paste0(" ", M18_marker_symbol)
M18_marker_ensembl <- M18_marker_symbol_re

for (i in 1:length(M18_marker_ensembl)) {
  M18_marker_ensembl[i] <- Program_M18_modules$Gene[Program_M18_modules$Symbol == M18_marker_symbol_re[i]][1]
}
rm(i)




# M21 : plasmacytoid DCs (pDC)
Program_M21_modules2programs <- gene_modules2programs[gene_modules2programs$program == "M0021", ]
rownames(Program_M21_modules2programs) <- 1:nrow(Program_M21_modules2programs)
Program_M21_modules2programs$Dataset <- "None"
for (i in 1:nrow(Program_M21_modules2programs)) {
  Program_M21_modules2programs$Dataset[i] <- gene_modules$Dataset[gene_modules$ModuleID == Program_M21_modules2programs$module[i]][1]
}
rm(i)

Program_M21_modules <- gene_modules[gene_modules$ModuleID %in% Program_M21_modules2programs$module, ]

Program_M21_genes <- gene_programs[gene_programs$program == "M0021", ]
Program_M21_genes$Symbl[Program_M21_genes$Symbl == ''] <- Program_M21_genes$Gene[Program_M21_genes$Symbl == '']
Program_M21_genes_show <- Program_M21_genes[, c(6, 3)]
colnames(Program_M21_genes_show) <- c("id", "value")

source("src/demo/gp_circos.R")
pdf("figures/test/Program_M0021_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M21_genes_show[1:30, ],
          title = "M21 : pDC\n")
dev.off()

M21_marker_symbol <- c("LILRA4", "CLEC4C", "IL3RA")
M21_marker_symbol_re <- paste0(" ", M21_marker_symbol)
M21_marker_ensembl <- M21_marker_symbol_re

for (i in 1:length(M21_marker_ensembl)) {
  M21_marker_ensembl[i] <- Program_M21_modules$Gene[Program_M21_modules$Symbol == M21_marker_symbol_re[i]][1]
}
rm(i)




# M87 : mature DCs enriched in immunoregulatory molecules (mRegDC)
Program_M87_modules2programs <- gene_modules2programs[gene_modules2programs$program == "M0087", ]
rownames(Program_M87_modules2programs) <- 1:nrow(Program_M87_modules2programs)
Program_M87_modules2programs$Dataset <- "None"
for (i in 1:nrow(Program_M87_modules2programs)) {
  Program_M87_modules2programs$Dataset[i] <- gene_modules$Dataset[gene_modules$ModuleID == Program_M87_modules2programs$module[i]][1]
}
rm(i)

Program_M87_modules <- gene_modules[gene_modules$ModuleID %in% Program_M87_modules2programs$module, ]

Program_M87_genes <- gene_programs[gene_programs$program == "M0087", ]
Program_M87_genes$Symbl[Program_M87_genes$Symbl == ''] <- Program_M87_genes$Gene[Program_M87_genes$Symbl == '']
Program_M87_genes_show <- Program_M87_genes[, c(6, 3)]
colnames(Program_M87_genes_show) <- c("id", "value")

source("src/demo/gp_circos.R")
pdf("figures/test/Program_M0087_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M87_genes_show[1:30, ],
          title = "M87 : \nmRegDC\n")
dev.off()


M87_marker_symbol <- c("LAMP3", "FSCN1", "CCL22")
M87_marker_symbol_re <- paste0(" ", M87_marker_symbol)
M87_marker_ensembl <- M87_marker_symbol_re

for (i in 1:length(M87_marker_ensembl)) {
  M87_marker_ensembl[i] <- Program_M87_modules$Gene[Program_M87_modules$Symbol == M87_marker_symbol_re[i]][1]
}
rm(i)






# 统计上述Programs中的模块器官来源
# 详见 Fig1/0_5_show_tissue_module.R




rm(list = ls())
gc()
