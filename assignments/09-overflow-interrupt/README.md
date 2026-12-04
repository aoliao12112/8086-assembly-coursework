# 作业题目 9：重写溢出中断服务程序

## 一、作业要求

1. 理解标志寄存器，特别是 `CF` 和 `OF`。
2. 理解实模式中断号与中断向量表的关系。
3. 掌握重写中断服务程序的基本流程。
4. 分析除零中断和溢出中断在硬件、操作系统、语言层的处理。
5. 使用 C 内联汇编解决溢出报错。
6. 不使用 `JO/JNO` 进行判断。
7. 重写 `INTO` 对应的 4 号中断服务程序。

相关文件：

- [MASM 程序 OVF9.ASM](../../WORK/OVF9/OVF9.ASM)
- [Turbo C 16 位 DOS 参考程序 OVF9.C](../../WORK/OVF9/OVF9.C)
- [实际运行记录](../../results/overflow-int4.txt)

## 二、CF 与 OF

同一条加法指令会同时根据结果设置多个标志：

- `CF`：无符号运算产生最高位进位或借位。
- `OF`：有符号运算结果超出可表示范围。

例如 8 位加法：

```asm
mov al, 7fh       ; +127
add al, 1         ; 得到 80H，即有符号 -128
```

无符号角度：`127+1=128`，没有超出 `0～255`，所以 `CF=0`。

有符号角度：`+127+1` 超出 `-128～+127`，所以 `OF=1`。

程序下一条直接执行：

```asm
into
```

`INTO` 的机器码是 `CE`。当 `OF=1` 时触发 `INT 4`；`OF=0` 时等价于空操作。整个判断由 `INTO` 指令完成，没有使用 `JO` 或 `JNO`。

## 三、中断向量表

实模式中断向量表位于物理地址 `00000H～003FFH`。每个向量占 4 字节：

```text
低地址两个字节：ISR 偏移 IP
高地址两个字节：ISR 段地址 CS
```

中断 `n` 的向量地址为：

```text
0000:(n × 4)
```

因此 INT 4 位于：

```text
0000:0010 ～ 0000:0013
```

## 四、安装、触发和恢复流程

```text
读取旧 INT 4 向量
        ↓
保存旧 CS:IP
        ↓
安装新 ISR 的 CS:IP
        ↓
制造 OF=1 并执行 INTO
        ↓
ISR 保存现场、处理、IRET
        ↓
恢复旧 INT 4 向量
        ↓
退出程序
```

程序使用 DOS 向量服务：

```asm
mov ax, 3504h
int 21h              ; 获取 INT 4，返回 ES:BX

mov ax, 2504h
int 21h              ; 设置 INT 4，新入口必须位于 DS:DX
```

### 关键的段地址问题

ISR 位于代码段，而正常情况下 `DS` 指向数据段。安装向量前必须临时令 `DS=CS`：

```asm
push ds
push cs
pop  ds
lea  dx, overflow_isr
mov  ax, 2504h
int  21h
pop  ds
```

首次运行时遗漏了这一步，向量被错误安装成“数据段:ISR偏移”，`INTO` 后跳进错误内存。修正后 ISR 正常执行。这是编译器无法发现、只能通过运行调试定位的实模式段地址错误。

## 五、中断进入和 IRET

当 `INTO` 触发中断时，处理器自动：

1. 把 `FLAGS` 压栈。
2. 清除 `IF` 和 `TF`。
3. 把返回 `CS` 压栈。
4. 把返回 `IP` 压栈。
5. 从 `0000:0010` 读取新的 `IP` 和 `CS`。

因此 ISR 入口处的栈顶依次是返回 IP、返回 CS、旧 FLAGS。

ISR 自己还必须保存会改变的寄存器：

```asm
overflow_isr proc far
    push ax
    push bx
    push ds
    push si
    ...
    pop si
    pop ds
    pop bx
    pop ax
    iret
overflow_isr endp
```

`IRET` 的机器码为 `CF`，它依次恢复 `IP、CS、FLAGS`。普通 `RET/RETF` 不会恢复 FLAGS，因此不能代替 `IRET`。

## 六、为什么 ISR 使用 BIOS 输出

ISR 内部使用 `INT 10H/AH=0EH` 输出提示，而没有调用复杂的 DOS 标准输出函数。DOS 服务通常不可重入：如果中断发生在 DOS 正在处理另一个 `INT 21H` 的过程中，再次进入 DOS 可能破坏内部状态。

本程序是在自己主动执行 `INTO` 时触发，风险已经很低，但使用 BIOS 输出仍更符合中断服务程序的基本原则。

## 七、编译和运行

```dos
mount d d:\8086
d:
path d:\masm
cd work\ovf9
masm ovf9.asm;
link ovf9.obj;
ovf9
```

预期显示：

```text
INT 4 handler: signed overflow detected!
Handler invoked and old INT 4 vector restored.
```

恢复旧向量非常重要。若程序退出后仍把 INT 4 指向自身代码，DOS 随后再次触发 INT 4 时可能跳到已经释放或被覆盖的内存。

## 八、DEBUG 调试方法

```dos
debug ovf9.exe
u
r
t
d 0:10 0:13
d ss:sp
q
```

推荐步骤：

1. 程序开始前用 `d 0:10 0:13` 记录旧 INT 4 向量。
2. 执行设置向量后再次查看，确认它指向 `overflow_isr`。
3. 执行 `MOV AL,7FH` 和 `ADD AL,1`，用 `r` 查看 Flags 中的 `OV`。
4. 单步执行机器码 `CE`，观察 `CS:IP` 跳到 ISR，`SP` 减少 6。
5. 用 `d ss:sp` 查看返回 IP、CS 和 FLAGS。
6. 单步执行 ISR 的寄存器保存与恢复。
7. 执行机器码 `CF`，确认 `CS、IP、FLAGS` 恢复。
8. 程序恢复旧向量后再次查看 `0000:0010`，应与第一步相同。

## 九、除零与溢出的分层处理

### 1. 硬件层

- 除数为零或除法商放不进目标寄存器时，`DIV/IDIV` 触发除法错误异常（向量 0）。
- `INTO` 在 `OF=1` 时触发向量 4。
- 处理器保存执行现场并按向量转移。

### 2. 操作系统层

- DOS 实模式程序可以直接修改中断向量，但必须保存并恢复原向量。
- 现代保护模式操作系统会接管 CPU 异常，普通用户程序不能随意重写 IDT。
- 操作系统通常把异常转换成进程异常、信号或终止事件。

### 3. 语言层

- C 的有符号溢出属于未定义行为，不能依赖固定结果；无符号溢出按模运算处理。
- Java 整数运算通常按固定位宽回绕，但除零会抛出 `ArithmeticException`。
- Python 整数可自动扩展精度，通常不会发生整数溢出，但整数除零会抛出 `ZeroDivisionError`。

所以在 C 中故意制造有符号溢出有风险。本作业把具体运算写在内联汇编中，明确要求 CPU 执行 8 位加法和 `INTO`，避免让 C 编译器优化或利用未定义行为。

## 十、C 内联汇编版本

`OVF9.C` 面向 Turbo C/Borland C 16 位 DOS 环境：

```c
asm {
    mov al, 7fh
    add al, 1
    into
}
```

它使用：

- `getvect(4)` 保存旧向量。
- `setvect(4, overflow_isr)` 安装新向量。
- `void interrupt far` 声明 ISR，使编译器生成寄存器现场管理和 `IRET`。
- 测试完成后 `setvect(4, old_int4)` 恢复旧向量。

现代 32/64 位 MSVC 程序运行在保护模式用户态，不能使用这种方式重写实模式中断向量；因此该 C 文件必须在 16 位 DOS C 编译器中构建。本机没有安装 Turbo C，本次实际运行验证使用的是等价的 MASM 版本，C 源码作为课程要求的 16 位参考实现提交。

## 十一、实际测试记录

```text
MASM 5.0: 0 Warning Errors
MASM 5.0: 0 Severe Errors
LINK: successful
INTO machine code: CE
IRET machine code: CF
ISR invocation count: 1
Old INT 4 vector restored: yes
```

重定向捕获的 DOS 结果为：

```text
Handler invoked and old INT 4 vector restored.
```

BIOS `INT 10H` 输出直接写屏幕，不进入 DOS 重定向文件。

## 十二、学习心得

这次作业让我理解了中断向量不仅是一个偏移，而是完整的 `CS:IP`。安装新向量时，即使偏移完全正确，只要段地址错了，CPU 就会跳到完全错误的位置。首次运行失败正是因为把数据段误当成了 ISR 的代码段。

我也更清楚普通过程调用与中断调用的区别：中断不仅保存返回地址，还保存 FLAGS，并可能改变 IF、TF；因此必须用 `IRET` 返回。重写系统向量前保存旧值、退出前恢复旧值，则是低层程序必须遵守的基本责任。
