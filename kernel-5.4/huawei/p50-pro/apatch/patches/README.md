# apatch/patches/ —— KernelPatch 5.4（HUAWEI P50 Pro JAD-AL80）裝置相容補丁

> 本目錄的 0001–0003 是本 repo 既有的 5.4 patch set，理由與逐項分類
> 如下文；其中 tree 證據指替代 tree（OnePlusOSS
> android_kernel_oneplus_sm8350 `d0af825c`，5.4.86 lahaina，Android
> 12），不是 HUAWEI 原廠 tree。HUAWEI P50 Pro 使用該替代 tree 與
> QGKI 合併 config（gki_defconfig + lahaina_GKI + lahaina_QGKI），
> patch 全部 apply 並編譯通過，無需裝置專屬 patch；但 HUAWEI 原廠
> kernel 未公開、config 為推測，CRC 與實機載入皆未驗證，見
>../../5.4.86-qgki-g25655b54fb05-dirty/README.md。
> 唯一對 patch 本身的調整：0001 註解文字改指 lahaina tree（原 patch
> 在另一棵 5.4 vendor tree 上推導，註解寫的是該 tree），語義未變。

## 為什麼這樣組織

與 OPPO A5 4.9 移植相同紀律：KernelPatch 上游釘在 `d4c88d6`
（`bmax121/KernelPatch`，`0.13.9-19-gd4c88d6`，與 OPPO 同釘版，變因最少），
上游程式碼不直接改，全部修改以 numbered patch 存放，`build.sh` 按序
`git apply --check` 後 apply，衝突即硬失敗，不半套。

上游 LKM 原生只支援 5.10+（CI matrix 最低 `android12-5.10`）。5.4 與 4.9
的關鍵差異：**OPPO 0001 的多數「4.9 墊片」在 5.4 不需要，部分甚至有害**；
真正要搬的是 OPPO 的「語義修正」。逐項結論（已對 5.4.86 lahaina
替代 tree 逐項實查，見下方 audit 表）：

| OPPO 墊片 | 5.4.86 結論 |
|---|---|
| syscall 6 參 ABI / `KP49_REGS_FROM_ARGS` | 不需要。arm64 pt_regs wrapper 4.17 已合入，`arch/arm64/Kconfig` select `ARCH_HAS_SYSCALL_WRAPPER`，上游 pt_regs 形態原生正確 |
| `kernel_read/write` 簽名宏 | 不需要。5.4 已是 `loff_t*` 版（`fs/read_write.c` 實查），搬宏反而改壞 |
| `compat/linux/bits.h`、`sched/task.h` 占位頭 | 不需要。5.4.86 兩者皆存在 |
| `kvzalloc` 自製 | 不需要。`include/linux/mm.h` 有 inline 版 |
| `find_get_task_by_vpid` 自製 | 形態不同：函式存在但 **未 export**（`kernel/pid.c` 實查）→ 改用 `find_task_by_vpid`（EXPORT_SYMBOL_GPL）+ `get_task_struct`（0001） |
| p4d 折疊宏、`thread_pid` 宏 | 不需要。5.4 arm64 有 folded p4d、`thread_pid` 欄位（`include/linux/sched.h` 實查） |
| user-sp 棧頂推導、`phys_from_virt` kimage 宏 | 不需要。精確 config 建置下 `current_user_stack_pointer()` 與 init_mm 頁表走法正確 |
| SELinux 直寫 `task_security_struct.sid`（cred->security+4） | **不要搬，有害**。5.4 有 LSM blob sharing（`security/selinux/include/objsec.h` 的 `selinux_blob_sizes.lbs_cred` 實查），上游原生 accctl 已正確 |
| forced defines（TRACEPOINTS/EVENT_TRACING/TRACING/CONSTRUCTORS/FTRACE_MCOUNT_RECORD） | **不要搬，有害**。強制打開會移動 `struct module` 的 exit 偏移。精確 config 建置下布局由 autoconf.h 自然正確 |
| `dir_context.actor` 指定初始化器 | 不需要。const 已於 4.17 移除 |
| kpm 物件摘除（build.sh sed） | 不需要。5.4 保留完整物件集編譯通過 |
| `fallthrough` 空定義 | 不需要（替代 tree 已 backport，`compiler_attributes.h:200`）；0001 保留 guard 為 no-op 防 vanilla 5.4 |
| `copy_to_kernel_nofault` 宏 | **需要**（5.8 改名；5.4 名為 `probe_kernel_write` 且 EXPORT_SYMBOL_GPL，`mm/maccess.c` 實查）→ 0001 |
| execve 兩路徑 argv 語義（0002） | **語義原樣搬、實作按 pt_regs 改寫** → 0003 |
| accctl 轉域失敗不 abort、sucompat reload 清空、dispatch 補 case、kpscauth 白名單 | **原樣搬**（與版本無關的語義修正）→ 0002 |

5.4 vendor tree 另外三個未 export 符號（實查替代 tree，上游 LKM
假設 GKI 有 export）：

- `kallsyms_lookup_name`：**未 export**（`kernel/kallsyms.c` 無
EXPORT；mainline 5.7 de-export 的 backport）。直接連結會在
insmod 時 unresolved。0001 以 kprobe-by-name 恢復其位址
（`register_kprobe` 是 EXPORT_SYMBOL_GPL，QGKI 合併 config
`CONFIG_KPROBES=y`），全 LKM 改呼叫 `kp_kallsyms_lookup_name()`。
- `__flush_dcache_area`：有宣告（`asm/cacheflush.h`）、未 export。
改走已 export 的 `__flush_icache_range`（`arch/arm64/mm/flush.c`
EXPORT_SYMBOL，dc civac + ic ivau，涵蓋所需 dcache clean）。
- `__set_fixmap`：未 export，`set_fixmap_offset()` 宏直呼它。
改以 kallsyms 解析（偏好 `.cfi_jt` 入口）後呼叫，語義相同。

## 每支 patch 的來源分類（提取 / 修正 / 新發現）

分類定義：****= 從 OPPO 0001/0002 提取的語義（真機驗證過）；
****= 上游 LKM 原生錯誤或版本假設錯誤的修正；
****= 對照 5.4 vendor tree 實查才發現的問題；
****= OPPO 墊片在 5.4 不需要或有害，明確丟棄（見上表）。

| Patch | 內容 | 來源分類 |
|---|---|---|
| 0001 Kbuild 開關 + `-std=gnu11` | 顯式 opt-in 開關模式 | 開關模式（0001 的 `CONFIG_KP_49_COMPAT`）；gnu11 需求兩邊同因 |
| 0001 `fallthrough` guard | mainline 5.9 引入，替代 tree 已 backport | kp49_compat §1 思路；實查替代 tree 後確認為 no-op 安全網 |
| 0001 `copy_to_kernel_nofault` 宏 | 5.8 改名，5.4 名 `probe_kernel_write` | §4 宏方向（OPPO 把 `copy_from_user_nofault` 映到 `probe_kernel_read` 是語義錯誤，本版只補實際用到的兩個 kernel 版） |
| 0001 kprobe 恢復 `kallsyms_lookup_name` | 替代 tree 未 export 此符號 | 上游假設 GKI export；替代 tree 實查 `kernel/kallsyms.c` 無 EXPORT |
| 0001 `__flush_icache_range` 取代 `__flush_dcache_area` | 後者有宣告未 export | 實查 `arch/arm64/mm/flush.c` export 清單；flush 做法借 OPPO 4.9 分支 |
| 0001 kallsyms 解析 `__set_fixmap` | 未 export，`set_fixmap_offset` 宏直呼 | 實查 `arch/arm64/include/asm/fixmap.h` + 無 EXPORT |
| 0001 `PTE_GP` 守衛修正 | 5.4 有 `PTE_PXN` 無 `PTE_GP`，上游守衛寫錯 | `kpm/module.c` 守衛條件錯誤，5.10+ 不觸發所以上游沒發現 |
| 0001 `find_task_by_vpid` 替代 | `find_get_task_by_vpid` 未 export | 實查 `kernel/pid.c`；替代形態與 OPPO §7 自製版同思路但用已 export 的原語 |
| 0001 `MODULE_IMPORT_NS(ANDROID_GKI_VFS_EXPORT_ONLY)` | `kernel_read` 在替代 tree 是此 namespace 的 EXPORT_SYMBOL_NS，非上游假設的 VFS_internal | 實查 `fs/read_write.c:444` |
| 0002 kpscauth 白名單 + dispatch 補 case | su 可請求 reload package_config | 0001 功能缺口修正，與版本無關 |
| 0002 sucompat reload 清空 allowlist | 被撤銷 uid 不得整 boot 保有 root | 0001 語義修正 |
| 0002 accctl 軟域（轉域失敗不 abort） | magisk 域未注入時 root 不得陪葬 | 0001 語義修正；同檔的 SELinux 直寫 sid（5.4 須加 lbs_cred 偏移） |
| 0003 execve 兩路徑 argv 語義 | SUPERCMD 消費 argv→sh；su 不碰 argv[1..]→apd | 0002 語義原樣、實作按 5.4 pt_regs 改寫（刪 6 參入口/KP49 宏/out_filename） |
| 0003 filename 換 `getname_kernel` 物件、不覆寫用戶緩衝、不寫用戶棧 | 短緩衝溢位與版本無關 | 0001+0002 鐵律；同時是（上游 LKM 原生原地覆寫 + 用戶棧寫 argv[0]）；`getname_kernel`/`putname` 在替代 tree 未 export，init 時 kallsyms 解析 |
| 0003 manager su 不截斷 argv、getname 按路徑分流 | 上游兩路徑互相打架 | 對照 kpimg 版 `sucompat.c`/`supercmd.c` 正確語義 |
| 0003 `to_uid` 取 profile | 上游恆提 uid 0 | kpimg 用 `profile.to_uid` |
| （無 patch）forced defines、kp49_compat 整包、占位頭、syscall 6 參、SELinux 直寫 sid、kpm 摘除、user-sp 推導、kimage phys 宏 | — | 逐項原因見上表；forced defines 與直寫 sid 在 5.4 是有害而非多餘 |

## patch 清單

### 0001-kp54-build-compat.patch

編譯/連結相容，12 檔。`lkm/Kbuild` 新增顯式開關
`CONFIG_KP_54_COMPAT=y`（不傳時 5.10+ 官方建置完全不受影響）：開關內
`-std=gnu11`（5.4 預設 gnu89，上游多處 C99 for-loop 宣告）、
force-include `lkm/compat_5_4/kp54_compat.h`（僅 `fallthrough` +
`copy_*_kernel_nofault` 兩項，含版本上限 `#error` 防誤用）。
**不加任何 `-DCONFIG_*`**。另含上述三個未 export 符號的處理、
`kpm/module.c` 的 `PTE_GP` 守衛修正（5.4 有 `PTE_PXN` 無 `PTE_GP`，
上游守衛寫錯會編譯失敗；bit 50 清除在無 BTI 內核無害）、
accctl 的 `find_task_by_vpid` 替代。

### 0002-kp54-supercall-semantics.patch

語義修正，4 檔，與 kernel 版本無關，源自 OPPO 0001 真機經驗：
`kpscauth.h` 允許 su uid 呼叫 `SUPERCALL_AP_LOAD_PACKAGE_CONFIG`；
`dispatch.c` 補該 case → `kp_su_load_config()`；`sucompat.c` reload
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

## 5.4 專屬推導 audit（不是 KP49 改名）

OPPO 4.9 只提供做法/紀律（釘版、numbered patch、語義教訓）；每個改動
都指回替代 tree 的具體證據。殘留檢查：patch 後原始碼無 `KP49`/`kp49`
識別字、無 6 參 syscall handler、無 `addr_limit` 假設、無直寫 sid、
無 forced defines。

| 項目 | 4.9 OPPO 做法 | 5.10+ 上游假設 | 替代 tree 5.4.86 實際（tree 證據） | 本移植處理 |
|---|---|---|---|---|
| syscall ABI | 表項 6 參，局部 regs 拷貝 | pt_regs wrapper | pt_regs wrapper（4.17+）；`arch/arm64/Kconfig` select `ARCH_HAS_SYSCALL_WRAPPER` | 用上游 pt_regs handler，不搬 6 參 |
| `kallsyms_lookup_name` | 4.9 有 export，直連 | GKI 有 export，直連 | **替代 tree 未 export**（`kernel/kallsyms.c` 無 EXPORT） | kprobe-by-name 恢復（`register_kprobe` EXPORT_SYMBOL_GPL，`CONFIG_KPROBES=y`） |
| `copy_to_kernel_nofault` | 4.9 名 `probe_kernel_write`，宏映射 | 5.8+ 新名 | 替代 tree 無新名宣告；`probe_kernel_write` EXPORT_SYMBOL_GPL（`mm/maccess.c`） | 宏映射到 `probe_kernel_write`（語義相同：nofault 寫 kernel 記憶體） |
| `fallthrough` | 4.9 無，空定義 | 5.9+ 宏 | **替代 tree 已 backport**（`compiler_attributes.h:200` 定義） | guard 保留但為 no-op，僅防 vanilla 5.4 |
| dcache flush | `__flush_dcache_area` 未 export，繞 init_mm 直寫 | `dcache_clean_inval_poc`（android13-5.10 backport） | 替代 tree：`__flush_dcache_area` 有宣告未 export；`__flush_icache_range` EXPORT_SYMBOL（`arch/arm64/mm/flush.c:79`） | flush 走 `__flush_icache_range`；init_mm 頁表走法保留 |
| fixmap | `__set_fixmap` 未 export，繞開 | 直呼 `set_fixmap_offset` | 替代 tree：`__set_fixmap` 未 export | kallsyms 解析 `__set_fixmap`（偏好 `.cfi_jt`）後呼叫 |
| `find_get_task_by_vpid` | 未 export，自製 find_vpid+pid_task | 直接用 | 替代 tree：函式存在未 export；`find_task_by_vpid` EXPORT_SYMBOL_GPL（`kernel/pid.c:357`） | find_task_by_vpid + get_task_struct（RCU 下），refcount 語義相同 |
| `PTE_GP` | 宏定義 0 | 5.5+ 有 PTE_GP | 替代 tree：有 `PTE_PXN`（bit53）無 `PTE_GP` | 獨立守衛定義 bit50（無 BTI 清除無害） |
| SELinux cred | 直寫 sid（cred->security+4） | lbs_cred 偏移 | 替代 tree：LSM blob sharing，`selinux_blob_sizes.lbs_cred`（`objsec.h:154`） | 用上游 lbs_cred 路徑；只搬「轉域軟失敗」語義 |
| `kernel_read` | 值傳 pos 簽名，適配宏 | `loff_t*` 簽名 | 替代 tree：`loff_t*` 簽名，EXPORT_SYMBOL_NS(ANDROID_GKI_VFS_EXPORT_ONLY)（`fs/read_write.c:444`） | 不搬宏；0001 補 MODULE_IMPORT_NS |
| struct module 布局 | forced defines 補齊 + fixmod | DDK 樹 config 一致 | QGKI 合併 config 決定（裝置 config 未知，屬未驗證項） | 無 forced defines，布局由合併 config 的 autoconf.h 決定 |
| CFI/LTO/SCS | 4.9 無 CFI | GKI CFI jump table | QGKI 合併 config：CFI_CLANG=y、LTO_CLANG=y、SHADOW_CALL_STACK=y、ARM64_PTR_AUTH=y（gki_defconfig） | 替代 tree + 合併 config 建置（HUAWEI 原廠 config 未知，clang 已知 r383902b）；間接呼叫解析偏好 `.cfi_jt`，bootstrap 呼叫標 no_sanitize(cfi) |
| execve argv | 0002 兩路徑（6 參入口、addr_limit 順序敏感） | 單路徑截斷、覆寫用戶緩衝、寫用戶棧 | pt_regs 真實、commit_creds 不切 addr_limit（順序不敏感但保留先寫後提權）、短緩衝溢位與版本無關 | 0002 語義 + pt_regs 實作；只寫 8 字節指標槽 |

## 建置與驗證紀錄（HUAWEI P50 Pro）

本地建置（2026-12-18，clang r383902b1，JOBS=2，完整物件集含 kpm）：

| 項目 | 值 |
|---|---|
| kernelrelease | `5.4.86-qgki-g25655b54fb05-dirty`（含 `-dirty`，完整相等） |
| vermagic | `5.4.86-qgki-g25655b54fb05-dirty SMP preempt mod_unload modversions aarch64` |
| 檔案 | `../../5.4.86-qgki-g25655b54fb05-dirty/bin/huawei-p50-pro-5.4.86-qgki-kernelpatch.ko` 2,154,872 B |
| SHA256 | `3bef5f91b1c20cfc4d5659ef79633404cd9be2f7f7841dbeff841fb9985b61a5` |
| Module.symvers | 12,598 符號（替代 tree + QGKI 合併 config 重建，未驗證） |
| module_layout CRC | `0x9b28d0d7`（genksyms 值，未經 HUAWEI 裝置證據證明） |
| __versions | 65 筆 |
| undefined symbols | 64 個，全部在重建 Module.symvers 內；`__cfi_check` 有定義，`.cfi_jt` 符號 38 個 |

未驗證：HUAWEI 原廠 source 未公開、無裝置 config dump，CRC 是否與
真實 HUAWEI kernel 一致未知，實機載入未測。取得 `/proc/config.gz`、
原廠模組或 boot.img 後，須以其 config/`__kcrctab` 校正本紀錄；
insmod 失敗時 dmesg 先看 unknown symbol / symbol version / CFI。
