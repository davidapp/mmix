# TAOCP MMIX Example Anthology (64 Programs, Vol. 1 - Vol. 4B)

本目录收录了 Donald E. Knuth《计算机程序设计艺术》（TAOCP）第 1 卷（含第 1 分册 MMIX 全部核心例程）、第 2 卷、第 3 卷、第 4A 卷与第 4B 卷共 **64 个 ($2^6$) 经典算法与系统例程**的纯正 MMIXAL 实现，覆盖全套排序/查找/平衡树/B-Tree/Trie/GC/伙伴分配/高精度/CRT/连分数/Pollard Rho/ROBDD/卡特兰树/N 皇后/舞蹈链 DLX（含 4x4 数独）/3-SAT 与 KMP，全部经过 `MMIX Studio_core_test`、`mmix` 与 Knuth `.mmo` 二进制往返验证。

所有例程既可直接通过命令行 `mmix <file.mms>` 运行，也已按卷分组内置于 **MMIX Studio 可视化调试 IDE** 的顶部示例下拉菜单中。

| # | 卷/章节 | 名称 | 文件 |
|---|---|---|---|
| 0 | TAOCP Vol. 1 Fasc. 1 | §1.3.2' Hello, MMIX! (TAOCP 入门) | `01_vol1_1_3_2_hello.mms` |
| 1 | TAOCP Vol. 1 Fasc. 1 | §1.3.2' Program M (数组求最大值) | `02_vol1_1_3_2_max_m.mms` |
| 2 | TAOCP Vol. 1 Fasc. 1 | §1.3.2' Program P (前 500 个素数表) | `03_vol1_1_3_2_primes_p.mms` |
| 3 | TAOCP Vol. 1 Fasc. 1 | §1.3.2' Ex.10 矩阵鞍点 (Saddle Point) | `31_vol1_1_3_2_saddle.mms` |
| 4 | TAOCP Vol. 1 Fasc. 1 | §1.4.1' 子程序与寄存器栈 (PUSHJ/POP) | `04_vol1_1_4_1_subroutines.mms` |
| 5 | TAOCP Vol. 1 Fasc. 1 | §1.4.2' 协程 In/Out 字符解码 (GO) | `05_vol1_1_4_2_coroutines.mms` |
| 6 | TAOCP Vol. 1 Fasc. 1 | §1.4.3' 解释器例程 (跳转表字节码 VM) | `06_vol1_1_4_3_interpreter.mms` |
| 7 | TAOCP Vol. 1 (Ch. 1-2) | §1.1 / §1.2.1 欧几里得与扩展欧几里得 E/E' | `07_vol1_1_1_euclid_e.mms` |
| 8 | TAOCP Vol. 1 (Ch. 1-2) | §1.3.3 Program A (置换循环乘法) | `08_vol1_1_3_3_perm_a.mms` |
| 9 | TAOCP Vol. 1 (Ch. 1-2) | §1.3.3 Program I/J (原地置换求逆) | `09_vol1_1_3_3_perm_ij.mms` |
| 10 | TAOCP Vol. 1 (Ch. 1-2) | §2.2.1-2.2.2 顺序栈 RPN 与循环队列 | `33_vol1_2_2_1_deque_stack.mms` |
| 11 | TAOCP Vol. 1 (Ch. 1-2) | §2.2.3 Program T (拓扑排序) | `10_vol1_2_2_3_toposort_t.mms` |
| 12 | TAOCP Vol. 1 (Ch. 1-2) | §2.2.4 Program A (循环链表多项式加法) | `11_vol1_2_2_4_poly_add.mms` |
| 13 | TAOCP Vol. 1 (Ch. 1-2) | §2.2.6 稀疏矩阵三元组乘法 (4x4) | `49_vol1_2_2_6_sparse_mat.mms` |
| 14 | TAOCP Vol. 1 (Ch. 1-2) | §2.3.1 Program T (非递归栈二叉树中序遍历) | `12_vol1_2_3_1_tree_inorder.mms` |
| 15 | TAOCP Vol. 1 (Ch. 1-2) | §2.3.1 Algorithm S (线索二叉树 O(1) 遍历) | `50_vol1_2_3_1_threaded_tree.mms` |
| 16 | TAOCP Vol. 1 (Ch. 1-2) | §2.3.2 Program D (表达式树符号求导) | `34_vol1_2_3_2_tree_diff.mms` |
| 17 | TAOCP Vol. 1 (Ch. 1-2) | §2.3.5 Algorithm E (标记-清扫垃圾回收 GC) | `51_vol1_2_3_5_gc_mark.mms` |
| 18 | TAOCP Vol. 1 (Ch. 1-2) | §2.5 Algorithm R/S (伙伴系统动态内存分配) | `35_vol1_2_5_buddy_r.mms` |
| 19 | TAOCP Vol. 2 (Ch. 3-4) | §3.2.1-3.2.2 MMIX 线性同余与减法随机数 | `13_vol2_3_2_2_prng.mms` |
| 20 | TAOCP Vol. 2 (Ch. 3-4) | §3.4.2R / §3.3.1 蓄水池抽样与均匀性检验 | `52_vol2_3_3_1_chisq.mms` |
| 21 | TAOCP Vol. 2 (Ch. 3-4) | §3.4.2 Algorithm P (Knuth 洗牌算法) | `36_vol2_3_4_2_shuffle_p.mms` |
| 22 | TAOCP Vol. 2 (Ch. 3-4) | §4.2.2 IEEE-754 浮点、牛顿开方与 rE | `14_vol2_4_2_2_ieee_float.mms` |
| 23 | TAOCP Vol. 2 (Ch. 3-4) | §4.3.1 Program A/S/M/D (256位高精度四则) | `15_vol2_4_3_1_bignum_amd.mms` |
| 24 | TAOCP Vol. 2 (Ch. 3-4) | §4.3.2 中国剩余定理 CRT (Garner 算法) | `37_vol2_4_3_2_crt.mms` |
| 25 | TAOCP Vol. 2 (Ch. 3-4) | §4.4 进制转换 (2/8/16/36 进制往返) | `53_vol2_4_4_radix_conv.mms` |
| 26 | TAOCP Vol. 2 (Ch. 3-4) | §4.5.2 Algorithm B (Stein 二进制 GCD) | `16_vol2_4_5_2_binary_gcd.mms` |
| 27 | TAOCP Vol. 2 (Ch. 3-4) | §4.5.3 连分数展开与渐近分数 (355/113) | `54_vol2_4_5_3_contfrac.mms` |
| 28 | TAOCP Vol. 2 (Ch. 3-4) | §4.5.4 整数分解 (Pollard Rho 与试除法) | `55_vol2_4_5_4_factor_c.mms` |
| 29 | TAOCP Vol. 2 (Ch. 3-4) | §4.6.3 Algorithm A (二进制模幂与费马检验) | `17_vol2_4_6_3_modpow_a.mms` |
| 30 | TAOCP Vol. 2 (Ch. 3-4) | §4.6.4 秦九韶/Horner 多项式求值与导数 | `38_vol2_4_6_4_horner.mms` |
| 31 | TAOCP Vol. 3 (Ch. 5-6) | §5.2 Program C (比较计数排序) | `56_vol3_5_2_comp_cnt.mms` |
| 32 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.1 Program S/D (插入排序与希尔排序) | `18_vol3_5_2_1_shellsort_sd.mms` |
| 33 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.1 Program L (链表插入排序零搬移) | `39_vol3_5_2_1_list_ins.mms` |
| 34 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.2 Program B (边界优化冒泡排序) | `19_vol3_5_2_2_bubble_b.mms` |
| 35 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.2 Program Q (快速排序 Quicksort) | `20_vol3_5_2_2_quicksort_q.mms` |
| 36 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.2 Program R (二进制基数交换排序) | `57_vol3_5_2_2_radix_ex.mms` |
| 37 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.3 Program S (直接选择排序) | `40_vol3_5_2_3_select_s.mms` |
| 38 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.3 Program H (堆排序 Heapsort) | `21_vol3_5_2_3_heapsort_h.mms` |
| 39 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.4 Program S (自底向上二路归并排序) | `22_vol3_5_2_4_mergesort_s.mms` |
| 40 | TAOCP Vol. 3 (Ch. 5-6) | §5.2.5 Program R (基数分布排序 RadixSort) | `23_vol3_5_2_5_radix_r.mms` |
| 41 | TAOCP Vol. 3 (Ch. 5-6) | §6.1Q / §6.2.1B 哨兵顺序查找与二分查找 | `24_vol3_6_2_1_search_qb.mms` |
| 42 | TAOCP Vol. 3 (Ch. 5-6) | §6.2.1 Program F (零除法斐波那契查找) | `58_vol3_6_2_1_fib_search.mms` |
| 43 | TAOCP Vol. 3 (Ch. 5-6) | §6.2.2 Program T (二叉查找树插入与检索) | `25_vol3_6_2_2_bst_t.mms` |
| 44 | TAOCP Vol. 3 (Ch. 5-6) | §6.2.3 Program A (AVL 平衡树单/双旋转) | `41_vol3_6_2_3_avl_a.mms` |
| 45 | TAOCP Vol. 3 (Ch. 5-6) | §6.2.4 多路平衡 B-Tree (2-3 树分裂晋升) | `59_vol3_6_2_4_btree.mms` |
| 46 | TAOCP Vol. 3 (Ch. 5-6) | §6.3 Algorithm T (Trie 数字前缀树检索) | `60_vol3_6_3_trie.mms` |
| 47 | TAOCP Vol. 3 (Ch. 5-6) | §6.4 Program L (线性探测开放寻址哈希表) | `26_vol3_6_4_hash_l.mms` |
| 48 | TAOCP Vol. 3 (Ch. 5-6) | §6.4 Program D (双重散列开放寻址哈希表) | `42_vol3_6_4_hash_d.mms` |
| 49 | TAOCP Vol. 4A (Ch. 7) | §7.1.3 位技巧与位矩阵 (MOR/MXOR/SADD/BDIF) | `27_vol4a_7_1_3_bit_tricks.mms` |
| 50 | TAOCP Vol. 4A (Ch. 7) | §7.1.4C ROBDD 二叉决策图求值与 #SAT 计数 | `61_vol4a_7_1_4_bdd.mms` |
| 51 | TAOCP Vol. 4A (Ch. 7) | §7.2.1.1 Algorithm G (无循环二进制格雷码) | `32_vol4a_7_2_1_1_gray_g.mms` |
| 52 | TAOCP Vol. 4A (Ch. 7) | §7.2.1.2 Algorithm L (字典序全排列生成) | `28_vol4a_7_2_1_2_lex_perm_l.mms` |
| 53 | TAOCP Vol. 4A (Ch. 7) | §7.2.1.3 Algorithm L (字典序组合 C(5,3)) | `43_vol4a_7_2_1_3_comb_t.mms` |
| 54 | TAOCP Vol. 4A (Ch. 7) | §7.2.1.4 Algorithm P (整数分拆 p(6)=11) | `44_vol4a_7_2_1_4_part_h.mms` |
| 55 | TAOCP Vol. 4A (Ch. 7) | §7.2.1.5 Algorithm H (集合划分 Bell B(4)=15) | `45_vol4a_7_2_1_5_setpart_h.mms` |
| 56 | TAOCP Vol. 4A (Ch. 7) | §7.2.1.6 Algorithm P (卡特兰树与合法括号 C(4)) | `62_vol4a_7_2_1_6_catalan.mms` |
| 57 | TAOCP Vol. 4B & I/O | §7.2.2 位运算回溯 N 皇后 (N=4/6/8) | `46_vol4b_7_2_2_nqueens.mms` |
| 58 | TAOCP Vol. 4B & I/O | §7.2.2.1 Algorithm X 舞蹈链精确覆盖 (DLX) | `47_vol4b_7_2_2_1_dlx.mms` |
| 59 | TAOCP Vol. 4B & I/O | §7.2.2.1 舞蹈链 DLX 求解 4x4 数独 | `63_vol4b_7_2_2_1_dlx_sudoku.mms` |
| 60 | TAOCP Vol. 4B & I/O | §7.2.2.2 3-SAT 回溯求解器 (Rivest R/R') | `48_vol4b_7_2_2_2_sat_d.mms` |
| 61 | TAOCP Vol. 4B & I/O | Knuth-Morris-Pratt (KMP) 线性字符串匹配 | `64_knuth_kmp_match.mms` |
| 62 | TAOCP Vol. 4B & I/O | OS TRAP 标准输入字符串反转 (Fgets/Fputs) | `29_io_stdin_rev.mms` |
| 63 | TAOCP Vol. 4B & I/O | TAOCP 启动约定 Pool_Segment (argc/argv) | `30_io_argc_argv.mms` |
