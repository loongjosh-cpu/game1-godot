# R-32 星际殖民塔防 — Godot 4.x 迁移版

> 原项目：[loongjosh-cpu/game1](https://github.com/loongjosh-cpu/game1)（Phaser.js 3）
> 本仓库：从零迁移到 **Godot 4.x**，作为独立项目开发，不依赖原仓库。

## 项目状态

🚧 **数据迁移完成，逻辑待实现** — 已初始化 Godot 4.3 项目骨架，并将原项目的全部数值数据无损迁移为 JSON。

## 技术栈

| 项 | 内容 |
|----|------|
| 引擎 | Godot 4.3（GL Compatibility 渲染） |
| 语言 | GDScript 2.0 |
| 视角 | 2D 俯视 |
| 分辨率 | 1280 × 720 |
| 数据格式 | JSON（单一数据源） |

## 目录结构

```
game1-godot/
├── project.godot              # Godot 项目配置（含 DataTable autoload）
├── icon.svg                   # 项目图标
├── scenes/
│   └── main.tscn              # 主场景
├── scripts/
│   ├── main.gd                # 主脚本（数据验证）
│   └── data/
│       └── DataTable.gd       # 数据加载单例（autoload）
└── assets/
    ├── data/                  # 迁移后的数据（JSON）
    │   ├── towers.json        # 17 塔属性 + 升级表（P1~P7 / B1~B7 / D1~D3）
    │   ├── enemies.json       # 22 种敌人（E1~E22）+ 威胁成本 + 分类集合
    │   ├── config.json        # 全局常量 + 主/小反应炉
    │   └── levels.json        # 关卡 1~5 固定波次配置
    ├── maps/                  # 地图数据
    │   ├── refined/           # 精修版地图（关卡数据1~4）
    │   └── drafts/            # 草案地图（05~09）
    ├── sprites/               # 美术资源（待迁移）
    └── audio/                 # 音频
```

## 迁移进度

### ✅ M0 — 数据资产迁移（已完成）

| 源文件（原项目） | 目标 | 内容 |
|------|------|------|
| `src/data/towers.js` | `assets/data/towers.json` | 17 塔：P1~P7 路径塔、B1~B7 阻挡塔、D1~D3 无人机核心，含升级表 |
| `src/data/enemies.js` | `assets/data/enemies.json` | 22 种敌人 + 威胁成本 + 特殊/辅助/直接单位集合 |
| `src/data/game-config.js` | `assets/data/config.json` | 全局常量 + 主/小反应炉升级表 |
| `src/data/levels.js` | `assets/data/levels.json` | 关卡 1~5 固定波次（scale/lanes/roster） |
| `maps/refined/`、`maps/drafts/` | `assets/maps/` | 地图 JSON（walls/paths/spawns/reactor） |

> 颜色值已从 0xRRGGBB 十六进制转为 RRGGBB 字符串，Godot 中用 `Color("22cc66")` 解析。

### ✅ M1 — 最小可玩骨架（已完成）

实现了可运行的垂直切片：地图渲染 + 飞船移动 + 敌人沿路径移动 + P1 塔自动攻击 + 主反应炉 HP/能源。

| 脚本 | 职责 |
|------|------|
| `scripts/game/map_renderer.gd` | 加载地图 JSON，渲染墙体/路径/出生点/反应炉 |
| `scripts/game/ship.gd` | 飞船 WASD + 右键移动 |
| `scripts/game/enemy.gd` | 敌人沿路径移动、掉血/死亡 |
| `scripts/game/tower.gd` | P1 塔自动攻击范围内最近敌人 |
| `scripts/game/reactor.gd` | 主反应炉 HP/能源产出/受击 |
| `scripts/game/game_manager.gd` | 游戏编排：波次、建造、接触检测 |

已通过 `godot --headless` 引擎级验证：敌人移动、塔击杀（存活数 4→3）、能源产出、敌人到达反应炉后攻击掉血、反应炉摧毁触发失败，全流程无报错。

### ✅ M2 — 核心战斗闭环（已完成）

实现三类塔 + 危险等级锁定系统 + 波次 + 建造框架。

| 脚本 | 职责 |
|------|------|
| `tower.gd` | 三类塔（path/block/drone），完整属性 + 危险等级 + 受击死亡 |
| `tower_attack.gd` | 塔攻击逻辑（伤害型 + B5 治疗型） |
| `targeting_system.gd` | 危险等级锁定 v2：无人机首伤 ＞ 合格阻挡塔（危险降序/距离升序）＞ 最近反应炉兜底 |
| `enemy.gd` | 敌人沿路径移动 + 锁定阻挡塔停下攻击 + 到达反应炉攻击 |

**危险等级锁定已通过 headless 验证**：敌人危险1遇到危险2的 B1 钢塔时，正确切换目标、停下攻击（B1 HP 300→90）、记录历史最高危险（锁危险 0→2），完全符合 GDD 5.2 规则。

### ✅ M3 — 经济与反应炉（已完成）

实现完整经济循环：反应炉升级、间距限制、击杀回能、塔建造/升级/出售消耗。

| 能力 | 说明 |
|------|------|
| 主/小反应炉升级 | Lv1→Lv3，扣费、产能提升、HP 不变 |
| 1000 码间距限制 | 小反应炉建造时检查与所有存活反应炉距离 |
| 小反应炉上限 | 5 座（`maxCount`） |
| 击杀回能 | 威胁成本 × 3（召唤物不回能，M4 补） |
| 塔建造/升级/出售 | 能量扣除，出售回收 50% |

已通过 headless 验证：升级扣费、间距<1000 拒/≥1000 允、上限 5 座、击杀 E17 回能 3（威胁成本 1×3）。

### 后续里程碑

- [x] **M1 最小可玩骨架**：飞船移动 + 敌人沿路径移动 + 一座 P1 塔 + 主反应炉 HP/能源
- [x] **M2 核心战斗闭环**：三类塔 + 危险等级锁定系统 + 建造/升级 + 波次
- [x] **M3 经济与反应炉**：主/小反应炉升级、1000 码间距、击杀回能
- [ ] **M4 敌人全机制**：22 种敌人（远程/召唤/自爆/增益/分裂）+ 无人机系统
- [ ] **M5 局外养成 + UI**：星核/专精商店/整备舱、主页面、存档

## 开发约定

- 数值统一在 `assets/data/` 下的 JSON 中维护（对应原 GDD「数据维护原则」）
- 逻辑通过 `DataTable` 单例统一访问数据，不在逻辑代码里硬编码数值
- 场景与脚本分离，逻辑写脚本、布局写场景
