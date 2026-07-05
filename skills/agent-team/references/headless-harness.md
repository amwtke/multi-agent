# 无头 harness:升级为文章式长跑基础设施

触发条件(满足其一,且**必须先经用户确认**——涉及 `--dangerously-skip-permissions` 与长期资源占用):预估连续跑数小时以上;并行度 >6;用户明确要求过夜/多日长跑。

协议不变:STORIES/TASKS/锁/PROGRESS/DECISIONS 还是同一套文件,只是执行底座从"会话内 Agent tool"换成"每 agent 一个无限循环的 claude -p 进程"。差异:无编排者在线,**agent 自主领任务、自主合并**。

## 搭建步骤

```bash
# 1. 裸仓库作为上游(容器方案可 mount 到 /upstream)
git clone --bare <project> /srv/team/upstream.git

# 2. 每个 agent 一份独立 clone
for i in $(seq 1 $N); do git clone /srv/team/upstream.git /srv/team/agent$i; done

# 3. AGENT_PROMPT.md(见下)放进每份 clone

# 4. 每 agent 一个循环(tmux 窗格或每容器一进程)
# agent-loop.sh <workdir>
cd "$1"
while true; do
  COMMIT=$(git rev-parse --short=6 HEAD)
  LOG="agent_logs/agent_$(date +%s)_${COMMIT}.log"; mkdir -p agent_logs
  claude --dangerously-skip-permissions \
         -p "$(cat AGENT_PROMPT.md)" &> "$LOG"
done
```

**安全边界**:`--dangerously-skip-permissions` 只允许在容器内或专用工作目录使用;上游是本地裸仓库,agent 无远程 push 权;不给生产凭据。

## AGENT_PROMPT.md 模板

```markdown
你是 <项目名> agent 团队的一员。本会话从零上下文开始,先自我定位:
1. 读 README.md、ARCHITECTURE.md
2. 读 docs/agent-team/PROGRESS.md 末尾 30 行、STORIES.md、TASKS.md
3. git pull 同步上游

然后领任务:
- 从 TASKS.md 选一个 open 且依赖已满足的任务(通常选"下一个最明显的");
- 写 current_tasks/<task-id>.lock 并 commit+push;push 被拒 = 别人先领,pull 后换一个;
- 全部任务 claimed 但有僵尸锁(分支久无 commit)→ 按 task-protocol.md 回收;
- 确实无任务可领 → 做 TL 扫荡职责(去重/文档新鲜度/补测试盲区),小步提交。

干活纪律(与会话内模式完全一致):
- 按任务 spec;TDD(superpowers:test-driven-development);只写你的可写路径;
  热点文件只许末尾追加(docs 里的 merge-protocol.md)。
- 完成 → pull 上游 → 解冲突(按 merge-protocol 三分类,语义冲突按保守原则
  裁决并记 DECISIONS.md)→ 重跑全量 scripts/verify → 绿才 push → 删锁。
- 收工前追加 PROGRESS.md;卡住记全部失败尝试后换任务,不死磕。
- story 全任务合入且无人在验收 → 你就做 QA:按 role-qa.md 逐条 AC 验收,
  报告进 qa-reports/,缺陷写回 TASKS.md 成新任务。
本次会话只做一个任务,做完即退出(外层循环会重启你)。
```

## 监督(人或主会话,低频)

- 巡检:`git log --oneline -20`、PROGRESS.md 增量、verify 趋势(FAIL 数)、锁目录僵尸
- 干预手段 = commit:改 TASKS.md 重排优先级、契约文件裁决、DECISIONS.md 发指令——agent 下轮 pull 自然看到,无需进程间通信
- 停机:全部 story accepted + 发布围栏绿 → 杀循环;或发现系统性跑偏(verify 被绕过、任务原地打转)→ 停机修环境再放行
