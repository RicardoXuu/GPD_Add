
rm(list =ls())
gc()

# 尝试展示不同细胞类型中的组织来源比例
library(pheatmap)
library(ggplot2)
library(stringr)
library(openxlsx)
library(reshape2)
library(ComplexHeatmap)
library(colorspace)
library(grid)
library(dplyr)




# 读取组织信息
tissue_origins <- read.table("data/human_gene_programs/freeze6/tissue.origins.txt", 
                             header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA")
colnames(tissue_origins) <- c("run","organ")
table(tissue_origins$organ)
unique(tissue_origins$organ)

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
  "adrenal gland" = "Adrenal gland",
  "esophagus" = "Others",
  "gallbaldder" = "Others",
  "liver" = "Liver",
  "pleura" = "Others",
  "thyroid gland" = "Others",
  "tonsil" = "Tonsil",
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
  "Tonsil" = "#F7B6D2",       # 浅粉紫色 (扁桃体)
  "Thymus" = "#C5B0D5",       # 浅紫色 (胸腺)
  "Breast" = "#F781BF",       # 粉色 (乳腺)
  "Liver" = "#9467BD",        # 紫色 (肝脏)
  "Lung" = "#98DF8A",         # 浅绿色 (肺)
  "Kidney" = "#2CA02C",       # 绿色 (肾脏)
  "Spleen" = "#FF9896",       # 浅粉红 (脾脏)
  "Gut" = "#8C564B",          # 棕色 (肠道)
  "Pancreas" = "#F59E00",     # 鲜亮橙黄 (胰腺)
  "Reproduction" = "#FF9896", # 浅粉色 (生殖系统)
  "Adrenal gland" = "#6A3D9A",# 深紫色 (肾上腺)
  "Lymph node" = "#BCBD22",   # 黄绿色 (淋巴结)
  "Adipose" = "#FFBB78",      # 浅橙色 (脂肪组织)
  "Muscle" = "#AEC7E8",       # 浅蓝色 (肌肉)
  "Blood" = "#E41A1C",        # 红色 (血液)
  "Bone marrow" = "#C49C94",  # 浅棕色 (骨髓)
  "Others" = "#D9D9D9"        # 浅灰色 (其他)
)
tissue_origins$organ <- factor(tissue_origins$organ, levels = names(organ_colors_all))



# 读取 programs 的注释信息
gene_programs_annotation <- read.xlsx("data/human_gene_programs/freeze6/Pannetwork.freeze6_Add_CatInfo.xlsx", sheet = 4)
gene_programs_annotation <- gene_programs_annotation[1:100,]


# 读取 modules 和 programs 的对应信息
gene_modules2programs <- read.table("data/human_gene_programs/freeze6/Pannetwork.modules.txt",
                                    header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_modules2programs) <- c("module","program")
gene_modules2programs <- gene_modules2programs[gene_modules2programs$program %in% gene_programs_annotation$Program,]
table(gene_modules2programs$program)

# 加入 器官信息
gene_modules2programs$run <- sub("_.*", "", gene_modules2programs$module)
for (i in 1:nrow(gene_modules2programs)) {
  gene_modules2programs$organ[i] <- as.character(tissue_origins$organ[tissue_origins$run == gene_modules2programs$run[i]])
}
rm(i)



# 根据 programs 注释对module进行排序
sort_info <- gene_programs_annotation[gene_programs_annotation$Program %in% unique(gene_modules2programs$program),c(1:4)]
colnames(sort_info)[1] <- "program" 
gene_modules2programs <- merge(gene_modules2programs, sort_info, by = "program",sort = F)
gene_modules2programs <- gene_modules2programs[order(gene_modules2programs$Order, decreasing = F),]
rownames(gene_modules2programs) <- 1:nrow(gene_modules2programs)

gene_modules2programs$program <- factor(gene_modules2programs$program, levels = sort_info$program) 
gene_modules2programs$Cat <- factor(gene_modules2programs$Cat, levels = unique(gene_modules2programs$Cat)) 
gene_modules2programs$organ <- factor(gene_modules2programs$organ, 
                                          levels = levels(tissue_origins$organ)[levels(tissue_origins$organ)%in%unique(gene_modules2programs$organ)])

gene_modules2programs <- gene_modules2programs[order(
  gene_modules2programs$program,  # 先按 program 排序
  as.numeric(gene_modules2programs$organ) # 再按 organ 的因子顺序排序
), ]

table(gene_modules2programs$organ)





# 数据准备
summary_data <- gene_modules2programs %>%
  group_by(Cat, organ) %>%
  summarise(count = n(), .groups = "drop") %>%
  group_by(Cat) %>%
  mutate(proportion = count / sum(count))

# 查看数据
head(summary_data)

# 校改字符串
summary_data$Cat <- dplyr::recode(
  summary_data$Cat,
  "B" = "B cells",
  "T" = "T cells",
  "NK" = "NK cells",
  "monocyte" = "Monocytes",
  "macrophage" = "Macrophages",
  "DC" = "Dendritic cells",
  "EC" = "Endothelial cells",
  "SMC" = "Smooth muscle cells",
  "fibroblast" = "Fibroblasts",
  "brain" = "Brain",
  "eye" = "Eye",
  "other" = "Others",
  "Shared" = "Shared cellular processes"
)





# 绘制矩形树图
library(treemapify)
# 数据准备
tree_data <- summary_data
# 绘图
pdf("figures/test/top100_programs_tissue2module_treemap.pdf", width = 20, height = 12)
ggplot(tree_data, aes(
  area = count, fill = organ,
  label = paste(organ, "\n", count),
  subgroup = Cat  # 顶层分类信息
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
pdf("figures/test/top100_programs_tissue2module_barplot_v1.pdf", width = 8, height = 2.8)
ggplot(summary_data, aes(x = Cat, y = proportion, fill = organ)) +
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
pdf("figures/test/top100_programs_tissue2module_barplot_v2.pdf", width = 8, height = 2.8)
ggplot(summary_data, aes(x = Cat, y = proportion, fill = organ)) +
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
  arrange(desc(Cat))  # 按 `Cat` 排序

pdf("figures/test/top100_programs_tissue2module_pie.pdf", width = 17, height = 5)
ggplot(pie_data, aes(x = "", y = proportion, fill = organ)) +
  geom_bar(stat = "identity", width = 0.05, color = "black") +  # 为饼图的圆圈添加黑色边线
  coord_polar(theta = "y") +
  facet_wrap(~Cat, nrow = 2) +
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









#############. 绘制DCs的部分Programs的组织分布图
# 数据准备
summary_data_DCs <- gene_modules2programs %>%
  group_by(program, organ) %>%
  summarise(count = n(), .groups = "drop") %>%
  group_by(program) %>%
  mutate(proportion = count / sum(count))
summary_data_DCs <- summary_data_DCs[summary_data_DCs$program %in% c("M0041", "M0018", "M0021", "M0087"), ]


# 校改字符串
summary_data_DCs$program <- dplyr::recode(
  summary_data_DCs$program,
  "M0041" = "M41 : cDC1",
  "M0018" = "M18 : cDC2",
  "M0021" = "M21 : pDC",
  "M0087" = "M87 : mRegDC",
)
summary_data_DCs$program <- factor(summary_data_DCs$program, 
                                   levels = rev(c("M41 : cDC1", "M18 : cDC2", "M21 : pDC", "M87 : mRegDC")))

organ_colors_DCs <- organ_colors_all[names(organ_colors_all)%in%unique(summary_data_DCs$organ)]



# 绘制矩形树图
library(treemapify)
# 数据准备
tree_data_DCs <- summary_data_DCs
# 绘图
pdf("figures/test/DC_programs_tissue2module_treemap.pdf", width = 10, height = 6)
ggplot(tree_data_DCs, aes(
  area = count, fill = organ,
  label = paste(organ, "\n", count),
  subgroup = program  # 顶层分类信息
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
  scale_fill_manual(values = organ_colors_DCs) +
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



# 绘制条形图
pdf("figures/test/DC_programs_tissue2module_bar.pdf", width = 8, height = 2)
ggplot(summary_data_DCs, aes(x = count, y = program, fill = organ)) +
  geom_bar(
    stat = "identity", 
    position = "stack",      # 使用堆叠条形图
    width = 0.85              # 调整条形宽度以增大间隙
  ) +
  scale_fill_manual(values = organ_colors_DCs) +  # 使用 organ_colors_all 作为填充颜色
  theme_minimal(base_size = 20) +                 # 最小化主题，设置基础字体大小
  theme(
    panel.grid = element_blank(),                # 删除背景网格线
    axis.text.x = element_text(size = 15, color = "black"),   # 所有字体改为黑色
    axis.text.y = element_text(color = "black"),   # 所有字体改为黑色
    axis.title = element_blank(),                # 删除横纵坐标标题
    plot.title = element_blank(),                # 删除图标题
    legend.position = "none",                    # 删除图例
    axis.ticks.y = element_blank(),              # 删除纵坐标刻度线
    axis.ticks.x = element_line(color = "black"),# 添加横坐标刻度线
    axis.line.x = element_line(color = "black"), # 添加横坐标轴线
    axis.line.y = element_line(color = "black")  # 添加纵坐标轴线
  )
dev.off()

# 绘制图例
pdf("figures/test/DC_programs_tissue2module_bar_Organ_Legend.pdf", width = 5, height = 2)
draw(
  Legend(
    at = names(organ_colors_DCs),  # 类别名称
    legend_gp = gpar(fill = organ_colors_DCs),  # 填充颜色
    labels_gp = gpar(fontsize = 15),  # 标签样式
    ncol = 4
  )
)
dev.off()



# 绘制饼图
pie_data_DCs <- summary_data_DCs %>%
  arrange(desc(program))  # 按 `Cat` 排序

pie_data_DCs$program <- factor(pie_data_DCs$program, 
                               levels = c("M41 : cDC1", "M18 : cDC2", "M21 : pDC", "M87 : mRegDC"))

pdf("figures/test/DC_programs_tissue2module_pie.pdf", width = 18, height = 4)
ggplot(pie_data_DCs, aes(x = "", y = proportion, fill = organ)) +
  geom_bar(stat = "identity", width = 0.05, color = "black") +  # 为饼图的圆圈添加黑色边线
  coord_polar(theta = "y") +
  facet_wrap(~program, nrow = 1,strip.position = "bottom") +
  scale_fill_manual(values = organ_colors_DCs) +
  labs(
    fill = NULL,
    title = NULL
  ) +
  theme_void(base_size = 14) +
  theme(
    strip.text = element_text(size = 20),  # 调整分类标题的字体大小
    legend.position = "none"  # 隐藏图例
  )
dev.off()



rm(list = ls())
gc()
