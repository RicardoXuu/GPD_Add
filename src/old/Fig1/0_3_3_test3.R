
rm(list =ls())
gc()

# 尝试使用热图来可视化module之间的相关性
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
tissue_origins <- read.table("data/human_gene_programs/freeze6/tissue.origins.txt", 
                             header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA")
colnames(tissue_origins) <- c("run","organ")
table(tissue_origins$organ)
unique(tissue_origins$organ)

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

organ_colors_all <- c(
  "Brain" = "#1F77B4",        # 蓝色 (大脑)
  "Eye" = "#17BECF",          # 青色 (眼睛)
  "Skin" = "#FF7F0E",         # 橙色 (皮肤)
  "Heart" = "#D62728",        # 深红色 (心脏)
  "Tonsil" = "#F7B6D2",       # 浅粉紫色 (扁桃体)
  "Thymus" = "#C5B0D5",       # 浅紫色 (胸腺)
  "Breast" = "#F781BF",       # 粉色 (乳腺)
  "Liver" = "#9467BD",        # 紫色 (肝脏)
  "Lung" = "#98DF8A",         # 浅绿色 (肺)
  "Kidney" = "#2CA02C",       # 绿色 (肾脏)
  "Spleen" = "#FF9896",       # 浅粉红 (脾脏)
  "Gut" = "#8C564B",          # 棕色 (肠道)
  "Pancreas" = "#F59E00",     # 鲜亮橙黄 (胰腺)
  "Reproduction" = "#FF9896", # 浅粉色 (生殖系统)
  "Adrenal gland" = "#6A3D9A",# 深紫色 (肾上腺)
  "Lymph node" = "#BCBD22",   # 黄绿色 (淋巴结)
  "Adipose" = "#FFBB78",      # 浅橙色 (脂肪组织)
  "Muscle" = "#AEC7E8",       # 浅蓝色 (肌肉)
  "Blood" = "#E41A1C",        # 红色 (血液)
  "Bone marrow" = "#C49C94",  # 浅棕色 (骨髓)
  "Others" = "#D9D9D9"        # 浅灰色 (其他)
)
tissue_origins$organ <- factor(tissue_origins$organ, levels = names(organ_colors_all))



# ！！！！！！！读取 modules 之间的jaccard index， 这里仅有前100个模块的数据。
gene_modules_jaccard <- read.table("data/human_gene_programs/freeze6/gep_network.details.selected.txt",
                                   header = F,quote = "",sep = "\t")
gene_modules_jaccard <- gene_modules_jaccard[,c(1,2,5)]
colnames(gene_modules_jaccard) <- c("moduleA","moduleB","jaccard_index")


# 读取 modules 和 programs 的对应信息
gene_modules2programs <- read.table("data/human_gene_programs/freeze6/Pannetwork.modules.txt",
                                    header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_modules2programs) <- c("module","program")

# 读取 programs 的注释信息
gene_programs_annotation <- read.xlsx("data/human_gene_programs/freeze6/Pannetwork.freeze6_Add_CatInfo.xlsx", sheet = 4)

# 读取针对每个 programs 提取的Top module
gene_programs_top_modules <- read.table("data/human_gene_programs/freeze6/reduced.top100.gep_network_0.15.txt",
                                        header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_programs_top_modules) <- c("moduleA","moduleB","jaccard_index")
gene_programs_top_modules <- unique(c(gene_programs_top_modules$moduleA, gene_programs_top_modules$moduleB))

gene_programs_top_modules <- gene_modules2programs[gene_modules2programs$module %in% gene_programs_top_modules,]
table(gene_programs_top_modules$program)
rownames(gene_programs_top_modules) <- 1:nrow(gene_programs_top_modules)




# 加入 器官信息
gene_programs_top_modules$run <- sub("_.*", "", gene_programs_top_modules$module)
for (i in 1:nrow(gene_programs_top_modules)) {
  gene_programs_top_modules$organ[i] <- as.character(tissue_origins$organ[tissue_origins$run == gene_programs_top_modules$run[i]])
}
rm(i)


# 根据 programs 注释对module进行排序
sort_info <- gene_programs_annotation[gene_programs_annotation$Program %in% unique(gene_programs_top_modules$program),c(1:4)]
colnames(sort_info)[1] <- "program" 
gene_programs_top_modules <- merge(gene_programs_top_modules, sort_info, by = "program",sort = F)
gene_programs_top_modules <- gene_programs_top_modules[order(gene_programs_top_modules$Order, decreasing = F),]
rownames(gene_programs_top_modules) <- 1:nrow(gene_programs_top_modules)

gene_programs_top_modules$program <- factor(gene_programs_top_modules$program, levels = sort_info$program) 
gene_programs_top_modules$Cat <- factor(gene_programs_top_modules$Cat, levels = unique(gene_programs_top_modules$Cat)) 
gene_programs_top_modules$organ <- factor(gene_programs_top_modules$organ, 
                                          levels = levels(tissue_origins$organ)[levels(tissue_origins$organ)%in%unique(gene_programs_top_modules$organ)])

gene_programs_top_modules <- gene_programs_top_modules[order(
  gene_programs_top_modules$program,  # 先按 program 排序
  as.numeric(gene_programs_top_modules$organ) # 再按 organ 的因子顺序排序
), ]


# 按照Cat 将数据分为四组
# 1 c("B","T","NK","monocyte","macrophage")
# 2 c("DC","EC","SMC","fibroblast","brain", "other") 
# 3 c("eye") 以及部分 "Shared"
# 4 部分 "Shared"
unique(sort_info$Cat)


############ Part1 尝试展示部分programs内的module之间的相关性 
Programs <- sort_info$program[sort_info$Cat %in% c("B","T","NK","monocyte","macrophage")]
Programs <- factor(Programs, levels = Programs)
used_info <- sort_info[sort_info$program %in% Programs,]


Programs_modules <- gene_programs_top_modules[gene_programs_top_modules$program %in% Programs,]
rownames(Programs_modules) <- 1:nrow(Programs_modules)
table(Programs_modules$program)

Programs_modules_jaccard <- gene_modules_jaccard[gene_modules_jaccard$moduleA %in% Programs_modules$module & gene_modules_jaccard$moduleB %in% Programs_modules$module,]
rownames(Programs_modules_jaccard) <- 1:nrow(Programs_modules_jaccard)

# 生成热图相关信息
module_to_program <- setNames(Programs_modules$program, Programs_modules$module)
moduel_to_cat <- setNames(Programs_modules$Cat, Programs_modules$module)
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

# 调整阈值，将大于0.5的都设置为0.5
heatmap_matrix[heatmap_matrix > 0.5] <- 0.5

heatmap_matrix[1:5,1:5]
dim(heatmap_matrix)


# 创建颜色映射，限制在 [0, 0.5]
col_fun <- colorRamp2(
  breaks = seq(0, 0.5, length.out = 100),  # 严格限制颜色区间为 [0, 0.5]
  colors = c(colorRampPalette(c("white", "#F08080"))(30),
             colorRampPalette(c("#F08080", "#D73027"))(70))
)


# 构造列注释 （根据 Program ）
col_annotation <- data.frame(Program = module_to_program[colnames(heatmap_matrix)])
# 定义Category和对应的颜色
cat_types <- levels(moduel_to_cat)
colors <- c(
  "#4E79A7",  # 柔和蓝色 (B cells)
  "#F28E2B",  # 明亮橙色 (T cells)
  "#76B041",  # 清新绿色 (NK cells)
  "#E15759",  # 柔和红色 (Monocytes)
  "#F5B041",  # 柔和橙黄色 (Macrophages)
  "#59A14F",  # 草绿色 (DC cells)
  "#D62728",  # 深红色 (EC cells)
  "#FF9896",  # 浅粉色 (SMC cells)
  "#AF7AC5",  # 紫色 (Fibroblasts)
  "#1F618D",  # 深蓝色 (Brain cells)
  "#F7DC6F",  # 浅亮黄色 (Eye cells)
  "#9C755F",  # 浅棕色 (Other cells)
  "#BDC3C7"     # 中性灰色 (Shared cells)
)
# 创建颜色映射列表
col_colors <- setNames(colors, cat_types)
col_colors <- col_colors[names(col_colors)%in%unique(Programs_modules$Cat)]
rm(cat_types, colors)

# 为每个Category生成两个颜色（浅色和深色）
generate_two_colors <- function(base_color) {
  list(
    dark = darken(base_color, 0.05),  # 深色
    light = lighten(base_color, 0.15) # 浅色
  )
}
col_color_pairs <- lapply(col_colors, generate_two_colors)

# 根据Category为Program分配颜色
program_colors <- c()
for (category in unique(used_info$Cat)) {
  cat_programs <- used_info$program[used_info$Cat == category]
  n <- length(cat_programs)
  colors <- unlist(col_color_pairs[[category]])  # 获取深色和浅色
  program_colors[cat_programs] <- rep(colors, length.out = n)  # 交替分配
}

# 确保Program颜色一致性
col_colors <- setNames(program_colors, used_info$program)
rm(generate_two_colors, col_color_pairs, program_colors, category, cat_programs, n, colors)



# 构造行注释 （根据 Modules 的 Organ来源）
#row_annotation <- data.frame(Organ = moduel_to_organ[rownames(heatmap_matrix)]) 
# 创建颜色映射列表
#row_colors <- organ_colors_all[names(organ_colors_all) %in% unique(row_annotation$Organ)]

# 创建注释对象
# row_ha <- rowAnnotation(Organ = row_annotation$Organ, 
#                         col = list(Organ = row_colors), 
#                         show_annotation_name = FALSE,  # 删除注释文字
#                         show_legend = FALSE,
#                         annotation_label = FALSE  # 删除注释的具体标签
# )
# col_ha <- HeatmapAnnotation(Program = col_annotation$Program, 
#                             col = list(Program = col_colors), 
#                             show_annotation_name = FALSE,  # 删除注释文字
#                             show_legend = FALSE,
#                             annotation_label = FALSE  # 删除注释的具体标签
# )






# 双层注释方案
# 创建列注释，包含 Program 和 Organ 信息
col_annotation <- data.frame(
  Program = module_to_program[colnames(heatmap_matrix)],
  Organ = moduel_to_organ[colnames(heatmap_matrix)]
)

# 定义注释颜色
program_colors <- col_colors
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
pdf("figures/test/top100_programs_Part1_sample_modules_heatmap_sortbycat_gap_cutoff_NoLegend.pdf", width = 10, height = 10)  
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
  row_split = col_annotation$Program,  # 按Program分组行
  column_split = col_annotation$Program,  # 按Category分组列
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
png("figures/test/top100_programs_Part1_sample_modules_heatmap_sortbycat_gap_cutofff_NoLegend.png", 
    width = 5000, height = 5000, res = 600)  # 设置分辨率为300dpi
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
  row_split = col_annotation$Program,  # 按Program分组行
  column_split = col_annotation$Program,  # 按Category分组列
  row_gap = unit(0.5, "mm"),
  column_gap = unit(0.5, "mm"),
  row_title = NULL,  # 删除行分组标签
  column_title = NULL,  # 删除列分组标签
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
pdf("figures/test/top100_programs_Part1_sample_modules_heatmap_sortbycat_gap_cutofff_Program_Legend.pdf", width = 4, height = 6)
# 绘制列注释图例
draw(
  Legend(
    at = names(program_colors),  # 类别名称
    legend_gp = gpar(fill = program_colors),  # 填充颜色
    title = "Program",  # 图例标题
    title_gp = gpar(fontsize = 12, fontface = "bold"),  # 标题样式
    labels_gp = gpar(fontsize = 10)  # 标签样式
  )
)
dev.off()

# 列注释2 
pdf("figures/test/top100_programs_Part1_sample_modules_heatmap_sortbycat_gap_cutofff_Organ_Legend.pdf", width = 4, height = 6)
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


# 颜色图例
heatmap_legend <- Legend(
  col_fun = col_fun,  # 热图颜色映射方案
  title = NULL,       # 不显示标题
  border = "black",   # 边框颜色
  at = c(0, 0.15, 0.5), # 标注 0、0.15 和 1 的位置
  labels = c("0", "0.15", "0.5"),  # 标注对应的标签
  legend_height = unit(4, "cm")  # 设置图例高度
)
pdf("figures/test/top100_programs_Part1_sample_modules_heatmap_sortbycat_gap_cutofff_color_legend.pdf", width = 4, height = 6)
draw(heatmap_legend)
dev.off()

############.










############ Part2 尝试展示部分programs内的module之间的相关性 
Programs <- sort_info$program[sort_info$Cat %in% c("DC","EC","SMC","fibroblast","brain", "other")]
Programs <- factor(Programs, levels = Programs)
used_info <- sort_info[sort_info$program %in% Programs,]


Programs_modules <- gene_programs_top_modules[gene_programs_top_modules$program %in% Programs,]
rownames(Programs_modules) <- 1:nrow(Programs_modules)
table(Programs_modules$program)

Programs_modules_jaccard <- gene_modules_jaccard[gene_modules_jaccard$moduleA %in% Programs_modules$module & gene_modules_jaccard$moduleB %in% Programs_modules$module,]
rownames(Programs_modules_jaccard) <- 1:nrow(Programs_modules_jaccard)

# 生成热图相关信息
module_to_program <- setNames(Programs_modules$program, Programs_modules$module)
moduel_to_cat <- setNames(Programs_modules$Cat, Programs_modules$module)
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

# 调整阈值，将大于0.5的都设置为0.5
heatmap_matrix[heatmap_matrix > 0.5] <- 0.5

heatmap_matrix[1:5,1:5]
dim(heatmap_matrix)


# 创建颜色映射，限制在 [0, 0.5]
col_fun <- colorRamp2(
  breaks = seq(0, 0.5, length.out = 100),  # 严格限制颜色区间为 [0, 0.5]
  colors = c(colorRampPalette(c("white", "#F08080"))(30),
             colorRampPalette(c("#F08080", "#D73027"))(70))
)


# 构造列注释 （根据 Program ）
col_annotation <- data.frame(Program = module_to_program[colnames(heatmap_matrix)])
# 定义Category和对应的颜色
cat_types <- levels(moduel_to_cat)
colors <- c(
  "#4E79A7",  # 柔和蓝色 (B cells)
  "#F28E2B",  # 明亮橙色 (T cells)
  "#76B041",  # 清新绿色 (NK cells)
  "#E15759",  # 柔和红色 (Monocytes)
  "#F5B041",  # 柔和橙黄色 (Macrophages)
  "#59A14F",  # 草绿色 (DC cells)
  "#D62728",  # 深红色 (EC cells)
  "#FF9896",  # 浅粉色 (SMC cells)
  "#AF7AC5",  # 紫色 (Fibroblasts)
  "#1F618D",  # 深蓝色 (Brain cells)
  "#F7DC6F",  # 浅亮黄色 (Eye cells)
  "#9C755F",  # 浅棕色 (Other cells)
  "#BDC3C7"     # 中性灰色 (Shared cells)
)
# 创建颜色映射列表
col_colors <- setNames(colors, cat_types)
col_colors <- col_colors[names(col_colors)%in%unique(Programs_modules$Cat)]
rm(cat_types, colors)

# 为每个Category生成两个颜色（浅色和深色）
generate_two_colors <- function(base_color) {
  list(
    dark = darken(base_color, 0.05),  # 深色
    light = lighten(base_color, 0.15) # 浅色
  )
}
col_color_pairs <- lapply(col_colors, generate_two_colors)

# 根据Category为Program分配颜色
program_colors <- c()
for (category in unique(used_info$Cat)) {
  cat_programs <- used_info$program[used_info$Cat == category]
  n <- length(cat_programs)
  colors <- unlist(col_color_pairs[[category]])  # 获取深色和浅色
  program_colors[cat_programs] <- rep(colors, length.out = n)  # 交替分配
}

# 确保Program颜色一致性
col_colors <- setNames(program_colors, used_info$program)
rm(generate_two_colors, col_color_pairs, program_colors, category, cat_programs, n, colors)



# 构造行注释 （根据 Modules 的 Organ来源）
#row_annotation <- data.frame(Organ = moduel_to_organ[rownames(heatmap_matrix)]) 
# 创建颜色映射列表
#row_colors <- organ_colors_all[names(organ_colors_all) %in% unique(row_annotation$Organ)]

# 创建注释对象
# row_ha <- rowAnnotation(Organ = row_annotation$Organ, 
#                         col = list(Organ = row_colors), 
#                         show_annotation_name = FALSE,  # 删除注释文字
#                         show_legend = FALSE,
#                         annotation_label = FALSE  # 删除注释的具体标签
# )
# col_ha <- HeatmapAnnotation(Program = col_annotation$Program, 
#                             col = list(Program = col_colors), 
#                             show_annotation_name = FALSE,  # 删除注释文字
#                             show_legend = FALSE,
#                             annotation_label = FALSE  # 删除注释的具体标签
# )






# 双层注释方案
# 创建列注释，包含 Program 和 Organ 信息
col_annotation <- data.frame(
  Program = module_to_program[colnames(heatmap_matrix)],
  Organ = moduel_to_organ[colnames(heatmap_matrix)]
)

# 定义注释颜色
program_colors <- col_colors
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
pdf("figures/test/top100_programs_Part2_sample_modules_heatmap_sortbycat_gap_cutoff_NoLegend.pdf", width = 10, height = 10)  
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
  row_split = col_annotation$Program,  # 按Program分组行
  column_split = col_annotation$Program,  # 按Category分组列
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
png("figures/test/top100_programs_Part2_sample_modules_heatmap_sortbycat_gap_cutofff_NoLegend.png", 
    width = 5000, height = 5000, res = 600)  # 设置分辨率为300dpi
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
  row_split = col_annotation$Program,  # 按Program分组行
  column_split = col_annotation$Program,  # 按Category分组列
  row_gap = unit(0.5, "mm"),
  column_gap = unit(0.5, "mm"),
  row_title = NULL,  # 删除行分组标签
  column_title = NULL,  # 删除列分组标签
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
pdf("figures/test/top100_programs_Part2_sample_modules_heatmap_sortbycat_gap_cutofff_Program_Legend.pdf", width = 4, height = 6)
# 绘制列注释图例
draw(
  Legend(
    at = names(program_colors),  # 类别名称
    legend_gp = gpar(fill = program_colors),  # 填充颜色
    title = "Program",  # 图例标题
    title_gp = gpar(fontsize = 12, fontface = "bold"),  # 标题样式
    labels_gp = gpar(fontsize = 10)  # 标签样式
  )
)
dev.off()

# 列注释2 
pdf("figures/test/top100_programs_Part2_sample_modules_heatmap_sortbycat_gap_cutofff_Organ_Legend.pdf", width = 4, height = 6)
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


# 颜色图例
heatmap_legend <- Legend(
  col_fun = col_fun,  # 热图颜色映射方案
  title = NULL,       # 不显示标题
  border = "black",   # 边框颜色
  at = c(0, 0.15, 0.5), # 标注 0、0.15 和 1 的位置
  labels = c("0", "0.15", "0.5"),  # 标注对应的标签
  legend_height = unit(4, "cm")  # 设置图例高度
)
pdf("figures/test/top100_programs_Part2_sample_modules_heatmap_sortbycat_gap_cutofff_color_legend.pdf", width = 4, height = 6)
draw(heatmap_legend)
dev.off()

############.








############ Part3 尝试展示部分programs内的module之间的相关性 
Programs <- sort_info$program[sort_info$Cat %in% c("eye")]
Programs <- c(Programs, sort_info$program[sort_info$Cat %in% c("Shared")][1:6])
Programs <- factor(Programs, levels = Programs)
used_info <- sort_info[sort_info$program %in% Programs,]


Programs_modules <- gene_programs_top_modules[gene_programs_top_modules$program %in% Programs,]
rownames(Programs_modules) <- 1:nrow(Programs_modules)
table(Programs_modules$program)

Programs_modules_jaccard <- gene_modules_jaccard[gene_modules_jaccard$moduleA %in% Programs_modules$module & gene_modules_jaccard$moduleB %in% Programs_modules$module,]
rownames(Programs_modules_jaccard) <- 1:nrow(Programs_modules_jaccard)

# 生成热图相关信息
module_to_program <- setNames(Programs_modules$program, Programs_modules$module)
moduel_to_cat <- setNames(Programs_modules$Cat, Programs_modules$module)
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

# 调整阈值，将大于0.5的都设置为0.5
heatmap_matrix[heatmap_matrix > 0.5] <- 0.5

heatmap_matrix[1:5,1:5]
dim(heatmap_matrix)


# 创建颜色映射，限制在 [0, 0.5]
col_fun <- colorRamp2(
  breaks = seq(0, 0.5, length.out = 100),  # 严格限制颜色区间为 [0, 0.5]
  colors = c(colorRampPalette(c("white", "#F08080"))(30),
             colorRampPalette(c("#F08080", "#D73027"))(70))
)


# 构造列注释 （根据 Program ）
col_annotation <- data.frame(Program = module_to_program[colnames(heatmap_matrix)])
# 定义Category和对应的颜色
cat_types <- levels(moduel_to_cat)
colors <- c(
  "#4E79A7",  # 柔和蓝色 (B cells)
  "#F28E2B",  # 明亮橙色 (T cells)
  "#76B041",  # 清新绿色 (NK cells)
  "#E15759",  # 柔和红色 (Monocytes)
  "#F5B041",  # 柔和橙黄色 (Macrophages)
  "#59A14F",  # 草绿色 (DC cells)
  "#D62728",  # 深红色 (EC cells)
  "#FF9896",  # 浅粉色 (SMC cells)
  "#AF7AC5",  # 紫色 (Fibroblasts)
  "#1F618D",  # 深蓝色 (Brain cells)
  "#F7DC6F",  # 浅亮黄色 (Eye cells)
  "#9C755F",  # 浅棕色 (Other cells)
  "#BDC3C7"     # 中性灰色 (Shared cells)
)
# 创建颜色映射列表
col_colors <- setNames(colors, cat_types)
col_colors <- col_colors[names(col_colors)%in%unique(Programs_modules$Cat)]
rm(cat_types, colors)

# 为每个Category生成两个颜色（浅色和深色）
generate_two_colors <- function(base_color) {
  list(
    dark = darken(base_color, 0.05),  # 深色
    light = lighten(base_color, 0.15) # 浅色
  )
}
col_color_pairs <- lapply(col_colors, generate_two_colors)

# 根据Category为Program分配颜色
program_colors <- c()
for (category in unique(used_info$Cat)) {
  cat_programs <- used_info$program[used_info$Cat == category]
  n <- length(cat_programs)
  colors <- unlist(col_color_pairs[[category]])  # 获取深色和浅色
  program_colors[cat_programs] <- rep(colors, length.out = n)  # 交替分配
}

# 确保Program颜色一致性
col_colors <- setNames(program_colors, used_info$program)
rm(generate_two_colors, col_color_pairs, program_colors, category, cat_programs, n, colors)



# 构造行注释 （根据 Modules 的 Organ来源）
#row_annotation <- data.frame(Organ = moduel_to_organ[rownames(heatmap_matrix)]) 
# 创建颜色映射列表
#row_colors <- organ_colors_all[names(organ_colors_all) %in% unique(row_annotation$Organ)]

# 创建注释对象
# row_ha <- rowAnnotation(Organ = row_annotation$Organ, 
#                         col = list(Organ = row_colors), 
#                         show_annotation_name = FALSE,  # 删除注释文字
#                         show_legend = FALSE,
#                         annotation_label = FALSE  # 删除注释的具体标签
# )
# col_ha <- HeatmapAnnotation(Program = col_annotation$Program, 
#                             col = list(Program = col_colors), 
#                             show_annotation_name = FALSE,  # 删除注释文字
#                             show_legend = FALSE,
#                             annotation_label = FALSE  # 删除注释的具体标签
# )






# 双层注释方案
# 创建列注释，包含 Program 和 Organ 信息
col_annotation <- data.frame(
  Program = module_to_program[colnames(heatmap_matrix)],
  Organ = moduel_to_organ[colnames(heatmap_matrix)]
)

# 定义注释颜色
program_colors <- col_colors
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
pdf("figures/test/top100_programs_Part3_sample_modules_heatmap_sortbycat_gap_cutoff_NoLegend.pdf", width = 10, height = 10)  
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
  row_split = col_annotation$Program,  # 按Program分组行
  column_split = col_annotation$Program,  # 按Category分组列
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
png("figures/test/top100_programs_Part3_sample_modules_heatmap_sortbycat_gap_cutofff_NoLegend.png", 
    width = 5000, height = 5000, res = 600)  # 设置分辨率为300dpi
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
  row_split = col_annotation$Program,  # 按Program分组行
  column_split = col_annotation$Program,  # 按Category分组列
  row_gap = unit(0.5, "mm"),
  column_gap = unit(0.5, "mm"),
  row_title = NULL,  # 删除行分组标签
  column_title = NULL,  # 删除列分组标签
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
pdf("figures/test/top100_programs_Part3_sample_modules_heatmap_sortbycat_gap_cutofff_Program_Legend.pdf", width = 4, height = 6)
# 绘制列注释图例
draw(
  Legend(
    at = names(program_colors),  # 类别名称
    legend_gp = gpar(fill = program_colors),  # 填充颜色
    title = "Program",  # 图例标题
    title_gp = gpar(fontsize = 12, fontface = "bold"),  # 标题样式
    labels_gp = gpar(fontsize = 10)  # 标签样式
  )
)
dev.off()

# 列注释2 
pdf("figures/test/top100_programs_Part3_sample_modules_heatmap_sortbycat_gap_cutofff_Organ_Legend.pdf", width = 4, height = 6)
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


# 颜色图例
heatmap_legend <- Legend(
  col_fun = col_fun,  # 热图颜色映射方案
  title = NULL,       # 不显示标题
  border = "black",   # 边框颜色
  at = c(0, 0.15, 0.5), # 标注 0、0.15 和 1 的位置
  labels = c("0", "0.15", "0.5"),  # 标注对应的标签
  legend_height = unit(4, "cm")  # 设置图例高度
)
pdf("figures/test/top100_programs_Part3_sample_modules_heatmap_sortbycat_gap_cutofff_color_legend.pdf", width = 4, height = 6)
draw(heatmap_legend)
dev.off()

############.









############ Part4 尝试展示部分programs内的module之间的相关性 
Programs <- sort_info$program[sort_info$Cat %in% c("Shared")]
Programs <- Programs[-(1:6)]
Programs <- factor(Programs, levels = Programs)
used_info <- sort_info[sort_info$program %in% Programs,]


Programs_modules <- gene_programs_top_modules[gene_programs_top_modules$program %in% Programs,]
rownames(Programs_modules) <- 1:nrow(Programs_modules)
table(Programs_modules$program)

Programs_modules_jaccard <- gene_modules_jaccard[gene_modules_jaccard$moduleA %in% Programs_modules$module & gene_modules_jaccard$moduleB %in% Programs_modules$module,]
rownames(Programs_modules_jaccard) <- 1:nrow(Programs_modules_jaccard)

# 生成热图相关信息
module_to_program <- setNames(Programs_modules$program, Programs_modules$module)
moduel_to_cat <- setNames(Programs_modules$Cat, Programs_modules$module)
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

# 调整阈值，将大于0.5的都设置为0.5
heatmap_matrix[heatmap_matrix > 0.5] <- 0.5

heatmap_matrix[1:5,1:5]
dim(heatmap_matrix)


# 创建颜色映射，限制在 [0, 0.5]
col_fun <- colorRamp2(
  breaks = seq(0, 0.5, length.out = 100),  # 严格限制颜色区间为 [0, 0.5]
  colors = c(colorRampPalette(c("white", "#F08080"))(30),
             colorRampPalette(c("#F08080", "#D73027"))(70))
)


# 构造列注释 （根据 Program ）
col_annotation <- data.frame(Program = module_to_program[colnames(heatmap_matrix)])
# 定义Category和对应的颜色
cat_types <- levels(moduel_to_cat)
colors <- c(
  "#4E79A7",  # 柔和蓝色 (B cells)
  "#F28E2B",  # 明亮橙色 (T/NK cells)
  "#E15759",  # 柔和红色 (Monocytes)
  "#F5B041",  # 柔和橙黄色 (Macrophages/Microglia)
  "#59A14F",  # 草绿色 (DCs)
  "#D62728",  # 深红色 (ECs)
  "#FF9896",  # 浅粉色 (Mural)
  "#AF7AC5",  # 紫色 (Fibroblasts)
  "#1F618D",  # 深蓝色 (Brain)
  "#F7DC6F",  # 浅亮黄色 (Eye)
  "#9C755F",  # 浅棕色 (Other)
  "#BDC3C7"     # 中性灰色 (Shared cellular processes)
)
# 创建颜色映射列表
col_colors <- setNames(colors, cat_types)
col_colors <- col_colors[names(col_colors)%in%unique(Programs_modules$Cat)]
rm(cat_types, colors)

# 为每个Category生成两个颜色（浅色和深色）
generate_two_colors <- function(base_color) {
  list(
    dark = darken(base_color, 0.05),  # 深色
    light = lighten(base_color, 0.15) # 浅色
  )
}
col_color_pairs <- lapply(col_colors, generate_two_colors)

# 根据Category为Program分配颜色
program_colors <- c()
for (category in unique(used_info$Cat)) {
  cat_programs <- used_info$program[used_info$Cat == category]
  n <- length(cat_programs)
  colors <- unlist(col_color_pairs[[category]])  # 获取深色和浅色
  program_colors[cat_programs] <- rep(colors, length.out = n)  # 交替分配
}

# 确保Program颜色一致性
col_colors <- setNames(program_colors, used_info$program)
rm(generate_two_colors, col_color_pairs, program_colors, category, cat_programs, n, colors)



# 构造行注释 （根据 Modules 的 Organ来源）
#row_annotation <- data.frame(Organ = moduel_to_organ[rownames(heatmap_matrix)]) 
# 创建颜色映射列表
#row_colors <- organ_colors_all[names(organ_colors_all) %in% unique(row_annotation$Organ)]

# 创建注释对象
# row_ha <- rowAnnotation(Organ = row_annotation$Organ, 
#                         col = list(Organ = row_colors), 
#                         show_annotation_name = FALSE,  # 删除注释文字
#                         show_legend = FALSE,
#                         annotation_label = FALSE  # 删除注释的具体标签
# )
# col_ha <- HeatmapAnnotation(Program = col_annotation$Program, 
#                             col = list(Program = col_colors), 
#                             show_annotation_name = FALSE,  # 删除注释文字
#                             show_legend = FALSE,
#                             annotation_label = FALSE  # 删除注释的具体标签
# )






# 双层注释方案
# 创建列注释，包含 Program 和 Organ 信息
col_annotation <- data.frame(
  Program = module_to_program[colnames(heatmap_matrix)],
  Organ = moduel_to_organ[colnames(heatmap_matrix)]
)

# 定义注释颜色
program_colors <- col_colors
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
pdf("figures/test/top100_programs_Part4_sample_modules_heatmap_sortbycat_gap_cutoff_NoLegend.pdf", width = 10, height = 10)  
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
  row_split = col_annotation$Program,  # 按Program分组行
  column_split = col_annotation$Program,  # 按Category分组列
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
png("figures/test/top100_programs_Part4_sample_modules_heatmap_sortbycat_gap_cutofff_NoLegend.png", 
    width = 5000, height = 5000, res = 600)  # 设置分辨率为300dpi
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
  row_split = col_annotation$Program,  # 按Program分组行
  column_split = col_annotation$Program,  # 按Category分组列
  row_gap = unit(0.5, "mm"),
  column_gap = unit(0.5, "mm"),
  row_title = NULL,  # 删除行分组标签
  column_title = NULL,  # 删除列分组标签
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
pdf("figures/test/top100_programs_Part4_sample_modules_heatmap_sortbycat_gap_cutofff_Program_Legend.pdf", width = 4, height = 6)
# 绘制列注释图例
draw(
  Legend(
    at = names(program_colors),  # 类别名称
    legend_gp = gpar(fill = program_colors),  # 填充颜色
    title = "Program",  # 图例标题
    title_gp = gpar(fontsize = 12, fontface = "bold"),  # 标题样式
    labels_gp = gpar(fontsize = 10)  # 标签样式
  )
)
dev.off()

# 列注释2 
pdf("figures/test/top100_programs_Part4_sample_modules_heatmap_sortbycat_gap_cutofff_Organ_Legend.pdf", width = 4, height = 6)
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


# 颜色图例
heatmap_legend <- Legend(
  col_fun = col_fun,  # 热图颜色映射方案
  title = NULL,       # 不显示标题
  border = "black",   # 边框颜色
  at = c(0, 0.15, 0.5), # 标注 0、0.15 和 1 的位置
  labels = c("0", "0.15", "0.5"),  # 标注对应的标签
  legend_height = unit(4, "cm")  # 设置图例高度
)
pdf("figures/test/top100_programs_Part4_sample_modules_heatmap_sortbycat_gap_cutofff_color_legend.pdf", width = 4, height = 6)
draw(heatmap_legend)
dev.off()

############.


