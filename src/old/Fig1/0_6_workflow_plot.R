
rm(list = ls())

# 加载必要的库
library(pheatmap)

# 设置随机种子以保证结果可重复
set.seed(123)

# 构造一个25x25的基因表达矩阵
n_genes <- 25
n_cells <- 25
expression_matrix <- matrix(runif(n_genes * n_cells, min = 0, max = 1), 
                            nrow = n_genes, ncol = n_cells)

# 添加一些基因表达相似性
for (i in 1:5) { # 前5个基因更相似
  expression_matrix[i, ] <- expression_matrix[1, ] + rnorm(n_cells, mean = 0, sd = 0.05)
}

# 添加一些细胞表达相似性
for (j in 1:5) { # 前5个细胞更相似
  expression_matrix[, j] <- expression_matrix[, 1] + rnorm(n_genes, mean = 0, sd = 0.05)
}

# 将矩阵的值限制在0到1之间
expression_matrix[expression_matrix > 1] <- 1
expression_matrix[expression_matrix < 0] <- 0

# 绘制热图
# 定义从白色到#60A4E0的渐变色
color_palette <- colorRampPalette(c("white", "#60A4E0"))(100)

# 使用 pheatmap 绘制热图

pdf("figures/test/workflow_heatmap_2.pdf", width = 5, height = 5)
pheatmap(
  expression_matrix,
  color = color_palette,
  cluster_rows = F,    # 对基因进行聚类
  cluster_cols = F,    # 对细胞进行聚类
  main = "", # 标题
  #border_color = "black"
  border_color = NA,
  legend = F
)
dev.off()






rm(list = ls())

# 加载必要的库
library(pheatmap)

# 设置随机种子以保证结果可重复
set.seed(456)

# 构造一个25x25的基因表达矩阵
n_genes <- 25
n_cells <- 25
expression_matrix <- matrix(runif(n_genes * n_cells, min = 0, max = 1), 
                            nrow = n_genes, ncol = n_cells)

# 添加一些基因表达相似性
for (i in c(2,8,9,11,12)) { # 前5个基因更相似
  expression_matrix[i, ] <- expression_matrix[1, ] + rnorm(n_cells, mean = 0, sd = 0.05)
}

# 添加一些细胞表达相似性
for (j in c(3,11,12,13,16,25)) { # 前5个细胞更相似
  expression_matrix[, j] <- expression_matrix[, 1] + rnorm(n_genes, mean = 0, sd = 0.05)
}

# 将矩阵的值限制在0到1之间
expression_matrix[expression_matrix > 1] <- 1
expression_matrix[expression_matrix < 0] <- 0

# 绘制热图
# 定义从白色到#60A4E0的渐变色
color_palette <- colorRampPalette(c("white", "#FF7F50"))(100)

# 使用 pheatmap 绘制热图

pdf("figures/test/workflow_heatmap_3.pdf", width = 5, height = 5)
pheatmap(
  expression_matrix,
  color = color_palette,
  cluster_rows = F,    # 对基因进行聚类
  cluster_cols = F,    # 对细胞进行聚类
  main = "", # 标题
  #border_color = "black"
  border_color = NA,
  legend = F
)
dev.off()







rm(list = ls())

# 加载必要的库
library(pheatmap)

# 设置随机种子以保证结果可重复
set.seed(2415)

# 构造一个25x25的基因表达矩阵
n_genes <- 25
n_cells <- 25
expression_matrix <- matrix(runif(n_genes * n_cells, min = 0, max = 1), 
                            nrow = n_genes, ncol = n_cells)

# 添加一些基因表达相似性
for (i in c(3,14,15,16,21)) { # 前5个基因更相似
  expression_matrix[i, ] <- expression_matrix[1, ] + rnorm(n_cells, mean = 0, sd = 0.05)
}

# 添加一些细胞表达相似性
for (j in c(1,11,15,21,22,23)) { # 前5个细胞更相似
  expression_matrix[, j] <- expression_matrix[, 1] + rnorm(n_genes, mean = 0, sd = 0.05)
}

# 将矩阵的值限制在0到1之间
expression_matrix[expression_matrix > 1] <- 1
expression_matrix[expression_matrix < 0] <- 0

# 绘制热图
# 定义从白色到#60A4E0的渐变色
color_palette <- colorRampPalette(c("white", "#90EE90"))(100)

# 使用 pheatmap 绘制热图

pdf("figures/test/workflow_heatmap_1.pdf", width = 5, height = 5)
pheatmap(
  expression_matrix,
  color = color_palette,
  cluster_rows = F,    # 对基因进行聚类
  cluster_cols = F,    # 对细胞进行聚类
  main = "", # 标题
  #border_color = "black"
  border_color = NA,
  legend = F
)
dev.off()



