

rm(list = ls())
gc()

# 绘制DCs的部分Programs的组织分布图 Program M19 M39、M21、M79进行弦状图可视化
library(Seurat)
library(dplyr)
library(Matrix) 

library(pheatmap)
library(ggplot2)
library(stringr)
library(openxlsx)
library(reshape2)
library(ComplexHeatmap)
library(colorspace)
library(grid)
library(circlize)



# 读取来自全部网络的全部 modules 
gene_modules <- read.table("data/census_human/gep.gene.annotation.txt",
                           header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
gene_modules <- gene_modules[,-11]
gc()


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

# 对器官按照从上到下排序
tissue_origins$organ <- factor(tissue_origins$organ, levels = c("Brain", "Eye", "Skin", "Heart", "Thymus", "Breast", 
                                                                "Liver", "Lung", "Kidney", "Spleen", "Gut", "Pancreas", 
                                                                "Reproduction", "Lymph node", "Adipose", "Muscle", "Blood", "Bone marrow", 
                                                                "Others")
)


# 为gene_moduels添加组织信息。
for (dataset in unique(gene_modules$Dataset)) {
  if (! dataset %in% tissue_origins$run) {
    cat(paste0("Warning: Dataset ", dataset, " not found in tissue_origins!\n"))
  }
  gene_modules$organ[gene_modules$Dataset == dataset] <- as.character(tissue_origins$organ[tissue_origins$run == dataset]) 
}
rm(dataset)
table(gene_modules$organ)


# 读取 modules 和 programs 的对应信息，使用全部modules
gene_programs_modules <- read.table("data/census_human/Pannetwork.modules.txt",
                                        header = F,quote = "",sep = "\t")
colnames(gene_programs_modules) <- c("module","program")

# 读取 programs 的注释信息，仅前100的注释。
gene_programs_annotation <- read.xlsx("data/Human.GPD.xlsx", sheet = 4)
colnames(gene_programs_annotation)[3] <- "program"

# 读取 programs的基因组成信息
gene_programs <- read.table("data/census_human/Pannetwork.programs.txt",
                            header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(gene_programs)[1] <- c("program")

gc()


# 合并modules信息到gene_programs_modules
gene_modules2programs <- merge(gene_programs_modules, gene_modules, 
                               by.x = "module", by.y = "ModuleID", 
                               all.x = TRUE,sort=F)

gene_modules2programs <- gene_modules2programs[gene_modules2programs$program %in% gene_programs$program,]


#############. 
# 数据准备
gene_modules_unique <- gene_modules[!duplicated(gene_modules$ModuleID), c("ModuleID", "organ")]
gene_programs_DCs <- gene_programs_modules[gene_programs_modules$program %in% c("M0019", "M0039", "M0021", "M0079"),]
gene_programs_DCs <- merge(
  gene_programs_DCs,
  gene_modules_unique,
  by.x = "module",
  by.y = "ModuleID",
  all.x = TRUE,
  sort = FALSE
)
  
summary_data_DCs <- gene_programs_DCs %>%
  group_by(program, organ) %>%
  summarise(count = n(), .groups = "drop") %>%
  group_by(program) %>%
  mutate(proportion = count / sum(count))

# 校改字符串
summary_data_DCs$program <- dplyr::recode(
  summary_data_DCs$program,
  "M0019" = "pDC: M19",
  "M0039" = "cDC1: M39",
  "M0021" = "cDC2: M21",
  "M0079" = "mRegDC: M79",
)
summary_data_DCs$program <- factor(summary_data_DCs$program, 
                                   levels = rev(c("pDC: M19", "cDC1: M39", "cDC2: M21", "mRegDC: M79")))
organ_colors_DCs <- organ_colors_all[names(organ_colors_all)%in%unique(summary_data_DCs$organ)]
summary_data_DCs$organ <- factor(summary_data_DCs$organ, 
                                   levels = names(organ_colors_DCs)
)


# 绘制条形图
pdf("figures/Fig_2/Fig2C_DC_programs_tissue2module_bar.pdf", width = 8, height = 2)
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
pdf("figures/Fig_2/Fig2C_DC_programs_tissue2module_bar_Organ_Legend.pdf", width = 5, height = 2)
draw(
  Legend(
    at = names(organ_colors_DCs),  # 类别名称
    legend_gp = gpar(fill = organ_colors_DCs),  # 填充颜色
    labels_gp = gpar(fontsize = 15),  # 标签样式
    ncol = 3
  )
)
dev.off()
