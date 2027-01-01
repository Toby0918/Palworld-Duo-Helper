# GitHub Issues

用 `gh` 读写工单和规格。每次会话首次建单前，用 `gh repo view --json nameWithOwner`
核对目标为 `Toby0918/Palworld-Duo-Helper`。如不一致，先向用户确认。

- 发布工单或规格用 `gh issue create --title "..." --body-file -`，正文从标准输入传入。
- 读取用 `gh issue view <n> --json number,title,body,labels,comments`。
- 查询用 `gh issue list --state open`，按需加 `--label`。
- 关联子工单用 `gh issue edit <parent> --add-sub-issue <child>`。
- 标记依赖用 `gh issue edit <child> --add-blocked-by <blocker>`。
  所有阻塞工单关闭后才可开始。原生关联不可用时，在正文顶部写
  `Part of #<parent>` 或 `Blocked by: #<n>`。
- 修改标签用 `gh issue edit <n> --add-label "..."` 或 `--remove-label "..."`。
- 关闭前先用 `gh issue comment <n> --body "..."` 说明原因，再用 `gh issue close <n>`。

**PRs as a request surface: no.**
外部 PR 默认不进入工单分诊队列。
