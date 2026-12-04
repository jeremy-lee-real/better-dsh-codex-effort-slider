# 更新日志

本分支基于上游 [dsh-codex-effort-slider](https://github.com/Microqian2th/dsh-codex-effort-slider) `1.0.0`。
下面是相对上游的**全部**改动（按版本倒序）。

> 文档分工：入门/安装/使用/FAQ → [README.md](README.md)；
> 实现细节（接管时序、DOM 锚点、色彩与粒子数学、测试台策略）→ [ARCHITECTURE.md](ARCHITECTURE.md)；
> **真机事故复盘**（现场 → 根因 → 修法 → 断言，九条）→ [INCIDENTS.md](INCIDENTS.md)；
> 主题式改动清单与移植对照 → [MODIFICATIONS.md](MODIFICATIONS.md)。
> 本文只留"每一版改了什么"，每条都指向细节所在。

---

## 1.3.14 — 「免费」只在切换模型的列表里显示，不挂在输入框那颗按钮上

用户反馈（附截图）："免费只在切换模型选项的时候显示，不在对话框显示"。

1.3.13 在**收起态那颗常驻按钮**上也标了一颗红「免费」—— 那颗按钮在输入框里、一直杵着，
红标跟着变成常驻装饰，喧宾夺主。现在只保留**二级页每个模型行**上的标记：
那才是"正在挑模型"的那一刻，标记在彼处才有信息量。

`data-ces-part="picker-trigger-free"` 与 `.cxp-trigger__free` 规则一并删掉
（测试里加了反向断言，防止以后又被加回来）。测试仍是 **960** 项。

---

## 1.3.13 — 免费模型在名字旁边标一颗红色的「免费」

用户要求："如果模型是免费的就让模型名字旁边显示红色的免费或者 free now"。

**关键约束**：DSH 的模型目录里**没有价格字段**（`ModelCatalogModel` 只有
id / name / description / reasoning / badge），所以"免费"读不到权威布尔值。
只能从三处取并集，任何一处命中即算：

- 宿主目录里 provider 自己打的 **`badge`**（`{ text, tone }`，`text` 可能是按语言分键的表，
  如 workbuddy 的「限时免费」）—— 这是最强证据；
- 模型自己的 **id / 显示名**（如 `hy4flash-free`）；
- **所属 provider 的名字**（如「ZCode Start Plan（赠送免费 plan）」—— 整个渠道都是赠送额度）。

判断不出来就**一律不标**：错标一颗「免费」比不标更糟。

显示：红字 + 淡红底的小胶囊，紧跟在模型名右边（`flex:none`，名字被截断时它不被挤掉）。
二级页每个模型行都有，**收起态那颗按钮上也有一颗** —— 不用点开面板就知道当前模型免费。

细节与断言 → [INCIDENTS.md 第 12 条](INCIDENTS.md)。测试 930 → **960**。

---

## 1.3.12 — provider 多 / 名字长时，模型列表被遮住且滚不到

真机反馈（用户截图）：一级页里 `ZCode Start Plan（赠送免费 plan）` 折成两行，
最后一行 `WorkBuddy Global…` 只露出半截 —— **再往下既看不到也滑不到**。

根因是两条叠加：

- `.cxp-row` 里那颗名字 span 没有 `nowrap`，长名字折行 → 该行实高 62px，
  而 `viewportHeightFor` 是按**每行恰好 41px** 算总高的（算式驱动，不是量出来的），差值逐行累积；
- 一级页高度**没有上限**（`SEC_H + providers × ROW_H`），而 `.cxp-page[data-slot='1']`
  不是滚动容器 —— 超出 `overflow:hidden` 的部分被**永久裁掉**（二级页有 `.cxp-list` 兜着，一级页一直没有）。

修法三处：

- 名字 span 改 `.cxp-row__name`：`nowrap` + `ellipsis` + `title` 给全名，**绝不折行**；
- 一级页高度封顶：`SEC_H + min(providers × ROW_H, LIST_MAX_H) + 提示块`（与二级页同一口径）；
- 一级页补 `overflow-y:auto` 作为滚动安全网 —— 即便将来行高常量又偏了，也还能滚到剩下的行。

细节与断言 → [INCIDENTS.md 第 11 条](INCIDENTS.md)。测试 919 → **930**。

---

## 1.3.11 — 自建面板里补一颗「智能体协作」开关

官方那颗 *Use Agent Teams* 开关注册在 `conversation.input.model` 的 **options 槽**（id `agent-team`）；
那条槽被我们 priority −1 遮蔽，官方开关永远渲染不出来。于是由我们在自建面板里**补一颗语义等价的**：

- 取值/显隐规则对照官方 `TeamModeToggle` 逐行核对：`useSession`（子代理会话）、
  `useSessions`（台面上列为子代理）、`useProjection("agentTeam")` 未到、`remote.agentTeams` 不可用
  —— 四种判据命中任一即隐藏，缺投影宁可藏也不瞎猜；
- 翻转动作 = `ctx.remote.agentTeams.setEnabled(sessionId, enabled)`（响应 `{ok}` / `{error:{message}}`），
  插件级 `inject` 相应补上 **`remote.agentTeams`**（Cordis 服务访问跟着调用方 ctx）；
- 官方那颗 confirm 对话框的 `disableRequest` store 在 agent-team mount 作用域内部，插件够不着
  —— 失败原因直接**内联**在卡片上（角色 `alert`），不弹框。

细节与断言 → [INCIDENTS.md 第 10 条](INCIDENTS.md)。测试 908 → **919**。

---

## 1.3.10 — 再透一档；阴影不再被"一个框"裁掉

- **阴影被裁成矩形**：定位壳 `.cxp-root` 的 `overflow:auto` 会裁掉后代的 `box-shadow`。
  滚动安全网挪到面板自己那层（`.cxp-root{overflow:visible}` + `.cxp-panel{overflow:auto}`），
  行内 `maxHeight` 两边都给。
- **底色再透一档**：保留官方色相、只降 alpha（浅 `rgba(248,249,250,.46)`、深 `rgba(67,69,74,.40)`，
  官方令牌是 `.58` / `.45`）。**没有**用 `color-mix()` 调淡官方值 —— 引擎不支持时整条声明失效，
  面板会变成完全没有底色。
- **推理等级卡片也改半透明**（浅 `rgba(255,255,255,.55)`、深 `.06`）：实心卡片盖住面板 2/3 面积，
  会把毛玻璃整个抵消。

细节与断言 → [INCIDENTS.md 第 6、7 条](INCIDENTS.md)。测试 902 → **908**。

---

## 1.3.9 — 面板材料对齐官方菜单：毛玻璃 + 浅色主题下看得见的阴影

- 模糊用官方令牌 `--dsw-menu-backdrop-filter`（`blur(40px) saturate(150%)`）+ `-webkit-` 前缀；
- 底改用官方**菜单填充**色相的半透明 rgba；
- 阴影叠官方 `--dsw-shadow-lv3` 再补一层落地阴影（官方 `elevation-prominent` 只有 4%~5% alpha，
  浅色页面上看不见）；深色主题另给一套；
- 档位弹层与面板同一种材料。

细节与断言 → [INCIDENTS.md 第 6 条](INCIDENTS.md)。测试 887 → **902**。

---

## 1.3.8 — 换模型时的默认档位改成「正中（偶数档取中间的下一个）」

默认档位 = `floor(n/2)`：4 档 → 第 3 档、5 档 → 第 3 档、2 档 → 第 2 档。
两处共用同一条规则：**点击模型时写回宿主的档位**、**目录里没有明确档位时滑条停在哪**；
会话里明确存着的档位仍优先。宿主的 `defaultEffort` 不再参与定位。

细节（含"为什么以前没被发现"）→ [INCIDENTS.md 第 9 条](INCIDENTS.md)。测试 868 → **887**。

---

## 1.3.7 — 修：面板永久卡在「会话目录未就绪」

插件级 `inject` 补上 **`remote` / `remote.session`**：Cordis 的服务访问跟着调用方 ctx 走，
而接管官方席之后我们是 `directoryFor()` 唯一的调用方（官方组件不再渲染、命中不了它建好的缓存）。
测试台同时复刻了这条规矩 —— 少声明一个服务，离线套件立刻红。

细节 → [INCIDENTS.md 第 2 条](INCIDENTS.md)。测试 864 → **868**。

---

## 1.3.6 — 把"为什么没就绪"摆到台面上

- `resolve()` 不再静默 `catch`：失败原因记进访问器（`reason()`）、**每换一条新原因往控制台报一次**，
  面板在"未就绪"时把**宿主原话**直接显示出来（悬浮给全文）。
- 新增 `no-session` 状态：一个会话 id 都没有时（"新会话"空白壳）说
  **"还没有会话 —— 发一条消息后就能选模型"**，而不是误导性的"正在重试"。
- 两条会话 id 来路互为备份：kit 的 `sessionId` 优先、`inject` 的 `binding.key` 兜底
  （`inject` 只回私有键 `__sessionKey`，**不能**回 `{sessionId}` —— 那会盖掉 kit 里正确的值）。
- 顺手修测试台一处失真：`setupPicker` 以前从不调用 `inject`，所以"inject 覆盖 kit"离线测不到。

测试 853 → **864**。

---

## 1.3.5 — 空态说人话；两份"宿主侧"的事故

- 空态区分三种处境并给出 `data-phase`：`unresolved`（我们还没拿到）/ `empty`（宿主就绪但没列 provider）/
  `no-session`；按钮的悬浮说明同样带上。
- 查清"宿主就绪但空"的来源（账号 provider 拿不到令牌时**静默返回空列表**）→ [INCIDENTS.md 第 3 条](INCIDENTS.md)。
- **`package.json` 的 UTF-8 BOM 让整包被宿主丢弃**（`rows: []`、界面毫无反应）→
  [INCIDENTS.md 第 4 条](INCIDENTS.md)；同时补上反面规则：两个 `.ps1` **必须**带 BOM。

测试 839 → **853**。

---

## 1.3.4 — 三条真机反馈

1. **流式输出时面板消失**：聊天区自动滚动触发了"滚动即关闭"，改成**只重定位、不关闭**；
   触发器几何为 0（宿主 `hidden` 了控件行）时保持原位。
   顺带修掉一个隐藏 bug：位置以前是渲染时现读的，重定位不改 state → React bail out → 面板纹丝不动；
   现在 `pos` 进入 state。
2. **浅色主题星尘发黑**：星尘固定浅色（它永远落在蓝紫填充层上，跟随主题令牌会在浅色下变深色）。
3. **面板右缘对齐输入框右缘**（以前是左缘贴触发器）。

细节 → [INCIDENTS.md 第 5、8 条](INCIDENTS.md)。测试 823 → **839**。

---

## 1.3.3 — 空目录不再是一片空白

- 提示/失败清单都渲染出来，且**视口高度算得下它们**（以前 44px 装不下 48px 的提示，
  被 `overflow:hidden` 整句裁掉）；
- 逐 provider 的失败清单按官方文案渲染；
- `load` 失败按退避重试 + 心跳兜底；**"就绪但空"主动刷一次全局目录**（8s 冷却、最多 3 次）；
- 按钮文案如实（"正在加载模型…"）。

细节 → [INCIDENTS.md 第 1 条](INCIDENTS.md)。测试 806 → **823**。

---

## 1.3.2 — 接管官方那颗模型席按钮（`priority: -1` 遮蔽）

官方那颗席按钮注册在 **single 槽** `conversation.input.model`（官方没写 `priority` = 0），
single 槽"同优先级撞了会抛错、换优先级即遮蔽（最低者渲染）"，所以用 `priority: -1` 接管 ——
输入区只剩一颗按钮，**没有第二颗**。三条时序都有退路（官方席先声明 / 工具行先声明 /
官方席始终没有），最差回到"两颗按钮"，绝不会两边都没有。随之接过来两条 owner 语义
（`locked`、紧凑态两个 CSS 变量）。代价：官方菜单没有入口了（`/model` 命令仍在）。

细节 → [ARCHITECTURE.md 第 3 节](ARCHITECTURE.md)。测试 771 → **806**。

---

## 1.3.1 — 二级页模型列表按「新发布 → 旧发布」排序

宿主目录**没有发布日期字段**，所以顺序由 id / 显示名里的两个信号算出：
版本号降序（逐段按数字比）→ 同版本时别名在前、快照版在后 → 同为快照按日期降序 →
认不出的沉底并保持宿主原顺序（稳定排序）。

细节 → [MODIFICATIONS.md 第七节](MODIFICATIONS.md)。测试 751 → **771**。

---

## 1.3.0 — 自建浮层（第二个界面）

按参考实现复刻自建模型面板：收起态一颗按钮、两级面板（provider → 模型 + 搜索）、
常驻推理等级卡片、档位弹层；写回仍走去抖/去重；新增"无档位模型也能选中（只切模型）"。
官方菜单那条路保留但**默认关闭**（`ENABLE_OFFICIAL_MENU_SLIDER = false`，两套互斥）。

工程上两处踩坑记录（chunk 必须自注册、模块表按包名建表）→
[ARCHITECTURE.md 第 1 节](ARCHITECTURE.md)。测试 465 → **751**。

---

## 1.2.0 — 官方菜单里的三处只读注记 + 档位字典

- 模型列表每行一颗**档位徽标**（`4 档 / 8 档 / 不支持`）、根面板「模型」行的 **provider 归属标签**、
  档位列表每行右侧的**原始 API 取值** —— 三处都只 append，不改官方任何文字。
- `LV` 档位字典（9 键）+ `tiers()` 校验（脏数据返回 null 而不是抛错）+ `resolveModel()` 三级检测
  （只作为目录查不到时的兜底）。
- 修复：禁用态改成渲染函数的完整投影、翻页那一帧的滚动稳定化（关 `overflow-anchor` + 清零）、
  慢档缓动用参考实现的曲线。

移植对照（哪些原样落地、哪些等价替换、哪些不适用）→ [MODIFICATIONS.md 第七节](MODIFICATIONS.md)。
测试 337 → **465**。

---

## 1.1.0 — 观感对齐 GPT 客户端 + 手感与性能

- **观感**：球比轨道大（轨道 28→20px、球 28px）、球是真的圆（DSH 的全局超椭圆要显式 opt-out）、
  Max 档不再显示其他定位点、修掉 off 档左侧的蓝色月牙。
- **手感**：拖动不再跟手（一档一格）、按下=点哪去哪、快慢两档动画（320/200ms 迟滞）。
- **性能**：写回从 120ms 节流改成 **260ms 停顿去抖**（连续拖动 0 次写回）。
- **交互**：去掉键盘操作，官方菜单的键盘导航恢复原样。
- **工程**：包名改为 `better-dsh-codex-effort-slider`（与上游可并存）、补上 `pack-dist.ps1`、
  清理两处死代码。

测试 265 → **337**。
