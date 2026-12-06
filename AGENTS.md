# 给在本仓库工作的 agent

## 发布：每个版本都必须有「更新内容」

用户的要求（原话）：「以后在插件市场更新需要填写更新内容」。

DSH 插件市场的更新行有一个「更新内容 / What changed」链接，它读的是目录方
（awesome-dsh-plugin）每天生成的 `updates.json`，而那里的内容**就是本仓库最新 GitHub Release 的正文**
（`/releases/latest`，跳过 draft 和 prerelease，只取前 4KB）。

所以：**任何一次发版，Release 正文第一段必须是 `## 更新内容`，写 2~5 条用户看得懂的改动**
（不是 commit 标题、不是文件名）。细则与模板见 [RELEASING.md](RELEASING.md)。

发布请用 `tools/ghrelease.ps1` —— notes 缺 `## 更新内容` 或正文超过 4KB 时会直接拒绝。

## 其它

- 改动后必须 `npm run build` + `node test/client.test.mjs`（当前 1108 项）全绿再提交。
- 文档口径以 `CHANGELOG.md` / `INCIDENTS.md` / `MODIFICATIONS.md` 三份为准，改版本时同步。
