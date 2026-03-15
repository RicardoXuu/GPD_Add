
rm(list =ls())
gc()

# 挑选部分代表性的程序，绘制样本比例
library(pheatmap)
library(ggplot2)
library(stringr)
library(openxlsx)
library(reshape2)
library(ComplexHeatmap)
library(colorspace)
library(grid)
library(circlize)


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


# ！！！！！！！读取 modules 之间的jaccard index， 这里仅有内皮相关的90个程序
gene_modules_jaccard <- read.table("data/gep_network.details.ECs_selected.txt",
                                   header = T,quote = "",sep = "\t")
gene_modules_jaccard <- gene_modules_jaccard[,c(1,2,5)]
colnames(gene_modules_jaccard) <- c("moduleA","moduleB","jaccard_index")


# 读取 modules 和 programs 的对应信息
gene_programs_ECs_modules <- read.table("data/Pannetwork.modules.ECs_selected.txt",
                                        header = T,quote = "",sep = "\t")

# 读取 内皮相关 programs 的注释信息
gene_programs_annotation <- read.xlsx("data/Human.GPD.xlsx", sheet = 5)
colnames(gene_programs_annotation)[1] <- "program"
# 添加分组信息
gene_programs_annotation$Note_Group <- "Tissue-specific"
gene_programs_annotation$Note_Group[gene_programs_annotation$Note == "General"] <- "General"
gene_programs_annotation$Note_Group[gene_programs_annotation$Note == "TEC"] <- "TEC"


# 根据 programs 注释对module进行排序
sort_info <- gene_programs_annotation[gene_programs_annotation$program %in% unique(gene_programs_ECs_modules$program),c(1:5,30)]
sort_info <- merge(sort_info, gene_programs_ECs_modules, by = "program", sort = F)

gene_programs_ECs_modules <- sort_info



# 加入器官信息
gene_programs_ECs_modules$run <- sub("_.*", "", gene_programs_ECs_modules$module)
for (i in 1:nrow(gene_programs_ECs_modules)) {
  gene_programs_ECs_modules$organ[i] <- as.character(tissue_origins$organ[tissue_origins$run == gene_programs_ECs_modules$run[i]])
}
rm(i)


# 根据 programs 注释对module进行排序
gene_programs_ECs_modules$program <- factor(gene_programs_ECs_modules$program, levels = gene_programs_annotation$program) 
gene_programs_ECs_modules$Note_Group <- factor(gene_programs_ECs_modules$Note_Group, levels = unique(gene_programs_ECs_modules$Note_Group)) 
gene_programs_ECs_modules$organ <- factor(gene_programs_ECs_modules$organ, 
                                          levels = levels(tissue_origins$organ)[levels(tissue_origins$organ)%in%unique(gene_programs_ECs_modules$organ)])

gene_programs_ECs_modules <- gene_programs_ECs_modules[order(
  gene_programs_ECs_modules$program,  # 先按 program 排序
  as.numeric(gene_programs_ECs_modules$organ) # 再按 organ 的因子顺序排序
), ]




# 挑选部分代表性的程序，绘制样本比例
# 选择M31，M65，M51，M206，M223，M325，M641，M892，M404，M305，M1222
show_programs_info <-  read.xlsx("data/ECs_programs_disease.xlsx", sheet = 1)


# 转换为长表形式
show_programs_list <- list()

for (i in seq_len(nrow(show_programs_info))) {
  
  prog_id <- show_programs_info$Program[i]
  total_modules <- show_programs_info$ModuleCount[i]
  disease_blob <- show_programs_info$Diseases[i]
  disease_items <- str_split(disease_blob, "(?<=\\))\\s*")[[1]]
  disease_items <- disease_items[nchar(disease_items) > 0]
 
  disease_name_vec <- character(length(disease_items))
  disease_count_vec <- integer(length(disease_items))
  
  for (j in seq_along(disease_items)) {
    this_item <- disease_items[j]
    
    m <- str_match(this_item, "^(.*)\\((\\d+)\\)$")

    disease_name_vec[j] <- str_trim(m[,2])
    disease_count_vec[j] <- as.integer(m[,3])
  }
  
  this_df <- data.frame(
    Program = prog_id,
    Total_ModuleCount = total_modules,
    Diseases_Name = disease_name_vec,
    Disease_ModuleCount = disease_count_vec,
    stringsAsFactors = FALSE
  )
  
  show_programs_list[[i]] <- this_df
}
rm(i, j, prog_id, total_modules, disease_blob, disease_items, disease_name_vec, disease_count_vec, this_item, m, this_df)

# 4. 合并所有program的结果，得到最终长表
show_programs_long_table <- do.call(rbind, show_programs_list)

# 查看结果
print(show_programs_long_table)

# 手工分类疾病
# “癌症”细分为：乳腺癌、卵巢浆液性癌、肾癌、肺腺癌、肺鳞癌、小细胞肺癌、非小细胞肺癌、胶质母细胞瘤、胃癌、B细胞淋巴瘤、黑色素瘤、头颈部鳞癌、肾乳头状以外RCC亚型（nonpapillary也并到“Renal cell carcinoma”）、肾Oncocytoma单列，等等。
# 有分号的条目，只看第一个疾病名（比如 "COVID-19; tongue cancer; ..." → COVID-19 → 归到呼吸道疾病）。
# “normal” 统一归为 "Normal".
# 不是肿瘤/不是心脑肺典型疾病的（例如 Crohn、PSC、糖尿病、肾衰、BPH）统一放 "Other disease".
# 中枢神经系统退行性/炎症/癫痫一类合并为 "Neurological disease".
# 肺部炎症/损伤/感染/间质性肺病/上气道炎症 统一为 "Respiratory disease".
# 心肌梗死、心肌病、房颤等为 "Cardiovascular disease".

Diseases_Type_Manual <- c(
  "Normal",                                # 1  normal
  "Ovarian serous carcinoma",              # 2  malignant ovarian serous tumor
  "Breast cancer",                         # 3  breast cancer
  "Lung adenocarcinoma",                   # 4  lung adenocarcinoma
  "Glioblastoma",                          # 5  glioblastoma
  "Small cell lung carcinoma",             # 6  small cell lung carcinoma
  "Other disease",                         # 7  Crohn disease
  "Respiratory disease",                   # 8  COVID-19
  "Renal cell carcinoma",                  # 9  renal cell carcinoma
  "Head and neck squamous cell carcinoma", # 10  oral cavity squamous cell carcinoma
  "Lung squamous cell carcinoma",          # 11  squamous cell lung carcinoma; lung adenocarcinoma
  "Lung squamous cell carcinoma",          # 12  squamous cell lung carcinoma
  "Pilocytic astrocytoma",                 # 13  pilocytic astrocytoma
  "Melanoma",                              # 14  melanoma
  "Renal cell carcinoma",                  # 15  nonpapillary renal cell carcinoma (kidney carcinoma subtype)
  "Head and neck squamous cell carcinoma", # 16  oropharynx squamous cell carcinoma
  "Other disease",                         # 17  Crohn disease; normal
  "Gastric cancer",                        # 18  gastric cancer
  "Other disease",                         # 19  gastric intestinal metaplasia (premalignant GI lesion, non-cancer)
  "B-cell lymphoma",                       # 20  diffuse large B-cell lymphoma
  "Breast cancer",                         # 21  ER+ breast cancer
  "Breast cancer",                         # 22  triple-negative breast carcinoma
  "Respiratory disease",                   # 23  chronic rhinitis
  "B-cell lymphoma",                       # 24  follicular lymphoma
  "Breast cancer",                         # 25  invasive ductal breast carcinoma
  "Other disease",                         # 26  gastritis
  "Renal oncocytoma",                      # 27  kidney oncocytoma (benign renal tumor)
  "Blastoma",                              # 28  blastoma
  "Breast cancer",                         # 29  invasive lobular breast carcinoma
  "Other disease",                         # 30  Crohn ileitis
  "Respiratory disease",                   # 31  pulmonary fibrosis
  "Normal",                                # 32  normal
  "Breast cancer",                         # 33  breast cancer / ER+ / TNBC / ductal / lobular
  "Ovarian serous carcinoma",              # 34  malignant ovarian serous tumor
  "Respiratory disease",                   # 35  COVID-19
  "Other disease",                         # 36  chronic kidney disease
  "Lung adenocarcinoma",                   # 37  lung adenocarcinoma
  "Cardiovascular disease",                # 38  myocardial infarction
  "Respiratory disease",                   # 39  pulmonary fibrosis
  "Other disease",                         # 40  primary sclerosing cholangitis
  "Lung squamous cell carcinoma",          # 41  squamous cell lung carcinoma
  "Other disease",                         # 42  acute kidney failure
  "Respiratory disease",                   # 43  COPD
  "Cardiovascular disease",                # 44  dilated cardiomyopathy
  "Cardiovascular disease",                # 45  arrhythmogenic right ventricular cardiomyopathy
  "Other disease",                         # 46  primary biliary cholangitis
  "Other disease",                         # 47  Crohn disease
  "Lung squamous cell carcinoma",          # 48  squamous cell lung carcinoma; lung adenocarcinoma
  "Cardiovascular disease",                # 49  atherosclerosis
  "Breast cancer",                         # 50  ER+ breast cancer
  "Respiratory disease",                   # 51  non-specific interstitial pneumonia
  "Respiratory disease",                   # 52  interstitial lung disease
  "Other disease",                         # 53  periodontitis
  "Other disease",                         # 54  Crohn ileitis
  "Head and neck squamous cell carcinoma", # 55  oropharynx squamous cell carcinoma
  "Other disease",                         # 56  Crohn disease; normal
  "Pleomorphic carcinoma",                 # 57  pleomorphic carcinoma (likely lung pleomorphic carcinoma)
  "Breast cancer",                         # 58  invasive ductal breast carcinoma
  "Cardiovascular disease",                # 59  atrial fibrillation
  "Other disease",                         # 60  hydrosalpinx
  "Head and neck squamous cell carcinoma", # 61  oral cavity squamous cell carcinoma
  "Breast cancer",                         # 62  triple-negative breast carcinoma
  "Respiratory disease",                   # 63  hypersensitivity pneumonitis
  "Gastric cancer",                        # 64  gastric cancer
  "Breast cancer",                         # 65  invasive lobular breast carcinoma
  "Non-small cell lung carcinoma",         # 66  non-small cell lung carcinoma
  "Blastoma",                              # 67  blastoma
  "Other disease",                         # 68  type 2 diabetes mellitus
  "Basal cell carcinoma",                  # 69  basal cell carcinoma
  "Lung large cell carcinoma",             # 70  lung large cell carcinoma
  "Respiratory disease",                   # 71  lymphangioleiomyomatosis
  "Normal",                                # 72  normal
  "Neurological disease",                  # 73  dementia
  "Neurological disease",                  # 74  Alzheimer disease
  "Glioblastoma",                          # 75  glioblastoma
  "Neurological disease",                  # 76  Parkinson disease
  "Neurological disease",                  # 77  epilepsy
  "Neurological disease",                  # 78  ALS / ALS-FTD spectrum
  "Neurological disease",                  # 79  Pick disease (frontotemporal dementia subtype)
  "Neurological disease",                  # 80  progressive supranuclear palsy
  "Respiratory disease",                   # 81  COVID-19; tongue cancer; breast cancer; myocardial infarction; influenza; heart disorder; small cell lung carcinoma; chronic obstructive pulmonary disease; cardiomyopathy
  "Neurological disease",                  # 82  amyotrophic lateral sclerosis
  "Neurological disease",                  # 83  frontotemporal dementia
  "Neurological disease",                  # 84  hereditary diffuse leukoencephalopathy with spheroids
  "Normal",                                # 85  normal; congenital heart disease -> first term normal
  "Other disease",                         # 86  opiate dependence
  "Normal",                                # 87  normal; macular degeneration -> first term normal
  "Other disease",                         # 88  primary sclerosing cholangitis
  "Normal",                                # 89  normal; trisomy 18 -> first term normal
  "Pilocytic astrocytoma",                 # 90  pilocytic astrocytoma; normal
  "Neurological disease",                  # 91  multiple sclerosis; normal
  "Neurological disease",                  # 92  Parkinson disease; Lewy body dementia -> first term Parkinson
  "Normal",                                # 93  normal
  "Cardiovascular disease",                # 94  myocardial infarction
  "Cardiovascular disease",                # 95  dilated cardiomyopathy
  "Cardiovascular disease",                # 96  atrial fibrillation
  "Cardiovascular disease",                # 97  arrhythmogenic right ventricular cardiomyopathy
  "Normal",                                # 98  normal
  "Other disease",                         # 99  chronic kidney disease
  "Other disease",                         # 100  acute kidney failure
  "Renal cell carcinoma",                  # 101  clear cell renal carcinoma
  "Other disease",                         # 102  type 2 diabetes mellitus
  "Respiratory disease",                   # 103  interstitial lung disease
  "Normal",                                # 104  normal
  "Other disease",                         # 105  chronic kidney disease
  "Renal cell carcinoma",                  # 106  clear cell renal carcinoma
  "Other disease",                         # 107  acute kidney failure
  "Other disease",                         # 108  type 2 diabetes mellitus
  "Normal",                                # 109  normal
  "Other disease",                         # 110  chronic kidney disease
  "Breast cancer",                         # 111  breast cancer
  "Normal",                                # 112  normal
  "Other disease",                         # 113  chronic kidney disease
  "Normal",                                # 114  normal
  "Other disease",                         # 115  chronic kidney disease
  "Other disease",                         # 116  acute kidney failure
  "Breast cancer",                         # 117  breast cancer
  "Ovarian serous carcinoma",              # 118  malignant ovarian serous tumor
  "Renal cell carcinoma",                  # 119  renal cell carcinoma
  "Renal cell carcinoma",                  # 120  nonpapillary renal cell carcinoma
  "Head and neck squamous cell carcinoma", # 121  oropharynx squamous cell carcinoma
  "Breast cancer",                         # 122  estrogen-receptor positive breast cancer
  "Breast cancer",                         # 123  triple-negative breast carcinoma
  "Breast cancer",                         # 124  breast cancer
  "Breast cancer",                         # 125  invasive ductal breast carcinoma
  "Lung squamous cell carcinoma",          # 126  squamous cell lung carcinoma
  "Other disease",                         # 127  benign prostatic hyperplasia
  "Normal",                                # 128  normal
  "Breast cancer",                         # 129  breast cancer
  "Normal",                                # 130  normal
  "Gastric cancer",                        # 131  gastric cancer
  "Lung squamous cell carcinoma",          # 132  squamous cell lung carcinoma; lung adenocarcinoma
  "Renal cell carcinoma"                   # 133  nonpapillary renal cell carcinoma
)
show_programs_long_table$Diseases_Type <- Diseases_Type_Manual



# 作图：
disease_types <- unique(show_programs_long_table$Diseases_Type)
disease_stack_order <- c(
  "Normal",
  
  "Cardiovascular disease",
  "Respiratory disease",
  "Neurological disease",
  
  "Other disease",
  
  "Breast cancer",
  "Ovarian serous carcinoma",
  "Gastric cancer",
  "Head and neck squamous cell carcinoma",
  "Glioblastoma",
  "Pilocytic astrocytoma",
  "Melanoma",
  "B-cell lymphoma",
  "Renal cell carcinoma",
  "Renal oncocytoma",
  "Lung adenocarcinoma",
  "Lung squamous cell carcinoma",
  "Non-small cell lung carcinoma",
  "Small cell lung carcinoma",
  "Lung large cell carcinoma",
  "Basal cell carcinoma",
  "Blastoma",
  "Pleomorphic carcinoma"
)

disease_colors <- c(
  "Normal"                                = "#CFE8CF",  # very light desaturated green, 健康/稳态
  "Cardiovascular disease"                = "#F4A6A6",  # light desaturated red / soft rose, 心血管相关但不深血红
  "Respiratory disease"                   = "#A9D4D1",  # soft teal pastel，呼吸道/肺，保留淡青绿色调但显著变浅
  "Neurological disease"                  = "#C5C6E8",  # pale periwinkle / 脑-神经类的浅蓝紫，柔和
  "Other disease"                         = "#D9D9D9",  # 浅灰，统一杂项慢性疾病/代谢/免疫类
  
  "Breast cancer"                         = "#D84A92",  # 玫粉/乳腺
  "Ovarian serous carcinoma"              = "#7B3A8E",  # 暗紫玫
  "Lung adenocarcinoma"                   = "#C96A2C",  # 橙棕
  "Lung squamous cell carcinoma"          = "#A12A2A",  # 砖红
  "Non-small cell lung carcinoma"         = "#6E1D1D",  # 深砖红
  "Small cell lung carcinoma"             = "#4B1A1A",  # 非常深褐红
  "Lung large cell carcinoma"             = "#5A1F1F",  # 深酒红
  "Glioblastoma"                          = "#3C4A63",  # 冷暗蓝灰
  "Melanoma"                              = "#3B2B20",  # 深棕黑
  "Head and neck squamous cell carcinoma" = "#6A1F2A",  # 暗酒红
  "B-cell lymphoma"                       = "#B8901A",  # 金褐，血液肿瘤
  "Renal cell carcinoma"                  = "#556B2F",  # 橄榄绿褐
  "Renal oncocytoma"                      = "#88995C",  # 更浅的橄榄
  "Gastric cancer"                        = "#CC7F2F",  # 暗橙
  "Basal cell carcinoma"                  = "#C08F80",  # 低饱和皮肤肉色
  "Pilocytic astrocytoma"                 = "#AD79C8",  # 柔紫粉(低级别胶质)
  "Blastoma"                              = "#7E4FD9",  # 亮紫，未分化/胚系
  "Pleomorphic carcinoma"                 = "#5C1A12"   # 暗红褐，高度恶性
)

missing_types <- setdiff(disease_types, names(disease_colors))
if (length(missing_types) > 0) {
  message("!!! Not all disease types have assigned colors. Missing types: ", paste(missing_types, collapse = ", "))
}


# 计算每个Program的疾病类型比例
summary_data <- show_programs_long_table %>%
  group_by(Program, Diseases_Type) %>%
  summarise(count = sum(Disease_ModuleCount), .groups = "drop") %>%
  group_by(Program) %>%
  mutate(proportion = count / sum(count))  %>%
  ungroup()

# 堆叠条形图（百分比）
summary_data$Diseases_Type <- factor(summary_data$Diseases_Type,
                                     levels = rev(disease_stack_order))
  
summary_data$Program <- factor(summary_data$Program,
                               levels = unique(show_programs_long_table$Program))


pdf("figures/Fig_3/Fig3D_Program_DiseaseType_StackedBar.pdf", width = 9, height = 4)

ggplot(summary_data, aes(x = Program, y = proportion, fill = Diseases_Type)) +
  geom_bar(stat = "identity", position = "fill", width = 0.8) +
  scale_fill_manual(values = disease_colors) +
  labs(
    x = NULL,
    y = "Proportion"
  ) +
  scale_y_continuous(
    expand = c(0, 0),
    breaks = seq(0, 1, by = 0.2),
    labels = scales::percent
  ) +
  theme_minimal(base_size = 16) +
  theme(
    panel.grid = element_blank(),
    panel.border = element_rect(colour = "black", fill = NA, size = 1),
    axis.line = element_line(size = 0.5, colour = "black"),
    axis.text.x = element_text(
      angle = 30, hjust = 1,
      size = 14, colour = "black", face = "bold"
    ),
    axis.text.y = element_text(
      size = 12, colour = "black", face = "bold"
    ),
    axis.title.y = element_text(
      size = 14, colour = "black", face = "bold",
      margin = margin(r = 10)
    ),
    legend.position = "none",
    plot.margin = margin(10, 10, 10, 10)
  )

dev.off()



# 生成图例
legend_labels <- disease_stack_order
legend_fills  <- disease_colors[legend_labels]

pdf("figures/Fig_3/Fig3D_Program_DiseaseType_StackedBar_Legend.pdf", width = 9, height = 3)

draw(
  Legend(
    at = legend_labels,                     
    legend_gp = gpar(fill = legend_fills),   
    labels_gp = gpar(fontsize = 12),        
    ncol = 3,                               
    title = NULL                           
  )
)

dev.off()
