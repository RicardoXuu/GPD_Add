# `gpd_web` Environment

本目录保存 `web_design/` 专用的 Conda 环境配置。

## 文件

- `gpd_web.yml`
  - 网站专用环境定义，覆盖前端检查、FastAPI 后端、AnnData 读取和 expression 计算依赖。
- `install_gpd_web.sh`
  - 使用 `mamba` 创建或更新 `gpd_web` 环境，并同步环境说明。

## 使用方法

```bash
bash web_design/env/install_gpd_web.sh
conda activate gpd_web
```

`gpd_web` 负责提供依赖；项目运行所需的本地缓存路径由网站脚本管理。

项目运行时如果需要 `scanpy / numba / matplotlib` 的本地可写缓存，应使用：

```bash
bash web_design/scripts/with_project_cache.sh <command>
```

例如启动后端：

```bash
conda activate gpd_web
bash web_design/scripts/run_backend.sh
```

默认启动模式为稳定的非 `reload` 模式，适合本地长期运行和文件体积较大的站点数据。

如果你明确需要开发态热重载，可以手动开启：

```bash
conda activate gpd_web
GPD_WEB_RELOAD=1 bash web_design/scripts/run_backend.sh
```

如果你希望使用不同的环境名：

```bash
bash web_design/env/install_gpd_web.sh my_web_env
```
