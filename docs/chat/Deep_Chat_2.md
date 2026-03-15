# 提问2

你的这些审稿意见太过浅显，毫无意义，请从图的优化层面深度分析，针对每张图，特别是图5，给出具体的优化方向。

我接下来只从“图的表达质量/可读性/信息密度控制/审稿人第一眼能否看懂”这个维度，把每张主图逐panel拆开给出可在1个月内完成的、非常具体的改图建议；重点把Figure5按“如何让GWAS→program的结果更像一张Nature Communications主图”去重做一遍。引用我将以文中对各图的图注与Results叙述为准。

一、全稿主图的共性问题（你们现在的图风格，最“掉分”的地方）
1）字体/线宽/留白不统一，且很多panel在单栏宽度下会“糊成一片”

* 目标：任何一张图缩到A4单栏宽度（≈8.5cm）仍能读出“坐标轴、颜色含义、Top结论与关键标签”。
* 立刻可做：统一字体（Arial/Helvetica）、统一最小字号（≥7 pt）、统一线宽（0.5–0.75 pt）、统一点大小的最小可见阈值。

2）“图例爆炸”：类别太多导致legend占用大量版面（尤其Fig1B, Fig4B, Fig3D）

* 目标：主图只保留“必须读懂结论”的类别；细分类、长尾类别放到补图或表。
* 立刻可做：把“Others/NA/长尾”合并；把疾病/组织按系统层级归并（例如：neurologic/cardiovascular/immune/cancer等），主图只显示系统级，详细疾病在Table里。

3）同一篇文章里重复出现的视觉语法没有固定（dot size、color、阈值、排序规则每张图都不一样）

* 目标：你们这篇是“program dictionary +跨数据集复用”，最需要“统一视觉语法”，否则审稿人会怀疑你们在“挑图、挑阈值”。
* 立刻可做：同类图（所有dotplot、所有circos、所有模块相似度矩阵）固定：同样的色标范围、同样的阈值标记、同样的排序规则（按细胞类型→组织→program编号）。

二、Figure 1（建立人类GPD资源的总览图）——建议把它做成“资源论文标准第一张”
图注要点：workflow、各器官网络与program数量、Top100 program相似度矩阵。（其中Fig1B被正文引用）

Figure 1A（workflow）
现状问题：

* 信息链断点：从“dataset/subset→network→module→program→hub genes”是线性的，但缺少3个审稿人最关心的“关键参数/判定节点”：subset怎么抽？network怎么构？module怎么定义/过滤？program合并阈值是什么？
* 视觉上偏“示意图”，不像方法学论文的“可复现流程图”。

可执行优化（不增加实验，只是重画）：
A1）把workflow改成“两行结构”

* 上行：输入与产物（datasets→networks→modules→programs→GPD）。
* 下行：每一步旁边用灰色小字标注关键参数（例如：subset大小/抽样次数；网络构建方法与阈值；模块识别算法；program合并的Jm阈值与P值；hub gene的定义）。
A2）在“program合并”那一步加一个小框：Jm（modified Jaccard）+显著性评估（你们文中确实依赖它）。这样审稿人看到Fig1A就知道你们不是“拍脑袋合并”。

Figure 1B（器官数量统计：现在是人体剪影+一堆颜色）
现状问题：

* 人体剪影对“比较不同器官的N与P”没有帮助，反而降低可读性；legend颜色过多，且与Fig1C下方条带颜色耦合，读者很难快速对应。
* 最致命：审稿人想看“哪个器官贡献最多网络/最多program”，但你现在没有排序，也没有误差/覆盖度提示。

可执行优化：
B1）直接换成排序条形图（强烈建议）

* 左图：每器官的network数N（降序）。
* 右图：每器官program数P（降序）。
* 同一器官用同一颜色或同一位置对齐，人体剪影删掉。
B2）在条形末端加“样本/数据集数”或“细胞总数覆盖度”的浅灰注释（如果正文已有统计就引用；如果没有，用你们已有汇总表生成即可，不算新实验，只是统计汇总）。
B3）颜色只保留“系统级”（immune/brain/gut/kidney/others），器官级细分靠坐标轴文字，不靠legend颜色。

Figure 1C（Top100相似度矩阵 + immune放大）
现状问题：

* 矩阵很大但颜色对比弱；黑框标注的类别靠肉眼找，信息密度高但“结论不突出”。
* 右侧immune放大图仍然很拥挤，program标签太密，读者不知道你想强调哪几个“代表性immune programs”。

可执行优化：
C1）把“类别边界”从黑框改成“行列分割线 + 顶部彩色注释条”（类似单细胞clustermap的annotation bar），并且在每个大类旁边写“program数量”。
C2）右侧immune放大只标注Top N（建议10–15个）最重要program，其余只留编号，不写细胞名；完整标注放补图或Table。
C3）把色标从0–0.5改为“对比度更强的非线性色标”（例如对Jm做sqrt或log1p变换后再映射），并在图注明确“显示的是变换后的颜色，原值见色标/表”。

三、Figure 2（DC与稀有细胞：跨数据集可复现 + hub genes展示）
图注明确包含：pDC program M19的模块子网络+跨数据集UMAP表达；circos hub genes；组织来源；稀有细胞program。 正文也强调hub gene频次与marker一致。

Figure 2A（子网络+多数据集UMAP）
现状问题：

* 顶部“基因云/网络”区域的基因标签太多且互相遮挡，网络拓扑信息几乎不可读；你说“top30 genes显示”，但读者实际读不出gene-gene关系。
* 下面三行UMAP颜色很浅，且不同数据集可能色标不一致；“pDC高亮绿色”的图例太弱，和表达热度图也不够区分。

可执行优化：
2A1）子网络改成“可读的topology图”

* 每个模块子网络只标注Top 8–12个hub genes（按频次/度数），其余节点不标字。
* 用节点大小表示hub频次（或度），用颜色高亮marker genes（红），并给一个非常简洁的legend。
2A2）UMAP表达统一色标
* 三个数据集同一色标范围（min/max固定或用分位数截断），否则读者会误判“哪个数据集表达更强”。
* pDC高亮那张UMAP建议改为：背景全灰，pDC用深色；不要用绿色（绿色在很多审稿人眼里是“表达色标的一部分”，容易混淆）。
2A3）在每行UMAP左侧加一个小条：pDC比例/细胞数（n=），审稿人会立刻接受“这是稀有群体但可复现”。

Figure 2B（circos hub genes）
现状问题：

* circos在打印版非常难读；gene label密集且围成一圈，审稿人一般不会真的去读完。
* 你要表达的是“hub gene频次高且包含已知marker”，这件事用circos不是最高效的图形。

可执行优化（不增加实验，只换表达）：
2B1）主图改为“Top hub genes的条形/棒棒糖图”

* X轴：hub genes（Top 10或Top 15）。
* Y轴：出现频次/覆盖网络数。
* marker genes用红色字体或红色描边即可（保留你们原本“红字=marker”的设定）。
2B2）circos保留为补图（FigS），主图用条形图更符合NC读图习惯。

Figure 2C（组织来源堆叠条）
现状问题：

* 颜色类别太多（器官十几类），legend占空间；读者也难以从堆叠条中读出“主要来自哪些组织”。

可执行优化：
2C1）改为“热图：program × organ（贡献比例）”

* 行：program（4个DC program）。
* 列：organ（只保留贡献Top 6–8个，其余合并Others）。
* 颜色：比例；同时在格子里标注百分比（可选）。
2C2）如果坚持堆叠条：只保留Top 5 organ颜色，其余灰色；并把条形按“血/骨髓/淋巴相关”优先排序，贴合免疫叙事。

Figure 2D（稀有细胞circos）
同2B：主图建议改成每个稀有细胞一个小panel的Top hub genes条形图；circos下放补图。这样更“审稿友好”。

四、Figure 3（内皮细胞：通用program、组织特异、肿瘤内皮 + 疾病来源）
图注概括了A-E五部分。

Figure 3A（90个EC programs相似度矩阵）
现状问题：

* 大矩阵+浅色，读者难以抓到“通用EC vs tissue-specific vs tumor EC”的边界逻辑；你写了框/文字，但不够醒目。
* 缺少“排序规则”解释：行列是按层次聚类？还是按类别拼接？审稿人会问“你是否人为排列以制造块状结构”。

可执行优化：
3A1）明确排序规则，并可视化出来

* 如果是聚类：加dendrogram（哪怕很简化），并在图注写“rows/cols were hierarchically clustered by Jm”。
* 如果是按类别拼接：在顶部加注释条（General/Tissue-specific/Tumor），并用粗分割线分区。
3A2）增强对比：对Jm做变换（sqrt/log1p）后上色，或把色标范围缩窄到0–0.3并截断高值，让结构更清晰。

Figure 3B/3C/3E（多个circos）
现状问题：

* 这一页circos太多，信息“像装饰品”而不是证据链。
* gene label拥挤，审稿人无法快速确认“这些hub genes确实符合生物学预期”。

可执行优化：
3B/3C/3E1）统一改成“Top hub genes条形图 + 功能/marker注释”

* 每个program Top 10 hub genes，Y=频次/网络数，右侧用小括号标注2–3个代表marker（例如 PECAM1/VWF/EMCN等）。
* 保留1个circos作为“视觉示意”，其余全部换成更可读的统计图。
3B/3C/3E2）如果你们坚持circos：至少做到“只标Top 10基因，其他用点表示不标名”，并把文字方向统一（朝外）+加粗关键marker字体。

Figure 3D（疾病来源堆叠条，颜色类别巨多）
现状问题：

* 颜色类别过多导致不可读；而且“疾病来源”本质是一个“组成”问题，不适合用几十种颜色堆叠。
* 审稿人真正关心：某些EC programs是否在某些疾病类别（癌、炎症、心血管）中偏多。

可执行优化：
3D1）把疾病归并到6–8个系统级类别（立刻就能做）

* Normal、Cancer（可再分GI/Lung等，但主图最多两层）、Cardiovascular、Neurologic、Respiratory、Immune/Inflammatory、Other。
3D2）主图只画“Normal vs Cancer vs Other(系统归并)”三段堆叠，细分放补图或表（Table）。
3D3）按“肿瘤内皮program”在右侧集中摆放，并用括号标出这些program对应Fig3E，形成闭环叙事。

五、Figure 4（用reference programs注释一个CRC Visium HD样本：空间域 + TME）
正文对这部分的叙述非常关键：用gut programs做reference，Visium HD数据16µm bins，SpacGPA识别65个novel programs并用相似度注释，随后Leiden得到42个空间域。 图注也说明了A-F各panel含义。

Figure 4A（流程：CRC→65 programs→42 domains）
现状问题：

* 信息太“跳步”：从65 programs到42 domains之间的“program×spot矩阵→降维→KNN→Leiden”在图里几乎没有，审稿人会回正文找，读图体验差。

可执行优化：
4A1）在A里补上中间两步小框：spot×program matrix（normalization）→KNN/Leiden。
4A2）标注关键分辨率/参数：16µm bins、spots数、Leiden resolution（若正文有，用一致的）。

Figure 4B（42 spatial domains彩虹图 + 巨大legend）
现状问题：

* 42种颜色在任何期刊排版里都等于“不可读”；legend占用巨量空间，读者也对颜色没有记忆。
* 你真正想表达的是“空间域与组织结构/肿瘤结构一致”，而不是“有42个颜色”。

可执行优化（强烈建议重做表达）：
4B1）主图只显示“结构级域”（5–10类），细域放补图

* 先把42个domain按相似性/空间邻近/主要program组成合并成更高层级（比如 Tumor core、Tumor edge、Stroma、Immune-rich、Normal epithelium、Necrosis、Vessel等），主图只画这些。
* 原始42 domain编号保留在补图（或Supplementary interactive）。
4B2）如果必须保留42：不要legend编号→颜色的映射
* 改为：只标注你在后续要讨论的域（例如Cluster \#5/\#9等）用突出颜色，其余全部灰色；这样审稿人能跟着你的叙事走。

Figure 4C（dotplot heatmap：domain×program）
现状问题（这是Fig4里第二个“读不动”的panel）：

* program名太多且倾斜，打印不可读；dotplot过宽，读者无法知道哪些program是“被reference注释的”核心结论。
* 你们图注说“program按是否被reference注释着色”，但现在肉眼很难用这一信息抓到结论。

可执行优化：
4C1）主图只保留“每个domain Top 3–5 programs”（按avg expr或特异性score）

* 这会把横轴从65降到~20–30，可读性立刻提升。
* 完整65×42矩阵放补图（高清+可下载）。
4C2）把“是否被注释”从文字颜色改成“列上方的annotation bar”
* 上方一条：annotated=黑/未注释=灰（或两种填充），比用文字颜色可靠得多。
4C3）把dotplot拆成两张：Avg expression热图 + Percent expressed热图
* 现在你把两种信息塞到点的颜色和大小里，阅读成本高；拆开后审稿人更容易信服。

Figure 4D（Tumor domains）+ 4E/4F（TME domains A/B）
现状问题：

* 这些panel目前像“结果展示”，但缺少“空间对应关系”的引导：肿瘤域在哪里？TME-A/B对应哪些组织结构？
* 没有scale bar、没有方向标、底图灰度对比弱。

可执行优化：
4D–F1）加“引导标注层”

* 同一张底图上用轮廓线圈出Tumor core/edge、TME区域，并在E/F里沿用相同轮廓，形成对照。
4D–F2）统一配色逻辑
* Tumor相关域用同色系（例如品红系），TME相关域用另一色系（例如蓝系），不要每张图随机挑颜色。
4D–F3）每个域给出“最强program/细胞类型解释”的小标签
* 例如：Domain 9：Fibroblast+Macrophage（对应你们正文讨论的N12/N20等）。这类标签来自你们已有program注释，不算新实验。（正文已经在解释某些cluster的program构成）

六、Figure 5（GWAS disease loci在gene programs中的富集）——重点：这张图现在“信息密度高但结论不聚焦”，建议按下面方案重做
图注说明A-F分别是workflow与不同系统疾病富集dotplot。 正文说明你们从GWAS Catalog取67个disease/trait并做program富集（并有BH校正）。

Figure 5最大的问题不是“画得不好看”，而是“图形选择与排序规则没有把你们想讲的故事讲出来”：

* 你们要证明：GPD不仅能做细胞注释，也能作为“通路集合”去解释GWAS信号的细胞类型/程序收敛（convergence）。
* 但现在B/C/D/E/F基本都是“点阵铺满”，审稿人第一眼会觉得像“筛选过的显著性结果列表”，而不是机制洞察。

下面给出逐panel、可直接照做的重画方案：

Figure 5A（workflow）
现状问题：

* workflow过于抽象：Disease loci→Enrichment→Disease associated programs。缺少“loci→gene”的映射策略、背景集合、统计检验与多重校正。

强制建议（不新增实验，只是把你们已做的关键步骤画出来）：
5A1）补齐4个小框（每个一行小字）
(1) Variant-to-gene mapping（使用GWAS Catalog映射规则；如果你们用的是reported gene/nearest gene/LD mapping，必须明确）
(2) Program gene set（hub genes or full program? 你们正文里有hub gene定义，但富集用的到底是哪一版要写清）
(3) Enrichment test（超几何/Fisher？背景=全部基因还是所有program union？）
(4) Multiple testing correction（BH-FDR，阈值例如FDR<0.05）
5A2）在末端把输出拆成两条箭头

* “Significant program–trait pairs”
* “Trait→cell type map（通过program注释归并）”
这样能自然引出B–F以及你们想强调的“cell type implication”。

Figure 5B/5C/5E/5F（血液/神经退行/肠道/肾脏：点图）
现状问题（这些小panel相对还好，但仍有改进空间）：

* 每个panel的x轴program编号排序不明；不同panel的点大小/颜色是否可比不明确；右侧色标写“-log10(Padj)”但图注说“color-bar capped at 10”，读者不知道哪些点饱和。
* y轴trait数量很少时（比如E肠道只有“colorectal cancer”），这张panel的信息量不足以占一个大区块。

可执行重画建议：
5B–F1）统一全图视觉语法（必须做）

* 所有panel用同一颜色范围（0–10）并在色标顶部明确标“≥10 saturates”。
* 点大小（ER）固定同一映射范围，并在legend给出3个参考点（ER=1/5/10）。
5B–F2）x轴program排序改成“按cell type/组织层级分组+在组内按显著性排序”
* 例如血液program先按Erythrocyte/Megakaryocyte/Cell cycle等组块排列；肾脏按PT/DT/CD等。
* 每个组块下方加一个括号+文字（cell type label），不需要读者去记program编号。
5B–F3）对每个panel只保留“Top N programs”（建议N=8–12）
* 规则：对每个trait取FDR最显著的前N个program，其他不画（或灰点）。
* 完整结果放Table S10（你们已有）。这样主图会变成“结论图”，而不是“结果清单图”。
5E（Gut diseases）建议结构性调整
* 现在只有“colorectal cancer”一行，视觉上过空。
* 两个选择（都不需要新实验）：
方案一：把E并入“消化系统疾病”panel，把IBD/CRC/肠道代谢trait（如果67 traits里有）合并展示；没有就不要单独做E，把这一块用来放更有信息密度的“全局summary”（见下）。
方案二：E保留但改为“trait在gut programs中的Top programs条形图”（横向条形：-log10FDR），更像结论。

Figure 5D（Brain traits and psychiatric disorders：这张是Fig5目前最难读、最该重做的）
现状问题（致命）：

* trait太多 + program太多 + 点太密，标签倾斜到几乎不可读；这类panel在审稿中经常被批“不可解释的显著性点阵”。
* 你希望读者看到的是：精神/认知性状与哪些神经元/胶质相关program收敛？是否存在跨性状共享program“轴”？但现在完全看不出来。

强烈建议的重做方案（二选一，均可在1个月内完成）：
方案D-1：把5D改成“聚类热图（heatmap）+边栏注释”（推荐）

* 行：trait（精神疾病/脑性状）
* 列：program（先筛掉不显著的，只保留至少被≥2个trait显著的program，或每个trait Top 10并集）
* 值：-log10(FDR) 或 signed enrichment（如果你们有方向）
* 两侧加注释条：trait类别（psychiatric/sleep/cognition等）与program cell type（excitatory/inhibitory/microglia/oligodendrocyte等）。
* 优点：读者一眼能看到“模块化结构与共享program”；缺点：需要你们做一次聚类排序，但这不是新实验，只是可视化整理。

方案D-2：把5D改成“网络图/二部图（trait–program bipartite）+只保留强边”

* 节点：trait与program
* 边：FDR<阈值且ER>阈值（例如ER>3）
* program节点按cell type上色，trait节点按类别上色
* 优点：非常直观，像“收敛图谱”；缺点：排版要花一点功夫，但1个月足够。

无论选哪种，必须额外加一个“全局总结小panel”（建议放在5A旁边或5F下方）：
Figure 5G（新增一个很小的summary，不算增加实验）

* 画一个条形图：每个cell type（由program注释归并）被显著富集的trait数量（或trait类别数量）。
* 这会把Fig5从“很多点”提升为“有结论的地图”：哪些细胞类型在遗传病因上更突出。

关于“与既往两篇工作的一致性/对比性”（你要求必须结合）
1）与Retinal Detachment那篇单细胞网络分析的一致性建议

* 你们以前的强项是“网络模块→疾病相关细胞状态”的可解释性，通常会用更“机制导向”的图：关键模块、hub gene、以及与表型/病程的对应关系。
* 因此Fig5不要停留在“显著性点阵”，一定要通过5D重做（热图/网络）把“跨性状共享program”做成一眼能懂的机制线索，这样更符合你们既往叙事风格。

2）与SpacGPA那篇的对齐建议

* SpacGPA强调“program驱动的注释与空间域”，视觉上通常会把program当作“可解释feature”并做成清晰的domain/marker展示。
* Fig4与Fig5建议共享同一套program注释颜色与命名体系：例如program标签里同时显示“编号+细胞类型”（M47 Erythrocyte），避免读者在Fig5里只看到M47/M283这种纯编号而失去可解释性（这完全是重标注，不增加实验）。

七、你要的“最具体、可落地”的Fig5改图清单（按优先级，照做就能显著提升审稿观感）
P0（必须做，1–3天）：统一Fig5所有panel的色标/点大小映射/饱和标记；所有program改成“编号+注释名”显示一次（可用缩写）。
P1（必须做，3–7天）：重做Fig5D（二选一：聚类热图 或 二部图网络），并添加trait类别与program cell type注释条。
P2（建议做，2–5天）：B/C/E/F每个trait只保留Top 8–12 programs；x轴按cell type分组；E如果仍只有一行就并入或改为条形图。
P3（建议做，1–2天）：新增Fig5G小summary（cell type层面的trait覆盖度），把整张图升格为“疾病遗传收敛地图”。

八、简短审稿式总结（只针对“图的优化”这件事）

* 你们的数据量与方法链条是足够支撑一篇方法+资源稿的，但目前主图最大的短板不是“结果不够”，而是“主图没有把关键结论以审稿人友好的方式显式化”：大量circos与超多类别legend显著拉低可读性；Fig4B/Fig4C与Fig5D属于“高风险panel”，很容易被审稿人直接批“unreadable / not interpretable”。
* 按我上面给出的改法，你们不需要增加任何新的数据与实验，主要是：统一视觉语法、减少长尾类别、把“点阵清单”升级为“结构化总结（聚类热图/网络/summary）”。这些都能在1个月内完成，并且会显著提升Nature Communications审稿的第一印象与说服力。

