
rm(list = ls())
gc()

# 尝试对 Program M51、M206、M223、M325、M641、M892、M404 进行弦图可视化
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




# 尝试对 Program M51、M206、M223、M325、M641、M892、M404 进行弦图可视化

# 1，绘制Program M51 的 gene list (top 30) 弦图
Program_M51_genes <- gene_programs[gene_programs$program == "M0051",]
Program_M51_genes$Symbl[Program_M51_genes$Symbl == ''] <- Program_M51_genes$Gene[Program_M51_genes$Symbl == '']

Program_M51_genes_show <- Program_M51_genes[,c(6,3)]
colnames(Program_M51_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3C_Program_M51_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M51_genes_show[1:30,],
          title = "M51: cerebral ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()


# 2，绘制Program M206 的 gene list (top 30) 弦图
Program_M206_genes <- gene_programs[gene_programs$program == "M0206",]
Program_M206_genes$Symbl[Program_M206_genes$Symbl == ''] <- Program_M206_genes$Gene[Program_M206_genes$Symbl == '']

Program_M206_genes_show <- Program_M206_genes[,c(6,3)]
colnames(Program_M206_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3C_Program_M206_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M206_genes_show[1:30,],
          title = "M206: \nendocardial cells\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()



# 3，绘制Program M223 的 gene list (top 30) 弦图
Program_M223_genes <- gene_programs[gene_programs$program == "M0223",]
Program_M223_genes$Symbl[Program_M223_genes$Symbl == ''] <- Program_M223_genes$Gene[Program_M223_genes$Symbl == '']

Program_M223_genes_show <- Program_M223_genes[,c(6,3)]
colnames(Program_M223_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3C_Program_M223_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M223_genes_show[1:30,],
          title = "M223: \nglomerular capillary ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()


# 尝试对 Program M51、M206、M223、M325、M641、M892、M404 进行弦图可视化

# 4，绘制Program M325 的 gene list (top 30) 弦图
Program_M325_genes <- gene_programs[gene_programs$program == "M0325",]
Program_M325_genes$Symbl[Program_M325_genes$Symbl == ''] <- Program_M325_genes$Gene[Program_M325_genes$Symbl == '']

Program_M325_genes_show <- Program_M325_genes[,c(6,3)]
colnames(Program_M325_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3C_Program_M325_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M325_genes_show[1:30,],
          title = "M325: \nafferent arterioles ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()


# 5，绘制Program M641 的 gene list (top 30) 弦图
Program_M641_genes <- gene_programs[gene_programs$program == "M0641",]
Program_M641_genes$Symbl[Program_M641_genes$Symbl == ''] <- Program_M641_genes$Gene[Program_M641_genes$Symbl == '']

Program_M641_genes_show <- Program_M641_genes[,c(6,3)]
colnames(Program_M641_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3C_Program_M641_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M641_genes_show[1:30,],
          title = "M641: \nafferent arterioles ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()



# 6，绘制Program M892 的 gene list (top 30) 弦图
Program_M892_genes <- gene_programs[gene_programs$program == "M0892",]
Program_M892_genes$Symbl[Program_M892_genes$Symbl == ''] <- Program_M892_genes$Gene[Program_M892_genes$Symbl == '']

Program_M892_genes_show <- Program_M892_genes[,c(6,3)]
colnames(Program_M892_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3C_Program_M892_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M892_genes_show[1:30,],
          title = "M892: \nascending vasa\nrecta ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()


# 7，绘制Program M404 的 gene list (top 30) 弦图
Program_M404_genes <- gene_programs[gene_programs$program == "M0404",]
Program_M404_genes$Symbl[Program_M404_genes$Symbl == ''] <- Program_M404_genes$Gene[Program_M404_genes$Symbl == '']

Program_M404_genes_show <- Program_M404_genes[,c(6,3)]
colnames(Program_M404_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/Fig_3/Fig3C_Program_M404_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M404_genes_show[1:30,],
          title = "M404: \ndescending vasa\nrecta ECs\n", 
)
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()
