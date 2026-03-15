


library(ggplot2)
library(reshape2)
library(gridExtra)
library(scales)

rm(list =ls())

plot_data <- read.csv("data/gwas_analysis/gaws.brain.csv")
plot_data$ER <- (plot_data$cluster_go_count / plot_data$cluster_size) /
  (plot_data$genome_go_count / plot_data$total_gene_number)
plot_data$logP <- ifelse(plot_data$pValueAdjusted > 0.05, NA, -log10(plot_data$pValueAdjusted))

head(plot_data)

plot_data <- plot_data[, c("cluster_id", "mp_id", "pValueAdjusted","ER", "logP")]
plot_data <- plot_data[order(plot_data$cluster_id),]
plot_data$cluster_id <- gsub("M000", "M", plot_data$cluster_id)
plot_data$cluster_id <- gsub("M00", "M", plot_data$cluster_id)
plot_data$cluster_id <- gsub("M0", "M", plot_data$cluster_id)

show_disease <- c(
  "Multiple sclerosis",
  "Alzheimer's disease"
)


show_programs <- c(
  "M43",  # microglia-specific program
  "M9",   # M2 macrophages / border-associated macrophages
  "M41",  # T cell-specific program
  "M36"   # inflammatory response program
)
plot_data <- plot_data[plot_data$mp_id %in% show_disease,]


#plot_data <- plot_data[plot_data$mp_id %in% show_disease &
#                         plot_data$cluster_id %in% show_programs, ]
plot_data$cluster_id <- factor(plot_data$cluster_id, levels = unique(plot_data$cluster_id))


# 添加P值和ER的截断值
plot_data$logP_capped <- pmin(plot_data$logP, 10)
plot_data$ER_capped   <- pmin(plot_data$ER, 10)




pdf("figures/Fig_5/Fig5C_gwas_brain_cutoff.pdf", width = 10, height = 3.5)
ggplot(plot_data, aes(
  x = cluster_id,
  y = mp_id,
  size = ER_capped,
  fill = logP_capped
)) +
  geom_point(shape = 21, color = "white", stroke = 0.7) +
  
  # 点大小：ER富集倍数，封顶在5
  scale_size_continuous(
    range  = c(1, 9),            # 视觉区分更清晰，避免过大遮挡
    breaks = c(1, 5, 10),        # 图例里的刻度
    limits = c(0, 10),              # cap 在5
    name   = "ER"
  ) +
  
  # 点填色：-log10(adj P)，封顶在10
  scale_fill_gradientn(
    colours = c("#F9F9F9", "#F5C567", "#E25341", "#7F1D1D"),
    values  = scales::rescale(c(0, 3, 6, 10), to = c(0, 1)),
    limits  = c(0, 10),
    name    = expression(-log[10]("Padj"))
  ) +
  
  theme_minimal() +
  theme(
    panel.border   = element_rect(color = "black", fill = NA, size = 1.5),
    panel.grid     = element_blank(),
    axis.ticks        = element_line(color = "black", size = 0.5),
    axis.title.x   = element_blank(),
    axis.title.y   = element_blank(),
    axis.text      = element_text(color = "black"),
    axis.text.x    = element_text(angle = 45, hjust = 1, size = 14),
    axis.text.y    = element_text(size = 14),
    axis.title     = element_text(color = "black"),
    legend.text    = element_text(color = "black"),
    legend.title   = element_text(color = "black", face = "bold"),
    legend.key.height = unit(0.6, "cm"),
    legend.key.width  = unit(0.6, "cm")
  ) +
  
  guides(
    size = guide_legend(
      override.aes = list(
        shape  = 21,
        fill   = "grey70",
        color  = "white",
        stroke = 0.7
      ),
      order = 1
    ),
    fill = guide_colorbar(
      order = 2,
      ticks.colour   = "black",
      ticks.linewidth = 0.5,
      frame.colour   = "black",
      frame.linewidth = 0.5,
      barheight      = unit(4, "cm")
    )
  )
dev.off()



# 原始版本
pdf("figures/Fig_5/Fig5C_gwas_brain.pdf", width = 10, height = 3.5)
ggplot(plot_data, aes(x = cluster_id, y = mp_id, size = ER, fill = logP)) +
  geom_point(shape = 21, color = "white") + 
  scale_size(range = c(2, 10), name = "ER") + 
  scale_fill_gradient(
    low = "white", 
    high = "red", 
    na.value = "transparent", 
    name    = expression(-log[10]("Padj"))
  ) +
  theme_minimal() + 
  theme(
    panel.border = element_rect(color = "black", fill = NA, size = 1.5), 
    panel.grid = element_blank(), 
    axis.title.x = element_blank(),
    axis.title.y = element_blank(),
    axis.text = element_text(color = "black"),
    axis.text.x = element_text(angle = 45, hjust = 1, size = 14),
    axis.text.y = element_text(size = 14),
    axis.title = element_text(color = "black"),
    legend.text = element_text(color = "black"),
    legend.title = element_text(color = "black") 
  ) +
  guides(
    size = guide_legend(override.aes = list(shape = 21, fill = "black", color = "black")), 
    fill = guide_colorbar(order = 2, ticks.colour = "black",ticks.linewidth = 0.5, ) 
  )
dev.off()

