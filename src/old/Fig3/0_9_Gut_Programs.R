

rm(list = ls())
gc()


# 尝试对 Gut Cell 相关的部分 Programs 进行可视化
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



# 参考数据集
# https://cellxgene.cziscience.com/collections/e33ffcd3-7cbf-4b8c-b0f4-85587ad5019a
# Cells of the human intestinal tract mapped across space and time 
# 97eaf591-644f-4c5b-ad31-ee730ce1e9e9.rds

# 整理 Gut Cell 相关的 Programs
Programs_Gut_all <- c(
  "M0044", "M0253", "M0509",           # Epithelial cell
  "M0222", "M0822", "M0890", "M0891",  # Enterocytes
  "M0566", "M0778", "M1185",           # Colonocyte
  "M0315", "M0529",                    # BEST4+ epithelial cells
  "M0201", "M1285",                    # Goblet cells
  "M0621", "M0747", "M1184", "M1199",  # Intestinal stem cells
  "M0186", "M0301", "M0660", "M1120", "M1170", "M1291", "M1337",  # Enteroendocrine cells
  "M0769",                             # Paneth cells
  "M0283",                             # Tuft cells
  "M0722", "M1165",                    # Colonocyte & TA
  "M0866",                             # Progenitor
  "M1108",                             # Proximal progenitor
  "M1011", "M1338",                    # Microfold cell
  "M0570"                              # Foveolar cell
)

# 其中文章提到的Programs
Programs_Gut_used <-  c(
  "M0044", "M0253", "M0509",           # Epithelial cell
  "M0222", "M0822", "M0890", "M0891",  # Enterocytes
  "M0566", "M0778",                    # Colonocyte
  "M0315", "M0529",                    # BEST4+ epithelial cells
  "M0201", "M1285",                    # Goblet cells
  "M0621", "M0747", "M1184", "M1199",  # Intestinal stem cells
  "M0186", "M0301", "M0660", "M1120", "M1170", "M1291", "M1337",  # Enteroendocrine cells
  "M0769",                             # Paneth cells
  "M0283"                              # Tuft cells
)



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


# 读取 programs 的GO富集信息
gene_programs_go <- read.xlsx("data/human_gene_programs/freeze6/Pannetwork.freeze6_Add_CatInfo.xlsx", sheet = 2)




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





##################.
# 绘制上述 programs 的Top Gene 弦图
# 定义标题模板
Programs_Gut_all
Programs_Gut_Titles <- c(
  "Epithelial cell", "Epithelial cell", "Epithelial cell",
  "Enterocytes", "Enterocytes", "Enterocytes", "Enterocytes",
  "Colonocyte", "Colonocyte", "Colonocyte",
  "BEST4+ epithelial cells", "BEST4+ epithelial cells",
  "Goblet cells", "Goblet cells",
  "Intestinal stem cells", "Intestinal stem cells", "Intestinal stem cells", "Intestinal stem cells",
  "Enteroendocrine cells", "Enteroendocrine cells", "Enteroendocrine cells", "Enteroendocrine cells", 
  "Enteroendocrine cells", "Enteroendocrine cells", "Enteroendocrine cells",
  "Paneth cells",
  "Tuft cells",
  "Colonocyte & TA", "Colonocyte & TA",
  "Progenitor",
  "Proximal progenitor",
  "Microfold cell", "Microfold cell",
  "Foveolar cell"
)

# 绘制弦图 
# 在Ai中将部分基因标红：深红色	"#D62728"
source("src/demo/gp_circos.R")
for (i in seq_along(Programs_Gut_all)) {
  program <- Programs_Gut_all[i]
  title <- paste0(gsub("M0+", "M", program), " :\n", Programs_Gut_Titles[i], "\n")  
  
  program_data <- gene_programs[gene_programs$program == program, ]
  program_data$Symbl[program_data$Symbl == ""] <- program_data$Gene[program_data$Symbl == ""]
  program_data_show <- program_data[, c(6, 3)]
  colnames(program_data_show) <- c("id", "value")
  if (nrow(program_data_show) > 30) {
    program_data_show <- program_data_show[1:30, ]
  }
  # 绘制 PDF
  pdf(paste0("figures/test/Program_", program, "_genes_circlize.pdf"), width = 8.5, height = 8.5)
  gp_circos(program_data_show,
            title = title)
  dev.off()
}
rm(i, program, title, program_data, program_data_show, Programs_Gut_Titles)





##################.
# 参考数据集 Elmentaite_2021
# https://cellxgene.cziscience.com/collections/e33ffcd3-7cbf-4b8c-b0f4-85587ad5019a
# Cells of the human intestinal tract mapped across space and time 
# 97eaf591-644f-4c5b-ad31-ee730ce1e9e9.rds
elmentaite_2021 <- readRDS("data/Gut_data/97eaf591-644f-4c5b-ad31-ee730ce1e9e9.rds")
elmentaite_2021
elmentaite_2021@meta.data[1:5,]

# 根据category 设计配色并可视化
levels(elmentaite_2021$category)
category_colors_elmentaite_2021 <- c(
  "B cells"         = "#59A14F",  # 与 tabula_sapiens_blood 中的 B cells 一致
  "Endothelial"     = "#AF7AC5",  # 与 bandyopadhyay_2024 中的 Endothelial 一致
  "Epithelial"      = "#2B83BA",  # 与 strati_2023 中的 "erythroid progenitor cell" 颜色一致
  "Mesenchymal"     = "#8C564B",  # 与 bandyopadhyay_2024 的 Mesenchymal 保持一致
  "Myeloid"         = "#E6550D",  # 与所有组中的 "Myeloid"/"macrophage" 一致
  "Neuronal"        = "#8E44AD",  # 新的紫色，避免重复
  "Plasma cells"    = "#9C755F",  # 与所有组中的 Plasma cell 保持一致
  "Red blood cells" = "#D62728",  # 与 RBC 和 erythrocyte 一致
  "T cells"         = "#F5B041"   # 与 strati_2023 和 bandyopadhyay_2024 中的 lymphocyte/T cells 一致
)

pdf("figures/Gut_cell/Elmentaite_2021_Total_RawAnno_All.pdf",width = 5, height = 5)
DimPlot(
  elmentaite_2021,
  reduction = "umap",
  group.by = "category",
  cols = category_colors_elmentaite_2021,
  label = F,
  pt.size = 0.1,
  raster = F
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


pdf("figures/Gut_cell/Elmentaite_2021_Total_RawAnno_All_NoBorder.pdf",width = 5, height = 5)
DimPlot(
  elmentaite_2021,
  reduction = "umap",
  group.by = "category",
  cols = category_colors_elmentaite_2021,
  label = F,
  pt.size = 0.1,
  raster = F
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


pdf("figures/Gut_cell/Elmentaite_2021_Total_RawAnno_All_Legend.pdf", width = 3, height = 3)
opar <- par(mar = c(0, 0, 0, 0))  # 或者 par(oma=c(0,0,0,0))
plot(
  NA, NA, type = "n",
  xlim = c(0, 1), ylim = c(0, 1),
  axes = FALSE, xlab = "", ylab = ""
)
legend(
  x = 0.95, y = 1.05,
  legend = names(category_colors_elmentaite_2021),  # 图例标签
  pch = 19,                                      # 实心圆点
  col = category_colors_elmentaite_2021,            # 点颜色
  pt.cex = 1.7,                                  # 增大点的大小
  cex = 1.1,                                       # 调整文字大小
  bty = "n",                                     # 去掉边框
  text.width = max(strwidth(names(category_colors_elmentaite_2021))) * 1.2, # 调整文字宽度
  x.intersp = -0.6,                              # 调整文字和点的水平间距
  adj = 1,                                       # 文字右对齐
  y.intersp = 0.75                                # 减小行间距
)
par(opar)  # 恢复原先的图形参数
dev.off()
rm(opar)



# 分别计算上述Program的平均表达和频次加权表达。

# 平均表达
rna_data <- elmentaite_2021@assays$RNA@data  
program_means <- list()
for (program in Programs_Gut_all) {
  genes_used <- gene_programs$Gene[gene_programs$program == program]
  genes_used <- genes_used[genes_used %in% rownames(rna_data)]
  
  if (length(genes_used) > 0) {
    exp_mean <- colMeans(rna_data[genes_used, , drop = FALSE])
    program_means[[program]] <- exp_mean
  } else {
    program_means[[program]] <- rep(NA, ncol(rna_data))
    warning(paste("No valid genes found for program:", program))
  }
}

for (program in Programs_Gut_all) {
  elmentaite_2021@meta.data[[paste0(program, "_mean")]] <- program_means[[program]]
}
rm(rna_data, program_means, program, genes_used, exp_mean)
gc()


# 频次加权表达
rna_data <- elmentaite_2021@assays$RNA@data
program_weighted_means <- list()
for (program in Programs_Gut_all) {
  genes_used_info <- gene_programs[gene_programs$program == program, ]
  genes_used <- genes_used_info$Gene[genes_used_info$Gene %in% rownames(rna_data)]
  genes_used_info <- genes_used_info[genes_used_info$Gene %in% rownames(rna_data), ]
  
  if (length(genes_used) > 0) {
    rna_data_subset <- rna_data[genes_used, , drop = FALSE]
    weights <- genes_used_info$SampleNum
    weights_normalized <- weights / sum(weights)
    weighted_mean <- colSums(rna_data_subset * weights_normalized)
    program_weighted_means[[program]] <- weighted_mean
  } else {
    program_weighted_means[[program]] <- rep(NA, ncol(rna_data))
    warning(paste("No valid genes found for program:", program))
  }
}

for (program in Programs_Gut_all) {
  elmentaite_2021@meta.data[[paste0(program, "_weighted_mean")]] <- program_weighted_means[[program]]
}
rm(rna_data, program_weighted_means, program, genes_used, genes_used_info, weights, weights_normalized, rna_data_subset, weighted_mean)
gc()




# 保存可视化结果
for (program in Programs_Gut_all) {
  feature_name <- paste0(program, "_mean")
  pdf(file = paste0("figures/Gut_cell/", program, "_in_Elmentaite_2021_Total_Program_MeanEXP_NoBorder.pdf"), width = 5, height = 5)
  plot <- FeaturePlot(
    elmentaite_2021,
    reduction = "umap",
    order = TRUE,
    features = feature_name,
    pt.size = 0.3,
    raster = FALSE,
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
  
  pdf(file = paste0("figures/Gut_cell/", program, "_in_Elmentaite_2021_Total_Program_MeanEXP_NoBorder_NoLegend.pdf"), width = 5, height = 5)
  plot <- FeaturePlot(
    elmentaite_2021,
    reduction = "umap",
    order = TRUE,
    features = feature_name,
    pt.size = 0.3,
    raster = FALSE,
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

# 清理变量
rm(plot, program, feature_name)




for (program in Programs_Gut_all) {
  feature_name <- paste0(program, "_weighted_mean")
  pdf(file = paste0("figures/Gut_cell/", program, "_in_Elmentaite_2021_Total_Program_WeightEXP_NoBorder.pdf"), width = 5, height = 5)
  plot <- FeaturePlot(
    elmentaite_2021,
    reduction = "umap",
    order = TRUE,
    features = feature_name,
    pt.size = 0.3,
    raster = FALSE,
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
  
  pdf(file = paste0("figures/Gut_cell/", program, "_in_Elmentaite_2021_Total_Program_WeightEXP_NoBorder_NoLegend.pdf"), width = 5, height = 5)
  plot <- FeaturePlot(
    elmentaite_2021,
    reduction = "umap",
    order = TRUE,
    features = feature_name,
    pt.size = 0.3,
    raster = FALSE,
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

# 清理变量
rm(plot, program, feature_name)



#rm(elmentaite_Epithelial)
#gc()
#elmentaite_2021 <- readRDS("data/Gut_data/97eaf591-644f-4c5b-ad31-ee730ce1e9e9.rds")

# 提取 Epithelial cells
elmentaite_Epithelial <- subset(elmentaite_2021, category == "Epithelial")
rm(elmentaite_2021)
gc()

# 修正细胞类型
table(elmentaite_Epithelial$author_cell_type)[table(elmentaite_Epithelial$author_cell_type) > 0]
elmentaite_Epithelial$new_cell_type <- as.character(elmentaite_Epithelial$author_cell_type)
# 将三种Progenitor统一修正为Progenitor
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "Progenitor (NEUROG3+)"] <- "Progenitor"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "Proximal progenitor"] <- "Progenitor"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "Distal progenitor"] <- "Progenitor"
# 将10种肠道内分泌细胞统一修正为 Enteroendocrine cell
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "D cells (SST+)"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "EC cells (NPW+)"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "EC cells (TAC1+)"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "EECs"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "I cells (CCK+)"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "K cells (GIP+)"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "L cells (PYY+)"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "M/X cells (MLN/GHRL+)"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "N cells (NTS+)"] <- "Enteroendocrine cell"
elmentaite_Epithelial$new_cell_type[elmentaite_Epithelial$new_cell_type == "Œ≤ cells (INS+)"] <- "Enteroendocrine cell"
# 添加factor
elmentaite_Epithelial$new_cell_type <- factor(elmentaite_Epithelial$new_cell_type, levels = c("BEST2+ Goblet cell",
                                                                                              "BEST4+ epithelial",
                                                                                              "CLDN10+ cells",
                                                                                              "Colonocyte",
                                                                                              "Enterocyte",
                                                                                              "Enteroendocrine cell",
                                                                                              "Goblet cell",
                                                                                              "Microfold cell",
                                                                                              "Paneth",
                                                                                              "Progenitor",
                                                                                              "Stem cells",
                                                                                              "TA",
                                                                                              "Tuft")
)
table(elmentaite_Epithelial$new_cell_type)



# 根据UMAP坐标优化掉那些离散的点
umap_y_max <- 11
umap_y_min <- -5
umap_x_max <- 1

elmentaite_Epithelial <- elmentaite_Epithelial[,elmentaite_Epithelial@reductions$umap@cell.embeddings[,1] < umap_x_max]
elmentaite_Epithelial <- elmentaite_Epithelial[,elmentaite_Epithelial@reductions$umap@cell.embeddings[,2] < umap_y_max]
elmentaite_Epithelial <- elmentaite_Epithelial[,elmentaite_Epithelial@reductions$umap@cell.embeddings[,2] > umap_y_min]
rm(umap_y_max, umap_y_min, umap_x_max)


# 根据 new_cell_type 设计配色并可视化
levels(elmentaite_Epithelial$new_cell_type)
table(elmentaite_Epithelial$new_cell_type)

cell_type_colors_elmentaite_epithelial <- c(
  "BEST2+ Goblet cell" = "#FEC44F",       # 柔和亮黄（BEST2+ 杯状细胞）
  "BEST4+ epithelial" = "#A7C957",        # 清新浅绿（BEST4+ 上皮细胞）
  "CLDN10+ cells" = "#E3A587",            # 柔和浅棕（CLDN10+ 细胞）
  "Colonocyte" = "#D2B48C",               # 柔和浅棕（结肠细胞）
  "Enterocyte" = "#88CFFA",               # 柔和浅蓝（肠上皮细胞）
  "Enteroendocrine cell" = "#B3E1AF",     # 柔和青绿（肠内分泌细胞）
  "Goblet cell" = "#C27BA0",              # 柔和紫红（杯状细胞）
  "Microfold cell" = "#FF5050",           # 鲜艳正红（微皱褶细胞）
  "Paneth" = "#9C27B0",                   # 柔和紫色（潘氏细胞）
  "Progenitor" = "#607D8B",               # 柔和蓝灰（祖细胞）
  "Stem cells" = "#E5D4A8",               # 柔和米黄（干细胞） 
  "TA" = "#FFA07A",                       # 柔和珊瑚橙（瞬时扩增细胞）
  "Tuft" = "#FABFD2"                      # 柔和浅粉（缨状细胞）
)

pdf("figures/Gut_cell/Elmentaite_2021_Epithelial_RawAnno_Adj_All.pdf",width = 8.4, height = 10)
DimPlot(
  elmentaite_Epithelial,
  reduction = "umap",
  group.by = "new_cell_type",
  cols = cell_type_colors_elmentaite_epithelial,
  label = F,
  order = c("Paneth", "Enteroendocrine cell", "Goblet cell", "Microfold cell", "Stem cells","Enterocyte",
            "TA", "Tuft", "BEST2+ Goblet cell", "BEST4+ epithelial", "CLDN10+ cells", "Colonocyte"),
  pt.size = 1,
  raster = F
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


pdf("figures/Gut_cell/Elmentaite_2021_Epithelial_RawAnno_Adj_All_NoBorder.pdf",width = 8.4, height = 10)
DimPlot(
  elmentaite_Epithelial,
  reduction = "umap",
  group.by = "new_cell_type",
  cols = cell_type_colors_elmentaite_epithelial,
  label = F,
  order = c("Paneth", "Enteroendocrine cell", "Goblet cell", "Microfold cell", "Stem cells","Enterocyte",
            "TA", "Tuft", "BEST2+ Goblet cell", "BEST4+ epithelial", "CLDN10+ cells", "Colonocyte"),
  pt.size = 1,
  raster = F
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


pdf("figures/Gut_cell/Elmentaite_2021_Epithelial_RawAnno_Adj_All_Legend.pdf", width = 3, height = 3)
opar <- par(mar = c(0, 0, 0, 0))  # 设置边距
plot(
  NA, NA, type = "n",
  xlim = c(0, 1), ylim = c(0, 1),
  axes = FALSE, xlab = "", ylab = ""
)
legend(
  x = 0.05, y = 1,                                   # 调整图例的位置
  legend = names(cell_type_colors_elmentaite_epithelial),  # 图例标签
  pch = 19,                                          # 实心圆点
  col = cell_type_colors_elmentaite_epithelial,      # 点颜色
  pt.cex = 1.7,                                      # 增大点的大小
  cex = 1.1,                                         # 调整文字大小
  bty = "n",                                         # 去掉边框
  text.width = 0,                                    # 文字宽度不设置偏移
  x.intersp = 1,                                     # 增加点与文字的水平间距
  adj = 0,                                           # 文字左对齐
  y.intersp = 0.8                                   # 减小行间距
)
par(opar)  # 恢复原先的图形参数
dev.off()
rm(opar)








# 分别计算上述Program的平均表达和频次加权表达。

# 平均表达
rna_data <- elmentaite_Epithelial@assays$RNA@data  
program_means <- list()
for (program in Programs_Gut_all) {
  genes_used <- gene_programs$Gene[gene_programs$program == program]
  genes_used <- genes_used[genes_used %in% rownames(rna_data)]
  
  if (length(genes_used) > 0) {
    exp_mean <- colMeans(rna_data[genes_used, , drop = FALSE])
    program_means[[program]] <- exp_mean
  } else {
    program_means[[program]] <- rep(NA, ncol(rna_data))
    warning(paste("No valid genes found for program:", program))
  }
}

for (program in Programs_Gut_all) {
  elmentaite_Epithelial@meta.data[[paste0(program, "_mean")]] <- program_means[[program]]
}
rm(rna_data, program_means, program, genes_used, exp_mean)
gc()


# 频次加权表达
rna_data <- elmentaite_Epithelial@assays$RNA@data
program_weighted_means <- list()
for (program in Programs_Gut_all) {
  genes_used_info <- gene_programs[gene_programs$program == program, ]
  genes_used <- genes_used_info$Gene[genes_used_info$Gene %in% rownames(rna_data)]
  genes_used_info <- genes_used_info[genes_used_info$Gene %in% rownames(rna_data), ]
  
  if (length(genes_used) > 0) {
    rna_data_subset <- rna_data[genes_used, , drop = FALSE]
    weights <- genes_used_info$SampleNum
    weights_normalized <- weights / sum(weights)
    weighted_mean <- colSums(rna_data_subset * weights_normalized)
    program_weighted_means[[program]] <- weighted_mean
  } else {
    program_weighted_means[[program]] <- rep(NA, ncol(rna_data))
    warning(paste("No valid genes found for program:", program))
  }
}

for (program in Programs_Gut_all) {
  elmentaite_Epithelial@meta.data[[paste0(program, "_weighted_mean")]] <- program_weighted_means[[program]]
}
rm(rna_data, program_weighted_means, program, genes_used, genes_used_info, weights, weights_normalized, rna_data_subset, weighted_mean)
gc()




# 保存可视化结果
for (program in Programs_Gut_all) {
  feature_name <- paste0(program, "_mean")
  pdf(file = paste0("figures/Gut_cell/", program, "_in_Elmentaite_2021_Epithelial_Program_MeanEXP_NoBorder.pdf"), width = 4.2, height = 5)
  plot <- FeaturePlot(
    elmentaite_Epithelial,
    reduction = "umap",
    order = TRUE,
    features = feature_name,
    pt.size = 1,
    raster = FALSE,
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
  
  pdf(file = paste0("figures/Gut_cell/", program, "_in_Elmentaite_2021_Epithelial_Program_MeanEXP_NoBorder_NoLegend.pdf"), width = 4.2, height = 5)
  plot <- FeaturePlot(
    elmentaite_Epithelial,
    reduction = "umap",
    order = TRUE,
    features = feature_name,
    pt.size = 1,
    raster = FALSE,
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

# 清理变量
rm(plot, program, feature_name)




for (program in Programs_Gut_all) {
  feature_name <- paste0(program, "_weighted_mean")
  pdf(file = paste0("figures/Gut_cell/", program, "_in_Elmentaite_2021_Epithelial_Program_WeightEXP_NoBorder.pdf"), width = 4.2, height = 5)
  plot <- FeaturePlot(
    elmentaite_Epithelial,
    reduction = "umap",
    order = TRUE,
    features = feature_name,
    pt.size = 1,
    raster = FALSE,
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
  
  pdf(file = paste0("figures/Gut_cell/", program, "_in_Elmentaite_2021_Epithelial_Program_WeightEXP_NoBorder_NoLegend.pdf"), width = 4.2, height = 5)
  plot <- FeaturePlot(
    elmentaite_Epithelial,
    reduction = "umap",
    order = TRUE,
    features = feature_name,
    pt.size = 1,
    raster = F,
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

# 清理变量
rm(plot, program, feature_name)












rm(elmentaite_Epithelial)
gc()






rm(list = ls())
gc()







