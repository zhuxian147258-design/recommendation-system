# 映刻（Rec）推荐系统

一个完整的推荐系统实践项目：后端服务、前端页面、推荐/排序脚本、部署编排与运行手册。

> 个人项目归档：代码由本机工程整理而来，数据集 / 模型权重 / 虚拟环境 / 密钥均未包含。

## 目录结构

```
├── .dockerignore
├── .env.example
├── .gitattributes
├── .gitignore
├── __pycache__/
├── backend/
├── build_class_deck.py
├── compose.override.yaml
├── compose.yaml
├── Dockerfile
├── docs/
├── Flink SQL.md
├── frontend/
├── infra/
├── README.md
├── README.original.md
├── requirements.txt
├── runtime/
├── scripts/
```

## 运行

见仓库 README / docs；部署相关配置中的密钥已脱敏

## 说明

- 归档时只保留源码与小型配置 / 文档，大文件（数据、权重、视频）已排除。
- 原始 README（如有）保留为 `README.original.md`，其中的本机绝对路径仅作参考。
