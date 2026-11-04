# Echoes of Continuance — 垂直切片试玩

Godot 4.7.2 / GDScript。默认场景是外层实验区的 8 个房间垂直切片（`slice/vertical_slice.tscn`），关卡设计见 [vertical-slice-outer-core.md](../design/levels/vertical-slice-outer-core.md)。

## 怎么开始玩

- **最简单：** 双击仓库根目录的 `启动试玩.cmd`。
- **从某个房间开始：** 在命令行运行 `启动试玩.cmd r3`。可选 `r1`～`r8`，会跳过开场。
- **用编辑器：** 用 Godot 4.7.2 打开 `game/project.godot`，按 F5。

启动器按下面的顺序找 Godot：

1. 环境变量 `GODOT`；
2. 仓库里的便携版 `output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64.exe`；
3. 系统 PATH 里的 `godot`。

便携版不在 Git 里，刚克隆的仓库需要从 [Godot 4.7.2 发布页](https://github.com/godotengine/godot/releases/tag/4.7.2-stable) 下载 `Godot_v4.7.2-stable_win64.exe.zip`，解压到 `output/tools/godot-4.7.2/`。第一次运行会先在后台导入素材，大约需要一两分钟。

截图证据存在 Git LFS 里，克隆前请先装好 [Git LFS](https://git-lfs.com/)。

## 操作

| 按键 | 动作 |
|---|---|
| A / D 或 ← / → | 跑动 |
| 空格 | 跳跃（空中再按一次是二段跳） |
| J | 攻击：地面三段连击；空中是空中斩 |
| 空中 ↓ / S + J | 下劈 |
| L | 脉冲：自动瞄准，共 3 发，会慢慢回充 |
| Shift | 滑铲（有无敌时间，但会停在敌人身前） |
| K | 推开；被猎犬扑倒压住时按 K 挣脱 |
| Q | 切换现实层 / 回忆层 |
| E | 交互 |
| Esc | 暂停 |
| F9 | 切换像素显示模式 |

## 房间

| 房间 | 内容 |
|---|---|
| R1 | 苏醒舱 |
| R2 | 猎犬伏击（C1，含 Scout） |
| R3 | 第一个切层开关 |
| R4 | 坍塌转运区 |
| R5 | 换班谜题 |
| R6 | 来电后的战斗（C2，含 Gun）和 Bulwark（C3） |
| R7 | 压力桥（含 Arc） |
| R8 | 瞭望台 |

## 规则提示

- 敌人都是实体：可以从头顶跳过去，但不能站在敌人头上；滑铲也穿不过去。
- 没被打倒的敌人在本房间里会一直追击。Elias 切到回忆层后，敌人会守在他消失的位置。
- Bulwark 正面免疫，只能打它背后的散热口。可以跳过它、用平台绕到它背后，或者切层绕过去。

## 谜题通关说明

- **R5 换班面板：** 进入记忆层观察职员依次操作 A、C、主拉杆；终端可重播。回现实层按 A → C → 主拉杆，等亮点沿线路走到服务门后通电。按错会标出跳闸的断路器，已闭合的开关逐个退回，复位期间等待即可。
- **R7 压力桥：** 在 F1 现实层开电源，切记忆层走西楼梯上 F2 西，再切回现实层。把分流开关拨向桥，等桥升到顶，插入桥头锁销，再拨向门。过桥到 F2 东后才会唤醒 Arc；战斗后切记忆层走东楼梯上 F3，切回现实层过门，无需折返。
- **R7 保护和重试：** 未插销不能把桥的供电切到门；已锁的桥断电仍保持，门断电关闭、恢复供电再打开。重生保留电源、分流和锁销进度，F2 西有检查点。记忆层 F1 终端可以重播工程师流程。

## 已知问题

还没修的问题先挂着，清单见 [known-issues-2026-11-02.md](../production/qa/known-issues-2026-11-02.md)。

## 测试

全部测试都可以在后台跑，不会开窗口，例如：

```bash
godot --headless --path game -s res://tests/vertical_slice_checks.gd
```

截图脚本是 `tests/capture_*.gd`，运行时会开窗口，拍完自动关闭。截图存到 `production/qa/evidence/`。

## 旧版本

v0.28 的开场原型（治疗区、长廊、实验区、楼梯、压力桥）还在 `opening/` 里，它的测试是 `tests/` 里不带 `slice` 的那些套件。
