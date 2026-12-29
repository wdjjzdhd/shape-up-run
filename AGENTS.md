# AGENTS.md

本项目在 Orca 多 Worktree 环境下开发，面向 **Godot 4.8 + HTML5/Web Game Jam**（`AI Browser Game Jam 6`，主题 `SHAPE UP`）。修改任何代码或资产前遵守本契约。

## 1. 技术栈与验证触发矩阵
- **技术栈**：`Godot 4.8-stable`、`GDScript`、`GL Compatibility`（适配 Web）、2D + 3/4 斜俯视 + Z 轴高度、全局 `Nearest` 最近邻像素风。
- **引擎路径**：`D:\develop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe`（编辑器：`Godot_v4.8-stable_win64.exe`）。
- **硬性前提**：所有命令必须在**当前 Worktree 根目录**执行并统一使用 `--path "."`；受管验证脚本统一收口在 `tests/`，严禁在测试或抓图脚本中硬编码主仓库绝对路径。
- **统一验证入口**：`powershell -ExecutionPolicy Bypass -File .\tests\run_checks.ps1 -Mode <mode> [-Import]`

| 改动类型 | 必跑模式 | 验收标准 |
| --- | --- | --- |
| 冷树 / 新增脚本 / 改动 `class_name` 或资产 | 追加 `-Import` | 退出码 `0`；输入未变且已成功导入时可复用缓存 |
| 任意代码改动（兜底） | `-Mode headless` | 60 帧 `--verbose` 零 `ERROR:` / `SCRIPT ERROR:` / `WARNING:` |
| 武器 / 敌人 / 基础数值 | `-Mode logic` | 出现 `SMOKE_SINGLE_GUN_AND_ARCADE_UI_OK`（空场测试，不可替代地形/拟态专测） |
| 非平面地图 / 物理 / 闸门 / 门锁 | `-Mode kb` | 出现 `SMOKE_KB_CHASM_E2E_OK`（含超时仍锁、达标开门、空中不触门） |
| 融墙拟态 / 冲刺 / 搜寻 AI | `-Mode mimic` | 出现 `SMOKE_WALL_MIMIC_E2E_OK` |
| UI / 地图 / 精灵渲染 / 锚点 | `-Mode capture` | 非无头 GL 抓图至当前 `res://.scratch/` 退出码 `0`，实看成图无重叠/错位/遮挡 |
| Web 发布（条件门禁） | 先导候选包 → 真实浏览器试玩 → 发布 | 本地缺 `export_presets.cfg`（`.gitignore` 排除）或 `4.8.stable` 模板时，汇报须显式标 **Web 未验** |

- **Freeze-Then-Verify**：最终验收必须在最后一次代码改动后重跑。

## 2. 架构边界与协作热区
- **目录职责**：`scripts/core/`（跨模块平衡数值、语义色板、图集、程序化音效）、`scripts/entities/`（玩家与鬼实体）、`scripts/world/`（地图、物理、渲染、弹幕特效）、`scripts/ui/` 与 `scenes/`、`scripts/main.gd`（HUD 与主编排）、`assets/`（像素资产与 `.import`）、`tests/`（受 Git 跟踪的回归与抓图脚本）、`.scratch/`（已忽略，仅放截图与一次性草稿）。
- **单向依赖**：`main / ui` → `world / entities` → `core`；`core` 严禁反向依赖上层；`entities` 仅可对地图物理层做只读查询，严禁篡改房间流程或反向依赖 `ui / main`。
- **高冲突热文件**：`game_config.gd`、`room_view.gd`、`hud_overlay.gd`、`main.gd`、`player.gd`；多 Worktree 并行前须先冻结接口与文件归属。

## 3. 安全与工程红线
1. **Worktree / Git 边界**：写改删仅限当前 Worktree 根内；Worktree 管理走 Orca，未经授权禁做破坏性 Git 操作（`reset --hard`、`checkout -- .`、`clean -fd`、`push --force`）。
2. **进程与删除安全**：禁按进程名批量杀进程（须核验 PID 与工作目录归属）；批量删除未入 Git 文件前先 Dry-run 列表并获确认。
3. **密钥与门禁诚信**：禁写入密钥/Token/明文凭据；禁为过检关闭校验或篡改断言。
4. **审批与止损**：需求歧义、引入第三方插件或改动跨 Worktree 已冻结契约前先确认；同一根因排错无新证据进展 2~3 轮即停手汇报。
5. **配置分层与改旧删旧**：跨模块共享配置收口到 `game_config.gd`，单图/局部视觉常量就地收口；替换旧机制时同次删除旧代码、死常量与孤立资产，`.uid` / `.import` 随脚本/贴图同步增删，严禁手改 `.godot/`。
6. **文档单一真相**：未经要求禁在仓库新建过程总结/修复报告类 `.md`。

## 4. Godot / Web 与高频回归清单
- **语言边界**：开发沟通与代码注释用简体中文；游戏内全部面向玩家文案用简洁街机英文（防 HTML5 缺少中文字体）。
- **像素与 Web 规范**：保持 `Nearest`、`#100e1c` 1px 描边与脚底锚点；`GL Compatibility` 下精灵水平镜像须用**负宽 `src_rect` + 正宽目标矩形**；禁仅 `Forward+` 特性；死亡实体即时隐藏并 `queue_free`。
- **高频回归项**：
  - 快捷键/冲刺改动须兼顾中文 IME（保留右键 / `F` 等备选，防吞 `Shift`）；
  - HUD 改动须在 `1280×720` 下核验调色提示牌与 `KO`/血量徽章不重叠；
  - 门锁机制改动须同步清理过期倒计时常量与门洞文案，并实测超时仍锁、达标开门；
  - Agent 负责客观验真（零报错、断言与实图无错位），好玩度与手感由用户 `F5` 拍板。
