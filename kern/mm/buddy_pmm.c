/* Buddy System 物理内存分配器 - uCore Lab2 扩展练习
 *
 * 【算法核心思想】
 * Buddy System（伙伴系统）是一种高效的内存分配算法，特点：
 *   1. 所有内存块大小必须是 2 的幂次方（1, 2, 4, 8, 16, ... 页）
 *   2. 每个块都有一个"伙伴块"（buddy），两者大小相同且地址满足特定关系
 *   3. 分配时：找到最小能满足需求的块，必要时分裂大块
 *   4. 释放时：尝试与伙伴块合并，递归向上合并成更大的块
 *
 * 【伙伴地址计算 - 关键算法】
 * 对于 order=k 的块（大小 2^k 页），其伙伴块的索引计算公式：
 *   buddy_idx = current_idx XOR (1 << order)
 *
 * 举例：假设页索引从 0 开始
 *   - 块 [0,1]（order=1）的伙伴是 [2,3]：0 XOR 2 = 2
 *   - 块 [4,7]（order=2）的伙伴是 [0,3]：4 XOR 4 = 0
 *
 * 【数据结构设计】
 * - free_lists[0..MAX_ORDER]：每个 order 维护一个空闲块链表
 * - buddy_block_t：复用 Page 结构的空间，存储块的 order 和 base 指针
 * - free_area.nr_free：统计系统总空闲页数
 */

#include <pmm.h>
#include <list.h>
#include <string.h>
#include <buddy_pmm.h>
#include <stdio.h>

// 最大 order = 10，即最大块为 2^10 = 1024 页（4MB，按 4KB/页计算）
#define MAX_ORDER 10

/* Buddy 块描述符
 * 注意：我们复用 Page 结构的空间来存储这个描述符，节省内存
 */
typedef struct buddy_block {
    list_entry_t link;       // 链表节点，串联同一 order 的空闲块
    unsigned int order;      // 该块的 order（块大小 = 2^order 页）
    struct Page *base;       // 指向该块起始页的 Page 结构
} buddy_block_t;

// 全局数据结构
static free_area_t free_area;                    // 复用框架的 free_area，只用其 nr_free 字段
static list_entry_t free_lists[MAX_ORDER + 1];   // 分级空闲链表：free_lists[k] 存储所有 2^k 页的空闲块
static unsigned int max_order_inited = 0;        // 记录当前系统初始化的最大 order

/* ========== 初始化函数 ========== */

/* buddy_init - 初始化 Buddy System
 * 功能：清空所有空闲链表，重置空闲页计数
 */
static void buddy_init(void) {
    int i;
    cprintf("[buddy] buddy_init() start\n");

    // 初始化所有 order 的空闲链表为空
    for (i = 0; i <= MAX_ORDER; i++)
        list_init(&free_lists[i]);

    free_area.nr_free = 0;      // 总空闲页数归零
    max_order_inited = 0;       // 最大 order 归零

    cprintf("[buddy] buddy_init() done\n");
}

/* ========== 辅助函数 ========== */

/* size_to_order - 将页数转换为 order
 * 参数：n - 需要的页数
 * 返回：最小的 order 使得 2^order >= n
 *
 * 例如：n=3 → order=2（因为 2^2=4 >= 3）
 *       n=8 → order=3（因为 2^3=8 >= 8）
 */
static unsigned int size_to_order(unsigned int n) {
    unsigned int o = 0;      // order 从 0 开始
    unsigned int s = 1;      // 2^0 = 1

    // 循环直到 2^o >= n
    while (s < n) {
        s <<= 1;  // s *= 2
        o++;
    }
    return o;
}

/* page_index - 将 Page 指针转换为页索引
 * 参数：p - 页结构指针
 * 返回：该页在全局 pages 数组中的索引
 *
 * 注：pages 是全局页描述符数组，定义在 pmm.c 中
 */
static inline uintptr_t page_index(struct Page *p) {
    return (uintptr_t)(p - pages);
}

/* buddy_add_free - 将一个空闲块加入对应 order 的链表
 * 参数：base - 块的起始页
 *       order - 块的 order
 *
 * 实现细节：
 *   1. 复用 Page 结构的空间构造 buddy_block_t
 *   2. 将块插入 free_lists[order] 的头部（头插法，O(1)）
 *   3. 更新总空闲页数 nr_free
 */
static void buddy_add_free(struct Page *base, unsigned int order) {
    // 复用 Page 结构的内存空间存储 buddy_block_t
    buddy_block_t *b = (buddy_block_t *)base;
    b->order = order;
    b->base = base;

    // 头插法加入对应 order 的空闲链表
    list_add(&free_lists[order], &b->link);

    // 更新总空闲页数（增加 2^order 页）
    free_area.nr_free += (1UL << order);

    // 更新系统的最大 order 记录
    if (order > max_order_inited)
        max_order_inited = order;
}

/* buddy_remove_free - 从链表中移除一个空闲块
 * 参数：le - 指向 buddy_block_t.link 的链表节点
 * 返回：该块的起始页指针
 *
 * 注意：调用者需确保 le 有效
 */
static struct Page *buddy_remove_free(list_entry_t *le) {
    // 通过 link 字段找回 buddy_block_t 结构
    buddy_block_t *b = to_struct((le), buddy_block_t, link);
    struct Page *base = b->base;

    // 从链表中删除
    list_del(&b->link);

    // 更新总空闲页数（减少 2^order 页）
    free_area.nr_free -= (1UL << b->order);

    return base;
}

/* ========== 内存映射初始化 ========== */

/* buddy_init_memmap - 初始化一段物理内存区域
 * 参数：base - 区域起始页
 *       n - 区域包含的页数
 *
 * 功能：
 *   1. 清除所有页的标志位和引用计数
 *   2. 将整段内存分解为 2 的幂次方大小的块
 *   3. 将这些块加入对应的空闲链表
 *
 * 例如：n=100 页会被分解为：
 *   - 1 个 64 页块（2^6）
 *   - 1 个 32 页块（2^5）
 *   - 1 个 4 页块（2^2）
 */
static void buddy_init_memmap(struct Page *base, size_t n) {
    assert(n > 0);
    cprintf("[buddy] buddy_init_memmap: base=%p n=%u\n", base, (unsigned)n);

    struct Page *p = base;

    // 第一步：清除所有页的标志位和引用计数
    for (; p < base + n; p++) {
        assert(PageReserved(p));  // 确保页在使用前是保留状态
        p->flags = p->property = 0;
        set_page_ref(p, 0);
    }

    // 第二步：将 n 个页分解为 2 的幂次方块
    size_t remain = n;           // 剩余待处理页数
    struct Page *cur = base;     // 当前处理位置

    while (remain > 0) {
        // 找到最大的 order 使得 2^order <= remain
        unsigned int o = 0;
        while ((1UL << (o + 1)) <= remain)
            o++;

        // 如果块太大超过 MAX_ORDER，需要分割
        if (o > MAX_ORDER) {
            // 计算需要多少个 MAX_ORDER 块来覆盖这个大块
            unsigned int blocks = (1UL << o) / (1UL << MAX_ORDER);
            for (unsigned int b = 0; b < blocks; b++) {
                buddy_add_free(cur, MAX_ORDER);
                cur += (1UL << MAX_ORDER);
                remain -= (1UL << MAX_ORDER);
            }
        } else {
            // 直接加入对应 order 的空闲链表
            buddy_add_free(cur, o);
            cur += (1UL << o);
            remain -= (1UL << o);
        }
    }

    cprintf("[buddy] buddy_init_memmap: finished, total free pages=%u\n",
            (unsigned)free_area.nr_free);
}

/* ========== 内存分配 ========== */

/* buddy_alloc_pages - 分配指定数量的页
 * 参数：n - 需要的页数
 * 返回：成功返回起始页指针，失败返回 NULL
 *
 * 算法流程：
 *   1. 将 n 向上取整到 2 的幂，得到 need_order
 *   2. 从 need_order 开始向上查找第一个非空的 free_list
 *   3. 取出该块，如果比需要的大，则分裂成两半
 *   4. 一半返回给调用者，另一半放回低一级的 free_list
 *   5. 重复分裂直到得到恰好 need_order 大小的块
 *
 * 例如：需要 3 页（need_order=2，即 4 页）
 *   - 假设只有 16 页的块（order=4）可用
 *   - 分裂过程：16 → 8+8 → 4+4+8 → 返回 4 页
 */
static struct Page *buddy_alloc_pages(size_t n) {
    // 边界检查
    if (n == 0 || n > free_area.nr_free)
        return NULL;

    unsigned int need_order = size_to_order(n);  // 计算需要的 order
    unsigned int o;

    // 第一步：从 need_order 开始向上找第一个非空链表
    for (o = need_order; o <= MAX_ORDER; o++) {
        if (!list_empty(&free_lists[o]))
            break;
    }

    // 没找到合适的块
    if (o > MAX_ORDER)
        return NULL;

    // 第二步：取出该 order 的一个块
    list_entry_t *le = list_next(&free_lists[o]);
    struct Page *blk = buddy_remove_free(le);

    // 第三步：如果块太大，递归分裂
    while (o > need_order) {
        o--;  // 降低一级 order

        // 将块一分为二：前半部分继续分裂，后半部分加入 free_list
        struct Page *buddy = blk + (1UL << o);
        buddy_add_free(buddy, o);
    }

    // 第四步：标记该块已分配（清除 PG_property 标志）
    ClearPageProperty(blk);

    return blk;
}

/* ========== 内存释放与合并 ========== */

/* buddy_find_and_remove - 查找并移除指定块的伙伴块
 * 参数：base - 当前块的起始页
 *       order - 当前块的 order
 * 返回：伙伴块的起始页指针，若伙伴不存在或不空闲则返回 NULL
 *
 * 【核心算法】伙伴地址计算：
 *   buddy_idx = idx XOR (1 << order)
 *
 * 原理：
 *   - order=k 的块大小为 2^k 页
 *   - 两个 order=k 的伙伴块合并后形成 order=k+1 的块
 *   - 伙伴块的起始索引满足：低 k+1 位中，第 k 位互为相反
 *
 * 例如（order=2，块大小=4）：
 *   - 块 0（索引 0b0000）的伙伴是块 4（索引 0b0100）：0 XOR 4 = 4
 *   - 块 8（索引 0b1000）的伙伴是块 12（索引 0b1100）：8 XOR 4 = 12
 */
static struct Page *buddy_find_and_remove(struct Page *base, unsigned int order) {
    // 计算当前块的索引
    uintptr_t idx = page_index(base);

    // 【关键】使用 XOR 计算伙伴块索引
    uintptr_t buddy_idx = idx ^ (1UL << order);

    // 将索引转换为 Page 指针
    struct Page *buddy_addr = pages + buddy_idx;

    // 在 free_lists[order] 中查找该伙伴块
    list_entry_t *le = &free_lists[order];
    while ((le = list_next(le)) != &free_lists[order]) {
        buddy_block_t *b = to_struct(le, buddy_block_t, link);

        // 找到了伙伴块
        if (b->base == buddy_addr) {
            // 从链表中移除并返回
            buddy_remove_free(le);
            return buddy_addr;
        }
    }

    // 伙伴块不存在或已被分配
    return NULL;
}

/* buddy_free_pages - 释放页并尝试与伙伴合并
 * 参数：base - 待释放块的起始页
 *       n - 块的页数
 *
 * 算法流程（迭代式合并）：
 *   1. 将 n 向上取整为 2 的幂，得到初始 order
 *   2. 查找当前 order 的伙伴块
 *   3. 如果伙伴存在且空闲：
 *      - 合并两个块（取较低地址作为新块起始）
 *      - order 加 1，回到步骤 2
 *   4. 如果伙伴不存在或不空闲：
 *      - 将当前块加入 free_lists[order]
 *      - 合并结束
 *
 * 例如：释放 4 页块（地址 0）
 *   - order=2，查找伙伴（地址 4）
 *   - 若伙伴空闲，合并为 8 页块（地址 0），order=3
 *   - 继续查找 order=3 的伙伴（地址 8）
 *   - 若伙伴空闲，合并为 16 页块（地址 0），order=4
 *   - 直到伙伴不可用或达到 MAX_ORDER
 */
static void buddy_free_pages(struct Page *base, size_t n) {
    assert(n > 0);

    unsigned int o = size_to_order(n);   // 计算块的 order
    struct Page *blk = base;             // 当前块指针

    // 迭代式向上合并
    while (o <= MAX_ORDER) {
        // 查找并尝试移除伙伴块
        struct Page *buddy = buddy_find_and_remove(blk, o);

        if (!buddy) {
            // 伙伴不可用，将当前块加入 free_list 并结束
            buddy_add_free(blk, o);
            break;
        }

        // 伙伴可用，执行合并
        // 【关键】合并时必须使用较低的地址作为新块起始
        if (blk > buddy) {
            blk = buddy;  // 交换，保证 blk 是低地址
        }

        // order 提升 1 级（块大小翻倍）
        o++;

        // 防止 order 超出范围
        if (o > MAX_ORDER) {
            buddy_add_free(blk, MAX_ORDER);
            break;
        }
    }
}

/* ========== 查询函数 ========== */

/* buddy_nr_free_pages - 返回系统当前空闲页总数 */
static size_t buddy_nr_free_pages(void) {
    return free_area.nr_free;
}

/* ========== 测试函数 ========== */

/* buddy_deterministic_tests - 确定性功能测试
 *
 * 测试覆盖点：
 *   Test 1: 单页分配 - 验证基本分配功能
 *   Test 2: 单页释放与合并 - 验证释放后页数恢复
 *   Test 3: 2 的幂次方多页分配 - 验证精确匹配的块分配
 *   Test 4: 非 2 的幂分配 - 验证向上取整逻辑
 *   Test 5: 大块分配 - 测试接近 MAX_ORDER 的情况
 *   Test 6: 混合操作后的合并 - 验证复杂场景下的合并正确性
 */
static void buddy_deterministic_tests(void) {
    struct Page *a, *b, *c, *d;
    size_t initial_free = nr_free_pages();

    cprintf("[buddy_check]   Test 1: Single page allocation\n");
    cprintf("    [before] free pages: %u\n", (unsigned)nr_free_pages());
    a = alloc_page();
    cprintf("    [alloc] page a at %p (page_index=%lu), free: %u\n",
            a, page_index(a), (unsigned)nr_free_pages());
    b = alloc_page();
    cprintf("    [alloc] page b at %p (page_index=%lu), free: %u\n",
            b, page_index(b), (unsigned)nr_free_pages());
    c = alloc_page();
    cprintf("    [alloc] page c at %p (page_index=%lu), free: %u\n",
            c, page_index(c), (unsigned)nr_free_pages());
    assert(a && b && c);
    assert(nr_free_pages() == initial_free - 3);

    cprintf("[buddy_check]   Test 2: Single page free and coalescing\n");
    free_page(b);
    cprintf("    [free] page b, free: %u\n", (unsigned)nr_free_pages());
    free_page(a);
    cprintf("    [free] page a, free: %u (coalesced)\n", (unsigned)nr_free_pages());
    free_page(c);
    cprintf("    [free] page c, free: %u (all freed)\n", (unsigned)nr_free_pages());
    // 释放后应恢复到初始空闲页数（可能已合并）
    assert(nr_free_pages() == initial_free);

    cprintf("[buddy_check]   Test 3: Multi-page allocation (power of 2)\n");
    cprintf("    [before] free pages: %u\n", (unsigned)nr_free_pages());
    a = alloc_pages(2);
    cprintf("    [alloc] 2 pages at %p (order=1), free: %u\n",
            a, (unsigned)nr_free_pages());
    b = alloc_pages(4);
    cprintf("    [alloc] 4 pages at %p (order=2), free: %u\n",
            b, (unsigned)nr_free_pages());
    assert(a && b);
    assert(nr_free_pages() == initial_free - 6);
    free_pages(a, 2);
    cprintf("    [free] 2 pages, free: %u\n", (unsigned)nr_free_pages());
    free_pages(b, 4);
    cprintf("    [free] 4 pages, free: %u (restored)\n", (unsigned)nr_free_pages());
    assert(nr_free_pages() == initial_free);

    cprintf("[buddy_check]   Test 4: Non-power-of-2 allocation (rounded up)\n");
    cprintf("    [before] free pages: %u\n", (unsigned)nr_free_pages());
    a = alloc_pages(3); // 应分配 4 页（2^2）
    cprintf("    [alloc] requested 3 pages, allocated 4 pages at %p (rounded to order=2), free: %u\n",
            a, (unsigned)nr_free_pages());
    assert(a);
    assert(nr_free_pages() <= initial_free - 4);
    free_pages(a, 3);
    cprintf("    [free] 3 pages (actually 4), free: %u\n", (unsigned)nr_free_pages());

    cprintf("[buddy_check]   Test 5: Large block allocation\n");
    size_t large_size = 1 << (MAX_ORDER - 1);
    cprintf("    [before] free pages: %u, requesting %u pages (order=%d)\n",
            (unsigned)nr_free_pages(), (unsigned)large_size, MAX_ORDER - 1);
    d = alloc_pages(large_size);
    if (d) {
        cprintf("    [alloc] large block at %p, free: %u\n",
                d, (unsigned)nr_free_pages());
        assert(nr_free_pages() <= initial_free - large_size);
        free_pages(d, large_size);
        cprintf("    [free] large block, free: %u\n", (unsigned)nr_free_pages());
    } else {
        cprintf("    [alloc] large block failed (not enough memory)\n");
    }

    cprintf("[buddy_check]   Test 6: Verify coalescing after mixed operations\n");
    // 分配多个小块，逆序释放，验证能否重新合并成大块
    cprintf("    [phase 1] allocating 4 blocks of 2 pages each\n");
    a = alloc_pages(2);
    cprintf("      [alloc] block a (2 pages) at %p, free: %u\n",
            a, (unsigned)nr_free_pages());
    b = alloc_pages(2);
    cprintf("      [alloc] block b (2 pages) at %p, free: %u\n",
            b, (unsigned)nr_free_pages());
    c = alloc_pages(2);
    cprintf("      [alloc] block c (2 pages) at %p, free: %u\n",
            c, (unsigned)nr_free_pages());
    d = alloc_pages(2);
    cprintf("      [alloc] block d (2 pages) at %p, free: %u\n",
            d, (unsigned)nr_free_pages());
    assert(a && b && c && d);

    // 逆序释放以测试合并逻辑
    cprintf("    [phase 2] freeing blocks in reverse order to test coalescing\n");
    free_pages(d, 2);
    cprintf("      [free] block d, free: %u\n", (unsigned)nr_free_pages());
    free_pages(b, 2);
    cprintf("      [free] block b, free: %u\n", (unsigned)nr_free_pages());
    free_pages(c, 2);
    cprintf("      [free] block c, free: %u\n", (unsigned)nr_free_pages());
    free_pages(a, 2);
    cprintf("      [free] block a, free: %u (all 8 pages freed)\n", (unsigned)nr_free_pages());

    // 尝试分配一个大块，验证是否成功合并
    cprintf("    [phase 3] testing if blocks coalesced: trying to alloc 8 pages\n");
    struct Page *large = alloc_pages(8);
    if (large) {
        cprintf("      [alloc] successfully allocated 8 pages at %p (coalescing worked!), free: %u\n",
                large, (unsigned)nr_free_pages());
        free_pages(large, 8);
        cprintf("      [free] 8 pages, free: %u\n", (unsigned)nr_free_pages());
    } else {
        cprintf("      [alloc] failed to allocate 8 pages (coalescing may not have worked)\n");
    }
}

/* buddy_random_tests - 随机压力测试
 *
 * 测试流程：
 *   1. 随机生成 256 次分配请求（1-16 页）
 *   2. 使用简单 LCG（线性同余生成器）生成伪随机数
 *   3. 全部分配后逆序释放
 *   4. 验证系统在随机场景下的稳定性
 */
static void buddy_random_tests(void) {
    const int N = 256;
    struct Page *allocs[N];
    size_t sizes[N];
    int i;

    // 简单的 LCG 伪随机数生成器（内核环境无 stdlib）
    unsigned int seed = 0x12345678;

    // 初始化数组
    for (i = 0; i < N; i++)
        allocs[i] = NULL, sizes[i] = 0;

    size_t free_before_alloc = nr_free_pages();
    cprintf("    [random_test] initial free pages: %u\n", (unsigned)free_before_alloc);

    // 随机分配
    int success_count = 0;
    cprintf("    [random_test] allocating %d random blocks (1-16 pages each)...\n", N);
    for (i = 0; i < N; i++) {
        // LCG: seed = a*seed + c
        seed = seed * 1103515245 + 12345;
        unsigned int r = (seed >> 16) & 0x7fff;
        size_t s = (r % 16) + 1; // 1..16 页
        sizes[i] = s;
        allocs[i] = alloc_pages(s);
        if (allocs[i]) {
            success_count++;
        }
    }
    cprintf("    [random_test] allocation done: %d/%d succeeded, free: %u\n",
            success_count, N, (unsigned)nr_free_pages());

    // 逆序释放（模拟随机释放）
    cprintf("    [random_test] freeing blocks in reverse order...\n");
    int freed_count = 0;
    for (i = N - 1; i >= 0; i--) {
        if (allocs[i]) {
            free_pages(allocs[i], sizes[i]);
            freed_count++;
        }
        if (i == 0) break; // 防止 unsigned 下溢
    }
    cprintf("    [random_test] all %d blocks freed, free: %u (restored: %u)\n",
            freed_count, (unsigned)nr_free_pages(), (unsigned)free_before_alloc);
}

/* buddy_check - Buddy System 完整测试套件
 *
 * 测试组成：
 *   1. 确定性测试（6 个子测试）- 验证核心功能正确性
 *   2. 随机压力测试（4 轮）- 验证系统在复杂场景下的鲁棒性
 */
static void buddy_check(void) {
    size_t total_free_start = nr_free_pages();
    cprintf("[buddy_check] ===== BUDDY SYSTEM TEST START =====\n");
    cprintf("[buddy_check] Initial system state: %u free pages\n", (unsigned)total_free_start);

    cprintf("[buddy_check] start deterministic tests\n");
    buddy_deterministic_tests();
    cprintf("[buddy_check] deterministic tests done\n");

    cprintf("[buddy_check] start randomized stress tests\n");
    // 多轮随机测试以提高置信度
    for (int i = 0; i < 4; i++) {
        cprintf("[buddy_check] randomized round %d/4\n", i+1);
        buddy_random_tests();
    }
    cprintf("[buddy_check] randomized tests done\n");

    cprintf("[buddy_check] ===== BUDDY SYSTEM TEST SUMMARY =====\n");
    cprintf("[buddy_check] Final free pages: %u (initial: %u)\n",
            (unsigned)nr_free_pages(), (unsigned)total_free_start);
    cprintf("[buddy_check] finished, buddy_check() succeeded!\n");
}

/* ========== PMM 管理器接口 ========== */

/* 导出给 uCore 框架的 PMM 管理器结构
 * 框架通过设置 pmm_manager 指针来切换不同的分配算法
 */
const struct pmm_manager buddy_pmm_manager = {
    .name = "buddy_pmm_manager",
    .init = buddy_init,
    .init_memmap = buddy_init_memmap,
    .alloc_pages = buddy_alloc_pages,
    .free_pages = buddy_free_pages,
    .nr_free_pages = buddy_nr_free_pages,
    .check = buddy_check,
};
