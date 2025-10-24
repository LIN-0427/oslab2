
bin/kernel:     file format elf64-littleriscv


Disassembly of section .text:

ffffffffc0200000 <kern_entry>:
    .globl kern_entry
kern_entry:
    # a0: hartid
    # a1: dtb physical address
    # save hartid and dtb address
    la t0, boot_hartid
ffffffffc0200000:	00006297          	auipc	t0,0x6
ffffffffc0200004:	00028293          	mv	t0,t0
    sd a0, 0(t0)
ffffffffc0200008:	00a2b023          	sd	a0,0(t0) # ffffffffc0206000 <boot_hartid>
    la t0, boot_dtb
ffffffffc020000c:	00006297          	auipc	t0,0x6
ffffffffc0200010:	ffc28293          	addi	t0,t0,-4 # ffffffffc0206008 <boot_dtb>
    sd a1, 0(t0)
ffffffffc0200014:	00b2b023          	sd	a1,0(t0)

    # t0 := 三级页表的虚拟地址
    lui     t0, %hi(boot_page_table_sv39)
ffffffffc0200018:	c02052b7          	lui	t0,0xc0205
    # t1 := 0xffffffff40000000 即虚实映射偏移量
    li      t1, 0xffffffffc0000000 - 0x80000000
ffffffffc020001c:	ffd0031b          	addiw	t1,zero,-3
ffffffffc0200020:	037a                	slli	t1,t1,0x1e
    # t0 减去虚实映射偏移量 0xffffffff40000000，变为三级页表的物理地址
    sub     t0, t0, t1
ffffffffc0200022:	406282b3          	sub	t0,t0,t1
    # t0 >>= 12，变为三级页表的物理页号
    srli    t0, t0, 12
ffffffffc0200026:	00c2d293          	srli	t0,t0,0xc

    # t1 := 8 << 60，设置 satp 的 MODE 字段为 Sv39
    li      t1, 8 << 60
ffffffffc020002a:	fff0031b          	addiw	t1,zero,-1
ffffffffc020002e:	137e                	slli	t1,t1,0x3f
    # 将刚才计算出的预设三级页表物理页号附加到 satp 中
    or      t0, t0, t1
ffffffffc0200030:	0062e2b3          	or	t0,t0,t1
    # 将算出的 t0(即新的MODE|页表基址物理页号) 覆盖到 satp 中
    csrw    satp, t0
ffffffffc0200034:	18029073          	csrw	satp,t0
    # 使用 sfence.vma 指令刷新 TLB
    sfence.vma
ffffffffc0200038:	12000073          	sfence.vma
    # 从此，我们给内核搭建出了一个完美的虚拟内存空间！
    #nop # 可能映射的位置有些bug。。插入一个nop
    
    # 我们在虚拟内存空间中：随意将 sp 设置为虚拟地址！
    lui sp, %hi(bootstacktop)
ffffffffc020003c:	c0205137          	lui	sp,0xc0205

    # 我们在虚拟内存空间中：随意跳转到虚拟地址！
    # 跳转到 kern_init
    lui t0, %hi(kern_init)
ffffffffc0200040:	c02002b7          	lui	t0,0xc0200
    addi t0, t0, %lo(kern_init)
ffffffffc0200044:	0d828293          	addi	t0,t0,216 # ffffffffc02000d8 <kern_init>
    jr t0
ffffffffc0200048:	8282                	jr	t0

ffffffffc020004a <print_kerninfo>:
/* *
 * print_kerninfo - print the information about kernel, including the location
 * of kernel entry, the start addresses of data and text segements, the start
 * address of free memory and how many memory that kernel has used.
 * */
void print_kerninfo(void) {
ffffffffc020004a:	1141                	addi	sp,sp,-16
    extern char etext[], edata[], end[];
    cprintf("Special kernel symbols:\n");
ffffffffc020004c:	00002517          	auipc	a0,0x2
ffffffffc0200050:	e7450513          	addi	a0,a0,-396 # ffffffffc0201ec0 <etext+0x6>
void print_kerninfo(void) {
ffffffffc0200054:	e406                	sd	ra,8(sp)
    cprintf("Special kernel symbols:\n");
ffffffffc0200056:	0f6000ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("  entry  0x%016lx (virtual)\n", (uintptr_t)kern_init);
ffffffffc020005a:	00000597          	auipc	a1,0x0
ffffffffc020005e:	07e58593          	addi	a1,a1,126 # ffffffffc02000d8 <kern_init>
ffffffffc0200062:	00002517          	auipc	a0,0x2
ffffffffc0200066:	e7e50513          	addi	a0,a0,-386 # ffffffffc0201ee0 <etext+0x26>
ffffffffc020006a:	0e2000ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("  etext  0x%016lx (virtual)\n", etext);
ffffffffc020006e:	00002597          	auipc	a1,0x2
ffffffffc0200072:	e4c58593          	addi	a1,a1,-436 # ffffffffc0201eba <etext>
ffffffffc0200076:	00002517          	auipc	a0,0x2
ffffffffc020007a:	e8a50513          	addi	a0,a0,-374 # ffffffffc0201f00 <etext+0x46>
ffffffffc020007e:	0ce000ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("  edata  0x%016lx (virtual)\n", edata);
ffffffffc0200082:	00006597          	auipc	a1,0x6
ffffffffc0200086:	f9658593          	addi	a1,a1,-106 # ffffffffc0206018 <free_area>
ffffffffc020008a:	00002517          	auipc	a0,0x2
ffffffffc020008e:	e9650513          	addi	a0,a0,-362 # ffffffffc0201f20 <etext+0x66>
ffffffffc0200092:	0ba000ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("  end    0x%016lx (virtual)\n", end);
ffffffffc0200096:	00006597          	auipc	a1,0x6
ffffffffc020009a:	08258593          	addi	a1,a1,130 # ffffffffc0206118 <end>
ffffffffc020009e:	00002517          	auipc	a0,0x2
ffffffffc02000a2:	ea250513          	addi	a0,a0,-350 # ffffffffc0201f40 <etext+0x86>
ffffffffc02000a6:	0a6000ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("Kernel executable memory footprint: %dKB\n",
            (end - (char*)kern_init + 1023) / 1024);
ffffffffc02000aa:	00006597          	auipc	a1,0x6
ffffffffc02000ae:	46d58593          	addi	a1,a1,1133 # ffffffffc0206517 <end+0x3ff>
ffffffffc02000b2:	00000797          	auipc	a5,0x0
ffffffffc02000b6:	02678793          	addi	a5,a5,38 # ffffffffc02000d8 <kern_init>
ffffffffc02000ba:	40f587b3          	sub	a5,a1,a5
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc02000be:	43f7d593          	srai	a1,a5,0x3f
}
ffffffffc02000c2:	60a2                	ld	ra,8(sp)
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc02000c4:	3ff5f593          	andi	a1,a1,1023
ffffffffc02000c8:	95be                	add	a1,a1,a5
ffffffffc02000ca:	85a9                	srai	a1,a1,0xa
ffffffffc02000cc:	00002517          	auipc	a0,0x2
ffffffffc02000d0:	e9450513          	addi	a0,a0,-364 # ffffffffc0201f60 <etext+0xa6>
}
ffffffffc02000d4:	0141                	addi	sp,sp,16
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc02000d6:	a89d                	j	ffffffffc020014c <cprintf>

ffffffffc02000d8 <kern_init>:

int kern_init(void) {
    extern char edata[], end[];
    memset(edata, 0, end - edata);
ffffffffc02000d8:	00006517          	auipc	a0,0x6
ffffffffc02000dc:	f4050513          	addi	a0,a0,-192 # ffffffffc0206018 <free_area>
ffffffffc02000e0:	00006617          	auipc	a2,0x6
ffffffffc02000e4:	03860613          	addi	a2,a2,56 # ffffffffc0206118 <end>
int kern_init(void) {
ffffffffc02000e8:	1141                	addi	sp,sp,-16
    memset(edata, 0, end - edata);
ffffffffc02000ea:	8e09                	sub	a2,a2,a0
ffffffffc02000ec:	4581                	li	a1,0
int kern_init(void) {
ffffffffc02000ee:	e406                	sd	ra,8(sp)
    memset(edata, 0, end - edata);
ffffffffc02000f0:	5b9010ef          	jal	ra,ffffffffc0201ea8 <memset>
    dtb_init();
ffffffffc02000f4:	12c000ef          	jal	ra,ffffffffc0200220 <dtb_init>
    cons_init();  // init the console
ffffffffc02000f8:	11e000ef          	jal	ra,ffffffffc0200216 <cons_init>
    const char *message = "(THU.CST) os is loading ...\0";
    //cprintf("%s\n\n", message);
    cputs(message);
ffffffffc02000fc:	00002517          	auipc	a0,0x2
ffffffffc0200100:	e9450513          	addi	a0,a0,-364 # ffffffffc0201f90 <etext+0xd6>
ffffffffc0200104:	07e000ef          	jal	ra,ffffffffc0200182 <cputs>

    print_kerninfo();
ffffffffc0200108:	f43ff0ef          	jal	ra,ffffffffc020004a <print_kerninfo>

    // grade_backtrace();
    pmm_init();  // init physical memory management
ffffffffc020010c:	6e7000ef          	jal	ra,ffffffffc0200ff2 <pmm_init>

    /* do nothing */
    while (1)
ffffffffc0200110:	a001                	j	ffffffffc0200110 <kern_init+0x38>

ffffffffc0200112 <cputch>:
/* *
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt) {
ffffffffc0200112:	1141                	addi	sp,sp,-16
ffffffffc0200114:	e022                	sd	s0,0(sp)
ffffffffc0200116:	e406                	sd	ra,8(sp)
ffffffffc0200118:	842e                	mv	s0,a1
    cons_putc(c);
ffffffffc020011a:	0fe000ef          	jal	ra,ffffffffc0200218 <cons_putc>
    (*cnt) ++;
ffffffffc020011e:	401c                	lw	a5,0(s0)
}
ffffffffc0200120:	60a2                	ld	ra,8(sp)
    (*cnt) ++;
ffffffffc0200122:	2785                	addiw	a5,a5,1
ffffffffc0200124:	c01c                	sw	a5,0(s0)
}
ffffffffc0200126:	6402                	ld	s0,0(sp)
ffffffffc0200128:	0141                	addi	sp,sp,16
ffffffffc020012a:	8082                	ret

ffffffffc020012c <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int
vcprintf(const char *fmt, va_list ap) {
ffffffffc020012c:	1101                	addi	sp,sp,-32
ffffffffc020012e:	862a                	mv	a2,a0
ffffffffc0200130:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void*)cputch, &cnt, fmt, ap);
ffffffffc0200132:	00000517          	auipc	a0,0x0
ffffffffc0200136:	fe050513          	addi	a0,a0,-32 # ffffffffc0200112 <cputch>
ffffffffc020013a:	006c                	addi	a1,sp,12
vcprintf(const char *fmt, va_list ap) {
ffffffffc020013c:	ec06                	sd	ra,24(sp)
    int cnt = 0;
ffffffffc020013e:	c602                	sw	zero,12(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
ffffffffc0200140:	153010ef          	jal	ra,ffffffffc0201a92 <vprintfmt>
    return cnt;
}
ffffffffc0200144:	60e2                	ld	ra,24(sp)
ffffffffc0200146:	4532                	lw	a0,12(sp)
ffffffffc0200148:	6105                	addi	sp,sp,32
ffffffffc020014a:	8082                	ret

ffffffffc020014c <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int
cprintf(const char *fmt, ...) {
ffffffffc020014c:	711d                	addi	sp,sp,-96
    va_list ap;
    int cnt;
    va_start(ap, fmt);
ffffffffc020014e:	02810313          	addi	t1,sp,40 # ffffffffc0205028 <boot_page_table_sv39+0x28>
cprintf(const char *fmt, ...) {
ffffffffc0200152:	8e2a                	mv	t3,a0
ffffffffc0200154:	f42e                	sd	a1,40(sp)
ffffffffc0200156:	f832                	sd	a2,48(sp)
ffffffffc0200158:	fc36                	sd	a3,56(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
ffffffffc020015a:	00000517          	auipc	a0,0x0
ffffffffc020015e:	fb850513          	addi	a0,a0,-72 # ffffffffc0200112 <cputch>
ffffffffc0200162:	004c                	addi	a1,sp,4
ffffffffc0200164:	869a                	mv	a3,t1
ffffffffc0200166:	8672                	mv	a2,t3
cprintf(const char *fmt, ...) {
ffffffffc0200168:	ec06                	sd	ra,24(sp)
ffffffffc020016a:	e0ba                	sd	a4,64(sp)
ffffffffc020016c:	e4be                	sd	a5,72(sp)
ffffffffc020016e:	e8c2                	sd	a6,80(sp)
ffffffffc0200170:	ecc6                	sd	a7,88(sp)
    va_start(ap, fmt);
ffffffffc0200172:	e41a                	sd	t1,8(sp)
    int cnt = 0;
ffffffffc0200174:	c202                	sw	zero,4(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
ffffffffc0200176:	11d010ef          	jal	ra,ffffffffc0201a92 <vprintfmt>
    cnt = vcprintf(fmt, ap);
    va_end(ap);
    return cnt;
}
ffffffffc020017a:	60e2                	ld	ra,24(sp)
ffffffffc020017c:	4512                	lw	a0,4(sp)
ffffffffc020017e:	6125                	addi	sp,sp,96
ffffffffc0200180:	8082                	ret

ffffffffc0200182 <cputs>:
/* *
 * cputs- writes the string pointed by @str to stdout and
 * appends a newline character.
 * */
int
cputs(const char *str) {
ffffffffc0200182:	1101                	addi	sp,sp,-32
ffffffffc0200184:	e822                	sd	s0,16(sp)
ffffffffc0200186:	ec06                	sd	ra,24(sp)
ffffffffc0200188:	e426                	sd	s1,8(sp)
ffffffffc020018a:	842a                	mv	s0,a0
    int cnt = 0;
    char c;
    while ((c = *str ++) != '\0') {
ffffffffc020018c:	00054503          	lbu	a0,0(a0)
ffffffffc0200190:	c51d                	beqz	a0,ffffffffc02001be <cputs+0x3c>
ffffffffc0200192:	0405                	addi	s0,s0,1
ffffffffc0200194:	4485                	li	s1,1
ffffffffc0200196:	9c81                	subw	s1,s1,s0
    cons_putc(c);
ffffffffc0200198:	080000ef          	jal	ra,ffffffffc0200218 <cons_putc>
    while ((c = *str ++) != '\0') {
ffffffffc020019c:	00044503          	lbu	a0,0(s0)
ffffffffc02001a0:	008487bb          	addw	a5,s1,s0
ffffffffc02001a4:	0405                	addi	s0,s0,1
ffffffffc02001a6:	f96d                	bnez	a0,ffffffffc0200198 <cputs+0x16>
    (*cnt) ++;
ffffffffc02001a8:	0017841b          	addiw	s0,a5,1
    cons_putc(c);
ffffffffc02001ac:	4529                	li	a0,10
ffffffffc02001ae:	06a000ef          	jal	ra,ffffffffc0200218 <cons_putc>
        cputch(c, &cnt);
    }
    cputch('\n', &cnt);
    return cnt;
}
ffffffffc02001b2:	60e2                	ld	ra,24(sp)
ffffffffc02001b4:	8522                	mv	a0,s0
ffffffffc02001b6:	6442                	ld	s0,16(sp)
ffffffffc02001b8:	64a2                	ld	s1,8(sp)
ffffffffc02001ba:	6105                	addi	sp,sp,32
ffffffffc02001bc:	8082                	ret
    while ((c = *str ++) != '\0') {
ffffffffc02001be:	4405                	li	s0,1
ffffffffc02001c0:	b7f5                	j	ffffffffc02001ac <cputs+0x2a>

ffffffffc02001c2 <__panic>:
 * __panic - __panic is called on unresolvable fatal errors. it prints
 * "panic: 'message'", and then enters the kernel monitor.
 * */
void
__panic(const char *file, int line, const char *fmt, ...) {
    if (is_panic) {
ffffffffc02001c2:	00006317          	auipc	t1,0x6
ffffffffc02001c6:	f0e30313          	addi	t1,t1,-242 # ffffffffc02060d0 <is_panic>
ffffffffc02001ca:	00032e03          	lw	t3,0(t1)
__panic(const char *file, int line, const char *fmt, ...) {
ffffffffc02001ce:	715d                	addi	sp,sp,-80
ffffffffc02001d0:	ec06                	sd	ra,24(sp)
ffffffffc02001d2:	e822                	sd	s0,16(sp)
ffffffffc02001d4:	f436                	sd	a3,40(sp)
ffffffffc02001d6:	f83a                	sd	a4,48(sp)
ffffffffc02001d8:	fc3e                	sd	a5,56(sp)
ffffffffc02001da:	e0c2                	sd	a6,64(sp)
ffffffffc02001dc:	e4c6                	sd	a7,72(sp)
    if (is_panic) {
ffffffffc02001de:	000e0363          	beqz	t3,ffffffffc02001e4 <__panic+0x22>
    vcprintf(fmt, ap);
    cprintf("\n");
    va_end(ap);

panic_dead:
    while (1) {
ffffffffc02001e2:	a001                	j	ffffffffc02001e2 <__panic+0x20>
    is_panic = 1;
ffffffffc02001e4:	4785                	li	a5,1
ffffffffc02001e6:	00f32023          	sw	a5,0(t1)
    va_start(ap, fmt);
ffffffffc02001ea:	8432                	mv	s0,a2
ffffffffc02001ec:	103c                	addi	a5,sp,40
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc02001ee:	862e                	mv	a2,a1
ffffffffc02001f0:	85aa                	mv	a1,a0
ffffffffc02001f2:	00002517          	auipc	a0,0x2
ffffffffc02001f6:	dbe50513          	addi	a0,a0,-578 # ffffffffc0201fb0 <etext+0xf6>
    va_start(ap, fmt);
ffffffffc02001fa:	e43e                	sd	a5,8(sp)
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc02001fc:	f51ff0ef          	jal	ra,ffffffffc020014c <cprintf>
    vcprintf(fmt, ap);
ffffffffc0200200:	65a2                	ld	a1,8(sp)
ffffffffc0200202:	8522                	mv	a0,s0
ffffffffc0200204:	f29ff0ef          	jal	ra,ffffffffc020012c <vcprintf>
    cprintf("\n");
ffffffffc0200208:	00002517          	auipc	a0,0x2
ffffffffc020020c:	d8050513          	addi	a0,a0,-640 # ffffffffc0201f88 <etext+0xce>
ffffffffc0200210:	f3dff0ef          	jal	ra,ffffffffc020014c <cprintf>
ffffffffc0200214:	b7f9                	j	ffffffffc02001e2 <__panic+0x20>

ffffffffc0200216 <cons_init>:

/* serial_intr - try to feed input characters from serial port */
void serial_intr(void) {}

/* cons_init - initializes the console devices */
void cons_init(void) {}
ffffffffc0200216:	8082                	ret

ffffffffc0200218 <cons_putc>:

/* cons_putc - print a single character @c to console devices */
void cons_putc(int c) { sbi_console_putchar((unsigned char)c); }
ffffffffc0200218:	0ff57513          	zext.b	a0,a0
ffffffffc020021c:	3f90106f          	j	ffffffffc0201e14 <sbi_console_putchar>

ffffffffc0200220 <dtb_init>:

// 保存解析出的系统物理内存信息
static uint64_t memory_base = 0;
static uint64_t memory_size = 0;

void dtb_init(void) {
ffffffffc0200220:	7119                	addi	sp,sp,-128
    cprintf("DTB Init\n");
ffffffffc0200222:	00002517          	auipc	a0,0x2
ffffffffc0200226:	dae50513          	addi	a0,a0,-594 # ffffffffc0201fd0 <etext+0x116>
void dtb_init(void) {
ffffffffc020022a:	fc86                	sd	ra,120(sp)
ffffffffc020022c:	f8a2                	sd	s0,112(sp)
ffffffffc020022e:	e8d2                	sd	s4,80(sp)
ffffffffc0200230:	f4a6                	sd	s1,104(sp)
ffffffffc0200232:	f0ca                	sd	s2,96(sp)
ffffffffc0200234:	ecce                	sd	s3,88(sp)
ffffffffc0200236:	e4d6                	sd	s5,72(sp)
ffffffffc0200238:	e0da                	sd	s6,64(sp)
ffffffffc020023a:	fc5e                	sd	s7,56(sp)
ffffffffc020023c:	f862                	sd	s8,48(sp)
ffffffffc020023e:	f466                	sd	s9,40(sp)
ffffffffc0200240:	f06a                	sd	s10,32(sp)
ffffffffc0200242:	ec6e                	sd	s11,24(sp)
    cprintf("DTB Init\n");
ffffffffc0200244:	f09ff0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("HartID: %ld\n", boot_hartid);
ffffffffc0200248:	00006597          	auipc	a1,0x6
ffffffffc020024c:	db85b583          	ld	a1,-584(a1) # ffffffffc0206000 <boot_hartid>
ffffffffc0200250:	00002517          	auipc	a0,0x2
ffffffffc0200254:	d9050513          	addi	a0,a0,-624 # ffffffffc0201fe0 <etext+0x126>
ffffffffc0200258:	ef5ff0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("DTB Address: 0x%lx\n", boot_dtb);
ffffffffc020025c:	00006417          	auipc	s0,0x6
ffffffffc0200260:	dac40413          	addi	s0,s0,-596 # ffffffffc0206008 <boot_dtb>
ffffffffc0200264:	600c                	ld	a1,0(s0)
ffffffffc0200266:	00002517          	auipc	a0,0x2
ffffffffc020026a:	d8a50513          	addi	a0,a0,-630 # ffffffffc0201ff0 <etext+0x136>
ffffffffc020026e:	edfff0ef          	jal	ra,ffffffffc020014c <cprintf>
    
    if (boot_dtb == 0) {
ffffffffc0200272:	00043a03          	ld	s4,0(s0)
        cprintf("Error: DTB address is null\n");
ffffffffc0200276:	00002517          	auipc	a0,0x2
ffffffffc020027a:	d9250513          	addi	a0,a0,-622 # ffffffffc0202008 <etext+0x14e>
    if (boot_dtb == 0) {
ffffffffc020027e:	120a0463          	beqz	s4,ffffffffc02003a6 <dtb_init+0x186>
        return;
    }
    
    // 转换为虚拟地址
    uintptr_t dtb_vaddr = boot_dtb + PHYSICAL_MEMORY_OFFSET;
ffffffffc0200282:	57f5                	li	a5,-3
ffffffffc0200284:	07fa                	slli	a5,a5,0x1e
ffffffffc0200286:	00fa0733          	add	a4,s4,a5
    const struct fdt_header *header = (const struct fdt_header *)dtb_vaddr;
    
    // 验证DTB
    uint32_t magic = fdt32_to_cpu(header->magic);
ffffffffc020028a:	431c                	lw	a5,0(a4)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020028c:	00ff0637          	lui	a2,0xff0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200290:	6b41                	lui	s6,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200292:	0087d59b          	srliw	a1,a5,0x8
ffffffffc0200296:	0187969b          	slliw	a3,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020029a:	0187d51b          	srliw	a0,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020029e:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002a2:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002a6:	8df1                	and	a1,a1,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002a8:	8ec9                	or	a3,a3,a0
ffffffffc02002aa:	0087979b          	slliw	a5,a5,0x8
ffffffffc02002ae:	1b7d                	addi	s6,s6,-1
ffffffffc02002b0:	0167f7b3          	and	a5,a5,s6
ffffffffc02002b4:	8dd5                	or	a1,a1,a3
ffffffffc02002b6:	8ddd                	or	a1,a1,a5
    if (magic != 0xd00dfeed) {
ffffffffc02002b8:	d00e07b7          	lui	a5,0xd00e0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002bc:	2581                	sext.w	a1,a1
    if (magic != 0xd00dfeed) {
ffffffffc02002be:	eed78793          	addi	a5,a5,-275 # ffffffffd00dfeed <end+0xfed9dd5>
ffffffffc02002c2:	10f59163          	bne	a1,a5,ffffffffc02003c4 <dtb_init+0x1a4>
        return;
    }
    
    // 提取内存信息
    uint64_t mem_base, mem_size;
    if (extract_memory_info(dtb_vaddr, header, &mem_base, &mem_size) == 0) {
ffffffffc02002c6:	471c                	lw	a5,8(a4)
ffffffffc02002c8:	4754                	lw	a3,12(a4)
    int in_memory_node = 0;
ffffffffc02002ca:	4c81                	li	s9,0
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002cc:	0087d59b          	srliw	a1,a5,0x8
ffffffffc02002d0:	0086d51b          	srliw	a0,a3,0x8
ffffffffc02002d4:	0186941b          	slliw	s0,a3,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002d8:	0186d89b          	srliw	a7,a3,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002dc:	01879a1b          	slliw	s4,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002e0:	0187d81b          	srliw	a6,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002e4:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002e8:	0106d69b          	srliw	a3,a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002ec:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002f0:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02002f4:	8d71                	and	a0,a0,a2
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02002f6:	01146433          	or	s0,s0,a7
ffffffffc02002fa:	0086969b          	slliw	a3,a3,0x8
ffffffffc02002fe:	010a6a33          	or	s4,s4,a6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200302:	8e6d                	and	a2,a2,a1
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200304:	0087979b          	slliw	a5,a5,0x8
ffffffffc0200308:	8c49                	or	s0,s0,a0
ffffffffc020030a:	0166f6b3          	and	a3,a3,s6
ffffffffc020030e:	00ca6a33          	or	s4,s4,a2
ffffffffc0200312:	0167f7b3          	and	a5,a5,s6
ffffffffc0200316:	8c55                	or	s0,s0,a3
ffffffffc0200318:	00fa6a33          	or	s4,s4,a5
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc020031c:	1402                	slli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc020031e:	1a02                	slli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc0200320:	9001                	srli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc0200322:	020a5a13          	srli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc0200326:	943a                	add	s0,s0,a4
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc0200328:	9a3a                	add	s4,s4,a4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020032a:	00ff0c37          	lui	s8,0xff0
        switch (token) {
ffffffffc020032e:	4b8d                	li	s7,3
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc0200330:	00002917          	auipc	s2,0x2
ffffffffc0200334:	d2890913          	addi	s2,s2,-728 # ffffffffc0202058 <etext+0x19e>
ffffffffc0200338:	49bd                	li	s3,15
        switch (token) {
ffffffffc020033a:	4d91                	li	s11,4
ffffffffc020033c:	4d05                	li	s10,1
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc020033e:	00002497          	auipc	s1,0x2
ffffffffc0200342:	d1248493          	addi	s1,s1,-750 # ffffffffc0202050 <etext+0x196>
        uint32_t token = fdt32_to_cpu(*struct_ptr++);
ffffffffc0200346:	000a2703          	lw	a4,0(s4)
ffffffffc020034a:	004a0a93          	addi	s5,s4,4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020034e:	0087569b          	srliw	a3,a4,0x8
ffffffffc0200352:	0187179b          	slliw	a5,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200356:	0187561b          	srliw	a2,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020035a:	0106969b          	slliw	a3,a3,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020035e:	0107571b          	srliw	a4,a4,0x10
ffffffffc0200362:	8fd1                	or	a5,a5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200364:	0186f6b3          	and	a3,a3,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200368:	0087171b          	slliw	a4,a4,0x8
ffffffffc020036c:	8fd5                	or	a5,a5,a3
ffffffffc020036e:	00eb7733          	and	a4,s6,a4
ffffffffc0200372:	8fd9                	or	a5,a5,a4
ffffffffc0200374:	2781                	sext.w	a5,a5
        switch (token) {
ffffffffc0200376:	09778c63          	beq	a5,s7,ffffffffc020040e <dtb_init+0x1ee>
ffffffffc020037a:	00fbea63          	bltu	s7,a5,ffffffffc020038e <dtb_init+0x16e>
ffffffffc020037e:	07a78663          	beq	a5,s10,ffffffffc02003ea <dtb_init+0x1ca>
ffffffffc0200382:	4709                	li	a4,2
ffffffffc0200384:	00e79763          	bne	a5,a4,ffffffffc0200392 <dtb_init+0x172>
ffffffffc0200388:	4c81                	li	s9,0
ffffffffc020038a:	8a56                	mv	s4,s5
ffffffffc020038c:	bf6d                	j	ffffffffc0200346 <dtb_init+0x126>
ffffffffc020038e:	ffb78ee3          	beq	a5,s11,ffffffffc020038a <dtb_init+0x16a>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
        // 保存到全局变量，供 PMM 查询
        memory_base = mem_base;
        memory_size = mem_size;
    } else {
        cprintf("Warning: Could not extract memory info from DTB\n");
ffffffffc0200392:	00002517          	auipc	a0,0x2
ffffffffc0200396:	d3e50513          	addi	a0,a0,-706 # ffffffffc02020d0 <etext+0x216>
ffffffffc020039a:	db3ff0ef          	jal	ra,ffffffffc020014c <cprintf>
    }
    cprintf("DTB init completed\n");
ffffffffc020039e:	00002517          	auipc	a0,0x2
ffffffffc02003a2:	d6a50513          	addi	a0,a0,-662 # ffffffffc0202108 <etext+0x24e>
}
ffffffffc02003a6:	7446                	ld	s0,112(sp)
ffffffffc02003a8:	70e6                	ld	ra,120(sp)
ffffffffc02003aa:	74a6                	ld	s1,104(sp)
ffffffffc02003ac:	7906                	ld	s2,96(sp)
ffffffffc02003ae:	69e6                	ld	s3,88(sp)
ffffffffc02003b0:	6a46                	ld	s4,80(sp)
ffffffffc02003b2:	6aa6                	ld	s5,72(sp)
ffffffffc02003b4:	6b06                	ld	s6,64(sp)
ffffffffc02003b6:	7be2                	ld	s7,56(sp)
ffffffffc02003b8:	7c42                	ld	s8,48(sp)
ffffffffc02003ba:	7ca2                	ld	s9,40(sp)
ffffffffc02003bc:	7d02                	ld	s10,32(sp)
ffffffffc02003be:	6de2                	ld	s11,24(sp)
ffffffffc02003c0:	6109                	addi	sp,sp,128
    cprintf("DTB init completed\n");
ffffffffc02003c2:	b369                	j	ffffffffc020014c <cprintf>
}
ffffffffc02003c4:	7446                	ld	s0,112(sp)
ffffffffc02003c6:	70e6                	ld	ra,120(sp)
ffffffffc02003c8:	74a6                	ld	s1,104(sp)
ffffffffc02003ca:	7906                	ld	s2,96(sp)
ffffffffc02003cc:	69e6                	ld	s3,88(sp)
ffffffffc02003ce:	6a46                	ld	s4,80(sp)
ffffffffc02003d0:	6aa6                	ld	s5,72(sp)
ffffffffc02003d2:	6b06                	ld	s6,64(sp)
ffffffffc02003d4:	7be2                	ld	s7,56(sp)
ffffffffc02003d6:	7c42                	ld	s8,48(sp)
ffffffffc02003d8:	7ca2                	ld	s9,40(sp)
ffffffffc02003da:	7d02                	ld	s10,32(sp)
ffffffffc02003dc:	6de2                	ld	s11,24(sp)
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc02003de:	00002517          	auipc	a0,0x2
ffffffffc02003e2:	c4a50513          	addi	a0,a0,-950 # ffffffffc0202028 <etext+0x16e>
}
ffffffffc02003e6:	6109                	addi	sp,sp,128
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc02003e8:	b395                	j	ffffffffc020014c <cprintf>
                int name_len = strlen(name);
ffffffffc02003ea:	8556                	mv	a0,s5
ffffffffc02003ec:	243010ef          	jal	ra,ffffffffc0201e2e <strlen>
ffffffffc02003f0:	8a2a                	mv	s4,a0
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc02003f2:	4619                	li	a2,6
ffffffffc02003f4:	85a6                	mv	a1,s1
ffffffffc02003f6:	8556                	mv	a0,s5
                int name_len = strlen(name);
ffffffffc02003f8:	2a01                	sext.w	s4,s4
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc02003fa:	289010ef          	jal	ra,ffffffffc0201e82 <strncmp>
ffffffffc02003fe:	e111                	bnez	a0,ffffffffc0200402 <dtb_init+0x1e2>
                    in_memory_node = 1;
ffffffffc0200400:	4c85                	li	s9,1
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + name_len + 4) & ~3);
ffffffffc0200402:	0a91                	addi	s5,s5,4
ffffffffc0200404:	9ad2                	add	s5,s5,s4
ffffffffc0200406:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc020040a:	8a56                	mv	s4,s5
ffffffffc020040c:	bf2d                	j	ffffffffc0200346 <dtb_init+0x126>
                uint32_t prop_len = fdt32_to_cpu(*struct_ptr++);
ffffffffc020040e:	004a2783          	lw	a5,4(s4)
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc0200412:	00ca0693          	addi	a3,s4,12
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200416:	0087d71b          	srliw	a4,a5,0x8
ffffffffc020041a:	01879a9b          	slliw	s5,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020041e:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200422:	0107171b          	slliw	a4,a4,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200426:	0107d79b          	srliw	a5,a5,0x10
ffffffffc020042a:	00caeab3          	or	s5,s5,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020042e:	01877733          	and	a4,a4,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200432:	0087979b          	slliw	a5,a5,0x8
ffffffffc0200436:	00eaeab3          	or	s5,s5,a4
ffffffffc020043a:	00fb77b3          	and	a5,s6,a5
ffffffffc020043e:	00faeab3          	or	s5,s5,a5
ffffffffc0200442:	2a81                	sext.w	s5,s5
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc0200444:	000c9c63          	bnez	s9,ffffffffc020045c <dtb_init+0x23c>
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + prop_len + 3) & ~3);
ffffffffc0200448:	1a82                	slli	s5,s5,0x20
ffffffffc020044a:	00368793          	addi	a5,a3,3
ffffffffc020044e:	020ada93          	srli	s5,s5,0x20
ffffffffc0200452:	9abe                	add	s5,s5,a5
ffffffffc0200454:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc0200458:	8a56                	mv	s4,s5
ffffffffc020045a:	b5f5                	j	ffffffffc0200346 <dtb_init+0x126>
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc020045c:	008a2783          	lw	a5,8(s4)
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc0200460:	85ca                	mv	a1,s2
ffffffffc0200462:	e436                	sd	a3,8(sp)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200464:	0087d51b          	srliw	a0,a5,0x8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200468:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020046c:	0187971b          	slliw	a4,a5,0x18
ffffffffc0200470:	0105151b          	slliw	a0,a0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200474:	0107d79b          	srliw	a5,a5,0x10
ffffffffc0200478:	8f51                	or	a4,a4,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020047a:	01857533          	and	a0,a0,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020047e:	0087979b          	slliw	a5,a5,0x8
ffffffffc0200482:	8d59                	or	a0,a0,a4
ffffffffc0200484:	00fb77b3          	and	a5,s6,a5
ffffffffc0200488:	8d5d                	or	a0,a0,a5
                const char *prop_name = strings_base + prop_nameoff;
ffffffffc020048a:	1502                	slli	a0,a0,0x20
ffffffffc020048c:	9101                	srli	a0,a0,0x20
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc020048e:	9522                	add	a0,a0,s0
ffffffffc0200490:	1d5010ef          	jal	ra,ffffffffc0201e64 <strcmp>
ffffffffc0200494:	66a2                	ld	a3,8(sp)
ffffffffc0200496:	f94d                	bnez	a0,ffffffffc0200448 <dtb_init+0x228>
ffffffffc0200498:	fb59f8e3          	bgeu	s3,s5,ffffffffc0200448 <dtb_init+0x228>
                    *mem_base = fdt64_to_cpu(reg_data[0]);
ffffffffc020049c:	00ca3783          	ld	a5,12(s4)
                    *mem_size = fdt64_to_cpu(reg_data[1]);
ffffffffc02004a0:	014a3703          	ld	a4,20(s4)
        cprintf("Physical Memory from DTB:\n");
ffffffffc02004a4:	00002517          	auipc	a0,0x2
ffffffffc02004a8:	bbc50513          	addi	a0,a0,-1092 # ffffffffc0202060 <etext+0x1a6>
           fdt32_to_cpu(x >> 32);
ffffffffc02004ac:	4207d613          	srai	a2,a5,0x20
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004b0:	0087d31b          	srliw	t1,a5,0x8
           fdt32_to_cpu(x >> 32);
ffffffffc02004b4:	42075593          	srai	a1,a4,0x20
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004b8:	0187de1b          	srliw	t3,a5,0x18
ffffffffc02004bc:	0186581b          	srliw	a6,a2,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004c0:	0187941b          	slliw	s0,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004c4:	0107d89b          	srliw	a7,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004c8:	0187d693          	srli	a3,a5,0x18
ffffffffc02004cc:	01861f1b          	slliw	t5,a2,0x18
ffffffffc02004d0:	0087579b          	srliw	a5,a4,0x8
ffffffffc02004d4:	0103131b          	slliw	t1,t1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004d8:	0106561b          	srliw	a2,a2,0x10
ffffffffc02004dc:	010f6f33          	or	t5,t5,a6
ffffffffc02004e0:	0187529b          	srliw	t0,a4,0x18
ffffffffc02004e4:	0185df9b          	srliw	t6,a1,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004e8:	01837333          	and	t1,t1,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004ec:	01c46433          	or	s0,s0,t3
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004f0:	0186f6b3          	and	a3,a3,s8
ffffffffc02004f4:	01859e1b          	slliw	t3,a1,0x18
ffffffffc02004f8:	01871e9b          	slliw	t4,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004fc:	0107581b          	srliw	a6,a4,0x10
ffffffffc0200500:	0086161b          	slliw	a2,a2,0x8
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200504:	8361                	srli	a4,a4,0x18
ffffffffc0200506:	0107979b          	slliw	a5,a5,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020050a:	0105d59b          	srliw	a1,a1,0x10
ffffffffc020050e:	01e6e6b3          	or	a3,a3,t5
ffffffffc0200512:	00cb7633          	and	a2,s6,a2
ffffffffc0200516:	0088181b          	slliw	a6,a6,0x8
ffffffffc020051a:	0085959b          	slliw	a1,a1,0x8
ffffffffc020051e:	00646433          	or	s0,s0,t1
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200522:	0187f7b3          	and	a5,a5,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200526:	01fe6333          	or	t1,t3,t6
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020052a:	01877c33          	and	s8,a4,s8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020052e:	0088989b          	slliw	a7,a7,0x8
ffffffffc0200532:	011b78b3          	and	a7,s6,a7
ffffffffc0200536:	005eeeb3          	or	t4,t4,t0
ffffffffc020053a:	00c6e733          	or	a4,a3,a2
ffffffffc020053e:	006c6c33          	or	s8,s8,t1
ffffffffc0200542:	010b76b3          	and	a3,s6,a6
ffffffffc0200546:	00bb7b33          	and	s6,s6,a1
ffffffffc020054a:	01d7e7b3          	or	a5,a5,t4
ffffffffc020054e:	016c6b33          	or	s6,s8,s6
ffffffffc0200552:	01146433          	or	s0,s0,a7
ffffffffc0200556:	8fd5                	or	a5,a5,a3
           fdt32_to_cpu(x >> 32);
ffffffffc0200558:	1702                	slli	a4,a4,0x20
ffffffffc020055a:	1b02                	slli	s6,s6,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc020055c:	1782                	slli	a5,a5,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc020055e:	9301                	srli	a4,a4,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc0200560:	1402                	slli	s0,s0,0x20
           fdt32_to_cpu(x >> 32);
ffffffffc0200562:	020b5b13          	srli	s6,s6,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc0200566:	0167eb33          	or	s6,a5,s6
ffffffffc020056a:	8c59                	or	s0,s0,a4
        cprintf("Physical Memory from DTB:\n");
ffffffffc020056c:	be1ff0ef          	jal	ra,ffffffffc020014c <cprintf>
        cprintf("  Base: 0x%016lx\n", mem_base);
ffffffffc0200570:	85a2                	mv	a1,s0
ffffffffc0200572:	00002517          	auipc	a0,0x2
ffffffffc0200576:	b0e50513          	addi	a0,a0,-1266 # ffffffffc0202080 <etext+0x1c6>
ffffffffc020057a:	bd3ff0ef          	jal	ra,ffffffffc020014c <cprintf>
        cprintf("  Size: 0x%016lx (%ld MB)\n", mem_size, mem_size / (1024 * 1024));
ffffffffc020057e:	014b5613          	srli	a2,s6,0x14
ffffffffc0200582:	85da                	mv	a1,s6
ffffffffc0200584:	00002517          	auipc	a0,0x2
ffffffffc0200588:	b1450513          	addi	a0,a0,-1260 # ffffffffc0202098 <etext+0x1de>
ffffffffc020058c:	bc1ff0ef          	jal	ra,ffffffffc020014c <cprintf>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
ffffffffc0200590:	008b05b3          	add	a1,s6,s0
ffffffffc0200594:	15fd                	addi	a1,a1,-1
ffffffffc0200596:	00002517          	auipc	a0,0x2
ffffffffc020059a:	b2250513          	addi	a0,a0,-1246 # ffffffffc02020b8 <etext+0x1fe>
ffffffffc020059e:	bafff0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("DTB init completed\n");
ffffffffc02005a2:	00002517          	auipc	a0,0x2
ffffffffc02005a6:	b6650513          	addi	a0,a0,-1178 # ffffffffc0202108 <etext+0x24e>
        memory_base = mem_base;
ffffffffc02005aa:	00006797          	auipc	a5,0x6
ffffffffc02005ae:	b287b723          	sd	s0,-1234(a5) # ffffffffc02060d8 <memory_base>
        memory_size = mem_size;
ffffffffc02005b2:	00006797          	auipc	a5,0x6
ffffffffc02005b6:	b367b723          	sd	s6,-1234(a5) # ffffffffc02060e0 <memory_size>
    cprintf("DTB init completed\n");
ffffffffc02005ba:	b3f5                	j	ffffffffc02003a6 <dtb_init+0x186>

ffffffffc02005bc <get_memory_base>:

uint64_t get_memory_base(void) {
    return memory_base;
}
ffffffffc02005bc:	00006517          	auipc	a0,0x6
ffffffffc02005c0:	b1c53503          	ld	a0,-1252(a0) # ffffffffc02060d8 <memory_base>
ffffffffc02005c4:	8082                	ret

ffffffffc02005c6 <get_memory_size>:

uint64_t get_memory_size(void) {
    return memory_size;
ffffffffc02005c6:	00006517          	auipc	a0,0x6
ffffffffc02005ca:	b1a53503          	ld	a0,-1254(a0) # ffffffffc02060e0 <memory_size>
ffffffffc02005ce:	8082                	ret

ffffffffc02005d0 <best_fit_init>:
 * list_init - initialize a new entry
 * @elm:        new entry to be initialized
 * */
static inline void
list_init(list_entry_t *elm) {
    elm->prev = elm->next = elm;
ffffffffc02005d0:	00006797          	auipc	a5,0x6
ffffffffc02005d4:	a4878793          	addi	a5,a5,-1464 # ffffffffc0206018 <free_area>
ffffffffc02005d8:	e79c                	sd	a5,8(a5)
ffffffffc02005da:	e39c                	sd	a5,0(a5)
#define nr_free (free_area.nr_free)

static void
best_fit_init(void) {
    list_init(&free_list);
    nr_free = 0;
ffffffffc02005dc:	0007a823          	sw	zero,16(a5)
}
ffffffffc02005e0:	8082                	ret

ffffffffc02005e2 <best_fit_nr_free_pages>:
}

static size_t
best_fit_nr_free_pages(void) {
    return nr_free;
}
ffffffffc02005e2:	00006517          	auipc	a0,0x6
ffffffffc02005e6:	a4656503          	lwu	a0,-1466(a0) # ffffffffc0206028 <free_area+0x10>
ffffffffc02005ea:	8082                	ret

ffffffffc02005ec <best_fit_alloc_pages>:
    assert(n > 0);
ffffffffc02005ec:	cd49                	beqz	a0,ffffffffc0200686 <best_fit_alloc_pages+0x9a>
    if (n > nr_free) {
ffffffffc02005ee:	00006617          	auipc	a2,0x6
ffffffffc02005f2:	a2a60613          	addi	a2,a2,-1494 # ffffffffc0206018 <free_area>
ffffffffc02005f6:	01062803          	lw	a6,16(a2)
ffffffffc02005fa:	86aa                	mv	a3,a0
ffffffffc02005fc:	02081793          	slli	a5,a6,0x20
ffffffffc0200600:	9381                	srli	a5,a5,0x20
ffffffffc0200602:	08a7e063          	bltu	a5,a0,ffffffffc0200682 <best_fit_alloc_pages+0x96>
 * list_next - get the next entry
 * @listelm:    the list head
 **/
static inline list_entry_t *
list_next(list_entry_t *listelm) {
    return listelm->next;
ffffffffc0200606:	661c                	ld	a5,8(a2)
    size_t min_size = nr_free + 1;
ffffffffc0200608:	0018059b          	addiw	a1,a6,1
ffffffffc020060c:	1582                	slli	a1,a1,0x20
ffffffffc020060e:	9181                	srli	a1,a1,0x20
    struct Page *page = NULL;
ffffffffc0200610:	4501                	li	a0,0
    while ((le = list_next(le)) != &free_list) {
ffffffffc0200612:	06c78763          	beq	a5,a2,ffffffffc0200680 <best_fit_alloc_pages+0x94>
        if (p->property >= n && p->property < min_size) {
ffffffffc0200616:	ff87e703          	lwu	a4,-8(a5)
ffffffffc020061a:	00d76763          	bltu	a4,a3,ffffffffc0200628 <best_fit_alloc_pages+0x3c>
ffffffffc020061e:	00b77563          	bgeu	a4,a1,ffffffffc0200628 <best_fit_alloc_pages+0x3c>
        struct Page *p = le2page(le, page_link);
ffffffffc0200622:	fe878513          	addi	a0,a5,-24
ffffffffc0200626:	85ba                	mv	a1,a4
ffffffffc0200628:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != &free_list) {
ffffffffc020062a:	fec796e3          	bne	a5,a2,ffffffffc0200616 <best_fit_alloc_pages+0x2a>
    if (page != NULL) {
ffffffffc020062e:	c929                	beqz	a0,ffffffffc0200680 <best_fit_alloc_pages+0x94>
        if (page->property > n) {
ffffffffc0200630:	01052883          	lw	a7,16(a0)
 * list_prev - get the previous entry
 * @listelm:    the list head
 **/
static inline list_entry_t *
list_prev(list_entry_t *listelm) {
    return listelm->prev;
ffffffffc0200634:	6d18                	ld	a4,24(a0)
    __list_del(listelm->prev, listelm->next);
ffffffffc0200636:	710c                	ld	a1,32(a0)
ffffffffc0200638:	02089793          	slli	a5,a7,0x20
ffffffffc020063c:	9381                	srli	a5,a5,0x20
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_del(list_entry_t *prev, list_entry_t *next) {
    prev->next = next;
ffffffffc020063e:	e70c                	sd	a1,8(a4)
    next->prev = prev;
ffffffffc0200640:	e198                	sd	a4,0(a1)
            p->property = page->property - n;
ffffffffc0200642:	0006831b          	sext.w	t1,a3
        if (page->property > n) {
ffffffffc0200646:	02f6f563          	bgeu	a3,a5,ffffffffc0200670 <best_fit_alloc_pages+0x84>
            struct Page *p = page + n;
ffffffffc020064a:	00269793          	slli	a5,a3,0x2
ffffffffc020064e:	97b6                	add	a5,a5,a3
ffffffffc0200650:	078e                	slli	a5,a5,0x3
ffffffffc0200652:	97aa                	add	a5,a5,a0
            SetPageProperty(p);
ffffffffc0200654:	6794                	ld	a3,8(a5)
            p->property = page->property - n;
ffffffffc0200656:	406888bb          	subw	a7,a7,t1
ffffffffc020065a:	0117a823          	sw	a7,16(a5)
            SetPageProperty(p);
ffffffffc020065e:	0026e693          	ori	a3,a3,2
ffffffffc0200662:	e794                	sd	a3,8(a5)
            list_add(prev, &(p->page_link));
ffffffffc0200664:	01878693          	addi	a3,a5,24
    prev->next = next->prev = elm;
ffffffffc0200668:	e194                	sd	a3,0(a1)
ffffffffc020066a:	e714                	sd	a3,8(a4)
    elm->next = next;
ffffffffc020066c:	f38c                	sd	a1,32(a5)
    elm->prev = prev;
ffffffffc020066e:	ef98                	sd	a4,24(a5)
        ClearPageProperty(page);
ffffffffc0200670:	651c                	ld	a5,8(a0)
        nr_free -= n;
ffffffffc0200672:	4068083b          	subw	a6,a6,t1
ffffffffc0200676:	01062823          	sw	a6,16(a2)
        ClearPageProperty(page);
ffffffffc020067a:	9bf5                	andi	a5,a5,-3
ffffffffc020067c:	e51c                	sd	a5,8(a0)
ffffffffc020067e:	8082                	ret
}
ffffffffc0200680:	8082                	ret
        return NULL;
ffffffffc0200682:	4501                	li	a0,0
ffffffffc0200684:	8082                	ret
best_fit_alloc_pages(size_t n) {
ffffffffc0200686:	1141                	addi	sp,sp,-16
    assert(n > 0);
ffffffffc0200688:	00002697          	auipc	a3,0x2
ffffffffc020068c:	a9868693          	addi	a3,a3,-1384 # ffffffffc0202120 <etext+0x266>
ffffffffc0200690:	00002617          	auipc	a2,0x2
ffffffffc0200694:	a9860613          	addi	a2,a2,-1384 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200698:	03800593          	li	a1,56
ffffffffc020069c:	00002517          	auipc	a0,0x2
ffffffffc02006a0:	aa450513          	addi	a0,a0,-1372 # ffffffffc0202140 <etext+0x286>
best_fit_alloc_pages(size_t n) {
ffffffffc02006a4:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02006a6:	b1dff0ef          	jal	ra,ffffffffc02001c2 <__panic>

ffffffffc02006aa <best_fit_check>:
}

// LAB2: below code is used to check the best fit allocation algorithm 
// NOTICE: You SHOULD NOT CHANGE basic_check, default_check functions!
static void
best_fit_check(void) {
ffffffffc02006aa:	715d                	addi	sp,sp,-80
ffffffffc02006ac:	e0a2                	sd	s0,64(sp)
    return listelm->next;
ffffffffc02006ae:	00006417          	auipc	s0,0x6
ffffffffc02006b2:	96a40413          	addi	s0,s0,-1686 # ffffffffc0206018 <free_area>
ffffffffc02006b6:	641c                	ld	a5,8(s0)
ffffffffc02006b8:	e486                	sd	ra,72(sp)
ffffffffc02006ba:	fc26                	sd	s1,56(sp)
ffffffffc02006bc:	f84a                	sd	s2,48(sp)
ffffffffc02006be:	f44e                	sd	s3,40(sp)
ffffffffc02006c0:	f052                	sd	s4,32(sp)
ffffffffc02006c2:	ec56                	sd	s5,24(sp)
ffffffffc02006c4:	e85a                	sd	s6,16(sp)
ffffffffc02006c6:	e45e                	sd	s7,8(sp)
ffffffffc02006c8:	e062                	sd	s8,0(sp)
    int score = 0 ,sumscore = 6;
    int count = 0, total = 0;
    list_entry_t *le = &free_list;
    while ((le = list_next(le)) != &free_list) {
ffffffffc02006ca:	26878963          	beq	a5,s0,ffffffffc020093c <best_fit_check+0x292>
    int count = 0, total = 0;
ffffffffc02006ce:	4481                	li	s1,0
ffffffffc02006d0:	4901                	li	s2,0
        struct Page *p = le2page(le, page_link);
        assert(PageProperty(p));
ffffffffc02006d2:	ff07b703          	ld	a4,-16(a5)
ffffffffc02006d6:	8b09                	andi	a4,a4,2
ffffffffc02006d8:	26070663          	beqz	a4,ffffffffc0200944 <best_fit_check+0x29a>
        count ++, total += p->property;
ffffffffc02006dc:	ff87a703          	lw	a4,-8(a5)
ffffffffc02006e0:	679c                	ld	a5,8(a5)
ffffffffc02006e2:	2905                	addiw	s2,s2,1
ffffffffc02006e4:	9cb9                	addw	s1,s1,a4
    while ((le = list_next(le)) != &free_list) {
ffffffffc02006e6:	fe8796e3          	bne	a5,s0,ffffffffc02006d2 <best_fit_check+0x28>
    }
    assert(total == nr_free_pages());
ffffffffc02006ea:	89a6                	mv	s3,s1
ffffffffc02006ec:	0fb000ef          	jal	ra,ffffffffc0200fe6 <nr_free_pages>
ffffffffc02006f0:	33351a63          	bne	a0,s3,ffffffffc0200a24 <best_fit_check+0x37a>
    assert((p0 = alloc_page()) != NULL);
ffffffffc02006f4:	4505                	li	a0,1
ffffffffc02006f6:	0d9000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02006fa:	8a2a                	mv	s4,a0
ffffffffc02006fc:	36050463          	beqz	a0,ffffffffc0200a64 <best_fit_check+0x3ba>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0200700:	4505                	li	a0,1
ffffffffc0200702:	0cd000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc0200706:	89aa                	mv	s3,a0
ffffffffc0200708:	32050e63          	beqz	a0,ffffffffc0200a44 <best_fit_check+0x39a>
    assert((p2 = alloc_page()) != NULL);
ffffffffc020070c:	4505                	li	a0,1
ffffffffc020070e:	0c1000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc0200712:	8aaa                	mv	s5,a0
ffffffffc0200714:	2c050863          	beqz	a0,ffffffffc02009e4 <best_fit_check+0x33a>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0200718:	253a0663          	beq	s4,s3,ffffffffc0200964 <best_fit_check+0x2ba>
ffffffffc020071c:	24aa0463          	beq	s4,a0,ffffffffc0200964 <best_fit_check+0x2ba>
ffffffffc0200720:	24a98263          	beq	s3,a0,ffffffffc0200964 <best_fit_check+0x2ba>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0200724:	000a2783          	lw	a5,0(s4)
ffffffffc0200728:	24079e63          	bnez	a5,ffffffffc0200984 <best_fit_check+0x2da>
ffffffffc020072c:	0009a783          	lw	a5,0(s3)
ffffffffc0200730:	24079a63          	bnez	a5,ffffffffc0200984 <best_fit_check+0x2da>
ffffffffc0200734:	411c                	lw	a5,0(a0)
ffffffffc0200736:	24079763          	bnez	a5,ffffffffc0200984 <best_fit_check+0x2da>
extern struct Page *pages;
extern size_t npage;
extern const size_t nbase;
extern uint64_t va_pa_offset;

static inline ppn_t page2ppn(struct Page *page) { return page - pages + nbase; }
ffffffffc020073a:	00006797          	auipc	a5,0x6
ffffffffc020073e:	9b67b783          	ld	a5,-1610(a5) # ffffffffc02060f0 <pages>
ffffffffc0200742:	40fa0733          	sub	a4,s4,a5
ffffffffc0200746:	870d                	srai	a4,a4,0x3
ffffffffc0200748:	00002597          	auipc	a1,0x2
ffffffffc020074c:	7485b583          	ld	a1,1864(a1) # ffffffffc0202e90 <error_string+0x38>
ffffffffc0200750:	02b70733          	mul	a4,a4,a1
ffffffffc0200754:	00002617          	auipc	a2,0x2
ffffffffc0200758:	74463603          	ld	a2,1860(a2) # ffffffffc0202e98 <nbase>
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc020075c:	00006697          	auipc	a3,0x6
ffffffffc0200760:	98c6b683          	ld	a3,-1652(a3) # ffffffffc02060e8 <npage>
ffffffffc0200764:	06b2                	slli	a3,a3,0xc
ffffffffc0200766:	9732                	add	a4,a4,a2

static inline uintptr_t page2pa(struct Page *page) {
    return page2ppn(page) << PGSHIFT;
ffffffffc0200768:	0732                	slli	a4,a4,0xc
ffffffffc020076a:	22d77d63          	bgeu	a4,a3,ffffffffc02009a4 <best_fit_check+0x2fa>
static inline ppn_t page2ppn(struct Page *page) { return page - pages + nbase; }
ffffffffc020076e:	40f98733          	sub	a4,s3,a5
ffffffffc0200772:	870d                	srai	a4,a4,0x3
ffffffffc0200774:	02b70733          	mul	a4,a4,a1
ffffffffc0200778:	9732                	add	a4,a4,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc020077a:	0732                	slli	a4,a4,0xc
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc020077c:	3ed77463          	bgeu	a4,a3,ffffffffc0200b64 <best_fit_check+0x4ba>
static inline ppn_t page2ppn(struct Page *page) { return page - pages + nbase; }
ffffffffc0200780:	40f507b3          	sub	a5,a0,a5
ffffffffc0200784:	878d                	srai	a5,a5,0x3
ffffffffc0200786:	02b787b3          	mul	a5,a5,a1
ffffffffc020078a:	97b2                	add	a5,a5,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc020078c:	07b2                	slli	a5,a5,0xc
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc020078e:	3ad7fb63          	bgeu	a5,a3,ffffffffc0200b44 <best_fit_check+0x49a>
    assert(alloc_page() == NULL);
ffffffffc0200792:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0200794:	00043c03          	ld	s8,0(s0)
ffffffffc0200798:	00843b83          	ld	s7,8(s0)
    unsigned int nr_free_store = nr_free;
ffffffffc020079c:	01042b03          	lw	s6,16(s0)
    elm->prev = elm->next = elm;
ffffffffc02007a0:	e400                	sd	s0,8(s0)
ffffffffc02007a2:	e000                	sd	s0,0(s0)
    nr_free = 0;
ffffffffc02007a4:	00006797          	auipc	a5,0x6
ffffffffc02007a8:	8807a223          	sw	zero,-1916(a5) # ffffffffc0206028 <free_area+0x10>
    assert(alloc_page() == NULL);
ffffffffc02007ac:	023000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02007b0:	36051a63          	bnez	a0,ffffffffc0200b24 <best_fit_check+0x47a>
    free_page(p0);
ffffffffc02007b4:	4585                	li	a1,1
ffffffffc02007b6:	8552                	mv	a0,s4
ffffffffc02007b8:	023000ef          	jal	ra,ffffffffc0200fda <free_pages>
    free_page(p1);
ffffffffc02007bc:	4585                	li	a1,1
ffffffffc02007be:	854e                	mv	a0,s3
ffffffffc02007c0:	01b000ef          	jal	ra,ffffffffc0200fda <free_pages>
    free_page(p2);
ffffffffc02007c4:	4585                	li	a1,1
ffffffffc02007c6:	8556                	mv	a0,s5
ffffffffc02007c8:	013000ef          	jal	ra,ffffffffc0200fda <free_pages>
    assert(nr_free == 3);
ffffffffc02007cc:	4818                	lw	a4,16(s0)
ffffffffc02007ce:	478d                	li	a5,3
ffffffffc02007d0:	32f71a63          	bne	a4,a5,ffffffffc0200b04 <best_fit_check+0x45a>
    assert((p0 = alloc_page()) != NULL);
ffffffffc02007d4:	4505                	li	a0,1
ffffffffc02007d6:	7f8000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02007da:	89aa                	mv	s3,a0
ffffffffc02007dc:	30050463          	beqz	a0,ffffffffc0200ae4 <best_fit_check+0x43a>
    assert((p1 = alloc_page()) != NULL);
ffffffffc02007e0:	4505                	li	a0,1
ffffffffc02007e2:	7ec000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02007e6:	8aaa                	mv	s5,a0
ffffffffc02007e8:	2c050e63          	beqz	a0,ffffffffc0200ac4 <best_fit_check+0x41a>
    assert((p2 = alloc_page()) != NULL);
ffffffffc02007ec:	4505                	li	a0,1
ffffffffc02007ee:	7e0000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02007f2:	8a2a                	mv	s4,a0
ffffffffc02007f4:	2a050863          	beqz	a0,ffffffffc0200aa4 <best_fit_check+0x3fa>
    assert(alloc_page() == NULL);
ffffffffc02007f8:	4505                	li	a0,1
ffffffffc02007fa:	7d4000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02007fe:	28051363          	bnez	a0,ffffffffc0200a84 <best_fit_check+0x3da>
    free_page(p0);
ffffffffc0200802:	4585                	li	a1,1
ffffffffc0200804:	854e                	mv	a0,s3
ffffffffc0200806:	7d4000ef          	jal	ra,ffffffffc0200fda <free_pages>
    assert(!list_empty(&free_list));
ffffffffc020080a:	641c                	ld	a5,8(s0)
ffffffffc020080c:	1a878c63          	beq	a5,s0,ffffffffc02009c4 <best_fit_check+0x31a>
    assert((p = alloc_page()) == p0);
ffffffffc0200810:	4505                	li	a0,1
ffffffffc0200812:	7bc000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc0200816:	52a99763          	bne	s3,a0,ffffffffc0200d44 <best_fit_check+0x69a>
    assert(alloc_page() == NULL);
ffffffffc020081a:	4505                	li	a0,1
ffffffffc020081c:	7b2000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc0200820:	50051263          	bnez	a0,ffffffffc0200d24 <best_fit_check+0x67a>
    assert(nr_free == 0);
ffffffffc0200824:	481c                	lw	a5,16(s0)
ffffffffc0200826:	4c079f63          	bnez	a5,ffffffffc0200d04 <best_fit_check+0x65a>
    free_page(p);
ffffffffc020082a:	854e                	mv	a0,s3
ffffffffc020082c:	4585                	li	a1,1
    free_list = free_list_store;
ffffffffc020082e:	01843023          	sd	s8,0(s0)
ffffffffc0200832:	01743423          	sd	s7,8(s0)
    nr_free = nr_free_store;
ffffffffc0200836:	01642823          	sw	s6,16(s0)
    free_page(p);
ffffffffc020083a:	7a0000ef          	jal	ra,ffffffffc0200fda <free_pages>
    free_page(p1);
ffffffffc020083e:	4585                	li	a1,1
ffffffffc0200840:	8556                	mv	a0,s5
ffffffffc0200842:	798000ef          	jal	ra,ffffffffc0200fda <free_pages>
    free_page(p2);
ffffffffc0200846:	4585                	li	a1,1
ffffffffc0200848:	8552                	mv	a0,s4
ffffffffc020084a:	790000ef          	jal	ra,ffffffffc0200fda <free_pages>

    #ifdef ucore_test
    score += 1;
    cprintf("grading: %d / %d points\n",score, sumscore);
    #endif
    struct Page *p0 = alloc_pages(5), *p1, *p2;
ffffffffc020084e:	4515                	li	a0,5
ffffffffc0200850:	77e000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc0200854:	89aa                	mv	s3,a0
    assert(p0 != NULL);
ffffffffc0200856:	48050763          	beqz	a0,ffffffffc0200ce4 <best_fit_check+0x63a>
    assert(!PageProperty(p0));
ffffffffc020085a:	651c                	ld	a5,8(a0)
ffffffffc020085c:	8b89                	andi	a5,a5,2
ffffffffc020085e:	46079363          	bnez	a5,ffffffffc0200cc4 <best_fit_check+0x61a>
    cprintf("grading: %d / %d points\n",score, sumscore);
    #endif
    list_entry_t free_list_store = free_list;
    list_init(&free_list);
    assert(list_empty(&free_list));
    assert(alloc_page() == NULL);
ffffffffc0200862:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0200864:	00043b03          	ld	s6,0(s0)
ffffffffc0200868:	00843a83          	ld	s5,8(s0)
ffffffffc020086c:	e000                	sd	s0,0(s0)
ffffffffc020086e:	e400                	sd	s0,8(s0)
    assert(alloc_page() == NULL);
ffffffffc0200870:	75e000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc0200874:	42051863          	bnez	a0,ffffffffc0200ca4 <best_fit_check+0x5fa>
    #endif
    unsigned int nr_free_store = nr_free;
    nr_free = 0;

    // * - - * -
    free_pages(p0 + 1, 2);
ffffffffc0200878:	4589                	li	a1,2
ffffffffc020087a:	02898513          	addi	a0,s3,40
    unsigned int nr_free_store = nr_free;
ffffffffc020087e:	01042b83          	lw	s7,16(s0)
    free_pages(p0 + 4, 1);
ffffffffc0200882:	0a098c13          	addi	s8,s3,160
    nr_free = 0;
ffffffffc0200886:	00005797          	auipc	a5,0x5
ffffffffc020088a:	7a07a123          	sw	zero,1954(a5) # ffffffffc0206028 <free_area+0x10>
    free_pages(p0 + 1, 2);
ffffffffc020088e:	74c000ef          	jal	ra,ffffffffc0200fda <free_pages>
    free_pages(p0 + 4, 1);
ffffffffc0200892:	8562                	mv	a0,s8
ffffffffc0200894:	4585                	li	a1,1
ffffffffc0200896:	744000ef          	jal	ra,ffffffffc0200fda <free_pages>
    assert(alloc_pages(4) == NULL);
ffffffffc020089a:	4511                	li	a0,4
ffffffffc020089c:	732000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02008a0:	3e051263          	bnez	a0,ffffffffc0200c84 <best_fit_check+0x5da>
    assert(PageProperty(p0 + 1) && p0[1].property == 2);
ffffffffc02008a4:	0309b783          	ld	a5,48(s3)
ffffffffc02008a8:	8b89                	andi	a5,a5,2
ffffffffc02008aa:	3a078d63          	beqz	a5,ffffffffc0200c64 <best_fit_check+0x5ba>
ffffffffc02008ae:	0389a703          	lw	a4,56(s3)
ffffffffc02008b2:	4789                	li	a5,2
ffffffffc02008b4:	3af71863          	bne	a4,a5,ffffffffc0200c64 <best_fit_check+0x5ba>
    // * - - * *
    assert((p1 = alloc_pages(1)) != NULL);
ffffffffc02008b8:	4505                	li	a0,1
ffffffffc02008ba:	714000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02008be:	8a2a                	mv	s4,a0
ffffffffc02008c0:	38050263          	beqz	a0,ffffffffc0200c44 <best_fit_check+0x59a>
    assert(alloc_pages(2) != NULL);      // best fit feature
ffffffffc02008c4:	4509                	li	a0,2
ffffffffc02008c6:	708000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02008ca:	34050d63          	beqz	a0,ffffffffc0200c24 <best_fit_check+0x57a>
    assert(p0 + 4 == p1);
ffffffffc02008ce:	334c1b63          	bne	s8,s4,ffffffffc0200c04 <best_fit_check+0x55a>
    #ifdef ucore_test
    score += 1;
    cprintf("grading: %d / %d points\n",score, sumscore);
    #endif
    p2 = p0 + 1;
    free_pages(p0, 5);
ffffffffc02008d2:	854e                	mv	a0,s3
ffffffffc02008d4:	4595                	li	a1,5
ffffffffc02008d6:	704000ef          	jal	ra,ffffffffc0200fda <free_pages>
    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc02008da:	4515                	li	a0,5
ffffffffc02008dc:	6f2000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02008e0:	89aa                	mv	s3,a0
ffffffffc02008e2:	30050163          	beqz	a0,ffffffffc0200be4 <best_fit_check+0x53a>
    assert(alloc_page() == NULL);
ffffffffc02008e6:	4505                	li	a0,1
ffffffffc02008e8:	6e6000ef          	jal	ra,ffffffffc0200fce <alloc_pages>
ffffffffc02008ec:	2c051c63          	bnez	a0,ffffffffc0200bc4 <best_fit_check+0x51a>

    #ifdef ucore_test
    score += 1;
    cprintf("grading: %d / %d points\n",score, sumscore);
    #endif
    assert(nr_free == 0);
ffffffffc02008f0:	481c                	lw	a5,16(s0)
ffffffffc02008f2:	2a079963          	bnez	a5,ffffffffc0200ba4 <best_fit_check+0x4fa>
    nr_free = nr_free_store;

    free_list = free_list_store;
    free_pages(p0, 5);
ffffffffc02008f6:	4595                	li	a1,5
ffffffffc02008f8:	854e                	mv	a0,s3
    nr_free = nr_free_store;
ffffffffc02008fa:	01742823          	sw	s7,16(s0)
    free_list = free_list_store;
ffffffffc02008fe:	01643023          	sd	s6,0(s0)
ffffffffc0200902:	01543423          	sd	s5,8(s0)
    free_pages(p0, 5);
ffffffffc0200906:	6d4000ef          	jal	ra,ffffffffc0200fda <free_pages>
    return listelm->next;
ffffffffc020090a:	641c                	ld	a5,8(s0)

    le = &free_list;
    while ((le = list_next(le)) != &free_list) {
ffffffffc020090c:	00878963          	beq	a5,s0,ffffffffc020091e <best_fit_check+0x274>
        struct Page *p = le2page(le, page_link);
        count --, total -= p->property;
ffffffffc0200910:	ff87a703          	lw	a4,-8(a5)
ffffffffc0200914:	679c                	ld	a5,8(a5)
ffffffffc0200916:	397d                	addiw	s2,s2,-1
ffffffffc0200918:	9c99                	subw	s1,s1,a4
    while ((le = list_next(le)) != &free_list) {
ffffffffc020091a:	fe879be3          	bne	a5,s0,ffffffffc0200910 <best_fit_check+0x266>
    }
    assert(count == 0);
ffffffffc020091e:	26091363          	bnez	s2,ffffffffc0200b84 <best_fit_check+0x4da>
    assert(total == 0);
ffffffffc0200922:	e0ed                	bnez	s1,ffffffffc0200a04 <best_fit_check+0x35a>
    #ifdef ucore_test
    score += 1;
    cprintf("grading: %d / %d points\n",score, sumscore);
    #endif
}
ffffffffc0200924:	60a6                	ld	ra,72(sp)
ffffffffc0200926:	6406                	ld	s0,64(sp)
ffffffffc0200928:	74e2                	ld	s1,56(sp)
ffffffffc020092a:	7942                	ld	s2,48(sp)
ffffffffc020092c:	79a2                	ld	s3,40(sp)
ffffffffc020092e:	7a02                	ld	s4,32(sp)
ffffffffc0200930:	6ae2                	ld	s5,24(sp)
ffffffffc0200932:	6b42                	ld	s6,16(sp)
ffffffffc0200934:	6ba2                	ld	s7,8(sp)
ffffffffc0200936:	6c02                	ld	s8,0(sp)
ffffffffc0200938:	6161                	addi	sp,sp,80
ffffffffc020093a:	8082                	ret
    while ((le = list_next(le)) != &free_list) {
ffffffffc020093c:	4981                	li	s3,0
    int count = 0, total = 0;
ffffffffc020093e:	4481                	li	s1,0
ffffffffc0200940:	4901                	li	s2,0
ffffffffc0200942:	b36d                	j	ffffffffc02006ec <best_fit_check+0x42>
        assert(PageProperty(p));
ffffffffc0200944:	00002697          	auipc	a3,0x2
ffffffffc0200948:	81468693          	addi	a3,a3,-2028 # ffffffffc0202158 <etext+0x29e>
ffffffffc020094c:	00001617          	auipc	a2,0x1
ffffffffc0200950:	7dc60613          	addi	a2,a2,2012 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200954:	0dd00593          	li	a1,221
ffffffffc0200958:	00001517          	auipc	a0,0x1
ffffffffc020095c:	7e850513          	addi	a0,a0,2024 # ffffffffc0202140 <etext+0x286>
ffffffffc0200960:	863ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0200964:	00002697          	auipc	a3,0x2
ffffffffc0200968:	88468693          	addi	a3,a3,-1916 # ffffffffc02021e8 <etext+0x32e>
ffffffffc020096c:	00001617          	auipc	a2,0x1
ffffffffc0200970:	7bc60613          	addi	a2,a2,1980 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200974:	0a900593          	li	a1,169
ffffffffc0200978:	00001517          	auipc	a0,0x1
ffffffffc020097c:	7c850513          	addi	a0,a0,1992 # ffffffffc0202140 <etext+0x286>
ffffffffc0200980:	843ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0200984:	00002697          	auipc	a3,0x2
ffffffffc0200988:	88c68693          	addi	a3,a3,-1908 # ffffffffc0202210 <etext+0x356>
ffffffffc020098c:	00001617          	auipc	a2,0x1
ffffffffc0200990:	79c60613          	addi	a2,a2,1948 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200994:	0aa00593          	li	a1,170
ffffffffc0200998:	00001517          	auipc	a0,0x1
ffffffffc020099c:	7a850513          	addi	a0,a0,1960 # ffffffffc0202140 <etext+0x286>
ffffffffc02009a0:	823ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc02009a4:	00002697          	auipc	a3,0x2
ffffffffc02009a8:	8ac68693          	addi	a3,a3,-1876 # ffffffffc0202250 <etext+0x396>
ffffffffc02009ac:	00001617          	auipc	a2,0x1
ffffffffc02009b0:	77c60613          	addi	a2,a2,1916 # ffffffffc0202128 <etext+0x26e>
ffffffffc02009b4:	0ac00593          	li	a1,172
ffffffffc02009b8:	00001517          	auipc	a0,0x1
ffffffffc02009bc:	78850513          	addi	a0,a0,1928 # ffffffffc0202140 <etext+0x286>
ffffffffc02009c0:	803ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(!list_empty(&free_list));
ffffffffc02009c4:	00002697          	auipc	a3,0x2
ffffffffc02009c8:	91468693          	addi	a3,a3,-1772 # ffffffffc02022d8 <etext+0x41e>
ffffffffc02009cc:	00001617          	auipc	a2,0x1
ffffffffc02009d0:	75c60613          	addi	a2,a2,1884 # ffffffffc0202128 <etext+0x26e>
ffffffffc02009d4:	0c500593          	li	a1,197
ffffffffc02009d8:	00001517          	auipc	a0,0x1
ffffffffc02009dc:	76850513          	addi	a0,a0,1896 # ffffffffc0202140 <etext+0x286>
ffffffffc02009e0:	fe2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc02009e4:	00001697          	auipc	a3,0x1
ffffffffc02009e8:	7e468693          	addi	a3,a3,2020 # ffffffffc02021c8 <etext+0x30e>
ffffffffc02009ec:	00001617          	auipc	a2,0x1
ffffffffc02009f0:	73c60613          	addi	a2,a2,1852 # ffffffffc0202128 <etext+0x26e>
ffffffffc02009f4:	0a700593          	li	a1,167
ffffffffc02009f8:	00001517          	auipc	a0,0x1
ffffffffc02009fc:	74850513          	addi	a0,a0,1864 # ffffffffc0202140 <etext+0x286>
ffffffffc0200a00:	fc2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(total == 0);
ffffffffc0200a04:	00002697          	auipc	a3,0x2
ffffffffc0200a08:	a0468693          	addi	a3,a3,-1532 # ffffffffc0202408 <etext+0x54e>
ffffffffc0200a0c:	00001617          	auipc	a2,0x1
ffffffffc0200a10:	71c60613          	addi	a2,a2,1820 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200a14:	11f00593          	li	a1,287
ffffffffc0200a18:	00001517          	auipc	a0,0x1
ffffffffc0200a1c:	72850513          	addi	a0,a0,1832 # ffffffffc0202140 <etext+0x286>
ffffffffc0200a20:	fa2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(total == nr_free_pages());
ffffffffc0200a24:	00001697          	auipc	a3,0x1
ffffffffc0200a28:	74468693          	addi	a3,a3,1860 # ffffffffc0202168 <etext+0x2ae>
ffffffffc0200a2c:	00001617          	auipc	a2,0x1
ffffffffc0200a30:	6fc60613          	addi	a2,a2,1788 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200a34:	0e000593          	li	a1,224
ffffffffc0200a38:	00001517          	auipc	a0,0x1
ffffffffc0200a3c:	70850513          	addi	a0,a0,1800 # ffffffffc0202140 <etext+0x286>
ffffffffc0200a40:	f82ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0200a44:	00001697          	auipc	a3,0x1
ffffffffc0200a48:	76468693          	addi	a3,a3,1892 # ffffffffc02021a8 <etext+0x2ee>
ffffffffc0200a4c:	00001617          	auipc	a2,0x1
ffffffffc0200a50:	6dc60613          	addi	a2,a2,1756 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200a54:	0a600593          	li	a1,166
ffffffffc0200a58:	00001517          	auipc	a0,0x1
ffffffffc0200a5c:	6e850513          	addi	a0,a0,1768 # ffffffffc0202140 <etext+0x286>
ffffffffc0200a60:	f62ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0200a64:	00001697          	auipc	a3,0x1
ffffffffc0200a68:	72468693          	addi	a3,a3,1828 # ffffffffc0202188 <etext+0x2ce>
ffffffffc0200a6c:	00001617          	auipc	a2,0x1
ffffffffc0200a70:	6bc60613          	addi	a2,a2,1724 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200a74:	0a500593          	li	a1,165
ffffffffc0200a78:	00001517          	auipc	a0,0x1
ffffffffc0200a7c:	6c850513          	addi	a0,a0,1736 # ffffffffc0202140 <etext+0x286>
ffffffffc0200a80:	f42ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0200a84:	00002697          	auipc	a3,0x2
ffffffffc0200a88:	82c68693          	addi	a3,a3,-2004 # ffffffffc02022b0 <etext+0x3f6>
ffffffffc0200a8c:	00001617          	auipc	a2,0x1
ffffffffc0200a90:	69c60613          	addi	a2,a2,1692 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200a94:	0c200593          	li	a1,194
ffffffffc0200a98:	00001517          	auipc	a0,0x1
ffffffffc0200a9c:	6a850513          	addi	a0,a0,1704 # ffffffffc0202140 <etext+0x286>
ffffffffc0200aa0:	f22ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0200aa4:	00001697          	auipc	a3,0x1
ffffffffc0200aa8:	72468693          	addi	a3,a3,1828 # ffffffffc02021c8 <etext+0x30e>
ffffffffc0200aac:	00001617          	auipc	a2,0x1
ffffffffc0200ab0:	67c60613          	addi	a2,a2,1660 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200ab4:	0c000593          	li	a1,192
ffffffffc0200ab8:	00001517          	auipc	a0,0x1
ffffffffc0200abc:	68850513          	addi	a0,a0,1672 # ffffffffc0202140 <etext+0x286>
ffffffffc0200ac0:	f02ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0200ac4:	00001697          	auipc	a3,0x1
ffffffffc0200ac8:	6e468693          	addi	a3,a3,1764 # ffffffffc02021a8 <etext+0x2ee>
ffffffffc0200acc:	00001617          	auipc	a2,0x1
ffffffffc0200ad0:	65c60613          	addi	a2,a2,1628 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200ad4:	0bf00593          	li	a1,191
ffffffffc0200ad8:	00001517          	auipc	a0,0x1
ffffffffc0200adc:	66850513          	addi	a0,a0,1640 # ffffffffc0202140 <etext+0x286>
ffffffffc0200ae0:	ee2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0200ae4:	00001697          	auipc	a3,0x1
ffffffffc0200ae8:	6a468693          	addi	a3,a3,1700 # ffffffffc0202188 <etext+0x2ce>
ffffffffc0200aec:	00001617          	auipc	a2,0x1
ffffffffc0200af0:	63c60613          	addi	a2,a2,1596 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200af4:	0be00593          	li	a1,190
ffffffffc0200af8:	00001517          	auipc	a0,0x1
ffffffffc0200afc:	64850513          	addi	a0,a0,1608 # ffffffffc0202140 <etext+0x286>
ffffffffc0200b00:	ec2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(nr_free == 3);
ffffffffc0200b04:	00001697          	auipc	a3,0x1
ffffffffc0200b08:	7c468693          	addi	a3,a3,1988 # ffffffffc02022c8 <etext+0x40e>
ffffffffc0200b0c:	00001617          	auipc	a2,0x1
ffffffffc0200b10:	61c60613          	addi	a2,a2,1564 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200b14:	0bc00593          	li	a1,188
ffffffffc0200b18:	00001517          	auipc	a0,0x1
ffffffffc0200b1c:	62850513          	addi	a0,a0,1576 # ffffffffc0202140 <etext+0x286>
ffffffffc0200b20:	ea2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0200b24:	00001697          	auipc	a3,0x1
ffffffffc0200b28:	78c68693          	addi	a3,a3,1932 # ffffffffc02022b0 <etext+0x3f6>
ffffffffc0200b2c:	00001617          	auipc	a2,0x1
ffffffffc0200b30:	5fc60613          	addi	a2,a2,1532 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200b34:	0b700593          	li	a1,183
ffffffffc0200b38:	00001517          	auipc	a0,0x1
ffffffffc0200b3c:	60850513          	addi	a0,a0,1544 # ffffffffc0202140 <etext+0x286>
ffffffffc0200b40:	e82ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc0200b44:	00001697          	auipc	a3,0x1
ffffffffc0200b48:	74c68693          	addi	a3,a3,1868 # ffffffffc0202290 <etext+0x3d6>
ffffffffc0200b4c:	00001617          	auipc	a2,0x1
ffffffffc0200b50:	5dc60613          	addi	a2,a2,1500 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200b54:	0ae00593          	li	a1,174
ffffffffc0200b58:	00001517          	auipc	a0,0x1
ffffffffc0200b5c:	5e850513          	addi	a0,a0,1512 # ffffffffc0202140 <etext+0x286>
ffffffffc0200b60:	e62ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc0200b64:	00001697          	auipc	a3,0x1
ffffffffc0200b68:	70c68693          	addi	a3,a3,1804 # ffffffffc0202270 <etext+0x3b6>
ffffffffc0200b6c:	00001617          	auipc	a2,0x1
ffffffffc0200b70:	5bc60613          	addi	a2,a2,1468 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200b74:	0ad00593          	li	a1,173
ffffffffc0200b78:	00001517          	auipc	a0,0x1
ffffffffc0200b7c:	5c850513          	addi	a0,a0,1480 # ffffffffc0202140 <etext+0x286>
ffffffffc0200b80:	e42ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(count == 0);
ffffffffc0200b84:	00002697          	auipc	a3,0x2
ffffffffc0200b88:	87468693          	addi	a3,a3,-1932 # ffffffffc02023f8 <etext+0x53e>
ffffffffc0200b8c:	00001617          	auipc	a2,0x1
ffffffffc0200b90:	59c60613          	addi	a2,a2,1436 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200b94:	11e00593          	li	a1,286
ffffffffc0200b98:	00001517          	auipc	a0,0x1
ffffffffc0200b9c:	5a850513          	addi	a0,a0,1448 # ffffffffc0202140 <etext+0x286>
ffffffffc0200ba0:	e22ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(nr_free == 0);
ffffffffc0200ba4:	00001697          	auipc	a3,0x1
ffffffffc0200ba8:	76c68693          	addi	a3,a3,1900 # ffffffffc0202310 <etext+0x456>
ffffffffc0200bac:	00001617          	auipc	a2,0x1
ffffffffc0200bb0:	57c60613          	addi	a2,a2,1404 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200bb4:	11300593          	li	a1,275
ffffffffc0200bb8:	00001517          	auipc	a0,0x1
ffffffffc0200bbc:	58850513          	addi	a0,a0,1416 # ffffffffc0202140 <etext+0x286>
ffffffffc0200bc0:	e02ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0200bc4:	00001697          	auipc	a3,0x1
ffffffffc0200bc8:	6ec68693          	addi	a3,a3,1772 # ffffffffc02022b0 <etext+0x3f6>
ffffffffc0200bcc:	00001617          	auipc	a2,0x1
ffffffffc0200bd0:	55c60613          	addi	a2,a2,1372 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200bd4:	10d00593          	li	a1,269
ffffffffc0200bd8:	00001517          	auipc	a0,0x1
ffffffffc0200bdc:	56850513          	addi	a0,a0,1384 # ffffffffc0202140 <etext+0x286>
ffffffffc0200be0:	de2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc0200be4:	00001697          	auipc	a3,0x1
ffffffffc0200be8:	7f468693          	addi	a3,a3,2036 # ffffffffc02023d8 <etext+0x51e>
ffffffffc0200bec:	00001617          	auipc	a2,0x1
ffffffffc0200bf0:	53c60613          	addi	a2,a2,1340 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200bf4:	10c00593          	li	a1,268
ffffffffc0200bf8:	00001517          	auipc	a0,0x1
ffffffffc0200bfc:	54850513          	addi	a0,a0,1352 # ffffffffc0202140 <etext+0x286>
ffffffffc0200c00:	dc2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(p0 + 4 == p1);
ffffffffc0200c04:	00001697          	auipc	a3,0x1
ffffffffc0200c08:	7c468693          	addi	a3,a3,1988 # ffffffffc02023c8 <etext+0x50e>
ffffffffc0200c0c:	00001617          	auipc	a2,0x1
ffffffffc0200c10:	51c60613          	addi	a2,a2,1308 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200c14:	10400593          	li	a1,260
ffffffffc0200c18:	00001517          	auipc	a0,0x1
ffffffffc0200c1c:	52850513          	addi	a0,a0,1320 # ffffffffc0202140 <etext+0x286>
ffffffffc0200c20:	da2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(alloc_pages(2) != NULL);      // best fit feature
ffffffffc0200c24:	00001697          	auipc	a3,0x1
ffffffffc0200c28:	78c68693          	addi	a3,a3,1932 # ffffffffc02023b0 <etext+0x4f6>
ffffffffc0200c2c:	00001617          	auipc	a2,0x1
ffffffffc0200c30:	4fc60613          	addi	a2,a2,1276 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200c34:	10300593          	li	a1,259
ffffffffc0200c38:	00001517          	auipc	a0,0x1
ffffffffc0200c3c:	50850513          	addi	a0,a0,1288 # ffffffffc0202140 <etext+0x286>
ffffffffc0200c40:	d82ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p1 = alloc_pages(1)) != NULL);
ffffffffc0200c44:	00001697          	auipc	a3,0x1
ffffffffc0200c48:	74c68693          	addi	a3,a3,1868 # ffffffffc0202390 <etext+0x4d6>
ffffffffc0200c4c:	00001617          	auipc	a2,0x1
ffffffffc0200c50:	4dc60613          	addi	a2,a2,1244 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200c54:	10200593          	li	a1,258
ffffffffc0200c58:	00001517          	auipc	a0,0x1
ffffffffc0200c5c:	4e850513          	addi	a0,a0,1256 # ffffffffc0202140 <etext+0x286>
ffffffffc0200c60:	d62ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(PageProperty(p0 + 1) && p0[1].property == 2);
ffffffffc0200c64:	00001697          	auipc	a3,0x1
ffffffffc0200c68:	6fc68693          	addi	a3,a3,1788 # ffffffffc0202360 <etext+0x4a6>
ffffffffc0200c6c:	00001617          	auipc	a2,0x1
ffffffffc0200c70:	4bc60613          	addi	a2,a2,1212 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200c74:	10000593          	li	a1,256
ffffffffc0200c78:	00001517          	auipc	a0,0x1
ffffffffc0200c7c:	4c850513          	addi	a0,a0,1224 # ffffffffc0202140 <etext+0x286>
ffffffffc0200c80:	d42ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(alloc_pages(4) == NULL);
ffffffffc0200c84:	00001697          	auipc	a3,0x1
ffffffffc0200c88:	6c468693          	addi	a3,a3,1732 # ffffffffc0202348 <etext+0x48e>
ffffffffc0200c8c:	00001617          	auipc	a2,0x1
ffffffffc0200c90:	49c60613          	addi	a2,a2,1180 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200c94:	0ff00593          	li	a1,255
ffffffffc0200c98:	00001517          	auipc	a0,0x1
ffffffffc0200c9c:	4a850513          	addi	a0,a0,1192 # ffffffffc0202140 <etext+0x286>
ffffffffc0200ca0:	d22ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0200ca4:	00001697          	auipc	a3,0x1
ffffffffc0200ca8:	60c68693          	addi	a3,a3,1548 # ffffffffc02022b0 <etext+0x3f6>
ffffffffc0200cac:	00001617          	auipc	a2,0x1
ffffffffc0200cb0:	47c60613          	addi	a2,a2,1148 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200cb4:	0f300593          	li	a1,243
ffffffffc0200cb8:	00001517          	auipc	a0,0x1
ffffffffc0200cbc:	48850513          	addi	a0,a0,1160 # ffffffffc0202140 <etext+0x286>
ffffffffc0200cc0:	d02ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(!PageProperty(p0));
ffffffffc0200cc4:	00001697          	auipc	a3,0x1
ffffffffc0200cc8:	66c68693          	addi	a3,a3,1644 # ffffffffc0202330 <etext+0x476>
ffffffffc0200ccc:	00001617          	auipc	a2,0x1
ffffffffc0200cd0:	45c60613          	addi	a2,a2,1116 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200cd4:	0ea00593          	li	a1,234
ffffffffc0200cd8:	00001517          	auipc	a0,0x1
ffffffffc0200cdc:	46850513          	addi	a0,a0,1128 # ffffffffc0202140 <etext+0x286>
ffffffffc0200ce0:	ce2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(p0 != NULL);
ffffffffc0200ce4:	00001697          	auipc	a3,0x1
ffffffffc0200ce8:	63c68693          	addi	a3,a3,1596 # ffffffffc0202320 <etext+0x466>
ffffffffc0200cec:	00001617          	auipc	a2,0x1
ffffffffc0200cf0:	43c60613          	addi	a2,a2,1084 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200cf4:	0e900593          	li	a1,233
ffffffffc0200cf8:	00001517          	auipc	a0,0x1
ffffffffc0200cfc:	44850513          	addi	a0,a0,1096 # ffffffffc0202140 <etext+0x286>
ffffffffc0200d00:	cc2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(nr_free == 0);
ffffffffc0200d04:	00001697          	auipc	a3,0x1
ffffffffc0200d08:	60c68693          	addi	a3,a3,1548 # ffffffffc0202310 <etext+0x456>
ffffffffc0200d0c:	00001617          	auipc	a2,0x1
ffffffffc0200d10:	41c60613          	addi	a2,a2,1052 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200d14:	0cb00593          	li	a1,203
ffffffffc0200d18:	00001517          	auipc	a0,0x1
ffffffffc0200d1c:	42850513          	addi	a0,a0,1064 # ffffffffc0202140 <etext+0x286>
ffffffffc0200d20:	ca2ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(alloc_page() == NULL);
ffffffffc0200d24:	00001697          	auipc	a3,0x1
ffffffffc0200d28:	58c68693          	addi	a3,a3,1420 # ffffffffc02022b0 <etext+0x3f6>
ffffffffc0200d2c:	00001617          	auipc	a2,0x1
ffffffffc0200d30:	3fc60613          	addi	a2,a2,1020 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200d34:	0c900593          	li	a1,201
ffffffffc0200d38:	00001517          	auipc	a0,0x1
ffffffffc0200d3c:	40850513          	addi	a0,a0,1032 # ffffffffc0202140 <etext+0x286>
ffffffffc0200d40:	c82ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert((p = alloc_page()) == p0);
ffffffffc0200d44:	00001697          	auipc	a3,0x1
ffffffffc0200d48:	5ac68693          	addi	a3,a3,1452 # ffffffffc02022f0 <etext+0x436>
ffffffffc0200d4c:	00001617          	auipc	a2,0x1
ffffffffc0200d50:	3dc60613          	addi	a2,a2,988 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200d54:	0c800593          	li	a1,200
ffffffffc0200d58:	00001517          	auipc	a0,0x1
ffffffffc0200d5c:	3e850513          	addi	a0,a0,1000 # ffffffffc0202140 <etext+0x286>
ffffffffc0200d60:	c62ff0ef          	jal	ra,ffffffffc02001c2 <__panic>

ffffffffc0200d64 <best_fit_free_pages>:
best_fit_free_pages(struct Page *base, size_t n) {
ffffffffc0200d64:	1141                	addi	sp,sp,-16
ffffffffc0200d66:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc0200d68:	14058c63          	beqz	a1,ffffffffc0200ec0 <best_fit_free_pages+0x15c>
    for (; p != base + n; p ++) {
ffffffffc0200d6c:	00259693          	slli	a3,a1,0x2
ffffffffc0200d70:	96ae                	add	a3,a3,a1
ffffffffc0200d72:	068e                	slli	a3,a3,0x3
ffffffffc0200d74:	96aa                	add	a3,a3,a0
ffffffffc0200d76:	87aa                	mv	a5,a0
ffffffffc0200d78:	00d50e63          	beq	a0,a3,ffffffffc0200d94 <best_fit_free_pages+0x30>
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc0200d7c:	6798                	ld	a4,8(a5)
ffffffffc0200d7e:	8b0d                	andi	a4,a4,3
ffffffffc0200d80:	12071063          	bnez	a4,ffffffffc0200ea0 <best_fit_free_pages+0x13c>
        p->flags = 0;
ffffffffc0200d84:	0007b423          	sd	zero,8(a5)



static inline int page_ref(struct Page *page) { return page->ref; }

static inline void set_page_ref(struct Page *page, int val) { page->ref = val; }
ffffffffc0200d88:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p ++) {
ffffffffc0200d8c:	02878793          	addi	a5,a5,40
ffffffffc0200d90:	fed796e3          	bne	a5,a3,ffffffffc0200d7c <best_fit_free_pages+0x18>
    SetPageProperty(base);
ffffffffc0200d94:	00853883          	ld	a7,8(a0)
    nr_free += n;
ffffffffc0200d98:	00005697          	auipc	a3,0x5
ffffffffc0200d9c:	28068693          	addi	a3,a3,640 # ffffffffc0206018 <free_area>
ffffffffc0200da0:	4a98                	lw	a4,16(a3)
    base->property = n;
ffffffffc0200da2:	2581                	sext.w	a1,a1
    SetPageProperty(base);
ffffffffc0200da4:	0028e613          	ori	a2,a7,2
    return list->next == list;
ffffffffc0200da8:	669c                	ld	a5,8(a3)
    base->property = n;
ffffffffc0200daa:	c90c                	sw	a1,16(a0)
    SetPageProperty(base);
ffffffffc0200dac:	e510                	sd	a2,8(a0)
    nr_free += n;
ffffffffc0200dae:	9f2d                	addw	a4,a4,a1
ffffffffc0200db0:	ca98                	sw	a4,16(a3)
        list_add(&free_list, &(base->page_link));
ffffffffc0200db2:	01850613          	addi	a2,a0,24
    if (list_empty(&free_list)) {
ffffffffc0200db6:	0ad78b63          	beq	a5,a3,ffffffffc0200e6c <best_fit_free_pages+0x108>
            struct Page* page = le2page(le, page_link);
ffffffffc0200dba:	fe878713          	addi	a4,a5,-24
ffffffffc0200dbe:	0006b303          	ld	t1,0(a3)
    if (list_empty(&free_list)) {
ffffffffc0200dc2:	4801                	li	a6,0
            if (base < page) {
ffffffffc0200dc4:	00e56a63          	bltu	a0,a4,ffffffffc0200dd8 <best_fit_free_pages+0x74>
    return listelm->next;
ffffffffc0200dc8:	6798                	ld	a4,8(a5)
            } else if (list_next(le) == &free_list) {
ffffffffc0200dca:	06d70563          	beq	a4,a3,ffffffffc0200e34 <best_fit_free_pages+0xd0>
    for (; p != base + n; p ++) {
ffffffffc0200dce:	87ba                	mv	a5,a4
            struct Page* page = le2page(le, page_link);
ffffffffc0200dd0:	fe878713          	addi	a4,a5,-24
            if (base < page) {
ffffffffc0200dd4:	fee57ae3          	bgeu	a0,a4,ffffffffc0200dc8 <best_fit_free_pages+0x64>
ffffffffc0200dd8:	00080463          	beqz	a6,ffffffffc0200de0 <best_fit_free_pages+0x7c>
ffffffffc0200ddc:	0066b023          	sd	t1,0(a3)
    __list_add(elm, listelm->prev, listelm);
ffffffffc0200de0:	0007b803          	ld	a6,0(a5)
    prev->next = next->prev = elm;
ffffffffc0200de4:	e390                	sd	a2,0(a5)
ffffffffc0200de6:	00c83423          	sd	a2,8(a6)
    elm->next = next;
ffffffffc0200dea:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0200dec:	01053c23          	sd	a6,24(a0)
    if (le != &free_list) {
ffffffffc0200df0:	02d80463          	beq	a6,a3,ffffffffc0200e18 <best_fit_free_pages+0xb4>
        if (p + p->property == base) {
ffffffffc0200df4:	ff882e03          	lw	t3,-8(a6)
        p = le2page(le, page_link);
ffffffffc0200df8:	fe880313          	addi	t1,a6,-24
        if (p + p->property == base) {
ffffffffc0200dfc:	020e1613          	slli	a2,t3,0x20
ffffffffc0200e00:	9201                	srli	a2,a2,0x20
ffffffffc0200e02:	00261713          	slli	a4,a2,0x2
ffffffffc0200e06:	9732                	add	a4,a4,a2
ffffffffc0200e08:	070e                	slli	a4,a4,0x3
ffffffffc0200e0a:	971a                	add	a4,a4,t1
ffffffffc0200e0c:	02e50e63          	beq	a0,a4,ffffffffc0200e48 <best_fit_free_pages+0xe4>
    if (le != &free_list) {
ffffffffc0200e10:	00d78f63          	beq	a5,a3,ffffffffc0200e2e <best_fit_free_pages+0xca>
ffffffffc0200e14:	fe878713          	addi	a4,a5,-24
        if (base + base->property == p) {
ffffffffc0200e18:	490c                	lw	a1,16(a0)
ffffffffc0200e1a:	02059613          	slli	a2,a1,0x20
ffffffffc0200e1e:	9201                	srli	a2,a2,0x20
ffffffffc0200e20:	00261693          	slli	a3,a2,0x2
ffffffffc0200e24:	96b2                	add	a3,a3,a2
ffffffffc0200e26:	068e                	slli	a3,a3,0x3
ffffffffc0200e28:	96aa                	add	a3,a3,a0
ffffffffc0200e2a:	04d70863          	beq	a4,a3,ffffffffc0200e7a <best_fit_free_pages+0x116>
}
ffffffffc0200e2e:	60a2                	ld	ra,8(sp)
ffffffffc0200e30:	0141                	addi	sp,sp,16
ffffffffc0200e32:	8082                	ret
    prev->next = next->prev = elm;
ffffffffc0200e34:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc0200e36:	f114                	sd	a3,32(a0)
    return listelm->next;
ffffffffc0200e38:	6798                	ld	a4,8(a5)
    elm->prev = prev;
ffffffffc0200e3a:	ed1c                	sd	a5,24(a0)
        while ((le = list_next(le)) != &free_list) {
ffffffffc0200e3c:	02d70463          	beq	a4,a3,ffffffffc0200e64 <best_fit_free_pages+0x100>
    prev->next = next->prev = elm;
ffffffffc0200e40:	8332                	mv	t1,a2
ffffffffc0200e42:	4805                	li	a6,1
    for (; p != base + n; p ++) {
ffffffffc0200e44:	87ba                	mv	a5,a4
ffffffffc0200e46:	b769                	j	ffffffffc0200dd0 <best_fit_free_pages+0x6c>
            p->property += base->property;
ffffffffc0200e48:	01c585bb          	addw	a1,a1,t3
ffffffffc0200e4c:	feb82c23          	sw	a1,-8(a6)
            ClearPageProperty(base);
ffffffffc0200e50:	ffd8f893          	andi	a7,a7,-3
ffffffffc0200e54:	01153423          	sd	a7,8(a0)
    prev->next = next;
ffffffffc0200e58:	00f83423          	sd	a5,8(a6)
    next->prev = prev;
ffffffffc0200e5c:	0107b023          	sd	a6,0(a5)
            base = p;
ffffffffc0200e60:	851a                	mv	a0,t1
ffffffffc0200e62:	b77d                	j	ffffffffc0200e10 <best_fit_free_pages+0xac>
        while ((le = list_next(le)) != &free_list) {
ffffffffc0200e64:	883e                	mv	a6,a5
ffffffffc0200e66:	e290                	sd	a2,0(a3)
ffffffffc0200e68:	87b6                	mv	a5,a3
ffffffffc0200e6a:	b769                	j	ffffffffc0200df4 <best_fit_free_pages+0x90>
}
ffffffffc0200e6c:	60a2                	ld	ra,8(sp)
    prev->next = next->prev = elm;
ffffffffc0200e6e:	e390                	sd	a2,0(a5)
ffffffffc0200e70:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc0200e72:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0200e74:	ed1c                	sd	a5,24(a0)
ffffffffc0200e76:	0141                	addi	sp,sp,16
ffffffffc0200e78:	8082                	ret
            base->property += p->property;
ffffffffc0200e7a:	ff87a683          	lw	a3,-8(a5)
            ClearPageProperty(p);
ffffffffc0200e7e:	ff07b703          	ld	a4,-16(a5)
    __list_del(listelm->prev, listelm->next);
ffffffffc0200e82:	0007b803          	ld	a6,0(a5)
ffffffffc0200e86:	6790                	ld	a2,8(a5)
            base->property += p->property;
ffffffffc0200e88:	9db5                	addw	a1,a1,a3
ffffffffc0200e8a:	c90c                	sw	a1,16(a0)
            ClearPageProperty(p);
ffffffffc0200e8c:	9b75                	andi	a4,a4,-3
ffffffffc0200e8e:	fee7b823          	sd	a4,-16(a5)
}
ffffffffc0200e92:	60a2                	ld	ra,8(sp)
    prev->next = next;
ffffffffc0200e94:	00c83423          	sd	a2,8(a6)
    next->prev = prev;
ffffffffc0200e98:	01063023          	sd	a6,0(a2)
ffffffffc0200e9c:	0141                	addi	sp,sp,16
ffffffffc0200e9e:	8082                	ret
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc0200ea0:	00001697          	auipc	a3,0x1
ffffffffc0200ea4:	57868693          	addi	a3,a3,1400 # ffffffffc0202418 <etext+0x55e>
ffffffffc0200ea8:	00001617          	auipc	a2,0x1
ffffffffc0200eac:	28060613          	addi	a2,a2,640 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200eb0:	06500593          	li	a1,101
ffffffffc0200eb4:	00001517          	auipc	a0,0x1
ffffffffc0200eb8:	28c50513          	addi	a0,a0,652 # ffffffffc0202140 <etext+0x286>
ffffffffc0200ebc:	b06ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(n > 0);
ffffffffc0200ec0:	00001697          	auipc	a3,0x1
ffffffffc0200ec4:	26068693          	addi	a3,a3,608 # ffffffffc0202120 <etext+0x266>
ffffffffc0200ec8:	00001617          	auipc	a2,0x1
ffffffffc0200ecc:	26060613          	addi	a2,a2,608 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200ed0:	06200593          	li	a1,98
ffffffffc0200ed4:	00001517          	auipc	a0,0x1
ffffffffc0200ed8:	26c50513          	addi	a0,a0,620 # ffffffffc0202140 <etext+0x286>
ffffffffc0200edc:	ae6ff0ef          	jal	ra,ffffffffc02001c2 <__panic>

ffffffffc0200ee0 <best_fit_init_memmap>:
best_fit_init_memmap(struct Page *base, size_t n) {
ffffffffc0200ee0:	1141                	addi	sp,sp,-16
ffffffffc0200ee2:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc0200ee4:	c5f1                	beqz	a1,ffffffffc0200fb0 <best_fit_init_memmap+0xd0>
    for (; p != base + n; p ++) {
ffffffffc0200ee6:	00259693          	slli	a3,a1,0x2
ffffffffc0200eea:	96ae                	add	a3,a3,a1
ffffffffc0200eec:	068e                	slli	a3,a3,0x3
ffffffffc0200eee:	96aa                	add	a3,a3,a0
ffffffffc0200ef0:	87aa                	mv	a5,a0
ffffffffc0200ef2:	00d50f63          	beq	a0,a3,ffffffffc0200f10 <best_fit_init_memmap+0x30>
        assert(PageReserved(p));
ffffffffc0200ef6:	6798                	ld	a4,8(a5)
ffffffffc0200ef8:	8b05                	andi	a4,a4,1
ffffffffc0200efa:	cf41                	beqz	a4,ffffffffc0200f92 <best_fit_init_memmap+0xb2>
        p->flags = p->property = 0;
ffffffffc0200efc:	0007a823          	sw	zero,16(a5)
ffffffffc0200f00:	0007b423          	sd	zero,8(a5)
ffffffffc0200f04:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p ++) {
ffffffffc0200f08:	02878793          	addi	a5,a5,40
ffffffffc0200f0c:	fed795e3          	bne	a5,a3,ffffffffc0200ef6 <best_fit_init_memmap+0x16>
    SetPageProperty(base);
ffffffffc0200f10:	6510                	ld	a2,8(a0)
    nr_free += n;
ffffffffc0200f12:	00005697          	auipc	a3,0x5
ffffffffc0200f16:	10668693          	addi	a3,a3,262 # ffffffffc0206018 <free_area>
ffffffffc0200f1a:	4a98                	lw	a4,16(a3)
    base->property = n;
ffffffffc0200f1c:	2581                	sext.w	a1,a1
    SetPageProperty(base);
ffffffffc0200f1e:	00266613          	ori	a2,a2,2
    return list->next == list;
ffffffffc0200f22:	669c                	ld	a5,8(a3)
    base->property = n;
ffffffffc0200f24:	c90c                	sw	a1,16(a0)
    SetPageProperty(base);
ffffffffc0200f26:	e510                	sd	a2,8(a0)
    nr_free += n;
ffffffffc0200f28:	9db9                	addw	a1,a1,a4
ffffffffc0200f2a:	ca8c                	sw	a1,16(a3)
        list_add(&free_list, &(base->page_link));
ffffffffc0200f2c:	01850613          	addi	a2,a0,24
    if (list_empty(&free_list)) {
ffffffffc0200f30:	04d78a63          	beq	a5,a3,ffffffffc0200f84 <best_fit_init_memmap+0xa4>
            struct Page* page = le2page(le, page_link);
ffffffffc0200f34:	fe878713          	addi	a4,a5,-24
ffffffffc0200f38:	0006b803          	ld	a6,0(a3)
    if (list_empty(&free_list)) {
ffffffffc0200f3c:	4581                	li	a1,0
            if (base < page) {
ffffffffc0200f3e:	00e56a63          	bltu	a0,a4,ffffffffc0200f52 <best_fit_init_memmap+0x72>
    return listelm->next;
ffffffffc0200f42:	6798                	ld	a4,8(a5)
            } else if (list_next(le) == &free_list) {
ffffffffc0200f44:	02d70263          	beq	a4,a3,ffffffffc0200f68 <best_fit_init_memmap+0x88>
    for (; p != base + n; p ++) {
ffffffffc0200f48:	87ba                	mv	a5,a4
            struct Page* page = le2page(le, page_link);
ffffffffc0200f4a:	fe878713          	addi	a4,a5,-24
            if (base < page) {
ffffffffc0200f4e:	fee57ae3          	bgeu	a0,a4,ffffffffc0200f42 <best_fit_init_memmap+0x62>
ffffffffc0200f52:	c199                	beqz	a1,ffffffffc0200f58 <best_fit_init_memmap+0x78>
ffffffffc0200f54:	0106b023          	sd	a6,0(a3)
    __list_add(elm, listelm->prev, listelm);
ffffffffc0200f58:	6398                	ld	a4,0(a5)
}
ffffffffc0200f5a:	60a2                	ld	ra,8(sp)
    prev->next = next->prev = elm;
ffffffffc0200f5c:	e390                	sd	a2,0(a5)
ffffffffc0200f5e:	e710                	sd	a2,8(a4)
    elm->next = next;
ffffffffc0200f60:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0200f62:	ed18                	sd	a4,24(a0)
ffffffffc0200f64:	0141                	addi	sp,sp,16
ffffffffc0200f66:	8082                	ret
    prev->next = next->prev = elm;
ffffffffc0200f68:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc0200f6a:	f114                	sd	a3,32(a0)
    return listelm->next;
ffffffffc0200f6c:	6798                	ld	a4,8(a5)
    elm->prev = prev;
ffffffffc0200f6e:	ed1c                	sd	a5,24(a0)
        while ((le = list_next(le)) != &free_list) {
ffffffffc0200f70:	00d70663          	beq	a4,a3,ffffffffc0200f7c <best_fit_init_memmap+0x9c>
    prev->next = next->prev = elm;
ffffffffc0200f74:	8832                	mv	a6,a2
ffffffffc0200f76:	4585                	li	a1,1
    for (; p != base + n; p ++) {
ffffffffc0200f78:	87ba                	mv	a5,a4
ffffffffc0200f7a:	bfc1                	j	ffffffffc0200f4a <best_fit_init_memmap+0x6a>
}
ffffffffc0200f7c:	60a2                	ld	ra,8(sp)
ffffffffc0200f7e:	e290                	sd	a2,0(a3)
ffffffffc0200f80:	0141                	addi	sp,sp,16
ffffffffc0200f82:	8082                	ret
ffffffffc0200f84:	60a2                	ld	ra,8(sp)
ffffffffc0200f86:	e390                	sd	a2,0(a5)
ffffffffc0200f88:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc0200f8a:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0200f8c:	ed1c                	sd	a5,24(a0)
ffffffffc0200f8e:	0141                	addi	sp,sp,16
ffffffffc0200f90:	8082                	ret
        assert(PageReserved(p));
ffffffffc0200f92:	00001697          	auipc	a3,0x1
ffffffffc0200f96:	4ae68693          	addi	a3,a3,1198 # ffffffffc0202440 <etext+0x586>
ffffffffc0200f9a:	00001617          	auipc	a2,0x1
ffffffffc0200f9e:	18e60613          	addi	a2,a2,398 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200fa2:	45dd                	li	a1,23
ffffffffc0200fa4:	00001517          	auipc	a0,0x1
ffffffffc0200fa8:	19c50513          	addi	a0,a0,412 # ffffffffc0202140 <etext+0x286>
ffffffffc0200fac:	a16ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(n > 0);
ffffffffc0200fb0:	00001697          	auipc	a3,0x1
ffffffffc0200fb4:	17068693          	addi	a3,a3,368 # ffffffffc0202120 <etext+0x266>
ffffffffc0200fb8:	00001617          	auipc	a2,0x1
ffffffffc0200fbc:	17060613          	addi	a2,a2,368 # ffffffffc0202128 <etext+0x26e>
ffffffffc0200fc0:	45d1                	li	a1,20
ffffffffc0200fc2:	00001517          	auipc	a0,0x1
ffffffffc0200fc6:	17e50513          	addi	a0,a0,382 # ffffffffc0202140 <etext+0x286>
ffffffffc0200fca:	9f8ff0ef          	jal	ra,ffffffffc02001c2 <__panic>

ffffffffc0200fce <alloc_pages>:
}

// alloc_pages - call pmm->alloc_pages to allocate a continuous n*PAGESIZE
// memory
struct Page *alloc_pages(size_t n) {
    return pmm_manager->alloc_pages(n);
ffffffffc0200fce:	00005797          	auipc	a5,0x5
ffffffffc0200fd2:	12a7b783          	ld	a5,298(a5) # ffffffffc02060f8 <pmm_manager>
ffffffffc0200fd6:	6f9c                	ld	a5,24(a5)
ffffffffc0200fd8:	8782                	jr	a5

ffffffffc0200fda <free_pages>:
}

// free_pages - call pmm->free_pages to free a continuous n*PAGESIZE memory
void free_pages(struct Page *base, size_t n) {
    pmm_manager->free_pages(base, n);
ffffffffc0200fda:	00005797          	auipc	a5,0x5
ffffffffc0200fde:	11e7b783          	ld	a5,286(a5) # ffffffffc02060f8 <pmm_manager>
ffffffffc0200fe2:	739c                	ld	a5,32(a5)
ffffffffc0200fe4:	8782                	jr	a5

ffffffffc0200fe6 <nr_free_pages>:
}

// nr_free_pages - call pmm->nr_free_pages to get the size (nr*PAGESIZE)
// of current free memory
size_t nr_free_pages(void) {
    return pmm_manager->nr_free_pages();
ffffffffc0200fe6:	00005797          	auipc	a5,0x5
ffffffffc0200fea:	1127b783          	ld	a5,274(a5) # ffffffffc02060f8 <pmm_manager>
ffffffffc0200fee:	779c                	ld	a5,40(a5)
ffffffffc0200ff0:	8782                	jr	a5

ffffffffc0200ff2 <pmm_init>:
    pmm_manager = &best_fit_pmm_manager;
ffffffffc0200ff2:	00001797          	auipc	a5,0x1
ffffffffc0200ff6:	47678793          	addi	a5,a5,1142 # ffffffffc0202468 <best_fit_pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0200ffa:	638c                	ld	a1,0(a5)
        init_memmap(pa2page(mem_begin), (mem_end - mem_begin) / PGSIZE);
    }
}

/* pmm_init - initialize the physical memory management */
void pmm_init(void) {
ffffffffc0200ffc:	7179                	addi	sp,sp,-48
ffffffffc0200ffe:	f022                	sd	s0,32(sp)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0201000:	00001517          	auipc	a0,0x1
ffffffffc0201004:	4a050513          	addi	a0,a0,1184 # ffffffffc02024a0 <best_fit_pmm_manager+0x38>
    pmm_manager = &best_fit_pmm_manager;
ffffffffc0201008:	00005417          	auipc	s0,0x5
ffffffffc020100c:	0f040413          	addi	s0,s0,240 # ffffffffc02060f8 <pmm_manager>
void pmm_init(void) {
ffffffffc0201010:	f406                	sd	ra,40(sp)
ffffffffc0201012:	ec26                	sd	s1,24(sp)
ffffffffc0201014:	e44e                	sd	s3,8(sp)
ffffffffc0201016:	e84a                	sd	s2,16(sp)
ffffffffc0201018:	e052                	sd	s4,0(sp)
    pmm_manager = &best_fit_pmm_manager;
ffffffffc020101a:	e01c                	sd	a5,0(s0)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc020101c:	930ff0ef          	jal	ra,ffffffffc020014c <cprintf>
    pmm_manager->init();
ffffffffc0201020:	601c                	ld	a5,0(s0)
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc0201022:	00005497          	auipc	s1,0x5
ffffffffc0201026:	0ee48493          	addi	s1,s1,238 # ffffffffc0206110 <va_pa_offset>
    pmm_manager->init();
ffffffffc020102a:	679c                	ld	a5,8(a5)
ffffffffc020102c:	9782                	jalr	a5
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc020102e:	57f5                	li	a5,-3
ffffffffc0201030:	07fa                	slli	a5,a5,0x1e
ffffffffc0201032:	e09c                	sd	a5,0(s1)
    uint64_t mem_begin = get_memory_base();
ffffffffc0201034:	d88ff0ef          	jal	ra,ffffffffc02005bc <get_memory_base>
ffffffffc0201038:	89aa                	mv	s3,a0
    uint64_t mem_size  = get_memory_size();
ffffffffc020103a:	d8cff0ef          	jal	ra,ffffffffc02005c6 <get_memory_size>
    if (mem_size == 0) {
ffffffffc020103e:	16050163          	beqz	a0,ffffffffc02011a0 <pmm_init+0x1ae>
    uint64_t mem_end   = mem_begin + mem_size;
ffffffffc0201042:	892a                	mv	s2,a0
    cprintf("physcial memory map:\n");
ffffffffc0201044:	00001517          	auipc	a0,0x1
ffffffffc0201048:	4a450513          	addi	a0,a0,1188 # ffffffffc02024e8 <best_fit_pmm_manager+0x80>
ffffffffc020104c:	900ff0ef          	jal	ra,ffffffffc020014c <cprintf>
    uint64_t mem_end   = mem_begin + mem_size;
ffffffffc0201050:	01298a33          	add	s4,s3,s2
    cprintf("  memory: 0x%016lx, [0x%016lx, 0x%016lx].\n", mem_size, mem_begin,
ffffffffc0201054:	864e                	mv	a2,s3
ffffffffc0201056:	fffa0693          	addi	a3,s4,-1
ffffffffc020105a:	85ca                	mv	a1,s2
ffffffffc020105c:	00001517          	auipc	a0,0x1
ffffffffc0201060:	4a450513          	addi	a0,a0,1188 # ffffffffc0202500 <best_fit_pmm_manager+0x98>
ffffffffc0201064:	8e8ff0ef          	jal	ra,ffffffffc020014c <cprintf>
    npage = maxpa / PGSIZE;
ffffffffc0201068:	c80007b7          	lui	a5,0xc8000
ffffffffc020106c:	8652                	mv	a2,s4
ffffffffc020106e:	0d47e863          	bltu	a5,s4,ffffffffc020113e <pmm_init+0x14c>
ffffffffc0201072:	00006797          	auipc	a5,0x6
ffffffffc0201076:	0a578793          	addi	a5,a5,165 # ffffffffc0207117 <end+0xfff>
ffffffffc020107a:	757d                	lui	a0,0xfffff
ffffffffc020107c:	8d7d                	and	a0,a0,a5
ffffffffc020107e:	8231                	srli	a2,a2,0xc
ffffffffc0201080:	00005797          	auipc	a5,0x5
ffffffffc0201084:	06c7b423          	sd	a2,104(a5) # ffffffffc02060e8 <npage>
    pages = (struct Page *)ROUNDUP((void *)end, PGSIZE);
ffffffffc0201088:	00005797          	auipc	a5,0x5
ffffffffc020108c:	06a7b423          	sd	a0,104(a5) # ffffffffc02060f0 <pages>
    for (size_t i = 0; i < npage - nbase; i++) {
ffffffffc0201090:	000807b7          	lui	a5,0x80
ffffffffc0201094:	002005b7          	lui	a1,0x200
ffffffffc0201098:	02f60563          	beq	a2,a5,ffffffffc02010c2 <pmm_init+0xd0>
ffffffffc020109c:	00261593          	slli	a1,a2,0x2
ffffffffc02010a0:	00c586b3          	add	a3,a1,a2
ffffffffc02010a4:	fec007b7          	lui	a5,0xfec00
ffffffffc02010a8:	97aa                	add	a5,a5,a0
ffffffffc02010aa:	068e                	slli	a3,a3,0x3
ffffffffc02010ac:	96be                	add	a3,a3,a5
ffffffffc02010ae:	87aa                	mv	a5,a0
        SetPageReserved(pages + i);
ffffffffc02010b0:	6798                	ld	a4,8(a5)
    for (size_t i = 0; i < npage - nbase; i++) {
ffffffffc02010b2:	02878793          	addi	a5,a5,40 # fffffffffec00028 <end+0x3e9f9f10>
        SetPageReserved(pages + i);
ffffffffc02010b6:	00176713          	ori	a4,a4,1
ffffffffc02010ba:	fee7b023          	sd	a4,-32(a5)
    for (size_t i = 0; i < npage - nbase; i++) {
ffffffffc02010be:	fef699e3          	bne	a3,a5,ffffffffc02010b0 <pmm_init+0xbe>
    uintptr_t freemem = PADDR((uintptr_t)pages + sizeof(struct Page) * (npage - nbase));
ffffffffc02010c2:	95b2                	add	a1,a1,a2
ffffffffc02010c4:	fec006b7          	lui	a3,0xfec00
ffffffffc02010c8:	96aa                	add	a3,a3,a0
ffffffffc02010ca:	058e                	slli	a1,a1,0x3
ffffffffc02010cc:	96ae                	add	a3,a3,a1
ffffffffc02010ce:	c02007b7          	lui	a5,0xc0200
ffffffffc02010d2:	0af6eb63          	bltu	a3,a5,ffffffffc0201188 <pmm_init+0x196>
ffffffffc02010d6:	6098                	ld	a4,0(s1)
    mem_end = ROUNDDOWN(mem_end, PGSIZE);
ffffffffc02010d8:	77fd                	lui	a5,0xfffff
ffffffffc02010da:	00fa75b3          	and	a1,s4,a5
    uintptr_t freemem = PADDR((uintptr_t)pages + sizeof(struct Page) * (npage - nbase));
ffffffffc02010de:	8e99                	sub	a3,a3,a4
    if (freemem < mem_end) {
ffffffffc02010e0:	06b6e263          	bltu	a3,a1,ffffffffc0201144 <pmm_init+0x152>
    satp_physical = PADDR(satp_virtual);
    cprintf("satp virtual address: 0x%016lx\nsatp physical address: 0x%016lx\n", satp_virtual, satp_physical);
}

static void check_alloc_page(void) {
    pmm_manager->check();
ffffffffc02010e4:	601c                	ld	a5,0(s0)
ffffffffc02010e6:	7b9c                	ld	a5,48(a5)
ffffffffc02010e8:	9782                	jalr	a5
    cprintf("check_alloc_page() succeeded!\n");
ffffffffc02010ea:	00001517          	auipc	a0,0x1
ffffffffc02010ee:	49e50513          	addi	a0,a0,1182 # ffffffffc0202588 <best_fit_pmm_manager+0x120>
ffffffffc02010f2:	85aff0ef          	jal	ra,ffffffffc020014c <cprintf>
    slub_init();
ffffffffc02010f6:	1e6000ef          	jal	ra,ffffffffc02012dc <slub_init>
    slub_check();
ffffffffc02010fa:	278000ef          	jal	ra,ffffffffc0201372 <slub_check>
    satp_virtual = (pte_t*)boot_page_table_sv39;
ffffffffc02010fe:	00004597          	auipc	a1,0x4
ffffffffc0201102:	f0258593          	addi	a1,a1,-254 # ffffffffc0205000 <boot_page_table_sv39>
ffffffffc0201106:	00005797          	auipc	a5,0x5
ffffffffc020110a:	00b7b123          	sd	a1,2(a5) # ffffffffc0206108 <satp_virtual>
    satp_physical = PADDR(satp_virtual);
ffffffffc020110e:	c02007b7          	lui	a5,0xc0200
ffffffffc0201112:	0af5e363          	bltu	a1,a5,ffffffffc02011b8 <pmm_init+0x1c6>
ffffffffc0201116:	6090                	ld	a2,0(s1)
}
ffffffffc0201118:	7402                	ld	s0,32(sp)
ffffffffc020111a:	70a2                	ld	ra,40(sp)
ffffffffc020111c:	64e2                	ld	s1,24(sp)
ffffffffc020111e:	6942                	ld	s2,16(sp)
ffffffffc0201120:	69a2                	ld	s3,8(sp)
ffffffffc0201122:	6a02                	ld	s4,0(sp)
    satp_physical = PADDR(satp_virtual);
ffffffffc0201124:	40c58633          	sub	a2,a1,a2
ffffffffc0201128:	00005797          	auipc	a5,0x5
ffffffffc020112c:	fcc7bc23          	sd	a2,-40(a5) # ffffffffc0206100 <satp_physical>
    cprintf("satp virtual address: 0x%016lx\nsatp physical address: 0x%016lx\n", satp_virtual, satp_physical);
ffffffffc0201130:	00001517          	auipc	a0,0x1
ffffffffc0201134:	47850513          	addi	a0,a0,1144 # ffffffffc02025a8 <best_fit_pmm_manager+0x140>
}
ffffffffc0201138:	6145                	addi	sp,sp,48
    cprintf("satp virtual address: 0x%016lx\nsatp physical address: 0x%016lx\n", satp_virtual, satp_physical);
ffffffffc020113a:	812ff06f          	j	ffffffffc020014c <cprintf>
    npage = maxpa / PGSIZE;
ffffffffc020113e:	c8000637          	lui	a2,0xc8000
ffffffffc0201142:	bf05                	j	ffffffffc0201072 <pmm_init+0x80>
    mem_begin = ROUNDUP(freemem, PGSIZE);
ffffffffc0201144:	6705                	lui	a4,0x1
ffffffffc0201146:	177d                	addi	a4,a4,-1
ffffffffc0201148:	96ba                	add	a3,a3,a4
ffffffffc020114a:	8efd                	and	a3,a3,a5
static inline int page_ref_dec(struct Page *page) {
    page->ref -= 1;
    return page->ref;
}
static inline struct Page *pa2page(uintptr_t pa) {
    if (PPN(pa) >= npage) {
ffffffffc020114c:	00c6d793          	srli	a5,a3,0xc
ffffffffc0201150:	02c7f063          	bgeu	a5,a2,ffffffffc0201170 <pmm_init+0x17e>
    pmm_manager->init_memmap(base, n);
ffffffffc0201154:	6010                	ld	a2,0(s0)
        panic("pa2page called with invalid pa");
    }
    return &pages[PPN(pa) - nbase];
ffffffffc0201156:	fff80737          	lui	a4,0xfff80
ffffffffc020115a:	973e                	add	a4,a4,a5
ffffffffc020115c:	00271793          	slli	a5,a4,0x2
ffffffffc0201160:	97ba                	add	a5,a5,a4
ffffffffc0201162:	6a18                	ld	a4,16(a2)
        init_memmap(pa2page(mem_begin), (mem_end - mem_begin) / PGSIZE);
ffffffffc0201164:	8d95                	sub	a1,a1,a3
ffffffffc0201166:	078e                	slli	a5,a5,0x3
    pmm_manager->init_memmap(base, n);
ffffffffc0201168:	81b1                	srli	a1,a1,0xc
ffffffffc020116a:	953e                	add	a0,a0,a5
ffffffffc020116c:	9702                	jalr	a4
}
ffffffffc020116e:	bf9d                	j	ffffffffc02010e4 <pmm_init+0xf2>
        panic("pa2page called with invalid pa");
ffffffffc0201170:	00001617          	auipc	a2,0x1
ffffffffc0201174:	3e860613          	addi	a2,a2,1000 # ffffffffc0202558 <best_fit_pmm_manager+0xf0>
ffffffffc0201178:	06a00593          	li	a1,106
ffffffffc020117c:	00001517          	auipc	a0,0x1
ffffffffc0201180:	3fc50513          	addi	a0,a0,1020 # ffffffffc0202578 <best_fit_pmm_manager+0x110>
ffffffffc0201184:	83eff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    uintptr_t freemem = PADDR((uintptr_t)pages + sizeof(struct Page) * (npage - nbase));
ffffffffc0201188:	00001617          	auipc	a2,0x1
ffffffffc020118c:	3a860613          	addi	a2,a2,936 # ffffffffc0202530 <best_fit_pmm_manager+0xc8>
ffffffffc0201190:	07800593          	li	a1,120
ffffffffc0201194:	00001517          	auipc	a0,0x1
ffffffffc0201198:	34450513          	addi	a0,a0,836 # ffffffffc02024d8 <best_fit_pmm_manager+0x70>
ffffffffc020119c:	826ff0ef          	jal	ra,ffffffffc02001c2 <__panic>
        panic("DTB memory info not available");
ffffffffc02011a0:	00001617          	auipc	a2,0x1
ffffffffc02011a4:	31860613          	addi	a2,a2,792 # ffffffffc02024b8 <best_fit_pmm_manager+0x50>
ffffffffc02011a8:	06000593          	li	a1,96
ffffffffc02011ac:	00001517          	auipc	a0,0x1
ffffffffc02011b0:	32c50513          	addi	a0,a0,812 # ffffffffc02024d8 <best_fit_pmm_manager+0x70>
ffffffffc02011b4:	80eff0ef          	jal	ra,ffffffffc02001c2 <__panic>
    satp_physical = PADDR(satp_virtual);
ffffffffc02011b8:	86ae                	mv	a3,a1
ffffffffc02011ba:	00001617          	auipc	a2,0x1
ffffffffc02011be:	37660613          	addi	a2,a2,886 # ffffffffc0202530 <best_fit_pmm_manager+0xc8>
ffffffffc02011c2:	09a00593          	li	a1,154
ffffffffc02011c6:	00001517          	auipc	a0,0x1
ffffffffc02011ca:	31250513          	addi	a0,a0,786 # ffffffffc02024d8 <best_fit_pmm_manager+0x70>
ffffffffc02011ce:	ff5fe0ef          	jal	ra,ffffffffc02001c2 <__panic>

ffffffffc02011d2 <kmalloc.part.0>:
 * - 定位 cache：O(log N) 最多 10 次循环
 * - 查找可用 slab：O(M) M=该 cache 的页数（通常很小）
 * - 取对象：O(1) 直接从链表头取
 * 总体：接近 O(1)
 */
void *kmalloc(size_t size) {
ffffffffc02011d2:	7179                	addi	sp,sp,-48
ffffffffc02011d4:	f406                	sd	ra,40(sp)
ffffffffc02011d6:	f022                	sd	s0,32(sp)
ffffffffc02011d8:	ec26                	sd	s1,24(sp)
ffffffffc02011da:	e84a                	sd	s2,16(sp)
ffffffffc02011dc:	e44e                	sd	s3,8(sp)
    while (s < size && i < SLUB_NCACHE - 1) {
ffffffffc02011de:	47a1                	li	a5,8
ffffffffc02011e0:	0ea7fa63          	bgeu	a5,a0,ffffffffc02012d4 <kmalloc.part.0+0x102>
    int i = 0;
ffffffffc02011e4:	4781                	li	a5,0
    size_t s = 1 << SLUB_MIN_SHIFT;  // s = 8
ffffffffc02011e6:	4721                	li	a4,8
    while (s < size && i < SLUB_NCACHE - 1) {
ffffffffc02011e8:	46a5                	li	a3,9
        s <<= 1;  // s *= 2
ffffffffc02011ea:	0706                	slli	a4,a4,0x1
        i++;
ffffffffc02011ec:	2785                	addiw	a5,a5,1
    while (s < size && i < SLUB_NCACHE - 1) {
ffffffffc02011ee:	00a77463          	bgeu	a4,a0,ffffffffc02011f6 <kmalloc.part.0+0x24>
ffffffffc02011f2:	fed79ce3          	bne	a5,a3,ffffffffc02011ea <kmalloc.part.0+0x18>
    // 小对象：定位 size class
    int idx = size_to_index(size);
    slub_cache_t *c = &caches[idx];

    // 在该 cache 的页链表里找到一个 free_list 非空的页
    slab_page_t *sp = c->pages;
ffffffffc02011f6:	00005917          	auipc	s2,0x5
ffffffffc02011fa:	e3a90913          	addi	s2,s2,-454 # ffffffffc0206030 <caches>
ffffffffc02011fe:	00479993          	slli	s3,a5,0x4
ffffffffc0201202:	01390733          	add	a4,s2,s3
ffffffffc0201206:	6700                	ld	s0,8(a4)
    while (sp) {
ffffffffc0201208:	e401                	bnez	s0,ffffffffc0201210 <kmalloc.part.0+0x3e>
ffffffffc020120a:	a00d                	j	ffffffffc020122c <kmalloc.part.0+0x5a>
        if (sp->free_list) break; // 找到可用页
        sp = sp->next;
ffffffffc020120c:	6000                	ld	s0,0(s0)
    while (sp) {
ffffffffc020120e:	cc19                	beqz	s0,ffffffffc020122c <kmalloc.part.0+0x5a>
        if (sp->free_list) break; // 找到可用页
ffffffffc0201210:	6408                	ld	a0,8(s0)
ffffffffc0201212:	dd6d                	beqz	a0,ffffffffc020120c <kmalloc.part.0+0x3a>
    }

    // 从页内 free_list 取出一个对象（弹栈式），并递增 used
    obj_head_t *obj = sp->free_list;
    sp->free_list = obj->next;
    sp->used++;
ffffffffc0201214:	481c                	lw	a5,16(s0)
ffffffffc0201216:	2785                	addiw	a5,a5,1
    sp->free_list = obj->next;
ffffffffc0201218:	6118                	ld	a4,0(a0)
    sp->used++;
ffffffffc020121a:	c81c                	sw	a5,16(s0)
    sp->free_list = obj->next;
ffffffffc020121c:	e418                	sd	a4,8(s0)
    return (void *)obj;  // 返回可用对象的内核 VA
}
ffffffffc020121e:	70a2                	ld	ra,40(sp)
ffffffffc0201220:	7402                	ld	s0,32(sp)
ffffffffc0201222:	64e2                	ld	s1,24(sp)
ffffffffc0201224:	6942                	ld	s2,16(sp)
ffffffffc0201226:	69a2                	ld	s3,8(sp)
ffffffffc0201228:	6145                	addi	sp,sp,48
ffffffffc020122a:	8082                	ret
    struct Page *pg = alloc_page();
ffffffffc020122c:	4505                	li	a0,1
        sp = alloc_slab_page(c, idx);
ffffffffc020122e:	0007849b          	sext.w	s1,a5
    struct Page *pg = alloc_page();
ffffffffc0201232:	d9dff0ef          	jal	ra,ffffffffc0200fce <alloc_pages>
    if (!pg) return NULL;
ffffffffc0201236:	d565                	beqz	a0,ffffffffc020121e <kmalloc.part.0+0x4c>
static inline ppn_t page2ppn(struct Page *page) { return page - pages + nbase; }
ffffffffc0201238:	00005797          	auipc	a5,0x5
ffffffffc020123c:	eb87b783          	ld	a5,-328(a5) # ffffffffc02060f0 <pages>
ffffffffc0201240:	40f507b3          	sub	a5,a0,a5
ffffffffc0201244:	00002717          	auipc	a4,0x2
ffffffffc0201248:	c4c73703          	ld	a4,-948(a4) # ffffffffc0202e90 <error_string+0x38>
ffffffffc020124c:	878d                	srai	a5,a5,0x3
ffffffffc020124e:	02e787b3          	mul	a5,a5,a4
ffffffffc0201252:	00002717          	auipc	a4,0x2
ffffffffc0201256:	c4673703          	ld	a4,-954(a4) # ffffffffc0202e98 <nbase>
    void *kva = (void *)((uintptr_t)va + va_pa_offset);
ffffffffc020125a:	00005417          	auipc	s0,0x5
ffffffffc020125e:	eb643403          	ld	s0,-330(s0) # ffffffffc0206110 <va_pa_offset>
    memset(sp, 0, PGSIZE);                  // 先把整页清零，保证干净
ffffffffc0201262:	4581                	li	a1,0
ffffffffc0201264:	6605                	lui	a2,0x1
ffffffffc0201266:	97ba                	add	a5,a5,a4
    return page2ppn(page) << PGSHIFT;
ffffffffc0201268:	07b2                	slli	a5,a5,0xc
    void *kva = (void *)((uintptr_t)va + va_pa_offset);
ffffffffc020126a:	943e                	add	s0,s0,a5
    memset(sp, 0, PGSIZE);                  // 先把整页清零，保证干净
ffffffffc020126c:	8522                	mv	a0,s0
ffffffffc020126e:	43b000ef          	jal	ra,ffffffffc0201ea8 <memset>
    slab_page_init(sp, c->obj_size, cache_idx);
ffffffffc0201272:	013907b3          	add	a5,s2,s3
ffffffffc0201276:	638c                	ld	a1,0(a5)
    sp->obj_per_page = (PGSIZE - sizeof(slab_page_t)) / obj_size;
ffffffffc0201278:	6785                	lui	a5,0x1
ffffffffc020127a:	1781                	addi	a5,a5,-32
ffffffffc020127c:	02b7d533          	divu	a0,a5,a1
    uintptr_t aligned = (base + obj_size - 1) & ~(obj_size - 1);
ffffffffc0201280:	01f58813          	addi	a6,a1,31
ffffffffc0201284:	9822                	add	a6,a6,s0
ffffffffc0201286:	40b00733          	neg	a4,a1
    sp->next = NULL;
ffffffffc020128a:	00043023          	sd	zero,0(s0)
    sp->used = 0;
ffffffffc020128e:	00042823          	sw	zero,16(s0)
    sp->cache_idx = cache_idx;
ffffffffc0201292:	cc04                	sw	s1,24(s0)
    uintptr_t aligned = (base + obj_size - 1) & ~(obj_size - 1);
ffffffffc0201294:	00e87833          	and	a6,a6,a4
    sp->obj_per_page = (PGSIZE - sizeof(slab_page_t)) / obj_size;
ffffffffc0201298:	2501                	sext.w	a0,a0
ffffffffc020129a:	c848                	sw	a0,20(s0)
    for (unsigned i = 0; i < sp->obj_per_page; i++) {
ffffffffc020129c:	02b7ee63          	bltu	a5,a1,ffffffffc02012d8 <kmalloc.part.0+0x106>
ffffffffc02012a0:	8642                	mv	a2,a6
    obj_head_t *prev = NULL;
ffffffffc02012a2:	4681                	li	a3,0
    for (unsigned i = 0; i < sp->obj_per_page; i++) {
ffffffffc02012a4:	4701                	li	a4,0
        o->next = prev;
ffffffffc02012a6:	e214                	sd	a3,0(a2)
ffffffffc02012a8:	0007079b          	sext.w	a5,a4
    for (unsigned i = 0; i < sp->obj_per_page; i++) {
ffffffffc02012ac:	2705                	addiw	a4,a4,1
        obj_head_t *o = (obj_head_t *)(aligned + i * obj_size);
ffffffffc02012ae:	86b2                	mv	a3,a2
    for (unsigned i = 0; i < sp->obj_per_page; i++) {
ffffffffc02012b0:	962e                	add	a2,a2,a1
ffffffffc02012b2:	fee51ae3          	bne	a0,a4,ffffffffc02012a6 <kmalloc.part.0+0xd4>
        obj_head_t *o = (obj_head_t *)(aligned + i * obj_size);
ffffffffc02012b6:	02079513          	slli	a0,a5,0x20
ffffffffc02012ba:	9101                	srli	a0,a0,0x20
ffffffffc02012bc:	02b50533          	mul	a0,a0,a1
ffffffffc02012c0:	9542                	add	a0,a0,a6
    sp->next = c->pages;                    // 头插进 cache 的页链表
ffffffffc02012c2:	994e                	add	s2,s2,s3
ffffffffc02012c4:	00893703          	ld	a4,8(s2)
    sp->free_list = prev;
ffffffffc02012c8:	e408                	sd	a0,8(s0)
    c->pages = sp;
ffffffffc02012ca:	4785                	li	a5,1
    sp->next = c->pages;                    // 头插进 cache 的页链表
ffffffffc02012cc:	e018                	sd	a4,0(s0)
    c->pages = sp;
ffffffffc02012ce:	00893423          	sd	s0,8(s2)
        if (!sp) return NULL;
ffffffffc02012d2:	b799                	j	ffffffffc0201218 <kmalloc.part.0+0x46>
    int i = 0;
ffffffffc02012d4:	4781                	li	a5,0
ffffffffc02012d6:	b705                	j	ffffffffc02011f6 <kmalloc.part.0+0x24>
    obj_head_t *prev = NULL;
ffffffffc02012d8:	4501                	li	a0,0
ffffffffc02012da:	b7e5                	j	ffffffffc02012c2 <kmalloc.part.0+0xf0>

ffffffffc02012dc <slub_init>:
    for (int i = 0; i < SLUB_NCACHE; i++) {
ffffffffc02012dc:	00005517          	auipc	a0,0x5
ffffffffc02012e0:	d5450513          	addi	a0,a0,-684 # ffffffffc0206030 <caches>
ffffffffc02012e4:	87aa                	mv	a5,a0
ffffffffc02012e6:	00005597          	auipc	a1,0x5
ffffffffc02012ea:	dea58593          	addi	a1,a1,-534 # ffffffffc02060d0 <is_panic>
void slub_init(void) {
ffffffffc02012ee:	470d                	li	a4,3
        caches[i].obj_size = (1 << (SLUB_MIN_SHIFT + i));
ffffffffc02012f0:	4605                	li	a2,1
ffffffffc02012f2:	00e616bb          	sllw	a3,a2,a4
ffffffffc02012f6:	e394                	sd	a3,0(a5)
        caches[i].pages = NULL;
ffffffffc02012f8:	0007b423          	sd	zero,8(a5) # 1008 <kern_entry-0xffffffffc01feff8>
    for (int i = 0; i < SLUB_NCACHE; i++) {
ffffffffc02012fc:	07c1                	addi	a5,a5,16
ffffffffc02012fe:	2705                	addiw	a4,a4,1
ffffffffc0201300:	feb799e3          	bne	a5,a1,ffffffffc02012f2 <slub_init+0x16>
    cprintf("[slub] init: %d caches from %u to %u bytes\n", SLUB_NCACHE,
ffffffffc0201304:	09052683          	lw	a3,144(a0)
ffffffffc0201308:	4110                	lw	a2,0(a0)
ffffffffc020130a:	45a9                	li	a1,10
ffffffffc020130c:	00001517          	auipc	a0,0x1
ffffffffc0201310:	2dc50513          	addi	a0,a0,732 # ffffffffc02025e8 <best_fit_pmm_manager+0x180>
ffffffffc0201314:	e39fe06f          	j	ffffffffc020014c <cprintf>

ffffffffc0201318 <kmalloc>:
    if (size == 0) return NULL;
ffffffffc0201318:	c929                	beqz	a0,ffffffffc020136a <kmalloc+0x52>
    if (size >= (1U << SLUB_MAX_SHIFT)) {
ffffffffc020131a:	6705                	lui	a4,0x1
ffffffffc020131c:	87aa                	mv	a5,a0
ffffffffc020131e:	00e57363          	bgeu	a0,a4,ffffffffc0201324 <kmalloc+0xc>
ffffffffc0201322:	bd45                	j	ffffffffc02011d2 <kmalloc.part.0>
        size_t np = (size + PGSIZE - 1) / PGSIZE;  // 向上取整需要多少页
ffffffffc0201324:	fff70513          	addi	a0,a4,-1 # fff <kern_entry-0xffffffffc01ff001>
ffffffffc0201328:	953e                	add	a0,a0,a5
void *kmalloc(size_t size) {
ffffffffc020132a:	1141                	addi	sp,sp,-16
        struct Page *pg = alloc_pages(np);
ffffffffc020132c:	8131                	srli	a0,a0,0xc
void *kmalloc(size_t size) {
ffffffffc020132e:	e406                	sd	ra,8(sp)
        struct Page *pg = alloc_pages(np);
ffffffffc0201330:	c9fff0ef          	jal	ra,ffffffffc0200fce <alloc_pages>
        if (!pg) return NULL;
ffffffffc0201334:	cd0d                	beqz	a0,ffffffffc020136e <kmalloc+0x56>
static inline ppn_t page2ppn(struct Page *page) { return page - pages + nbase; }
ffffffffc0201336:	00005797          	auipc	a5,0x5
ffffffffc020133a:	dba7b783          	ld	a5,-582(a5) # ffffffffc02060f0 <pages>
ffffffffc020133e:	8d1d                	sub	a0,a0,a5
ffffffffc0201340:	850d                	srai	a0,a0,0x3
ffffffffc0201342:	00002797          	auipc	a5,0x2
ffffffffc0201346:	b4e7b783          	ld	a5,-1202(a5) # ffffffffc0202e90 <error_string+0x38>
ffffffffc020134a:	02f50533          	mul	a0,a0,a5
ffffffffc020134e:	00002797          	auipc	a5,0x2
ffffffffc0201352:	b4a7b783          	ld	a5,-1206(a5) # ffffffffc0202e98 <nbase>
ffffffffc0201356:	953e                	add	a0,a0,a5
    return page2ppn(page) << PGSHIFT;
ffffffffc0201358:	0532                	slli	a0,a0,0xc
        return (void *)((uintptr_t)pa + va_pa_offset);  // 返回内核 VA
ffffffffc020135a:	00005797          	auipc	a5,0x5
ffffffffc020135e:	db67b783          	ld	a5,-586(a5) # ffffffffc0206110 <va_pa_offset>
ffffffffc0201362:	953e                	add	a0,a0,a5
}
ffffffffc0201364:	60a2                	ld	ra,8(sp)
ffffffffc0201366:	0141                	addi	sp,sp,16
ffffffffc0201368:	8082                	ret
    if (size == 0) return NULL;
ffffffffc020136a:	4501                	li	a0,0
}
ffffffffc020136c:	8082                	ret
    if (size == 0) return NULL;
ffffffffc020136e:	4501                	li	a0,0
ffffffffc0201370:	bfd5                	j	ffffffffc0201364 <kmalloc+0x4c>

ffffffffc0201372 <slub_check>:
 *
 * 注意：测试里对“>=4096B”的分配做了分配动作，但释放动作会调用 kfree()，
 *       由于教学实现没有记录大块元数据，这些大块无法真正释放（有意简化）。
 *       若要完备，需要在分配时记录“这是大块+占用多少页”的信息供 kfree 使用。
 */
void slub_check(void) {
ffffffffc0201372:	7121                	addi	sp,sp,-448
ffffffffc0201374:	72fd                	lui	t0,0xfffff
ffffffffc0201376:	ff06                	sd	ra,440(sp)
ffffffffc0201378:	fb22                	sd	s0,432(sp)
ffffffffc020137a:	f726                	sd	s1,424(sp)
ffffffffc020137c:	f34a                	sd	s2,416(sp)
ffffffffc020137e:	ef4e                	sd	s3,408(sp)
ffffffffc0201380:	eb52                	sd	s4,400(sp)
ffffffffc0201382:	e756                	sd	s5,392(sp)
ffffffffc0201384:	e35a                	sd	s6,384(sp)
ffffffffc0201386:	fede                	sd	s7,376(sp)
ffffffffc0201388:	fae2                	sd	s8,368(sp)
ffffffffc020138a:	f6e6                	sd	s9,360(sp)
ffffffffc020138c:	f2ea                	sd	s10,352(sp)
    cprintf("[slub_check] ===== SLUB ALLOCATOR TEST START =====\n");
ffffffffc020138e:	00001517          	auipc	a0,0x1
ffffffffc0201392:	29a50513          	addi	a0,a0,666 # ffffffffc0202628 <best_fit_pmm_manager+0x1c0>
void slub_check(void) {
ffffffffc0201396:	9116                	add	sp,sp,t0
    cprintf("[slub_check] ===== SLUB ALLOCATOR TEST START =====\n");
ffffffffc0201398:	db5fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("[slub] slub_check start\n");
ffffffffc020139c:	00001517          	auipc	a0,0x1
ffffffffc02013a0:	2c450513          	addi	a0,a0,708 # ffffffffc0202660 <best_fit_pmm_manager+0x1f8>
ffffffffc02013a4:	da9fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("[slub_check] start basic tests\n");
ffffffffc02013a8:	00001517          	auipc	a0,0x1
ffffffffc02013ac:	2d850513          	addi	a0,a0,728 # ffffffffc0202680 <best_fit_pmm_manager+0x218>
ffffffffc02013b0:	d9dfe0ef          	jal	ra,ffffffffc020014c <cprintf>

    // Test 1: Basic allocation and free for each size class
    cprintf("[slub]   Test 1: All size classes (8, 16, 32, ..., 4096 bytes)\n");
ffffffffc02013b4:	00001517          	auipc	a0,0x1
ffffffffc02013b8:	2ec50513          	addi	a0,a0,748 # ffffffffc02026a0 <best_fit_pmm_manager+0x238>
ffffffffc02013bc:	d91fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    void *ptrs[SLUB_NCACHE];
    for (int i = 0; i < SLUB_NCACHE; i++) {
ffffffffc02013c0:	6785                	lui	a5,0x1
ffffffffc02013c2:	797d                	lui	s2,0xfffff
ffffffffc02013c4:	15078793          	addi	a5,a5,336 # 1150 <kern_entry-0xffffffffc01feeb0>
ffffffffc02013c8:	0818                	addi	a4,sp,16
ffffffffc02013ca:	eb090913          	addi	s2,s2,-336 # ffffffffffffeeb0 <end+0x3fdf8d98>
ffffffffc02013ce:	97ba                	add	a5,a5,a4
ffffffffc02013d0:	993e                	add	s2,s2,a5
        size_t size = 1 << (SLUB_MIN_SHIFT + i);
        ptrs[i] = kmalloc(size);
        assert(ptrs[i] != NULL);
        // Write pattern to verify no corruption
        if (size >= 4) {
            *(unsigned int *)ptrs[i] = 0xDEADBEEF;
ffffffffc02013d2:	deadc9b7          	lui	s3,0xdeadc
ffffffffc02013d6:	05090a93          	addi	s5,s2,80
    cprintf("[slub]   Test 1: All size classes (8, 16, 32, ..., 4096 bytes)\n");
ffffffffc02013da:	844a                	mv	s0,s2
ffffffffc02013dc:	448d                	li	s1,3
        size_t size = 1 << (SLUB_MIN_SHIFT + i);
ffffffffc02013de:	4a05                	li	s4,1
            *(unsigned int *)ptrs[i] = 0xDEADBEEF;
ffffffffc02013e0:	eef98993          	addi	s3,s3,-273 # ffffffffdeadbeef <end+0x1e8d5dd7>
        ptrs[i] = kmalloc(size);
ffffffffc02013e4:	009a153b          	sllw	a0,s4,s1
ffffffffc02013e8:	f31ff0ef          	jal	ra,ffffffffc0201318 <kmalloc>
ffffffffc02013ec:	e008                	sd	a0,0(s0)
        assert(ptrs[i] != NULL);
ffffffffc02013ee:	58050c63          	beqz	a0,ffffffffc0201986 <slub_check+0x614>
            *(unsigned int *)ptrs[i] = 0xDEADBEEF;
ffffffffc02013f2:	01352023          	sw	s3,0(a0)
    for (int i = 0; i < SLUB_NCACHE; i++) {
ffffffffc02013f6:	0421                	addi	s0,s0,8
ffffffffc02013f8:	2485                	addiw	s1,s1,1
ffffffffc02013fa:	fe8a95e3          	bne	s5,s0,ffffffffc02013e4 <slub_check+0x72>
        }
    }
    cprintf("    [alloc] allocated %d size classes (8B - 4096B)\n", SLUB_NCACHE);
ffffffffc02013fe:	45a9                	li	a1,10
ffffffffc0201400:	00001517          	auipc	a0,0x1
ffffffffc0201404:	30050513          	addi	a0,a0,768 # ffffffffc0202700 <best_fit_pmm_manager+0x298>
ffffffffc0201408:	d45fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    // Free in reverse order
    for (int i = SLUB_NCACHE - 1; i >= 0; i--) {
ffffffffc020140c:	6705                	lui	a4,0x1
ffffffffc020140e:	15070713          	addi	a4,a4,336 # 1150 <kern_entry-0xffffffffc01feeb0>
ffffffffc0201412:	0814                	addi	a3,sp,16
ffffffffc0201414:	77fd                	lui	a5,0xfffff
ffffffffc0201416:	9736                	add	a4,a4,a3
ffffffffc0201418:	97ba                	add	a5,a5,a4
        if (ptrs[i]) {
            size_t size = 1 << (SLUB_MIN_SHIFT + i);
            if (size >= 4) {
                assert(*(unsigned int *)ptrs[i] == 0xDEADBEEF);
ffffffffc020141a:	deadc5b7          	lui	a1,0xdeadc
ffffffffc020141e:	ef878793          	addi	a5,a5,-264 # ffffffffffffeef8 <end+0x3fdf8de0>
ffffffffc0201422:	eef58593          	addi	a1,a1,-273 # ffffffffdeadbeef <end+0x1e8d5dd7>
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201426:	78fd                	lui	a7,0xfffff
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201428:	4825                	li	a6,9
ffffffffc020142a:	a011                	j	ffffffffc020142e <slub_check+0xbc>
ffffffffc020142c:	87ba                	mv	a5,a4
        if (ptrs[i]) {
ffffffffc020142e:	6398                	ld	a4,0(a5)
ffffffffc0201430:	cf19                	beqz	a4,ffffffffc020144e <slub_check+0xdc>
                assert(*(unsigned int *)ptrs[i] == 0xDEADBEEF);
ffffffffc0201432:	4314                	lw	a3,0(a4)
ffffffffc0201434:	52b69963          	bne	a3,a1,ffffffffc0201966 <slub_check+0x5f4>
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201438:	011776b3          	and	a3,a4,a7
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc020143c:	4e90                	lw	a2,24(a3)
ffffffffc020143e:	00c86863          	bltu	a6,a2,ffffffffc020144e <slub_check+0xdc>
    sp->used--;
ffffffffc0201442:	4a90                	lw	a2,16(a3)
    o->next = sp->free_list;
ffffffffc0201444:	6688                	ld	a0,8(a3)
    sp->used--;
ffffffffc0201446:	367d                	addiw	a2,a2,-1
    o->next = sp->free_list;
ffffffffc0201448:	e308                	sd	a0,0(a4)
    sp->free_list = o;
ffffffffc020144a:	e698                	sd	a4,8(a3)
    sp->used--;
ffffffffc020144c:	ca90                	sw	a2,16(a3)
    for (int i = SLUB_NCACHE - 1; i >= 0; i--) {
ffffffffc020144e:	ff878713          	addi	a4,a5,-8
ffffffffc0201452:	fd279de3          	bne	a5,s2,ffffffffc020142c <slub_check+0xba>
            }
            kfree(ptrs[i]);
        }
    }
    cprintf("    [free] freed all size classes, data integrity verified\n");
ffffffffc0201456:	00001517          	auipc	a0,0x1
ffffffffc020145a:	30a50513          	addi	a0,a0,778 # ffffffffc0202760 <best_fit_pmm_manager+0x2f8>
ffffffffc020145e:	ceffe0ef          	jal	ra,ffffffffc020014c <cprintf>

    // Test 2: Multiple allocations from same size class
    cprintf("[slub]   Test 2: Multiple objects from same cache (64 bytes)\n");
ffffffffc0201462:	00001517          	auipc	a0,0x1
ffffffffc0201466:	33e50513          	addi	a0,a0,830 # ffffffffc02027a0 <best_fit_pmm_manager+0x338>
ffffffffc020146a:	ce3fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    void *objs[32];
    for (int i = 0; i < 32; i++) {
ffffffffc020146e:	6785                	lui	a5,0x1
ffffffffc0201470:	747d                	lui	s0,0xfffff
ffffffffc0201472:	15078793          	addi	a5,a5,336 # 1150 <kern_entry-0xffffffffc01feeb0>
ffffffffc0201476:	0818                	addi	a4,sp,16
ffffffffc0201478:	f0040413          	addi	s0,s0,-256 # ffffffffffffef00 <end+0x3fdf8de8>
ffffffffc020147c:	97ba                	add	a5,a5,a4
ffffffffc020147e:	943e                	add	s0,s0,a5
    cprintf("[slub]   Test 2: Multiple objects from same cache (64 bytes)\n");
ffffffffc0201480:	8922                	mv	s2,s0
    for (int i = 0; i < 32; i++) {
ffffffffc0201482:	4481                	li	s1,0
ffffffffc0201484:	02000993          	li	s3,32
    if (size >= (1U << SLUB_MAX_SHIFT)) {
ffffffffc0201488:	04000513          	li	a0,64
ffffffffc020148c:	d47ff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
        objs[i] = kmalloc(64);
ffffffffc0201490:	00a93023          	sd	a0,0(s2)
        assert(objs[i] != NULL);
ffffffffc0201494:	4a050963          	beqz	a0,ffffffffc0201946 <slub_check+0x5d4>
        // Write unique pattern
        *(int *)objs[i] = i;
ffffffffc0201498:	c104                	sw	s1,0(a0)
    for (int i = 0; i < 32; i++) {
ffffffffc020149a:	2485                	addiw	s1,s1,1
ffffffffc020149c:	0921                	addi	s2,s2,8
ffffffffc020149e:	ff3495e3          	bne	s1,s3,ffffffffc0201488 <slub_check+0x116>
ffffffffc02014a2:	8722                	mv	a4,s0
    }
    // Verify and free
    for (int i = 0; i < 32; i++) {
ffffffffc02014a4:	4781                	li	a5,0
ffffffffc02014a6:	02000613          	li	a2,32
        assert(*(int *)objs[i] == i);
ffffffffc02014aa:	6314                	ld	a3,0(a4)
ffffffffc02014ac:	4294                	lw	a3,0(a3)
ffffffffc02014ae:	46f69c63          	bne	a3,a5,ffffffffc0201926 <slub_check+0x5b4>
    for (int i = 0; i < 32; i++) {
ffffffffc02014b2:	2785                	addiw	a5,a5,1
ffffffffc02014b4:	0721                	addi	a4,a4,8
ffffffffc02014b6:	fec79ae3          	bne	a5,a2,ffffffffc02014aa <slub_check+0x138>
    }
    cprintf("    [done] allocated and freed 32 objects (64B each), data verified\n");
ffffffffc02014ba:	00001517          	auipc	a0,0x1
ffffffffc02014be:	34e50513          	addi	a0,a0,846 # ffffffffc0202808 <best_fit_pmm_manager+0x3a0>
ffffffffc02014c2:	c8bfe0ef          	jal	ra,ffffffffc020014c <cprintf>
    for (int i = 0; i < 32; i++) {
ffffffffc02014c6:	10040593          	addi	a1,s0,256
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc02014ca:	787d                	lui	a6,0xfffff
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc02014cc:	4525                	li	a0,9
        kfree(objs[i]);
ffffffffc02014ce:	601c                	ld	a5,0(s0)
    if (!ptr) return;
ffffffffc02014d0:	cf81                	beqz	a5,ffffffffc02014e8 <slub_check+0x176>
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc02014d2:	0107f733          	and	a4,a5,a6
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc02014d6:	4f14                	lw	a3,24(a4)
ffffffffc02014d8:	00d56863          	bltu	a0,a3,ffffffffc02014e8 <slub_check+0x176>
    sp->used--;
ffffffffc02014dc:	4b14                	lw	a3,16(a4)
    o->next = sp->free_list;
ffffffffc02014de:	6710                	ld	a2,8(a4)
    sp->used--;
ffffffffc02014e0:	36fd                	addiw	a3,a3,-1
    o->next = sp->free_list;
ffffffffc02014e2:	e390                	sd	a2,0(a5)
    sp->free_list = o;
ffffffffc02014e4:	e71c                	sd	a5,8(a4)
    sp->used--;
ffffffffc02014e6:	cb14                	sw	a3,16(a4)
    for (int i = 0; i < 32; i++) {
ffffffffc02014e8:	0421                	addi	s0,s0,8
ffffffffc02014ea:	feb412e3          	bne	s0,a1,ffffffffc02014ce <slub_check+0x15c>
    }

    // Test 3: Alternating allocation and free
    cprintf("[slub]   Test 3: Alternating alloc/free pattern\n");
ffffffffc02014ee:	00001517          	auipc	a0,0x1
ffffffffc02014f2:	36250513          	addi	a0,a0,866 # ffffffffc0202850 <best_fit_pmm_manager+0x3e8>
ffffffffc02014f6:	c57fe0ef          	jal	ra,ffffffffc020014c <cprintf>
ffffffffc02014fa:	4ac1                	li	s5,16
    int reuse_count = 0;
ffffffffc02014fc:	4b01                	li	s6,0
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc02014fe:	7a7d                	lui	s4,0xfffff
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201500:	49a5                	li	s3,9
ffffffffc0201502:	a0b9                	j	ffffffffc0201550 <slub_check+0x1de>
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201504:	01497733          	and	a4,s2,s4
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201508:	4f14                	lw	a3,24(a4)
ffffffffc020150a:	00d9ea63          	bltu	s3,a3,ffffffffc020151e <slub_check+0x1ac>
    sp->used--;
ffffffffc020150e:	4b14                	lw	a3,16(a4)
    o->next = sp->free_list;
ffffffffc0201510:	6710                	ld	a2,8(a4)
    sp->used--;
ffffffffc0201512:	36fd                	addiw	a3,a3,-1
    o->next = sp->free_list;
ffffffffc0201514:	00c93023          	sd	a2,0(s2)
    sp->free_list = o;
ffffffffc0201518:	01273423          	sd	s2,8(a4)
    sp->used--;
ffffffffc020151c:	cb14                	sw	a3,16(a4)
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc020151e:	0144f733          	and	a4,s1,s4
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201522:	4f14                	lw	a3,24(a4)
ffffffffc0201524:	00d9e863          	bltu	s3,a3,ffffffffc0201534 <slub_check+0x1c2>
    sp->used--;
ffffffffc0201528:	4b14                	lw	a3,16(a4)
    o->next = sp->free_list;
ffffffffc020152a:	6710                	ld	a2,8(a4)
    sp->used--;
ffffffffc020152c:	36fd                	addiw	a3,a3,-1
    o->next = sp->free_list;
ffffffffc020152e:	e090                	sd	a2,0(s1)
    sp->free_list = o;
ffffffffc0201530:	e704                	sd	s1,8(a4)
    sp->used--;
ffffffffc0201532:	cb14                	sw	a3,16(a4)
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201534:	0147f733          	and	a4,a5,s4
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201538:	4f14                	lw	a3,24(a4)
ffffffffc020153a:	00d9e863          	bltu	s3,a3,ffffffffc020154a <slub_check+0x1d8>
    sp->used--;
ffffffffc020153e:	4b14                	lw	a3,16(a4)
    o->next = sp->free_list;
ffffffffc0201540:	6710                	ld	a2,8(a4)
    sp->used--;
ffffffffc0201542:	36fd                	addiw	a3,a3,-1
    o->next = sp->free_list;
ffffffffc0201544:	e390                	sd	a2,0(a5)
    sp->free_list = o;
ffffffffc0201546:	e71c                	sd	a5,8(a4)
    sp->used--;
ffffffffc0201548:	cb14                	sw	a3,16(a4)
    for (int i = 0; i < 16; i++) {
ffffffffc020154a:	3afd                	addiw	s5,s5,-1
ffffffffc020154c:	040a8c63          	beqz	s5,ffffffffc02015a4 <slub_check+0x232>
    if (size >= (1U << SLUB_MAX_SHIFT)) {
ffffffffc0201550:	4541                	li	a0,16
ffffffffc0201552:	c81ff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc0201556:	892a                	mv	s2,a0
ffffffffc0201558:	02000513          	li	a0,32
ffffffffc020155c:	c77ff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc0201560:	842a                	mv	s0,a0
ffffffffc0201562:	04000513          	li	a0,64
ffffffffc0201566:	c6dff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc020156a:	84aa                	mv	s1,a0
        void *p1 = kmalloc(16);
        void *p2 = kmalloc(32);
        void *p3 = kmalloc(64);
        assert(p1 && p2 && p3);
ffffffffc020156c:	36090d63          	beqz	s2,ffffffffc02018e6 <slub_check+0x574>
ffffffffc0201570:	36040b63          	beqz	s0,ffffffffc02018e6 <slub_check+0x574>
ffffffffc0201574:	36050963          	beqz	a0,ffffffffc02018e6 <slub_check+0x574>
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201578:	014477b3          	and	a5,s0,s4
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc020157c:	4f98                	lw	a4,24(a5)
ffffffffc020157e:	00e9e863          	bltu	s3,a4,ffffffffc020158e <slub_check+0x21c>
    sp->used--;
ffffffffc0201582:	4b98                	lw	a4,16(a5)
    o->next = sp->free_list;
ffffffffc0201584:	6794                	ld	a3,8(a5)
    sp->used--;
ffffffffc0201586:	377d                	addiw	a4,a4,-1
    o->next = sp->free_list;
ffffffffc0201588:	e014                	sd	a3,0(s0)
    sp->free_list = o;
ffffffffc020158a:	e780                	sd	s0,8(a5)
    sp->used--;
ffffffffc020158c:	cb98                	sw	a4,16(a5)
    if (size >= (1U << SLUB_MAX_SHIFT)) {
ffffffffc020158e:	02000513          	li	a0,32
ffffffffc0201592:	c41ff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc0201596:	87aa                	mv	a5,a0
        kfree(p2);
        void *p4 = kmalloc(32); // Should reuse freed object
        assert(p4 != NULL);
ffffffffc0201598:	36050763          	beqz	a0,ffffffffc0201906 <slub_check+0x594>
        if (p4 == p2) reuse_count++;
ffffffffc020159c:	f6a414e3          	bne	s0,a0,ffffffffc0201504 <slub_check+0x192>
ffffffffc02015a0:	2b05                	addiw	s6,s6,1
ffffffffc02015a2:	b78d                	j	ffffffffc0201504 <slub_check+0x192>
        kfree(p1);
        kfree(p3);
        kfree(p4);
    }
    cprintf("    [done] 16 rounds completed, object reuse: %d/16 times\n", reuse_count);
ffffffffc02015a4:	85da                	mv	a1,s6
ffffffffc02015a6:	00001517          	auipc	a0,0x1
ffffffffc02015aa:	30250513          	addi	a0,a0,770 # ffffffffc02028a8 <best_fit_pmm_manager+0x440>
ffffffffc02015ae:	b9ffe0ef          	jal	ra,ffffffffc020014c <cprintf>

    // Test 4: Small vs large allocations
    cprintf("[slub]   Test 4: Edge cases (very small and boundary sizes)\n");
ffffffffc02015b2:	00001517          	auipc	a0,0x1
ffffffffc02015b6:	33650513          	addi	a0,a0,822 # ffffffffc02028e8 <best_fit_pmm_manager+0x480>
ffffffffc02015ba:	b93fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    if (size >= (1U << SLUB_MAX_SHIFT)) {
ffffffffc02015be:	4505                	li	a0,1
ffffffffc02015c0:	c13ff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc02015c4:	892a                	mv	s2,a0
ffffffffc02015c6:	4521                	li	a0,8
ffffffffc02015c8:	c0bff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc02015cc:	84aa                	mv	s1,a0
        struct Page *pg = alloc_pages(np);
ffffffffc02015ce:	4505                	li	a0,1
ffffffffc02015d0:	9ffff0ef          	jal	ra,ffffffffc0200fce <alloc_pages>
        if (!pg) return NULL;
ffffffffc02015d4:	42050963          	beqz	a0,ffffffffc0201a06 <slub_check+0x694>
static inline ppn_t page2ppn(struct Page *page) { return page - pages + nbase; }
ffffffffc02015d8:	00005417          	auipc	s0,0x5
ffffffffc02015dc:	b1843403          	ld	s0,-1256(s0) # ffffffffc02060f0 <pages>
ffffffffc02015e0:	40850433          	sub	s0,a0,s0
ffffffffc02015e4:	00002797          	auipc	a5,0x2
ffffffffc02015e8:	8ac7b783          	ld	a5,-1876(a5) # ffffffffc0202e90 <error_string+0x38>
ffffffffc02015ec:	840d                	srai	s0,s0,0x3
ffffffffc02015ee:	02f40433          	mul	s0,s0,a5
ffffffffc02015f2:	00002797          	auipc	a5,0x2
ffffffffc02015f6:	8a67b783          	ld	a5,-1882(a5) # ffffffffc0202e98 <nbase>
ffffffffc02015fa:	943e                	add	s0,s0,a5
    return page2ppn(page) << PGSHIFT;
ffffffffc02015fc:	0432                	slli	s0,s0,0xc
        return (void *)((uintptr_t)pa + va_pa_offset);  // 返回内核 VA
ffffffffc02015fe:	00005797          	auipc	a5,0x5
ffffffffc0201602:	b127b783          	ld	a5,-1262(a5) # ffffffffc0206110 <va_pa_offset>
ffffffffc0201606:	943e                	add	s0,s0,a5
    void *tiny = kmalloc(1);  // Should use 8-byte cache
    void *small = kmalloc(8);
    void *boundary = kmalloc(4096); // Exactly one page
    assert(tiny && small && boundary);
ffffffffc0201608:	3e090f63          	beqz	s2,ffffffffc0201a06 <slub_check+0x694>
ffffffffc020160c:	3e048d63          	beqz	s1,ffffffffc0201a06 <slub_check+0x694>
ffffffffc0201610:	3e040b63          	beqz	s0,ffffffffc0201a06 <slub_check+0x694>
    cprintf("    [alloc] 1B, 8B, 4096B allocations succeeded\n");
ffffffffc0201614:	00001517          	auipc	a0,0x1
ffffffffc0201618:	33450513          	addi	a0,a0,820 # ffffffffc0202948 <best_fit_pmm_manager+0x4e0>
ffffffffc020161c:	b31fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201620:	77fd                	lui	a5,0xfffff
ffffffffc0201622:	00f977b3          	and	a5,s2,a5
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201626:	4f94                	lw	a3,24(a5)
ffffffffc0201628:	4725                	li	a4,9
ffffffffc020162a:	00d76a63          	bltu	a4,a3,ffffffffc020163e <slub_check+0x2cc>
    sp->used--;
ffffffffc020162e:	4b98                	lw	a4,16(a5)
    o->next = sp->free_list;
ffffffffc0201630:	6794                	ld	a3,8(a5)
    sp->used--;
ffffffffc0201632:	377d                	addiw	a4,a4,-1
    o->next = sp->free_list;
ffffffffc0201634:	00d93023          	sd	a3,0(s2)
    sp->free_list = o;
ffffffffc0201638:	0127b423          	sd	s2,8(a5) # fffffffffffff008 <end+0x3fdf8ef0>
    sp->used--;
ffffffffc020163c:	cb98                	sw	a4,16(a5)
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc020163e:	77fd                	lui	a5,0xfffff
ffffffffc0201640:	8fe5                	and	a5,a5,s1
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201642:	4f94                	lw	a3,24(a5)
ffffffffc0201644:	4725                	li	a4,9
ffffffffc0201646:	00d76863          	bltu	a4,a3,ffffffffc0201656 <slub_check+0x2e4>
    sp->used--;
ffffffffc020164a:	4b98                	lw	a4,16(a5)
    o->next = sp->free_list;
ffffffffc020164c:	6794                	ld	a3,8(a5)
    sp->used--;
ffffffffc020164e:	377d                	addiw	a4,a4,-1
    o->next = sp->free_list;
ffffffffc0201650:	e094                	sd	a3,0(s1)
    sp->free_list = o;
ffffffffc0201652:	e784                	sd	s1,8(a5)
    sp->used--;
ffffffffc0201654:	cb98                	sw	a4,16(a5)
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201656:	77fd                	lui	a5,0xfffff
ffffffffc0201658:	8fe1                	and	a5,a5,s0
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc020165a:	4f94                	lw	a3,24(a5)
ffffffffc020165c:	4725                	li	a4,9
ffffffffc020165e:	00d76863          	bltu	a4,a3,ffffffffc020166e <slub_check+0x2fc>
    sp->used--;
ffffffffc0201662:	4b98                	lw	a4,16(a5)
    o->next = sp->free_list;
ffffffffc0201664:	6794                	ld	a3,8(a5)
    sp->used--;
ffffffffc0201666:	377d                	addiw	a4,a4,-1
    o->next = sp->free_list;
ffffffffc0201668:	e014                	sd	a3,0(s0)
    sp->free_list = o;
ffffffffc020166a:	e780                	sd	s0,8(a5)
    sp->used--;
ffffffffc020166c:	cb98                	sw	a4,16(a5)
    kfree(tiny);
    kfree(small);
    kfree(boundary);
    cprintf("    [free] all edge case objects freed\n");
ffffffffc020166e:	00001517          	auipc	a0,0x1
ffffffffc0201672:	31250513          	addi	a0,a0,786 # ffffffffc0202980 <best_fit_pmm_manager+0x518>
ffffffffc0201676:	ad7fe0ef          	jal	ra,ffffffffc020014c <cprintf>

    // Test 5: Stress test with many small objects
    cprintf("[slub]   Test 5: Stress test (256 objects, various sizes)\n");
ffffffffc020167a:	00001517          	auipc	a0,0x1
ffffffffc020167e:	32e50513          	addi	a0,a0,814 # ffffffffc02029a8 <best_fit_pmm_manager+0x540>
ffffffffc0201682:	acbfe0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("[slub_check] start stress tests\n");
ffffffffc0201686:	00001517          	auipc	a0,0x1
ffffffffc020168a:	36250513          	addi	a0,a0,866 # ffffffffc02029e8 <best_fit_pmm_manager+0x580>
ffffffffc020168e:	abffe0ef          	jal	ra,ffffffffc020014c <cprintf>
    void *stress_objs[256];
    size_t stress_sizes[256];
    unsigned seed = 0x1234;
    int alloc_count = 0;
    for (int i = 0; i < 256; i++) {
ffffffffc0201692:	6785                	lui	a5,0x1
ffffffffc0201694:	0814                	addi	a3,sp,16
ffffffffc0201696:	15078713          	addi	a4,a5,336 # 1150 <kern_entry-0xffffffffc01feeb0>
ffffffffc020169a:	9736                	add	a4,a4,a3
ffffffffc020169c:	7a7d                	lui	s4,0xfffff
ffffffffc020169e:	9a3a                	add	s4,s4,a4
ffffffffc02016a0:	15078a93          	addi	s5,a5,336
ffffffffc02016a4:	95078713          	addi	a4,a5,-1712
        seed = seed * 1103515245 + 12345;
ffffffffc02016a8:	41c659b7          	lui	s3,0x41c65
    unsigned seed = 0x1234;
ffffffffc02016ac:	6785                	lui	a5,0x1
        seed = seed * 1103515245 + 12345;
ffffffffc02016ae:	690d                	lui	s2,0x3
ffffffffc02016b0:	00e68c33          	add	s8,a3,a4
ffffffffc02016b4:	9ab6                	add	s5,s5,a3
    cprintf("[slub_check] start stress tests\n");
ffffffffc02016b6:	8d52                	mv	s10,s4
    int alloc_count = 0;
ffffffffc02016b8:	4481                	li	s1,0
    unsigned seed = 0x1234;
ffffffffc02016ba:	23478413          	addi	s0,a5,564 # 1234 <kern_entry-0xffffffffc01fedcc>
        seed = seed * 1103515245 + 12345;
ffffffffc02016be:	e6d9899b          	addiw	s3,s3,-403
ffffffffc02016c2:	0399091b          	addiw	s2,s2,57
        stress_sizes[i] = s;
        stress_objs[i] = kmalloc(s);
        if (stress_objs[i]) {
            alloc_count++;
            // Write size as verification
            if (s >= sizeof(size_t)) {
ffffffffc02016c6:	4b1d                	li	s6,7
        seed = seed * 1103515245 + 12345;
ffffffffc02016c8:	033407bb          	mulw	a5,s0,s3
ffffffffc02016cc:	0127843b          	addw	s0,a5,s2
        size_t s = ((seed >> 16) % 1024) + 1; // 1..1024（随机生成请求大小，最多 1KB）
ffffffffc02016d0:	0104571b          	srliw	a4,s0,0x10
ffffffffc02016d4:	3ff77713          	andi	a4,a4,1023
ffffffffc02016d8:	00170c93          	addi	s9,a4,1
        stress_objs[i] = kmalloc(s);
ffffffffc02016dc:	8566                	mv	a0,s9
        stress_sizes[i] = s;
ffffffffc02016de:	019c3023          	sd	s9,0(s8) # ff0000 <kern_entry-0xffffffffbf210000>
        stress_objs[i] = kmalloc(s);
ffffffffc02016e2:	c37ff0ef          	jal	ra,ffffffffc0201318 <kmalloc>
ffffffffc02016e6:	00ad3023          	sd	a0,0(s10)
        if (stress_objs[i]) {
ffffffffc02016ea:	c511                	beqz	a0,ffffffffc02016f6 <slub_check+0x384>
            alloc_count++;
ffffffffc02016ec:	2485                	addiw	s1,s1,1
            if (s >= sizeof(size_t)) {
ffffffffc02016ee:	019b7463          	bgeu	s6,s9,ffffffffc02016f6 <slub_check+0x384>
                *(size_t *)stress_objs[i] = s;
ffffffffc02016f2:	01953023          	sd	s9,0(a0)
    for (int i = 0; i < 256; i++) {
ffffffffc02016f6:	0c21                	addi	s8,s8,8
ffffffffc02016f8:	0d21                	addi	s10,s10,8
ffffffffc02016fa:	fd5c17e3          	bne	s8,s5,ffffffffc02016c8 <slub_check+0x356>
            }
        }
    }
    cprintf("    [stress] allocated %d/256 objects (1-1024 bytes)\n", alloc_count);
ffffffffc02016fe:	85a6                	mv	a1,s1
ffffffffc0201700:	00001517          	auipc	a0,0x1
ffffffffc0201704:	31050513          	addi	a0,a0,784 # ffffffffc0202a10 <best_fit_pmm_manager+0x5a8>
ffffffffc0201708:	a45fe0ef          	jal	ra,ffffffffc020014c <cprintf>

    // Verify and free in random order（倒序模拟"随机释放"）
    int freed_count = 0;
    for (int i = 255; i >= 0; i--) {
ffffffffc020170c:	6685                	lui	a3,0x1
ffffffffc020170e:	15068713          	addi	a4,a3,336 # 1150 <kern_entry-0xffffffffc01feeb0>
ffffffffc0201712:	0810                	addi	a2,sp,16
ffffffffc0201714:	9732                	add	a4,a4,a2
ffffffffc0201716:	77fd                	lui	a5,0xfffff
ffffffffc0201718:	97ba                	add	a5,a5,a4
ffffffffc020171a:	14868713          	addi	a4,a3,328
ffffffffc020171e:	e43e                	sd	a5,8(sp)
ffffffffc0201720:	00e606b3          	add	a3,a2,a4
ffffffffc0201724:	7f878793          	addi	a5,a5,2040 # fffffffffffff7f8 <end+0x3fdf96e0>
    int freed_count = 0;
ffffffffc0201728:	4581                	li	a1,0
        if (stress_objs[i]) {
            size_t s = stress_sizes[i];
            if (s >= sizeof(size_t)) {
ffffffffc020172a:	489d                	li	a7,7
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc020172c:	7e7d                	lui	t3,0xfffff
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc020172e:	4325                	li	t1,9
        if (stress_objs[i]) {
ffffffffc0201730:	6398                	ld	a4,0(a5)
ffffffffc0201732:	c70d                	beqz	a4,ffffffffc020175c <slub_check+0x3ea>
            size_t s = stress_sizes[i];
ffffffffc0201734:	6290                	ld	a2,0(a3)
            if (s >= sizeof(size_t)) {
ffffffffc0201736:	00c8f563          	bgeu	a7,a2,ffffffffc0201740 <slub_check+0x3ce>
                assert(*(size_t *)stress_objs[i] == s);
ffffffffc020173a:	6308                	ld	a0,0(a4)
ffffffffc020173c:	18c51563          	bne	a0,a2,ffffffffc02018c6 <slub_check+0x554>
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201740:	01c77633          	and	a2,a4,t3
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201744:	4e08                	lw	a0,24(a2)
ffffffffc0201746:	00a36a63          	bltu	t1,a0,ffffffffc020175a <slub_check+0x3e8>
    sp->used--;
ffffffffc020174a:	4a08                	lw	a0,16(a2)
    o->next = sp->free_list;
ffffffffc020174c:	00863803          	ld	a6,8(a2) # 1008 <kern_entry-0xffffffffc01feff8>
    sp->used--;
ffffffffc0201750:	357d                	addiw	a0,a0,-1
    o->next = sp->free_list;
ffffffffc0201752:	01073023          	sd	a6,0(a4)
    sp->free_list = o;
ffffffffc0201756:	e618                	sd	a4,8(a2)
    sp->used--;
ffffffffc0201758:	ca08                	sw	a0,16(a2)
            }
            kfree(stress_objs[i]);
            freed_count++;
ffffffffc020175a:	2585                	addiw	a1,a1,1
    for (int i = 255; i >= 0; i--) {
ffffffffc020175c:	ff878713          	addi	a4,a5,-8
ffffffffc0201760:	16e1                	addi	a3,a3,-8
ffffffffc0201762:	01478463          	beq	a5,s4,ffffffffc020176a <slub_check+0x3f8>
ffffffffc0201766:	87ba                	mv	a5,a4
ffffffffc0201768:	b7e1                	j	ffffffffc0201730 <slub_check+0x3be>
        }
    }
    cprintf("    [stress] all %d objects verified and freed\n", freed_count);
ffffffffc020176a:	00001517          	auipc	a0,0x1
ffffffffc020176e:	2fe50513          	addi	a0,a0,766 # ffffffffc0202a68 <best_fit_pmm_manager+0x600>
ffffffffc0201772:	9dbfe0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("[slub_check] stress tests done\n");
ffffffffc0201776:	00001517          	auipc	a0,0x1
ffffffffc020177a:	32250513          	addi	a0,a0,802 # ffffffffc0202a98 <best_fit_pmm_manager+0x630>
ffffffffc020177e:	9cffe0ef          	jal	ra,ffffffffc020014c <cprintf>

    // Test 6: Verify different size classes don't interfere
    cprintf("[slub]   Test 6: Cache isolation test\n");
ffffffffc0201782:	00001517          	auipc	a0,0x1
ffffffffc0201786:	33650513          	addi	a0,a0,822 # ffffffffc0202ab8 <best_fit_pmm_manager+0x650>
ffffffffc020178a:	9c3fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    if (size >= (1U << SLUB_MAX_SHIFT)) {
ffffffffc020178e:	4541                	li	a0,16
ffffffffc0201790:	a43ff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc0201794:	89aa                	mv	s3,a0
ffffffffc0201796:	02000513          	li	a0,32
ffffffffc020179a:	a39ff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc020179e:	84aa                	mv	s1,a0
ffffffffc02017a0:	04000513          	li	a0,64
ffffffffc02017a4:	a2fff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
    void *a16 = kmalloc(16);
    void *a32 = kmalloc(32);
    void *a64 = kmalloc(64);
    *(int *)a16 = 16;
ffffffffc02017a8:	47c1                	li	a5,16
ffffffffc02017aa:	00f9a023          	sw	a5,0(s3) # 41c65000 <kern_entry-0xffffffff7e59b000>
    *(int *)a32 = 32;
ffffffffc02017ae:	02000793          	li	a5,32
ffffffffc02017b2:	c09c                	sw	a5,0(s1)
    *(int *)a64 = 64;
ffffffffc02017b4:	04000793          	li	a5,64
ffffffffc02017b8:	c11c                	sw	a5,0(a0)
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc02017ba:	77fd                	lui	a5,0xfffff
ffffffffc02017bc:	8fe5                	and	a5,a5,s1
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc02017be:	4f94                	lw	a3,24(a5)
ffffffffc02017c0:	4725                	li	a4,9
ffffffffc02017c2:	892a                	mv	s2,a0
ffffffffc02017c4:	00d76863          	bltu	a4,a3,ffffffffc02017d4 <slub_check+0x462>
    sp->used--;
ffffffffc02017c8:	4b98                	lw	a4,16(a5)
    o->next = sp->free_list;
ffffffffc02017ca:	6794                	ld	a3,8(a5)
    sp->used--;
ffffffffc02017cc:	377d                	addiw	a4,a4,-1
    o->next = sp->free_list;
ffffffffc02017ce:	e094                	sd	a3,0(s1)
    sp->free_list = o;
ffffffffc02017d0:	e784                	sd	s1,8(a5)
    sp->used--;
ffffffffc02017d2:	cb98                	sw	a4,16(a5)
    if (size >= (1U << SLUB_MAX_SHIFT)) {
ffffffffc02017d4:	02000513          	li	a0,32
ffffffffc02017d8:	9fbff0ef          	jal	ra,ffffffffc02011d2 <kmalloc.part.0>
ffffffffc02017dc:	842a                	mv	s0,a0
    kfree(a32);
    void *b32 = kmalloc(32);
    assert(b32 != NULL);
ffffffffc02017de:	1e050463          	beqz	a0,ffffffffc02019c6 <slub_check+0x654>
    // Verify other objects not corrupted（不同 cache 互不影响）
    assert(*(int *)a16 == 16);
ffffffffc02017e2:	0009a703          	lw	a4,0(s3)
ffffffffc02017e6:	47c1                	li	a5,16
ffffffffc02017e8:	1af71f63          	bne	a4,a5,ffffffffc02019a6 <slub_check+0x634>
    assert(*(int *)a64 == 64);
ffffffffc02017ec:	00092703          	lw	a4,0(s2) # 3000 <kern_entry-0xffffffffc01fd000>
ffffffffc02017f0:	04000793          	li	a5,64
ffffffffc02017f4:	1ef71963          	bne	a4,a5,ffffffffc02019e6 <slub_check+0x674>
    cprintf("    [done] cache isolation verified, reuse=%s\n", (b32 == a32) ? "yes" : "no");
ffffffffc02017f8:	00001597          	auipc	a1,0x1
ffffffffc02017fc:	e2058593          	addi	a1,a1,-480 # ffffffffc0202618 <best_fit_pmm_manager+0x1b0>
ffffffffc0201800:	00950663          	beq	a0,s1,ffffffffc020180c <slub_check+0x49a>
ffffffffc0201804:	00001597          	auipc	a1,0x1
ffffffffc0201808:	e1c58593          	addi	a1,a1,-484 # ffffffffc0202620 <best_fit_pmm_manager+0x1b8>
ffffffffc020180c:	00001517          	auipc	a0,0x1
ffffffffc0201810:	40c50513          	addi	a0,a0,1036 # ffffffffc0202c18 <best_fit_pmm_manager+0x7b0>
ffffffffc0201814:	939fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201818:	77fd                	lui	a5,0xfffff
ffffffffc020181a:	00f9f7b3          	and	a5,s3,a5
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc020181e:	4f94                	lw	a3,24(a5)
ffffffffc0201820:	4725                	li	a4,9
ffffffffc0201822:	00d76a63          	bltu	a4,a3,ffffffffc0201836 <slub_check+0x4c4>
    sp->used--;
ffffffffc0201826:	4b98                	lw	a4,16(a5)
    o->next = sp->free_list;
ffffffffc0201828:	6794                	ld	a3,8(a5)
    sp->used--;
ffffffffc020182a:	377d                	addiw	a4,a4,-1
    o->next = sp->free_list;
ffffffffc020182c:	00d9b023          	sd	a3,0(s3)
    sp->free_list = o;
ffffffffc0201830:	0137b423          	sd	s3,8(a5) # fffffffffffff008 <end+0x3fdf8ef0>
    sp->used--;
ffffffffc0201834:	cb98                	sw	a4,16(a5)
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc0201836:	77fd                	lui	a5,0xfffff
ffffffffc0201838:	8fe1                	and	a5,a5,s0
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc020183a:	4f94                	lw	a3,24(a5)
ffffffffc020183c:	4725                	li	a4,9
ffffffffc020183e:	00d76863          	bltu	a4,a3,ffffffffc020184e <slub_check+0x4dc>
    sp->used--;
ffffffffc0201842:	4b98                	lw	a4,16(a5)
    o->next = sp->free_list;
ffffffffc0201844:	6794                	ld	a3,8(a5)
    sp->used--;
ffffffffc0201846:	377d                	addiw	a4,a4,-1
    o->next = sp->free_list;
ffffffffc0201848:	e014                	sd	a3,0(s0)
    sp->free_list = o;
ffffffffc020184a:	e780                	sd	s0,8(a5)
    sp->used--;
ffffffffc020184c:	cb98                	sw	a4,16(a5)
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
ffffffffc020184e:	77fd                	lui	a5,0xfffff
ffffffffc0201850:	00f977b3          	and	a5,s2,a5
    if (sp->cache_idx >= SLUB_NCACHE) {
ffffffffc0201854:	4f94                	lw	a3,24(a5)
ffffffffc0201856:	4725                	li	a4,9
ffffffffc0201858:	00d76a63          	bltu	a4,a3,ffffffffc020186c <slub_check+0x4fa>
    sp->used--;
ffffffffc020185c:	4b98                	lw	a4,16(a5)
    o->next = sp->free_list;
ffffffffc020185e:	6794                	ld	a3,8(a5)
    sp->used--;
ffffffffc0201860:	377d                	addiw	a4,a4,-1
    o->next = sp->free_list;
ffffffffc0201862:	00d93023          	sd	a3,0(s2)
    sp->free_list = o;
ffffffffc0201866:	0127b423          	sd	s2,8(a5) # fffffffffffff008 <end+0x3fdf8ef0>
    sp->used--;
ffffffffc020186a:	cb98                	sw	a4,16(a5)
    kfree(a16);
    kfree(b32);
    kfree(a64);

    // Test 7: NULL pointer handling
    cprintf("[slub]   Test 7: NULL pointer handling\n");
ffffffffc020186c:	00001517          	auipc	a0,0x1
ffffffffc0201870:	2b450513          	addi	a0,a0,692 # ffffffffc0202b20 <best_fit_pmm_manager+0x6b8>
ffffffffc0201874:	8d9fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    kfree(NULL); // Should not crash
    void *zero_size = kmalloc(0); // Should return NULL
    assert(zero_size == NULL);
    cprintf("    [done] kfree(NULL) safe, kmalloc(0) returns NULL\n");
ffffffffc0201878:	00001517          	auipc	a0,0x1
ffffffffc020187c:	2d050513          	addi	a0,a0,720 # ffffffffc0202b48 <best_fit_pmm_manager+0x6e0>
ffffffffc0201880:	8cdfe0ef          	jal	ra,ffffffffc020014c <cprintf>

    cprintf("[slub_check] ===== SLUB ALLOCATOR TEST SUMMARY =====\n");
ffffffffc0201884:	00001517          	auipc	a0,0x1
ffffffffc0201888:	2fc50513          	addi	a0,a0,764 # ffffffffc0202b80 <best_fit_pmm_manager+0x718>
ffffffffc020188c:	8c1fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("[slub] slub_check done - all tests passed!\n");
ffffffffc0201890:	00001517          	auipc	a0,0x1
ffffffffc0201894:	32850513          	addi	a0,a0,808 # ffffffffc0202bb8 <best_fit_pmm_manager+0x750>
ffffffffc0201898:	8b5fe0ef          	jal	ra,ffffffffc020014c <cprintf>
    cprintf("[slub_check] finished, slub_check() succeeded!\n");
}
ffffffffc020189c:	6285                	lui	t0,0x1
ffffffffc020189e:	9116                	add	sp,sp,t0
ffffffffc02018a0:	70fa                	ld	ra,440(sp)
ffffffffc02018a2:	745a                	ld	s0,432(sp)
ffffffffc02018a4:	74ba                	ld	s1,424(sp)
ffffffffc02018a6:	791a                	ld	s2,416(sp)
ffffffffc02018a8:	69fa                	ld	s3,408(sp)
ffffffffc02018aa:	6a5a                	ld	s4,400(sp)
ffffffffc02018ac:	6aba                	ld	s5,392(sp)
ffffffffc02018ae:	6b1a                	ld	s6,384(sp)
ffffffffc02018b0:	7bf6                	ld	s7,376(sp)
ffffffffc02018b2:	7c56                	ld	s8,368(sp)
ffffffffc02018b4:	7cb6                	ld	s9,360(sp)
ffffffffc02018b6:	7d16                	ld	s10,352(sp)
    cprintf("[slub_check] finished, slub_check() succeeded!\n");
ffffffffc02018b8:	00001517          	auipc	a0,0x1
ffffffffc02018bc:	33050513          	addi	a0,a0,816 # ffffffffc0202be8 <best_fit_pmm_manager+0x780>
}
ffffffffc02018c0:	6139                	addi	sp,sp,448
    cprintf("[slub_check] finished, slub_check() succeeded!\n");
ffffffffc02018c2:	88bfe06f          	j	ffffffffc020014c <cprintf>
                assert(*(size_t *)stress_objs[i] == s);
ffffffffc02018c6:	00001697          	auipc	a3,0x1
ffffffffc02018ca:	18268693          	addi	a3,a3,386 # ffffffffc0202a48 <best_fit_pmm_manager+0x5e0>
ffffffffc02018ce:	00001617          	auipc	a2,0x1
ffffffffc02018d2:	85a60613          	addi	a2,a2,-1958 # ffffffffc0202128 <etext+0x26e>
ffffffffc02018d6:	1cb00593          	li	a1,459
ffffffffc02018da:	00001517          	auipc	a0,0x1
ffffffffc02018de:	e1650513          	addi	a0,a0,-490 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc02018e2:	8e1fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
        assert(p1 && p2 && p3);
ffffffffc02018e6:	00001697          	auipc	a3,0x1
ffffffffc02018ea:	fa268693          	addi	a3,a3,-94 # ffffffffc0202888 <best_fit_pmm_manager+0x420>
ffffffffc02018ee:	00001617          	auipc	a2,0x1
ffffffffc02018f2:	83a60613          	addi	a2,a2,-1990 # ffffffffc0202128 <etext+0x26e>
ffffffffc02018f6:	19800593          	li	a1,408
ffffffffc02018fa:	00001517          	auipc	a0,0x1
ffffffffc02018fe:	df650513          	addi	a0,a0,-522 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc0201902:	8c1fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
        assert(p4 != NULL);
ffffffffc0201906:	00001697          	auipc	a3,0x1
ffffffffc020190a:	f9268693          	addi	a3,a3,-110 # ffffffffc0202898 <best_fit_pmm_manager+0x430>
ffffffffc020190e:	00001617          	auipc	a2,0x1
ffffffffc0201912:	81a60613          	addi	a2,a2,-2022 # ffffffffc0202128 <etext+0x26e>
ffffffffc0201916:	19b00593          	li	a1,411
ffffffffc020191a:	00001517          	auipc	a0,0x1
ffffffffc020191e:	dd650513          	addi	a0,a0,-554 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc0201922:	8a1fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
        assert(*(int *)objs[i] == i);
ffffffffc0201926:	00001697          	auipc	a3,0x1
ffffffffc020192a:	eca68693          	addi	a3,a3,-310 # ffffffffc02027f0 <best_fit_pmm_manager+0x388>
ffffffffc020192e:	00000617          	auipc	a2,0x0
ffffffffc0201932:	7fa60613          	addi	a2,a2,2042 # ffffffffc0202128 <etext+0x26e>
ffffffffc0201936:	18a00593          	li	a1,394
ffffffffc020193a:	00001517          	auipc	a0,0x1
ffffffffc020193e:	db650513          	addi	a0,a0,-586 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc0201942:	881fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
        assert(objs[i] != NULL);
ffffffffc0201946:	00001697          	auipc	a3,0x1
ffffffffc020194a:	e9a68693          	addi	a3,a3,-358 # ffffffffc02027e0 <best_fit_pmm_manager+0x378>
ffffffffc020194e:	00000617          	auipc	a2,0x0
ffffffffc0201952:	7da60613          	addi	a2,a2,2010 # ffffffffc0202128 <etext+0x26e>
ffffffffc0201956:	18400593          	li	a1,388
ffffffffc020195a:	00001517          	auipc	a0,0x1
ffffffffc020195e:	d9650513          	addi	a0,a0,-618 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc0201962:	861fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
                assert(*(unsigned int *)ptrs[i] == 0xDEADBEEF);
ffffffffc0201966:	00001697          	auipc	a3,0x1
ffffffffc020196a:	dd268693          	addi	a3,a3,-558 # ffffffffc0202738 <best_fit_pmm_manager+0x2d0>
ffffffffc020196e:	00000617          	auipc	a2,0x0
ffffffffc0201972:	7ba60613          	addi	a2,a2,1978 # ffffffffc0202128 <etext+0x26e>
ffffffffc0201976:	17800593          	li	a1,376
ffffffffc020197a:	00001517          	auipc	a0,0x1
ffffffffc020197e:	d7650513          	addi	a0,a0,-650 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc0201982:	841fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
        assert(ptrs[i] != NULL);
ffffffffc0201986:	00001697          	auipc	a3,0x1
ffffffffc020198a:	d5a68693          	addi	a3,a3,-678 # ffffffffc02026e0 <best_fit_pmm_manager+0x278>
ffffffffc020198e:	00000617          	auipc	a2,0x0
ffffffffc0201992:	79a60613          	addi	a2,a2,1946 # ffffffffc0202128 <etext+0x26e>
ffffffffc0201996:	16c00593          	li	a1,364
ffffffffc020199a:	00001517          	auipc	a0,0x1
ffffffffc020199e:	d5650513          	addi	a0,a0,-682 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc02019a2:	821fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(*(int *)a16 == 16);
ffffffffc02019a6:	00001697          	auipc	a3,0x1
ffffffffc02019aa:	14a68693          	addi	a3,a3,330 # ffffffffc0202af0 <best_fit_pmm_manager+0x688>
ffffffffc02019ae:	00000617          	auipc	a2,0x0
ffffffffc02019b2:	77a60613          	addi	a2,a2,1914 # ffffffffc0202128 <etext+0x26e>
ffffffffc02019b6:	1e000593          	li	a1,480
ffffffffc02019ba:	00001517          	auipc	a0,0x1
ffffffffc02019be:	d3650513          	addi	a0,a0,-714 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc02019c2:	801fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(b32 != NULL);
ffffffffc02019c6:	00001697          	auipc	a3,0x1
ffffffffc02019ca:	11a68693          	addi	a3,a3,282 # ffffffffc0202ae0 <best_fit_pmm_manager+0x678>
ffffffffc02019ce:	00000617          	auipc	a2,0x0
ffffffffc02019d2:	75a60613          	addi	a2,a2,1882 # ffffffffc0202128 <etext+0x26e>
ffffffffc02019d6:	1de00593          	li	a1,478
ffffffffc02019da:	00001517          	auipc	a0,0x1
ffffffffc02019de:	d1650513          	addi	a0,a0,-746 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc02019e2:	fe0fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(*(int *)a64 == 64);
ffffffffc02019e6:	00001697          	auipc	a3,0x1
ffffffffc02019ea:	12268693          	addi	a3,a3,290 # ffffffffc0202b08 <best_fit_pmm_manager+0x6a0>
ffffffffc02019ee:	00000617          	auipc	a2,0x0
ffffffffc02019f2:	73a60613          	addi	a2,a2,1850 # ffffffffc0202128 <etext+0x26e>
ffffffffc02019f6:	1e100593          	li	a1,481
ffffffffc02019fa:	00001517          	auipc	a0,0x1
ffffffffc02019fe:	cf650513          	addi	a0,a0,-778 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc0201a02:	fc0fe0ef          	jal	ra,ffffffffc02001c2 <__panic>
    assert(tiny && small && boundary);
ffffffffc0201a06:	00001697          	auipc	a3,0x1
ffffffffc0201a0a:	f2268693          	addi	a3,a3,-222 # ffffffffc0202928 <best_fit_pmm_manager+0x4c0>
ffffffffc0201a0e:	00000617          	auipc	a2,0x0
ffffffffc0201a12:	71a60613          	addi	a2,a2,1818 # ffffffffc0202128 <etext+0x26e>
ffffffffc0201a16:	1a800593          	li	a1,424
ffffffffc0201a1a:	00001517          	auipc	a0,0x1
ffffffffc0201a1e:	cd650513          	addi	a0,a0,-810 # ffffffffc02026f0 <best_fit_pmm_manager+0x288>
ffffffffc0201a22:	fa0fe0ef          	jal	ra,ffffffffc02001c2 <__panic>

ffffffffc0201a26 <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
ffffffffc0201a26:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0201a2a:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
ffffffffc0201a2c:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0201a30:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
ffffffffc0201a32:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0201a36:	f022                	sd	s0,32(sp)
ffffffffc0201a38:	ec26                	sd	s1,24(sp)
ffffffffc0201a3a:	e84a                	sd	s2,16(sp)
ffffffffc0201a3c:	f406                	sd	ra,40(sp)
ffffffffc0201a3e:	e44e                	sd	s3,8(sp)
ffffffffc0201a40:	84aa                	mv	s1,a0
ffffffffc0201a42:	892e                	mv	s2,a1
    // first recursively print all preceding (more significant) digits
    if (num >= base) {
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
ffffffffc0201a44:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
ffffffffc0201a48:	2a01                	sext.w	s4,s4
    if (num >= base) {
ffffffffc0201a4a:	03067e63          	bgeu	a2,a6,ffffffffc0201a86 <printnum+0x60>
ffffffffc0201a4e:	89be                	mv	s3,a5
        while (-- width > 0)
ffffffffc0201a50:	00805763          	blez	s0,ffffffffc0201a5e <printnum+0x38>
ffffffffc0201a54:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
ffffffffc0201a56:	85ca                	mv	a1,s2
ffffffffc0201a58:	854e                	mv	a0,s3
ffffffffc0201a5a:	9482                	jalr	s1
        while (-- width > 0)
ffffffffc0201a5c:	fc65                	bnez	s0,ffffffffc0201a54 <printnum+0x2e>
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0201a5e:	1a02                	slli	s4,s4,0x20
ffffffffc0201a60:	00001797          	auipc	a5,0x1
ffffffffc0201a64:	1e878793          	addi	a5,a5,488 # ffffffffc0202c48 <best_fit_pmm_manager+0x7e0>
ffffffffc0201a68:	020a5a13          	srli	s4,s4,0x20
ffffffffc0201a6c:	9a3e                	add	s4,s4,a5
}
ffffffffc0201a6e:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0201a70:	000a4503          	lbu	a0,0(s4) # fffffffffffff000 <end+0x3fdf8ee8>
}
ffffffffc0201a74:	70a2                	ld	ra,40(sp)
ffffffffc0201a76:	69a2                	ld	s3,8(sp)
ffffffffc0201a78:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0201a7a:	85ca                	mv	a1,s2
ffffffffc0201a7c:	87a6                	mv	a5,s1
}
ffffffffc0201a7e:	6942                	ld	s2,16(sp)
ffffffffc0201a80:	64e2                	ld	s1,24(sp)
ffffffffc0201a82:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0201a84:	8782                	jr	a5
        printnum(putch, putdat, result, base, width - 1, padc);
ffffffffc0201a86:	03065633          	divu	a2,a2,a6
ffffffffc0201a8a:	8722                	mv	a4,s0
ffffffffc0201a8c:	f9bff0ef          	jal	ra,ffffffffc0201a26 <printnum>
ffffffffc0201a90:	b7f9                	j	ffffffffc0201a5e <printnum+0x38>

ffffffffc0201a92 <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
ffffffffc0201a92:	7119                	addi	sp,sp,-128
ffffffffc0201a94:	f4a6                	sd	s1,104(sp)
ffffffffc0201a96:	f0ca                	sd	s2,96(sp)
ffffffffc0201a98:	ecce                	sd	s3,88(sp)
ffffffffc0201a9a:	e8d2                	sd	s4,80(sp)
ffffffffc0201a9c:	e4d6                	sd	s5,72(sp)
ffffffffc0201a9e:	e0da                	sd	s6,64(sp)
ffffffffc0201aa0:	fc5e                	sd	s7,56(sp)
ffffffffc0201aa2:	f06a                	sd	s10,32(sp)
ffffffffc0201aa4:	fc86                	sd	ra,120(sp)
ffffffffc0201aa6:	f8a2                	sd	s0,112(sp)
ffffffffc0201aa8:	f862                	sd	s8,48(sp)
ffffffffc0201aaa:	f466                	sd	s9,40(sp)
ffffffffc0201aac:	ec6e                	sd	s11,24(sp)
ffffffffc0201aae:	892a                	mv	s2,a0
ffffffffc0201ab0:	84ae                	mv	s1,a1
ffffffffc0201ab2:	8d32                	mv	s10,a2
ffffffffc0201ab4:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0201ab6:	02500993          	li	s3,37
            putch(ch, putdat);
        }

        // Process a %-escape sequence
        char padc = ' ';
        width = precision = -1;
ffffffffc0201aba:	5b7d                	li	s6,-1
ffffffffc0201abc:	00001a97          	auipc	s5,0x1
ffffffffc0201ac0:	1c0a8a93          	addi	s5,s5,448 # ffffffffc0202c7c <best_fit_pmm_manager+0x814>
        case 'e':
            err = va_arg(ap, int);
            if (err < 0) {
                err = -err;
            }
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0201ac4:	00001b97          	auipc	s7,0x1
ffffffffc0201ac8:	394b8b93          	addi	s7,s7,916 # ffffffffc0202e58 <error_string>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0201acc:	000d4503          	lbu	a0,0(s10)
ffffffffc0201ad0:	001d0413          	addi	s0,s10,1
ffffffffc0201ad4:	01350a63          	beq	a0,s3,ffffffffc0201ae8 <vprintfmt+0x56>
            if (ch == '\0') {
ffffffffc0201ad8:	c121                	beqz	a0,ffffffffc0201b18 <vprintfmt+0x86>
            putch(ch, putdat);
ffffffffc0201ada:	85a6                	mv	a1,s1
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0201adc:	0405                	addi	s0,s0,1
            putch(ch, putdat);
ffffffffc0201ade:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0201ae0:	fff44503          	lbu	a0,-1(s0)
ffffffffc0201ae4:	ff351ae3          	bne	a0,s3,ffffffffc0201ad8 <vprintfmt+0x46>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201ae8:	00044603          	lbu	a2,0(s0)
        char padc = ' ';
ffffffffc0201aec:	02000793          	li	a5,32
        lflag = altflag = 0;
ffffffffc0201af0:	4c81                	li	s9,0
ffffffffc0201af2:	4881                	li	a7,0
        width = precision = -1;
ffffffffc0201af4:	5c7d                	li	s8,-1
ffffffffc0201af6:	5dfd                	li	s11,-1
ffffffffc0201af8:	05500513          	li	a0,85
                if (ch < '0' || ch > '9') {
ffffffffc0201afc:	4825                	li	a6,9
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201afe:	fdd6059b          	addiw	a1,a2,-35
ffffffffc0201b02:	0ff5f593          	zext.b	a1,a1
ffffffffc0201b06:	00140d13          	addi	s10,s0,1
ffffffffc0201b0a:	04b56263          	bltu	a0,a1,ffffffffc0201b4e <vprintfmt+0xbc>
ffffffffc0201b0e:	058a                	slli	a1,a1,0x2
ffffffffc0201b10:	95d6                	add	a1,a1,s5
ffffffffc0201b12:	4194                	lw	a3,0(a1)
ffffffffc0201b14:	96d6                	add	a3,a3,s5
ffffffffc0201b16:	8682                	jr	a3
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
ffffffffc0201b18:	70e6                	ld	ra,120(sp)
ffffffffc0201b1a:	7446                	ld	s0,112(sp)
ffffffffc0201b1c:	74a6                	ld	s1,104(sp)
ffffffffc0201b1e:	7906                	ld	s2,96(sp)
ffffffffc0201b20:	69e6                	ld	s3,88(sp)
ffffffffc0201b22:	6a46                	ld	s4,80(sp)
ffffffffc0201b24:	6aa6                	ld	s5,72(sp)
ffffffffc0201b26:	6b06                	ld	s6,64(sp)
ffffffffc0201b28:	7be2                	ld	s7,56(sp)
ffffffffc0201b2a:	7c42                	ld	s8,48(sp)
ffffffffc0201b2c:	7ca2                	ld	s9,40(sp)
ffffffffc0201b2e:	7d02                	ld	s10,32(sp)
ffffffffc0201b30:	6de2                	ld	s11,24(sp)
ffffffffc0201b32:	6109                	addi	sp,sp,128
ffffffffc0201b34:	8082                	ret
            padc = '0';
ffffffffc0201b36:	87b2                	mv	a5,a2
            goto reswitch;
ffffffffc0201b38:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201b3c:	846a                	mv	s0,s10
ffffffffc0201b3e:	00140d13          	addi	s10,s0,1
ffffffffc0201b42:	fdd6059b          	addiw	a1,a2,-35
ffffffffc0201b46:	0ff5f593          	zext.b	a1,a1
ffffffffc0201b4a:	fcb572e3          	bgeu	a0,a1,ffffffffc0201b0e <vprintfmt+0x7c>
            putch('%', putdat);
ffffffffc0201b4e:	85a6                	mv	a1,s1
ffffffffc0201b50:	02500513          	li	a0,37
ffffffffc0201b54:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
ffffffffc0201b56:	fff44783          	lbu	a5,-1(s0)
ffffffffc0201b5a:	8d22                	mv	s10,s0
ffffffffc0201b5c:	f73788e3          	beq	a5,s3,ffffffffc0201acc <vprintfmt+0x3a>
ffffffffc0201b60:	ffed4783          	lbu	a5,-2(s10)
ffffffffc0201b64:	1d7d                	addi	s10,s10,-1
ffffffffc0201b66:	ff379de3          	bne	a5,s3,ffffffffc0201b60 <vprintfmt+0xce>
ffffffffc0201b6a:	b78d                	j	ffffffffc0201acc <vprintfmt+0x3a>
                precision = precision * 10 + ch - '0';
ffffffffc0201b6c:	fd060c1b          	addiw	s8,a2,-48
                ch = *fmt;
ffffffffc0201b70:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201b74:	846a                	mv	s0,s10
                if (ch < '0' || ch > '9') {
ffffffffc0201b76:	fd06069b          	addiw	a3,a2,-48
                ch = *fmt;
ffffffffc0201b7a:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc0201b7e:	02d86463          	bltu	a6,a3,ffffffffc0201ba6 <vprintfmt+0x114>
                ch = *fmt;
ffffffffc0201b82:	00144603          	lbu	a2,1(s0)
                precision = precision * 10 + ch - '0';
ffffffffc0201b86:	002c169b          	slliw	a3,s8,0x2
ffffffffc0201b8a:	0186873b          	addw	a4,a3,s8
ffffffffc0201b8e:	0017171b          	slliw	a4,a4,0x1
ffffffffc0201b92:	9f2d                	addw	a4,a4,a1
                if (ch < '0' || ch > '9') {
ffffffffc0201b94:	fd06069b          	addiw	a3,a2,-48
            for (precision = 0; ; ++ fmt) {
ffffffffc0201b98:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
ffffffffc0201b9a:	fd070c1b          	addiw	s8,a4,-48
                ch = *fmt;
ffffffffc0201b9e:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc0201ba2:	fed870e3          	bgeu	a6,a3,ffffffffc0201b82 <vprintfmt+0xf0>
            if (width < 0)
ffffffffc0201ba6:	f40ddce3          	bgez	s11,ffffffffc0201afe <vprintfmt+0x6c>
                width = precision, precision = -1;
ffffffffc0201baa:	8de2                	mv	s11,s8
ffffffffc0201bac:	5c7d                	li	s8,-1
ffffffffc0201bae:	bf81                	j	ffffffffc0201afe <vprintfmt+0x6c>
            if (width < 0)
ffffffffc0201bb0:	fffdc693          	not	a3,s11
ffffffffc0201bb4:	96fd                	srai	a3,a3,0x3f
ffffffffc0201bb6:	00ddfdb3          	and	s11,s11,a3
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201bba:	00144603          	lbu	a2,1(s0)
ffffffffc0201bbe:	2d81                	sext.w	s11,s11
ffffffffc0201bc0:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0201bc2:	bf35                	j	ffffffffc0201afe <vprintfmt+0x6c>
            precision = va_arg(ap, int);
ffffffffc0201bc4:	000a2c03          	lw	s8,0(s4)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201bc8:	00144603          	lbu	a2,1(s0)
            precision = va_arg(ap, int);
ffffffffc0201bcc:	0a21                	addi	s4,s4,8
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201bce:	846a                	mv	s0,s10
            goto process_precision;
ffffffffc0201bd0:	bfd9                	j	ffffffffc0201ba6 <vprintfmt+0x114>
    if (lflag >= 2) {
ffffffffc0201bd2:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0201bd4:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0201bd8:	01174463          	blt	a4,a7,ffffffffc0201be0 <vprintfmt+0x14e>
    else if (lflag) {
ffffffffc0201bdc:	1a088e63          	beqz	a7,ffffffffc0201d98 <vprintfmt+0x306>
        return va_arg(*ap, unsigned long);
ffffffffc0201be0:	000a3603          	ld	a2,0(s4)
ffffffffc0201be4:	46c1                	li	a3,16
ffffffffc0201be6:	8a2e                	mv	s4,a1
            printnum(putch, putdat, num, base, width, padc);
ffffffffc0201be8:	2781                	sext.w	a5,a5
ffffffffc0201bea:	876e                	mv	a4,s11
ffffffffc0201bec:	85a6                	mv	a1,s1
ffffffffc0201bee:	854a                	mv	a0,s2
ffffffffc0201bf0:	e37ff0ef          	jal	ra,ffffffffc0201a26 <printnum>
            break;
ffffffffc0201bf4:	bde1                	j	ffffffffc0201acc <vprintfmt+0x3a>
            putch(va_arg(ap, int), putdat);
ffffffffc0201bf6:	000a2503          	lw	a0,0(s4)
ffffffffc0201bfa:	85a6                	mv	a1,s1
ffffffffc0201bfc:	0a21                	addi	s4,s4,8
ffffffffc0201bfe:	9902                	jalr	s2
            break;
ffffffffc0201c00:	b5f1                	j	ffffffffc0201acc <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0201c02:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0201c04:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0201c08:	01174463          	blt	a4,a7,ffffffffc0201c10 <vprintfmt+0x17e>
    else if (lflag) {
ffffffffc0201c0c:	18088163          	beqz	a7,ffffffffc0201d8e <vprintfmt+0x2fc>
        return va_arg(*ap, unsigned long);
ffffffffc0201c10:	000a3603          	ld	a2,0(s4)
ffffffffc0201c14:	46a9                	li	a3,10
ffffffffc0201c16:	8a2e                	mv	s4,a1
ffffffffc0201c18:	bfc1                	j	ffffffffc0201be8 <vprintfmt+0x156>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201c1a:	00144603          	lbu	a2,1(s0)
            altflag = 1;
ffffffffc0201c1e:	4c85                	li	s9,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201c20:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0201c22:	bdf1                	j	ffffffffc0201afe <vprintfmt+0x6c>
            putch(ch, putdat);
ffffffffc0201c24:	85a6                	mv	a1,s1
ffffffffc0201c26:	02500513          	li	a0,37
ffffffffc0201c2a:	9902                	jalr	s2
            break;
ffffffffc0201c2c:	b545                	j	ffffffffc0201acc <vprintfmt+0x3a>
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201c2e:	00144603          	lbu	a2,1(s0)
            lflag ++;
ffffffffc0201c32:	2885                	addiw	a7,a7,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0201c34:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0201c36:	b5e1                	j	ffffffffc0201afe <vprintfmt+0x6c>
    if (lflag >= 2) {
ffffffffc0201c38:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0201c3a:	008a0593          	addi	a1,s4,8
    if (lflag >= 2) {
ffffffffc0201c3e:	01174463          	blt	a4,a7,ffffffffc0201c46 <vprintfmt+0x1b4>
    else if (lflag) {
ffffffffc0201c42:	14088163          	beqz	a7,ffffffffc0201d84 <vprintfmt+0x2f2>
        return va_arg(*ap, unsigned long);
ffffffffc0201c46:	000a3603          	ld	a2,0(s4)
ffffffffc0201c4a:	46a1                	li	a3,8
ffffffffc0201c4c:	8a2e                	mv	s4,a1
ffffffffc0201c4e:	bf69                	j	ffffffffc0201be8 <vprintfmt+0x156>
            putch('0', putdat);
ffffffffc0201c50:	03000513          	li	a0,48
ffffffffc0201c54:	85a6                	mv	a1,s1
ffffffffc0201c56:	e03e                	sd	a5,0(sp)
ffffffffc0201c58:	9902                	jalr	s2
            putch('x', putdat);
ffffffffc0201c5a:	85a6                	mv	a1,s1
ffffffffc0201c5c:	07800513          	li	a0,120
ffffffffc0201c60:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0201c62:	0a21                	addi	s4,s4,8
            goto number;
ffffffffc0201c64:	6782                	ld	a5,0(sp)
ffffffffc0201c66:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0201c68:	ff8a3603          	ld	a2,-8(s4)
            goto number;
ffffffffc0201c6c:	bfb5                	j	ffffffffc0201be8 <vprintfmt+0x156>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0201c6e:	000a3403          	ld	s0,0(s4)
ffffffffc0201c72:	008a0713          	addi	a4,s4,8
ffffffffc0201c76:	e03a                	sd	a4,0(sp)
ffffffffc0201c78:	14040263          	beqz	s0,ffffffffc0201dbc <vprintfmt+0x32a>
            if (width > 0 && padc != '-') {
ffffffffc0201c7c:	0fb05763          	blez	s11,ffffffffc0201d6a <vprintfmt+0x2d8>
ffffffffc0201c80:	02d00693          	li	a3,45
ffffffffc0201c84:	0cd79163          	bne	a5,a3,ffffffffc0201d46 <vprintfmt+0x2b4>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201c88:	00044783          	lbu	a5,0(s0)
ffffffffc0201c8c:	0007851b          	sext.w	a0,a5
ffffffffc0201c90:	cf85                	beqz	a5,ffffffffc0201cc8 <vprintfmt+0x236>
ffffffffc0201c92:	00140a13          	addi	s4,s0,1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0201c96:	05e00413          	li	s0,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201c9a:	000c4563          	bltz	s8,ffffffffc0201ca4 <vprintfmt+0x212>
ffffffffc0201c9e:	3c7d                	addiw	s8,s8,-1
ffffffffc0201ca0:	036c0263          	beq	s8,s6,ffffffffc0201cc4 <vprintfmt+0x232>
                    putch('?', putdat);
ffffffffc0201ca4:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0201ca6:	0e0c8e63          	beqz	s9,ffffffffc0201da2 <vprintfmt+0x310>
ffffffffc0201caa:	3781                	addiw	a5,a5,-32
ffffffffc0201cac:	0ef47b63          	bgeu	s0,a5,ffffffffc0201da2 <vprintfmt+0x310>
                    putch('?', putdat);
ffffffffc0201cb0:	03f00513          	li	a0,63
ffffffffc0201cb4:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201cb6:	000a4783          	lbu	a5,0(s4)
ffffffffc0201cba:	3dfd                	addiw	s11,s11,-1
ffffffffc0201cbc:	0a05                	addi	s4,s4,1
ffffffffc0201cbe:	0007851b          	sext.w	a0,a5
ffffffffc0201cc2:	ffe1                	bnez	a5,ffffffffc0201c9a <vprintfmt+0x208>
            for (; width > 0; width --) {
ffffffffc0201cc4:	01b05963          	blez	s11,ffffffffc0201cd6 <vprintfmt+0x244>
ffffffffc0201cc8:	3dfd                	addiw	s11,s11,-1
                putch(' ', putdat);
ffffffffc0201cca:	85a6                	mv	a1,s1
ffffffffc0201ccc:	02000513          	li	a0,32
ffffffffc0201cd0:	9902                	jalr	s2
            for (; width > 0; width --) {
ffffffffc0201cd2:	fe0d9be3          	bnez	s11,ffffffffc0201cc8 <vprintfmt+0x236>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0201cd6:	6a02                	ld	s4,0(sp)
ffffffffc0201cd8:	bbd5                	j	ffffffffc0201acc <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0201cda:	4705                	li	a4,1
            precision = va_arg(ap, int);
ffffffffc0201cdc:	008a0c93          	addi	s9,s4,8
    if (lflag >= 2) {
ffffffffc0201ce0:	01174463          	blt	a4,a7,ffffffffc0201ce8 <vprintfmt+0x256>
    else if (lflag) {
ffffffffc0201ce4:	08088d63          	beqz	a7,ffffffffc0201d7e <vprintfmt+0x2ec>
        return va_arg(*ap, long);
ffffffffc0201ce8:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
ffffffffc0201cec:	0a044d63          	bltz	s0,ffffffffc0201da6 <vprintfmt+0x314>
            num = getint(&ap, lflag);
ffffffffc0201cf0:	8622                	mv	a2,s0
ffffffffc0201cf2:	8a66                	mv	s4,s9
ffffffffc0201cf4:	46a9                	li	a3,10
ffffffffc0201cf6:	bdcd                	j	ffffffffc0201be8 <vprintfmt+0x156>
            err = va_arg(ap, int);
ffffffffc0201cf8:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0201cfc:	4719                	li	a4,6
            err = va_arg(ap, int);
ffffffffc0201cfe:	0a21                	addi	s4,s4,8
            if (err < 0) {
ffffffffc0201d00:	41f7d69b          	sraiw	a3,a5,0x1f
ffffffffc0201d04:	8fb5                	xor	a5,a5,a3
ffffffffc0201d06:	40d786bb          	subw	a3,a5,a3
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0201d0a:	02d74163          	blt	a4,a3,ffffffffc0201d2c <vprintfmt+0x29a>
ffffffffc0201d0e:	00369793          	slli	a5,a3,0x3
ffffffffc0201d12:	97de                	add	a5,a5,s7
ffffffffc0201d14:	639c                	ld	a5,0(a5)
ffffffffc0201d16:	cb99                	beqz	a5,ffffffffc0201d2c <vprintfmt+0x29a>
                printfmt(putch, putdat, "%s", p);
ffffffffc0201d18:	86be                	mv	a3,a5
ffffffffc0201d1a:	00001617          	auipc	a2,0x1
ffffffffc0201d1e:	f5e60613          	addi	a2,a2,-162 # ffffffffc0202c78 <best_fit_pmm_manager+0x810>
ffffffffc0201d22:	85a6                	mv	a1,s1
ffffffffc0201d24:	854a                	mv	a0,s2
ffffffffc0201d26:	0ce000ef          	jal	ra,ffffffffc0201df4 <printfmt>
ffffffffc0201d2a:	b34d                	j	ffffffffc0201acc <vprintfmt+0x3a>
                printfmt(putch, putdat, "error %d", err);
ffffffffc0201d2c:	00001617          	auipc	a2,0x1
ffffffffc0201d30:	f3c60613          	addi	a2,a2,-196 # ffffffffc0202c68 <best_fit_pmm_manager+0x800>
ffffffffc0201d34:	85a6                	mv	a1,s1
ffffffffc0201d36:	854a                	mv	a0,s2
ffffffffc0201d38:	0bc000ef          	jal	ra,ffffffffc0201df4 <printfmt>
ffffffffc0201d3c:	bb41                	j	ffffffffc0201acc <vprintfmt+0x3a>
                p = "(null)";
ffffffffc0201d3e:	00001417          	auipc	s0,0x1
ffffffffc0201d42:	f2240413          	addi	s0,s0,-222 # ffffffffc0202c60 <best_fit_pmm_manager+0x7f8>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0201d46:	85e2                	mv	a1,s8
ffffffffc0201d48:	8522                	mv	a0,s0
ffffffffc0201d4a:	e43e                	sd	a5,8(sp)
ffffffffc0201d4c:	0fc000ef          	jal	ra,ffffffffc0201e48 <strnlen>
ffffffffc0201d50:	40ad8dbb          	subw	s11,s11,a0
ffffffffc0201d54:	01b05b63          	blez	s11,ffffffffc0201d6a <vprintfmt+0x2d8>
                    putch(padc, putdat);
ffffffffc0201d58:	67a2                	ld	a5,8(sp)
ffffffffc0201d5a:	00078a1b          	sext.w	s4,a5
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0201d5e:	3dfd                	addiw	s11,s11,-1
                    putch(padc, putdat);
ffffffffc0201d60:	85a6                	mv	a1,s1
ffffffffc0201d62:	8552                	mv	a0,s4
ffffffffc0201d64:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0201d66:	fe0d9ce3          	bnez	s11,ffffffffc0201d5e <vprintfmt+0x2cc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201d6a:	00044783          	lbu	a5,0(s0)
ffffffffc0201d6e:	00140a13          	addi	s4,s0,1
ffffffffc0201d72:	0007851b          	sext.w	a0,a5
ffffffffc0201d76:	d3a5                	beqz	a5,ffffffffc0201cd6 <vprintfmt+0x244>
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0201d78:	05e00413          	li	s0,94
ffffffffc0201d7c:	bf39                	j	ffffffffc0201c9a <vprintfmt+0x208>
        return va_arg(*ap, int);
ffffffffc0201d7e:	000a2403          	lw	s0,0(s4)
ffffffffc0201d82:	b7ad                	j	ffffffffc0201cec <vprintfmt+0x25a>
        return va_arg(*ap, unsigned int);
ffffffffc0201d84:	000a6603          	lwu	a2,0(s4)
ffffffffc0201d88:	46a1                	li	a3,8
ffffffffc0201d8a:	8a2e                	mv	s4,a1
ffffffffc0201d8c:	bdb1                	j	ffffffffc0201be8 <vprintfmt+0x156>
ffffffffc0201d8e:	000a6603          	lwu	a2,0(s4)
ffffffffc0201d92:	46a9                	li	a3,10
ffffffffc0201d94:	8a2e                	mv	s4,a1
ffffffffc0201d96:	bd89                	j	ffffffffc0201be8 <vprintfmt+0x156>
ffffffffc0201d98:	000a6603          	lwu	a2,0(s4)
ffffffffc0201d9c:	46c1                	li	a3,16
ffffffffc0201d9e:	8a2e                	mv	s4,a1
ffffffffc0201da0:	b5a1                	j	ffffffffc0201be8 <vprintfmt+0x156>
                    putch(ch, putdat);
ffffffffc0201da2:	9902                	jalr	s2
ffffffffc0201da4:	bf09                	j	ffffffffc0201cb6 <vprintfmt+0x224>
                putch('-', putdat);
ffffffffc0201da6:	85a6                	mv	a1,s1
ffffffffc0201da8:	02d00513          	li	a0,45
ffffffffc0201dac:	e03e                	sd	a5,0(sp)
ffffffffc0201dae:	9902                	jalr	s2
                num = -(long long)num;
ffffffffc0201db0:	6782                	ld	a5,0(sp)
ffffffffc0201db2:	8a66                	mv	s4,s9
ffffffffc0201db4:	40800633          	neg	a2,s0
ffffffffc0201db8:	46a9                	li	a3,10
ffffffffc0201dba:	b53d                	j	ffffffffc0201be8 <vprintfmt+0x156>
            if (width > 0 && padc != '-') {
ffffffffc0201dbc:	03b05163          	blez	s11,ffffffffc0201dde <vprintfmt+0x34c>
ffffffffc0201dc0:	02d00693          	li	a3,45
ffffffffc0201dc4:	f6d79de3          	bne	a5,a3,ffffffffc0201d3e <vprintfmt+0x2ac>
                p = "(null)";
ffffffffc0201dc8:	00001417          	auipc	s0,0x1
ffffffffc0201dcc:	e9840413          	addi	s0,s0,-360 # ffffffffc0202c60 <best_fit_pmm_manager+0x7f8>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0201dd0:	02800793          	li	a5,40
ffffffffc0201dd4:	02800513          	li	a0,40
ffffffffc0201dd8:	00140a13          	addi	s4,s0,1
ffffffffc0201ddc:	bd6d                	j	ffffffffc0201c96 <vprintfmt+0x204>
ffffffffc0201dde:	00001a17          	auipc	s4,0x1
ffffffffc0201de2:	e83a0a13          	addi	s4,s4,-381 # ffffffffc0202c61 <best_fit_pmm_manager+0x7f9>
ffffffffc0201de6:	02800513          	li	a0,40
ffffffffc0201dea:	02800793          	li	a5,40
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0201dee:	05e00413          	li	s0,94
ffffffffc0201df2:	b565                	j	ffffffffc0201c9a <vprintfmt+0x208>

ffffffffc0201df4 <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0201df4:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
ffffffffc0201df6:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0201dfa:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0201dfc:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0201dfe:	ec06                	sd	ra,24(sp)
ffffffffc0201e00:	f83a                	sd	a4,48(sp)
ffffffffc0201e02:	fc3e                	sd	a5,56(sp)
ffffffffc0201e04:	e0c2                	sd	a6,64(sp)
ffffffffc0201e06:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc0201e08:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0201e0a:	c89ff0ef          	jal	ra,ffffffffc0201a92 <vprintfmt>
}
ffffffffc0201e0e:	60e2                	ld	ra,24(sp)
ffffffffc0201e10:	6161                	addi	sp,sp,80
ffffffffc0201e12:	8082                	ret

ffffffffc0201e14 <sbi_console_putchar>:
uint64_t SBI_REMOTE_SFENCE_VMA_ASID = 7;
uint64_t SBI_SHUTDOWN = 8;

uint64_t sbi_call(uint64_t sbi_type, uint64_t arg0, uint64_t arg1, uint64_t arg2) {
    uint64_t ret_val;
    __asm__ volatile (
ffffffffc0201e14:	4781                	li	a5,0
ffffffffc0201e16:	00004717          	auipc	a4,0x4
ffffffffc0201e1a:	1fa73703          	ld	a4,506(a4) # ffffffffc0206010 <SBI_CONSOLE_PUTCHAR>
ffffffffc0201e1e:	88ba                	mv	a7,a4
ffffffffc0201e20:	852a                	mv	a0,a0
ffffffffc0201e22:	85be                	mv	a1,a5
ffffffffc0201e24:	863e                	mv	a2,a5
ffffffffc0201e26:	00000073          	ecall
ffffffffc0201e2a:	87aa                	mv	a5,a0
    return ret_val;
}

void sbi_console_putchar(unsigned char ch) {
    sbi_call(SBI_CONSOLE_PUTCHAR, ch, 0, 0);
}
ffffffffc0201e2c:	8082                	ret

ffffffffc0201e2e <strlen>:
 * The strlen() function returns the length of string @s.
 * */
size_t
strlen(const char *s) {
    size_t cnt = 0;
    while (*s ++ != '\0') {
ffffffffc0201e2e:	00054783          	lbu	a5,0(a0)
strlen(const char *s) {
ffffffffc0201e32:	872a                	mv	a4,a0
    size_t cnt = 0;
ffffffffc0201e34:	4501                	li	a0,0
    while (*s ++ != '\0') {
ffffffffc0201e36:	cb81                	beqz	a5,ffffffffc0201e46 <strlen+0x18>
        cnt ++;
ffffffffc0201e38:	0505                	addi	a0,a0,1
    while (*s ++ != '\0') {
ffffffffc0201e3a:	00a707b3          	add	a5,a4,a0
ffffffffc0201e3e:	0007c783          	lbu	a5,0(a5)
ffffffffc0201e42:	fbfd                	bnez	a5,ffffffffc0201e38 <strlen+0xa>
ffffffffc0201e44:	8082                	ret
    }
    return cnt;
}
ffffffffc0201e46:	8082                	ret

ffffffffc0201e48 <strnlen>:
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
    size_t cnt = 0;
ffffffffc0201e48:	4781                	li	a5,0
    while (cnt < len && *s ++ != '\0') {
ffffffffc0201e4a:	e589                	bnez	a1,ffffffffc0201e54 <strnlen+0xc>
ffffffffc0201e4c:	a811                	j	ffffffffc0201e60 <strnlen+0x18>
        cnt ++;
ffffffffc0201e4e:	0785                	addi	a5,a5,1
    while (cnt < len && *s ++ != '\0') {
ffffffffc0201e50:	00f58863          	beq	a1,a5,ffffffffc0201e60 <strnlen+0x18>
ffffffffc0201e54:	00f50733          	add	a4,a0,a5
ffffffffc0201e58:	00074703          	lbu	a4,0(a4)
ffffffffc0201e5c:	fb6d                	bnez	a4,ffffffffc0201e4e <strnlen+0x6>
ffffffffc0201e5e:	85be                	mv	a1,a5
    }
    return cnt;
}
ffffffffc0201e60:	852e                	mv	a0,a1
ffffffffc0201e62:	8082                	ret

ffffffffc0201e64 <strcmp>:
int
strcmp(const char *s1, const char *s2) {
#ifdef __HAVE_ARCH_STRCMP
    return __strcmp(s1, s2);
#else
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0201e64:	00054783          	lbu	a5,0(a0)
        s1 ++, s2 ++;
    }
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0201e68:	0005c703          	lbu	a4,0(a1)
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0201e6c:	cb89                	beqz	a5,ffffffffc0201e7e <strcmp+0x1a>
        s1 ++, s2 ++;
ffffffffc0201e6e:	0505                	addi	a0,a0,1
ffffffffc0201e70:	0585                	addi	a1,a1,1
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0201e72:	fee789e3          	beq	a5,a4,ffffffffc0201e64 <strcmp>
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0201e76:	0007851b          	sext.w	a0,a5
#endif /* __HAVE_ARCH_STRCMP */
}
ffffffffc0201e7a:	9d19                	subw	a0,a0,a4
ffffffffc0201e7c:	8082                	ret
ffffffffc0201e7e:	4501                	li	a0,0
ffffffffc0201e80:	bfed                	j	ffffffffc0201e7a <strcmp+0x16>

ffffffffc0201e82 <strncmp>:
 * the characters differ, until a terminating null-character is reached, or
 * until @n characters match in both strings, whichever happens first.
 * */
int
strncmp(const char *s1, const char *s2, size_t n) {
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0201e82:	c20d                	beqz	a2,ffffffffc0201ea4 <strncmp+0x22>
ffffffffc0201e84:	962e                	add	a2,a2,a1
ffffffffc0201e86:	a031                	j	ffffffffc0201e92 <strncmp+0x10>
        n --, s1 ++, s2 ++;
ffffffffc0201e88:	0505                	addi	a0,a0,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0201e8a:	00e79a63          	bne	a5,a4,ffffffffc0201e9e <strncmp+0x1c>
ffffffffc0201e8e:	00b60b63          	beq	a2,a1,ffffffffc0201ea4 <strncmp+0x22>
ffffffffc0201e92:	00054783          	lbu	a5,0(a0)
        n --, s1 ++, s2 ++;
ffffffffc0201e96:	0585                	addi	a1,a1,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0201e98:	fff5c703          	lbu	a4,-1(a1)
ffffffffc0201e9c:	f7f5                	bnez	a5,ffffffffc0201e88 <strncmp+0x6>
    }
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0201e9e:	40e7853b          	subw	a0,a5,a4
}
ffffffffc0201ea2:	8082                	ret
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0201ea4:	4501                	li	a0,0
ffffffffc0201ea6:	8082                	ret

ffffffffc0201ea8 <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
ffffffffc0201ea8:	ca01                	beqz	a2,ffffffffc0201eb8 <memset+0x10>
ffffffffc0201eaa:	962a                	add	a2,a2,a0
    char *p = s;
ffffffffc0201eac:	87aa                	mv	a5,a0
        *p ++ = c;
ffffffffc0201eae:	0785                	addi	a5,a5,1
ffffffffc0201eb0:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
ffffffffc0201eb4:	fec79de3          	bne	a5,a2,ffffffffc0201eae <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
ffffffffc0201eb8:	8082                	ret
