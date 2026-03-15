
rm(list =ls())

# 尝试使用弦图来可视化基因程序
library(circlize)
library(dplyr)
library(ComplexHeatmap)
library(RColorBrewer)
library(digest)
library(stringr)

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






# 循环画图
for (M in unique(gene_programs$Group)[1:length(unique(gene_programs$Group))]) {
  Program_M <- gene_programs[gene_programs$Group == M,]
  if (nrow(Program_M) > 50) {
    Program_M <- Program_M[1:50,]
  }
  
  Program_M_edges <- gene_programs_edges[gene_programs_edges$program == M,]
  Program_M_edges <- Program_M_edges[Program_M_edges$geneA%in%Program_M$Gene & Program_M_edges$geneB%in%Program_M$Gene,]
  
  Program_M <- Program_M[Program_M$Gene %in% unique(c(Program_M_edges$geneA,Program_M_edges$geneB)),]
  
  Program_M_modules <- gene_modules2programs[gene_modules2programs$program == M,]
  
  get_module_info <- function(Program_info, Program_modules, gene_modules) {
    library(dplyr)
    
    cur_modules <- Program_modules$module
    filtered_gm <- gene_modules %>%
      filter(
        Gene %in% Program_info$Gene,
        ModuleID %in% cur_modules
      )
    
    source_info <- filtered_gm %>%
      group_by(Gene) %>%
      slice_max(order_by = Degree, with_ties = FALSE) %>%
      ungroup() %>%
      select(Gene, Dataset, ModuleID)
    out_df <- Program_info %>%
      left_join(source_info, by = "Gene")
    
    return(out_df)
  }
  Program_M_anno <- get_module_info(Program_M, Program_M_modules, gene_modules)
  
  rm(Program_M, Program_M_modules)
  
  
  module_contrib <- Program_M_anno %>%
    group_by(ModuleID) %>%
    summarise(module_contribution = n()) %>%
    ungroup() %>%
    arrange(desc(module_contribution)) %>%
    mutate(module_rank = row_number())  # 添加连续数字的排序列
  
  # 将贡献度信息合并回 Program_M_anno
  Program_M_anno2 <- Program_M_anno %>%
    left_join(module_contrib, by = "ModuleID") %>%
    arrange(module_rank, Rank)  # 先按 module_rank 排序，再按 Rank
  
  
  
  
  # 1) 数据准备
  
  df_anno <- Program_M_anno2
  df_anno$Symbl[df_anno$Symbl == ''] <- df_anno$Gene[df_anno$Symbl == '']
  
  df_edges <- Program_M_edges
  
  
  genes_order <- df_anno$Gene
  
  
  # 根据 SampleNum 做颜色映射 (从大到小 -> 深色到浅色 或者相反)
  min_num <- min(df_anno$SampleNum)
  max_num <- max(df_anno$SampleNum)
  if (min_num == max_num) {
    max_num = max_num+1
  }
  
  col_fun_gene <- colorRamp2(
    breaks = c(min_num, max_num),
    # 浅蓝到深蓝仅作示例，你可用其他配色
    colors = c("pink", "red")
  )
  
  # 为每个基因分配颜色
  df_anno$gene_color <- col_fun_gene(df_anno$SampleNum)
  
  
  # 为 module分配颜色
  set.seed(123) # 保证演示可复现
  all_modules <- unique(df_anno$ModuleID)
  mod_colors <- colorRampPalette(brewer.pal(12, "Paired"))(length(all_modules))
  names(mod_colors) <- all_modules
  

  # 构造 gap.after
  mod_info <- df_anno %>%
    group_by(ModuleID) %>%
    summarise(n_gene = n()) %>%
    ungroup()
  
  gap_small <- 0
  gap_big <- 1
  
  gap_vec <- numeric(length(genes_order))
  count_in_module <- 0
  current_module <- df_anno$ModuleID[1]
  
  for(i in seq_along(genes_order)) {
    this_module <- df_anno$ModuleID[i]
    count_in_module <- count_in_module + 1
    total_in_module <- mod_info$n_gene[mod_info$ModuleID == this_module]
    
    if(count_in_module == total_in_module) {
      # 到达该模块最后一个基因 -> 留大缝隙
      gap_vec[i] <- gap_big
      count_in_module <- 0
    } else {
      # 同一模块内部
      gap_vec[i] <- gap_small
    }
  }
  
  # 生成连线数据(如果只想保留最强1/10, 可以先在 df_edges 里排序后截取)
  df_links <- df_edges %>%
    filter(geneA %in% genes_order, geneB %in% genes_order)
  
  # 
  min_pcor <- min(df_links$sum_pcor)
  max_pcor <- max(df_links$sum_pcor)
  if (min_pcor == max_pcor) {
    max_pcor = max_pcor+1
  }
  
  col_fun_link <- colorRamp2(
    breaks = c(min_pcor, max_pcor),
    colors = c("#C1E5C1", "#006400") # 浅绿 -> 深绿
  )
  df_links$link_col <-  col_fun_link(df_links$sum_pcor)
  
  
  #########################
  ## 2) 绘图
  #########################
  pdf(str_c("figures/programs_circlize/Program_",M,"_circos.pdf"), width = 4, height = 4)
  
  circos.clear()
  
  # 设置 circlize 参数
  circos.par(
    start.degree = 90,
    gap.after = gap_vec,   # 我们自定义的间隙
    track.margin = c(0, 0),
    clock.wise = TRUE,
    canvas.xlim = c(-1.5, 1.5),
    canvas.ylim = c(-1.5, 1.5)
  )
  
  # 先画 chordDiagram
  # 不显示默认刻度 (annotationTrack=NULL)
  chordDiagram(
    x = df_links[, c("geneA", "geneB", "sum_pcor")],
    order = genes_order,
    grid.col = NA,          # 不自动给sector上色
    col = df_links$link_col,
    transparency = 0.5,                
    link.border = NA,
    directional = FALSE,
    scale = TRUE,
    annotationTrack = NULL,
    preAllocateTracks = 2   # 预留2圈
  )
  
  ########
  # 内圈 (track.index=2): 绘制模块色 + 黑框
  ########
  circos.trackPlotRegion(
    track.index = 2,
    ylim = c(0, 1),     # 这里保持 0~1 即可，不去依赖 track.height
    bg.border = NA,
    panel.fun = function(x, y) {
      # 获取当前 sector 的基因名 + 扇区范围
      gene_name <- get.cell.meta.data("sector.index")
      xlim <- get.cell.meta.data("xlim")
      
      # 假设你有一个 df_anno 数据框，存放基因对应的 module
      this_module <- df_anno$ModuleID[df_anno$Gene == gene_name][1]
      
      this_mod_col <- mod_colors[this_module]
      
      # # 下面只是一个示例：根据 module_id 动态生成颜色
      # mod_hash <- digest(this_module, algo = "crc32") 
      # # 将hash的前6位转成数，再取模，得到0~16777215之间的整数
      # hash_num <- as.numeric(paste0("0x", substr(mod_hash, 1, 6))) %% 16777216
      # set.seed(hash_num)
      # this_mod_col <- hsv(runif(1), 0.5, 0.9)
      
      # ========== 重点：手动指定“环带”的内外半径 ========== 
      r_inner <- -0.3
      r_outer <- -0.05
      
      # 用circos.rect来画矩形
      circos.rect(
        xleft  = xlim[1],
        xright = xlim[2],
        ybottom= r_inner,  # 内半径
        ytop   = r_outer,  # 外半径
        col    = this_mod_col,
        border = this_mod_col,
        lwd    = 0.5
      )
    }
  )
  
  ########
  # 外圈 (track.index=1): 绘制 gene_color + 黑框 + 基因标签(朝向圆心)
  ########
  circos.trackPlotRegion(
    track.index = 1,
    ylim = c(0,1),
    bg.border = NA,
    panel.fun = function(x, y) {
      gene_name <- get.cell.meta.data("sector.index")
      xlim <- get.cell.meta.data("xlim")
      
      # 取 gene_color
      gcol <- df_anno$gene_color[df_anno$Gene == gene_name]
      if(length(gcol) == 0 || is.na(gcol)) {
        gcol <- "#AAAAAA"
      }
      
      # ========== 重点：手动指定“环带”的内外半径 ========== 
      r_inner <- -1
      r_outer <- -0.65
      
      # 用circos.rect来画矩形
      circos.rect(
        xleft  = xlim[1],
        xright = xlim[2],
        ybottom= r_inner,  # 内半径
        ytop   = r_outer,  # 外半径
        col    = gcol,
        border = "black",
        lwd    = 0.5
      )
      
      # 基因名
      circos.text(
        x = mean(xlim),
        y = -0.6,
        labels = df_anno$Symbl[df_anno$Gene == gene_name],
        facing = "clockwise",
        niceFacing = TRUE,
        adj = c(0, 0.5),
        cex = 0.6
      )
    }
  )
  
  dev.off()
 
  module_legend <- Legend(
    labels = names(mod_colors),
    legend_gp = gpar(fill = mod_colors),
    title = "",
    title_gp = gpar(fontsize = 10, fontface = "bold"),
    labels_gp = gpar(fontsize = 8)
  )
  pdf(str_c("figures/programs_circlize/Program_",M,"_circos_legend.pdf"), width = 6, height = 6)
  draw(module_legend, x = unit(0.5, "npc"), y = unit(0.5, "npc"))
  dev.off()
  
}

