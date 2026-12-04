# 作业 8：工资计算（王爽教材课程设计 1）

## 一、题目要求

给定 1975～1995 年共 21 年的数据：

- 年份：21 个 4 字节字符串。
- 公司总收入：21 个 `DWORD`。
- 雇员人数：21 个 `WORD`。

程序需要：

1. 把三组原始数据写入 `TABLESEG` 中的 21 条记录。
2. 计算每年人均收入：`总收入 / 雇员人数`，只保留整数部分。
3. 把人均收入写回对应记录。
4. 从 `TABLESEG` 读取并打印完整表格。
5. 使用多个源程序，正确声明模块间引用。
6. 正确处理数据类型和除法溢出。

相关文件：

- [主程序和原始数据 SALMAIN.ASM](../../WORK/SAL8/SALMAIN.ASM)
- [表格构造与计算 SALCALC.ASM](../../WORK/SAL8/SALCALC.ASM)
- [表格输出 SALPRINT.ASM](../../WORK/SAL8/SALPRINT.ASM)
- [C 语言参考程序 salary.c](../../WORK/SalaryC/salary.c)
- [汇编运行结果](../../results/salary8.txt)
- [C 语言对照结果](../../results/salary-c.txt)

## 二、多模块结构

```text
WORK/SAL8/
├─ SALMAIN.ASM    定义原始数据、TABLESEG、程序入口
├─ SALCALC.ASM    复制数据并计算人均收入
└─ SALPRINT.ASM   输出表格和 32 位十进制数
```

模块之间通过 `PUBLIC` 和 `EXTRN` 连接。例如：

```asm
; 定义模块
public years, incomes, employees, table_data

; 使用模块
extrn years:byte, incomes:dword, employees:word
extrn table_data:byte
```

过程也必须声明类型：

```asm
extrn build_table:near
extrn print_table:near
```

三个模块都使用默认 `_TEXT` 代码段，链接后处在同一代码段，因此使用近调用。

## 三、TABLE 记录布局

每条记录固定为 16 字节：

| 记录内偏移 | 长度 | 内容 |
| ---: | ---: | --- |
| `00H` | 4 | 年份 ASCII 字符，例如 `1975` |
| `04H` | 1 | 空格 |
| `05H` | 4 | 总收入 `DWORD`，小端存放 |
| `09H` | 1 | 空格 |
| `0AH` | 2 | 雇员人数 `WORD` |
| `0CH` | 1 | 空格 |
| `0DH` | 2 | 人均收入 `WORD` |
| `0FH` | 1 | 空格 |

初始化代码：

```asm
TABLESEG segment para public 'DATA'
    table_data db 21 dup('year summ ne ?? ')
TABLESEG ends
```

每条记录 `10H` 字节，因此第 `i` 条记录的地址为：

```text
table_data + i × 10H
```

第 21 条记录（1995 年）从 `table_data+140H` 开始。21 条记录总大小为：

```text
21 × 16 = 336 = 150H 字节
```

实际链接 MAP 中 `TABLESEG` 的长度正是 `0150H`。

## 四、为什么收入必须使用 DWORD

最大收入是：

```text
5937000 > 65535
```

一个 16 位 `WORD` 无法保存。因此读取收入时必须同时读取高、低两个字：

```asm
mov ax, word ptr incomes[bx]      ; 低 16 位
mov dx, word ptr incomes[bx+2]    ; 高 16 位
```

8086 使用小端序，低字位于低地址。完整 32 位收入表示为 `DX:AX`，其中 `DX` 是高 16 位，`AX` 是低 16 位。

如果只加载 `AX` 或在除法前错误地执行 `XOR DX,DX`，1975 年等小数据可能看似正确，但后期年份会得到错误结果。

## 五、DWORD 除以 WORD

计算代码：

```asm
mov ax, word ptr incomes[bx]
mov dx, word ptr incomes[bx+2]
mov bx, word ptr ds:employees[bp]
div bx                         ; DX:AX / BX
mov word ptr es:[di+13], ax
```

对于 `DIV r/m16`：

- 被除数：`DX:AX`，32 位。
- 除数：16 位寄存器或内存。
- 商：`AX`。
- 余数：`DX`。

触发除法错误中断的两种常见情况：

1. 除数为 0。
2. 商大于 `FFFFH`，无法放入 `AX`。

本题所有雇员人数都非零，最大人均收入只有 333，因此商可以安全放进 `AX`。

实际 MASM 清单：

```text
002F  8B 87 .... E       mov ax, word ptr incomes[bx]
0033  8B 97 0002 E       mov dx, word ptr incomes[bx+2]
004C  F7 F3              div bx
004E  26:89 45 0D        mov word ptr es:[di+13], ax
```

## 六、32 位十进制输出

收入不能直接使用只支持 16 位的十进制输出过程。`SALPRINT.ASM` 实现了 `print_u32`，输入为 `DX:AX`。

每轮除以 10 时，先除高字，再把高字除法的余数与低字组合：

```text
0:high / 10        -> quotient_high, remainder_high
remainder_high:low / 10 -> quotient_low, decimal_digit
```

得到的十进制余数依次压栈，最后逆序弹出输出。这避免了直接执行一次 32 位除法时商无法放进 16 位寄存器的问题。

## 七、编译、链接和运行

```dos
mount d d:\8086
d:
path d:\masm
cd work\sal8

masm salmain.asm;
masm salcalc.asm;
masm salprint.asm;
link salmain.obj+salcalc.obj+salprint.obj,sal8.exe,sal8.map;
sal8
```

每个源程序必须先单独生成 `.OBJ`，然后统一链接。只汇编 `SALMAIN.ASM` 会因为缺少外部过程而无法生成完整程序。

## 八、DEBUG 调试过程

```dos
debug sal8.exe
u
r
t
p
d es:0
d es:140
q
```

建议观察步骤：

1. 单步执行初始化，确认 `DS` 指向原始数据段，`ES` 指向 `TABLESEG`。
2. 在 `CALL build_table` 前记录 `DS、ES、SP`。
3. 进入第一轮循环，观察年份 `1975` 被写入 `ES:0000～0003`。
4. 查看 `ES:0005～0008`，收入 16 应按小端形式保存为 `10 00 00 00`。
5. 查看 `ES:000A～000B`，雇员人数 3 保存为 `03 00`。
6. 在 `DIV BX` 前查看 `DX:AX=0000:0010`、`BX=0003`。
7. 单步执行后应得到 `AX=0005`、`DX=0001`。
8. 查看 `ES:000D～000E`，人均收入保存为 `05 00`。
9. 运行完构造过程后，用 `d es:140` 查看最后一条 1995 年记录。
10. 使用 `p` 越过字符输出中断，避免陷入大量重复单步。

## 九、实际测试记录

三个模块分别汇编结果：

```text
SALMAIN.ASM:  0 Warning Errors, 0 Severe Errors
SALCALC.ASM:  0 Warning Errors, 0 Severe Errors
SALPRINT.ASM: 0 Warning Errors, 0 Severe Errors
```

链接成功，打印 21 行。汇编结果与独立 C 程序逐行比较，年份、收入、雇员数和人均收入全部一致。

关键结果：

| 年份 | 收入 | 雇员 | 人均收入 |
| ---: | ---: | ---: | ---: |
| 1975 | 16 | 3 | 5 |
| 1980 | 8000 | 38 | 210 |
| 1990 | 1183000 | 5635 | 209 |
| 1992 | 2759000 | 11542 | 239 |
| 1995 | 5937000 | 17800 | 333 |

`2759000 / 11542 = 239`，因为 `11542×239=2758538`，仍不超过收入；整数除法余数被舍弃。

## 十、C 语言参考与反汇编

C 版本用结构体表示每一行：

```c
typedef struct SalaryRecord
{
    char year[5];
    uint32_t income;
    uint16_t employees;
    uint16_t average;
} SalaryRecord;
```

Visual Studio Win32/x86 Debug 生成的关键反汇编：

```asm
movzx ecx, WORD PTR employees[eax*2]
mov   eax, DWORD PTR incomes[edx*4]
xor   edx, edx
div   ecx
mov   WORD PTR table[...+14], ax
```

- `MOVZX` 把 16 位无符号雇员人数扩展到 32 位。
- 32 位被除数位于 `EDX:EAX`，所以先清零 `EDX`。
- `DIV ECX` 的商返回 `EAX`，低 16 位写入结构体的 `average`。
- C 的结构体由编译器决定对齐，实际大小为 16 字节，但字段偏移与教材的手工 TABLE 记录并不完全相同。

## 十一、学习心得

本次作业最重要的不是循环，而是数据宽度。若忽略 `WORD` 与 `DWORD` 的差异，程序可能在前几年数据上表现正常，却在大收入出现后悄悄产生错误。汇编语言不会自动扩展数据类型，读取高字、处理小端顺序和准备除法被除数都必须由程序员明确完成。

我还理解了数据结构并不一定需要高级语言的 `struct`。只要固定记录长度和字段偏移，汇编也能建立结构化表格；代价是必须人工保证每个偏移、长度和段寄存器都正确。多模块实现则要求数据定义与外部声明严格一致，否则即使能链接，也可能按错误宽度访问内存。
