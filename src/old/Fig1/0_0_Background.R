

# 这里我们尝试处理 gene_programs (freeze6, 20241211) 的数据，其中
# module : 从一组单细胞测序数据中使用SingleCellGGM和MCL聚类计算得到的存在共表达关系的模块
# program : 计算模块之间的重叠度（jaccard index），并将jaccard index作为edges，使用MCL，将相似的模块聚类得到program。
#           并对模块内的基因按照它们出现在数据集中的次数排序，并取前（包括的最大的模块的大小）个基因作为该program中的基因

options(stringsAsFactors = F)

# 1. 读取数据

# 读取 modules 
gene_modules <- read.table("data/human_gene_programs/freeze6/gep.gene.annotation.txt",
                           header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
gene_modules <- gene_modules[,-11]
gc()

table(gene_modules$Dataset)

# 读取 modules 之间的jaccard index
gene_modules_jaccard <- read.table("data/human_gene_programs/freeze6/gep_network_0.15.txt",
                                   header = F,quote = "",sep = "\t")
colnames(gene_modules_jaccard) <- c("moduleA","moduleB","jaccard_index")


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


# 读取 programs 的类型统计信息
gene_programs_summary <- read.table("data/human_gene_programs/freeze6/Pannetwork.programs.summary.txt",
                                    header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)


# 读取 programs 内的基因之间的关系, 其中 
# found_counts 表示该基因对在多少个数据集内检测到共表达（pcor大于某个阈值），sum_pcor 表示该基因对在这些数据集中的pcor之和
gene_programs_edges <- read.table("data/human_gene_programs/freeze6/Pannetwork.edges.txt",
                                  header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_programs_edges) <- c('program',"geneA","geneB", "symbolA","symbolB", "found_counts", "sum_pcor")




