/* SLUB 对象分配器 - uCore Lab2 扩展练习
 *
 * 【算法核心思想 - 两层架构设计】
 * SLUB 是 Linux 内核的小对象分配器，解决"页分配器粒度太粗"的问题：
 *
 * 问题：如果只有 Buddy System（页级分配器），分配 32 字节需要 4KB 页
 *       → 内部碎片率 = (4096-32)/4096 = 99.2%！
 *
 * 解决方案：两层架构
 *   【第一层 - 页分配器】Buddy/Best-Fit 等算法，管理 4KB 为单位的物理页
 *   【第二层 - SLUB 对象分配器】在页内切分固定大小对象（8B, 16B, 32B, ...）
 *
 * 数据流：
 *   用户请求 32B → SLUB 定位到 32B cache → 从该 cache 的 slab 页取一个对象
 *                                        ↓（若无可用页）
 *                                  调用 alloc_page() 向 Buddy 申请新页
 *
 * 【与 Buddy System 的关系】
 *   - Buddy：管理"整箱货物"（4KB 页），擅长大块分配，解决外部碎片
 *   - SLUB：管理"货架上的零售"（<4KB 对象），擅长小块分配，解决内部碎片
 *   - SLUB 依赖 Buddy：每次缺页时调用 alloc_page() 从 Buddy 获取物理页
 *
 * 【关键设计亮点】
 * 1. Size Class（大小类）：预定义 10 个规格（8, 16, 32, ..., 4096B）
 *    - 请求向上取整：申请 20B → 分配 32B cache 的对象
 *    - 空间换时间：允许少量内部碎片，换取 O(1) 定位
 *
 * 2. 零开销 Free List（神来之笔！）
 *    - 空闲对象本身的空间存储链表指针（obj_head_t.next）
 *    - 分配时覆盖指针即可，无需额外元数据空间
 *
 * 3. cache_idx 自定位机制
 *    - slab_page_t 存储在页首（页对齐地址）
 *    - kfree(ptr)：通过 ptr & ~(PGSIZE-1) 找到页首 → 读取 cache_idx → O(1) 定位
 *
 * 4. 页内对象对齐
 *    - 对象起始地址 = (base + obj_size - 1) & ~(obj_size - 1)
 *    - 保证对象天然按自身大小对齐，提升访问效率
 *
 * 【简化说明】
 *   - 本实现为教学版：>=4096B 的大块直接用 alloc_pages，但 kfree 无法归还（有意简化）
 *   - 生产环境需维护大块元数据（如记录分配了多少页）
 *   - 页回收优化：当 slab 全空时可释放页回 Buddy（本实现未做）
 */

#include <slub.h>
#include <pmm.h>
#include <stdio.h>
#include <string.h>
#include <assert.h>

/* 以 2 的幂为粒度建立一组 size class：8B ~ 4096B（1 页）
 *  - SLUB_MIN_SHIFT = 3 → 2^3 = 8 字节
 *  - SLUB_MAX_SHIFT = 12 → 2^12 = 4096 字节
 *  - SLUB_NCACHE：size class 的种数
 */
#define SLUB_MIN_SHIFT 3    // 8 bytes
#define SLUB_MAX_SHIFT 12   // 4096 bytes (one page)
#define SLUB_NCACHE (SLUB_MAX_SHIFT - SLUB_MIN_SHIFT + 1)

/* 每个对象开头都能当成一个“链表节点”
 *  - 我们用单向链表把页内空闲对象串起来（页头有 free_list 指向表头）
 */
typedef struct obj_head {
    struct obj_head *next;
} obj_head_t;

/* 描述一“页”内的 SLUB 元数据（放在该页的起始处）
 *  - next：链接同一 size class 下的下一张页（slab）
 *  - free_list：页内空闲对象单链表的表头
 *  - used：该页已经被分出去的对象数（分配 +1，释放 -1）
 *  - obj_per_page：该页最多能容纳多少个对象（由“页大小-页头大小”/obj_size 得到）
 *  - cache_idx：该页属于哪个 size class（用作 kfree 时的自定位）
 */
typedef struct slab_page {
    struct slab_page *next; // next slab in cache
    obj_head_t *free_list;  // free objects in this slab
    unsigned used;          // number of used objects
    unsigned obj_per_page;  // number of objects in this page
    unsigned cache_idx;     // which cache this slab belongs to (for kfree)
} slab_page_t;

/* 每个 size class 一个 slub_cache
 *  - obj_size：这个 cache 对应的对象大小（2 的幂）
 *  - pages：该 size class 下所有 slab_page 的链表（单链）
 */
typedef struct slub_cache {
    size_t obj_size;
    slab_page_t *pages; // list of slab_page
} slub_cache_t;

/* 全局的 size class 表（从 8B 到 4096B 共 SLUB_NCACHE 项） */
static slub_cache_t caches[SLUB_NCACHE];

/* size_to_index - 将请求大小映射到 size class 索引
 * 参数：size - 请求的字节数
 * 返回：cache 数组的索引（0 ~ SLUB_NCACHE-1）
 *
 * 【映射规则】向上取整到 2 的幂
 * - size <= 8   → cache[0]  (8B)
 * - 9  <= size <= 16  → cache[1]  (16B)
 * - 17 <= size <= 32  → cache[2]  (32B)
 * - ...
 * - 2049 <= size <= 4096 → cache[9]  (4096B)
 *
 * 【实现原理】
 * 从最小规格（8B）开始倍增，找到第一个 >= size 的规格
 * - 时间复杂度：O(log N)，最多循环 10 次（SLUB_NCACHE=10）
 * - 优化：若 i 到达上界，返回最大 cache（防止越界）
 *
 * 例子：
 *   size=20 → i=0,s=8 → i=1,s=16 → i=2,s=32（满足 32>=20）→ 返回 2
 */
static inline int size_to_index(size_t size) {
    size_t s = 1 << SLUB_MIN_SHIFT;  // s = 8
    int i = 0;
    // 倍增查找：s=8,16,32,64,... 直到 s >= size
    while (s < size && i < SLUB_NCACHE - 1) {
        s <<= 1;  // s *= 2
        i++;
    }
    return i;
}

/* 初始化单个 cache 的元数据（教学版：只记录对象大小与页链表表头） */
static void cache_init(slub_cache_t *c, size_t size) {
    c->obj_size = size;
    c->pages = NULL;
}

/* slab_page_init - 初始化一张 slab 页的元数据和对象链表
 * 参数：sp - slab 页结构指针（位于页首）
 *       obj_size - 该页管理的对象大小（8, 16, 32, ...）
 *       cache_idx - 该页所属的 cache 索引
 *
 * 【初始化流程】
 * 1. 计算容量：obj_per_page = (4096 - sizeof(slab_page_t)) / obj_size
 *    - 页大小 4KB，扣除页头元数据，剩余空间按 obj_size 划分
 *    - 例如：32B 对象，约可容纳 (4096-40)/32 ≈ 126 个对象
 *
 * 2. 对象对齐：
 *    - base = sp + sizeof(slab_page_t)  // 页头之后的地址
 *    - aligned = (base + obj_size - 1) & ~(obj_size - 1)  // 向上对齐
 *    - 目的：保证对象起始地址按对象大小对齐（如 32B 对象在 32 的倍数地址）
 *
 * 3. 构建 free_list（零开销设计的精髓！）：
 *    - 遍历所有对象槽位：o = aligned + i * obj_size
 *    - 将每个对象视作 obj_head_t，设置 o->next 指向前一个
 *    - 使用头插法：最后 free_list 指向最后一个对象
 *    - 结果：形成单向链表 sp->free_list → obj[N-1] → ... → obj[0] → NULL
 *
 * 【内存布局示例（32B 对象）】
 * +-------------------+  <- 页首（4KB 对齐地址）
 * | slab_page_t (40B) |  元数据：next, free_list, used, obj_per_page, cache_idx
 * +-------------------+  <- base
 * | 填充（对齐）      |  若需要，对齐到 32B 边界
 * +-------------------+  <- aligned
 * | obj[0] (32B)      |  对象槽 0（空闲时存储 next 指针）
 * | obj[1] (32B)      |  对象槽 1
 * | ...               |
 * | obj[125] (32B)    |  对象槽 125
 * +-------------------+
 * | 未用空间          |  不足一个对象的剩余空间
 * +-------------------+  <- 页尾（下一个 4KB 边界）
 */
static void slab_page_init(slab_page_t *sp, size_t obj_size, unsigned cache_idx) {
    sp->next = NULL;
    sp->used = 0;
    sp->free_list = NULL;
    sp->obj_per_page = (PGSIZE - sizeof(slab_page_t)) / obj_size;
    sp->cache_idx = cache_idx;

    // build free list within the page memory area after slab_page header
    uintptr_t base = (uintptr_t)sp + sizeof(slab_page_t);
    // align base to obj_size（保证对象地址按对象大小对齐）
    uintptr_t aligned = (base + obj_size - 1) & ~(obj_size - 1);

    /* 从 aligned 开始，按 obj_size 步进，构造一个单向链表：
     *   prev <- o(i=0) <- o(i=1) <- ...（头插法）
     * 最终 sp->free_list 指向“最后一次被赋值的 prev”（链表表头）
     */
    obj_head_t *prev = NULL;
    for (unsigned i = 0; i < sp->obj_per_page; i++) {
        obj_head_t *o = (obj_head_t *)(aligned + i * obj_size);
        o->next = prev;
        prev = o;
    }
    sp->free_list = prev;
}

/* 初始化所有 size class（8B..4096B），并打印一条初始化信息 */
void slub_init(void) {
    for (int i = 0; i < SLUB_NCACHE; i++) {
        caches[i].obj_size = (1 << (SLUB_MIN_SHIFT + i));
        caches[i].pages = NULL;
    }
    cprintf("[slub] init: %d caches from %u to %u bytes\n", SLUB_NCACHE,
            (unsigned)caches[0].obj_size, (unsigned)caches[SLUB_NCACHE - 1].obj_size);
}

/* 为某个 size class 新向下层“要”一页，并把它初始化成 slab_page
 * 步骤：
 *   1）alloc_page() 申请物理页
 *   2）page2pa(pg) 得到物理地址 pa
 *   3）kva = pa + va_pa_offset → 内核直接映射的 VA（教学里的约定）
 *   4）把页首视作 slab_page_t，清零后调用 slab_page_init
 *   5）头插进该 cache 的 pages 链表
 */
static slab_page_t *alloc_slab_page(slub_cache_t *c, unsigned cache_idx) {
    // allocate one page via pmm
    struct Page *pg = alloc_page();
    if (!pg) return NULL;

    /* 注：在 uCore 等教学 OS 中，常用 KERNBASE+pa 形成“内核直接映射”。
     * 这里代码用 va_pa_offset 做 pa→va 的偏移，假定已全局提供。
     */
    void *va = (void *)page2pa(pg); // use physical-to-virtual mapping? in ucore pages are mapped at KERNBASE+pa
    // For simplicity in this educational environment, assume KERNBASE + pa maps to VA
    void *kva = (void *)((uintptr_t)va + va_pa_offset);

    slab_page_t *sp = (slab_page_t *)kva;
    memset(sp, 0, PGSIZE);                  // 先把整页清零，保证干净
    slab_page_init(sp, c->obj_size, cache_idx);
    sp->next = c->pages;                    // 头插进 cache 的页链表
    c->pages = sp;
    return sp;
}

/* kmalloc - 分配任意大小的内存对象
 * 参数：size - 请求的字节数
 * 返回：成功返回对象指针（内核虚拟地址），失败返回 NULL
 *
 * 【分配策略】
 * 1. size == 0：返回 NULL（符合标准 malloc 行为）
 * 2. size >= 4096B（大块）：直接调用 alloc_pages 分配整页
 *    - 向上取整页数：np = (size + 4095) / 4096
 *    - 注意：此路径分配的内存无法通过 kfree 释放（教学简化）
 * 3. size < 4096B（小块）：走 SLUB 分配流程
 *    a) 映射到 size class：20B → 32B cache（向上取整）
 *    b) 在该 cache 的页链表中找有空位的 slab_page
 *    c) 从 free_list 头部弹出一个对象（O(1) 操作）
 *    d) 若无可用页，调用 alloc_slab_page 向 Buddy 申请新页
 *
 * 【时间复杂度】
 * - 定位 cache：O(log N) 最多 10 次循环
 * - 查找可用 slab：O(M) M=该 cache 的页数（通常很小）
 * - 取对象：O(1) 直接从链表头取
 * 总体：接近 O(1)
 */
void *kmalloc(size_t size) {
    if (size == 0) return NULL;

    if (size >= (1U << SLUB_MAX_SHIFT)) {
        // large allocation: allocate whole pages
        size_t np = (size + PGSIZE - 1) / PGSIZE;  // 向上取整需要多少页
        struct Page *pg = alloc_pages(np);
        if (!pg) return NULL;
        void *pa = (void *)page2pa(pg);
        return (void *)((uintptr_t)pa + va_pa_offset);  // 返回内核 VA
    }

    // 小对象：定位 size class
    int idx = size_to_index(size);
    slub_cache_t *c = &caches[idx];

    // 在该 cache 的页链表里找到一个 free_list 非空的页
    slab_page_t *sp = c->pages;
    while (sp) {
        if (sp->free_list) break; // 找到可用页
        sp = sp->next;
    }

    // 若当前没有可用页，则向下层申请一页并初始化
    if (!sp) {
        sp = alloc_slab_page(c, idx);
        if (!sp) return NULL;
    }

    // 从页内 free_list 取出一个对象（弹栈式），并递增 used
    obj_head_t *obj = sp->free_list;
    sp->free_list = obj->next;
    sp->used++;
    return (void *)obj;  // 返回可用对象的内核 VA
}

/* kfree - 释放通过 kmalloc 分配的内存
 * 参数：ptr - 待释放对象的指针
 *
 * 【释放流程 - 核心：页对齐自定位】
 * 1. 检查 NULL：若 ptr == NULL，直接返回（安全检查）
 * 2. 定位 slab_page 元数据：
 *    - 计算：page_addr = ptr & ~(PGSIZE - 1)  // 页对齐，向下取整到 4KB 边界
 *    - 原理：slab_page_t 存储在页首，页地址的低 12 位必为 0
 *    - 例如：ptr = 0x80001234 → page_addr = 0x80001000
 * 3. 验证 cache_idx：
 *    - 读取 sp->cache_idx，检查是否 < SLUB_NCACHE
 *    - 若非法 → 可能是大块分配或野指针 → 静默返回（教学简化）
 * 4. 归还对象到 free_list：
 *    - 使用头插法：o->next = sp->free_list; sp->free_list = o
 *    - 复杂度：O(1)
 * 5. 更新计数：sp->used--
 *
 * 【关键设计：为什么能 O(1) 定位 cache？】
 * - 传统方法：需要维护全局哈希表 ptr→size，空间开销大
 * - SLUB 方法：在 slab_page_t 中存储 cache_idx（1 字节）
 * - 定位成本：仅一次位运算 + 一次内存读取，极其高效！
 *
 * 【教学简化说明】
 * - 大块释放问题：>=4096B 的分配无元数据，kfree 无法识别，会泄漏
 * - 改进方向：维护大块分配表，或在分配时在页首记录魔数+大小
 * - 页回收优化：当 sp->used == 0 时，可将整页归还 Buddy（代码未实现）
 */
void kfree(void *ptr) {
    if (!ptr) return;

    // Find which slab page this object belongs to
    // Align down to page boundary to get slab_page header
    uintptr_t page_addr = (uintptr_t)ptr & ~(PGSIZE - 1);
    slab_page_t *sp = (slab_page_t *)page_addr;

    // Validate that this is a slab page (cache_idx should be valid)
    if (sp->cache_idx >= SLUB_NCACHE) {
        // This might be a large allocation, try to free as pages
        // For simplicity, we cannot reliably free large allocations without metadata
        // In production, would need to track large allocations separately
        return; // Leak large allocations in this simplified implementation
    }

    // Return object to the slab's free list（头插法 O(1)）
    obj_head_t *o = (obj_head_t *)ptr;
    o->next = sp->free_list;
    sp->free_list = o;
    sp->used--;

    // Optional: if slab is completely empty, consider returning page to pmm
    // (Not implemented here to keep it simple)
}

/* slub_check：教学/自测用的完整用例
 * 覆盖点：
 *   - 各 size class 的基本 alloc/free 流程
 *   - 同一 cache 的多对象分配与校验
 *   - 交替分配/释放，检查 free_list 复用
 *   - 边界与小尺寸用例（1B/8B/4096B）
 *   - 随机压力测试（最多 256 个对象）
 *   - 不同 size class 之间互不干扰
 *   - NULL/0 等健壮性测试
 *
 * 注意：测试里对“>=4096B”的分配做了分配动作，但释放动作会调用 kfree()，
 *       由于教学实现没有记录大块元数据，这些大块无法真正释放（有意简化）。
 *       若要完备，需要在分配时记录“这是大块+占用多少页”的信息供 kfree 使用。
 */
void slub_check(void) {
    cprintf("[slub_check] ===== SLUB ALLOCATOR TEST START =====\n");
    cprintf("[slub] slub_check start\n");
    cprintf("[slub_check] start basic tests\n");

    // Test 1: Basic allocation and free for each size class
    cprintf("[slub]   Test 1: All size classes (8, 16, 32, ..., 4096 bytes)\n");
    void *ptrs[SLUB_NCACHE];
    for (int i = 0; i < SLUB_NCACHE; i++) {
        size_t size = 1 << (SLUB_MIN_SHIFT + i);
        ptrs[i] = kmalloc(size);
        assert(ptrs[i] != NULL);
        // Write pattern to verify no corruption
        if (size >= 4) {
            *(unsigned int *)ptrs[i] = 0xDEADBEEF;
        }
    }
    cprintf("    [alloc] allocated %d size classes (8B - 4096B)\n", SLUB_NCACHE);
    // Free in reverse order
    for (int i = SLUB_NCACHE - 1; i >= 0; i--) {
        if (ptrs[i]) {
            size_t size = 1 << (SLUB_MIN_SHIFT + i);
            if (size >= 4) {
                assert(*(unsigned int *)ptrs[i] == 0xDEADBEEF);
            }
            kfree(ptrs[i]);
        }
    }
    cprintf("    [free] freed all size classes, data integrity verified\n");

    // Test 2: Multiple allocations from same size class
    cprintf("[slub]   Test 2: Multiple objects from same cache (64 bytes)\n");
    void *objs[32];
    for (int i = 0; i < 32; i++) {
        objs[i] = kmalloc(64);
        assert(objs[i] != NULL);
        // Write unique pattern
        *(int *)objs[i] = i;
    }
    // Verify and free
    for (int i = 0; i < 32; i++) {
        assert(*(int *)objs[i] == i);
    }
    cprintf("    [done] allocated and freed 32 objects (64B each), data verified\n");
    for (int i = 0; i < 32; i++) {
        kfree(objs[i]);
    }

    // Test 3: Alternating allocation and free
    cprintf("[slub]   Test 3: Alternating alloc/free pattern\n");
    int reuse_count = 0;
    for (int i = 0; i < 16; i++) {
        void *p1 = kmalloc(16);
        void *p2 = kmalloc(32);
        void *p3 = kmalloc(64);
        assert(p1 && p2 && p3);
        kfree(p2);
        void *p4 = kmalloc(32); // Should reuse freed object
        assert(p4 != NULL);
        if (p4 == p2) reuse_count++;
        kfree(p1);
        kfree(p3);
        kfree(p4);
    }
    cprintf("    [done] 16 rounds completed, object reuse: %d/16 times\n", reuse_count);

    // Test 4: Small vs large allocations
    cprintf("[slub]   Test 4: Edge cases (very small and boundary sizes)\n");
    void *tiny = kmalloc(1);  // Should use 8-byte cache
    void *small = kmalloc(8);
    void *boundary = kmalloc(4096); // Exactly one page
    assert(tiny && small && boundary);
    cprintf("    [alloc] 1B, 8B, 4096B allocations succeeded\n");
    kfree(tiny);
    kfree(small);
    kfree(boundary);
    cprintf("    [free] all edge case objects freed\n");

    // Test 5: Stress test with many small objects
    cprintf("[slub]   Test 5: Stress test (256 objects, various sizes)\n");
    cprintf("[slub_check] start stress tests\n");
    void *stress_objs[256];
    size_t stress_sizes[256];
    unsigned seed = 0x1234;
    int alloc_count = 0;
    for (int i = 0; i < 256; i++) {
        seed = seed * 1103515245 + 12345;
        size_t s = ((seed >> 16) % 1024) + 1; // 1..1024（随机生成请求大小，最多 1KB）
        stress_sizes[i] = s;
        stress_objs[i] = kmalloc(s);
        if (stress_objs[i]) {
            alloc_count++;
            // Write size as verification
            if (s >= sizeof(size_t)) {
                *(size_t *)stress_objs[i] = s;
            }
        }
    }
    cprintf("    [stress] allocated %d/256 objects (1-1024 bytes)\n", alloc_count);

    // Verify and free in random order（倒序模拟"随机释放"）
    int freed_count = 0;
    for (int i = 255; i >= 0; i--) {
        if (stress_objs[i]) {
            size_t s = stress_sizes[i];
            if (s >= sizeof(size_t)) {
                assert(*(size_t *)stress_objs[i] == s);
            }
            kfree(stress_objs[i]);
            freed_count++;
        }
    }
    cprintf("    [stress] all %d objects verified and freed\n", freed_count);
    cprintf("[slub_check] stress tests done\n");

    // Test 6: Verify different size classes don't interfere
    cprintf("[slub]   Test 6: Cache isolation test\n");
    void *a16 = kmalloc(16);
    void *a32 = kmalloc(32);
    void *a64 = kmalloc(64);
    *(int *)a16 = 16;
    *(int *)a32 = 32;
    *(int *)a64 = 64;
    kfree(a32);
    void *b32 = kmalloc(32);
    assert(b32 != NULL);
    // Verify other objects not corrupted（不同 cache 互不影响）
    assert(*(int *)a16 == 16);
    assert(*(int *)a64 == 64);
    cprintf("    [done] cache isolation verified, reuse=%s\n", (b32 == a32) ? "yes" : "no");
    kfree(a16);
    kfree(b32);
    kfree(a64);

    // Test 7: NULL pointer handling
    cprintf("[slub]   Test 7: NULL pointer handling\n");
    kfree(NULL); // Should not crash
    void *zero_size = kmalloc(0); // Should return NULL
    assert(zero_size == NULL);
    cprintf("    [done] kfree(NULL) safe, kmalloc(0) returns NULL\n");

    cprintf("[slub_check] ===== SLUB ALLOCATOR TEST SUMMARY =====\n");
    cprintf("[slub] slub_check done - all tests passed!\n");
    cprintf("[slub_check] finished, slub_check() succeeded!\n");
}
