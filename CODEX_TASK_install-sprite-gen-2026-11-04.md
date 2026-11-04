# 安装 sprite-gen（2026-11-04）

> **给 Codex：** 主程同意在本机安装。只做安装和验证，不生成图片，不改仓库里的任何已跟踪文件，不提交。

1. 克隆到 `output/tools/sprite-gen`（与 Godot 便携版同目录，已被 git 忽略）：`git clone --depth 1 https://github.com/aldegad/sprite-gen output/tools/sprite-gen`
2. 运行前先读 `pyproject.toml` 和安装相关脚本，确认没有联网下载二进制、改系统设置或读取凭据的步骤。发现可疑内容就停下汇报，不要安装。
3. 在该目录建 venv 并 `pip install -e .`。README 要求 CPython 3.11+。
4. 验证并把结果写进 `.scratch/sprite-gen-install.txt`：
   - `.venv/Scripts/sprite-gen --help` 列出的命令；
   - `from sprite_gen.effects.breathe import bake_breathe_sequence` 能否导入；
   - `from sprite_gen.gen import generate_image`、`from sprite_gen.frames.extract import remove_chroma_background_ycbcr, extract_component_images`、`from sprite_gen.spec.runio import load_request`、`from sprite_gen.spec.layout import raw_rel`、`from sprite_gen.effects import interpolate` 分别能否导入；
   - 仓库的提交号和版本号。

如果沙箱不允许联网或写入，停下说明具体报错，不要绕过沙箱。用中文汇报结果。
