
# %%
import pandas as pd
import numpy as np
import math

import os 

working_dir = os.getcwd()
os.chdir("/dta/ypxu/ScAutoAnno/Python_Project/Fig_Plot")
os.getcwd()


# %%
jac_df = pd.read_csv("data/census_human/gep_network.details.txt",header=0,sep="\t",index_col=None)

# %%
ECs_programs = pd.read_excel("data/Human.GPD.xlsx", sheet_name="Figure 3",index_col=None)

# %%
module_in_programs = pd.read_csv("data/census_human/Pannetwork.modules.txt",header=None,sep="\t",index_col=None)
module_in_programs.columns = ["module","program"]
module_in_programs = module_in_programs[module_in_programs["program"].isin(ECs_programs["Program"].tolist())]
# %%
module_in_programs
# %%
print(module_in_programs)


# %%
# 对包含大于30个module的program，进行下采样
# 先减去30，再开根号取整，最后加回30，得到目标保留数
rng = np.random.default_rng(seed=12345)
sampled_chunks = []  

for prog, subdf in module_in_programs.groupby("program"):
    unique_modules = subdf["module"].unique()
    total_modules = len(unique_modules)

    if total_modules <= 30:
        keep_modules = unique_modules
    else:
        diff = total_modules - 30
        extra = math.floor(math.sqrt(diff))
        target_keep = 30 + extra
        keep_modules = rng.choice(
            unique_modules,
            size=target_keep,
            replace=False
        )

    kept_subdf = subdf[subdf["module"].isin(keep_modules)].copy()
    sampled_chunks.append(kept_subdf)

sampled_module_in_programs = pd.concat(sampled_chunks, axis=0, ignore_index=True)

# %%
sampled_module_in_programs

# %%
sampled_module_in_programs.to_csv("data/Pannetwork.modules.ECs_selected.txt",header=True,sep="\t",index=False)


# %%
jac_df_filtered = jac_df[(jac_df["module1"].isin(sampled_module_in_programs["module"].tolist())) &
                        (jac_df["module2"].isin(sampled_module_in_programs["module"].tolist()))]

# %%
jac_df_filtered.to_csv("data/gep_network.details.ECs_selected.txt",header=True,sep="\t",index=False)

# %%
