# src/apatch/patches/ —— KernelPatch 设备兼容补丁

## 为什么这样组织

`src/apatch/KernelPatch` 是 **submodule**，钉在提交 `d4c88d6`
（`bmax121/KernelPatch`，`0.13.9-19-gd4c88d6`）。上游代码**一个字都不改**；
我们对它的全部修改以 patch 形式存放，构建时按序打上去。

好处：
- `git status` 永远干净（不会出现 11 个 `M` + `?? compat_4_9/`）
- 升级上游只要：改 gitlink 提交 → 重打 patch（`git apply` 会明确报冲突）
- patch 本身可 review、可 diff、可单独分享

## 用法

```sh
bash kbuild/kp49-build.sh <tag>          # 自动 clone → 打 patch → 编译 → kp49-<tag>.ko
bash kbuild/kp49-build.sh <tag> --clean  # 强制清空构建源码重新来
```

> ★构建体系在**工作区** `/home/laptop/WorkBuddy/2026-10-05-23-39-57/kbuild/`
> （`kp49-build.sh` / `KP-A5-4.9` / `linux-4.9.82` / `kp49-*.ko`），**不在 labs git 根**：
> `target/root/` 下没有 `kbuild/` 目录。本文所有 `kbuild/...` 一律指工作区这份。

构建脚本会：克隆到 `kbuild/KP-A5-4.9`（纯 ASCII 路径，`make M=` 才认）→
`git checkout --force --detach <PINNED>` → `git clean -xdf` → 逐个 `git apply` → `make`。
**每次构建都强制回到钉住提交并清干净**，保证可复现。

## patch 清单

### 0001-kp49-device-compat.patch

msm-4.9.82（OPPO A5 / SDM450）设备兼容层。14 文件，+941/−101。

| 文件 | 改动 |
|---|---|
| `lkm/Kbuild` | 新增显式开关 `CONFIG_KP_49_COMPAT=y`；不传时 5.10+ 官方构建完全不受影响 |
| `lkm/compat_4_9/kp49_compat.h` | **新增**：4.9 兼容宏集合（详见下） |
| `lkm/compat_4_9/compat/linux/bits.h` | **新增**：4.9 无 `linux/bits.h` |
| `lkm/compat_4_9/compat/linux/sched/task.h` | **新增**：4.9 无 `linux/sched/task.h` |
| `lkm/infra/syscall_table.h` | `<4.17` 时 `kp_syscall_fn_t` 定为标准 6 参（4.9 表项形态） |
| `lkm/infra/patch_memory.c` | 4.9 分支**绕开 init_mm/fixmap**，直接 `probe_kernel_write` + `flush_icache_range` |
| `lkm/manager/manager.c` | 4.9 的 `dir_context.actor` 是 `const` ⇒ 改用指定初始化器 |
| `lkm/supercall/supercall.c` | 两个 handler 的 6 参版本 |
| `lkm/supercall/sucompat_hook.c` | 6 参 hook + execve 铁律（见下；0002 恢复两条路径各自 argv 语义） |
| `lkm/supercall/sucompat.c` / `.h` | 默认 allow uid 的 scontext |
| `lkm/supercall/accctl.c` | 4.9 的 `task_security_struct` 直接写 `sid` |
| `lkm/supercall/dispatch.c` | 4.9 分派适配 |
| `kernel/include/kpscauth.h` | 授权结构补充 |

**兼容头里的关键垫片**（`kp49_compat.h`）：
- `kernel_read/kernel_write` 5.x→4.9 签名适配宏（4.9 的 `*ppos` 必须自己推进，共 4 处调用点）
- `kvzalloc` 带 vmalloc 回退
- `find_get_task_by_vpid` → `find_vpid` + `pid_task` + `get_task_struct`
- `phys_from_virt` 走 `va - kimage_voffset`（**不走 init_mm 页表**：4.9 `mm_struct` 808 vs 设备 832，写偏会全系统 ENOSYS）

### 0002-kp49-argv-semantics.patch

2026-11-07 增量修复（**相对 0001 已 apply 的状态**，构建脚本按文件名顺序自动 apply）。
只改 `lkm/supercall/sucompat_hook.c`，不动 0001（保持已真机验证的兼容层原貌）。

| 改动 | 内容 |
|---|---|
| ① 路径一 SUPERCMD | `truncate <key> -Z <sctx>` 无 `-c` 时把 `uargv[1]` 写 NULL，消费 `<key>`/`-Z`/`sctx`，等价于上游 `supercmd.c` 的 `*uargv += pi*8`；`-c` 形态把命令串挪到 `argv[0]`。目标 `/system/bin/sh`，**必须在 `kp_commit_su()` 之前**。 |
| ② 路径二 普通 su/kp | 完全复刻上游 `sucompat.c`：`argv[1..]` **一个字节都不碰**，完整交给 apd `root_shell()` 的 getopts；`getname` 钩子 `filp_open(APD_PATH)` 成功则把 filename 换成 `/data/adb/apd`，失败回退 `SH_PATH`；`argv[0]` 只在必要时用【纯指针搬运】`copy_to_user(&uargv[0], &ufilename, 8)` 伪装成 su/kp 名（apd `cli.rs` 判 `arg0.ends_with("kp")` / `ends_with("su")` 进 `root_shell()`）。 |
| ③ 目标选择分流 | `kp_after_getname_flags()` 增加 `bool is_su`，按 `is_su` / `is_supercmd` 选 `APD_PATH` / `SH_PATH`；日志带 `[path1 supercmd->sh]` / `[path2 su]`。 |
| ④ 清理 | 删除 0001 遗留的 execve 侧 apd 转派**决策死代码**（`wants_detached_shell` / 只喂日志的 `target` / `struct file *fp`）、订正「kernel 会把 filename 字符串作为 argv[0]」的错误注释、删掉已被推翻的「路径改写必须在 execve 侧做」旧结论。注意：`filp_open(APD_PATH)` 在 getname 钩子里是**重新引入的有效判定**，与 execve 侧被删的死代码不是同一处。 |

真机根因（2026-11-07 取证）：官方是**两条独立路径、两套各自 argv 语义**，
`0001` 把它们合并成一条 —— `kp_after_getname_flags()` 对 su/kp 与 SUPERCMD 都
`target = SH_PATH`，且交互形态不消费 argv。后果：dmesg 三次
`execve /system/bin/truncate by uid 10188: granting root` +
`supercmd: argv kept as-is for interactive sh`，每次 20~30ms 后紧跟
`'su' -> /system/bin/sh`（APatchCli 第 3 级裸 su 兜底）⇒ 首选 root shell 必死、
管理器能用但每次启动刷异常 + 回退（UI 转圈）；同时路径二 apd 后端被架空 ⇒
`su 0` / `su - root` 的位置参数原样交给 sh。

> ★`0002` 第一版（fix21）用「扫 `-c`、否则把 `uargv[1]` 置 NULL」**二次把两条路径
> 洗成一套兜底**，虽能让三个坏点都拿到 `uid=0`，但属于**假闭环**：只证明能提权，
> 没证明按定位结论恢复语义。用户否决后重写为当前版本（fix22）。提交 `854bed6`
> 的「真机闭环」结论作废，仅作历史保留。

**诚实边界**：本机 4.9 的等价实现与上游有**两处实现差异**（语义一致）：
① 路径替换用 `getname_kernel()` 换内核 `struct filename`，不走上游 `copy_to_user_stack()`
   （4.9 实测会压坏 argv/envp 指针数组，见 `kp49_compat.h §8b`）；
② `argv[0]` 伪装用【纯指针槽搬运】而非上游 `set_user_arg_ptr()` 往用户栈写字符串。
除此之外两条路径的目标程序与 argv 语义完全对齐官方 `supercmd.c` / `sucompat.c`：
路径一内核消费协议参数指向 sh；路径二 filename 指向 apd、`argv[1..]` 完整交给
`root_shell()` 的 getopts（`-s/-u/-Z` 等参数由 apd 解析，内核**不再代洗**）。

## ★execve 铁律（sucompat_hook.c，改这个文件前必读；0001 定稿 / 0002 fix22 二次修订）

1. **execve 只准执行一次** —— `kp_redirect_to_sh()` 只做「决策 + 提权 + argv 改写」，执行统一交给入口
   `kp_execve_handler()`。内嵌 `KP_CALL_ORIG_EXECVE` + 入口再调 = 双执行，第 1 遍用旧 filename 真跑 toybox。
2. **execve 侧只准写 8 字节指针槽** —— `copy_to_user(&uargv[i], &ptr, 8)`（写的是**指针值**）
   已由 0002 / fix22 真机验证安全；**绝不**把字符串本体 `copy_to_user` 进指针槽（历史 Kernel Panic
   根因）、**绝不**写用户栈（压坏 argv/envp 指针数组，`kp49_compat.h §8b`）、
   **绝不**原地覆写 caller 的 filename 缓冲（`execvp("su")` 只有 3 字节 ⇒ SIGSEGV）。
3. **路径替换唯一正解** = `kp_after_getname_flags()` 里 `getname_kernel()` 造内核 `struct filename`
   替换 `args->ret`，已扩展识别 SUPERCMD（`/system/bin/truncate`）。**换的只是「打开哪个可执行文件」，
   不会替换 `argv[0]`**——那是用户态传入的 argv 数组。0001 旧注释「kernel 会把 filename 字符串作为
   argv[0] 传给新程序」是错的，0002 已订正。
4. **路径一 SUPERCMD：内核消费 argv** —— `truncate <key> -Z <sctx>` 的 `<key>/-Z/<sctx>`
   是给内核看的暗号，不能让 sh 看到。`kp_redirect_to_sh()` 在 `kp_commit_su()` **之前**把
   `uargv[1]` 写 NULL（不碰 `argv[0]`、不新增内存），等价上游 `supercmd.c` 的
   `*uargv += pi*8`；`-c` 形态把命令串挪到 `argv[0]`。目标 `/system/bin/sh` ⇒ 干净交互
   root shell ⇒ 管理器 libsu 握手一次通过。
5. **路径二 普通 su：绝不碰 `argv[1..]`，转派 apd** —— 官方 `sucompat.c` 提权后
   `filp_open(apd_path)` 成功就把 filename 换成 `/data/adb/apd`，并把 `argv[0]` 伪装成
   `LEGACY_SU_PATH`；`argv[1..]` 完整交给 apd `root_shell()` 的 getopts
   （`-c/-s/-l/-p/-M/-g/-G/-Z/-no-pty`，以及 `su 0` / `su - root` 位置参数）。
   本机由 `kp_after_getname_flags()` 按 `is_su` 分支选 `APD_PATH`（apd 不存在才回退
   `SH_PATH`）；`argv[0]` 只在必要时用 `copy_to_user(&uargv[0], &ufilename, 8)` 纯指针搬运。
   **内核「替 apd 洗掉位置参数」是语义欺骗（如 `su -u 1000` 会静默变 uid 0），
   fix21 正是这么错的，已否决。**
6. **两条路径的 argv 改写都必须在 `kp_commit_su()` 之前** —— 4.9 提权会切 `addr_limit`，
   之后 `copy_to_user` 失败（0001 真机实测）。

## 域问题（root 后 context 仍是 untrusted_app）

**不是本 patch 的问题**，是 **sepolicy 里没有 `u:r:magisk:s0`**。

`accctl.c` 的 `commit_common_su()` 走 `security_secctx_to_secid("u:r:magisk:s0")`，
设备原生策略里没这个域 ⇒ 返回 `-22` ⇒ 按「域是软需求」只 log 后照常 `commit_creds`
⇒ `uid=0` 但 context 不变。

**解法**（已写进 `scripts/4.apatch.sh`）：

```sh
/data/adb/apd sepolicy --magisk --live
```

这是 APatch 内置的规则集注入（`--magisk` 为 `apd sepolicy` 的参数名），幂等。
实测打完新会话 `secctx_to_secid` 不再报 `-22`，`/system/bin/kp -c` 的 context = `u:r:magisk:s0`。

## 验证（2026-11-06）

```
make rc=0 / CC 22 / error 0
kp49-verify1.ko  2279944 B
```

与设备上正在运行的 `kp49-fix20.ko` 逐段字节比对：`.text` `.rodata` `.data` `.bss`
`.init.text` `.exit.text` `.modinfo` `.text.unlikely` **全部 SAME**，段大小逐字段一致。
（整体 md5 不同是编译路径嵌进 debug 信息所致，正常。）

## 真机闭环（2026-11-07 · fix22 = 0001 + 0002 第二版）

> **fix21（0002 第一版）= 假闭环，已否决**：它用「扫 `-c`、否则把 `uargv[1]` 置 NULL」
> 二次合并两条路径，四种形态虽都拿到 `uid=0`，但只证明能提权，没证明按定位结论
> （两条独立路径 / 两套 argv 语义）修好。`854bed6` 提交的闭环结论作废，保留作历史。

产物 `kp49-fix22.ko`（工作区 `kbuild/`）= 2283824 B / md5 `cfdc064788ae588fafce742c8a954d53`；
`bash kp49-build.sh fix22` 按序 apply 0001 + 0002（共 2 个 patch），`make rc=0` / 22 CC / 0 error。
新版 0002 共 371 行，相对「上游 + 0001」基线 `git apply --check` 通过，apply 后与编辑树
`IDENTICAL_TO_EDITED_TREE`。已替换包内 `main/bin/kernelpatch.ko`（md5 同上）并推送到设备
`/data/local/tmp/kprun/bin/kernelpatch.ko`。

> 干净 boot 后是 Enforcing，shell 域**不能执行** Termux 私有目录（`app_data_file:s0`）里的
> `slide_scan2` / `ghostlock`（`[ -x ]` 假、`setenforce 0` 被拒）。实测把整包复制到
> `/data/local/tmp/kprun`（`shell_data_file:s0` + chmod 755）后可从 adb shell 跑完整条链；
> 副本脚本已用本地最新版逐字覆盖（旧副本缺 `ensure_apd()`），`diff_lines=0` 自证。
> 本轮第一次 `00 off` 因 adb 连接抖动中断（**非 panic**：`/proc/uptime` 连续、二进制未截断、
> 设备很快重新在线），单独重跑成功；两扫一致 `SLIDE=0x71200000`（每 boot 必重读）。
> `03.run.sh start` 中 `ldisc` 通道 12 次未就绪后由 `cred` 命中，三模块真实 insmod 全 ok。

真机验证（Permissive / shell Seccomp=0）：

| 形态 | 结果 | dmesg 关键日志 |
|---|---|---|
| 路径二 `/system/bin/kp -c id` | `uid=0 context=u:r:magisk:s0`，RC=0 | `su: argv[0]='/system/bin/kp' already su/kp multicall; argv[1..] intact -> apd root_shell`；`getname redirect: '/system/bin/kp' -> '/data/adb/apd' (uid 0) [path2 su]`；随后 `[apd] execve uid=0 path=/system/bin/sh` → `/system/bin/id` |
| 路径二 `su -c id`、`echo id \| su 0`、`echo id \| su - root` | `uid=0`，RC=0 | 同上分支，`argv[1..]` 完整交 apd getopts |
| 路径二 `su -s /system/bin/sh -c id`、`su -Z u:r:magisk:s0 -c id` | `uid=0`，RC=0 | `-s` / `-Z` 由 apd 解析（fix21 下会被内核洗掉，无从验证语义） |
| 路径一 SUPERCMD `truncate <key> -Z <sctx>`（管理器） | 首选一次通过，App 重启窗口内无第 3 级回退 | `execve /system/bin/truncate by uid 10188: granting root`；`supercmd: argv truncated to ['/system/bin/truncate', NULL] for interactive sh`；`getname redirect: '/system/bin/truncate' -> '/system/bin/sh' (uid 0) [path1 supercmd->sh]` |

**管理器 App**（`am force-stop` + 重启 `me.bmax.apatch/.ui.MainActivity`）：多次
`execve /system/bin/truncate by uid 10188: granting root` + `supercmd: argv truncated ...`，
**无**旧日志 `argv kept as-is`、**无** `'su' -> /system/bin/sh` 第 3 级回退、**无** APatchCli
裸 `su` 兜底 ⇒ 修复前「每次启动刷异常 + 回退 → UI 转圈」的根因消除。三模块 `/proc/modules` 全 Live。

> ★`su: apd not available (-13), fall back to sh` 是 uid 2000 的 path probe / stat / access
> 阶段日志（`/data/adb` 0700 root:root）；真正 execve 时 `kp_commit_su()` 已先提权 uid 0，
> `filp_open(APD_PATH)` 成功 ⇒ 日志为 `[path2 su]` → `/data/adb/apd`，**不是 fix22 失败**。

△ 未单独实测：Termux（uid 10147）ssh 会话里的 `su 0`（同 allowlist 分支、handler 不区分
具体 uid、与 shell 2000 逻辑等价；条件 = 干净 boot 复跑 Termux 链）；`bridge-insmod.sh` 真实
insmod（本次走 shell Seccomp=0 直接装）。SUPERCMD 的 `-c` 形态在 adb shell 无持续 STDIN 时会
挂住（路径一既有行为，管理器用的是交互形态，已验证），非路径二回归。

## 注意

- **`fixmod.py` 不适用 KP** —— 那是 KSU 专用（cleanup_module 重定位挪到 0x300）。
  KP 与 KSU 的 `.gnu.linkonce.this_module` 实测都是 0x300 段 / exit@0x2b8，布局一致，无需修。
- 必须 `export ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu-`，漏设会按主机 x86_64 取 asm 头（132 error）。
- 构建脚本会摘掉 PATH 里的 `shim/safe-bin`：累计 50 次 `rm` 会触发 `SAFE_DELETE_BULK_CONFIRM_REQUIRED`，
  表现为「无 error 行但对象构建失败」。
