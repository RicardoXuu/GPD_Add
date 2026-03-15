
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



# ！！！！！！！读取 modules 之间的jaccard index， 这里仅有前100个模块的数据。
gene_modules_jaccard <- read.table("data/old_data/human_gene_programs/freeze6/gep_network.details.selected.txt",
                                   header = F,quote = "",sep = "\t")
gene_modules_jaccard <- gene_modules_jaccard[,c(1,2,5)]
colnames(gene_modules_jaccard) <- c("moduleA","moduleB","jaccard_index")


# 读取 modules 和 programs 的对应信息
gene_modules2programs <- read.table("data/old_data/human_gene_programs/freeze6/Pannetwork.modules.txt",
                                    header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_modules2programs) <- c("module","program")

# 读取 programs 的注释信息
gene_programs_annotation <- read.xlsx("data/old_data/human_gene_programs/freeze6/Pannetwork.freeze6_Add_CatInfo.xlsx", sheet = 4)

# 读取针对每个 programs 提取的Top module
gene_programs_top_modules <- read.table("data/old_data/human_gene_programs/freeze6/reduced.top100.gep_network_0.15.txt",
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
# Programs <- c("M0077", "M0073", "M0071", "M0057", "M0098", "M0093", 
#               "M0079", "M0083", "M0090", "M0069", "M0085", "M0078", 
#               "M0099", "M0086", "M0051", "M0089", "M0080", "M0076")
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





################### 热图设计1
# 创建行列注释
row_annotation <- data.frame(Program = module_to_program[rownames(heatmap_matrix)])
col_annotation <- data.frame(Category = moduel_to_cat[colnames(heatmap_matrix)])
row_annotation_colors <- list(Program = rainbow(length(unique(row_annotation$Program))))
col_annotation_colors <- list(Category = rainbow(length(unique(col_annotation$Category))))

# 计算分组间的 gap，都按照Category分组
row_gaps <- which(diff(as.numeric(factor(col_annotation$Category))) != 0)
col_gaps <- which(diff(as.numeric(factor(col_annotation$Category))) != 0)


pdf("figures/test/top100_programs_sample_modules_heatmap_sortbycat.pdf", width = 11, height = 10)
pheatmap(
  mat = heatmap_matrix,
  annotation_row = row_annotation,
  annotation_col = col_annotation,
  annotation_colors = list(row_annotation_colors, col_annotation_colors),
  cluster_rows = FALSE,
  cluster_cols = FALSE,
  show_rownames = FALSE,  # 删除行名
  show_colnames = FALSE,  # 删除列名
  display_numbers = FALSE,  # 不打印数字
  main = NA,  # 不打印标题
  annotation_legend = FALSE,  # 取消注释的 legend
  annotation_names_row = FALSE,  # 删除行注释的标题
  annotation_names_col = FALSE,  # 删除列注释的标题
  color = c(
    colorRampPalette(c("#4575B4", "#91BFDB", "#E0F3F8", "#FFFFBF","#FEE090"))(15),
    colorRampPalette(c("#FEE090", "#FC8D59", "#D73027"))(85)
  ),
)
dev.off()


png("figures/test/top100_programs_sample_modules_heatmap_sortbycat.png", width = 3300, height = 3000, res = 600)  # 设置分辨率为300dpi
pheatmap(
  mat = heatmap_matrix,
  annotation_row = row_annotation,
  annotation_col = col_annotation,
  annotation_colors = list(row_annotation_colors, col_annotation_colors),
  cluster_rows = FALSE,
  cluster_cols = FALSE,
  show_rownames = FALSE,  # 删除行名
  show_colnames = FALSE,  # 删除列名
  display_numbers = FALSE,  # 不打印数字
  main = NA,  # 不打印标题
  annotation_legend = FALSE,  # 取消注释的 legend
  annotation_names_row = FALSE,  # 删除行注释的标题
  annotation_names_col = FALSE,  # 删除列注释的标题
  #gaps_row = row_gaps,  # 添加行间隙
  #gaps_col = col_gaps,   # 添加列间隙
  #cellwidth = 0.01,  # 计算单元格宽度
  #cellheight = 0.01,  # 计算单元格高度
  color = c(
    colorRampPalette(c("#4575B4", "#91BFDB", "#E0F3F8", "#FFFFBF", "#FEE090"))(15),
    colorRampPalette(c("#FEE090", "#FC8D59", "#D73027"))(85)
  )
)
dev.off()




png("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap.png", width = 3300, height = 3000, res = 600)  # 设置分辨率为300dpi
pheatmap(
  mat = heatmap_matrix,
  annotation_row = row_annotation,
  annotation_col = col_annotation,
  annotation_colors = list(row_annotation_colors, col_annotation_colors),
  cluster_rows = FALSE,
  cluster_cols = FALSE,
  show_rownames = FALSE,  # 删除行名
  show_colnames = FALSE,  # 删除列名
  display_numbers = FALSE,  # 不打印数字
  main = NA,  # 不打印标题
  annotation_legend = FALSE,  # 取消注释的 legend
  annotation_names_row = FALSE,  # 删除行注释的标题
  annotation_names_col = FALSE,  # 删除列注释的标题
  gaps_row = row_gaps,  # 添加行间隙
  gaps_col = col_gaps,   # 添加列间隙
  cellwidth = 0.085,  # 计算单元格宽度
  cellheight = 0.085,  # 计算单元格高度
  color = c(
    colorRampPalette(c("#4575B4", "#91BFDB", "#E0F3F8", "#FFFFBF", "#FEE090"))(15),
    colorRampPalette(c("#FEE090", "#FC8D59", "#D73027"))(85)
  )
)
dev.off()
###################









################### 热图设计2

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
row_colors <- setNames(program_colors, sort_info$program)
rm(generate_two_colors, col_color_pairs, program_colors, category, cat_programs, n, colors)



# 创建注释对象
row_ha <- rowAnnotation(Program = row_annotation$Program, 
                        col = list(Program = row_colors), 
                        show_annotation_name = FALSE,  # 删除注释文字
                        show_legend = FALSE,
                        annotation_label = FALSE  # 删除注释的具体标签
)
col_ha <- HeatmapAnnotation(Category = col_annotation$Category, 
                            col = list(Category = col_colors), 
                            show_annotation_name = FALSE,  # 删除注释文字
                            show_legend = FALSE,
                            annotation_label = FALSE  # 删除注释的具体标签
)

# 创建颜色映射，限制在 [0, 1]
col_fun <- colorRamp2(
  breaks = seq(0, 1, length.out = 100),  # 严格限制颜色区间为 [0, 1]
  colors = c(
    colorRampPalette(c("#4575B4", "#91BFDB", "#FEE090"))(15),
    colorRampPalette(c("#FEE090", "#FC8D59", "#D73027"))(85)
  )
)


# 绘制热图
pdf("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap.pdf", width = 11, height = 10)  
grid.rect(gp = gpar(fill = "#F0F0F0", col = NA)) 
Heatmap(
  matrix = heatmap_matrix,
  name = " ",  # 图例名称
  top_annotation = col_ha,  # 添加列注释
  left_annotation = row_ha,  # 添加行注释
  cluster_rows = FALSE,  # 禁止行聚类
  cluster_columns = FALSE,  # 禁止列聚类
  show_row_names = FALSE,  # 删除行名
  show_column_names = FALSE,  # 删除列名
  row_split = col_annotation$Category,  # 按Program分组行
  column_split = col_annotation$Category,  # 按Category分组列
  row_gap = unit(0.25, "mm"),
  column_gap = unit(0.25, "mm"),
  row_title = NULL,  # 删除行分组标签
  column_title = NULL,  # 删除列分组标签
  use_raster = FALSE,  # 不使用raster绘图
  col = col_fun,
  heatmap_legend_param = list(
    title = NULL,  # 删除颜色图例的标题
    at = c(0, 0.15, 1),  # 标注 0、0.15 和 1 的位置
    labels = c("0", "0.15", "1"),  # 对应标注的标签
    legend_height = unit(4, "cm")  # 调整颜色图例高度
  )
)
dev.off()

# 绘制热图
png("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap_NoLegend.png", width = 3000, height = 3000, res = 600)  # 设置分辨率为300dpi
Heatmap(
  matrix = heatmap_matrix,
  name = " ",  # 图例名称
  top_annotation = col_ha,  # 添加列注释
  left_annotation = row_ha,  # 添加行注释
  cluster_rows = FALSE,  # 禁止行聚类
  cluster_columns = FALSE,  # 禁止列聚类
  show_row_names = FALSE,  # 删除行名
  show_column_names = FALSE,  # 删除列名
  row_split = col_annotation$Category,  # 按Program分组行
  column_split = col_annotation$Category,  # 按Category分组列
  row_gap = unit(0.25, "mm"),
  column_gap = unit(0.25, "mm"),
  row_title = NULL,  # 删除行分组标签
  column_title = NULL,  # 删除列分组标签
  use_raster = FALSE,  # 不使用raster绘图
  col = col_fun,
  heatmap_legend_param = list(
    title = NULL,  # 删除颜色图例的标题
    at = c(0, 0.15, 1),  # 标注 0、0.15 和 1 的位置
    labels = c("0", "0.15", "1"),  # 对应标注的标签
    legend_height = unit(4, "cm")  # 调整颜色图例高度
  ),
  show_heatmap_legend = FALSE
)
dev.off()


# 构建单独保存列注释和颜色的Legend
# 列注释
pdf("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap_Category_Legend.pdf", width = 4, height = 6)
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
  at = c(0, 0.15, 1), # 标注 0、0.15 和 1 的位置
  labels = c("0", "0.15", "1"),  # 标注对应的标签
  legend_height = unit(4, "cm")  # 设置图例高度
)
pdf("figures/test/top100_programs_sample_modules_heatmap_sortbycat_gap_color_legend.pdf", width = 4, height = 6)
draw(heatmap_legend)
dev.off()
