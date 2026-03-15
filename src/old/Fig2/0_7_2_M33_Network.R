


rm(list = ls())
gc()

# 对准备使用的三个模块的网络图进行可视化
# N1182_bone_marrow_strati_M08  N0013_TS_blood_M28  N0787_bone_marrow_bandyopadhyay_M040



# 读取 modules 
gene_modules <- read.table("data/human_gene_programs/freeze6/gep.gene.annotation.txt",
                           header = T,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
gene_modules <- gene_modules[,-11]
gc()

marker_symbols <- c("PPBP", "PF4", "NRGN", "TREML1", "GNG11", "CAVIN2", "MYL9", "GP9")
marker_symbols_re <- c(" PPBP", " PF4", " NRGN", " TREML1", " GNG11", " CAVIN2", " MYL9", " GP9")
marker_ensembls <- marker_symbols_re
for (i in 1:length(marker_ensembls)) {
  marker_ensembls[i] <- gene_modules$Gene[gene_modules$Symbol == marker_symbols_re[i]][1]
}
rm(i)




# N1182_bone_marrow_strati_M08
N1182_edges <- read.table("data/human_gene_programs/freeze6/networks/N1182_bone_marrow_strati.edges.txt",
                          header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(N1182_edges) <- c("GeneA","GeneB","Pcor")
N1182_bone_marrow_strati_M08_anno <- gene_modules[gene_modules$ModuleID == "N1182_bone_marrow_strati_M08",]
N1182_bone_marrow_strati_M08_anno <- N1182_bone_marrow_strati_M08_anno[,-c(1:2)]
N1182_bone_marrow_strati_M08_anno <- N1182_bone_marrow_strati_M08_anno[N1182_bone_marrow_strati_M08_anno$Symbol != "",]
N1182_bone_marrow_strati_M08_anno$Symbol <- gsub(" ","",N1182_bone_marrow_strati_M08_anno$Symbol)
which(N1182_bone_marrow_strati_M08_anno$Gene%in%marker_ensembls)
N1182_bone_marrow_strati_M08_anno <- N1182_bone_marrow_strati_M08_anno[1:30,]
N1182_bone_marrow_strati_M08_anno$show <- FALSE
N1182_bone_marrow_strati_M08_anno$show[1:10] <- TRUE

N1182_bone_marrow_strati_M08_edges <- N1182_edges[N1182_edges$GeneA %in% N1182_bone_marrow_strati_M08_anno$Gene,]
N1182_bone_marrow_strati_M08_edges <- N1182_bone_marrow_strati_M08_edges[N1182_bone_marrow_strati_M08_edges$GeneB %in% N1182_bone_marrow_strati_M08_anno$Gene,]
unique(c(N1182_bone_marrow_strati_M08_edges$GeneA,N1182_bone_marrow_strati_M08_edges$GeneB))

write.table(N1182_bone_marrow_strati_M08_anno,"results/M33_Module/N1182_bone_marrow_strati_M08_anno.txt",quote = F,sep = "\t",row.names = F,col.names = T)
write.table(N1182_bone_marrow_strati_M08_edges,"results/M33_Module/N1182_bone_marrow_strati_M08_edges.txt",quote = F,sep = "\t",row.names = F,col.names = T)




# N0787_bone_marrow_bandyopadhyay_M040
N0787_edges <- read.table("data/human_gene_programs/freeze6/networks/N0787_bone_marrow_bandyopadhyay.edges.txt",
                          header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(N0787_edges) <- c("GeneA","GeneB","Pcor")
N0787_bone_marrow_bandyopadhyay_M040_anno <- gene_modules[gene_modules$ModuleID == "N0787_bone_marrow_bandyopadhyay_M040",]
N0787_bone_marrow_bandyopadhyay_M040_anno <- N0787_bone_marrow_bandyopadhyay_M040_anno[,-c(1:2)]
N0787_bone_marrow_bandyopadhyay_M040_anno <- N0787_bone_marrow_bandyopadhyay_M040_anno[N0787_bone_marrow_bandyopadhyay_M040_anno$Symbol != "",]
N0787_bone_marrow_bandyopadhyay_M040_anno$Symbol <- gsub(" ","",N0787_bone_marrow_bandyopadhyay_M040_anno$Symbol)
which(N0787_bone_marrow_bandyopadhyay_M040_anno$Gene%in%marker_ensembls)
N0787_bone_marrow_bandyopadhyay_M040_anno <- N0787_bone_marrow_bandyopadhyay_M040_anno[1:30,]
N0787_bone_marrow_bandyopadhyay_M040_anno$show <- FALSE
N0787_bone_marrow_bandyopadhyay_M040_anno$show[1:10] <- TRUE
N0787_bone_marrow_bandyopadhyay_M040_anno$Symbol

N0787_bone_marrow_bandyopadhyay_M040_edges <- N0787_edges[N0787_edges$GeneA %in% N0787_bone_marrow_bandyopadhyay_M040_anno$Symbol,]
N0787_bone_marrow_bandyopadhyay_M040_edges <- N0787_bone_marrow_bandyopadhyay_M040_edges[N0787_bone_marrow_bandyopadhyay_M040_edges$GeneB %in% N0787_bone_marrow_bandyopadhyay_M040_anno$Symbol,]
for (i in 1:nrow(N0787_bone_marrow_bandyopadhyay_M040_edges)) {
  N0787_bone_marrow_bandyopadhyay_M040_edges$GeneA[i] <- N0787_bone_marrow_bandyopadhyay_M040_anno$Gene[N0787_bone_marrow_bandyopadhyay_M040_anno$Symbol == N0787_bone_marrow_bandyopadhyay_M040_edges$GeneA[i]]
  N0787_bone_marrow_bandyopadhyay_M040_edges$GeneB[i] <- N0787_bone_marrow_bandyopadhyay_M040_anno$Gene[N0787_bone_marrow_bandyopadhyay_M040_anno$Symbol == N0787_bone_marrow_bandyopadhyay_M040_edges$GeneB[i]]
}
unique(c(N0787_bone_marrow_bandyopadhyay_M040_edges$GeneA, N0787_bone_marrow_bandyopadhyay_M040_edges$GeneB))

write.table(N0787_bone_marrow_bandyopadhyay_M040_anno,"results/M33_Module/N0787_bone_marrow_bandyopadhyay_M040_anno.txt",quote = F,sep = "\t",row.names = F,col.names = T)
write.table(N0787_bone_marrow_bandyopadhyay_M040_edges,"results/M33_Module/N0787_bone_marrow_bandyopadhyay_M040_edges.txt",quote = F,sep = "\t",row.names = F,col.names = T)





# N0013_TS_blood_M28
N0013_edges <- read.table("data/human_gene_programs/freeze6/networks/N0013_TS_blood.edges.txt",
                          header = F,quote = "",sep = "\t", fill = NA,  na.strings = "NA",)
colnames(N0013_edges) <- c("GeneA","GeneB","Pcor")
N0013_TS_blood_M28_anno <- gene_modules[gene_modules$ModuleID == "N0013_TS_blood_M28",]
N0013_TS_blood_M28_anno <- N0013_TS_blood_M28_anno[,-c(1:2)]
N0013_TS_blood_M28_anno <- N0013_TS_blood_M28_anno[N0013_TS_blood_M28_anno$Symbol != "",]
N0013_TS_blood_M28_anno$Symbol <- gsub(" ","",N0013_TS_blood_M28_anno$Symbol)
which(N0013_TS_blood_M28_anno$Gene%in%marker_ensembls)
N0013_TS_blood_M28_anno <- N0013_TS_blood_M28_anno[1:30,]
N0013_TS_blood_M28_anno$show <- FALSE
N0013_TS_blood_M28_anno$show[1:10] <- TRUE

N0013_TS_blood_M28_edges <- N0013_edges[N0013_edges$GeneA %in% N0013_TS_blood_M28_anno$Gene,]
N0013_TS_blood_M28_edges <- N0013_TS_blood_M28_edges[N0013_TS_blood_M28_edges$GeneB %in% N0013_TS_blood_M28_anno$Gene,]

write.table(N0013_TS_blood_M28_anno,"results/M33_Module/N0013_TS_blood_M28_anno.txt",quote = F,sep = "\t",row.names = F,col.names = T)
write.table(N0013_TS_blood_M28_edges,"results/M33_Module/N0013_TS_blood_M28_edges.txt",quote = F,sep = "\t",row.names = F,col.names = T)





rm(list = ls())
gc()



