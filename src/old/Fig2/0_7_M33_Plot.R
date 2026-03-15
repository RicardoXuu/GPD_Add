

rm(list = ls())
gc()

# 尝试对 Program M33 进行可视化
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








# 分析 Program M33 的表达信息
Program_M33_modules2programs <- gene_modules2programs[gene_modules2programs$program == "M0033",]
rownames(Program_M33_modules2programs) <- 1:nrow(Program_M33_modules2programs)
Program_M33_modules2programs$Dataset<- "None"
for (i in 1:nrow(Program_M33_modules2programs)) {
  Program_M33_modules2programs$Dataset[i] <- gene_modules$Dataset[gene_modules$ModuleID == Program_M33_modules2programs$module[i]][1]
}
rm(i)

Program_M33_modules <- gene_modules[gene_modules$ModuleID %in% Program_M33_modules2programs$module,]

# 1，绘制Program M33 的 gene list (top 30) 弦图
Program_M33_genes <- gene_programs[gene_programs$program == "M0033",]
Program_M33_genes$Symbl[Program_M33_genes$Symbl == ''] <- Program_M33_genes$Gene[Program_M33_genes$Symbl == '']

Program_M33_genes_show <- Program_M33_genes[,c(6,3)]
colnames(Program_M33_genes_show) <- c("id","value")

source("src/demo/gp_circos.R")
pdf("figures/test/Program_M33_genes_circlize.pdf", width = 8.5, height = 8.5)
gp_circos(Program_M33_genes_show[1:30,],
          title = "M33 : \nMegakaryocyte\n", 
          #cell_type = "Megakaryocyte"
          )
# 在Ai中将部分基因标红：深红色	"#D62728"
dev.off()

# 2, 挑选合适的数据集绘制UMAP图，这些数据集最好在
# 1）原始数据中清晰的注明了包含 Megakaryocyte cell，2）提供UMAP坐标, 3）来自不同器官
table(Program_M33_modules2programs$organ)
table(Program_M33_modules2programs$Dataset)
names(table(Program_M33_modules2programs$Dataset)[table(Program_M33_modules2programs$Dataset) > 1])

marker_symbols <- c("PPBP", "PF4", "NRGN", "TREML1", "GNG11", "CAVIN2", "MYL9", "GP9")
marker_symbols_re <- c(" PPBP", " PF4", " NRGN", " TREML1", " GNG11", " CAVIN2", " MYL9", " GP9")
marker_ensembls <- marker_symbols_re
for (i in 1:length(marker_ensembls)) {
  marker_ensembls[i] <- Program_M33_modules$Gene[Program_M33_modules$Symbol == marker_symbols_re[i]][1]
}
rm(i)

result <- Program_M33_modules %>%
  group_by(ModuleID) %>%
  summarise(
    Count = sum(Symbol %in% marker_symbols_re)  # 统计 Symbol 列中匹配目标字符串的数目
  )


# 2 绘制具体模块和程序的平均表达图
# 参与绘图的模块 ：
# N1182_bone_marrow_strati_M08  N0013_TS_blood_M28  N0787_bone_marrow_bandyopadhyay_M040
# 备选模块：
#  N0435_AIDA_21Y_M08 N0040_TS_spleen_M027  N0692_lupus_pbmc_perez_27Y_M15 N0582_COVID19_pbmc_ren_M02
modules_used <- c("N1182_bone_marrow_strati_M08", "N0787_bone_marrow_bandyopadhyay_M040","N0013_TS_blood_M28", 
                  "N0435_AIDA_21Y_M08","N0040_TS_spleen_M027", 
                  "N0692_lupus_pbmc_perez_27Y_M15", "N0582_COVID19_pbmc_ren_M02")
modules_used <- gsub("_", "-", modules_used)


# 选择1 A60_bone_marrow_strati_2023 -- N1182_bone_marrow_strati -- N1182_bone_marrow_strati_M08
# https://cellxgene.cziscience.com/collections/26b5b4f6-828c-4791-b4a3-abb19e3b1952
# Prolonged cytopenia following CD19 CAR T cell therapy is linked with bone marrow infiltration of clonally expanded IFNg-expressing CD8 T cells
# fe4ed3b9-389e-4ac0-b72f-90309566dca0.rds
strati_2023 <- readRDS("data/M33_data/fe4ed3b9-389e-4ac0-b72f-90309566dca0.rds")
strati_2023@meta.data[1:5,]
DimPlot(strati_2023, reduction = "umap",
        group.by = "cell_type",
        label = T,
        label.size = 3,
        repel = F)


# 计算Program M33的全部模块在 strati_2023 中的平均表达
rna_data <- strati_2023@assays$RNA@data

module_matrix <- matrix(NA, nrow = length(Program_M33_modules2programs$module), ncol = ncol(rna_data))
rownames(module_matrix) <- Program_M33_modules2programs$module
colnames(module_matrix) <- colnames(rna_data)
print(dim(module_matrix))

for (module_id in Program_M33_modules2programs$module) {
  # 获取当前模块对应的基因
  genes_in_module <- Program_M33_modules$Gene[Program_M33_modules$ModuleID == module_id]
  
  # 检查基因是否存在于 RNA 表达矩阵中
  valid_genes <- genes_in_module[genes_in_module %in% rownames(rna_data)]
  
  if (length(valid_genes) > 0) {
    # 计算模块中基因的平均表达值
    module_matrix[module_id, ] <- colMeans(rna_data[valid_genes, , drop = FALSE])
  } else {
    # 如果没有有效基因，设置为 NA
    module_matrix[module_id, ] <- NA
    print(paste("Find zero genes in module ", module_id))
  }
}
rm(module_id, genes_in_module, valid_genes)
rm(rna_data)
gc()

# 删除 module_matrix 中全为 NA 的行
module_matrix <- module_matrix[rowSums(is.na(module_matrix)) < ncol(module_matrix), ]
print(dim(module_matrix))
module_matrix <- as(module_matrix, "dgCMatrix")

new_assay <- CreateAssayObject(counts = module_matrix)
strati_2023[["ModuleEXP"]] <- new_assay
rm(new_assay, module_matrix)
gc()


# 绘制模块的平均表达图
DefaultAssay(strati_2023) <- "ModuleEXP"
for (module in modules_used) {
  pdf(str_c("figures/M33_Exp/M33_in_N1182_Module_MeanEXP_", module, ".pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    strati_2023,
    reduction = "umap",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线版
  pdf(str_c("figures/M33_Exp/M33_in_N1182_Module_MeanEXP_", module, "_NoBorder.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    strati_2023,
    reduction = "umap",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
     #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线无图例版
  pdf(str_c("figures/M33_Exp/M33_in_N1182_Module_MeanEXP_", module, "_NoBorder_NoLegend.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    strati_2023,
    reduction = "umap",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )+NoLegend()
  print(plot)
  dev.off()
}
rm(module, plot)


# 绘制Marke基因的表达图
DefaultAssay(strati_2023) <- "RNA"
for (i in 1:length(marker_ensembls)) {
  pdf(str_c("figures/M33_Exp/M33_in_N1182_Marker_EXP_", marker_symbols[i], ".pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    strati_2023,
    reduction = "umap",
    order = TRUE,
    features = marker_ensembls[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线版
  pdf(str_c("figures/M33_Exp/M33_in_N1182_Marker_EXP_", marker_symbols[i], "_NoBorder.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    strati_2023,
    reduction = "umap",
    order = TRUE,
    features = marker_ensembls[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线无图例版
  pdf(str_c("figures/M33_Exp/M33_in_N1182_Marker_EXP_", marker_symbols[i], "_NoBorder_NoLegend.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    strati_2023,
    reduction = "umap",
    order = TRUE,
    features = marker_ensembls[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )+NoLegend()
  print(plot)
  dev.off()
}
rm(i, plot)


# 绘制 Program 本身的 平均表达图
rna_data <- strati_2023@assays$RNA@data
genes_used <- Program_M33_genes$Gene[Program_M33_genes$Gene %in% rownames(rna_data)]
genes_used_info <- Program_M33_genes[Program_M33_genes$Gene %in% rownames(rna_data), ]
rna_data <- rna_data[genes_used, ]
exp_mean <- colMeans(rna_data)

strati_2023@meta.data$Program_M33_mean <- exp_mean
rm(rna_data, genes_used, genes_used_info, exp_mean)
gc()

pdf("figures/M33_Exp/M33_in_N1182_Program_MeanEXP_M33.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  strati_2023,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N1182_Program_MeanEXP_M33_NoBorder.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  strati_2023,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(), # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N1182_Program_MeanEXP_M33_NoBorder_NoLegend.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  strati_2023,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(), # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )+NoLegend()
print(plot)
dev.off()
rm(plot)


# 绘制 Program 本身的 频次加权表达值 平均表达图
rna_data <- strati_2023@assays$RNA@data
genes_used <- Program_M33_genes$Gene[Program_M33_genes$Gene %in% rownames(rna_data)]
genes_used_info <- Program_M33_genes[Program_M33_genes$Gene %in% rownames(rna_data), ]
rna_data <- rna_data[genes_used, ]

weights <- genes_used_info$SampleNum
weights_normalized <- weights / sum(weights)
weighted_mean <- colSums(rna_data * weights_normalized)

strati_2023@meta.data$Program_M33_weighted_mean <- weighted_mean
rm(rna_data, genes_used, genes_used_info, weights, weights_normalized, weighted_mean)
gc()

pdf("figures/M33_Exp/M33_in_N1182_Program_WeightEXP_M33.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  strati_2023,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)



pdf("figures/M33_Exp/M33_in_N1182_Program_WeightEXP_M33_NoBorder.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  strati_2023,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),  # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N1182_Program_WeightEXP_M33_NoBorder_NoLegend.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  strati_2023,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),  # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )+NoLegend()
print(plot)
dev.off()
rm(plot)




# 文章提供的原始细胞类型注释
levels(strati_2023$cell_type)

# 调整过长的名称
new_levels <- levels(strati_2023$cell_type)
new_levels[new_levels == "plasmacytoid dendritic cell, human"] <- "plasmacytoid dendritic cell"
strati_2023$cell_type_new <- as.character(strati_2023$cell_type)
strati_2023$cell_type_new[strati_2023$cell_type_new == c("plasmacytoid dendritic cell, human")] = 'plasmacytoid dendritic cell'
strati_2023$cell_type_new <- factor(strati_2023$cell_type_new,
                                    levels = new_levels)
rm(new_levels)
levels(strati_2023$cell_type_new)

cell_type_colors_strati_2023 <- c(
  "hematopoietic stem cell"            = "#4E79A7",  # 柔和蓝
  "erythroid progenitor cell"          = "#F28E2B",  # 明亮橙
  "common myeloid progenitor"          = "#76B041",  # 清新绿
  "macrophage"                         = "#E15759",  # 柔和红
  "dendritic cell"                     = "#76D7C4",  # 青
  "lymphocyte"                         = "#F5B041",  # 柔和橙黄
  "megakaryocyte"                      = "#6A3D9A",  # 深紫蓝 
  "natural killer cell"                = "#FF9896",  # 浅粉
  "plasma cell"                        = "#9C755F",  # 棕
  "memory B cell"                      = "#AF7AC5",  # 紫
  "naive B cell"                       = "#F7DC6F",  # 浅亮黄
  "precursor B cell"                   = "#D62728",  # 深红
  "classical monocyte"                 = "#F4A582",  # 橙红
  "non-classical monocyte"             = "#FFD700",  # 金黄
  "small pre-B-II cell"                = "#1F618D",  # 深蓝
  "plasmacytoid dendritic cell"        = "#8C564B",  # 褐 
  "unknown"                            = "#BDC3C7"   # 浅灰
)

pdf("figures/M33_Exp/M33_in_N1182_RawAnno_Adj_All.pdf",width = 5, height = 5)
DimPlot(
  strati_2023,
  reduction = "umap",
  group.by = "cell_type_new",
  cols = cell_type_colors_strati_2023,
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    #panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = "left",  # 图例移动到图左
    legend.justification = c("left", "center"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )+
  NoLegend()
dev.off()

pdf("figures/M33_Exp/M33_in_N1182_RawAnno_Adj_All_NoBorder.pdf",width = 5, height = 5)
DimPlot(
  strati_2023,
  reduction = "umap",
  group.by = "cell_type_new",
  cols = cell_type_colors_strati_2023,
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = "left",  # 图例移动到图左
    legend.justification = c("left", "center"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )+
  NoLegend()
dev.off()


pdf("figures/M33_Exp/M33_in_N1182_RawAnno_Adj_Legend.pdf", width = 3, height = 3)
opar <- par(mar = c(0, 0, 0, 0))  # 或者 par(oma=c(0,0,0,0))
plot(
  NA, NA, type = "n",
  xlim = c(0, 1), ylim = c(0, 1),
  axes = FALSE, xlab = "", ylab = ""
)
legend(
  x = 0.95, y = 1.05,
  legend = names(cell_type_colors_strati_2023),  # 图例标签
  pch = 19,                                      # 实心圆点
  col = cell_type_colors_strati_2023,            # 点颜色
  pt.cex = 1.7,                                  # 增大点的大小
  cex = 1.1,                                       # 调整文字大小
  bty = "n",                                     # 去掉边框
  text.width = max(strwidth(names(cell_type_colors_strati_2023))) * 1.2, # 调整文字宽度
  x.intersp = -0.6,                              # 调整文字和点的水平间距
  adj = 1,                                       # 文字右对齐
  y.intersp = 0.75                                # 减小行间距
)
par(opar)  # 恢复原先的图形参数
dev.off()
rm(opar)

# 仅显示 Megakaryocyte
strati_2023$Megakaryocyte_show <- "Others"
strati_2023$Megakaryocyte_show[strati_2023$cell_type == "megakaryocyte"] <- "Megakaryocyte"
strati_2023$Megakaryocyte_show <- factor(strati_2023$Megakaryocyte_show, levels = c("Megakaryocyte", "Others"))
table(strati_2023$Megakaryocyte_show)

pdf("figures/M33_Exp/M33_in_N1182_RawAnno_Megakaryocyte.pdf",width = 5, height = 5)
DimPlot(
  strati_2023,
  reduction = "umap",
  group.by = "Megakaryocyte_show",
  order = c( "Megakaryocyte","Others"),
  cols = c("Megakaryocyte" = "#6A3D9A","Others" = "#F5F5F5"),
  label = F,
  pt.size = 0.5
  ) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    #panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0.05),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )
dev.off()

pdf("figures/M33_Exp/M33_in_N1182_RawAnno_Megakaryocyte_NoBorder.pdf",width = 5, height = 5)
DimPlot(
  strati_2023,
  reduction = "umap",
  group.by = "Megakaryocyte_show",
  order = c( "Megakaryocyte","Others"),
  cols = c("Megakaryocyte" = "#6A3D9A","Others" = "#F5F5F5"),
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0.05),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )
dev.off()



rm(strati_2023, cell_type_colors_strati_2023)
gc()


















# 选择2 A27_bone_marrow_bandyopadhyay_2024 -- N0787_bone_marrow_bandyopadhyay -- N0787_bone_marrow_bandyopadhyay_M040
# https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE253355
# Mapping the cellular biogeography of human bone marrow niches using single-cell transcriptomics and proteomic imaging
# GSE253355_Normal_Bone_Marrow_Atlas_Seurat_SB_v2.rds

bandyopadhyay_2024 <- readRDS("data/M33_data/GSE253355_Normal_Bone_Marrow_Atlas_Seurat_SB_v2.rds")
bandyopadhyay_2024@meta.data[1:5,]
DimPlot(bandyopadhyay_2024, reduction = "UMAP_dim30",
        group.by = "cluster_anno_l2",
        label = T,
        label.size = 3,
        repel = T)
# 注意！！由于bandyopadhyay_2024使用的是Symbol而非 Ensembl ID, 因此需要将Program_M33_modules中的基因转换为Symbol


# 计算Program M33的全部模块在 bandyopadhyay_2024 中的平均表达
rna_data <- bandyopadhyay_2024@assays$RNA@data

module_matrix <- matrix(NA, nrow = length(Program_M33_modules2programs$module), ncol = ncol(rna_data))
rownames(module_matrix) <- Program_M33_modules2programs$module
colnames(module_matrix) <- colnames(rna_data)
print(dim(module_matrix))

for (module_id in Program_M33_modules2programs$module) {
  # 获取当前模块对应的基因
  # 由于 bandyopadhyay_2024 使用的是Symbol而非 Ensembl ID, 因此需要将Program_M33_modules中的基因转换为Symbol
  module <- Program_M33_modules[Program_M33_modules$ModuleID == module_id,]
  genes_in_module <- module$Gene
  for (gene in genes_in_module) {
    if(module$Symbol[module$Gene == gene] != "") {
      genes_in_module[genes_in_module == gene] <- gsub(" ", "", module$Symbol[module$Gene == gene])
    }
  }
  rm(module, gene)
  # 检查基因是否存在于 RNA 表达矩阵中
  valid_genes <- genes_in_module[genes_in_module %in% rownames(rna_data)]
  
  if (length(valid_genes) > 0) {
    # 计算模块中基因的平均表达值
    module_matrix[module_id, ] <- colMeans(rna_data[valid_genes, , drop = FALSE])
  } else {
    # 如果没有有效基因，设置为 NA
    module_matrix[module_id, ] <- NA
    print(paste("Find zero genes in module ", module_id))
  }
}
rm(module_id, genes_in_module, valid_genes)
rm(rna_data)
gc()

# 删除 module_matrix 中全为 NA 的行
module_matrix <- module_matrix[rowSums(is.na(module_matrix)) < ncol(module_matrix), ]
print(dim(module_matrix))
module_matrix <- as(module_matrix, "dgCMatrix")

new_assay <- CreateAssayObject(counts = module_matrix)
bandyopadhyay_2024[["ModuleEXP"]] <- new_assay
rm(new_assay, module_matrix)
gc()


# 绘制模块的平均表达图
DefaultAssay(bandyopadhyay_2024) <- "ModuleEXP"
for (module in modules_used) {
  pdf(str_c("figures/M33_Exp/M33_in_N0787_Module_MeanEXP_", module, ".pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    bandyopadhyay_2024,
    reduction = "UMAP_dim30",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线版
  pdf(str_c("figures/M33_Exp/M33_in_N0787_Module_MeanEXP_", module, "_NoBorder.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    bandyopadhyay_2024,
    reduction = "UMAP_dim30",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线无图例版
  pdf(str_c("figures/M33_Exp/M33_in_N0787_Module_MeanEXP_", module, "_NoBorder_NoLegend.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    bandyopadhyay_2024,
    reduction = "UMAP_dim30",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )+NoLegend()
  print(plot)
  dev.off()
}
rm(module, plot)


# 绘制Marke基因的表达图
DefaultAssay(bandyopadhyay_2024) <- "RNA"
for (i in 1:length(marker_symbols)) {
  pdf(str_c("figures/M33_Exp/M33_in_N0787_Marker_EXP_", marker_symbols[i], ".pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    bandyopadhyay_2024,
    reduction = "UMAP_dim30",
    order = TRUE,
    features = marker_symbols[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线版
  pdf(str_c("figures/M33_Exp/M33_in_N0787_Marker_EXP_", marker_symbols[i], "_NoBorder.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    bandyopadhyay_2024,
    reduction = "UMAP_dim30",
    order = TRUE,
    features = marker_symbols[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线无图例版
  pdf(str_c("figures/M33_Exp/M33_in_N0787_Marker_EXP_", marker_symbols[i], "_NoBorder_NoLegend.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    bandyopadhyay_2024,
    reduction = "UMAP_dim30",
    order = TRUE,
    features = marker_symbols[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )+NoLegend()
  print(plot)
  dev.off()
}
rm(i, plot)


# 绘制 Program 本身的 平均表达图
rna_data <- bandyopadhyay_2024@assays$RNA@data
genes_used <- gsub("^ ","", Program_M33_genes$Symbl)[gsub("^ ","", Program_M33_genes$Symbl) %in% rownames(rna_data)]
genes_used_info <- Program_M33_genes[gsub("^ ","", Program_M33_genes$Symbl) %in% rownames(rna_data), ]
rna_data <- rna_data[genes_used, ]
exp_mean <- colMeans(rna_data)

bandyopadhyay_2024@meta.data$Program_M33_mean <- exp_mean
rm(rna_data, genes_used, genes_used_info, exp_mean)
gc()

pdf("figures/M33_Exp/M33_in_N0787_Program_MeanEXP_M33.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N0787_Program_MeanEXP_M33_NoBorder.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(), # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N0787_Program_MeanEXP_M33_NoBorder_NoLegend.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(), # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )+NoLegend()
print(plot)
dev.off()
rm(plot)


# 绘制 Program 本身的 频次加权表达值 平均表达图
rna_data <- bandyopadhyay_2024@assays$RNA@data
genes_used <- gsub("^ ","", Program_M33_genes$Symbl)[gsub("^ ","", Program_M33_genes$Symbl) %in% rownames(rna_data)]
genes_used_info <- Program_M33_genes[gsub("^ ","", Program_M33_genes$Symbl) %in% rownames(rna_data), ]
rna_data <- rna_data[genes_used, ]

weights <- genes_used_info$SampleNum
weights_normalized <- weights / sum(weights)
weighted_mean <- colSums(rna_data * weights_normalized)

bandyopadhyay_2024@meta.data$Program_M33_weighted_mean <- weighted_mean
rm(rna_data, genes_used, genes_used_info, weights, weights_normalized, weighted_mean)
gc()

pdf("figures/M33_Exp/M33_in_N0787_Program_WeightEXP_M33.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N0787_Program_WeightEXP_M33_NoBorder.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),  # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N0787_Program_WeightEXP_M33_NoBorder_NoLegend.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),  # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )+NoLegend()
print(plot)
dev.off()
rm(plot)



# 文章提供的原始细胞类型注释
levels(bandyopadhyay_2024$cluster_anno_l1)
levels(bandyopadhyay_2024$cluster_anno_l2)

# 在cluster_anno_l1的基础上找出 cluster_anno_l2 中的 Megakaryocyte 和其他属于 Meg/E 的细胞
bandyopadhyay_2024$new_cell_type <- as.character(bandyopadhyay_2024$cluster_anno_l1)
bandyopadhyay_2024$new_cell_type[bandyopadhyay_2024$cluster_anno_l2 == "Megakaryocyte"] <- "Megakaryocyte"
bandyopadhyay_2024$new_cell_type[bandyopadhyay_2024$cluster_anno_l2 == "Erythroblast"] <- "Erythroblast"
bandyopadhyay_2024$new_cell_type[bandyopadhyay_2024$cluster_anno_l2 == "Late Erythroid"] <- "Late Erythroid"
bandyopadhyay_2024$new_cell_type[bandyopadhyay_2024$cluster_anno_l2 == "RBC"] <- "RBC"

table(bandyopadhyay_2024$new_cell_type)

cell_type_colors_bandyopadhyay_2024 <- c(
  "Lymphoid"       = "#F5B041",  # 与 strati_2023 "lymphocyte" 接近
  "Mesenchymal"    = "#8C564B",  # 新褐色
  "Myeloid"        = "#E15759",  # 与 strati_2023 "macrophage" (红系) 保持近似
  "Late Erythroid" = "#F28E2B",  # 与 "erythroid progenitor cell" 接近
  "Muscle"         = "#76D7C4",  # 青
  "HSPC"           = "#4E79A7",  # 与 "hematopoietic stem cell" 保持一致
  "Endothelial"    = "#AF7AC5",  # 紫
  "RBC"            = "#D62728",  # 深红
  "Erythroblast"   = "#F7DC6F",  # 浅亮黄
  "Megakaryocyte"  = "#6A3D9A"   # 深紫蓝，必须保持不变
)

pdf("figures/M33_Exp/M33_in_N0787_RawAnno_Adj_All.pdf",width = 5, height = 5)
DimPlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  group.by = "new_cell_type",
  order = c("Megakaryocyte"),
  cols = cell_type_colors_bandyopadhyay_2024,
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    #panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = "left",  # 图例移动到图左
    legend.justification = c("left", "center"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )+
  guides(
    color = guide_legend(
      ncol = 1,                    # 图例一列显示
      override.aes = list(size = 3),  # 设置图例点的大小为1
      label.position = "left",        # 图例标签显示在左侧
    )
  )+ NoLegend()
dev.off()

pdf("figures/M33_Exp/M33_in_N0787_RawAnno_Adj_All_NoBorder.pdf",width = 5, height = 5)
DimPlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  group.by = "new_cell_type",
  order = c("Megakaryocyte"),
  cols = cell_type_colors_bandyopadhyay_2024,
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = "left",  # 图例移动到图左
    legend.justification = c("left", "center"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )+
  guides(
    color = guide_legend(
      ncol = 1,                    # 图例一列显示
      override.aes = list(size = 3),  # 设置图例点的大小为1
      label.position = "left",        # 图例标签显示在左侧
    )
  )+ NoLegend()
dev.off()


pdf("figures/M33_Exp/M33_in_N0787_RawAnno_Adj_Legend.pdf", width = 3, height = 3)
opar <- par(mar = c(0, 0, 0, 0))  # 或者 par(oma=c(0,0,0,0))
plot(
  NA, NA, type = "n",
  xlim = c(0, 1), ylim = c(0, 1),
  axes = FALSE, xlab = "", ylab = ""
)
legend(
  x = 0.95, y = 1.05,
  legend = names(cell_type_colors_bandyopadhyay_2024),  # 图例标签
  pch = 19,                                      # 实心圆点
  col = cell_type_colors_bandyopadhyay_2024,            # 点颜色
  pt.cex = 1.7,                                  # 增大点的大小
  cex = 1.1,                                       # 调整文字大小
  bty = "n",                                     # 去掉边框
  text.width = max(strwidth(names(cell_type_colors_bandyopadhyay_2024))) * 1.2, # 调整文字宽度
  x.intersp = -0.6,                              # 调整文字和点的水平间距
  adj = 1,                                       # 文字右对齐
  y.intersp = 0.75                                # 减小行间距
)
par(opar)  # 恢复原先的图形参数
dev.off()
rm(opar)




# 仅显示 Megakaryocyte
bandyopadhyay_2024$Megakaryocyte_show <- "Others"
bandyopadhyay_2024$Megakaryocyte_show[bandyopadhyay_2024$cluster_anno_l2 == "Megakaryocyte"] <- "Megakaryocyte"
bandyopadhyay_2024$Megakaryocyte_show <- factor(bandyopadhyay_2024$Megakaryocyte_show, levels = c("Megakaryocyte", "Others"))
table(bandyopadhyay_2024$Megakaryocyte_show)

pdf("figures/M33_Exp/M33_in_N0787_RawAnno_Megakaryocyte.pdf",width = 5, height = 5)
DimPlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  group.by = "Megakaryocyte_show",
  order = c( "Megakaryocyte","Others"),
  cols = c("Megakaryocyte" = "#6A3D9A","Others" = "#F5F5F5"),
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    #panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )
dev.off()

pdf("figures/M33_Exp/M33_in_N0787_RawAnno_Megakaryocyte_NoBorder.pdf",width = 5, height = 5)
DimPlot(
  bandyopadhyay_2024,
  reduction = "UMAP_dim30",
  group.by = "Megakaryocyte_show",
  order = c( "Megakaryocyte","Others"),
  cols = c("Megakaryocyte" = "#6A3D9A","Others" = "#F5F5F5"),
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )
dev.off()


rm(bandyopadhyay_2024, cell_type_colors_bandyopadhyay_2024)
gc()








# 选择3 A09_Tabula_Sapiens : Blood -- N0013_TS_blood -- N0013_TS_blood_M28
# https://cellxgene.cziscience.com/collections/e5f58829-1a66-40b5-a624-9046778e74f5
# The Tabula Sapiens: A multiple-organ, single-cell transcriptomic atlas of humans
# 582149d8-2a8f-44cf-9605-337b8ca8d518.rds

tabula_sapiens_blood <- readRDS("data/M33_data/582149d8-2a8f-44cf-9605-337b8ca8d518.rds")
tabula_sapiens_blood@meta.data[1:5,]
DimPlot(tabula_sapiens_blood,
        reduction = "umap",
        group.by = "cell_type",
        label = T,
        label.size = 3,
        repel = F)



# 计算Program M33的全部模块在 tabula_sapiens_blood 中的平均表达
rna_data <- tabula_sapiens_blood@assays$RNA@data

module_matrix <- matrix(NA, nrow = length(Program_M33_modules2programs$module), ncol = ncol(rna_data))
rownames(module_matrix) <- Program_M33_modules2programs$module
colnames(module_matrix) <- colnames(rna_data)
print(dim(module_matrix))

for (module_id in Program_M33_modules2programs$module) {
  # 获取当前模块对应的基因
  genes_in_module <- Program_M33_modules$Gene[Program_M33_modules$ModuleID == module_id]
  
  # 检查基因是否存在于 RNA 表达矩阵中
  valid_genes <- genes_in_module[genes_in_module %in% rownames(rna_data)]
  
  if (length(valid_genes) > 0) {
    # 计算模块中基因的平均表达值
    module_matrix[module_id, ] <- colMeans(rna_data[valid_genes, , drop = FALSE])
  } else {
    # 如果没有有效基因，设置为 NA
    module_matrix[module_id, ] <- NA
    print(paste("Find zero genes in module ", module_id))
  }
}
rm(module_id, genes_in_module, valid_genes)
rm(rna_data)
gc()

# 删除 module_matrix 中全为 NA 的行
module_matrix <- module_matrix[rowSums(is.na(module_matrix)) < ncol(module_matrix), ]
print(dim(module_matrix))
module_matrix <- as(module_matrix, "dgCMatrix")

new_assay <- CreateAssayObject(counts = module_matrix)
tabula_sapiens_blood[["ModuleEXP"]] <- new_assay
rm(new_assay, module_matrix)
gc()


# 绘制模块的平均表达图
DefaultAssay(tabula_sapiens_blood) <- "ModuleEXP"
for (module in modules_used) {
  pdf(str_c("figures/M33_Exp/M33_in_N0013_Module_MeanEXP_", module, ".pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    tabula_sapiens_blood,
    reduction = "umap",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线版
  pdf(str_c("figures/M33_Exp/M33_in_N0013_Module_MeanEXP_", module, "_NoBorder.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    tabula_sapiens_blood,
    reduction = "umap",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线无图例版
  pdf(str_c("figures/M33_Exp/M33_in_N0013_Module_MeanEXP_", module, "_NoBorder_NoLegend.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    tabula_sapiens_blood,
    reduction = "umap",
    order = TRUE,
    features = module,
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )+NoLegend()
  print(plot)
  dev.off()
}
rm(module, plot)


# 绘制Marke基因的表达图
DefaultAssay(tabula_sapiens_blood) <- "RNA"
for (i in 1:length(marker_ensembls)) {
  pdf(str_c("figures/M33_Exp/M33_in_N0013_Marker_EXP_", marker_symbols[i], ".pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    tabula_sapiens_blood,
    reduction = "umap",
    order = TRUE,
    features = marker_ensembls[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线版
  pdf(str_c("figures/M33_Exp/M33_in_N0013_Marker_EXP_", marker_symbols[i], "_NoBorder.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    tabula_sapiens_blood,
    reduction = "umap",
    order = TRUE,
    features = marker_ensembls[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )
  print(plot)
  dev.off()
  
  # 无框线无图例版
  pdf(str_c("figures/M33_Exp/M33_in_N0013_Marker_EXP_", marker_symbols[i], "_NoBorder_NoLegend.pdf"),width = 5, height = 5)
  plot <- FeaturePlot(
    tabula_sapiens_blood,
    reduction = "umap",
    order = TRUE,
    features = marker_ensembls[i],
    pt.size = 0.5,
    cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
  ) +
    ggtitle(label = NULL) +
    theme_minimal() +
    theme(
      axis.text = element_blank(),  # 移除刻度标签
      axis.ticks = element_blank(),  # 移除刻度线
      axis.line = element_blank(),  # 移除坐标轴线
      axis.title = element_blank(),  # 移除坐标轴标题
      panel.grid = element_blank(),  # 移除网格线
      #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
      panel.border = element_blank(),  # 移除外框线
      legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
      legend.position = c(1, 0),  # 图例移动到图内右下角
      legend.justification = c("right", "bottom"),  # 图例对齐方式
      legend.key.height = unit(0.5, "cm"),  # 调整图例高度
      legend.key.width = unit(0.5, "cm")  # 调整图例宽度
    ) +
    scale_color_gradient(
      guide = guide_colorbar(
        ticks.colour = "black",  # 刻度线颜色
        frame.colour = "black",  # 添加外框线颜色
        frame.linewidth = 0.5    # 设置外框线宽度
      ),
      low = "#FFFAFA",
      high = "red",
      name = "",  # 图例标题
      labels = function(x) sprintf("%.1f", x)  # 保留一位小数
    )+NoLegend()
  print(plot)
  dev.off()
}
rm(i, plot)


# 绘制 Program 本身的 平均表达图
rna_data <- tabula_sapiens_blood@assays$RNA@data
genes_used <- Program_M33_genes$Gene[Program_M33_genes$Gene %in% rownames(rna_data)]
genes_used_info <- Program_M33_genes[Program_M33_genes$Gene %in% rownames(rna_data), ]
rna_data <- rna_data[genes_used, ]
exp_mean <- colMeans(rna_data)

tabula_sapiens_blood@meta.data$Program_M33_mean <- exp_mean
rm(rna_data, genes_used, genes_used_info, exp_mean)
gc()

pdf("figures/M33_Exp/M33_in_N0013_Program_MeanEXP_M33.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  tabula_sapiens_blood,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N0013_Program_MeanEXP_M33_NoBorder.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  tabula_sapiens_blood,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(), # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N0013_Program_MeanEXP_M33_NoBorder_NoLegend.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  tabula_sapiens_blood,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(), # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )+NoLegend()
print(plot)
dev.off()
rm(plot)


# 绘制 Program 本身的 频次加权表达值 平均表达图
rna_data <- tabula_sapiens_blood@assays$RNA@data
genes_used <- Program_M33_genes$Gene[Program_M33_genes$Gene %in% rownames(rna_data)]
genes_used_info <- Program_M33_genes[Program_M33_genes$Gene %in% rownames(rna_data), ]
rna_data <- rna_data[genes_used, ]

weights <- genes_used_info$SampleNum
weights_normalized <- weights / sum(weights)
weighted_mean <- colSums(rna_data * weights_normalized)

tabula_sapiens_blood@meta.data$Program_M33_weighted_mean <- weighted_mean
rm(rna_data, genes_used, genes_used_info, weights, weights_normalized, weighted_mean)
gc()

pdf("figures/M33_Exp/M33_in_N0013_Program_WeightEXP_M33.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  tabula_sapiens_blood,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)


pdf("figures/M33_Exp/M33_in_N0013_Program_WeightEXP_M33_NoBorder.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  tabula_sapiens_blood,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),  # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )
print(plot)
dev.off()
rm(plot)

pdf("figures/M33_Exp/M33_in_N0013_Program_WeightEXP_M33_NoBorder_NoLegend.pdf",width = 5, height = 5)
plot <- FeaturePlot(
  tabula_sapiens_blood,
  reduction = "umap",
  order = TRUE,
  features = "Program_M33_weighted_mean",
  pt.size = 0.5,
  cols = c("#FFFAFA", "red")  # 浅灰色到深红色渐变
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),  # 移除外框线
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  ) +
  scale_color_gradient(
    guide = guide_colorbar(
      ticks.colour = "black",  # 刻度线颜色
      frame.colour = "black",  # 添加外框线颜色
      frame.linewidth = 0.5    # 设置外框线宽度
    ),
    low = "#FFFAFA",
    high = "red",
    name = "",  # 图例标题
    labels = function(x) sprintf("%.1f", x)  # 保留一位小数
  )+NoLegend()
print(plot)
dev.off()
rm(plot)




# 文章提供的原始细胞类型注释
levels(tabula_sapiens_blood$cell_type)
# 在此基础上合并不同的 alpha-beta T 细胞 和 monocyte 来简洁注释
cell_type_mapping_1 <- c(
  "CD4-positive, alpha-beta T cell",
  "CD8-positive, alpha-beta T cell",
  "naive thymus-derived CD4-positive, alpha-beta T cell"
)
cell_type_mapping_2 <- c(
  "monocyte",
  "classical monocyte",
  "non-classical monocyte",
  "intermediate monocyte"
)

tabula_sapiens_blood$new_cell_type <- as.character(tabula_sapiens_blood$cell_type)
tabula_sapiens_blood$new_cell_type[tabula_sapiens_blood$cell_type %in% cell_type_mapping_1] <- "alpha-beta T cell"
tabula_sapiens_blood$new_cell_type[tabula_sapiens_blood$cell_type %in% cell_type_mapping_2] <- "monocyte"
rm(cell_type_mapping_1, cell_type_mapping_2)
table(tabula_sapiens_blood$new_cell_type)


cell_type_colors_tabula_sapiens_blood <- c(
  "monocyte"                     = "#F4A582",  # 与 strati 中 "classical monocyte" 相同
  "mature NK T cell"             = "#1F618D",  # 深蓝
  "platelet"                     = "#6A3D9A",  # 与 "megakaryocyte" 相同
  "plasma cell"                  = "#9C755F",  # 与 strati 一致
  "alpha-beta T cell"            = "#F5B041",  # 与 "lymphocyte"/"Lymphoid" 相似
  "neutrophil"                   = "#E15759",  # 与 "macrophage" 类似红系
  "erythrocyte"                  = "#D62728",  # 深红 (与 RBC 一致)
  "hematopoietic stem cell"      = "#4E79A7",  # 与前面一致
  "B cell"                       = "#59A14F",  # 新增草绿
  "natural killer cell"          = "#E377C2",  # 浅粉
  "myeloid dendritic cell"       = "#AF7AC5",  # 紫
  "regulatory T cell"            = "#C49C94",  # 浅灰
  "hematopoietic precursor cell" = "#76B041",  # 绿 (与 common myeloid progenitor 类似)
  "macrophage"                   = "#F7DC6F",  # 浅亮黄
  "plasmacytoid dendritic cell"  = "#8C564B",  # 褐
  "basophil"                     = "#2CA02C",  # 亮绿
  "common myeloid progenitor"    = "#8C6D31"   # 深棕
)





pdf("figures/M33_Exp/M33_in_N0013_RawAnno_Adj_All.pdf",width = 5, height = 5)
DimPlot(
  tabula_sapiens_blood,
  reduction = "umap",
  group.by = "new_cell_type",
  cols = cell_type_colors_tabula_sapiens_blood,
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    #panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = "left",  # 图例移动到图左
    legend.justification = c("left", "center"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )+
  guides(
    color = guide_legend(
      ncol = 1,                    # 图例一列显示
      override.aes = list(size = 3),  # 设置图例点的大小为1
      label.position = "left",        # 图例标签显示在左侧
    )
  ) +NoLegend()
dev.off()


pdf("figures/M33_Exp/M33_in_N0013_RawAnno_Adj_All_NoBorder.pdf",width = 5, height = 5)
DimPlot(
  tabula_sapiens_blood,
  reduction = "umap",
  group.by = "new_cell_type",
  cols = cell_type_colors_tabula_sapiens_blood,
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = "left",  # 图例移动到图左
    legend.justification = c("left", "center"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )+
  guides(
    color = guide_legend(
      ncol = 1,                    # 图例一列显示
      override.aes = list(size = 3),  # 设置图例点的大小为1
      label.position = "left",        # 图例标签显示在左侧
    )
  ) +NoLegend()
dev.off()


pdf("figures/M33_Exp/M33_in_N0013_RawAnno_Adj_Legend.pdf", width = 3, height = 3)
opar <- par(mar = c(0, 0, 0, 0))  # 或者 par(oma=c(0,0,0,0))
plot(
  NA, NA, type = "n",
  xlim = c(0, 1), ylim = c(0, 1),
  axes = FALSE, xlab = "", ylab = ""
)
legend(
  x = 0.95, y = 1.05,
  legend = names(cell_type_colors_tabula_sapiens_blood),  # 图例标签
  pch = 19,                                      # 实心圆点
  col = cell_type_colors_tabula_sapiens_blood,            # 点颜色
  pt.cex = 1.7,                                  # 增大点的大小
  cex = 1.1,                                       # 调整文字大小
  bty = "n",                                     # 去掉边框
  text.width = max(strwidth(names(cell_type_colors_tabula_sapiens_blood))) * 1.2, # 调整文字宽度
  x.intersp = -0.6,                              # 调整文字和点的水平间距
  adj = 1,                                       # 文字右对齐
  y.intersp = 0.75                                # 减小行间距
)
par(opar)  # 恢复原先的图形参数
dev.off()
rm(opar)





# 仅显示 Platelet
tabula_sapiens_blood$Platelet_show <- "Others"
tabula_sapiens_blood$Platelet_show[tabula_sapiens_blood$cell_type == "platelet"] <- "Platelet"
tabula_sapiens_blood$Platelet_show <- factor(tabula_sapiens_blood$Platelet_show, levels = c("Platelet", "Others"))
table(tabula_sapiens_blood$Platelet_show)

pdf("figures/M33_Exp/M33_in_N0013_RawAnno_Platelet.pdf",width = 5, height = 5)
DimPlot(
  tabula_sapiens_blood,
  reduction = "umap",
  group.by = "Platelet_show",
  order = c( "Platelet","Others"),
  cols = c("Platelet" = "#6A3D9A","Others" = "#F5F5F5"),
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    #panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0.05),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )
dev.off()

pdf("figures/M33_Exp/M33_in_N0013_RawAnno_Platelet_NoBorder.pdf",width = 5, height = 5)
DimPlot(
  tabula_sapiens_blood,
  reduction = "umap",
  group.by = "Platelet_show",
  order = c( "Platelet","Others"),
  cols = c("Platelet" = "#6A3D9A","Others" = "#F5F5F5"),
  label = F,
  pt.size = 0.5
) +
  ggtitle(label = NULL) +
  theme_minimal() +
  theme(
    axis.text = element_blank(),  # 移除刻度标签
    axis.ticks = element_blank(),  # 移除刻度线
    axis.line = element_blank(),  # 移除坐标轴线
    axis.title = element_blank(),  # 移除坐标轴标题
    panel.grid = element_blank(),  # 移除网格线
    #panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加外框线
    panel.border = element_blank(),
    legend.text = element_text(colour = "black", size = 10),  # 放大图例刻度的字号
    legend.position = c(1, 0.05),  # 图例移动到图内右下角
    legend.justification = c("right", "bottom"),  # 图例对齐方式
    legend.key.height = unit(0.5, "cm"),  # 调整图例高度
    legend.key.width = unit(0.5, "cm")  # 调整图例宽度
  )
dev.off()



rm(tabula_sapiens_blood, cell_type_colors_tabula_sapiens_blood)
gc()





















# 备选n A10_AIDA : 21-year-old -- N0435_AIDA_21Y -- N0435_AIDA_21Y_M08
# https://cellxgene.cziscience.com/collections/ced320a1-29f3-47c1-a735-513c7084d508
# Single-cell analysis of human diversity in circulating immune cells
# 2a99fd19-9a29-48c3-9d65-47467fd7cefe.rds
# aida <- readRDS("data/M33_data/2a99fd19-9a29-48c3-9d65-47467fd7cefe.rds")
# table(aida@meta.data$development_stage)
# aida <- subset(aida, development_stage == c("21-year-old stage"))
# gc()
# aida@meta.data[1:5,]
# DimPlot(aida, reduction = "umap",
#         group.by = "cell_type",
#         label = T,
#         label.size = 3,
#         repel = F)
# 
# rm(aida)
# gc()


# 备选n A09_Tabula_Sapiens : Spleen -- N0040_TS_spleen -- N0040_TS_spleen_M027
# https://cellxgene.cziscience.com/collections/e5f58829-1a66-40b5-a624-9046778e74f5
# The Tabula Sapiens: A multiple-organ, single-cell transcriptomic atlas of humans
# 582149d8-2a8f-44cf-9605-337b8ca8d518.rds
# tabula_sapiens_spleen <- readRDS("data/M33_data/93d9a18c-cb87-4dd6-a9b1-0ddf9f09a2d5.rds")
# tabula_sapiens_spleen@meta.data[1:5,]
# table(tabula_sapiens_spleen$cell_type)
# DimPlot(tabula_sapiens_spleen,
#         reduction = "umap",
#         group.by = "cell_type",
#         label = T,
#         label.size = 3,
#         repel = F)
# 
# rm(tabula_sapiens_spleen)
# gc()


# 备选n A23_lupus_blood_perez_2022 -- N0692_lupus_pbmc_perez_27Y -- N0692_lupus_pbmc_perez_27Y_M15
# https://cellxgene.cziscience.com/collections/436154da-bcf1-4130-9c8b-120ff9a888f2
# Single-cell RNA-seq reveals cell type–specific molecular and genetic associations to lupus
# 4532eea4-24b7-461a-93f5-fe437ee96f0a.h5ad


# 备选n A21_covid19_blood_ren_2021 -- N0582_COVID19_pbmc_ren -- N0582_COVID19_pbmc_ren_M02
# https://cellxgene.cziscience.com/collections/0a839c4b-10d0-4d64-9272-684c49a2c8ba
# COVID-19 immune features revealed by a large-scale single-cell transcriptome atlas
# 5a0bdb01-35ab-475f-b185-ddd136521e4c.h5ad




rm(list =ls())
gc()



