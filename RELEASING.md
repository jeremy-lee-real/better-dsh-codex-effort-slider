# 发布纪律

这份文档只讲一件事：**每个版本怎么发，才能让 DSH 插件市场的更新行显示出「更新内容」。**

## 市场的「更新内容」从哪来

市场的更新行有一个 **What changed / 更新内容** 链接。它**不是**实时读 GitHub，而是读目录方
（[awesome-dsh-plugin](https://github.com/awesome-dsh-plugin/awesome-dsh-plugin)）每天生成的
`updates.json`：

- 键是仓库地址：`https://github.com/<owner>/<repo>`；
- 值是 `{ release: { tag, name, publishedAt, url, body }, commits: [...] }`；
- `release` 取自 GitHub 的 **`/repos/<owner>/<repo>/releases/latest`** —— 它**跳过 draft 和 prerelease**；
- `body` 只取前 **4KB**（目录脚本的 `MAX_BODY_BYTES = 4 * 1024`），超出会被截断成 `…`。

推论（都是踩过才知道的）：

1. **没有正式 Release，或 Release 正文为空** → 市场只能退回显示 commit 标题（甚至没有「更新内容」）；
2. **发成 draft / prerelease** → `/releases/latest` 看不见它，市场认为你没发新版；
3. 正文超过 4KB → 后半段永远看不到，所以**把关键结论写在最前面**。

## 每版固定动作

1. 改完 → `npm run build` → `node test/client.test.mjs` 全绿；
2. 写一份 notes（`dist/notes-<version>.md`），**第一段必须是 `## 更新内容`**，
   2~5 条**用户能看懂**的改动（不是 commit 标题、不是文件名）；
3. `git tag -a v<version> -m …` 并 push；
4. `pack-dist.ps1`（运行时包）+ `pack-dist.ps1 -Source`（源码包）+ `SHA256SUMS.txt`；
5. 发**正式** Release（`draft=false`、`prerelease=false`），正文就是 notes，附三个文件；
6. 用 GitHub 的 `asset.digest` 核对本地 SHA256。

## notes 模板

```md
## 更新内容

- 一句用户能看懂的变化（现象 → 现在怎么样）
- 另一条

## 安装 / 更新

DSH Desktop → 插件 → 已安装 → 出现「有新版本」时点更新 → **完全退出并重开** DSH Desktop。

（细节正文可以写在下面，但前 4KB 要能独立读明白。）
```

## 检查

`tools/ghrelease.ps1` 会在发布前做两件事：

- notes 里没有 `## 更新内容` → 直接拒绝；
- 正文超过 4KB → 拒绝（确实要长文时加 `-MaxBytes 0` 关掉）。

这样「更新内容」不会靠自觉，漏了会当场失败。
