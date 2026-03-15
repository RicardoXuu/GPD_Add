


library(ggplot2)
library(reshape2)
library(gridExtra)

rm(list =ls())

plot_data <- read.csv("data/gwas.blood.bone.marrow.csv")
plot_data$logP <- ifelse(plot_data$pValueAdjusted > 0.05, NA, -log10(plot_data$pValueAdjusted))
plot_data <- plot_data[, c("cluster_id", "mp_id", "ER", "pValueAdjusted","logP")]



pdf("plot/gwas_blood_bone_marrow.pdf", width = 20, height = 8)
ggplot(plot_data, aes(x = cluster_id, y = mp_id, size = ER, fill = logP)) +
  geom_point(shape = 21, color = "white") + 
  scale_size(range = c(2, 10), name = "ER") + 
  scale_fill_gradient(
    low = "white", 
    high = "red", 
    na.value = "transparent", 
    name = "-log(P)"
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











plot_data_sub <- plot_data[plot_data$mp_id%in%unique(plot_data$mp_id)[1:10] & 
                             plot_data$cluster_id%in%unique(plot_data$cluster_id)[1:10], ]

pdf("plot/gwas_blood_bone_marrow_subset.pdf", width = 7, height = 4)
ggplot(plot_data_sub, aes(x = cluster_id, y = mp_id, size = ER, fill = logP)) +
  geom_point(shape = 21, color = "white") + 
  scale_size(range = c(2, 10), name = "ER") + 
  scale_fill_gradient(
    low = "white", 
    high = "red", 
    na.value = "transparent", 
    name = "-log(P)"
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






plot_data$logP_capped <- pmin(plot_data$logP, 12) 
plot_data$ER_capped <- pmin(plot_data$ER, 10)    
pdf("plot/gwas_blood_bone_marrow_cutoff.pdf", width = 20, height = 8)
ggplot(plot_data, aes(x = cluster_id, y = mp_id, size = ER_capped, fill = logP_capped)) +
  geom_point(shape = 21, color = "white") + 
  scale_size(
    range = c(2, 10),
    name = "ER"
  ) + 
  scale_fill_gradient(
    low = "white", 
    high = "red", 
    na.value = "transparent", 
    name = "-log(P)"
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
    size = guide_legend(
      override.aes = list(shape = 21, fill = "black", color = "black")
    ), 
    fill = guide_colorbar(
      order = 2, 
      ticks.colour = "black", 
      ticks.linewidth = 0.5
    ) 
  )
dev.off()





