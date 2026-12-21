# apatch/patches/ —— KernelPatch 5.4（Sony Xperia qgki）裝置相容補丁

> 本目錄的 0001–0003 複製自 Moto G34 fogos 5.4 patch set（其逐項
> 理由與來源分類見
> [`../../../moto/g34/apatch/patches/README.md`](../../../moto/g34/apatch/patches/README.md)），
> 兩隻 Sony target 共用同一套 patch、同一支
> [`../build.sh`](../build.sh)（`TARGET` 參數化）：
>
> - Xperia 5 III (SOG05, pdx214, SM8350 lahaina)
> `5.4.210-qgki-g55a0c74ba38a`
> - Xperia 10 V (SO-52D, pdx235, SM6375 holi)
> `5.4.295-qgki-g1da550e1d37c`
>
> 裝置 kernel commit `55a0c74ba38a` / `1da550e1d37c` 不在任何可定位
> 的公開 tree（向 `sonyxperiadev/kernel` fetch 失敗），也無裝置
> config dump；替代 tree 與 QGKI 合併 config 見各 variant README，
> CRC 與實機載入皆未驗證。

## 為什麼沿用 Moto 5.4 patch set

上游 KernelPatch 釘 `d4c88d6`（0.13.9-19），LKM 原生支援 5.10+；
0001 是 5.4 vendor tree 的編譯/連結相容（`CONFIG_KP_54_COMPAT`
開關、gnu11、`copy_to_kernel_nofault` 宏、未 export 符號處理、
`PTE_GP` 守衛修正、`ANDROID_GKI_VFS_EXPORT_ONLY` namespace），
0002/0003 是與版本無關的 supercall/execve argv 語義修正。
沿用前已對 Sony 替代 tree 實查關鍵假設：

| 假設（0001 依賴） | Sony 5.4.210 tree 實查（sonyxperiadev/kernel `aosp/LA.UM.9.16.r1`） |
|---|---|
| `kallsyms_lookup_name` 未 export，須 kprobe-by-name 恢復 | `kernel/kallsyms.c` 無 EXPORT；`register_kprobe`/`unregister_kprobe` 為 EXPORT_SYMBOL_GPL（`kernel/kprobes.c`），QGKI 合併 config `CONFIG_KPROBES=y` |
| `find_get_task_by_vpid` 未 export，改 `find_task_by_vpid`+`get_task_struct` | `find_task_by_vpid` EXPORT_SYMBOL_GPL（`kernel/pid.c`）；`find_get_task_by_vpid` 無 EXPORT |
| `kernel_read` 在 `ANDROID_GKI_VFS_EXPORT_ONLY` namespace | `fs/read_write.c`：`EXPORT_SYMBOL_NS(kernel_read, ANDROID_GKI_VFS_EXPORT_ONLY)` |
| 5.4 有 `PTE_PXN` 無 `PTE_GP` | `arch/arm64/include/asm/pgtable-hwdef.h` 有 `PTE_PXN`（bit53），無 `PTE_GP` |
| `fallthrough` 已 backport，guard 為 no-op | `include/linux/compiler_attributes.h` 有定義 |
| QGKI config 開 CFI/LTO/SCS/MODVERSIONS | `gki_defconfig`+`lahaina_GKI.config`+`lahaina_QGKI.config` 合併後 `CFI_CLANG=y`、`LTO_CLANG=y`、`SHADOW_CALL_STACK=y`、`MODVERSIONS=y`、`PREEMPT=y`、`MODULE_UNLOAD=y` |

Xperia 10 V 的 5.4.295 holi 替代 tree 同屬 5.4 Android vendor
lineage，同一套假設於其建置時以編譯與 modpost 結果核對（見
variant README 建置紀錄）；若出現 Sony 專屬差異，另加 0004+
patch 並在此記錄，不改 0001–0003 的共用語義。

## 與 Moto/HONOR 的差異

- 無 forced defines、無 SELinux 直寫 sid、kpm 物件完整保留，
理由同 Moto patches README 的表。
- lahaina QGKI fragment 開 `CONFIG_UAPI_HEADER_TEST=y`，其 host
hdrtest 在現代 glibc 上因 `sockaddr_storage` 重定義失敗；
build.sh 關閉它（不影響 module ABI / struct module 布局，
Moto/HONOR QGKI config 本來就關），有效 config 有記錄。
- 5.4.210 較 Moto/HONOR 的 5.4.274 舊，0001 的 5.4 假設逐項
以上表實查為準，不以版號相近推定。
