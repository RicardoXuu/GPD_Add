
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
library(dplyr)


# 读取组织信息
tissue_origins <- read.table("data/census_human/tissue.origins.txt", 
                             header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA")
colnames(tissue_origins) <- c("run","organ")
table(tissue_origins$organ)
sort(unique(tissue_origins$organ))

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
  "adrenal gland" = "Others",
  "esophagus" = "Others",
  "gallbaldder" = "Others",
  "liver" = "Liver",
  "pleura" = "Others",
  "thyroid gland" = "Others",
  "tonsil" = "Others",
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
  #"Tonsil" = "#F7B6D2",       # 浅粉紫色 (扁桃体)
  "Thymus" = "#C5B0D5",       # 浅紫色 (胸腺)
  "Breast" = "#F781BF",       # 粉色 (乳腺)
  "Liver" = "#9467BD",        # 紫色 (肝脏)
  "Lung" = "#98DF8A",         # 浅绿色 (肺)
  "Kidney" = "#2CA02C",       # 绿色 (肾脏)
  "Spleen" = "#FF9896",       # 浅粉红 (脾脏)
  "Gut" = "#8C564B",          # 棕色 (肠道)
  "Pancreas" = "#F59E00",     # 鲜亮橙黄 (胰腺)
  "Reproduction" = "#FF9896", # 浅粉色 (生殖系统)
  #"Adrenal gland" = "#6A3D9A",# 深紫色 (肾上腺)
  "Lymph node" = "#BCBD22",   # 黄绿色 (淋巴结)
  "Adipose" = "#FFBB78",      # 浅橙色 (脂肪组织)
  "Muscle" = "#AEC7E8",       # 浅蓝色 (肌肉)
  "Blood" = "#E41A1C",        # 红色 (血液)
  "Bone marrow" = "#C49C94",  # 浅棕色 (骨髓)
  "Others" = "#D9D9D9"        # 浅灰色 (其他)
)
tissue_origins$organ <- factor(tissue_origins$organ, levels = names(organ_colors_all))


# ！！！！！！！读取 modules 之间的jaccard index， 这里仅有前100个模块的数据。
gene_modules_jaccard <- read.table("data/gep_network.details.top100_selected.txt",
                                   header = T,quote = "",sep = "\t")
gene_modules_jaccard <- gene_modules_jaccard[,c(1,2,5)]
colnames(gene_modules_jaccard) <- c("moduleA","moduleB","jaccard_index")


# 读取 modules 和 programs 的对应信息
gene_programs_top_modules <- read.table("data/Pannetwork.modules.top100_selected.txt",
                                        header = T,quote = "",sep = "\t")

# 读取 programs 的注释信息
gene_programs_annotation <- read.xlsx("data/Human.GPD.xlsx", sheet = 4)
colnames(gene_programs_annotation)[3] <- "program"


# 根据 programs 注释对module进行排序
sort_info <- gene_programs_annotation[gene_programs_annotation$program %in% unique(gene_programs_top_modules$program),c(1:5)]
sort_info <- merge(sort_info, gene_programs_top_modules, by = "program", sort = F)

gene_programs_top_modules <- sort_info



# 加入器官信息
gene_programs_top_modules$run <- sub("_.*", "", gene_programs_top_modules$module)
for (i in 1:nrow(gene_programs_top_modules)) {
  gene_programs_top_modules$organ[i] <- as.character(tissue_origins$organ[tissue_origins$run == gene_programs_top_modules$run[i]])
}
rm(i)


# 根据 programs 注释对module进行排序
gene_programs_top_modules$program <- factor(gene_programs_top_modules$program, levels = gene_programs_annotation$program) 
gene_programs_top_modules$Label_on_figure <- factor(gene_programs_top_modules$Label_on_figure, levels = unique(gene_programs_top_modules$Label_on_figure)) 
gene_programs_top_modules$organ <- factor(gene_programs_top_modules$organ, 
                                          levels = levels(tissue_origins$organ)[levels(tissue_origins$organ)%in%unique(gene_programs_top_modules$organ)])

gene_programs_top_modules <- gene_programs_top_modules[order(
  gene_programs_top_modules$program,  # 先按 program 排序
  as.numeric(gene_programs_top_modules$organ) # 再按 organ 的因子顺序排序
), ]




# 数据准备
summary_data <- gene_programs_top_modules %>%
  group_by(Label_on_figure, organ) %>%
  summarise(count = n(), .groups = "drop") %>%
  group_by(Label_on_figure) %>%
  mutate(proportion = count / sum(count))

# 查看数据
head(summary_data)


# 绘制矩形树图
library(treemapify)
# 数据准备
tree_data <- summary_data
# 绘图
pdf("figures/Fig_1/Fig1C_Bottom_top100_programs_tissue2module_treemap.pdf", width = 20, height = 12)
ggplot(tree_data, aes(
  area = count, fill = organ,
  label = paste(organ, "\n", count),
  subgroup = Label_on_figure  # 顶层分类信息
)) +
  geom_treemap() +
  geom_treemap_subgroup_border(       # 添加顶层分类的边框
    colour = "white",             # 边框颜色为浅灰色
    size = 8                          # 增加边框宽度
  ) +
  geom_treemap_subgroup_text(         # 添加顶层分类的标签
    fontface = "bold", 
    colour = "black", 
    size = 20, 
    place = "bottomleft"
  ) +
  geom_treemap_text(
    colour = "white", 
    place = "centre", 
    reflow = TRUE
  ) +
  scale_fill_manual(values = organ_colors_all) +
  labs(
    fill = NULL  # 去除图例标题
  ) +
  theme_minimal(base_size = 14) +
  theme(
    legend.position = "none",           # 去除图例
    legend.text = element_text(size = 16),  # 放大图例标签字号
    plot.title = element_blank()           # 去除图标题
  )
dev.off()




# 绘制堆叠条形图
# 设计1
pdf("figures/Fig_1/Fig1C_Bottom_top100_programs_tissue2module_barplot_v1.pdf", width = 8, height = 2.8)
ggplot(summary_data, aes(x = Label_on_figure, y = proportion, fill = organ)) +
  geom_bar(stat = "identity", position = "fill", width = 0.8) +
  scale_fill_manual(values = organ_colors_all) +  # 使用预定义的 organ 颜色
  labs(
    x = NULL,
    y = "Proportion",
    title = NULL  # 删除标题
  ) +
  theme_minimal(base_size = 14) +
  theme(
    panel.grid = element_blank(),                   # 去除网格线
    panel.border = element_rect(colour = "black",   # 添加黑色边框
                                fill = NA, size = 1),
    axis.text.x = element_text(angle = 30, hjust = 1, size = 16, colour = "black",face = "bold"),  # X轴字体黑色
    axis.text.y = element_text(colour = "black",face = "bold"),   # Y轴字体黑色
    axis.title.x = element_text(colour = "black",face = "bold"),  # X轴标题字体黑色
    axis.title.y = element_text(colour = "black",face = "bold"),  # Y轴标题字体黑色
    legend.position = "none"                        # 不显示图例
  )
dev.off()


# 设计2
pdf("figures/Fig_1/Fig1C_Bottom_top100_programs_tissue2module_barplot_v2.pdf", width = 8, height = 2.8)
ggplot(summary_data, aes(x = Label_on_figure, y = proportion, fill = organ)) +
  geom_bar(stat = "identity", position = "fill", width = 0.8) +  # 去掉 color 参数，取消分隔线
  scale_fill_manual(values = organ_colors_all) +  # 使用预定义的 organ 颜色
  labs(
    x = NULL,  # 删除X轴标题
    y = "Proportion"  # Y轴标题
  ) +
  scale_y_continuous(expand = c(0, 0), breaks = seq(0, 1, by = 0.2), labels = scales::percent) + # 优化Y轴刻度和标签
  theme_minimal(base_size = 16) +  # 提高基础字体大小
  theme(
    panel.grid = element_blank(),  # 去除网格线
    panel.border = element_rect(colour = "black", fill = NA, size = 1),  # 添加黑色边框
    axis.line = element_line(size = 0.5, colour = "black"),  # 坐标轴线更细致
    axis.text.x = element_text(angle = 30, hjust = 1, size = 14, colour = "black", face = "bold"),  # X轴标签优化
    axis.text.y = element_text(size = 12, colour = "black", face = "bold"),  # Y轴标签优化
    axis.title.y = element_text(size = 14, colour = "black", face = "bold", margin = margin(r = 10)),  # Y轴标题优化
    legend.position = "none",  # 不显示图例
    plot.margin = margin(10, 10, 10, 10)  # 增加整体边距
  )
dev.off()





# 绘制饼图
pie_data <- summary_data %>%
  arrange(desc(Label_on_figure))  # 按 `Label_on_figure` 排序

pdf("figures/Fig_1/Fig1C_Bottom_top100_programs_tissue2module_pie.pdf", width = 17, height = 5)
ggplot(pie_data, aes(x = "", y = proportion, fill = organ)) +
  geom_bar(stat = "identity", width = 0.05, color = "black") +  # 为饼图的圆圈添加黑色边线
  coord_polar(theta = "y") +
  facet_wrap(~Label_on_figure, nrow = 2) +
  scale_fill_manual(values = organ_colors_all) +
  labs(
    fill = "Organ",
    title = NULL
  ) +
  theme_void(base_size = 14) +
  theme(
    strip.text = element_text(size = 14),  # 调整分类标题的字体大小
    legend.position = "none"  # 隐藏图例
  )
dev.off()





