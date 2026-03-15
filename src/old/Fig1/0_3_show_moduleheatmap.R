
rm(list =ls())
gc()

# 尝试使用热图来可视化module之间的相关性
library(pheatmap)
library(ggplot2)
library(stringr)


# ！！！！！！！读取 modules 之间的jaccard index， 这里需要完整的数据！而非只有显著的
gene_modules_jaccard <- read.table("data/human_gene_programs/freeze6/gep_network_0.10.txt",
                                   header = F,quote = "",sep = "\t")
colnames(gene_modules_jaccard) <- c("moduleA","moduleB","jaccard_index")


# 读取 modules 和 programs 的对应信息
gene_modules2programs <- read.table("data/human_gene_programs/freeze6/Pannetwork.modules.txt",
                                    header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_modules2programs) <- c("module","program")



# 尝试展示关于眼睛的部分programs内的module之间的相关性
Programs <- c("M0077", "M0073", "M0071", "M0057", "M0098", "M0093", 
              "M0079", "M0083", "M0090", "M0069", "M0085", "M0078", 
              "M0099", "M0086", "M0051", "M0089", "M0080", "M0076")
Programs_modules <- gene_modules2programs[gene_modules2programs$program %in% Programs,]
rownames(Programs_modules) <- 1:nrow(Programs_modules)
table(Programs_modules$program)

Programs_modules_jaccard <- gene_modules_jaccard[gene_modules_jaccard$moduleA %in% Programs_modules$module & gene_modules_jaccard$moduleB %in% Programs_modules$module,]
rownames(Programs_modules_jaccard) <- 1:nrow(Programs_modules_jaccard)

# 生成热图
module_to_program <- setNames(Programs_modules$program, Programs_modules$module)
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
# 将自相关改为1
diag(heatmap_matrix) <- 1

# !!!!!!!!!!!由于目前缺少小于0.1的值，因此随机填充一些值, 后期需要用真实数据替代！！！！
heatmap_matrix[heatmap_matrix == 0] <- runif(sum(heatmap_matrix == 0), min = 0, max = 0.099999)



# 创建行列注释
row_annotation <- data.frame(Program = module_to_program[rownames(heatmap_matrix)])
col_annotation <- data.frame(Program = module_to_program[colnames(heatmap_matrix)])
row_annotation_colors <- list(Program = rainbow(length(unique(row_annotation$Program))))
col_annotation_colors <- list(Program = rainbow(length(unique(col_annotation$Program))))

pdf("figures/test/eyes_programs_heatmap.pdf", width = 11, height = 10)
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



png("figures/test/eyes_programs_heatmap.png", width = 3300, height = 3000, res = 600)  # 设置分辨率为300dpi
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
    colorRampPalette(c("#4575B4", "#91BFDB", "#E0F3F8", "#FFFFBF", "#FEE090"))(15),
    colorRampPalette(c("#FEE090", "#FC8D59", "#D73027"))(85)
  )
)
dev.off()






