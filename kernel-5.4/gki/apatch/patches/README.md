# apatch/patches/ —— KernelPatch 5.4（Android GKI android12-5.4）相容補丁

> 本目錄的 0001–0005 **原樣複製自 Sony 5.4 target**
> （[`../../../sony/apatch/patches/`](../../../sony/apatch/patches/README.md)，
> 其逐項理由與來源分類見該 README 與其上游 Moto G34 patches
> README），未做任何 GKI 專屬修改：五個 patch 對 KernelPatch
> `d4c88d6` 乾淨套用並完成建置（見 variant README 建置紀錄），
> 無 apply/build 衝突需要調整。Cancelled 的 sucompat/SELinux
> supercall 變更未實作。
>
> Target 是 kernel/common `android12-5.4` head
> `250657e3e4fa0189d0ebf710093551ba4a1ea9c1`（5.4.302、KMI
> 5.4-android12-9），`gki_defconfig` only，
> kernelrelease `5.4.302-android12-9-g250657e3e4fa`，由
> [`../build.sh`](../build.sh) 建置。這是自建 GKI target，不是
> vendor QGKI 裝置：factory 裝置 GKI kernel 的 release string 帶
> `-<count>-g<hash>-ab<buildid>` 後綴，vermagic 不會相符；本 repo
> 的 QGKI 裝置（Moto/HONOR/Sony/HUAWEI/Xiaomi）也不適用。
> `android11-5.4` 是不同 KMI（`module_layout 0x1e5b7ab7`），
> 未來另開 target；無 `android13-5.4`。

## 沿用前對 GKI tree 的實查

上游 KernelPatch 釘 `d4c88d6`（0.13.9-19），LKM 原生支援 5.10+；
0001 是 5.4 編譯/連結相容，0002/0003 是與版本無關的
supercall/execve argv 語義修正，0004/0005 見 Sony/Moto patches
README。沿用前已對 kernel/common `250657e3` 實查關鍵假設：

| 假設（0001 依賴） | GKI android12-5.4 tree 實查 |
|---|---|
| `kallsyms_lookup_name` 未 export，須 kprobe-by-name 恢復 | `kernel/kallsyms.c` 無 EXPORT（僅 `sprint_symbol*` 為 EXPORT_SYMBOL_GPL）；`gki_defconfig` `CONFIG_KPROBES=y` |
| `find_get_task_by_vpid` 未 export，改 `find_task_by_vpid`+`get_task_struct` | `find_task_by_vpid` EXPORT_SYMBOL_GPL（`kernel/pid.c`）；`find_get_task_by_vpid` 無 EXPORT |
| `kernel_read` namespace | 與 QGKI vendor tree 不同：GKI common `fs/read_write.c` 是 plain `EXPORT_SYMBOL(kernel_read)`，無 `ANDROID_GKI_VFS_EXPORT_ONLY` namespace。0001 的額外 `MODULE_IMPORT_NS(ANDROID_GKI_VFS_EXPORT_ONLY)` 在此無對應 export namespace，屬無害多餘 import（loader 只要求 symbol 的 namespace 被 import，多 import 不拒絕）；build.sh 重建 symvers 時仍標記該 namespace 使 modpost 一致。CRC 不受 namespace 影響 |
| 5.4 有 `PTE_PXN` 無 `PTE_GP` | `arch/arm64/include/asm/pgtable-hwdef.h` 有 `PTE_PXN`（bit53），無 `PTE_GP` |
| `fallthrough` 已 backport，guard 為 no-op | `include/linux/compiler_attributes.h` 有定義 |
| GKI config 開 CFI/LTO/SCS/MODVERSIONS | `gki_defconfig`：`CFI_CLANG=y`、`LTO_CLANG=y`（Full LTO，`THINLTO` off）、`SHADOW_CALL_STACK=y`、`MODVERSIONS=y`、`PREEMPT=y`、`MODULE_UNLOAD=y`、`KPROBES=y`，無 `LOCALVERSION` 行、無 `MODULE_SIG` |

## KMI trimming 注意

GKI 建置預設 `TRIM_NONLISTED_KMI=1`（`build.config.gki.aarch64`），
真實 GKI kernel 只 export `android/abi_gki_aarch64*` 清單內的
symbol。本 target 的 build.sh 比照其他 5.4 target，以全部 built-in
genksyms CRC 重建 `Module.symvers`，因此連結成功不保證每個
undefined symbol 都在 KMI 清單內；build.sh 第 6 步會列出不在
abi 清單 union 內的 undefined symbol，該類 symbol 在真實 trimmed
GKI kernel 上載入會失敗。實測結果見 variant README 與
[`devices/gki-5.4/`](../../../../devices/gki-5.4/README.md)。
