# Valhalla Combat Reborn 1.0.2 — 按键处决修复

两处改动，只针对"按一次执行键不能立刻播出处决动画"。

## 1. src/bin/Utils.cpp — `Utils::Actor::canExecute`

原来要求玩家同时满足：不跳跃、KnockState 为 Normal、不在游泳、武器出鞘、不在硬直、不在闪避。
其中 `isStaggering` / `isDodging` / `KnockState` 都是瞬时状态，按键恰好落在那几帧里就被静默拒绝。

改成只保留 `state->IsWeaponDrawn()`：能不能播交给动画层判断，不再由这里提前否决。

## 2. src/bin/executionHandler.cpp — `queueExecutionIdle`

原来每次按键只 `AddTask` 一次，`playPairedIdle` 返回 false 就丢弃，没有任何重试，也不打日志。

改成：按键当帧立即尝试一次，之后每帧（33 ms）重试，最多 8 次（约 230 ms），成功即停；
目标还在受击/硬直反应里时跳过当次，等反应结束的那一帧接着播。

## 构建

仓库根目录已带 `/.github/workflows/build.yml`：

- windows-2022 + MSVC x64 + Ninja
- vcpkg 固定在 `vcpkg.json` 的 baseline `9bdf622306cc71f2e605154578976af66c59af43`
- CommonLibSSE-NG 固定在 `b93280e832f263dbef44e44cbe2936622a02f91a`
- 产物 `ValhallaCombat-exec-fix.zip`，内部结构 `SKSE/Plugins/ValhallaCombat.dll` + `SKSE/Plugins/ValhallaCombat/`，可直接丢进 MO2

推送到你自己的 fork，Actions 里跑 `build` 即可。

## 注意

- 轻击命中处决（`bAutoExecution`）保持关闭，那条路径就是会让敌人无敌的已知 bug。
- `bExecutionLimit` / `fExecutionHealthThreshold` 是另一回事：开着就要求目标血量低于阈值才能处决，与按键灵敏度无关。
