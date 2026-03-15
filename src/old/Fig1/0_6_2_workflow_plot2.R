
rm(list = ls())

load("data/Gene_program_circos.RData")

source("src/demo/gp_circos.R")


gp_circos(data = M201)


data = data.frame(
  "id" = c("GeneA", "GeneB", "GeneC", "GeneD", "GeneE","GeneF","GeneG","GeneH"),
  "value" = c(30, 25, 25, 22, 20 ,18, 15, 10)
)

pdf("figures/test/workflow_circos_1.pdf", width = 7, height = 7)
gp_circos(data = data)
dev.off()




data = data.frame(
  "id" = c("GeneA", "GeneB", "GeneC", "GeneD", "GeneE"),
  "value" = c(60, 40, 25, 22, 10)
)

pdf("figures/test/workflow_circos_2.pdf", width = 7, height = 7)
gp_circos(data = data)
dev.off()





data = data.frame(
  "id" = c("GeneA", "GeneB", "GeneC", "GeneD", "GeneE"),
  "value" = c(50, 50, 30, 20, 10)
)

pdf("figures/test/workflow_circos_3.pdf", width = 7, height = 7)
gp_circos(data = data)
dev.off()


data = data.frame(
  "id" = c("GeneA", "GeneB", "GeneC", "GeneD", "GeneE","GeneF","GeneG"),
  "value" = c(40, 25, 25, 22, 20 ,18, 10)
)

pdf("figures/test/workflow_circos_4.pdf", width = 7, height = 7)
gp_circos(data = data)
dev.off()






