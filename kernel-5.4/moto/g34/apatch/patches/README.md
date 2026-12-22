# apatch/patches/ —— KernelPatch 5.4（Moto G34 fogos）裝置相容補丁

## 為什麼這樣組織

與 OPPO A5 4.9 移植相同紀律：KernelPatch 上游釘版、全部修改以
**本分支（`kp-0.14.0-moto-00501`）釘版為 `48c21d7`
（`bmax121/KernelPatch` 0.14.0 tag），僅 Moto G34 00501 試編；
master 與其他 target（含其他 Moto variant）仍釘 `d4c88d6`
（0.13.9-19），未升級。**上游程式碼不直接改，全部修改以 numbered
patch 存放，`build.sh` 按序
`git apply --check` 後 apply，衝突即硬失敗，不半套。

上游 LKM 原生只支援 5.10+（CI matrix 最低 `android12-5.10`）。5.4 與 4.9
的關鍵差異：**OPPO 0001 的多數「4.9 墊片」在 5.4 不需要，部分甚至有害**；
真正要搬的是 OPPO 的「語義修正」。逐項結論：

| OPPO 墊片 | 5.4 結論 |
|---|---|
| syscall 6 參 ABI / `KP49_REGS_FROM_ARGS` | 不需要。arm64 pt_regs wrapper 4.17 已合入，`CONFIG_ARCH_HAS_SYSCALL_WRAPPER=y`，上游 pt_regs 形態原生正確 |
| `kernel_read/write` 簽名宏 | 不需要。5.4 已是 `loff_t*` 版（4.14 改），搬宏反而改壞 |
| `compat/linux/bits.h`、`sched/task.h` 占位頭 | 不需要。5.4 兩者皆存在 |
| `kvzalloc` 自製 | 不需要。5.4 有 inline 版 |
| `find_get_task_by_vpid` 自製 | 形態不同：函式存在但 **Motorola 5.4 未 export** → 改用 `find_task_by_vpid`（EXPORT_SYMBOL_GPL）+ `get_task_struct`（0001） |
| p4d 折疊宏、`thread_pid` 宏 | 不需要。5.4 arm64 有 folded p4d、`thread_pid` 欄位 |
| user-sp 棧頂推導、`phys_from_virt` kimage 宏 | 不需要。精確 config 建置下 `current_user_stack_pointer()` 與 init_mm 頁表走法正確 |
| SELinux 直寫 `task_security_struct.sid`（cred->security+4） | **不要搬，有害**。5.4 有 LSM blob sharing，須加 `selinux_blob_sizes.lbs_cred` 偏移；上游原生 accctl 已正確 |
| forced defines（TRACEPOINTS/EVENT_TRACING/TRACING/CONSTRUCTORS/FTRACE_MCOUNT_RECORD） | **不要搬，有害**。fogos config 前三者已 y，後兩者為 n；強制打開會移動 `struct module` 的 exit 偏移（正是 OPPO 要修的那種不一致，反向重演）。精確 config 建置下布局由 autoconf.h 自然正確 |
| `dir_context.actor` 指定初始化器 | 不需要。const 已於 4.17 移除 |
| kpm 物件摘除（build.sh sed） | 不需要。5.4 保留完整物件集編譯通過 |
| `fallthrough` 空定義 | 不需要（Motorola 5.4 已 backport）；0001 保留 guard 為 no-op 防 vanilla 5.4 |
| `copy_to_kernel_nofault` 宏 | **需要**（5.8 改名；5.4 名為 `probe_kernel_write` 且 export）→ 0001 |
| execve 兩路徑 argv 語義（0002） | **語義原樣搬、實作按 pt_regs 改寫** → 0003 |
| accctl 轉域失敗不 abort、sucompat reload 清空、dispatch 補 case | **原樣搬**（與版本無關的語義修正）→ 0002；kpscauth 白名單上游 0.14.0 已整體 revert（檔案刪除、su 白名單移除），該 hunk 已刪 |

5.4 vendor tree 另外三個未 export 符號（實查 `kernel-msm` 5.4.274 tree，
上游 LKM 假設 GKI 有 export）：

- `kallsyms_lookup_name`：**未 export**（mainline 5.7 de-export 的
  backport；GKI 5.10 反而有）。直接連結會在 insmod 時 unresolved。
  0001 以 kprobe-by-name 恢復其位址（`register_kprobe` 是
  EXPORT_SYMBOL_GPL，fogos `CONFIG_KPROBES=y`），全 LKM 改呼叫
  `kp_kallsyms_lookup_name()`。
- `__flush_dcache_area`：有宣告、未 export。0.13.9 版改走已 export
  的 `__flush_icache_range`；**0.14.0 上游改為 inline asm cache
  maintenance（`kp_flush_dcache`/`kp_flush_icache`，dc civac/cvau +
  ic ivau），不需任何 kernel helper，該宏已自 0001 移除**。
- `__set_fixmap`：未 export，`set_fixmap_offset()` 宏直呼它。
  改以 kallsyms 解析後呼叫（0005 改為解析 exact symbol，不用
  `.cfi_jt` 入口），語義相同。

## 每支 patch 的來源分類（提取 / 修正 / 新發現）

分類定義：**【OPPO 提取】**= 從 OPPO 0001/0002 提取的語義（真機驗證過）；
**【上游修正】**= 上游 LKM 原生錯誤或版本假設錯誤的修正；
**【5.4 新發現】**= 對照 Motorola 5.4 vendor tree 實查才發現的問題；
**【刻意不搬】**= OPPO 墊片在 5.4 不需要或有害，明確丟棄（見上表）。

| Patch | 內容 | 來源分類 |
|---|---|---|
| 0001 Kbuild 開關 + `-std=gnu11` | 顯式 opt-in 開關模式 | 【OPPO 提取】開關模式（0001 的 `CONFIG_KP_49_COMPAT`）；gnu11 需求兩邊同因 |
| 0001 `fallthrough` guard | mainline 5.9 引入，Motorola 5.4 已 backport | 【OPPO 提取】kp49_compat §1 思路；實查 vendor tree 後確認為 no-op 安全網 |
| 0001 `copy_to_kernel_nofault` 宏 | 5.8 改名，5.4 名 `probe_kernel_write` | 【OPPO 提取】§4 宏方向（OPPO 把 `copy_from_user_nofault` 映到 `probe_kernel_read` 是語義錯誤，本版只補實際用到的兩個 kernel 版） |
| 0001 kprobe 恢復 `kallsyms_lookup_name` | Motorola 5.4 未 export 此符號 | 【5.4 新發現】上游假設 GKI export；vendor tree 實查 `kernel/kallsyms.c` 無 EXPORT |
| 0001 flush（0.14.0 起無 patch） | `__flush_dcache_area` 有宣告未 export | 【5.4 新發現】0.13.9 版以 `__flush_icache_range` 取代；0.14.0 上游 inline asm 取代之，hunk 移除 |
| 0001 kallsyms 解析 `__set_fixmap` | 未 export，`set_fixmap_offset` 宏直呼 | 【5.4 新發現】實查 `arch/arm64/include/asm/fixmap.h` + 無 EXPORT |
| 0001 `PTE_GP` 守衛修正 | 5.4 有 `PTE_PXN` 無 `PTE_GP`，上游守衛寫錯 | 【上游修正】`kpm/module.c` 守衛條件錯誤，5.10+ 不觸發所以上游沒發現 |
| 0001 `find_task_by_vpid` 替代 | `find_get_task_by_vpid` 未 export | 【5.4 新發現】實查 `kernel/pid.c`；替代形態與 OPPO §7 自製版同思路但用已 export 的原語 |
| 0001 `task_work_add` bool notify | 5.4 簽名 `task_work_add(task, work, bool)`，無 `enum task_work_notify_mode`/`TWA_SIGNAL` | 【5.4 新發現】0.14.0 上游 task_su 路徑假設 5.10+ enum 形態；試編實測 error 後補，`TWA_SIGNAL=true` 語義相同（signal 催促執行） |
| 0001 `MODULE_IMPORT_NS(ANDROID_GKI_VFS_EXPORT_ONLY)` | `kernel_read` 在 Motorola 5.4 是此 namespace 的 EXPORT_SYMBOL_NS，非上游假設的 VFS_internal | 【5.4 新發現】實查 `fs/read_write.c`；modpost 實測警告後補 |
| 0002 dispatch 補 case | su 可請求 reload package_config | 【OPPO 提取】0001 功能缺口修正；kpscauth 白名單 hunk 因上游 0.14.0 revert 白名單而移除（su uid 上游已可呼叫） |
| 0002 sucompat reload 清空 allowlist | 被撤銷 uid 不得整 boot 保有 root | 【OPPO 提取】0001 語義修正 |
| 0002 accctl 軟域（轉域失敗不 abort） | magisk 域未注入時 root 不得陪葬 | 【OPPO 提取】0001 語義修正；【刻意不搬】同檔的 SELinux 直寫 sid（5.4 須加 lbs_cred 偏移） |
| 0003 execve 兩路徑 argv 語義 | SUPERCMD 消費 argv→sh；su 不碰 argv[1..]→apd | 【OPPO 提取】0002 語義原樣、實作按 5.4 pt_regs 改寫（刪 6 參入口/KP49 宏/out_filename） |
| 0003 filename 換 `getname_kernel` 物件、不覆寫用戶緩衝、不寫用戶棧 | 短緩衝溢位與版本無關 | 【OPPO 提取】0001+0002 鐵律；同時是【上游修正】（上游 LKM 原生原地覆寫 + 用戶棧寫 argv[0]） |
| 0003 manager su 不截斷 argv、getname 按路徑分流 | 上游兩路徑互相打架 | 【上游修正】對照 kpimg 版 `sucompat.c`/`supercmd.c` 正確語義 |
| 0003 `to_uid` 取 profile | 上游恆提 uid 0 | 【上游修正】kpimg 用 `profile.to_uid` |
| （無 patch）forced defines、kp49_compat 整包、占位頭、syscall 6 參、SELinux 直寫 sid、kpm 摘除、user-sp 推導、kimage phys 宏 | — | 【刻意不搬】逐項原因見上表；forced defines 與直寫 sid 在 5.4 是有害而非多餘 |

## patch 清單

### 0001-kp54-build-compat.patch

編譯/連結相容，12 檔。`lkm/Kbuild` 新增顯式開關
`CONFIG_KP_54_COMPAT=y`（不傳時 5.10+ 官方建置完全不受影響）：開關內
`-std=gnu11`（5.4 預設 gnu89，上游多處 C99 for-loop 宣告）、
force-include `lkm/compat_5_4/kp54_compat.h`（僅 `fallthrough` +
`copy_*_kernel_nofault` 兩項，含版本上限 `#error` 防誤用）。
**不加任何 `-DCONFIG_*`**。另含上述未 export 符號的處理
（kallsyms kprobe 恢復、`__set_fixmap` 解析；flush 用上游 0.14.0
inline asm）、
`kpm/module.c` 的 `PTE_GP` 守衛修正（5.4 有 `PTE_PXN` 無 `PTE_GP`，
上游守衛寫錯會編譯失敗；bit 50 清除在無 BTI 內核無害）、
accctl 的 `find_task_by_vpid` 替代與 `task_work_add` bool notify
適配（0.14.0 新增 task_su 路徑）。

### 0002-kp54-supercall-semantics.patch

語義修正，3 檔，與 kernel 版本無關，源自 OPPO 0001 真機經驗：
`dispatch.c` 補 `SUPERCALL_AP_LOAD_PACKAGE_CONFIG` case →
`kp_su_load_config()`（su uid 授權上游 0.14.0 已開放：kpscauth
白名單整體 revert、`kernel/include/kpscauth.h` 刪除，manager 或
su-allow uid 可呼叫任一 supercall）；`sucompat.c` reload
前清空 allowlist 並重武裝 baseline（root/shell），避免被撤銷 uid
整 boot 保有 root（清空時機在 config 讀取成功之後，讀不到不清空）；
`accctl.c` 轉域失敗改為軟失敗——保留 uid/caps 與原 domain 照常
commit（設備 sepolicy 尚未注入 `u:r:magisk:s0` 時，abort creds 會
連 root 一起失去；解法仍是 `apd sepolicy --magisk --live`）。

### 0003-kp54-execve-argv-semantics.patch

OPPO 0002 的 5.4 改寫版，只改 `lkm/supercall/sucompat_hook.c`。
上游 LKM 原生三處錯（與版本無關）：filename 原地覆寫用戶緩衝
（`execvp("su")` 3 字節緩衝溢位）、SUPERCMD 與 manager su 共用
`argv[1]=NULL` 截斷（`-c` 命令被丟、manager su argv 被洗）、
getname hook 只認 su_path 且一律換 sh（與 execve 的 apd 決策打架）。

鐵律（同 OPPO，改此檔前必讀）：

1. **兩條路徑、兩套 argv 語義**。路徑一 SUPERCMD：內核消費協議
   argv（互動 `argv[1]=NULL`；`-c` 把命令串挪到 `argv[0]`，與
   kpimg 的 `*uargv += pi*8` 不完全等價，OPPO 版已真機驗證，保留），
   目標 sh。路徑二普通 su/kp：`argv[1..]` 一個字節不碰，完整交 apd
   `root_shell()` getopts；目標 apd（不存在才回退 sh），manager su
   目標 sh（避免 bootstrap 重入）。
2. **execve 只執行一次**：redirect 只決策 + 改 argv + 提權，orig
   統一在出口呼叫一次。
3. **只准寫 8 字節 argv 指標槽**，且在 `kp_commit_su()` 之前；
   絕不把字串本體寫進指標槽、絕不寫用戶棧、絕不原地覆寫 caller
   的 filename 緩衝。`argv[0]` 用指標槽指向原 filename 字串
   （以 su/kp 結尾，apd multicall 判據）。
4. **路徑替換唯一正解** = getname_flags after-hook 裡
   `getname_kernel()` 換內核 `struct filename`（`getname_kernel`/
   `putname` 未 export，init 時以 kallsyms 解析，偏好 `.cfi_jt`）。
   execve 時已提權 uid 0，`filp_open(APD_PATH)` 判定有效；
   非 root 的 path probe 判定失敗回退 sh，正是 probe 想要的答案。
5. `to_uid` 取 allowlist profile（上游恆提 uid 0，順手修）。

### 0004-kp54-pmd-sect-phys.patch

只改 `lkm/infra/patch_memory.c` 的 `kp_phys_from_virt`：5.4 arm64 無
`pmd_leaf()`，kernel image 以 2 MiB PMD section block 映射，補
`pmd_sect()` 分支並以 `PMD_MASK` 對齊 phys，否則 `kp_patch_data`
回 ENOENT。0.14.0 rebase 乾淨套用，無調整。

### 0005-kp54-panic-fix-selinux-permissive.patch

Sit 的 panic 修正 + SELinux permissive supercall，照用不改語意：
fixmap helpers 標 `no_sanitize("cfi")`、`__set_fixmap` 解析 exact
symbol（`.cfi_jt` 入口曾進錯 trampoline panic）、core text
（`_text.._etext`）以 `aarch64_insn_patch_text_nosync()` patch、
rodata/data（sys_call_table）以 kimage_voffset 換 phys 後走
FIX_TEXT_POKE0 fixmap poke + dcache/icache flush；sucompat getname
改 in-place 覆寫 `fn->name`（目標不長於原名時），避開
getname_kernel/putname 間接呼叫的 cross-DSO CFI；新增
`SUPERCALL_SELINUX_PERMISSIVE`（0x1113，dispatch case +
accctl 解析 `selinux_state` 清 enforcing）；kp_trace breadcrumb
寫 `/data/user_de/0/df.root/kp_trace.txt`。0.14.0 調整：kpscauth
白名單 hunk 刪除（上游已 revert 白名單，見 0002）；kpm trampoline
在 set_memory_x 後的第二次 memset 刪除（上游已在改 X 前 memset，
POE kernel 上 X 後寫入會 fault），trace 保留。

## 5.4 專屬推導 audit（不是 KP49 改名）

OPPO 4.9 只提供做法/紀律（釘版、numbered patch、語義教訓）；每個改動
都指回 5.4 tree 的具體證據。殘留檢查：patch 後原始碼無 `KP49`/`kp49`
識別字、無 6 參 syscall handler、無 `addr_limit` 假設、無直寫 sid、
無 forced defines。

| 項目 | 4.9 OPPO 做法 | 5.10+ 上游假設 | 5.4.274 / 5.4.254 實際（tree 證據） | 本移植處理 |
|---|---|---|---|---|
| syscall ABI | 表項 6 參，局部 regs 拷貝 | pt_regs wrapper | pt_regs wrapper（4.17+）；`CONFIG_ARCH_HAS_SYSCALL_WRAPPER=y`，regs 為真實 pt_regs（sp/pc 有效） | 用上游 pt_regs handler，不搬 6 參 |
| `kallsyms_lookup_name` | 4.9 有 export，直連 | GKI 有 export，直連 | **兩 tree 皆未 export**（`kernel/kallsyms.c` 無 EXPORT，sha256 相同） | kprobe-by-name 恢復（`register_kprobe` EXPORT_SYMBOL_GPL，`CONFIG_KPROBES=y`） |
| `copy_to_kernel_nofault` | 4.9 名 `probe_kernel_write`，宏映射 | 5.8+ 新名 | 兩 tree 皆無新名宣告（`include/linux/uaccess.h` 相同）；`probe_kernel_write` EXPORT_SYMBOL_GPL（`mm/maccess.c` 相同） | 宏映射到 `probe_kernel_write`（語義相同：nofault 寫 kernel 記憶體） |
| `fallthrough` | 4.9 無，空定義 | 5.9+ 宏 | **兩 tree 已 backport**（`compiler_attributes.h:200` 定義） | guard 保留但為 no-op，僅防 vanilla 5.4 |
| dcache flush | `__flush_dcache_area` 未 export，繞 init_mm 直寫 | 0.14.0 上游 inline asm（dc civac/cvau + ic ivau） | 兩 tree：`__flush_dcache_area` 有宣告未 export | 用上游 inline asm，不需 helper；init_mm 頁表走法保留（精確 config） |
| fixmap | `__set_fixmap` 未 export，繞開 | 直呼 `set_fixmap_offset` | 兩 tree：`__set_fixmap` 皆未 export（`asm/fixmap.h` 相同） | kallsyms 解析 exact `__set_fixmap`（0005：`.cfi_jt` 入口曾 panic）後呼叫，helpers 標 no_sanitize(cfi) |
| `find_get_task_by_vpid` | 未 export，自製 find_vpid+pid_task | 直接用 | 兩 tree：函式存在未 export；`find_task_by_vpid` EXPORT_SYMBOL_GPL（`kernel/pid.c` 相同） | find_task_by_vpid + get_task_struct（RCU 下），refcount 語義相同 |
| `PTE_GP` | 宏定義 0 | 5.5+ 有 PTE_GP | 兩 tree：有 `PTE_PXN`（bit53）無 `PTE_GP`（`pgtable-hwdef.h` 相同） | 獨立守衛定義 bit50（無 BTI 清除無害） |
| SELinux cred | 直寫 sid（cred->security+4） | lbs_cred 偏移 | 兩 tree：LSM blob sharing，`objsec.h` 相同，`security_secctx_to_secid` EXPORT_SYMBOL | 用上游 lbs_cred 路徑；只搬「轉域軟失敗」語義 |
| `kernel_read` | 值傳 pos 簽名，適配宏 | `loff_t*` 簽名 | 兩 tree：`loff_t*` 簽名，EXPORT_SYMBOL_NS(ANDROID_GKI_VFS)（`fs/read_write.c` 相同） | 不搬宏；modinfo import_ns 由上游 MODULE_IMPORT_NS 產生 |
| struct module 布局 | forced defines 補齊 + fixmod | DDK 樹 config 一致 | fogos dump：TRACEPOINTS/EVENT_TRACING/TRACING=y，CONSTRUCTORS/FTRACE_MCOUNT_RECORD=n（FUNCTION_TRACER 未開） | 無 forced defines，布局由裝置 config 的 autoconf.h 決定 |
| CFI/LTO/SCS | 4.9 無 CFI | GKI CFI jump table | 兩裝置 config：CFI_CLANG=y（非 permissive）、LTO_CLANG+THINLTO、SHADOW_CALL_STACK=y、PTR_AUTH=y、無 BTI | 同樹同 config 同 clang 建置；間接呼叫解析偏好 `.cfi_jt`，bootstrap 呼叫標 no_sanitize(cfi) |
| execve argv | 0002 兩路徑（6 參入口、addr_limit 順序敏感） | 單路徑截斷、覆寫用戶緩衝、寫用戶棧 | pt_regs 真實、commit_creds 不切 addr_limit（順序不敏感但保留先寫後提權）、短緩衝溢位與版本無關 | 0002 語義 + pt_regs 實作；只寫 8 字節指標槽 |

### 5.4.274 vs 5.4.254 分別核對

兩棵公開 tree：274 = `e76be71a…`（u1ufns34.41-98-3-11），
254 = `3f16e8ce…`（u1tcs34.22-64-6-1）。逐檔 sha256 比對與本移植
相關的 header/原始碼：`kernel/kallsyms.c`、`arch/arm64/mm/flush.c`、
`asm/fixmap.h`、`kernel/pid.c`、`mm/maccess.c`、`fs/read_write.c`、
`asm/pgtable-hwdef.h`、`asm/cacheflush.h`、`linux/uaccess.h`、
`linux/sched.h`、`linux/pid.h`、`selinux/objsec.h`、`asm/syscall.h`、
`linux/kprobes.h`、`linux/module.h`、moto-holi/moto-holi-fogos
ext_config、holi_QGKI.config、gki_defconfig **全部相同**；上表每個
export 有無在兩 tree 結論一致。已知差異：`security/security.c`、
`include/linux/fs.h`、`kernel/module.c` 內容不同（但
`security_secctx_to_secid` export 兩邊皆有）；`holi_GKI.config`
254 版開 `TRIM_UNUSED_KSYMS` + whitelist、274 版關閉——裝置 dump
config 為關閉，且本建置用 dump config，兩邊皆以
`# CONFIG_TRIM_UNUSED_KSYMS is not set` 建置，與 274 裝置一致；
254 裝置實際是否 trim 未知（見下假設）。

**254 config 假設（明標）**：254 無裝置 dump config，建置借用 274
dump。交叉核對：254 tree 自帶 fragment（gki_defconfig +
holi_QGKI.config + moto-holi.config + moto-holi-fogos.config）給出
`KPROBES=y`、`SHADOW_CALL_STACK=y`、`LTO_CLANG=y`、`CFI_CLANG=y`、
`MODVERSIONS=y`、`LOCALVERSION="-moto"`、`FOGOS_DTB=y`，與借用
config 的關鍵值吻合；借用 config 對 254 tree 跑 `olddefconfig`
僅差 LOCALVERSION 覆寫、`CONFIG_RELR`/`TOOLS_SUPPORT_RELR` 預設、
`CONFIG_QCOM_MINIDUMP_ENCRYPT`（254 tree 無此符號被丟棄）與數個
新增的 not-set 行。關鍵 config（CFI/LTO/SCS/MODVERSIONS/
MODULE_UNLOAD/KPROBES/KALLSYMS_ALL/ARCH_HOLI/FOGOS_DTB）兩邊
olddefconfig 後一致。但 254 裝置的完整 config、clang 版本、
TRIM_UNUSED_KSYMS 狀態仍是假設，CRC 風險高於 274，實機驗證為準。

## 建置與驗證紀錄

本地建置（2026-12-15，clang r383902b1，完整物件集含 kpm，0 warning）：

| | 5.4.274 | 5.4.254 |
|---|---|---|
| kernelrelease | `5.4.274-moto-00501-g81277149b75b` | `5.4.254-moto-00509-g37ced30109f0` |
| vermagic | `5.4.274-moto-00501-g81277149b75b SMP preempt mod_unload modversions aarch64` | `5.4.254-moto-00509-g37ced30109f0 SMP preempt mod_unload modversions aarch64` |
| 檔案 | `5.4.274-moto-00501-g81277149b75b/bin/moto-g34-5.4.274-moto-00501-kernelpatch.ko` 2063816 B | `5.4.254-moto-00509-g37ced30109f0/bin/moto-g34-5.4.254-moto-00509-kernelpatch.ko` 2063688 B |
| SHA256 | `a1b5042cf6d4be915536df702f8a4d47faae93cc4b2e7017a9c2901dcf25e4e3` | `512bebe5ffcdce6ade9191c9531a84a2e17f6355d109ce8091a84f9d5d34f6ee` |
| Module.symvers | 13144 符號 | 13134 符號 |
| module_layout CRC | `0xfe3c41cc` | `0xfe3c41cc`（相同） |
| __versions | 62 筆（61 UND + module_layout） | 62 筆 |
| this_module / cleanup reloc | 0x380 / 0x338（init 0x178） | 0x380 / 0x338（init 0x178） |
| UND | 61，全部正常 kernel export，無 kp_* 內部未解析、無 kallsyms_lookup_name | 61，同左 |

三支 patch 對 pristine `d4c88d6` 逐支 `git apply --check` 通過，
apply 後與編輯樹一致。重點邊界：exact 裝置 commit 未公開，CRC 來自
最接近的同 SUBLEVEL 公開 tree + 裝置 config + 裝置 clang；實機載入
驗證未做，dmesg 先看 unknown symbol / symbol version / CFI。

## 0.14.0 rebase 紀錄（2026-12-22，kp-0.14.0-moto-00501 分支）

僅 Moto G34 00501 試編；master 與其他 target 未升級。五支 patch
逐支 rebase 到 pristine `48c21d7`（0.14.0 tag），衝突與調整：

| Patch | 衝突 | 調整 |
|---|---|---|
| 0001 | `patch_memory.c` flush 宏 vs 上游 inline asm；`secpass.c` include；`accctl.c` auto-merge | flush 宏刪除（上游 `kp_flush_dcache/icache` inline asm 取代，`__flush_icache_range` 不再是 UND）；`__set_fixmap` 解析保留；兩 include 並存。試編另發現上游 0.14.0 task_su 用 `enum task_work_notify_mode`/`TWA_SIGNAL`，5.4 為 bool notify，補適配（`TWA_SIGNAL=true`） |
| 0002 | `kernel/include/kpscauth.h` modify/delete（上游 revert su 白名單、刪檔） | kpscauth hunk 刪除：su-allow uid 上游已可呼叫任一 supercall，`LOAD_PACKAGE_CONFIG` 不需白名單；dispatch case、reload 清空、accctl 軟域保留（軟域上方註解同步改寫） |
| 0003 | 無（auto-merge 乾淨） | 無語意調整 |
| 0004 | 無 | 無調整 |
| 0005 | kpscauth modify/delete；`patch_memory.c` init 段；`kpm/module.c` trampoline memset | kpscauth hunk 刪除（`SUPERCALL_SELINUX_PERMISSIVE` 0x1113 < `SUPERCALL_MAX` 0x1200，manager/su-allow 經上游 gate 可達）；exact `__set_fixmap` + patch_insn + trace 保留、上游 inline flush 保留、ready log 只留一份；set_memory_x 後第二次 memset 刪除（上游已在改 X 前 memset），trace 保留。其餘 panic-fix/permissive 語意不變 |

五支新 patch 對 pristine `48c21d7` 逐支 `git apply --check` 通過，
apply 後與 rebase 編輯樹逐檔一致。

本地試編（2026-12-22，`TARGET=5.4.274-moto-00501 JOBS=2`，
clang r383902b1，裝置 config，descend 重建 symvers）：

| 項目 | 0.14.0 試編 | 舊版（0.13.9-19）對照 |
|---|---|---|
| vermagic | `5.4.274-moto-00501-g81277149b75b SMP preempt mod_unload modversions aarch64`（exact） | 相同 |
| version | `0.14.0` | — |
| 檔案大小 | 2517736 B | 2063816 B（+453920，多為 debug_info） |
| SHA256 | `d134792947bc99c1f88f073f05e6f61b57dbd236ff374c6e58c3802f3e878f28` | `a1b5042c…` |
| Module.symvers（重建） | 13144 符號，module_layout `0xfe3c41cc` | 相同 |
| __versions | 65 筆（64 UND + module_layout），對裝置證據 `devices/moto-g34/moto-g34-5.4.274-moto-00501-Module.symvers` **65/65 CRC 全對** | 62 筆 62/62 |
| UND | 64，全部在重建與裝置 symvers 內；無 `kallsyms_lookup_name`、無 `__flush_icache_range`（inline asm） | 61 |
| CFI | `__cfi_check` defined、`__cfi_slowpath` UND、39 個 `*.cfi_jt` | 38 個 cfi_jt |
| this_module / init / cleanup reloc | 0x380 / 0x178 / 0x338 | 相同 |

實機載入未驗證（insmod/dmesg 待 Sit 00501 實機）；其他 Moto
variant 與其他 target 未升級、未試編。
