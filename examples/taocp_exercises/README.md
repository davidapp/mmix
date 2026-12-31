# TAOCP MMIX Coding Exercises Anthology (192 Exercises, Vol. 1 Fasc. 1 - Vol. 4B)

本目录收录了 Donald E. Knuth《计算机程序设计艺术》（TAOCP）全系列 **192 道 ($3 \times 2^6$) 经典编程习题**的纯正 MMIXAL 实现（完整覆盖 Vol. 1 Fasc. 1 MMIX 全部 52 道核心与高阶编程习题，以及 Vol. 1 Ch. 1–2、Vol. 2、Vol. 3、Vol. 4A、Vol. 4B 共 140 道经典、进阶与专题级算法习题），全部依照 Knuth 原著的 **00–50 难度分级体系**标注难度（`[15]`–`[19]` 简单、`[20]`–`[24]` 中等、`[25]`–`[29]` 进阶、`[30]`–`[39]` 高难、`[40]` 学期工程专题，`M` 表示数学推导导向），与正文 64 支典藏例程（`examples/taocp/`）共同构成 **256 ($2^8$) 支 TAOCP 完整可运行程序大典**。

全部 192 道习题均已通过 `MMIX Studio_core_test`（含直跑 + Knuth `.mmo` 二进制往返与精确数学输出断言）、`mmix --selftest`（256/256）与可视化调试 IDE（顶部下拉菜单按卷自动合并分组并带五档彩色 Knuth 难度徽章）验证。

## Knuth 难度分级统计

| 难度区间 | 含义 | 本集收录数量 |
|---|---|---|
| `[15]` – `[19]` | 简单热身（约 5–10 分钟） | 13 题 |
| `[20]` – `[24]` | 标准编程习题（约 15–30 分钟，含 `[M22]`/`[M24]` 数学型） | 78 题 |
| `[25]` – `[29]` | 进阶挑战（约 30–60 分钟，含 `[M26]` 佩尔方程及红黑树/KD-Tree/ZDD前奏/AC-3/WalkSAT/XOR-SAT 等） | 74 题 |
| `[30]` – `[39]` | 高难算法专题（MIX-on-MMIX、Schorr-Waite 无栈 GC、Dixon、Cantor-Zassenhaus、复数 FFT、多相归并、AVL 删除、Splay 树、ZDD 代数、9×9 DLX 数独、DLX 五格骨牌、Knuth XCC/MCC、带权 MAX-SAT 等） | 25 题 |
| `[40]` | 学期级系统专题（支持硬件寄存器栈 `PUSHJ`/`POP` 递归的扩展 MMIX-in-MMIX 自举虚拟机、工业级 1-UIP 归结 CDCL 求解器证明 `PHP(4,3)` UNSAT） | 2 题 |

## 按卷分布

| 分卷类别 | 收录习题数 |
|---|---|
| Ex · Vol. 1 Fasc. 1 (MMIX) | 52 题 |
| Ex · Vol. 1 (Ch. 1-2) | 26 题 |
| Ex · Vol. 2 (Ch. 3-4) | 29 题 |
| Ex · Vol. 3 (Ch. 5-6) | 30 题 |
| Ex · Vol. 4A (Ch. 7) | 28 题 |
| Ex · Vol. 4B (Ch. 7.2.2) | 27 题 |

## 全部 192 道习题目录

| Preset # | 难度 | 卷/章节 | 习题名称 | 源码文件 |
|---|---|---|---|---|
| 64 | `[15]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-15 5次乘法算 x^13 (加法链) | `ex01_1_3_1p_ex15_pow13.mms` |
| 65 | `[18]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-16 极速对齐内存清零 FastZero | `ex02_1_3_1p_ex16_memzero.mms` |
| 66 | `[17]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-21 SADD 位计数与汉明距离 | `ex03_1_3_1p_ex21_sadd_popcnt.mms` |
| 67 | `[20]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-25 BDIF 饱和差与8字节并行转大写 | `ex04_1_3_1p_ex25_byte_diff.mms` |
| 68 | `[22]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-28 MOR 单指令端序反转与位反转 | `ex05_1_3_1p_ex28_mor_byte_rev.mms` |
| 69 | `[22]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-3 格里高利复活节日期计算 | `ex06_1_3_2p_ex03_easter.mms` |
| 70 | `[20]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-9 约瑟夫问题递推与环链表模拟 | `ex07_1_3_2p_ex09_josephus.mms` |
| 71 | `[21]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-10 法雷数列 F_5 递推生成 | `ex08_1_3_2p_ex10_farey.mms` |
| 72 | `[25]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-14 算术谜题 SEND+MORE=MONEY | `ex09_1_3_2p_ex14_cryptarithm.mms` |
| 73 | `[28]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-19 康威生命游戏 8x8 位并行全加器 | `ex10_1_3_2p_ex19_life_swar.mms` |
| 74 | `[23]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.1'-5 硬件寄存器栈深递归 Ackermann | `ex11_1_4_1p_ex05_ackermann.mms` |
| 75 | `[26]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.2'-6 对称协程 GO 过滤流水线 | `ex12_1_4_2p_ex06_coro_sieve.mms` |
| 76 | `[20]` | Ex · Vol. 1 (Ch. 1-2) | Ex 1.1-3 无冗余交换的欧几里得算法 F | `ex13_1_1_ex03_euclid_f.mms` |
| 77 | `[21]` | Ex · Vol. 1 (Ch. 1-2) | Ex 1.1-6 扩展欧几里得与有符号贝祖恒等式 | `ex14_1_1_ex06_ext_euclid.mms` |
| 78 | `[23]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.1-5 火车调车场可栈排序置换识别 | `ex15_2_2_1_ex05_stack_perm.mms` |
| 79 | `[15]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.3-7 单链表 O(1) 原地反转 | `ex16_2_2_3_ex07_list_rev.mms` |
| 80 | `[25]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.3-26 等价类并查集 (路径压缩+按秩合并) | `ex17_2_2_3_ex26_equiv_uf.mms` |
| 81 | `[24]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.4-10 多项式乘法 (2x^2+3x+1)(x^2-x+4) | `ex18_2_2_4_ex10_poly_mul.mms` |
| 82 | `[24]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.3-22 拓扑排序有向环精确提取 | `ex19_2_2_3_ex22_topo_cycle.mms` |
| 83 | `[20]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.1-13 非递归二叉树前序与后序遍历 | `ex20_2_3_1_ex13_tree_pre_post.mms` |
| 84 | `[22]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.1-23 二叉树结构与节点值等价性判定 | `ex21_2_3_1_ex23_tree_equiv.mms` |
| 85 | `[26]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.4.1-9 Kruskal 最小生成树 (含并查集) | `ex22_2_3_4_1_ex09_mst_kruskal.mms` |
| 86 | `[20]` | Ex · Vol. 2 (Ch. 3-4) | Ex 3.2.2-4 减法滞后斐波那契随机数 (55,24) | `ex23_3_2_2_ex04_lagged_fib.mms` |
| 87 | `[M22]` | Ex · Vol. 2 (Ch. 3-4) | Ex 3.1-6 Floyd 龟兔判环求尾长与周期 | `ex24_3_1_ex06_floyd_cycle.mms` |
| 88 | `[22]` | Ex · Vol. 2 (Ch. 3-4) | Ex 3.3.2-8 随机性检验: 递增游程长度分布 | `ex25_3_3_2_ex08_runs_up.mms` |
| 89 | `[20]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.1-9 负二进制 Base(-2) 编解码往返 | `ex26_4_1_ex09_negabinary.mms` |
| 90 | `[20]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.1-18 平衡三进制 (T,0,1) 与直接加法 | `ex27_4_1_ex18_bal_ternary.mms` |
| 91 | `[24]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.2.2-19 Kahan IEEE-754 补偿浮点求和 | `ex28_4_2_2_ex19_kahan_sum.mms` |
| 92 | `[21]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.3.1-16 多精度大整数短除法 (27位÷97) | `ex29_4_3_1_ex16_div_short.mms` |
| 93 | `[25]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.5.2-15 零除法扩展二进制 GCD | `ex30_4_5_2_ex15_ext_bgcd.mms` |
| 94 | `[26]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.5.4-22 Miller-Rabin 强伪素数检验 (卡迈克尔数) | `ex31_4_5_4_ex22_miller_rabin.mms` |
| 95 | `[24]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.6.1-5 有限域 F_17[x] 多项式除法与首一 GCD | `ex32_4_6_1_ex05_poly_gcd.mms` |
| 96 | `[M22]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.6.3-26 2x2 矩阵快速幂算 F_50 与 F_90 | `ex33_4_6_3_ex26_fib_matrix.mms` |
| 97 | `[18]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.1-10 二分查找插入排序 | `ex34_5_2_1_ex10_bin_ins.mms` |
| 98 | `[18]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.2-2 双向鸡尾酒摇晃排序 | `ex35_5_2_2_ex02_cocktail.mms` |
| 99 | `[22]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.3.4-10 Batcher 16线双调排序网络 (无分支) | `ex36_5_2_2_ex38_bitonic.mms` |
| 100 | `[21]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.2-41 Dijkstra 荷兰国旗三路划分 | `ex37_5_2_2_ex41_dutch_flag.mms` |
| 101 | `[20]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.3-18 二叉最小堆优先队列 (含 DecreaseKey) | `ex38_5_2_3_ex18_priority_q.mms` |
| 102 | `[24]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.3.3-14 Hoare FIND 快速选择第 k 小 | `ex39_5_3_3_ex14_quickselect.mms` |
| 103 | `[25]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.4.1-5 4路败者树外部多路归并 | `ex40_5_4_1_ex05_kway_merge.mms` |
| 104 | `[22]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.2.1-22 插值查找 O(log log N) | `ex41_6_2_1_ex22_interp_search.mms` |
| 105 | `[19]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.1-11 自组织线性表 (Move-to-Front 对比) | `ex42_6_1_ex11_self_org_mtf.mms` |
| 106 | `[30]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.2.2-20 Knuth O(n^2) 最优二叉查找树 DP (Alg K) | `ex43_6_2_2_ex20_optimal_bst.mms` |
| 107 | `[28]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.4-43 Brent 哈希表重组织优化探测长度 | `ex44_6_4_ex43_brent_hash.mms` |
| 108 | `[20]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.3-10 SWAR BDIF 8字节并行零字节 strlen | `ex45_7_1_3_ex10_swar_zero.mms` |
| 109 | `[21]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.3-38 Gosper 无分支等权重下一子集 C(5,3) | `ex46_7_1_3_ex38_gosper_comb.mms` |
| 110 | `[22]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.3-56 Morton Z-阶曲线位交错与反交错 | `ex47_7_1_3_ex56_morton_z.mms` |
| 111 | `[25]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.4-24 快速 Walsh-Hadamard 变换与 Bent 布尔函数 | `ex48_7_1_4_ex24_walsh_hadamard.mms` |
| 112 | `[25]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.1-8 De Bruijn 循环序列 B(2,4) 生成与校验 | `ex49_7_2_1_1_ex08_debruijn.mms` |
| 113 | `[22]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.2-4 多重集字典序全排列 {1,1,2,3} | `ex50_7_2_1_2_ex04_multiset_perm.mms` |
| 114 | `[26]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.3-12 旋转门最小变化组合生成 (Alg R) | `ex51_7_2_1_3_ex12_revolving_door.mms` |
| 115 | `[24]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.4-6 欧拉五边形数分拆递推与互异分拆 | `ex52_7_2_1_4_ex06_part_distinct.mms` |
| 116 | `[20]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.5-9 第二类斯特林数与贝尔数 B_0..B_10 | `ex53_7_2_1_5_ex09_bell_stirling.mms` |
| 117 | `[24]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.6-15 Prufer 编码与标号树双射往返 | `ex54_7_2_1_6_ex15_prufer_tree.mms` |
| 118 | `[26]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-5 5x5 骑士周游 (Warnsdorff 启发式) | `ex55_7_2_2_ex05_knights_tour.mms` |
| 119 | `[25]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-12 Langford 配对 L(2,3) 与 L(2,4) | `ex56_7_2_2_ex12_langford.mms` |
| 120 | `[24]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-21 Petersen 图 k-着色与色数证明 | `ex57_7_2_2_ex21_graph_color.mms` |
| 121 | `[25]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-25 三维超立方体 Q_3 哈密顿圈全枚举 | `ex58_7_2_2_ex25_ham_cycle.mms` |
| 122 | `[28]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.1-18 舞蹈链 DLX 可选次列 (6皇后精确覆盖) | `ex59_7_2_2_1_ex18_dlx_nqueens.mms` |
| 123 | `[30]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.1-32 舞蹈链 DLX 多米诺密铺精确计数 | `ex60_7_2_2_1_ex32_dlx_tiling.mms` |
| 124 | `[27]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.1-40 4阶约化拉丁方全枚举 (4/576) | `ex61_7_2_2_1_ex40_latin_sq.mms` |
| 125 | `[26]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-10 Horn-SAT 线性单元传播求解器 (Alg C) | `ex62_7_2_2_2_ex10_horn_sat.mms` |
| 126 | `[30]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-18 DPLL 3-SAT 单元传播与冲突回溯 | `ex63_7_2_2_2_ex18_dpll_sat.mms` |
| 127 | `[35]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-45 分支定界 MAX-2-SAT 精确优化器 | `ex64_7_2_2_2_ex45_maxsat_bnb.mms` |
| 128 | `[15]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-11 TAOCP 有符号向下取整 DIV 与 128位 DIVU | `ex65_1_3_1p_ex11_div_floor.mms` |
| 129 | `[16]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-13 四段 Wyde 64位常数构造与 SETL/INCML | `ex66_1_3_1p_ex13_wyde_const.mms` |
| 130 | `[18]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-14 MULU 128位无符号乘法与进位累加 | `ex67_1_3_1p_ex14_mul128.mms` |
| 131 | `[19]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-17 2/4/8/16ADDU 无乘法器常数乘 10/25/100/1000 | `ex68_1_3_1p_ex17_xaddu_mul.mms` |
| 132 | `[20]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-18 rM 掩码 MUX 逐位融合与字节拼接 | `ex69_1_3_1p_ex18_mux_blend.mms` |
| 133 | `[20]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-19 WDIF/TDIF/ODIF 多宽度饱和减法 | `ex70_1_3_1p_ex19_wtdif_sat.mms` |
| 134 | `[21]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-20 MXOR 8x8 GF(2) 矩阵乘单指令并行格雷码 | `ex71_1_3_1p_ex20_mxor_gray.mms` |
| 135 | `[22]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-22 CSWAP/rP 原子比较交换与无锁累加/极值 | `ex72_1_3_1p_ex22_cswap_atomic.mms` |
| 136 | `[22]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-23 IEEE-754 rA 四种舍入模式与 1-ULP 夹逼 | `ex73_1_3_1p_ex23_fp_round.mms` |
| 137 | `[24]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-24 FSQRT/FREM/FINT 与 rA 异常状态位 | `ex74_1_3_1p_ex24_fp_ops_ra.mms` |
| 138 | `[24]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-26 rE 容差浮点比较 FCMPE/FEQLE/FUNE | `ex75_1_3_1p_ex26_fp_eps.mms` |
| 139 | `[25]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.1'-27 TRIP/RESUME 软中断与现场寄存器 rW/rX/rY/rZ | `ex76_1_3_1p_ex27_trip_resume.mms` |
| 140 | `[15]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-2 成对比较 3n/2-2 次同时求最小与最大值 | `ex77_1_3_2p_ex02_minmax3n2.mms` |
| 141 | `[18]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-4 十进制与八进制字符串双向无损转换 | `ex78_1_3_2p_ex04_dec_octal.mms` |
| 142 | `[20]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-5 杨辉/帕斯卡三角二项式系数 C(12,6) | `ex79_1_3_2p_ex05_pascal.mms` |
| 143 | `[21]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-6 零除法无浮点逐位精确整数开方 floor(sqrt(n)) | `ex80_1_3_2p_ex06_isqrt.mms` |
| 144 | `[22]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-7 3x3 矩阵乘法、转置与行列式乘积定理验证 | `ex81_1_3_2p_ex07_mat3x3.mms` |
| 145 | `[22]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-8 紧凑位图埃氏筛 (仅奇数 64字节筛至 1000) | `ex82_1_3_2p_ex08_bit_sieve.mms` |
| 146 | `[23]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-11 填字游戏 5x5 棋盘横向与纵向线索自动编号 | `ex83_1_3_2p_ex11_crossword.mms` |
| 147 | `[24]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-12 罗马数字编码与减法记法解析双向验证 | `ex84_1_3_2p_ex12_roman.mms` |
| 148 | `[24]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-13 文本统计器 (行数/词数/字节/元音 FSM) | `ex85_1_3_2p_ex13_wc_text.mms` |
| 149 | `[25]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-15 高精度大整数阶乘 25! (26位精确十进制) | `ex86_1_3_2p_ex15_fact25.mms` |
| 150 | `[26]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-17 8x8 网格显式栈洪水填充与岛屿面积统计 | `ex87_1_3_2p_ex17_floodfill.mms` |
| 151 | `[30]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-20 Siamese 法构造 5x5 幻方与 12 线校验 | `ex88_1_3_2p_ex20_magic_sq.mms` |
| 152 | `[20]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.1'-2 PUSHGO 函数指针高阶映射归约 MapReduce | `ex89_1_4_1p_ex02_pushgo_hof.mms` |
| 153 | `[22]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.1'-4 SAVE/UNSAVE 硬件寄存器栈完整上下文快照 | `ex90_1_4_1p_ex04_save_ctx.mms` |
| 154 | `[23]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.1'-6 互递归 Even/Odd 与 McCarthy 91 嵌套递归 | `ex91_1_4_1p_ex06_mutual_m91.mms` |
| 155 | `[24]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.1'-8 记忆化 Levenshtein 编辑距离 DP 子程序 | `ex92_1_4_1p_ex08_levenshtein.mms` |
| 156 | `[24]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.2'-3 对称协程解决二叉树同叶序列 Same-Fringe | `ex93_1_4_2p_ex03_same_fringe.mms` |
| 157 | `[26]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.2'-8 双协程 RLE 游程编码器与解码器往返校验 | `ex94_1_4_2p_ex08_coro_rle.mms` |
| 158 | `[28]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.3'-4 递归下降中缀四则表达式解析与求值器 | `ex95_1_4_3p_ex04_expr_eval.mms` |
| 159 | `[32]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.3'-7 MMIX 自举解释器 (在 MMIX 中模拟运行 7!) | `ex96_1_4_3p_ex07_mmix_in_mmix.mms` |
| 160 | `[22]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.2-7 带哨兵双向循环链表双端队列 (正反向遍历) | `ex97_2_2_2_ex07_dbl_deque.mms` |
| 161 | `[26]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.5-4 Knuth 电梯离散事件仿真器 (优先级队列调度) | `ex98_2_2_5_ex04_elevator_sim.mms` |
| 162 | `[25]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.3-12 森林与左孩子右兄弟 (LCRS) 二叉树双射遍历 | `ex99_2_3_3_ex12_forest_bintree.mms` |
| 163 | `[24]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.4.1-6 图广度优先搜索 BFS 最短路与二分图判定 | `ex100_2_3_4_1_ex06_bfs_bipartite.mms` |
| 164 | `[26]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.4.2-8 Dijkstra 非负权图单源最短路算法 | `ex101_2_3_4_2_ex08_dijkstra.mms` |
| 165 | `[28]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.5-14 Knuth 边界标记 (Boundary-Tag) O(1) 堆块合并 | `ex102_2_5_ex14_boundary_tag.mms` |
| 166 | `[M22]` | Ex · Vol. 2 (Ch. 3-4) | Ex 3.2.1.1-5 Hull-Dobell 全周期线性同余定理实测验证 | `ex103_3_2_1_1_ex05_hull_dobell.mms` |
| 167 | `[24]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.3.1-21 Karatsuba 三次乘法 128位大整数分治乘 | `ex104_4_3_1_ex21_karatsuba.mms` |
| 168 | `[25]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.3.3-8 有限域 F_17 快速数论变换 NTT 多项式卷积 | `ex105_4_3_3_ex08_ntt_f17.mms` |
| 169 | `[M24]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.5.3-14 Stern-Brocot 树有理逼近 sqrt(2)=140/99 | `ex106_4_5_3_ex14_stern_brocot.mms` |
| 170 | `[26]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.5.4-16 Tonelli-Shanks 模奇素数平方根求解器 | `ex107_4_5_4_ex16_tonelli_shanks.mms` |
| 171 | `[25]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.6.4-18 牛顿均差插值多项式与 Horner 求值 | `ex108_4_6_4_ex18_newton_interp.mms` |
| 172 | `[20]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.1.1-6 置换逆序表 (Inversion Table) 双向无损重构 | `ex109_5_1_1_ex06_inv_table.mms` |
| 173 | `[26]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.1.4-10 RSK (Robinson-Schensted-Knuth) 杨氏表插入 | `ex110_5_1_4_ex10_rsk_tableau.mms` |
| 174 | `[26]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.3-28 随机化树堆 (Treap) 旋转维护 BST+堆双性质 | `ex111_5_2_3_ex28_treap.mms` |
| 175 | `[25]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.4-12 自然二路归并排序 (Alg N 利用已有有序段) | `ex112_5_2_4_ex12_nat_merge.mms` |
| 176 | `[28]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.2.3-18 红黑树 (Red-Black Tree) 插入修复与黑高校验 | `ex113_6_2_3_ex18_rbtree.mms` |
| 177 | `[25]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.3-18 PATRICIA 压缩位前缀基数检索树 | `ex114_6_3_ex18_patricia.mms` |
| 178 | `[26]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.4-28 布谷鸟哈希 (Cuckoo Hashing) O(1) 最坏查找 | `ex115_6_4_ex28_cuckoo_hash.mms` |
| 179 | `[24]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.1-22 Quine-McCluskey 布尔函数本原蕴含项化简 | `ex116_7_1_1_ex22_quine_mccluskey.mms` |
| 180 | `[25]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.2-15 快速莫比乌斯变换求 Zhegalkin 代数范式 ANF | `ex117_7_1_2_ex15_anf_mobius.mms` |
| 181 | `[22]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.3-42 De Bruijn 64位无分支 O(1) 尾随零 ctz64 | `ex118_7_1_3_ex42_debruijn_ctz.mms` |
| 182 | `[30]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.4-32 ROBDD 布尔合成 Apply(f&g, f|g) 与节点归约 | `ex119_7_1_4_ex32_bdd_apply.mms` |
| 183 | `[26]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.2-18 Steinhaus-Johnson-Trotter 邻位对换全排列 | `ex120_7_2_1_2_ex18_sjt_plain.mms` |
| 184 | `[25]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.4-20 Ferrers 图共轭分拆与钩长公式计算标准杨表数 | `ex121_7_2_1_4_ex20_ferrers_conj.mms` |
| 185 | `[27]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.6-28 Kirchhoff 矩阵树定理精确计算生成树数 | `ex122_7_2_1_6_ex28_kirchhoff.mms` |
| 186 | `[24]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-18 分支定界后缀剪枝子集和 Subset-Sum | `ex123_7_2_2_ex18_subset_sum.mms` |
| 187 | `[28]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-30 Bron-Kerbosch 位掩码枢轴极大团全枚举 | `ex124_7_2_2_ex30_bron_kerbosch.mms` |
| 188 | `[30]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.1-26 舞蹈链 DLX 证明缺角 4x4 棋盘 L-三格骨牌唯一密铺 | `ex125_7_2_2_1_ex26_dlx_tromino.mms` |
| 189 | `[27]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-14 Kosaraju 强连通分量线性时间 2-SAT 求解器 | `ex126_7_2_2_2_ex14_2sat_scc.mms` |
| 190 | `[32]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-28 Knuth 双监视文字 3-SAT 求解器 (Algorithm B) | `ex127_7_2_2_2_ex28_watched_sat.mms` |
| 191 | `[38]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-52 冲突驱动子句学习 CDCL 证明鸽巢原理 PHP(3,2) UNSAT | `ex128_7_2_2_2_ex52_cdcl_uip.mms` |
| 192 | `[24]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-21 国际象棋 64位 Bitboard 马/王/车/象/后攻击生成 | `ex129_1_3_2p_ex21_chess_attacks.mms` |
| 193 | `[26]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-22 5张扑克牌 9档牌型精确评估器 (同花顺至高牌) | `ex130_1_3_2p_ex22_poker_hand.mms` |
| 194 | `[20]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-23 格里高利历法星期 (Zeller)、闰年与儒略日跨度 | `ex131_1_3_2p_ex23_calendar_zeller.mms` |
| 195 | `[22]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.3.2'-25 RFC 4648 Base64 字节流编码与解码无损往返 | `ex132_1_3_2p_ex25_base64_codec.mms` |
| 196 | `[27]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.2'-10 三协程双缓冲 GO 流水线 (Producer/Transform/Consumer) | `ex133_1_4_2p_ex10_coro_dblbuf.mms` |
| 197 | `[28]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.3'-6 MMIX 自举指令解码与反汇编器 (读取自身代码段) | `ex134_1_4_3p_ex06_mmix_disasm.mms` |
| 198 | `[30]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.3'-9 在 MMIX 中模拟运行经典 MIX 计算机 (sum 1..100) | `ex135_1_4_3p_ex09_mix_to_mmix.mms` |
| 199 | `[40]` | Ex · Vol. 1 Fasc. 1 (MMIX) | Ex 1.4.3'-10 扩展 MMIX 自举虚拟机 (模拟硬件寄存器栈 PUSHJ/POP 跑 Fib(10)) | `ex136_1_4_3p_ex10_full_mmix_sim.mms` |
| 200 | `[24]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.1-12 Dijkstra 调车场算法 (中缀转逆波兰 RPN 与求值) | `ex137_2_2_1_ex12_shunting_yard.mms` |
| 201 | `[28]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.2-13 Garwick 共享内存多栈动态重分配与溢出平衡 | `ex138_2_2_2_ex13_garwick_stacks.mms` |
| 202 | `[28]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.2.6-18 正交十字循环链表稀疏矩阵 4x4 乘法 | `ex139_2_2_6_ex18_ortho_sparse.mms` |
| 203 | `[26]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.1-17 线索二叉搜索树动态插入与双向 O(1) 遍历 | `ex140_2_3_1_ex17_thread_ins.mms` |
| 204 | `[26]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.4.1-12 Hierholzer 无向欧拉图线性时间欧拉回路 | `ex141_2_3_4_1_ex12_euler_circuit.mms` |
| 205 | `[28]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.4.1-15 Tarjan DFS 割点 (Articulation) 与桥 (Bridge) | `ex142_2_3_4_1_ex15_tarjan_bridges.mms` |
| 206 | `[27]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.4.4-8 自由树质心剥叶与 AHU 典范码树同构判定 | `ex143_2_3_4_4_ex08_tree_center_iso.mms` |
| 207 | `[32]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.5-7 Schorr-Waite 无栈指针反转垃圾回收 (零辅助栈) | `ex144_2_3_5_ex07_schorr_waite.mms` |
| 208 | `[25]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.5-8 首次适应/最佳适应/循环首次适应 (FF/BF/NF) 对比 | `ex145_2_5_ex08_alloc_compare.mms` |
| 209 | `[24]` | Ex · Vol. 1 (Ch. 1-2) | Ex 2.3.4.2-14 Floyd-Warshall 全源最短路 (含负权边处理) | `ex146_2_3_4_2_ex14_floyd_warshall.mms` |
| 210 | `[24]` | Ex · Vol. 2 (Ch. 3-4) | Ex 3.3.2-4 随机性统计检验: 间隔检验 (Gap) 与扑克检验 (Poker) | `ex147_3_3_2_ex04_gap_poker_test.mms` |
| 211 | `[28]` | Ex · Vol. 2 (Ch. 3-4) | Ex 3.4.1-11 Walker 别名法 O(1) 任意离散概率分布采样 | `ex148_3_4_1_ex11_walker_alias.mms` |
| 212 | `[22]` | Ex · Vol. 2 (Ch. 3-4) | Ex 3.4.2-8 Knuth Algorithm S 顺序随机抽样 (无偏均匀性统计) | `ex149_3_4_2_ex08_alg_s_sample.mms` |
| 213 | `[26]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.4-14 IEEE-754 双精度浮点与十进制文本双向精确转换 | `ex150_4_4_ex14_float_dec_rt.mms` |
| 214 | `[22]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.5.1-6 精确有理数四则与调和级数 H_10 约分运算 | `ex151_4_5_1_ex06_rational_arith.mms` |
| 215 | `[28]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.5.2-18 Lehmer 加速大整数 GCD (余商矩阵压缩步数) | `ex152_4_5_2_ex18_lehmer_gcd.mms` |
| 216 | `[M26]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.5.3-22 周期连分数求解佩尔方程 x^2-61y^2=1 最小解 | `ex153_4_5_3_ex22_pell_cf.mms` |
| 217 | `[30]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.5.4-28 Dixon 因子基光滑平方同余分解 (GF(2) 消元) | `ex154_4_5_4_ex28_dixon_factor.mms` |
| 218 | `[34]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.6.2-16 Cantor-Zassenhaus 有限域 F_17[x] 多项式完全分解 | `ex155_4_6_2_ex16_cz_poly_factor.mms` |
| 219 | `[28]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.6.4-24 Strassen 4x4 矩阵乘法 (49次乘法 vs 64次) | `ex156_4_6_4_ex24_strassen_4x4.mms` |
| 220 | `[32]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.6.4-32 复数基-2 快速傅里叶变换 FFT/IFFT (IEEE-754 卷积) | `ex157_4_6_4_ex32_fft_radix2.mms` |
| 221 | `[28]` | Ex · Vol. 2 (Ch. 3-4) | Ex 4.7-10 形式幂级数求逆 (Fibonacci 与 Catalan 生成函数) | `ex158_4_7_ex10_power_series.mms` |
| 222 | `[22]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.1.1-14 Foata 典范轮换记法双射与无损逆变换 | `ex159_5_1_1_ex14_cycle_canon.mms` |
| 223 | `[26]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.2-44 Batcher 16线奇偶归并排序网络 (仅 63 次比较) | `ex160_5_2_2_ex44_oddeven_net.mms` |
| 224 | `[27]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.3-32 Crane 左偏树 (Leftist Heap) O(log n) 可合并堆 | `ex161_5_2_3_ex32_leftist_heap.mms` |
| 225 | `[24]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.2.4-18 链表归并排序 (Alg L 零键值搬移原址链排) | `ex162_5_2_4_ex18_list_mergesort.mms` |
| 226 | `[22]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.3.1-4 Ford-Johnson 5元素最坏 7次比较极小排序 (120全排列) | `ex163_5_3_1_ex04_sort5_7cmp.mms` |
| 227 | `[26]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.4.1-12 置换选择排序 (Replacement Selection) 生成超长顺串 | `ex164_5_4_1_ex12_repl_select.mms` |
| 228 | `[30]` | Ex · Vol. 3 (Ch. 5-6) | Ex 5.4.2-6 斐波那契多相外部磁带归并排序 (13=8+5) | `ex165_5_4_2_ex06_polyphase_mrg.mms` |
| 229 | `[30]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.2.3-22 AVL 平衡树完整删除与回溯再平衡校验 | `ex166_6_2_3_ex22_avl_delete.mms` |
| 230 | `[30]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.2.3-30 Sleator-Tarjan 伸展树 (Splay Tree Zig/Zig-Zig/Zig-Zag) | `ex167_6_2_3_ex30_splay_tree.mms` |
| 231 | `[24]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.4-14 带地下室 (Cellar) 的合并链式散列 Coalesced Hash | `ex168_6_4_ex14_coalesced_hash.mms` |
| 232 | `[26]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.4-36 100% 装填零碰撞最小完美哈希 (CHD MPHF) | `ex169_6_4_ex36_min_perf_hash.mms` |
| 233 | `[28]` | Ex · Vol. 3 (Ch. 5-6) | Ex 6.5-6 2D KD-Tree 空间范围检索与剪枝最近邻 (NN) | `ex170_6_5_ex06_kdtree_nn.mms` |
| 234 | `[24]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.1-30 布尔函数五类特性判定 (单调/自对偶/仿射/Horn/Krom) | `ex171_7_1_1_ex30_bool_classes.mms` |
| 235 | `[32]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.4-40 Knuth ZDD 零抑制决策图集合族代数 (并/交/差) | `ex172_7_1_4_ex40_zdd_family.mms` |
| 236 | `[26]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.1-16 Duval 线性时间 Lyndon 词生成与唯一分解 | `ex173_7_2_1_1_ex16_lyndon_duval.mms` |
| 237 | `[22]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.1-24 Heighway 折纸龙形曲线分形序列与海龟坐标 | `ex174_7_2_1_1_ex24_dragon_curve.mms` |
| 238 | `[26]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.1-30 4位均匀翻转平衡格雷码 (每比特严格翻转4次) | `ex175_7_2_1_1_ex30_bal_gray.mms` |
| 239 | `[24]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.2-22 Heap 单对换与 Ehrlich 星型对换全排列生成 | `ex176_7_2_1_2_ex22_heap_ehrlich.mms` |
| 240 | `[26]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.3-18 Chase Twiddle (Alg C) 近距组合最小变化生成 | `ex177_7_2_1_3_ex18_chase_twiddle.mms` |
| 241 | `[26]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.5-14 集合划分受限增长串 RGS 格雷码 (B_4=15) | `ex178_7_2_1_5_ex14_rgs_gray.mms` |
| 242 | `[26]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.6-22 卡特兰数合法括号精确排序与逆排序双射 (C_4=14) | `ex179_7_2_1_6_ex22_catalan_rank.mms` |
| 243 | `[28]` | Ex · Vol. 4A (Ch. 7) | Ex 7.2.1.6-34 结合多面体 K_5 二叉树旋转格雷码哈密顿路径 | `ex180_7_2_1_6_ex34_tree_rot_gray.mms` |
| 244 | `[25]` | Ex · Vol. 4A (Ch. 7) | Ex 7.1.3-62 Knuth 绵羊与山羊 SAG / PEXT / PDEP 位抽取置换 | `ex181_7_1_3_ex62_sheep_goats.mms` |
| 245 | `[28]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-36 Mackworth AC-3 弧相容约束传播与澳大利亚地图着色 | `ex182_7_2_2_ex36_ac3_csp.mms` |
| 246 | `[27]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-42 前缀树位掩码剪枝求解 4x4 纵横填字方阵 | `ex183_7_2_2_ex42_word_squares.mms` |
| 247 | `[30]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2-48 立方图子图同构与全部 12 个自同构映射回溯枚举 | `ex184_7_2_2_ex48_graph_iso.mms` |
| 248 | `[34]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.1-34 舞蹈链 DLX 完整 9x9 标准数独 (324列精确覆盖) | `ex185_7_2_2_1_ex34_dlx_sudoku9.mms` |
| 249 | `[34]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.1-38 舞蹈链 DLX 3x10 五格骨牌 {F,I,L,N,P,U} 唯一密铺 | `ex186_7_2_2_1_ex38_dlx_pentomino.mms` |
| 250 | `[34]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.1-44 Knuth 带颜色次列精确覆盖 XCC (Algorithm C 提纯) | `ex187_7_2_2_1_ex44_mcc_color.mms` |
| 251 | `[34]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.1-48 Knuth 带重数上下界精确覆盖 MCC (Algorithm M) | `ex188_7_2_2_1_ex48_mcc_mult.mms` |
| 252 | `[28]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-32 Knuth WalkSAT (Algorithm W) 局部随机搜索 3-SAT | `ex189_7_2_2_2_ex32_walksat.mms` |
| 253 | `[28]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-38 GF(2) 高斯消元线性 XOR-SAT 与 K_4 Tseitin 不可满足 | `ex190_7_2_2_2_ex38_tseitin_xor.mms` |
| 254 | `[32]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-48 带权部分 MAX-SAT (硬子句+加权软子句分支定界) | `ex191_7_2_2_2_ex48_maxsat_w.mms` |
| 255 | `[40]` | Ex · Vol. 4B (Ch. 7.2.2) | Ex 7.2.2.2-56 工业级 1-UIP 归结 CDCL (Alg C) 证明 PHP(4,3) UNSAT | `ex192_7_2_2_2_ex56_cdcl_1uip.mms` |
