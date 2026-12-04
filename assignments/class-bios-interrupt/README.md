# 课堂作业：BIOS 中断调用

## 一、基本要求

1. 使用 BIOS 键盘中断 `INT 16H` 获取按键信息。
2. 使用 BIOS 显示中断 `INT 10H` 显示对应字符。
3. 用户按下左 Shift 或右 Shift 后结束程序。
4. 了解 DOS `INT 21H` 与 BIOS 中断的关系。
5. 本程序不允许使用 `INT 21H`。

源程序：[BIOSKEY.ASM](../../WORK/BIOSKEY.ASM)

## 二、INT 16H 键盘功能

程序使用三个 BIOS 键盘功能：

| AH | 功能 | 返回值/标志 |
| ---: | --- | --- |
| `00H` | 读取并移除一个按键 | `AL=ASCII`，`AH=扫描码` |
| `01H` | 检查按键缓冲区 | `ZF=1` 表示没有按键 |
| `02H` | 读取键盘移位状态 | `AL` 中返回 Shift/Ctrl/Alt 等状态位 |

关键代码：

```asm
mov ah, 02h
int 16h
test al, 00000011b
jnz shift_pressed
```

键盘状态字节中：

- bit 0：右 Shift 按下。
- bit 1：左 Shift 按下。

不能只使用 `INT 16H/AH=00H` 等待 Shift，因为 Shift 是修饰键，单独按下通常不会作为普通字符进入 BIOS 键盘缓冲区。必须主动读取移位状态。

## 三、INT 10H 显示字符

程序使用 BIOS 电传打字功能：

```asm
mov ah, 0eh
mov bh, 0
mov bl, 07h
int 10h
```

- `AL`：需要显示的字符。
- `BH`：显示页号。
- `BL`：图形模式颜色；文本模式下通常不使用。

按下 Enter 时，程序分别输出 `0DH` 和 `0AH`，完成回车换行。

## 四、程序主循环

```text
读取 Shift 状态
    ├─ Shift 已按下：显示结束信息并退出
    └─ 未按下：检查按键缓冲区
          ├─ 无按键：继续轮询
          └─ 有按键：读取并通过 INT 10H 显示
```

检查缓冲区使用 `AH=01H`，因此没有按键时不会阻塞在读键中，程序仍能持续检查 Shift 状态。

## 五、为什么程序没有使用 INT 21H

DOS 的 `INT 21H` 提供文件、进程、内存、标准输入输出等操作系统服务。DOS 的许多底层功能最终会通过 BIOS 或设备驱动访问硬件。

BIOS 中断提供更接近硬件的基本服务，例如键盘、显示、磁盘和时钟。它不提供 DOS 文件系统等高级抽象。

本程序：

- 键盘只使用 `INT 16H`。
- 显示只使用 `INT 10H`。
- 退出时也没有使用常见的 `INT 21H/AH=4CH`。

由于 EXE 启动时 `ES` 指向 PSP，程序保存 PSP 段，最后使用远返回转移到 `PSP:0000`。该位置是 DOS 提供的 `INT 20H` 终止入口：

```asm
mov ax, psp_segment
push ax
xor ax, ax
push ax
retf
```

这满足“不使用 21H 中断”的要求。生成的 MASM 列表文件中不存在 `CD 21` 机器码。

## 六、编译和运行

```dos
mount d d:\8086
d:
path d:\masm
cd work
masm bioskey.asm;
link bioskey.obj;
bioskey
```

输入普通字符会在屏幕上回显。按下左 Shift 或右 Shift，程序显示结束信息并退出。

## 七、DEBUG 调试方法

```dos
debug bioskey.exe
u
r
t
p
q
```

调试重点：

1. 找到 `CD 16`，确认其前面的 `AH` 分别为 `02H、01H、00H`。
2. 在 `AH=02H` 调用后查看 `AL`；按下右 Shift 时 bit 0 为 1，左 Shift 时 bit 1 为 1。
3. 查看 `TEST AL,03H` 如何同时检测两个 Shift 位。
4. 找到 `CD 10`，确认 `AH=0EH`、`AL` 为待显示字符。
5. 检查程序中没有 `CD 21`。
6. 退出处的 `RETF` 会把栈中的 PSP 段装入 `CS`、把 0 装入 `IP`。

## 八、实际测试记录

```text
MASM 5.0: 0 Warning Errors
MASM 5.0: 0 Severe Errors
LINK: successful
BIOSKEY.LST: no CD 21 machine code
```

交互程序的 BIOS 屏幕输出无法通过 DOS 的 `>` 重定向捕获。自动测试使用一个不提交的辅助程序，把 BIOS 数据区 `0040:0017` 的左右 Shift 位设为 1，然后启动 `BIOSKEY.EXE`。程序检测到 Shift、执行退出路径，DOSBox 正常以代码 0 结束。

实际清单中的关键机器码：

```text
B4 02 / CD 16    读取 Shift 状态
A8 03            TEST AL,03H
B4 01 / CD 16    检查按键
B4 00 / CD 16    读取按键
B4 0E / CD 10    BIOS 电传显示
CB               RETF 到 PSP:0000
```

## 九、学习心得

这次作业让我认识到，读取键盘并不只是“等一个字符”。普通按键、扩展键和 Shift 等修饰键在 BIOS 中采用不同的表示方式。若只会调用阻塞式读键，就无法可靠检测单独按下的 Shift。

我也理解了 DOS 中断与 BIOS 中断的层次关系。`INT 21H` 更接近操作系统接口，`INT 16H/10H` 更接近设备服务。脱离 DOS 标准输入输出后，连程序退出方式都需要重新考虑，这使我对 PSP、段地址和远转移有了更具体的认识。
