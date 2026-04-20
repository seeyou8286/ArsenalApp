# Arsenal App 部署指南（Swift 小白版）

---

## 第一步：准备工作

### 1.1 安装 Xcode

1. 打开 Mac App Store
2. 搜索 **Xcode**
3. 点击安装（文件较大约 14GB，需要等待）
4. 安装完成后打开 Xcode，同意协议

> ⚠️ 需要 macOS 13 或更高版本，Xcode 15 或更高版本

---

## 第二步：创建 Xcode 项目

1. 打开 Xcode → 点击 **Create New Project**
2. 选择 **iOS** → **App** → Next
3. 填写信息：
   - **Product Name**: `ArsenalApp`
   - **Team**: 选你的 Apple ID（没有就先选 None）
   - **Organization Identifier**: `com.yourname`（随意填，如 `com.zhangsan`）
   - **Interface**: **SwiftUI**
   - **Language**: **Swift**
4. 选一个保存位置 → Create

---

## 第三步：添加代码文件

### 3.1 创建文件夹结构

在 Xcode 左侧项目导航栏，右键 **ArsenalApp 文件夹** → New Group：

创建以下 Group（文件夹）：
- `Models`
- `ViewModels`
- `Views`
- `Services`
- `Utils`

### 3.2 添加代码文件

**删除 Xcode 自动创建的文件：**
- 右键 `ContentView.swift` → Delete → Move to Trash

**逐个添加我提供的文件：**

对每个 Group，右键 → **New File** → **Swift File**，然后粘贴对应代码：

| 文件名 | 放在哪个 Group |
|--------|----------------|
| `ArsenalApp.swift` | ArsenalApp（根目录）|
| `Match.swift` | Models |
| `FootballAPIService.swift` | Services |
| `MockData.swift` | Services |
| `MatchViewModel.swift` | ViewModels |
| `ContentView.swift` | Views |
| `ScheduleView.swift` | Views |
| `MatchCardViews.swift` | Views |
| `Colors.swift` | Utils |

---

## 第四步：添加颜色资源

1. 在左侧找到 **Assets.xcassets** → 点击它
2. 点击左下角 **+** 按钮 → **Color Set**
3. 将颜色命名为 **`ArsenalRed`**（必须完全一致）
4. 点击 **Any Appearance** 下的色块
5. 在右侧 Inspector 面板：
   - **Input Method**: 选 **8-bit Hexadecimal**
   - **Hex**: 填入 `DC1B2E`
6. 点击 **Dark** 下的色块，同样填入 `DC1B2E`

---

## 第五步：添加测试文件

1. 在左侧找到 **ArsenalAppTests** 文件夹
2. 里面应已有一个测试文件，将其内容全部替换为我提供的测试代码

---

## 第六步：运行 App（不需要真实 API Key）

App 默认使用 **MockFootballService**（模拟数据），不需要 API Key 就能运行。

1. 在 Xcode 顶部选择模拟器：**iPhone 16 Pro**（或任意型号）
2. 点击 ▶ 运行按钮（或按 `Cmd + R`）
3. 等待编译，模拟器会自动打开 App

---

## 第七步：运行测试

1. 按 `Cmd + U` 运行所有测试
2. 看到所有测试旁边显示绿色 ✓ 即为通过

---

## 第八步：接入真实 API（可选）

### 8.1 获取免费 API Key

1. 打开 https://dashboard.api-football.com/register
2. 注册账号（免费）
3. 登录后在 Dashboard 复制你的 API Key

### 8.2 修改 App 使用真实数据

打开 `FootballAPIService.swift`，修改第 9 行：

```swift
// 将这行：
static let apiKey = "YOUR_API_KEY_HERE"

// 改为：
static let apiKey = "你的真实API_KEY"
```

### 8.3 切换到真实数据服务

打开 `MatchViewModel.swift`，修改 `init` 方法：

```swift
// 将这行：
init(service: MatchServiceProtocol = MockFootballService()) {

// 改为：
init(service: MatchServiceProtocol = FootballAPIService()) {
```

### 8.4 添加网络权限

在 Xcode 中：
1. 点击左侧最顶部的项目名（蓝色图标）
2. 选择 **Targets** → **ArsenalApp**
3. 选择 **Info** 标签页
4. 点击 **+** 添加一行：
   - Key: `App Transport Security Settings`
   - 展开后添加子项: `Allow Arbitrary Loads` = `YES`

---

## 第九步：安装到真机（可选）

### 9.1 连接手机
1. 用数据线连接 iPhone 和 Mac
2. iPhone 上点击 **信任这台电脑**

### 9.2 设置签名
1. 点击左侧项目 → Targets → ArsenalApp → **Signing & Capabilities**
2. **Team** 选择你的 Apple ID
3. **Bundle Identifier** 改为唯一值，如 `com.zhangsan.arsenalapp`

### 9.3 在手机上运行
1. Xcode 顶部设备选择你的 iPhone
2. 按 `Cmd + R`
3. 第一次需要在手机 **设置 → 通用 → VPN与设备管理** 信任开发者证书

---

## 常见问题

**Q: 编译报错 "Cannot find 'ArsenalRed' in scope"**
A: 检查第四步，确认 Assets.xcassets 中颜色名称完全是 `ArsenalRed`（大小写一致）

**Q: 模拟器打开后白屏**
A: 等待几秒，Mock 数据有 0.8 秒模拟延迟

**Q: API 返回空数据**
A: 免费 API Key 每天限 100 次请求，可能已用完。明天再试或升级套餐

**Q: Xcode 提示 "Signing certificate ... not found"**
A: 在 Signing & Capabilities 中点击 **Automatically manage signing**

---

## 项目结构一览

```
ArsenalApp/
├── ArsenalApp.swift          # App 入口
├── Models/
│   └── Match.swift           # 数据模型
├── Services/
│   ├── FootballAPIService.swift  # 真实 API
│   └── MockData.swift            # 测试数据
├── ViewModels/
│   └── MatchViewModel.swift  # 业务逻辑
├── Views/
│   ├── ContentView.swift     # 根视图
│   ├── ScheduleView.swift    # 日程主页
│   └── MatchCardViews.swift  # 比赛卡片
└── Utils/
    └── Colors.swift          # 颜色工具
```
