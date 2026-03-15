
rm(list =ls())
gc()

# 尝试使用桑基图展示从modules到program的关系
library(networkD3)






# 读取 modules 
gene_modules <- read.table("data/human_gene_programs/freeze6/gep.gene.annotation.txt",
                           header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
gene_modules <- gene_modules[,-11]
gc()

# 读取 modules 和 programs 的对应信息
gene_modules2programs <- read.table("data/human_gene_programs/freeze6/Pannetwork.modules.txt",
                                    header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_modules2programs) <- c("module","program")

# 读取 programs (含注释信息的为Pannetwork.programs.txt, 不含的为 Pannetwork.clusters.txt）
gene_programs <- read.table("data/human_gene_programs/freeze6/Pannetwork.programs.txt",
                            header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
gene_programs <- gene_programs[,-9]
gc()
table(gene_programs$Group)


# 生成桑基图所需的数据








# 定义数据集、模块和程序
# 定义基因集
genes_ds1 <- paste0("Gene", 1:100)
genes_ds2 <- c(paste0("Gene", 1:85), paste0("Gene", 101:110))
genes_ds3 <- c(paste0("Gene", 6:95), paste0("Gene", 106:120))

# 定义模块大小
modules_sizes_ds1 <- c(30, 24, 21, 17, 8)
modules_sizes_ds2 <- c(25, 23, 19, 16, 12)
modules_sizes_ds3 <- c(29, 22, 19, 17, 15, 13)

# 定义模块分配逻辑函数
assign_genes_to_modules <- function(genes, module_sizes, cross_ref = NULL) {
  modules <- vector("list", length(module_sizes))
  remaining_genes <- genes
  for (i in seq_along(module_sizes)) {
    if (!is.null(cross_ref) && length(cross_ref) > 0) {
      # 根据 cross_ref 优先分配共表达基因
      cross_genes <- intersect(remaining_genes, cross_ref)
      selected_genes <- sample(cross_genes, min(module_sizes[i], length(cross_genes)))
    } else {
      # 随机分配
      selected_genes <- sample(remaining_genes, module_sizes[i])
    }
    modules[[i]] <- selected_genes
    remaining_genes <- setdiff(remaining_genes, selected_genes)
  }
  modules
}

# 分配基因到模块
modules_ds1 <- assign_genes_to_modules(genes_ds1, modules_sizes_ds1)
modules_ds2 <- assign_genes_to_modules(genes_ds2, modules_sizes_ds2, unlist(modules_ds1))
modules_ds3 <- assign_genes_to_modules(genes_ds3, modules_sizes_ds3, unlist(modules_ds1))


# 模块名
module_names_ds1 <- paste0("D1M", seq_along(modules_sizes_ds1))
module_names_ds2 <- paste0("D2M", seq_along(modules_sizes_ds2))
module_names_ds3 <- paste0("D3M", seq_along(modules_sizes_ds3))



# 模块和基因的映射
modules <- c(module_names_ds1, module_names_ds2, module_names_ds3)
module_genes <- c(modules_ds1, modules_ds2, modules_ds3)



# 定义程序并分配模块到程序
programs <- c("Program1", "Program2", "Program3", "Program4", "Program5")
module_to_program <- c(
  "Program1", "Program2", "Program3", "Program4", "Program5",
  "Program2", "Program1", "Program3", "Program5", "Program4",
  "Program1", "Program3", "Program2", "Program4", "Program5","Program1"
)


# 汇总桑基图数据
dataset_to_module <- data.frame(
  source = rep(c(0, 1, 2), c(length(modules_sizes_ds1), length(modules_sizes_ds2), length(modules_sizes_ds3))),
  target = 3:(2 + length(modules)),
  value = c(modules_sizes_ds1, modules_sizes_ds2, modules_sizes_ds3)
)

module_to_program_links <- data.frame(
  source = 3:(2 + length(modules)),
  target = match(module_to_program, programs) + 2 + length(modules),
  value = c(modules_sizes_ds1, modules_sizes_ds2, modules_sizes_ds3) # 从模块到程序的大小等于模块本身的大小
)


# 合并链接数据
links <- rbind(dataset_to_module, module_to_program_links)

# 定义节点
nodes <- data.frame(
  name = c(paste0("Dataset", 1:3), modules, programs)
)
nodes$name <- factor(nodes$name, levels = nodes$name)


# 绘制桑基图
sankey <- sankeyNetwork(
  Links = links,
  Nodes = nodes,
  Source = "source",
  Target = "target",
  Value = "value",
  NodeID = "name",
  units = "Genes",
  fontSize = 12,
  nodeWidth = 30
)

sankey


#




