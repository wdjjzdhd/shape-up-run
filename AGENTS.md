# AGENTS.md

本项目在 Orca 多 Worktree 环境下开发，面向 **Godot 4.8 + HTML5/Web Game Jam** 快速迭代，遵循“边界清晰、机检与渲染双验、务实不过度设计”的工程纪律。修改任何代码或资产前，必须先遵守以下约定。

## 1. 技术栈与验收命令
> 以下为本项目的确定性验收命令。**所有命令必须在当前 Worktree 根目录执行，统一使用 `--path "."`，严禁硬编码主仓库绝对路径**（防止在子 Worktree 中误测主仓库）。

- 技术栈：`Godot 4.8-stable`、`GDScript`、`GL Compatibility` 渲染器（适配 HTML5/Web）、2D + 3/4 斜俯视角 + Z 轴物理高度、全局像素风 `Nearest` 最近邻过滤
- 目标赛事：`AI Browser Game Jam 6`（主题：`SHAPE UP`，浏览器端免费可玩）
- 运行环境：`D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`（编辑器：`Godot_v4.8-stable_win64.exe`）
- 桌面试玩：`& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" --path "."`
- 资源导入与类注册（新增 `class_name`、脚本或资产后必跑）：
  `& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "." --import --quit`
- 无头 60 帧烟测（要求退出码 `0` 且零 `ERROR` / `SCRIPT ERROR` / `WARNING`）：
  `& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "." --verbose --quit-after 60`
- 定向逻辑/地图断言（涉及玩法、武器、怪物或异形地图改动时运行对应 `.scratch/` 烟测脚本）：
  `& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "." -s "res://.scratch/logic_smoke.gd" --quit-after 60`
- 渲染抓图核验（涉及 UI、地图布局或精灵锚点改动时，用非无头 `GL Compatibility` 运行抓图脚本并核验成图）：
  `& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --path "." -s "res://.scratch/capture_ui.gd" --quit-after 60`
- Web 生产构建（**条件门禁**：安装 `4.8.stable` `export_templates` 并配置 `export_presets.cfg` 后启用，导出前务必在真实浏览器验证）：
  `& "D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe" --headless --path "." --export-release "Web" "builds/web/index.html"`

## 2. 项目地图与协作边界（低频稳定契约）
> 本文件为多 Worktree 共享契约，严禁写入易变动的文件清单；具体实现以实时检索代码为准。

- **核心配置与底层能力**：`scripts/core/`（跨模块平衡数值、全局语义色板、像素图集封装与程序化音效）
- **实体层**：`scripts/entities/`（玩家与敌人实体，含 Z 轴运动、战斗状态与实体绘制）
- **地图与世界层**：`scripts/world/`（异形主题地图数据、环境物理机关、场地渲染、特效与弹幕层）
- **界面与场景装配层**：`scripts/ui/`、`scenes/`、`scripts/main.gd`（复古街机 HUD、标题/结算覆盖层、顶层对局编排）
- **资产目录**：`assets/`（统一风格像素精灵资产及其 `.import` 文件）
- **临时草稿与烟测区**：`.scratch/`（已入 `.gitignore`，存放一次性烟测/抓图/切图脚本与临时截图，不进 Git）
- **依赖原则**：
  - 主干单向：`main / ui` → `world / entities` → `core`；`scripts/core/` 严禁反向依赖任何上层模块。
  - `entities` 允许对地图层做**只读场地物理查询**（如边界约束、环境力场、地面打滑判定），严禁直接篡改房间流程状态或反向依赖 `ui` / `main`。
- **热文件并发提示**：`game_config.gd`、`room_view.gd`、`hud_overlay.gd`、`main.gd` 属于高冲突文件；多 Worktree 并行前须先冻结接口与文件归属，严禁双线无协调修改同一热文件。

## 3. 安全与越权红线（严禁违反）

1. **Worktree 与 Git 边界**
   - 写、改、删仅限**当前 Worktree 根目录内**；严禁越界修改主仓库、兄弟 Worktree、系统环境变量或全局配置。
   - 涉及 Worktree 管理时优先走 Orca 能力，未经明确同意严禁执行破坏性 Git 命令（如 `reset --hard`、`checkout -- .`、`clean -fd`、`push --force`）。

2. **进程与数据安全**
   - 严禁按进程名批量杀进程（如 `taskkill /IM`、`Stop-Process -Name`），清理前先核验 PID 与归属。
   - 批量删除未入 Git 文件前先做 Dry-run 列出清单并经用户确认。

3. **密钥安全与门禁诚信**
   - 严禁将密钥、Token 或明文凭据写入代码、日志或 Git。
   - 严禁为绕过报错而关闭校验或篡改断言。

4. **变更审批与排错止损**
   - 需求存在歧义、引入第三方插件，或改动**跨 Worktree 已冻结契约**前先确认方案（单分支内常规玩法/关卡快速试错可直接小步推进）。
   - 同一根因连续排查 2~3 轮仍无进展时立即停手汇报，禁止盲目试错。

## 4. Godot 与 Game Jam 工程纪律

1. **配置分层（拒绝一刀切）**
   - **跨模块共享**的玩法平衡数值、物理参数、武器/鬼种/门类型与全局 UI 语义色板，统一收口到 `scripts/core/game_config.gd`。
   - **单张主题地图或单个绘制函数内**的装饰色、局部像素坐标与细节偏移，就地收口为当前文件顶部常量或表驱动配置，不必强行塞进 `game_config.gd`。

2. **语言边界**
   - 开发者沟通、任务说明与代码注释统一使用**简体中文**。
   - 游戏内面向玩家的 UI、标题、按钮、飘字、地图名与门牌文案统一使用**简洁街机英文**（适配英文评委并规避 HTML5 导出缺少中文字体导致方块字）。

3. **Godot 资产与像素渲染规范**
   - `.uid` 和 `.import` 文件必须随对应脚本/贴图同步提交或删除；严禁手动编辑 `.godot/` 缓存目录。
   - 保持像素风 `Nearest` 最近邻采样、统一 `#100e1c` 1px 描边与脚底锚点约定；在 `GL Compatibility` 下做精灵水平镜像时，必须使用**负宽源区域（`src_rect`）+ 正宽目标矩形**，禁止负宽目标矩形以防锚点偏移。

4. **HTML5 / Web 兼容红线**
   - 严禁使用仅 `Forward+` 支持的渲染/着色器特性；音频需兼容浏览器首次用户交互后解锁的策略；死亡/销毁实体及时隐藏并 `queue_free`，避免运行时残留与 `ObjectDB` 泄漏。

5. **务实拆分与零死代码**
   - Game Jam 期允许用 GDScript 代码直绘换取迭代速度，不强造多余抽象层；当单文件承担过多独立主题（如新增多张异形地图）时，优先按数据/渲染主题做轻量拆分。
   - **改旧必删旧**：精简武器、替换贴图或重构机制时，同次改动彻底清理废弃代码、无用常量以及孤立资产（连同 `.import` / `.uid`）。

6. **文档单一真相**
   - 未经明确要求，严禁在仓库中新建过程总结、修复报告、临时方案类 `.md` 文件；临时草稿统一放 `.scratch/`。

## 5. 协作与交付门禁

- **按改动类型分级验真**：
  - 改逻辑/数值：必跑无头 60 帧 `--verbose` 烟测 + 对应逻辑断言脚本，确认零报错。
  - 改 UI/地图/精灵渲染：额外运行非无头 `GL Compatibility` 抓图脚本并核对实际渲染画面，确认无重叠、无错位、无截断。
  - 改资产或新增 `class_name`：先跑 `--import --quit` 再跑烟测。
- **主客观分工**：Agent 负责客观质量（零报错、断言通过、渲染无错位、Web 兼容）；好玩度、画面美感与操作手感交由用户实际 `F5` 试玩拍板，不反复看图陷入自改死循环。
