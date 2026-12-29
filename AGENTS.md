# AGENTS.md

本项目在 Orca 多 Worktree 环境下开发，遵循“先定边界、小步验证、机检兜底、执行与盲审分离”的工程纪律。修改任何代码前，必须先遵守以下约定。

## 1. 技术栈与验收命令
> 以下为本项目的确定性验收命令，交付前必须真实执行。

- 技术栈：`Godot 4.8-stable`、`GDScript`（2D 引擎 + 3/4 斜俯视角 + Z 轴物理高度，Compatibility 渲染器以适配 HTML5/Web 导出）
- 目标赛事：`AI Browser Game Jam 6`（主题：`SHAPE UP`，强制浏览器端免费可玩）
- 运行环境：`D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`（编辑器：`Godot_v4.8-stable_win64.exe`）
- 启动运行（桌面预览）：`& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --path "D:\桌面\mygame"`
- 无头校验（资源导入 + 脚本检查）：`& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "D:\桌面\mygame" --quit-after 3`
- 场景运行烟测（无头运行 60 帧检查运行时报错）：`& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "D:\桌面\mygame" --quit-after 60`
- Web 生产构建：`& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "D:\桌面\mygame" --export-release "Web" "builds/web/index.html"`（需先在 Godot 编辑器中安装 4.8.stable export_templates 并配置 Web 预设）

## 2. 项目地图（低频稳定契约）
> 本文件为多 Worktree 共享契约，严禁写入易变动的文件清单；具体实现以实时检索代码为准。

- **统一配置与数值/色板入口**：`scripts/core/`（集中管理调色板、物理参数、道具/门/房型常量，业务脚本禁止散落魔法数字）
- **核心实体与玩法逻辑层**：`scripts/entities/`（玩家、女鬼、道具与机关，含 Z 轴高度与碰撞逻辑）
- **房间生成与流程控制层**：`scripts/world/`（随机房间模板、立面墙体、门锁与边跑边撞选房流程）
- **表现与界面层**：`scripts/ui/`、`scenes/`（HUD、开始/结算覆盖层、主场景装配）
- **资产预留目录**：`assets/`（后续接入 Gemini 生图或 itch.io 免费素材时统一按视觉规范存放，不耦合核心逻辑）
- **临时草稿区**：`.scratch/`（已加入 `.gitignore`，不进 Git 仓库）
- **依赖方向**：`scenes / scripts/ui` → `scripts/world` → `scripts/entities` → `scripts/core`（单向依赖，禁止循环）

## 3. 安全与越权红线（严禁违反）

1. **Worktree 与 Git 边界**
   - 写、改、删仅限**当前 Worktree 根目录内**；严禁越界修改主仓库、兄弟 Worktree、系统环境变量或全局配置。
   - 涉及 Worktree 管理时优先走 Orca 能力，未经明确同意严禁执行破坏性 Git 命令。

2. **进程与数据安全**
   - 严禁按进程名批量杀进程（如 `taskkill /IM`、`Stop-Process -Name`），清理前先核验 PID 与归属。
   - 批量删除未入 Git 文件前先做 Dry-run 并经用户确认。

3. **密钥安全与门禁诚信**
   - 严禁将密钥、Token 或明文凭据写入代码、日志或 Git。
   - 严禁为绕过报错而关闭校验或篡改断言。

4. **变更审批与排错止损**
   - 需求存在歧义、引入第三方插件或改变核心数据结构前先确认方案。
   - 同一根因连续排查 2~3 轮仍无进展时立即停手汇报。

## 4. 工程与代码纪律

1. **先灰盒、后换皮（逻辑与视觉解耦）**
   - 原型阶段使用语义色几何体 + Z 轴阴影表现；实体视觉绘制独立于核心碰撞/状态逻辑，确保后续多方资产（Gemini 生图 / itch.io 套件）可平滑替换而不破坏玩法。
2. **禁止硬编码**
   - 颜色、尺寸、速度、重力、冷却时间、奖励数值全部收口到 `scripts/core/game_config.gd`；业务代码禁止散落裸色值和魔法数字。
3. **适度设计与零死代码**
   - 保持模块职责单一，避免上帝文件；改旧必删旧，严禁保留废代码或多余注释块。
4. **文档单一真相**
   - 未经明确要求，严禁新建过程总结、修复报告类 `.md` 文件。

## 5. 协作与交付门禁

- 每次改动后必须真实运行 Godot 无头烟测，确认零脚本解析/运行时错误。
- 涉及画面美感与手感的主观评估交由用户实际试玩拍板；Agent 负责保证逻辑正确、运行无报错、Web 导出兼容。
