# `gpd_web` Environment

本目录保存 `web_design/` 专用的 Conda 环境配置。

## 文件

- `gpd_web.yml`
  - 网站专用环境定义，覆盖前端检查、FastAPI 后端、AnnData 读取和 expression 计算依赖。
- `install_gpd_web.sh`
  - 使用 `mamba` 创建或更新 `gpd_web` 环境。

## 使用方法

```bash
bash web_design/env/install_gpd_web.sh
conda activate gpd_web
```

如果你希望使用不同的环境名：

```bash
bash web_design/env/install_gpd_web.sh my_web_env
```
