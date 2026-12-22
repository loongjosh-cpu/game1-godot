# R-32 星际殖民塔防 — Godot 4.x 迁移版

> 原项目：[loongjosh-cpu/game1](https://github.com/loongjosh-cpu/game1)（Phaser.js 3）
> 本仓库：从零迁移到 **Godot 4.x**，作为独立项目开发，不依赖原仓库。

## 项目状态

🚧 **迁移启动阶段** — 已初始化 Godot 4.3 项目骨架，尚未实现玩法。

## 技术栈

| 项 | 内容 |
|----|------|
| 引擎 | Godot 4.3（GL Compatibility 渲染） |
| 语言 | GDScript 2.0 |
| 视角 | 2D 俯视 |
| 分辨率 | 1280 × 720 |

## 目录结构

```
game1-godot/
├── project.godot          # Godot 项目配置
├── icon.svg               # 项目图标
├── scenes/                # 场景文件（.tscn）
│   └── main.tscn          # 主场景
├── scripts/               # GDScript 脚本
│   └── main.gd            # 主脚本
└── assets/                # 美术资源
    ├── sprites/           # 精灵图
    ├── audio/             # 音频
    └── maps/              # 地图数据
```

## 迁移规划（从原 GDD 拆分）

原项目 GDD（`0.9.65`）已包含完整设计，迁移时按模块逐步实现：

- [ ] 飞船移动（WASD / 鼠标右键）
- [ ] 防御塔建造 / 升级
- [ ] 敌人波次与路径
- [ ] 反应炉核心（胜负判定）
- [ ] 危险等级 (0-3) 敌人 AI 拦截
- [ ] 关卡数据（迁移 `关卡数据1-4.json`）
- [ ] 反应炉经济系统

## 开发约定

- 数值统一在 `scripts/data/` 下的数据表中维护，避免多处重复
- 场景与脚本分离，逻辑写在脚本、布局写在场景
