# 点微记（DM Daily）iOS 应用产品与技术设计方案

## 1. 产品定位与核心价值

**点微记（DM Daily）** 是一款面向个人日常管理的原生 iOS 应用，将 **轻量收支记账**、**记事备忘** 与 **智能本地提醒** 融合在同一套极简、克制的 iOS 原生交互体验中。

市面上多数工具将“记账”与“备忘提醒”完全割裂，而个人日常高频场景往往强关联（例如：*“每月 15 日交房租 ¥3,500”*、*“周五买生日礼物预算 ¥500”*、*“报销差旅发票”*）。本方案通过 **“今日总览融合流 + 提醒一键转入账”** 机制，在不增加操作负担的前提下打通两大核心场景。

---

## 2. GitHub 优秀开源项目 UI 与产品参考

本次方案结合了 GitHub 上广受好评的 iOS SwiftUI 开源项目的设计精华：

| 参考项目 | 核心借鉴点（UI 视觉 & 产品交互） |
| :--- | :--- |
| **Dime (`rafsoh/dimeApp`)** | 严格遵循 Apple HIG 的极简记账体验：高对比度排版、底部自定义数字键盘极速记账、分类预算进度条、周期性账单、深色模式与 Face ID 保护。 |
| **Inpenso (`VintusS/Inpenso`)** | 多账户/钱包余额管理（微信、支付宝、银行卡、现金）、周期性到期账单在首页高亮提示并支持“一键确认入账”、主屏幕 Widget 与 Siri 快捷指令。 |
| **Expenso-iOS (`sameersyd/Expenso-iOS`)** | 清晰的卡片式流水列表、Swift Charts 可视化图表、CSV 导出与生物识别安全锁。 |
| **ToDoList (`rursache/ToDoList`) & Reminders (`Imen-ks/Reminders`)** | iOS 原生毛玻璃卡片与智能分组视图（今天 / 计划 / 全部 / 置顶）、优先级标记、子任务/备注、本地推送提醒（支持准时/提前15分钟/提前1小时）及左滑快捷操作。 |

---

## 3. 信息架构与核心功能模块

应用采用经典 **4 Tab + 中央悬浮快捷录入（`+`）** 结构，符合单手拇指热区操作习惯：

### 3.1 首页（今日总览 / Today）
- **本月收支核心卡片**：展示本月结余、总收入、总支出及月度预算使用进度条（超支时切换警示色）。
- **即将到期提醒横幅**：聚合今天/近期的待办提醒与周期账单；若是关联金额的账单提醒，支持 **“一键入账”** 直接生成一条收支记录并勾选完成。
- **今日动态时间轴**：按时间倒序展示今日已记账目与今日备忘/待办，一屏掌握当日全貌。

### 3.2 账本（收支记录 / Ledger）
- **月份切换与收支概览**：支持按月切换，顶部展示收入/支出/结余汇总。
- **分类筛选与预算追踪**：横向胶囊筛选（全部 / 支出 / 收入 / 各消费分类），并展示重点分类的月度预算进度条。
- **按日分组流水列表**：清晰显示分类图标、备注、账户来源、时间与金额；支持点击查看/编辑详情，或左滑快速删除。

### 3.3 备忘（记事与提醒 / Notes & Reminders）
- **2×2 智能统计卡片**：仿 Apple 提醒事项风格，快速筛选 **今天**、**计划中**、**待办提醒**、**随手记事**。
- **双模式视图**：
  - **待办提醒**：支持勾选完成（带删除线动效）、优先级（高/中/低）、精确提醒时间、重复周期（不重复/每天/每周/每月）以及“关联金额”。
  - **随手记事**：支持标题、多行正文、标签归类、置顶标记与全文搜索。

### 3.4 统计与设置（Insights & Settings）
- **可视化报表**：
  - 支出分类环形图 + 占比明细排行。
  - 近 7 天 / 近 6 个月收支趋势柱状图。
- **提醒与偏好设置**：
  - 每日记账打卡提醒（如每晚 21:00）。
  - 默认提醒提前量（准时 / 提前 15 分钟 / 提前 1 小时）。
  - 预算上限设置、货币符号切换（CNY `¥` / SGD `S$` / USD `$`）、深浅色外观切换。
  - iCloud 自动同步开关、Face ID / Touch ID 应用锁、CSV 数据导出。

### 3.5 全局快捷录入（Bottom Sheet `+`）
- 顶部 Segmented Control 一键切换 **「记一笔」** 与 **「记备忘 / 提醒」**。
- **记一笔模式**：支持支出/收入切换、高频分类九宫格、账户选择、自定义数字计算器键盘（3 秒完成一笔记账），并可勾选“设为每月周期提醒”。
- **记备忘模式**：支持输入标题与内容、选择分类标签、设置优先级、开启本地定时提醒与重复规则，并可选填“关联账单金额”。

---

## 4. 视觉设计规范（Design System）

- **设计语言**：iOS 原生精致极简风（Apple HIG + 柔和毛玻璃层次 + 清晰留白）。
- **色彩体系**：
  - **主品牌色**：深邃靛蓝 `#2563EB`（亮色）/ `#3B82F6`（暗色），沉稳且具效率感。
  - **语义色**：支出 `#EF4444`（柔红）、收入 `#10B981`（翠绿）、提醒警示 `#F59E0B`（琥珀橙）。
  - **背景层级**：浅色模式 `#F2F2F7` 底层 + `#FFFFFF` 卡片；深色模式 `#000000` 底层 + `#1C1C1E` 卡片。
- **字体与数字排版**：遵循 SF Pro 系统字体规范，所有金额数字启用 `tabular-nums`（等宽数字对齐），保证列表金额纵向对齐美观。
- **图标体系**：全面使用 Apple **SF Symbols**，无需引入第三方图标库，天然适配动态字体与多权重渲染。

---

## 5. iOS 技术架构方案

### 5.1 推荐技术栈（零第三方重依赖，纯原生高性能）
- **最低系统版本**：iOS 17.0+（可平滑适配 iOS 18 / 26 Liquid Glass 材质）
- **UI 框架**：SwiftUI + Observation (`@Observable`)
- **架构模式**：MVVM + Repository 分层
- **本地存储与云同步**：**SwiftData** + CloudKit（零自建后端成本，自动支持多设备 iCloud 同步与离线优先）
- **数据可视化**：**Swift Charts**（原生支持环形图 `SectorMark` 与柱状图 `BarMark`）
- **本地提醒引擎**：**UserNotifications (`UNUserNotificationCenter`)**
  - 支持单次定时（`UNCalendarNotificationTrigger`）、周期重复（每日/每周/每月）。
  - 支持通知快捷操作（`UNNotificationAction`）：锁屏下拉即可点 **「标记完成」**、**「15分钟后提醒」** 或 **「一键入账」**。
- **系统级扩展（二期增强）**：
  - **WidgetKit**：主屏幕“今日预算 & 待办提醒”小组件。
  - **App Intents**：支持 Siri 语音或 iPhone Action Button 快速记一笔。
  - **LocalAuthentication**：Face ID / Touch ID 启动解锁。

### 5.2 核心数据模型（SwiftData Schema 草案）

```swift
// 1. 收支记录
@Model final class Transaction {
    var id: UUID
    var type: TransactionType       // .expense | .income
    var amount: Decimal
    var categoryId: String
    var accountId: String           // 微信 / 支付宝 / 银行卡 / 现金
    var note: String
    var date: Date
    var linkedMemoId: UUID?         // 可选：由某条账单提醒一键转化而来
    var createdAt: Date
}

// 2. 记事与提醒
@Model final class MemoItem {
    var id: UUID
    var title: String
    var content: String
    var kind: MemoKind              // .reminder | .note
    var isCompleted: Bool
    var isPinned: Bool
    var priority: Int               // 0:无 1:低 2:中 3:高
    var tags: [String]
    var remindAt: Date?             // 提醒触发时间
    var leadMinutes: Int            // 提前提醒分钟数 (0 / 15 / 60)
    var repeatRule: RepeatRule      // .none | .daily | .weekly | .monthly
    var linkedAmount: Decimal?      // 可选：关联金额（用于到期一键记账）
    var linkedCategoryId: String?
    var notificationId: String?     // 对应 UNNotificationRequest identifier
    var updatedAt: Date
}

// 3. 分类与预算
@Model final class CategoryBudget {
    var id: String
    var name: String
    var icon: String                // SF Symbol 名称
    var colorHex: String
    var type: TransactionType
    var monthlyLimit: Decimal?      // 月度预算上限
}
```

---

## 6. 迭代开发计划

1. **Phase 1（MVP 核心闭环）**：SwiftData 数据层、首页总览、账本 CRUD 与自定义数字键盘、备忘/待办 CRUD、本地定时推送提醒。
2. **Phase 2（体验打磨与联动）**：统计图表（Swift Charts）、分类预算预警、提醒“一键转入账”、深色模式与触觉反馈（Haptics）。
3. **Phase 3（生态增强）**：iCloud 自动同步、Face ID 应用锁、桌面 Widget 小组件、CSV 导入导出与快捷指令。

---

## 7. 交互原型说明

同目录下的 [`prototype.html`](./prototype.html) 为可直接在浏览器中打开体验的 **高保真 iOS 交互原型**，支持：
- 4 大核心页面切换（首页 / 账本 / 备忘 / 统计）
- 底部 `+` 按钮真实新增收支记录（带自定义数字键盘）与新增备忘提醒
- 待办勾选、提醒一键转入账、分类筛选、模拟 iOS 顶部推送通知弹窗、深/浅色模式一键切换
