
rm(list =ls())
gc()

# 尝试使用热图来可视化内皮相关programs的模块之间的相关性。
library(pheatmap)
library(ggplot2)
library(stringr)
library(openxlsx)
library(reshape2)
library(ComplexHeatmap)
library(colorspace)
library(grid)
library(circlize)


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
tissue_origins$organ <- factor(tissue_origins$organ, levels = names(organ_colors_all))


# ！！！！！！！读取 modules 之间的jaccard index， 这里仅有内皮相关的90个程序
gene_modules_jaccard <- read.table("data/gep_network.details.ECs_selected.txt",
                                   header = T,quote = "",sep = "\t")
gene_modules_jaccard <- gene_modules_jaccard[,c(1,2,5)]
colnames(gene_modules_jaccard) <- c("moduleA","moduleB","jaccard_index")


# 读取 modules 和 programs 的对应信息
gene_programs_ECs_modules <- read.table("data/Pannetwork.modules.ECs_selected.txt",
                                        header = T,quote = "",sep = "\t")

# 读取 内皮相关 programs 的注释信息
gene_programs_annotation <- read.xlsx("data/Human.GPD.xlsx", sheet = 5)
colnames(gene_programs_annotation)[1] <- "program"
# 添加分组信息
gene_programs_annotation$Note_Group <- "Tissue-specific"
gene_programs_annotation$Note_Group[gene_programs_annotation$Note == "General"] <- "General"
gene_programs_annotation$Note_Group[gene_programs_annotation$Note == "TEC"] <- "TEC"


# 根据 programs 注释对module进行排序
sort_info <- gene_programs_annotation[gene_programs_annotation$program %in% unique(gene_programs_ECs_modules$program),c(1:5,30)]
sort_info <- merge(sort_info, gene_programs_ECs_modules, by = "program", sort = F)

gene_programs_ECs_modules <- sort_info



# 加入器官信息
gene_programs_ECs_modules$run <- sub("_.*", "", gene_programs_ECs_modules$module)
for (i in 1:nrow(gene_programs_ECs_modules)) {
  gene_programs_ECs_modules$organ[i] <- as.character(tissue_origins$organ[tissue_origins$run == gene_programs_ECs_modules$run[i]])
}
rm(i)


# 根据 programs 注释对module进行排序
gene_programs_ECs_modules$program <- factor(gene_programs_ECs_modules$program, levels = gene_programs_annotation$program) 
gene_programs_ECs_modules$Note_Group <- factor(gene_programs_ECs_modules$Note_Group, levels = unique(gene_programs_ECs_modules$Note_Group)) 
gene_programs_ECs_modules$organ <- factor(gene_programs_ECs_modules$organ, 
                                          levels = levels(tissue_origins$organ)[levels(tissue_origins$organ)%in%unique(gene_programs_ECs_modules$organ)])

gene_programs_ECs_modules <- gene_programs_ECs_modules[order(
  gene_programs_ECs_modules$program,  # 先按 program 排序
  as.numeric(gene_programs_ECs_modules$organ) # 再按 organ 的因子顺序排序
), ]







# Fig3A, 全部ECs Programs的完整版本
# 尝试展示部分programs内的module之间的相关性
Programs <- unique(gene_programs_ECs_modules$program)

Programs_modules <- gene_programs_ECs_modules[gene_programs_ECs_modules$program %in% Programs,]
rownames(Programs_modules) <- 1:nrow(Programs_modules)
table(Programs_modules$program)

Programs_modules_jaccard <- gene_modules_jaccard[gene_modules_jaccard$moduleA %in% Programs_modules$module & gene_modules_jaccard$moduleB %in% Programs_modules$module,]
rownames(Programs_modules_jaccard) <- 1:nrow(Programs_modules_jaccard)

# 生成热图
module_to_program <- setNames(Programs_modules$program, Programs_modules$module)
moduel_to_note <- setNames(Programs_modules$Note_Group, Programs_modules$module)
moduel_to_organ <- setNames(Programs_modules$organ, Programs_modules$module)

modules <- Programs_modules$module

heatmap_matrix <- matrix(0, nrow = length(modules), ncol = length(modules), 
                         dimnames = list(modules, modules))
# 填充矩阵
for (i in 1:nrow(Programs_modules_jaccard)) {
  row <- Programs_modules_jaccard$moduleA[i]
  col <- Programs_modules_jaccard$moduleB[i]
  heatmap_matrix[row, col] <- Programs_modules_jaccard$jaccard_index[i]
  heatmap_matrix[col, row] <- Programs_modules_jaccard$jaccard_index[i]
}
rm(i, row, col)
# 将自相关改为1
diag(heatmap_matrix) <- 1
heatmap_matrix[1:5,1:5]

# 调整阈值，将大于0.5的都设置为0.5
heatmap_matrix[heatmap_matrix > 0.5] <- 0.5



# 创建颜色映射，限制在 [0, 0.5]
col_fun <- colorRamp2(
  breaks = seq(0, 0.5, length.out = 100),  # 严格限制颜色区间为 [0, 0.5]
  colors = c(colorRampPalette(c("white", "#F08080"))(30),
             colorRampPalette(c("#F08080", "#D73027"))(70))
)


# 构造列注释 （根据 Program ）

# 分组注释
col_annotation <- data.frame(Program = module_to_program[colnames(heatmap_matrix)])
# 定义Note_Group和对应的颜色
note_types <- levels(moduel_to_note)
colors <- c(
  "#004B6E",  # 深青色 (General，全局/未特异表达于特定组织)
  "#C8706A",  # 柔和砖玫瑰色 (Tissue-specific，组织特异类)
  "#FF00A8"   # 高饱和洋红 (TEC，肿瘤/癌相关特异)
)
# 创建颜色映射列表
col_colors <- setNames(colors, note_types)
rm(note_types, colors)



# 构造行注释 （根据 Program ）
row_annotation <- data.frame(Program = module_to_program[rownames(heatmap_matrix)])

# 定义Program和对应的颜色
# 为每个note_group生成两个颜色（浅色和深色）
generate_two_colors <- function(base_color) {
  list(
    dark = darken(base_color, 0.05),  # 深色
    light = lighten(base_color, 0.15) # 浅色
  )
}
col_color_pairs <- lapply(col_colors, generate_two_colors)

# 根据note_group为Program分配颜色
program_colors <- c()
for (note_group in unique(sort_info$Note_Group)) {
  note_group_programs <- unique(sort_info$program[sort_info$Note_Group == note_group])
  n <- length(note_group_programs)
  colors <- unlist(col_color_pairs[[note_group]])  # 获取深色和浅色
  program_colors[note_group_programs] <- rep(colors, length.out = n)  # 交替分配
}

# 确保Program颜色一致性
program_colors <- setNames(program_colors, unique(sort_info$program))
rm(generate_two_colors, col_color_pairs, note_group, note_group_programs, n, colors)




# 双层注释方案
# 创建列注释，包含 Program 和 Organ 信息
col_annotation <- data.frame(
  Program = module_to_program[colnames(heatmap_matrix)],
  Organ = moduel_to_organ[colnames(heatmap_matrix)]
)

# 定义注释颜色
organ_colors <- organ_colors_all[names(organ_colors_all) %in% unique(col_annotation$Organ)]


# 创建列注释对象
col_ha <- HeatmapAnnotation(
  Program = col_annotation$Program,
  Organ = col_annotation$Organ,
  col = list(
    Program = program_colors,
    Organ = organ_colors
  ),
  show_annotation_name = FALSE,  # 删除注释文字
  show_legend = FALSE,  # 保留图例
  annotation_label = FALSE,
  annotation_height = unit(1, "cm")  # 将色条高度调整为现在的一半
)







# 绘制热图
pdf("figures/Fig_3/Fig3A_ECs_programs_sample_modules_heatmap_sortbycat_gap_cutoff_NoLegend.pdf", width = 10, height = 10)  
Heatmap(
  matrix = heatmap_matrix,
  name = " ",  # 图例名称
  #top_annotation = col_ha,  # 添加列注释
  #left_annotation = row_ha,  # 添加行注释
  bottom_annotation = col_ha,  # 列注释移至下方
  cluster_rows = FALSE,  # 禁止行聚类
  cluster_columns = FALSE,  # 禁止列聚类
  show_row_names = FALSE,  # 删除行名
  show_column_names = FALSE,  # 删除列名
  row_split = Programs_modules$Note_Group,  # 按Program分组行
  column_split = Programs_modules$Note_Group,  # 按Note_Group分组列
  row_gap = unit(0.4, "mm"),
  column_gap = unit(0.4, "mm"),
  row_title = NULL,  # 删除行分组标签
  column_title = NULL,  # 删除列分组标签
  use_raster = TRUE,  #使用raster绘图
  raster_quality = 20,  # 设置raster分辨率
  col = col_fun,
  heatmap_legend_param = list(
    title = NULL,  # 删除颜色图例的标题
    at = c(0, 0.15, 0.5),  # 标注 0、0.15 和 1 的位置
    labels = c("0", "0.15", "0.5"),  # 对应标注的标签
    legend_height = unit(4, "cm")  # 调整颜色图例高度
  ),
  show_heatmap_legend = FALSE  # 删除颜色图例
)
dev.off()


# 绘制热图
png("figures/Fig_3/Fig3A_ECs_programs_sample_modules_heatmap_sortbycat_gap_cutofff_NoLegend.png", 
    width = 2500, height = 2500, res = 300)  # 设置分辨率为300dpi
Heatmap(
  matrix = heatmap_matrix,
  name = " ",  # 图例名称
  #top_annotation = col_ha,  # 添加列注释
  #left_annotation = row_ha,  # 添加行注释
  cluster_rows = FALSE,  # 禁止行聚类
  bottom_annotation = col_ha,  # 列注释移至下方
  cluster_columns = FALSE,  # 禁止列聚类
  show_row_names = FALSE,  # 删除行名
  show_column_names = FALSE,  # 删除列名
  row_split = Programs_modules$Note_Group,  # 按Program分组行
  column_split = Programs_modules$Note_Group,  # 按Note_Group分组列
  row_gap = unit(0.4, "mm"),
  column_gap = unit(0.4, "mm"),
  row_title = NULL,  # 删除行分组标签
  column_title = NULL,  # 删除列分组标签
  use_raster = FALSE,  # 不使用raster绘图
  col = col_fun,
  heatmap_legend_param = list(
    title = NULL,  # 删除颜色图例的标题
    at = c(0, 0.15, 0.5),  # 标注 0、0.15 和 1 的位置
    labels = c("0", "0.15", "0.5"),  # 对应标注的标签
    legend_height = unit(4, "cm")  # 调整颜色图例高度
  ),
  show_heatmap_legend = FALSE
)
dev.off()




# 构建单独保存列注释和颜色的Legend
# 列注释1 
pdf("figures/Fig_3/Fig3A_ECs_programs_sample_modules_heatmap_sortbycat_gap_cutofff_Organ_Legend.pdf", width = 4, height = 6)
# 绘制列注释图例
draw(
  Legend(
    at = names(organ_colors),  # 类别名称
    legend_gp = gpar(fill = organ_colors),  # 填充颜色
    title = "Organ",  # 图例标题
    title_gp = gpar(fontsize = 12, fontface = "bold"),  # 标题样式
    labels_gp = gpar(fontsize = 10)  # 标签样式
  )
)
dev.off()

# 列注释2
pdf("figures/Fig_3/Fig3A_ECs_programs_sample_modules_heatmap_sortbycat_gap_cutofff_Note_Group_Legend.pdf", width = 4, height = 6)
# 绘制列注释图例
draw(
  Legend(
    at = names(col_colors),  # 类别名称
    legend_gp = gpar(fill = col_colors),  # 填充颜色
    title = "Note_Group",  # 图例标题
    title_gp = gpar(fontsize = 12, fontface = "bold"),  # 标题样式
    labels_gp = gpar(fontsize = 10)  # 标签样式
  )
)
dev.off()


# 颜色图例
heatmap_legend <- Legend(
  col_fun = col_fun,  # 热图颜色映射方案
  title = NULL,       # 不显示标题
  at = c(0, 0.15, 0.5), # 标注 0、0.15 和 1 的位置
  labels = c("0", "0.15", "0.5"),  # 标注对应的标签
  legend_height = unit(4, "cm")  # 设置图例高度
)
pdf("figures/Fig_3/Fig3A_ECs_programs_sample_modules_heatmap_sortbycat_gap_cutofff_color_legend.pdf", width = 4, height = 6)
draw(heatmap_legend)
dev.off()















