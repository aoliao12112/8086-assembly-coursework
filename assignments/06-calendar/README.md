# 作业题目 6：输出日历

## 一、题目要求

输入年份 `1900～2099` 和月份 `1～12`，输出对应月份的日历。程序还需要：

1. 从键盘读取年月。
2. 尽量把功能封装为过程，并在过程中使用寄存器。
3. 分别尝试寄存器、数据段和栈传递参数，比较优缺点。
4. 至少使用两个代码段。
5. 理解条件短跳转超出 `-128～+127` 字节后的处理方式。
6. 区分短跳转、近跳转和远跳转。
7. 编写 C 版本并查看反汇编。

相关文件：

- [8086 汇编源程序 CALEND6.ASM](../../WORK/CALEND6.ASM)
- [C 语言版本 calendar.c](../../WORK/CalendarC/calendar.c)
- [汇编运行记录](../../results/calendar6.txt)
- [C 语言运行记录](../../results/calendar-c.txt)

## 二、日历算法

程序以 `1900-01-01` 是星期一为基准，用 `0～6` 表示星期日到星期六。

从 1900 年累计到目标年份前一年：

- 平年有 365 天，星期向后移动 `365 mod 7 = 1` 天。
- 闰年有 366 天，星期向后移动 `366 mod 7 = 2` 天。

然后累加目标年份中、目标月份之前各月的天数，最终对 7 取余即可得到该月第一天的星期。

闰年判断规则：

```text
能被 400 整除：闰年
否则能被 100 整除：平年
否则能被 4 整除：闰年
否则：平年
```

因此 2000 年是闰年，1900 年不是闰年。

## 三、两个代码段与过程调用

源程序显式定义两个代码段：

```asm
UTILSEG segment para public 'CODE'
    display_calendar proc far
    ...
    ret
    display_calendar endp
UTILSEG ends

MAINSEG segment para public 'CODE'
    ...
    call far ptr display_calendar
MAINSEG ends
```

`MAINSEG` 负责输入和范围检查，`UTILSEG` 负责星期计算、闰年判断和日历输出。跨段调用必须同时改变 `CS:IP`，所以 `display_calendar` 声明为 `FAR`。

实际 MASM 清单显示：

```text
003C  9A 0000 ---- R    call far ptr display_calendar
0099  CB               ret
```

`9A` 后面封装目标的偏移和段地址；`CB` 是远返回 `RETF`。远调用在栈中保存 `CS` 和 `IP`，共 4 字节，返回时按相反顺序恢复。

## 四、三种参数传递方式

### 1. 寄存器传参

```asm
mov ax, year_val
mov bx, month_val
call get_days       ; AX=year，BX=month，返回 AL=天数
```

优点是速度快、指令少；缺点是参数数量受寄存器数量限制，调用者和被调用者必须事先约定寄存器用途。

### 2. 数据段传参

`calc_first_weekday` 和 `print_month_name` 直接读取：

```asm
year_val  dw ?
month_val dw ?
```

优点是多个过程都能方便访问；缺点是过程依赖全局状态，可重入性和复用性较差。

### 3. 栈传参

```asm
xor ax, ax
mov al, current_day
push ax
call print_day_stack
```

子过程通过建立栈帧读取参数：

```asm
push bp
mov  bp, sp
mov  ax, [bp+4]
...
pop  bp
ret  2
```

优点是参数数量灵活，适合递归和通用过程；缺点是指令较多，必须严格维护栈平衡。本程序由被调用者用 `RET 2` 清理一个字参数。

## 五、短跳转、近跳转和远跳转

| 类型 | 典型机器码 | 范围/效果 |
| --- | --- | --- |
| 条件短跳转 | `7x rel8` | 同一代码段，位移 `-128～+127` |
| 无条件短跳转 | `EB rel8` | 同一代码段，8 位位移 |
| 近跳转 | `E9 rel16` | `CS` 不变，修改 `IP`，16 位位移 |
| 近调用 | `E8 rel16` | 栈中保存 `IP`，`CS` 不变 |
| 远调用 | `9A ptr16:16` | 栈中保存 `CS、IP`，两者都改变 |

8086 的条件跳转只有 8 位位移。如果错误处理代码距离过远，不能直接写一个超范围的 `JC/JB/JA`。本程序使用“短条件跳转 + 近跳转桥接”：

```asm
call read_uint
jnc year_syntax_ok
input_bad_jump:
    jmp near ptr invalid_input
```

实际清单：

```text
0010  73 03       jnc year_syntax_ok
0012  E9 0095 R   jmp near ptr invalid_input
```

其中 `73` 是短条件跳转，`E9` 是真正的近跳转。不要误以为写了 `NEAR PTR` 就一定产生 `E9`；如果目标很近，MASM 可能优化成 `EB`。本次调试时就遇到了这种情况，后来把错误处理块放到 128 字节以外，才在清单中得到真实的 `E9`。

## 六、编译和运行

文件名使用 `CALEND6.ASM`，是因为 MASM 5.0/DOS 使用 8.3 文件名规则，主文件名不能超过 8 个字符。

```dos
mount d d:\8086
d:
path d:\masm
cd work
masm calend6.asm;
link calend6.obj;
calend6
```

示例输出：

```text
2026 November
Su  Mo  Tu  We  Th  Fr  Sa
   1   2   3   4   5   6   7
   8   9  10  11  12  13  14
  15  16  17  18  19  20  21
  22  23  24  25  26  27  28
  29  30
```

## 七、DEBUG 调试过程

```dos
debug calend6.exe
u
r
t
p
d ss:sp
q
```

建议重点观察：

1. 在普通近调用前记录 `CS、IP、SP`。执行后 `CS` 不变，`SP` 减 2。
2. 在 `CALL FAR` 前记录寄存器。执行后 `CS` 变为 `UTILSEG`，`IP` 变为过程入口，`SP` 减 4。
3. 到 `RETF` 前查看栈顶，栈中依次保存返回 `IP` 和 `CS`。
4. 执行 `RETF` 后，原来的 `CS:IP` 恢复，`SP` 增加 4。
5. 在 `print_day_stack` 中用 `d ss:sp` 查看参数、返回地址和旧 `BP`。
6. 执行 `RET 2` 后确认返回地址和一个字参数都已被清除。

## 八、实际测试与调试记录

| 输入 | 检查点 | 结果 |
| --- | --- | --- |
| `2026, 11` | 11 月 1 日是星期日，30 天 | 通过 |
| `2000, 2` | 世纪闰年，29 天 | 通过 |
| `1900, 2` | 能被 100 整除但不能被 400 整除，28 天 | 通过 |
| `2100, 1` | 超出允许范围 | 正确拒绝 |
| MASM 5.0 | 编译诊断 | `0 Warning Errors / 0 Severe Errors` |

首次编译使用了 `CALENDAR6.ASM`，DOSBox 报告无法打开文件。原因是文件主名有 9 个字符，违反 8.3 规则。改成 `CALEND6.ASM` 后正常编译。这说明在老工具链中，文件名本身也是兼容性的一部分。

## 九、C 语言版本与实际反汇编

C 程序使用 `is_leap`、`days_in_month`、`first_weekday` 和 `print_calendar` 四个函数。Visual Studio Win32/x86 Debug 实际反汇编中的关键调用为：

```asm
mov  eax, DWORD PTR _month$[ebp]
push eax
mov  ecx, DWORD PTR _year$[ebp]
push ecx
call _first_weekday
add  esp, 8
mov  DWORD PTR _column$[ebp], eax

mov  edx, DWORD PTR _month$[ebp]
push edx
mov  eax, DWORD PTR _year$[ebp]
push eax
call _days_in_month
add  esp, 8
```

- 参数按从右向左的顺序压栈。
- `CALL` 把返回地址压栈。
- 返回值通过 `EAX` 返回。
- `add esp,8` 由调用者清理两个 4 字节参数。
- 这是 32 位 x86 代码，不是 16 位 8086，但参数、返回地址和栈平衡的思想一致。

## 十、学习心得

本次作业让我把“过程”从简单的代码复用提升到了接口设计层面。同一个参数可以通过寄存器、数据段或栈传递，但三者在效率、可读性和可重入性上各有取舍。栈传参最通用，却也最容易因为偏移或清理错误破坏程序。

我还理解了短、近、远并不只是源代码写法差异，它们对应不同的机器码、跳转范围和栈行为。特别是条件跳转超范围时，不能强行让 8086 生成不存在的长条件跳转，而要用短条件分支配合 `E9` 近跳转解决。
