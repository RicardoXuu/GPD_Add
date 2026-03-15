# 提问3

进一步深度总结和优化，你现在说的依然过于笼统和片面。

# 审稿报告研究计划

## 执行摘要
我将以严苛审稿人视角，重点针对**图的表达质量与可读性**进行逐Panel审查，特别关注Figure 5的改进。报告将给出每张主图（尤其Fig5）的改图思路、替代可视化方案、可交互实现建议，以及统计标注与色盲配色方案。所有建议均可在1个月内完成，每项包括实现步骤、代码示例、优先级与耗时估算。

## 任务与交付
1. **提取索引**（高，0.5天）：编制表格索引，将每个Results小节对应的主图Panel与原始数据/参数关联（Dataset ID、阈值等），确保图可追溯。例如：Fig1A–F对应数据集数量、Jm阈值等。
2. **逐图改图包**（高，每图约5–7天）：对每张主图逐Panel输出优化建议，包括：目的评估、信息密度分析、≥2种替代可视化方案+优缺点对比、分步实现伪代码 (R 或 Python)、交互控件设计、统计标注生成方案、色盲配色推荐、版面重排建议。示例：Figure 5的重绘方案详见下文。
3. **敏感性与可追溯性分析**（中，3天）：针对核心阈值和统计检验，设计子采样、阈值扰动、替代检验（如超几何 vs MAGMA/LDSC）的对照分析流程。提供输出统计表模板（包括effect size、原始和校正p值等），确保每个显著标注可追溯到源数据。
4. **资源清单与复现脚本**（高，2天）：整理dataset manifest（Census版本、纳入规则、细胞/基因数量）、conda/Docker环境文件、必要依赖和随机种子。给出示例运行命令或makefile，估算代表性数据集的运行时间/内存，确保可一键重现。
5. **对比分析表**（高，1天）：制作Markdown表格对比本稿与作者过往两篇工作（Retinal Detachment 2026、SpacGPA 2025）的输入、算法、参数、输出与增量，以及复现要求。

以上各项完成后，将综合生成最终报告草稿，每条建议包含“问题→影响→可执行修改→优先级/耗时”。

## Figure 5 深度重做方案（示例）
- **当前问题**：原Fig5多panel点阵密集，一眼难以捕捉程序与性状的相关性，不利于结论呈现。需要将“显著性列表”升级为“可解释图谱”。
- **统一视觉语法**（P0，高1–3天）：所有panel使用相同色标范围(0–10)，≥10饱和；程序点大小统一映射（给定ER=1/5/10示例）；程序显示“编号:细胞类型”格式；提供统一的size/color legend和统计输出表模板。
- **重做Panel D（二选一，P1，高3–7天）**：
  - **方案A：聚类热图**  
    - 数据：构建 trait×program 矩阵，值为 -log10(FDR)（只保留每个trait最显著的10个program并集，或出现≥2个trait的program）。  
    - R伪代码示例：  
      ```r
      df <- read.csv("enrichment_results.csv")
      mat <- reshape2::acast(df, trait~program, value.var="negLog10FDR", fill=0)
      sel_prog <- colSums(mat > -log10(0.05)) >= 2 | apply(mat, 1, function(x) rank(-x) <= 10)
      mat2 <- mat[, sel_prog]
      pheatmap::pheatmap(mat2, cluster_rows=TRUE, cluster_cols=TRUE, annotation_col=program_annotation)
      ```  
    - 交互：Plotly热图，可hover显示基因/ER/q_adj；侧边trait分类筛选，下拉选择program组，导出CSV。
  - **方案B：二部网络图**  
    - 数据：只取q_adj<0.05且ER>阈值的trait–program对构图；边权重设为 -log10(q_adj)。  
    - Py示例：  
      ```python
      import networkx as nx
      G = nx.Graph()
      G.add_nodes_from(traits, bipartite=0)
      G.add_nodes_from(programs, bipartite=1)
      for e in edges:
          if e.q_adj<0.05 and e.ER>3:
              G.add_edge(e.trait, e.prog, weight=-math.log10(e.q_adj))
      pos = nx.spring_layout(G, weight='weight')
      nx.draw_networkx_nodes(G, pos, node_color=node_color_map, node_size=50)
      nx.draw_networkx_edges(G, pos, edge_cmap=plt.cm.Blues)
      nx.draw_networkx_labels(G, pos, labels=node_labels, font_size=8)
      ```  
    - 交互：Dash/Plotly界面，双向筛选trait/program，hover显示gene列表与ER，多选导出边列表。
- **重画其他Panel（P2，中2–5天）**：  
  - B/C/E/F中每个trait只保留Top 8–12 programs，x轴按细胞类型分组排序。  
  - 提供≥2种替代可视化：如气泡图与条形图。  
  - 示例R代码：  
    ```r
    ggplot(subset(df, trait=="TraitX"), aes(x=program, y=-log10(q_adj), size=ER, fill=celltype)) +
      geom_point(shape=21) + theme_bw() + labs(x="", y="-log10(FDR)")
    ```  
- **新增总结Panel G（P3，中1–2天）**：  
  - 绘制“细胞类型 vs. 富集性状数”的条形图，显示每类程序涉及的显著性状数量或比例。  
  - Python示例：  
    ```python
    counts = df.groupby('celltype')['trait'].nunique()
    plt.bar(counts.index, counts.values, color=celltype_colors)
    plt.ylabel("富集性状数量")
    ```  
- **统计标注与追溯表（必交）**：提供CSV表格，包括：Figure, Panel, trait, program, n_prog_genes, n_overlap, OR, p, p_adj_method(BH), q_adj, ER, ci_low, ci_high, seed，确保可重复计算显著性检验结果。

**色盲友好配色**：使用Okabe-Ito系列主色与Viridis渐变色标。避免红绿组合。如：蓝色表示非血液细胞系，橙色表示血液细胞系；色标尾端用深紫表示极高显著性（-log10 ≥10饱和）。

**可交互实现建议**：使用Plotly/Dash/Shiny等框架，添加trait/celltype筛选器、hover提示（显示富集基因、ER、q_adj）、缩放功能及导出CSV/PNG按钮。

## 简要总结
以上研究指令提供了详细可执行的图形优化方案和补充分析步骤。所有建议均可在1个月内完成，并附有伪代码和预计耗时。执行后可显著提升稿件主图的可读性和严谨性，使审稿人能够快速理解研究结论。