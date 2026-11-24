# 作业题目 7：多模块实现输出日历

## 一、题目要求

在作业 6 的基础上：

1. 按逻辑功能拆分成至少 3 个汇编源程序。
2. 在多模块中实现过程调用和宏机制。
3. 比较同一代码段、多个代码段和多个文件之间的 `CALL` 机器码。
4. 单步观察调用和返回前后的 `CS、IP、SP` 及栈内容。

源文件目录：[WORK/CAL7](../../WORK/CAL7/)

## 二、模块划分

```text
WORK/CAL7/
├─ CALMAIN.ASM   主程序、全局年月、程序入口
├─ CALIO.ASM     键盘输入和范围检查
├─ CALCORE.ASM   星期计算、闰年判断、日历输出
└─ CALMAC.INC    DOS 字符串和字符输出宏
```

模块职责：

| 文件 | 代码段 | 主要公开符号 |
| --- | --- | --- |
| `CALMAIN.ASM` | `_TEXT` | `start` |
| `CALIO.ASM` | `_TEXT` | `read_inputs NEAR` |
| `CALCORE.ASM` | `CORE_CODE` | `build_calendar FAR` |
| `CALMAC.INC` | 宏展开到调用处 | `PRINT_STR`、`PUT_CONST` |

`CALMAIN` 和 `CALIO` 虽然位于两个文件中，但都使用 `.model small` 的默认 `_TEXT`，链接器会把它们合并到同一个代码段，因此可以使用近调用。`CALCORE` 明确放进独立的 `CORE_CODE`，所以主模块必须使用远调用。

## 三、PUBLIC 和 EXTRN

定义模块导出符号：

```asm
public read_inputs
public build_calendar
public year_val, month_val
```

使用模块声明外部符号：

```asm
extrn read_inputs:near
extrn build_calendar:far
extrn year_val:word, month_val:word
```

类型必须一致。如果定义为 `FAR`，调用者却声明为 `NEAR`，生成的返回地址长度和返回指令不匹配，会破坏栈和控制流。

## 四、宏与过程的区别

宏文件中的字符串输出宏：

```asm
PRINT_STR macro text_label
    push ax
    push dx
    lea  dx, text_label
    mov  ah, 09h
    int  21h
    pop  dx
    pop  ax
endm
```

| 比较 | 宏 | 过程 |
| --- | --- | --- |
| 处理时间 | 汇编时展开 | 运行时调用 |
| 是否生成 `CALL/RET` | 否 | 是 |
| 返回地址是否入栈 | 否 | 是 |
| 代码体积 | 每用一次复制一份，可能变大 | 只有一份过程体，较省空间 |
| 执行开销 | 没有调用和返回开销 | 有保存返回地址等开销 |
| 参数方式 | 文本替换 | 寄存器、内存或栈 |

MASM 列表文件会在宏展开行前显示展开后的指令，因此可以直接看到宏不是一次运行时函数调用。

## 五、三种 CALL 情况的机器码比较

### 1. 同一文件、同一代码段

`CALIO.ASM` 中 `read_inputs` 调用本文件的 `read_uint`：

```text
000C  E8 0043 R    call read_uint
```

使用 `E8 rel16`，栈中只保存返回 `IP`。

### 2. 不同文件、同一代码段

`CALMAIN.ASM` 调用 `CALIO.ASM` 的 `read_inputs`：

```text
0005  E8 0000 E    call read_inputs
```

仍然是 `E8 rel16`。清单中的 `E` 表示外部符号，链接器最终填写相对位移。是否跨文件不会自动决定调用远近；关键是链接后是否处于同一个代码段。

### 3. 不同文件、不同代码段

`CALMAIN.ASM` 调用 `CALCORE.ASM` 的 `build_calendar`：

```text
000D  9A 0000 ---- E    call build_calendar
```

远调用机器码为 `9A ptr16:16`，目标包含偏移和段值。远过程结尾实际生成：

```text
00DB  CB    ret
```

`CB` 即 `RETF`。

### 4. 带参数清理的返回

```text
01BE  C2 0002    ret 2
```

`print_day_stack` 使用 `C2 imm16`，返回后再丢弃 2 字节栈参数。

## 六、链接后的段布局

实际生成的 `CAL7.MAP`：

```text
Start   Stop    Length  Name       Class
00000H  000B5H 000B6H  _TEXT      CODE
000C0H  002BAH 001FBH  CORE_CODE  CODE
002BCH  003AFH 000F4H  _DATA      DATA
003B0H  005AFH 00200H  STACK      STACK
```

`_TEXT` 和 `CORE_CODE` 确实是两个不同的代码段，而不是只在源代码中换了名称。

## 七、编译与链接

所有文件和目录都使用 DOS 8.3 兼容名称：

```dos
mount d d:\8086
d:
path d:\masm
cd work\cal7

masm calmain.asm;
masm calio.asm;
masm calcore.asm;
link calmain.obj+calio.obj+calcore.obj,cal7.exe,cal7.map;
cal7
```

三个 `.ASM` 文件必须分别汇编成 `.OBJ`，再由链接器解析跨模块符号并组合成一个 EXE。只编译 `CALMAIN.ASM` 不能运行。

## 八、DEBUG 观察 CS、IP、SP

```dos
debug cal7.exe
u
r
t
p
d ss:sp
q
```

建议使用 `2026、11`，并按照以下步骤记录：

### 近调用 `CALL read_inputs`

1. 调用前用 `r` 记录 `CS、IP、SP`。
2. 用 `t` 执行机器码 `E8`。
3. `CS` 保持不变，`IP` 变为 `read_inputs` 的偏移。
4. `SP` 减 2，`SS:SP` 指向返回 IP。
5. 近返回 `C3` 只弹出 IP，`SP` 恢复。

### 远调用 `CALL build_calendar`

1. 调用前再次记录 `CS、IP、SP`。
2. 用 `t` 执行机器码 `9A`。
3. `CS` 由 `_TEXT` 切换为 `CORE_CODE`，`IP` 指向 `0000`。
4. `SP` 减 4；栈顶保存返回 IP，其后保存返回 CS。
5. 在 `CB` 前用 `d ss:sp` 检查两个字。
6. 执行 `CB` 后，IP 和 CS 依次恢复，SP 增加 4。

宏展开处没有 `CALL`，所以不会因为宏本身压入返回地址；只有宏内部显式写出的 `PUSH AX/PUSH DX` 会暂时改变 SP，并在宏结束前恢复。

## 九、实际调试记录

| 项目 | 结果 |
| --- | --- |
| `CALMAIN.ASM` | `0 Warning Errors / 0 Severe Errors` |
| `CALIO.ASM` | `0 Warning Errors / 0 Severe Errors` |
| `CALCORE.ASM` | `0 Warning Errors / 0 Severe Errors` |
| 三模块链接 | 成功，无链接错误 |
| 输入 `2026,11` | 日历正确 |
| 与作业 6 输出逐字比较 | 完全一致 |
| `_TEXT` 跨文件调用 | 确认为 `E8 rel16` |
| `_TEXT` 到 `CORE_CODE` | 确认为 `9A ptr16:16` |
| 远过程返回 | 确认为 `CB` |

## 十、学习心得

多模块并不是简单地把一个大文件剪成几个小文件。真正需要设计的是哪些符号应该公开、过程属于哪个代码段、调用者应把外部过程声明为 `NEAR` 还是 `FAR`，以及数据段是否由各模块共享。

这次清单和 MAP 文件最能说明问题：两个过程即使来自不同源文件，只要链接到同一 `_TEXT` 段，仍然可以使用 `E8` 近调用；反过来，即使逻辑关系很近，只要位于不同代码段，就必须用 `9A` 远调用。源文件边界与运行时段边界不是同一个概念。

宏适合短小且频繁使用的固定指令序列，过程适合较长、需要复用的逻辑。盲目把大段功能写成宏会造成代码膨胀，而所有小操作都写成过程又会增加调用开销。应根据代码长度、调用频率和是否需要独立接口进行选择。
