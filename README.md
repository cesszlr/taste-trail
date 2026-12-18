# 味迹 TasteTrail

> **纯本地的个人防遗忘美食记忆库与熟店决策 App，数据完全留存在本机，大模型推荐能力通过配置 API 直接调用。**

---

## 核心功能闭环

1. **极简录入（3 秒防遗忘）**
   任意一级页面点击底部居中 **`+ 记一家`** 唤起渐进式 Bottom Sheet：自动关联定位附近餐馆，只需店名、品类与状态即可保存，下半区可顺手补充红榜必点菜、黑榜避雷菜、自定义标签、人均与一句话短评。
2. **五态状态机打通想吃与记忆库**
   店铺统一遵循 `心头好` / `可再去` / `想去（Wishlist）` / `止于一刷` / `不再去` 五态流转；`想去` 吃过后可一键「打卡转正」，老店支持详情页一键 `+1 再打卡` 并重置「记忆衰减刻度条（`XXd未去`）」。
3. **纯本地个人多集合分类**
   全部数据存储在本地 SQLite 数据库中，默认提供 `我的私藏`，可自由新建、重命名与管理多个个人主题集合（如「周末探店」「公司附近午饭」），无需账号与云端同步。
4. **AI 智能决策引擎（今天吃什么）**
   在 App 内直接配置任意 OpenAI 兼容大模型 API（Base URL / API Key / Model，密钥仅存本机），支持自然语言需求与快捷情境芯片，永久屏蔽 `止于一刷` 与 `不再去` 店铺，结合久未回访天数与偏好直接挑出至多 3 家店并提供 3 选 1 矩阵对比、盲盒抽签与外部地图/点评兜底探索。

---

## 仓库目录结构

```text
taste-trail/
├── docs/02-方案设计/                  # 产品方案设计、数据模型与品牌视觉规范
│   ├── 味迹TasteTrail-产品设计方案与模块功能定义.md
│   └── 品牌视觉规范.md
├── logo/                              # 品牌源标识（Light / Dark 图形标与组合标）
├── prototype/                         # 可交互 HTML/JSX 原型及亮暗双模式参考截图
├── assets/food/                       # 原始示例菜品图
├── app/                               # Flutter 客户端工程（iOS / Android）
│   ├── assets/
│   │   ├── branding/                  # App Icon、双模式开屏图及应用内品牌资产
│   │   ├── fonts/                     # 离线字体（NotoSerifSC.ttf & JetBrainsMono）
│   │   └── seed/                      # 初始种子示例图片
│   ├── lib/
│   │   ├── app/                       # MaterialApp.router 与 go_router 3-Tab 路由壳
│   │   ├── core/
│   │   │   ├── config/                # AppEnv（--dart-define 环境注入）
│   │   │   ├── database/              # Drift (SQLite) 纯本地表定义、五态状态机与种子数据
│   │   │   ├── lbs/                   # geolocator 定位（WGS-84→GCJ-02）与高德 Web POI/外跳
│   │   │   ├── llm/                   # OpenAI 兼容 API 客户端与本地模型配置
│   │   │   ├── theme/                 # 亮/暗双模式 ThemeExtension 与本地字体排版
│   │   │   └── widgets/               # 统一抽象的高频 UI 组件库（widgets.dart）
│   │   └── features/                  # Feature-first 业务模块
│   │       ├── library/               # Tab 1：食迹（记忆库主屏 + Repository）
│   │       ├── log_entry/             # 全局动作：+ 记一家 Bottom Sheet
│   │       ├── decide/                # Tab 2：吃什么（可配置大模型 API 决策引擎）
│   │       ├── shop_detail/           # 二级页：店铺防遗忘档案
│   │       ├── shop_map/              # 二级页：食迹地图视图
│   │       └── mine/                  # Tab 3：我的（主题切换、AI 模型配置、个人集合管理）
│   └── test/                          # Drift、决策引擎、坐标/LLM 解析及 Widget 测试
├── justfile                           # 统一运行、代码生成、检查测试与构建脚本
├── AGENTS.md                          # 面向开发与 AI Agent 的工程约束与组件复用规范
└── .gitignore
```

---

## 技术栈

- **客户端框架**：Flutter 3.50+ / Dart 3.14+（使用 `package:material_ui/material_ui.dart`）
- **状态管理与路由**：`flutter_riverpod` + `riverpod_annotation`（代码生成）+ `go_router`（`StatefulShellRoute.indexedStack` 保活 3 Tab）
- **本地存储**：`drift` + `drift_flutter`（纯本地 SQLite 存储，`GCJ-02` 坐标，无云端同步）
- **定位与 POI**：`geolocator`（自动执行 `WGS-84 → GCJ-02` 纠偏）+ 高德 Web Service REST API（无 Key 时静默降级）+ `url_launcher`（跳转高德/大众点评）
- **AI 推荐调用**：`dio` 对接任意 OpenAI 兼容 Chat Completions 接口（App 内「我的 → AI 推荐模型」自助配置 Base URL / API Key / Model，密钥仅存本机）
- **字体与视觉**：内置离线 `NotoSerifSC`（思源宋体 Variable）与 `JetBrainsMono`，严格遵循 Light（暖燕麦米 `#FAF5EE` + 焦糖橙 `#D96B27`）/ Dark（哑光炭黑 `#161618` + 香槟暖金 `#E5B869`）双模式 Token

---

## 快速开始

### 1. 环境准备

确保本机已安装：
- Flutter SDK（>= 3.50）与 Xcode / Android Studio
- [`just`](https://github.com/casey/just)（`brew install just`）

### 2. 配置环境变量（可选）

在仓库根目录创建 `.env`（已被 `.gitignore` 忽略），按需填入高德地图与 Web POI Key；未配置时本地存储与离线功能仍可正常运行。大模型推荐 API 直接在 App 内「我的 → AI 推荐模型」中配置：

```env
AMAP_WEB_KEY=你的高德Web服务Key
AMAP_ANDROID_KEY=你的高德Android地图Key
AMAP_IOS_KEY=你的高德iOS地图Key
```

### 3. 常用命令（`just`）

```bash
# 查看全部命令
just

# 安装依赖 / iOS Pods / 生成 Drift 与 Riverpod 代码
just pub-get
just pod-install
just gen

# 查看可用设备并运行
just devices
just run ios        # 或 just run android / just run <device_id>

# 静态检查、格式化与自动化测试
just check          # 运行 flutter analyze + flutter test
just format

# 构建安装包
just build-apk      # Android APK
just build-aab      # Android App Bundle
just build-ios      # iOS 包
just build-ipa      # iOS IPA
```

---

## 相关文档

- 产品功能与数据模型：[味迹TasteTrail-产品设计方案与模块功能定义.md](docs/02-方案设计/味迹TasteTrail-产品设计方案与模块功能定义.md)
- 品牌资产与色彩规范：[品牌视觉规范.md](docs/02-方案设计/品牌视觉规范.md)
- 交互原型与参考截图：[taste-trail-prototype.jsx](prototype/taste-trail-prototype.jsx)、[preview-light.png](prototype/preview-light.png)、[preview-dark.png](prototype/preview-dark.png)
- 工程开发与组件规范：[AGENTS.md](AGENTS.md)
