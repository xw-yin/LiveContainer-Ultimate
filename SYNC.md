# 上游追踪与同步方式

本仓是 123huaiyy/LiveContainer-Ultimate 的 fork，叠加 xw-yin 的优化
（LC 侧直接改 `LiveContainer/` 子树，SideStore 侧以补丁形式放在
`SideStorePatches/`）。原项目 xw-yin/LiveContainer、xw-yin/SideStore、
xw-yin/minimuxer、xw-yin/SideSign 只读，不在本仓的同步链上被修改。

## 各上游的 pin

| 组件 | 上游 | 当前 pin | 更新方式 |
|---|---|---|---|
| LiveContainer | khanhduytran0/LiveContainer main | 3.8.15 `5e25b290`（子树基线） | 手动把上游新提交合进 `LiveContainer/` 子树，冲突集中在 SideStoreHooks.m、LCUtils.m、LCAppListView、LCSettingsView、pbxproj、Localizable.xcstrings |
| SideStore | LiveContainer/SideStore（社区） | `6c257acf15ef` | 改 `SideStorePatches/apply_sidestore_patches.sh` 的 SIDESTORE_COMMIT，逐个补丁 `git apply --check` 重放；缓存 key 含 SideStorePatches 哈希自动失效 |
| SideSign | 社区子模块 pin | `752d1ef6` + 全量补丁到 xw-yin `030e7de` 等价树 | 子模块 pin 变化时重新导出 diff |
| minimuxer | 社区子模块 pin | `f7799c48` + dualstack 补丁 + xw-yin 24 笔全量补丁（到 `d8965473` 等价） | 同上；24 笔补丁最大，pin bump 时整体重放 |
| StikDebug | StikDebug/StikDebug release | 3.3.0 IPA，SHA-256 pin 在 workflow | 换版本时更新 URL、缓存 key 与哈希 |
| StikJIT | 内置 StikJITHeadless | 2.0.1 | 跟随 Ultimate 上游 |
| ThemeMod | 123huaiyy/LCAnimeTheme、LCModHub release | v1.4.3 / v1.6.3，SHA-256 pin | 同 StikDebug |
| DDI | doronz88/DeveloperDiskImage | commit `a9ae4c1c` pin（workflow BASE） | 改 commit + 缓存 key |
| dylibify / OpenSSL / Unicorn | 各 release | 版本 pin + SHA-256（workflow 校验 step） | 同上 |

## Ultimate 上游更新

123huaiyy/LiveContainer-Ultimate 的后续更新只选择性 cherry-pick，
不整仓合并（本仓已有 xw-yin 优化层）。cherry-pick 前先看它改了
SideStorePatches、workflow 还是 LiveContainer 子树，与本地改动
重叠处人工合并，防静默丢功能（尤其 SideStoreHooks.m / LCUtils.m）。

## 阶段 3：BG 自动刷新 + 快捷指令免登录

宿主侧在 `LiveContainer/SideStoreSupport/AutomaticRefreshBridge.swift`
注册 `com.SideStore.SideStore.automatic-refresh`（Info.plist
`BGTaskSchedulerPermittedIdentifiers` 含此标识，与 Ultimate 自有的
`com.kdt.livecontainer.pairing` / `bgtask.*` 并存），触发时经现有
refresh XPC 通道转交 guest 的 `SideStoreRefreshService`
（`performAutomaticRefreshWithServer:`，SideStore 补丁内）。
手动/快捷指令刷新仍走 Ultimate 的 `performRefreshForReal` →
RefreshAllAppsIntent 路由，未搬 SideStoreClient 整套。
keychain 登录共享补丁（6dd5d0a2）在同一 stage3 补丁内。

## 批一：付费证书（企业签名 + 配对本机）

`SideStorePatches/sidestore-batch1-paid-certificate.patch`（apply 顺序在
stage3 之后）：企业签名全套（355c4c27 + 93636828/adc693db/9e43f254
修复链；6d38344e 在社区基座上无事可做，基座已逐个装描述文件）、
Pair This Device（57e39e04/bfd5a197/a660193d/81010d42/02a91353）、
我的应用签名方式横幅、证书持久化（492931d5：去掉 keychain
synchronizable 绕 4KB 上限，stage3 的 access group 共享保留）、
证书撤销崩溃修复（d21f4046）、SignableCertificates/ProfileManagement
增量与 87d384d3 导入即入库。适配点：设置高级区 12/13 行替换
storyboard 里已死的 Prompt AppExtns cell；PipelineHandler 保留基座
AppID 复选框弹窗（wildcard 默认不追加 Team ID）；原库无关改动
（UI 改版、指纹兜底、刷新历史等）未带入。宿主 Info.plist 已含
`_remotepairing-pairable-host._tcp`，配对权限检测无需另加。

## 构建

push main（忽略 docs/md/loopback-overrides）或手动 workflow_dispatch，
runner `xcode-27` + Xcode 27.2。排队可能较久（实测 5–15 分钟），
不要因排队取消重跑。第三方二进制在 Archive 前有 SHA-256 校验 step，
缓存命中也无条件执行。
