# Verilog Password Unlocker

本项目用于实现和验证一个基于 Verilog-2001 的数字密码锁模块。模块支持 6～8 位十进制密码、密码设置、密码验证、退格、清空、输入溢出检查，以及单周期 `error`/`unlock` 事件输出。复位后的默认密码为 `000000`。

详细的接口行为、边界条件和测试计划见 [`docs/design_spec.md`](docs/design_spec.md)。

## 目录结构

```text
password_unlocker/
├── docs/               设计规格文档
├── rtl/                RTL 源码目录（目标文件：unlocker.v）
├── tb/                 仿真测试平台目录（目标文件：tb_unlocker.v）
├── sim/                仿真构建产物目录
├── wave/               波形输出目录
├── Makefile            预期的仿真/清理入口
└── README.md           项目简介与使用说明
```

当前仓库是待完善的工程骨架；RTL 和 testbench 尚未在本次文档阶段实现。目录中名为 `Makefile`、`rtl/unlocker.v` 和 `tb/tb_unlocker.v` 的占位项当前为目录，后续实现阶段需先整理为对应文件。

## 预期功能

- `mode=0`：设置新密码，只有 6～8 位输入可在 Enter 时生效。
- `mode=1`：输入内容及长度与保存密码完全一致时，Enter 产生一个周期 `unlock`。
- 支持数字键 0～9、Enter（10）、Backspace（11）和 Clear（12）。
- 超过 8 位、设置长度非法、解锁不匹配或输入非法键码时产生一个周期 `error`。
- Enter 后及模式变化时清空未确认输入。
- `key_valid` 的一次连续高电平只接收一次按键。
- `reset_` 异步低有效，并恢复默认密码 `000000`。

## 仿真方法

完成 RTL、testbench 和 Makefile 后，预期可在工程根目录运行：

```sh
make
```

若 Makefile 将目标拆分，可约定使用：

```sh
make lint
make sim
make wave
make clean
```

直接使用 Verilator 时，可采用与最终 testbench 类型匹配的命令。例如纯 Verilog testbench 可使用：

```sh
verilator --binary --timing --trace \
  --top-module tb_unlocker \
  rtl/unlocker.v tb/tb_unlocker.v
./obj_dir/Vtb_unlocker
```

具体命令以之后落地的 Makefile 和测试平台为准。实现必须遵循 Verilog-2001 约束，并通过 Verilator 编译及规格文档中的边界测试。
