# AGENTS.md

本项目在 Orca 多 Worktree 环境下开发，面向 **Godot 4.8 + HTML5/Web Game Jam**（`AI Browser Game Jam 6`，主题 `SHAPE UP`），遵循“先定边界、小步验证、双态验真（无头逻辑 + 真实渲染）、手感归玩家”的游戏工程纪律。修改任何代码、场景或资产前，必须先遵守本契约。

## 1. 引擎栈与分级验证矩阵
> 以下为本项目的确定性验收命令，交付前必须按改动类型真实执行。
> **硬性前提**：所有命令必须在**当前 Worktree 根目录**执行并锁定相对路径 `--path "."`；受管验证脚本统一收口在 `tests/`，严禁在测试或抓图脚本中硬编码主仓库绝对路径；无头测试统一通过 `run_checks.ps1` 的 `45s` 单步超时与 `--quit-after` 防止主循环挂死。

- **引擎与版本**：`Godot 4.8-stable`、`GDScript`
- **引擎 CLI / 编辑器路径**：`D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`（编辑器：`Godot_v4.8-stable_win64.exe`）
- **渲染后端与目标平台**：`GL Compatibility`（适配 HTML5/Web）
- **画面与基准规格**：`1280×720` 基准视口、2D + 3/4 斜俯视 + Z 轴高度、全局 `Nearest` 最近邻像素风、`#100e1c` 1px 描边与脚底锚点
- **Worktree 初始化**：由 `orca.yaml` 钩子自动在当前 Worktree 根执行 `--headless --path "." --import --quit`
- **统一验证入口**：`powershell -ExecutionPolicy Bypass -File .\tests\run_checks.ps1 -Mode <mode> [-Import]`（支持 `headless | logic | kb | mimic | themes | capture | all`）

| 改动类型 | 必跑模式 | 验收标准 |
| --- | --- | --- |
| 冷树 / 新增脚本 / 改动 `class_name` 或资产 | 追加 `-Import` | 退出码 `0`；输入未变且缓存有效时可复用（编辑器占用时勿盲目并发重导） |
| 任意代码改动（兜底） | `-Mode headless` | 60 帧 `--verbose` 零 `ERROR:` / `SCRIPT ERROR:` / `WARNING:` |
| 武器 / 敌人 / 基础数值 | `-Mode logic` | 出现 `SMOKE_SINGLE_GUN_AND_ARCADE_UI_OK`（空场单测，不可替代地形/拟态专测） |
| 键盘断谷 / 物理 / 闸门 / 门锁 | `-Mode kb` | 出现 `SMOKE_KB_CHASM_E2E_OK`（含超时仍锁、达标开门、空中不触门） |
| 融墙拟态 / 冲刺 / 搜寻 AI | `-Mode mimic` | 出现 `SMOKE_WALL_MIMIC_E2E_OK` |
| 5 主题非平面地图 / 路线编排 / 防换皮结构 | `-Mode themes` | 出现 `SMOKE_ALL_5_THEMES_OK`（全主题路点、机关与拓扑差异断言全过） |
| UI / 地图 / 精灵渲染 / 锚点 | `-Mode capture` | 非无头 GL 抓图至当前 `res://.scratch/` 退出码 `0`，且 Agent 实看成图无重叠/错位/遮挡 |
| 阶段交付 / 跨模块大改 / 合入主分支 | `-Mode all` | 全部 7 项检查退出码 `0` 且实图复核通过 |
| Web 发布（条件门禁） | 先导候选包 → 真实浏览器试玩 → 发布 | 本地缺 `export_presets.cfg`（`.gitignore` 排除）或 `4.8.stable` Web 模板时，汇报须显式标 **Web 未验** |

## 2. 项目地图（低频稳定契约）
> 本文件为多 Worktree 共享契约，严禁写入易变动的文件清单或“公共能力速查表”（防过期投毒与合并冲突）；具体实现以实时检索代码为准。

- **统一配置与公共数据入口**：`scripts/core/`（`game_config.gd` 跨模块平衡数值与语义色板、`sprite_atlas.gd` 程序图集、`sfx_synth.gd` 程序化音效）
- **核心实体目录**：`scripts/entities/`（`player.gd`、`ghost.gd`）
- **世界 / 关卡 / 物理与渲染目录**：`scripts/world/`（`map_schema.gd`、`world_physics.gd`、`room_renderer.gd`、`room_view.gd`、`map_catalog.gd`、`run_plan.gd`、`fx_layer.gd`）及 5 主题布局 `scripts/world/themes/`
- **UI / HUD / 场景编排目录**：`scripts/ui/`（`hud_overlay.gd`）、`scenes/`、`scripts/main.gd`
- **美术与音频资产目录**：`assets/`（像素资产与配套 `.import`）
- **受管测试 / 验证脚本目录**：`tests/`（受 Git 跟踪的 `run_checks.ps1`、烟测与抓图脚本及 `.uid`，随 Worktree 共享）
- **临时草稿与截图区**：`.scratch/`（已加入 `.gitignore`，仅放一次性截图与排查草稿，不进 Git）
- **高冲突热文件清单**：`scripts/core/game_config.gd`、`scripts/world/room_view.gd`、`scripts/world/room_renderer.gd`、`scripts/ui/hud_overlay.gd`、`scripts/main.gd`、`scripts/entities/player.gd`；多 Worktree 并行前须先冻结接口与文件归属
- **依赖方向约束**：`main / ui` → `world / entities` → `core`；`core` 严禁反向依赖上层；`entities` 仅可对 `world_physics.gd` 做只读查询，严禁篡改房间流程或反向依赖 `ui / main`

## 3. 安全与越权红线（严禁违反）

1. **Worktree 与 Git 边界**
   - 写、改、删仅限**当前 Worktree 根目录内**（跨对话交接写系统临时目录或获用户明确授权的除外）；严禁越界修改主仓库、兄弟 Worktree、系统环境变量或全局配置。
   - 涉及 Worktree 管理、托管终端或内置浏览器时优先走 Orca 能力，严禁私自执行裸 `git worktree` 命令破坏 Orca 状态。
   - 未经明确同意，严禁执行破坏性 Git 命令（`git reset --hard`、`git checkout -- .`、`git clean -fd`、`git push --force`），严禁在子 Worktree 内擅自切换分支或覆盖用户未提交修改。

2. **进程与数据安全**
   - **归属校验 + PID 定点清理**：严禁按进程名批量杀进程（如 `taskkill /IM`、`Stop-Process -Name`，严防误杀用户正打开的 Godot 编辑器）。结束进程前必须核验 `PID` 与工作目录归属，仅允许清理归属当前 Worktree 的进程。
   - **批量删除三步法**：清理未入 Git 追踪的数据或执行脚本化批量删除前，必须走三步——①复审范围与脚本；②预演（Dry-run）列出完整待删清单并**经用户确认后再执行**；③高危数据优先移至暂存区核对后再彻底删除。

3. **密钥安全与门禁诚信**
   - 严禁将密钥、Token、明文凭据写入代码、导出预设、测试夹具、日志或提交至 Git。
   - 严禁通过屏蔽 Godot 告警、放宽检查或删改测试断言强行过检。

4. **变更审批与排错止损**
   - 遇到以下情况必须**先提出方案并获得确认**再动手：核心玩法或需求存在歧义；引入第三方插件；修改已冻结的公共接口、地图数据结构或架构边界；重构与当前任务无关的模块。
   - **通用止损底线**：同一根因连续排查 2~3 轮无新证据进展时，立即停手汇报现象、已排除项与阻塞点，禁止盲目试错改坏现场。

## 4. 游戏工程、资产与 Godot/Web 纪律

1. **复用优先与不闭门造车（先查后写）**
   - 新增公共能力、机关渲染或特效前，先检索 `scripts/core/`、`scripts/world/` 已有实现复用或兼容扩展；涉及不熟悉的 Godot 4.8 API 时核对官方文档，严禁凭旧版本记忆臆造。

2. **配置分层（防上帝配置）**
   - 跨模块共享的平衡数值、语义色板与公共物理常量统一收口到 `scripts/core/game_config.gd`；
   - 单张主题地图拓扑、局部动画曲线与纯视觉微调参数就地收口在各自 `scripts/world/themes/*.gd` 或对应渲染脚本内。

3. **架构边界与适度设计（YAGNI）**
   - 保持单向依赖与模块职责内聚，避免继续膨胀上帝文件；核心地图拓扑与物理校验保持可无头单测形态，不为单一实现堆砌冗余抽象层。

4. **改旧必删旧与引擎元数据同步**
   - 替换旧武器、旧机制或旧地图时，同一次改动中彻底删除废弃脚本、死常量、旧分支与孤立资产；严禁保留 `xxx_old`、`xxx_v2` 或大段注释掉的旧代码。
   - `.uid` / `.import` 必须随脚本与贴图同步增删；**严禁手动编辑 `.godot/`**。

5. **资产一致性与实体生命周期**
   - 保持全局 `Nearest`、`#100e1c` 1px 描边与脚底锚点一致；
   - 死亡实体、投射物与已消耗触发器必须即时隐藏、失活并 `queue_free`，严禁残留幽灵碰撞。

6. **Godot / HTML5 Web 与高频回归清单**
   - **渲染管线兼容**：仅使用 `GL Compatibility` 特性，禁仅 `Forward+` 特性；精灵水平镜像必须使用**负宽 `src_rect` + 正宽目标矩形**。
   - **语言与字体边界**：开发沟通、计划与代码注释使用简体中文；游戏内全部面向玩家文案使用简洁街机英文（防 HTML5 缺少中文字体变方块）。
   - **中文 IME 兼容**：快捷键与冲刺改动须兼顾中文输入法，保留鼠标右键 / `F` 等备选，防吞 `Shift`。
   - **高频回归项**：
     - HUD 改动须在 `1280×720` 实图核验调色提示牌与 `KO` / 血量徽章不重叠、不裁切；
     - 门锁机制改动须同步清理过期倒计时常量与门洞文案，并实测超时仍锁、达标开门、空中不触门；
     - 地图拓扑改动须确保 5 主题出生点、推进方向、闸门朝向与出口门排布各异（通过 `-Mode themes` 防换皮断言）。

7. **文档单一真相与防投毒**
   - 未经明确要求，**严禁在仓库中新建过程总结、修复报告、临时方案类 `.md` 文件**；一次性排查草稿与截图仅放 `.scratch/`，文档与代码冲突时以代码为准。

## 5. 双态验收与交付门禁

- **垂直小切片**：每次只完成一个可独立验证的最小闭环，避免单次改动横跨过多无关模块。
- **改后必重验（Freeze-Then-Verify）**：最终验收必须在最后一次代码或资产改动之后完整重跑，严禁拿改前日志或旧截图充数。
- **验收媒介同构（双态验真）**：
  - 逻辑/数值改动跑无头回归；地形/物理/闸门/拟态/5 主题改动必跑对应 E2E 专测（空场 `logic` 不可替代）；UI/地图/精灵渲染改动必跑非无头 `-Mode capture` 并由 Agent **实看成图**确认无穿帮；Web 发布前须在真实浏览器试玩候选包，缺模板/预设时显式标 **Web 未验**。
  - **未亲眼看到命令通过、实机截图或真实运行结果，不得宣称“已完成”或“已修复”。**
- **客观验真归 Agent，手感与好玩度归玩家**：Agent 负责零报错、断言全绿、路点连通与实图无重叠错位；**打击感、难度曲线、好玩度与美术风格由用户按 `F5` 实机试玩拍板**，禁止 AI 自判好玩或反复看图死循环。
- **Orca 角色分工（防套娃）**：
  - **被派发子 Worker**：聚焦当前 Worktree 切片与验收，**禁止擅自开新子 Worktree 或再派审核**；遇契约缺口或阻塞直接上报。
  - **主控 / 里程碑阶段**：并行前先冻结接口契约与热文件归属；外派 Worker 交付严重缩水时**最多返工 1 轮**，仍不达标立即止损收回；大功能或高风险架构合入主分支前，按需通过 Orca 派发**无历史上下文、异构模型**的独立审核者基于 `git diff`、契约与真实运行环境做黑盒盲审。
