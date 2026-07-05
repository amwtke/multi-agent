# QA 剧本:验收把关

触发时机:story 的全部任务过完合并闸 → 立即派 QA(与后续 dev 并行,不等整波)。QA 只验收不修码;验收依据只有 STORIES.md 的 AC,不看实现自我辩护。

## 验收流程

1. **干净起点**:从主干新 worktree、干净数据状态,严格照 README 步骤启动。README 写错/漏步骤本身就是缺陷。
2. **逐条 AC 实测**:每条 AC 按 Given(构造前置)→ When(真实执行动作)→ Then(观察断言)走一遍,记录"通过/失败+证据"。禁止抽查,禁止"看起来实现了"。错误路径 AC(非法输入/越权)必须真的发请求,不是读代码确认。
3. **story 级 E2E**(见下)。
4. **固化**:把稳定的验证写成 `tests/integration/` 下的自动化测试(起真实服务),交合并闸——让验收资产进 verify,防止后续波次回归。
5. **报告**:`docs/agent-team/qa-reports/<story>.md`——每条 AC 的判定与证据、E2E 记录(web 附截图路径)、缺陷清单。

## E2E 操作法

**web 项目(chrome-devtools MCP)**:
- `new_page` 打开目标页 → `take_snapshot` 拿可交互元素 → `fill`/`click` 走完整用户旅程(真实输入,含特殊字符如 `<script>` 与 Markdown 符号)
- 每个关键步骤后:`list_console_messages` 确认无 error;`list_network_requests` 确认无失败请求与意外 4xx/5xx
- `take_screenshot` 存证进 qa-reports/
- 下载类功能(导出文件):核对响应头与文件内容,不是只看按钮能点

**CLI/服务**:真实进程真实调用(curl/CLI 全参数组合),含并发写、重启后数据仍在(持久化实测)、错误码与错误体符合契约。

**通用**:E2E 走的是"用户旅程"不是"接口清单"——按 BA story 的角色视角连贯操作。

## 缺陷协议

格式:复现步骤(可机械重放)/预期(引用 AC 编号)/实际/疑似位置。流转:QA 提缺陷 → TL 定位归属任务 → 派修复(role-dev.md 修复模板,先写复现失败测试)→ QA **复验并回归相邻 AC**(修复最容易改坏隔壁)。缺陷清零 story 才置 accepted。

## 发布级验收(全部 story accepted 后)

- 干净环境冷启动照 README 一次成功,零手工补救
- 全旅程 E2E 扫荡(所有 story 的主旅程连起来跑,数据互相穿插)
- NFR 风险清单逐项核销(DECISIONS.md 里 TL 登记的每条风险,验证其缓解措施真实生效)
- 交付报告:每项证据 + 假设台账 + 已知限制。**没有证据的形容词("运行良好")不许出现。**
