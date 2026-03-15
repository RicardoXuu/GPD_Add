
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
organ_colors <- c(
  "Brain" = "#1F77B4",        # 蓝色
  "Eye" = "#17BECF",          # 青色
  "Tonsil" = "#F7B6D2",       # 浅粉紫色
  "Thymus" = "#C5B0D5",       # 浅紫色
  "Lung" = "#98DF8A",         # 浅绿色
  "Heart" = "#D62728",        # 深红色
  "Breast" = "#F781BF",       # 粉色
  "Liver" = "#9467BD",        # 紫色
  "Pancreas" = "#F59E00",     # 鲜亮橙黄
  "Spleen" = "#FF9896",       # 浅粉红
  "Gut" = "#8C564B",          # 棕色
  "Kidney" = "#2CA02C",       # 绿色
  "Adrenal gland" = "#6A3D9A",# 深紫色
  "Reproduction" = "#FF9896", # 浅粉色
  "Adipose" = "#FFBB78",      # 浅橙色
  "Muscle" = "#AEC7E8",       # 浅蓝色
  "Skin" = "#FF7F0E",         # 橙色
  "Lymph node" = "#BCBD22",   # 黄绿色
  "Blood" = "#E41A1C",        # 红色
  "Bone marrow" = "#C49C94",  # 浅棕色
  "Others" = "#D9D9D9"        # 浅灰色
)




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

# 根据 programs 注释对module进行排序
sort_info <- gene_programs_annotation[gene_programs_annotation$Program %in% unique(gene_programs_top_modules$program),c(1:4)]
colnames(sort_info)[1] <- "program" 
gene_programs_top_modules <- merge(gene_programs_top_modules, sort_info, by = "program",sort = F)
gene_programs_top_modules <- gene_programs_top_modules[order(gene_programs_top_modules$Order, decreasing = F),]
rownames(gene_programs_top_modules) <- 1:nrow(gene_programs_top_modules)

gene_programs_top_modules$program <- factor(gene_programs_top_modules$program, levels = sort_info$program) 
gene_programs_top_modules$Cat <- factor(gene_programs_top_modules$Cat, levels = unique(gene_programs_top_modules$Cat)) 






# 尝试展示部分programs内的module之间的相关性
Programs <- unique(gene_programs_top_modules$program)

Programs_modules <- gene_programs_top_modules[gene_programs_top_modules$program %in% Programs,]
rownames(Programs_modules) <- 1:nrow(Programs_modules)
table(Programs_modules$program)

Programs_modules_jaccard <- gene_modules_jaccard[gene_modules_jaccard$moduleA %in% Programs_modules$module & gene_modules_jaccard$moduleB %in% Programs_modules$module,]
rownames(Programs_modules_jaccard) <- 1:nrow(Programs_modules_jaccard)

# 生成热图
module_to_program <- setNames(Programs_modules$program, Programs_modules$module)
moduel_to_cat <- setNames(Programs_modules$Cat, Programs_modules$module)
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

# 构造列注释 （根据 Category ）
col_annotation <- data.frame(Category = moduel_to_cat[colnames(heatmap_matrix)])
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
rm(cat_types, colors)


# 构造行注释 （根据 Program ）
row_annotation <- data.frame(Program = module_to_program[rownames(heatmap_matrix)])

# 定义Program和对应的颜色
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
for (category in unique(sort_info$Cat)) {
  cat_programs <- sort_info$program[sort_info$Cat == category]
  n <- length(cat_programs)
  colors <- unlist(col_color_pairs[[category]])  # 获取深色和浅色
  program_colors[cat_programs] <- rep(colors, length.out = n)  # 交替分配
}

# 确保Program颜色一致性
program_colors <- setNames(program_colors, sort_info$program)
rm(generate_two_colors, col_color_pairs, category, cat_programs, n, colors)



# # 创建注释对象
# row_ha <- rowAnnotation(Program = row_annotation$Program, 
#                         col = list(Program = row_colors), 
#                         show_annotation_name = FALSE,  # 删除注释文字
#                         show_legend = FALSE,
#                         annotation_label = FALSE  # 删除注释的具体标签
# )
# col_ha <- HeatmapAnnotation(Category = col_annotation$Category, 
#                             col = list(Category = col_colors), 
#                             show_annotation_name = FALSE,  # 删除注释文字
#                             show_legend = FALSE,
#                             annotation_label = FALSE  # 删除注释的具体标签
# )




# 双层注释方案
# 创建列注释，包含 Program 和 Organ 信息
col_annotation <- data.frame(
  Program = module_to_program[colnames(heatmap_matrix)],
  Category = moduel_to_cat[colnames(heatmap_matrix)]
)

# 定义注释颜色
program_colors <- program_colors
cat_colors <- col_colors

# 创建列注释对象
col_ha <- HeatmapAnnotation(
  Program = col_annotation$Program,
  Category = col_annotation$Category,
  col = list(
    Program = program_colors,
    Category = cat_colors
  ),
  show_annotation_name = FALSE,  # 删除注释文字
  show_legend = FALSE,  # 保留图例
  annotation_label = FALSE,
  annotation_height = unit(1, "cm")  # 将色条高度调整为现在的一半
)












# 绘制热图
pdf("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap_cutoff_NoLegend.pdf", width = 10, height = 10)  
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
  row_split = col_annotation$Category,  # 按Program分组行
  column_split = col_annotation$Category,  # 按Category分组列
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
png("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap_cutofff_NoLegend.png", 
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
  row_split = col_annotation$Category,  # 按Program分组行
  column_split = col_annotation$Category,  # 按Category分组列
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
pdf("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap_cutofff_Program_Legend.pdf", width = 4, height = 6)
# 绘制列注释图例
draw(
  Legend(
    ncol = 3,
    at = names(program_colors),  # 类别名称
    legend_gp = gpar(fill = program_colors),  # 填充颜色
    title = "Program",  # 图例标题
    title_gp = gpar(fontsize = 12, fontface = "bold"),  # 标题样式
    labels_gp = gpar(fontsize = 10)  # 标签样式
  )
)
dev.off()

# 列注释2
pdf("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap_cutofff_Category_Legend.pdf", width = 4, height = 6)
# 绘制列注释图例
draw(
  Legend(
    at = names(col_colors),  # 类别名称
    legend_gp = gpar(fill = col_colors),  # 填充颜色
    title = "Category",  # 图例标题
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
pdf("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap_cutofff_color_legend.pdf", width = 4, height = 6)
draw(heatmap_legend)
dev.off()


















