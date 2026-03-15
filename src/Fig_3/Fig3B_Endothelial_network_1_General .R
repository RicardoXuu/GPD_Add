
rm(list = ls())
gc()

# 尝试对 Program M65、M31、M64、M71、M241、M289进行弦图可视化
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

organ_colors_all <- c(
  "Brain" = "#1F77B4",        # 蓝色 (大脑)
  "Eye" = "#17BECF",          # 青色 (眼睛)
  "Skin" = "#FF7F0E",         # 橙色 (皮肤)
  "Heart" = "#D62728",        # 深红色 (心脏)
  #"Tonsil" = "#F7B6D2",       # 浅粉紫色 (扁桃体)
  "Thymus" = "#C5B0D5",       # 浅紫色 (胸腺)
  "Breast" = "#F781BF",       # 粉色 (乳腺)
  "Liver" = "#9467BD",        # 紫色 (肝脏)
  "Lung" = "#98DF8A",         # 浅绿色 (肺)
  "Kidney" = "#2CA02C",       # 绿色 (肾脏)
  "Spleen" = "#FF9896",       # 浅粉红 (脾脏)
  "Gut" = "#8C564B",          # 棕色 (肠道)
  "Pancreas" = "#F59E00",     # 鲜亮橙黄 (胰腺)
  "Reproduction" = "#FF9896", # 浅粉色 (生殖系统)
  #"Adrenal gland" = "#6A3D9A",# 深紫色 (肾上腺)
  "Lymph node" = "#BCBD22",   # 黄绿色 (淋巴结)
  "Adipose" = "#FFBB78",      # 浅橙色 (脂肪组织)
  "Muscle" = "#AEC7E8",       # 浅蓝色 (肌肉)
  "Blood" = "#E41A1C",        # 红色 (血液)
  "Bone marrow" = "#C49C94",  # 浅棕色 (骨髓)
  "Others" = "#D9D9D9"        # 浅灰色 (其他)
)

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




# 尝试对 Program M65、M31、M64、M71、M241、M289进行弦图可视化

# 1，绘制Program M65 的 gene list (top 30) 弦图
Program_M65_genes <- gene_programs[gene_programs$program == "M0065",]
Program_M65_genes$Symbl[Program_M65_genes$Symbl == ''] <- Program_M65_genes$Gene[Program_M65_genes$Symbl == '']

Program_M65_genes_show <- Program_M65_genes[,c(6,3)]
colnames(Program_M65_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3B_Program_M65_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M65_genes_show[1:30,],
          title = "M65: pan-ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()


# 2，绘制Program M31 的 gene list (top 30) 弦图
Program_M31_genes <- gene_programs[gene_programs$program == "M0031",]
Program_M31_genes$Symbl[Program_M31_genes$Symbl == ''] <- Program_M31_genes$Gene[Program_M31_genes$Symbl == '']

Program_M31_genes_show <- Program_M31_genes[,c(6,3)]
colnames(Program_M31_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3B_Program_M31_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M31_genes_show[1:30,],
          title = "M31: lymphatic ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()



# 3，绘制Program M64 的 gene list (top 30) 弦图
Program_M64_genes <- gene_programs[gene_programs$program == "M0064",]
Program_M64_genes$Symbl[Program_M64_genes$Symbl == ''] <- Program_M64_genes$Gene[Program_M64_genes$Symbl == '']

Program_M64_genes_show <- Program_M64_genes[,c(6,3)]
colnames(Program_M64_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3B_Program_M64_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M64_genes_show[1:30,],
          title = "M64: venous ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()



# 4，绘制Program M71 的 gene list (top 30) 弦图
Program_M71_genes <- gene_programs[gene_programs$program == "M0071",]
Program_M71_genes$Symbl[Program_M71_genes$Symbl == ''] <- Program_M71_genes$Gene[Program_M71_genes$Symbl == '']

Program_M71_genes_show <- Program_M71_genes[,c(6,3)]
colnames(Program_M71_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3B_Program_M71_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M71_genes_show[1:30,],
          title = "M71: arterial ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()


# 5，绘制Program M241 的 gene list (top 30) 弦图
Program_M241_genes <- gene_programs[gene_programs$program == "M0241",]
Program_M241_genes$Symbl[Program_M241_genes$Symbl == ''] <- Program_M241_genes$Gene[Program_M241_genes$Symbl == '']

Program_M241_genes_show <- Program_M241_genes[,c(6,3)]
colnames(Program_M241_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3B_Program_M241_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M241_genes_show[1:30,],
          title = "M241: arterial ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()



# 6，绘制Program M289 的 gene list (top 30) 弦图
Program_M289_genes <- gene_programs[gene_programs$program == "M0289",]
Program_M289_genes$Symbl[Program_M289_genes$Symbl == ''] <- Program_M289_genes$Gene[Program_M289_genes$Symbl == '']

Program_M289_genes_show <- Program_M289_genes[,c(6,3)]
colnames(Program_M289_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3B_Program_M289_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M289_genes_show[1:30,],
          title = "M289: \nBMP-activated ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()
