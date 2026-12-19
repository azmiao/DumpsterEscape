# DumpsterEscape

《浣熊模拟器 / Dumpster Gang》Steam Windows 版 UE4SS v4.0.0 房主插件。任务完成、原版开放撤离后，当前参赛玩家中默认 **75%** 进洞即可触发全队胜利。向上取整：2 人需 2 人，4 人需 3 人，8 人需 6 人，10 人需 8 人。

## 安装

退出游戏，把 `Mods/DumpsterEscape` 复制到房主的 UE4SS `Mods` 目录，在现有 `mods.txt` 增加 `DumpsterEscape : 1`。修改 `scripts/config.lua` 的 `RequiredPercent`（1–100 的整数）后重启。两人局希望一人即可撤离时设为 `50`。无需安装其他插件。

房主每 250 毫秒按当前参赛人数重新计算，含房主，不含非活跃玩家和纯观战者。只有原版标记为已撤离的玩家计入分子。大厅、单机和撤离尚未开放时不介入。不修改任务或个人撤离记录，未进洞玩家的个人奖励、成就和客户端提示以原版为准。

## 验证

仓库根目录运行 `lua tests/escape.lua`（Lua 5.4）。按 Steam 构建 `27392458` 蓝图开发，尚未实机验证多人结算。四人局完成任务后，让两人进洞，确认仍在等待；第三人进洞后检查房主 `UE4SS.log` 的 `ESCAPE_PROGRESS` 和 `ESCAPE_WIN`，核对所有客户端结算、未进洞玩家奖励及下一局。
