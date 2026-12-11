# Qt6 构建交接文档

日期:2026-12-11(第四版,脚本统一化定稿,**交叉验证通过**)
涉及仓库:`/home/zpcoding/job/src/other/CCXXKits`
构建工作区:`/home/zpcoding/job/src/ThirdParty`(日志 `build.log`)

## 〇、当前状态速览

| 项 | 状态 |
|---|---|
| 本地 x86_64 Qt 6.8.5 | ✅ 构建安装成功 |
| 交叉 aarch64 Qt 6.8.5(gcc11 工具链) | ✅ **构建安装成功(2026-12-10 16:04 全程通过)** |
| CCXXKits 全量批量构建(gcc11 前缀) | ✅ KIT_LIST 全部完成,0 错误(132MB 日志) |
| 本地 x86_64-gcc11libc227 全量构建 | ✅ 2026-12-10 17:31 跑完,0 错误(native 前缀同步升级到 gcc11) |
| freetype 2.13.3 | ✅ 各前缀均已安装(`libfreetype.so.6.20.2`) |
| `src/qt6/build.sh` | ✅ 单一调用+保留 QT_HOST_PATH,**2026-12-11 09:11 交叉全量重建验证通过,0 错误**(见第八节) |
| 遗留问题 | ⚠️ qt6 增量检查失效(见第五节) |

## 一、任务背景

修复 `src/qt6/build.sh`,使 Qt 6.8.5 能在 CCXXKits 批量构建体系下完成
本地(x86_64)与交叉(aarch64)构建。
原则:**只允许关闭 opengl 与 wayland(xwayland)**,其余选项尽量保留默认;
修改任何脚本前必须用时间戳扩展名备份(如 `build.sh.1796875826`)。

## 二、最终生效的配置选项(当前为单一配置,不区分本地/交叉)

> 注:2026-12-10 傍晚改造后已无分支;`-DQT_HOST_PATH` 已按要求移除(历史用法见第八节)。

```
-DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER / LIBRARY=ONLY / INCLUDE=ONLY / PACKAGE=ONLY
-DCMAKE_C_FLAGS="-fPIC" -DCMAKE_CXX_FLAGS="-fPIC"
-DINPUT_opengl=no  -DFEATURE_opengl=OFF          # 目标①:禁 OpenGL
-DFEATURE_wayland=OFF  -DBUILD_qtwayland=OFF     # 目标②:禁 Wayland
-DFEATURE_quick3d_assimp=OFF
-DBUILD_qtwebengine=OFF  -DBUILD_qtwebview=OFF   # 依赖太重,受限环境下不可行
-DQT_BUILD_EXAMPLES=OFF  -DQT_BUILD_TESTS=OFF
-DCMAKE_EXE_LINKER_FLAGS="-L${C2X2K_TARGET_PREFIX}/lib -L${C2X2K_TARGET_PREFIX}/lib${C2X2K_TARGET_BITWIDE} -Wl,-rpath-link,${C2X2K_TARGET_PREFIX}/lib -Wl,-rpath-link,${C2X2K_TARGET_PREFIX}/lib${C2X2K_TARGET_BITWIDE}"
-DQT_QMAKE_DEVICE_OPTIONS=CROSS_COMPILE=${C2X2K_TARGET_COMPILER_PREFIX}
```

另有(L114,用户手工加入):交叉时把宿主 Qt6 运行库加入 `LD_LIBRARY_PATH`,
供 qmake6/moc/qt-cmake 等宿主工具运行。

## 三、踩坑与修复全记录(按时间序)

### 1. configure 失败:`WrapQuick3DAssimp` target not found
- 根因:`-DINPUT_quick3d_assimp=no` 只关私有子特性,不关模块本身;
  且 `CMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY` 下宿主 assimp 5.2 找不到。
- 修复:`-DFEATURE_quick3d_assimp=OFF`(直接 cmake 调用时 **FEATURE_\* 才可靠,INPUT_\* 大多无效**)。

### 2. `The OpenGL functionality tests failed!`
- 根因:`qtbase/src/gui/configure.cmake:1406` 在所有 GL 变体关闭且 `INPUT_opengl != no` 时报错。
- 修复:`-DINPUT_opengl=no`(文档化豁免,唯一必须用 INPUT_\* 的地方)配合 `-DFEATURE_opengl=OFF`。

### 3. FreeType `FT_LOAD_NO_SVG` 未声明(停在 36%)
- 根因:该宏需 FreeType ≥ 2.13.1,CCXXKits 的 freetype kit 原为 2.13.0。
- 修复:`src/freetype/build.sh` 的 `SRC_FILE` 升到 **2.13.3**(2.13 系列最终版,ABI 兼容);
  两个目标前缀均已清理旧产物重编(`libfreetype.so.6.20.2`)。

### 4. 交叉链接失败:`libicuuc.so.76 not found` + 大量 undefined reference(停在 21%)
- 根因:qtplugininfo 等**宿主工具**链接已安装的 libQt6Core.so 时,ld 无法按其 NEEDED
  soname 在工具链接搜索路径外找到依赖(ICU/z/pcre2/zstd)。
- 修复:`CMAKE_EXE_LINKER_FLAGS` 加 `-L${TARGET_PREFIX}/lib -Wl,-rpath-link,...`(见第二节)。
  **此修复与编译器版本无关,gcc9/gcc11 下都需要,已保留在当前 build.sh 中。**

### 5. libwebp `vld1q_u8_x4` 重定义(gcc9 交叉,停在 39%,QWebpPlugin)
- 根因:内置 libwebp `neon.h` 在 `__GNUC__ <= 9` 时自带 `vld1q_u8_x4` 兜底定义,
  而 `aarch64-gcc9libc230` 工具链的 `arm_neon.h`(L18122)也定义了它 → 冲突。
- 曾做过 sed 补丁方案(build.sh 内嵌 + 构建树直改),**后已全部回滚**。
- **最终解法:切换 GCC 11 工具链**。`x-tools/aarch64-gcc11libc230-linux-gnu`(GCC 11.4.0,
  crosstool-NG 1.26.0,glibc 同为 2.30,ABI 兼容)的 `arm_neon.h` 本就提供该函数,
  且 libwebp 守卫 `__GNUC__ <= 9` 不再触发,问题自然消失。

### 6. 工具链切换执行记录(2026-12-10)
- 回滚:`src/qt6/build.sh` 从 `build.sh.1796885349` 恢复(去掉 libwebp sed 块,保留第 4 项的 linker-flags 修复)。
- 交叉构建改用 `aarch64-gcc11libc230-linux-gnu` 工具链,目标前缀自动新建为
  `ThirdParty/aarch64-gcc11libc230-linux-gnu/`,全部 kit 全量重编。
- 结果:16:04 全量构建完成,日志中 0 个 CMake Error / make 错误。

## 四、验证要点

- `qt6/lib/libQt6Core.so.6.8.5` 等 527 个文件安装齐全;`qt6/bin/` 含
  designer/qmlscene/qtdiag/qtplugininfo 等工具。
- 目标前缀 `libexec/` 无 moc/rcc/uic 属**正常**:交叉安装走 `QT_HOST_PATH`,
  宿主工具来自 `${NATIVE_PREFIX}/qt6`。
- 运行时约定:产物无 RUNPATH,靠 `LD_LIBRARY_PATH` 指向 `${PREFIX}/lib`(ICU 76 等在那里)。
- opencv 的 `xfeatures2d/boostdesc`、`xfeatures2d/vgg` 附加模块因无外网下载失败,
  非致命,可忽略。

## 五、遗留问题(下一位接手人注意)

1. **⚠️ qt6 增量检查失效**:`src/qt6/build.sh` 以 `${C2X2K_TARGET_PREFIX}/qt6/bin/qmake`
   作为"已构建"标志,但 **Qt 6.8 cmake 路径根本不安装 qmake**(native 前缀同样没有),
   导致每次运行都会全量重编 qt6。建议把检查文件换成必然存在的
   `qt6/lib/libQt6Core.so`(一行改动,改前照例时间戳备份)。
2. 可选清理:x86_64 前缀残留的死文件 `lib/libfreetype.so.6.19.0`(2.13.0)。
3. `aarch64-gcc9libc230-linux-gnu` 旧前缀仍保留(含半成品与旧依赖),
   确认 gcc11 前缀验证无误后可归档删除,避免混淆。

## 六、备份文件清单(均为修改前原件)

```
src/qt6/build.sh.1796869196      # 最初原始版
src/qt6/build.sh.1796875826      # 配置项修复后(linker-flags 前)
src/qt6/build.sh.1796881177      # linker-flags 修复后(libwebp sed 前)
src/qt6/build.sh.1796885349      # libwebp sed 版(该版已废弃,曾从此版恢复)
src/qt6/build.sh.1796896665      # 双分支版(本地/交叉各一,交叉含 QT_HOST_PATH)
src/qt6/build.sh.1796921xxx      # 统一定稿版(含 QT_HOST_PATH,验证通过后修正注释前备份)
src/freetype/build.sh.1796871781 # freetype 2.13.0 版脚本
src/qt6/.build.sh.back           # 更早的手工备份
```

## 七、经验要点

- Qt 直接用 cmake 调用 configure 时,**INPUT_\* 大多无效,要用 FEATURE_\*/BUILD_\***;
  唯一例外是 OpenGL 豁免必须用 `-DINPUT_opengl=no`。
- `CMAKE_FIND_ROOT_PATH_MODE_*=ONLY` 下,宿主同名库(如 assimp)可能污染探测。
- FreeType `FT_LOAD_NO_SVG` ≥ 2.13.1;Qt 6.8.x 最低要求 2.13.1。
- 链接"已安装的 libQt6Core"的可执行工具时,必须 `-L` + `-Wl,-rpath-link` 指向依赖前缀 lib/。
- 内置第三方库(qtimageformats 的 libwebp 等)对编译器版本敏感;
  **优先升级工具链而不是打补丁**——gcc11 一次切换同时消除了多个版本敏感问题。
- 工具链命名 `<arch>-gcc<N>libc<ver>`:换 gcc 大版本时保持 libc 版本不变(libc230),
  即可与目标板 rootfs ABI 兼容;`libc235` 系列仅当目标板 glibc ≥ 2.35 才可用。
- 运行时产物无 RUNPATH,依赖 `LD_LIBRARY_PATH` 指向 `${PREFIX}/lib`。
- Qt 6.8 按编译器能力取最高 C++ 标准(`QtFlagHandlingHelpers.cmake:373`,最低 C++17);
  本构建树实测 `-std=gnu++17`;对外接口要求恒为 `cxx_std_17`。

## 八、qt6 脚本变更与验证记录(2026-12-10~11)

### 1. 脚本统一化改造(定稿:单一调用,保留 QT_HOST_PATH)

演进过程(两个阶段):

1. **2026-12-10 晚**:按用户要求改为单一 cmake 调用并**去掉** `-DQT_HOST_PATH`
   (该中间态未单独备份,已被下一步覆盖,无还原价值);
2. **2026-12-11 08:53(当前版,用户手改)**:在统一调用基础上
   **重新加回 `-DQT_HOST_PATH=${C2X2K_NATIVE_PREFIX}/qt6`**。

**当前定稿形态**(单份配置,不区分本地/交叉):

- 保留 `-DQT_HOST_PATH=${C2X2K_NATIVE_PREFIX}/qt6`(交叉必需,实证见第八节.2);
- 保留 `-DQT_QMAKE_DEVICE_OPTIONS=CROSS_COMPILE=${C2X2K_TARGET_COMPILER_PREFIX}`;
- 其余选项(FEATURE_*/INPUT_opengl/linker-flags 等)不变;
- 回滚锚点:`build.sh.1796896665`(双分支完整版)。

**已知小瑕疵(已修正)**:L116 注释曾残留"不再设置 QT_HOST_PATH"字样,
已于 2026-12-11 验证通过后更正为"含QT_HOST_PATH(交叉必需)"(改前已备份)。

**影响评估**:
- 本地 x86_64:QT_HOST_PATH 指向 native 自己的 qt6 安装——前缀首建时目录不存在会
  configure 失败;重建时自我引用(用旧安装当宿主,同版本下功能可用但语义不自洽);
- 交叉 aarch64:与 12-10 16:04 成功构建的配置等价,预期正常。

**验证运行(2026-12-11 08:55–09:11,状态:✅ 通过)**:

```bash
./build.sh -dTARGET_COMPILER_PREFIX=.../x-tools/aarch64-gcc11libc230-linux-gnu/bin/aarch64-gcc11libc230-linux-gnu- \
           -dBUILD_FLAGS=rebuild-qt6
```

结果(日志 50MB / 43.7 万行):

- 仅 qt6 kit 执行全量重建(其余 kit 增量检查通过被跳过);
- 流程完整:tar 解压 → configure(`Qt will be installed into .../aarch64-gcc11libc230-linux-gnu/qt6`)
  → 全量编译(5591 个 CXX 编译行)→ 100% → make install → SBOM 完成;
- **0 CMake Error / 0 make 错误**,全程约 16 分钟;
- 安装产物中 `Qt6Dependencies.cmake` 再次烙入宿主路径
  `x86_64-linux-gnu/qt6`(未传 NATIVE_PREFIX 时的默认值),与预期一致;
- 结论:**统一化脚本(含 QT_HOST_PATH)交叉构建完全可用,定稿**。

### 2. QT_HOST_PATH 有效性验证(实锤,留档)

曾有疑问"QT_HOST_PATH 是否真被使用",已用安装产物证实**确实被使用**:

- aarch64 前缀 `qt6/lib/cmake/Qt6/Qt6Dependencies.cmake` 第 13–14 行烙入了:
  ```cmake
  set(__qt_platform_initial_qt_host_path ".../ThirdParty/x86_64-linux-gnu/qt6")
  ```
  即 configure 时传入的宿主前缀,供下游构建经 qt-cmake/qt-configure-module
  解析宿主工具(moc/rcc/uic);
- 目标前缀 `qt6/libexec/` 无 moc/rcc/uic 二进制,属交叉安装的正常行为;
- 注意:CMakeCache 中 `QT_HOST_PATH:PATH=` 为空**不是**未使用的证据——那是
  17:10 之后本地(x86_64-gcc11libc227)运行覆盖的 cache(本地分支本就不传)。

### 3. 其他事实记录

- **build.log 会被新运行覆盖**:16:04 的 aarch64 交叉日志已被 17:10–17:31 的
  x86_64-gcc11libc227 本地全量构建日志覆盖。分析历史构建只能靠安装产物时间戳。
- **宿主前缀迁移状态**:native 已升级到 `x86_64-gcc11libc227-linux-gnu`(全 kit 装完),
  但 aarch64 qt6 安装里烙的宿主路径仍是旧的 `x86_64-linux-gnu/qt6`。
  若要以 gcc11 native 为宿主基准,需用新前缀作 QT_HOST_PATH 重编 aarch64 qt6
  (同版本 6.8.5 的旧宿主路径在功能上也可用,不强求)。
- **qt6 增量检查坑仍在**:检查文件 `qt6/bin/qmake` 在 Qt 6.8 根本不会生成,
  每次运行都会全量重编;建议改为检查 `qt6/lib/libQt6Core.so`(一行改动,改前备份)。