# 计算工具基础

[返回首页](../README.md) · [接着阅读：LLM 与 Coding Agent](../02_LLM与Coding_Agent/README.md)

学习范围：**全员基础**。重点是能够理解 Agent 操作的对象、看懂常见脚本和日志，并与计算环境正确交互。复杂程序开发随实际课题学习。

## 知识清单

| 工具 | 需要了解的内容 | 初期可暂缓的内容 |
| --- | --- | --- |
| Python | 变量与类型、列表与字典、判断与循环、函数、模块、文件读写、异常、虚拟环境；NumPy 数组与维度、基本绘图 | 复杂继承体系、元编程、性能优化和软件框架设计 |
| Git | 仓库、工作区、提交、差异、历史、拉取推送、分支、冲突的基本含义、恢复、忽略规则 | 复杂历史重写、底层对象与大型协作策略 |
| Linux | 绝对与相对路径、文件操作、通配符、权限、进程、环境变量、管道与重定向、SSH/SCP、日志 | 系统管理、内核、复杂 Shell 编程 |
| Slurm | 登录与计算节点、分区、CPU/GPU/内存/时间、任务提交与状态、取消、输出日志 | 调度器部署、集群管理员配置 |

Python 尤其要理解数组形状、单位和文件来源。Git 要理解每次变更保存了什么，恢复操作影响哪些文件。Linux 要知道当前所在目录、命令影响范围以及报错来自哪个环境。

Slurm 常见命令包括 `sbatch`、`squeue`、`sacct` 和 `scancel`。命令的基本用途可查官方资料，账号、分区、资源限制和脚本头部以本组集群为准。

## 学习深度

| 内容 | 硕士 | 博士 |
| --- | --- | --- |
| Python | 看懂常见数据处理脚本、函数调用和报错；理解输入输出 | 在此基础上理解研究程序的结构、数据流与关键实现；按课题深入 |
| Git | 理解版本保存、差异查看与基本协作 | 能判断代码、参数和结果的版本关系，理解多人或 Agent 修改的追溯要求 |
| Linux | 理解远程登录、文件传输和任务日志 | 理解环境、进程和权限对计算可复现性的影响 |
| Slurm | 理解任务资源与状态，识别常见失败原因 | 理解资源选择、并行设置及批量计算对研究流程的影响 |

工具基础的范围对硕士与博士基本一致。博士的深入体现在研究流程判断，不以掌握复杂编程技巧为统一要求。

## 参考资料与推荐范围

| 资料 | 语言与形式 | 推荐阅读范围 | 用法 |
| --- | --- | --- | --- |
| [程组 Wiki](https://wiki.cheng-group.net/) | 中文，教程 | 新生培训中的 Linux、Python 和 NumPy；Git、SSH/SCP、集群与备份栏目 | 中文主入口；集群配置只作理解参考 |
| [Python 官方中文教程](https://docs.python.org/zh-cn/3/tutorial/) | 中文，手册 | Python 速览、控制流、数据结构、模块、输入输出、错误与异常、虚拟环境 | 基本概念查阅；官方教程预设一些编程基础，零基础可先看上方中文入门 |
| [Pro Git 中文版](https://git-scm.com/book/zh/v2) | 中文，在线书 | 起步、Git 基础、Git 分支中的基础操作；遇到协作需要再看远程仓库 | Git 主资料，不要求通读 |
| [MIT Missing Semester](https://missing.csail.mit.edu/) | 英文，课程与视频 | Shell、命令行环境、版本控制相关主题；选择对应年份的基础内容 | Linux 与工具理解的补充 |
| [Slurm Quick Start User Guide](https://slurm.schedmd.com/quickstart.html) | 英文，官方指南 | 用户命令、批处理脚本、任务状态与资源请求 | Slurm 主资料 |

### 中文入门与交互式练习（补充资料）

以下资料适合没有编程基础、需要快速熟悉科研计算工具的同学。Python 两份入门教程任选其一即可，遇到具体语法再查其他资料；已有编程经验的同学无须从头阅读。NumPy、Pandas 和绘图可结合实际数据处理任务按需学习。

| 资料 | 语言与形式 | 推荐阅读范围 | 用法 |
| --- | --- | --- | --- |
| [W3School Python 教程](https://www.w3school.com.cn/python/index.asp) | 中文，在线教程与交互示例 | 基本数据类型、条件判断、循环、函数和文件操作 | 零基础入门，可从网页示例开始练习 |
| [菜鸟教程：Python 3](https://www.runoob.com/python3/python3-tutorial.html) | 中文，在线教程 | 基础语法、数据结构、函数、模块、输入输出、错误处理与虚拟环境 | Python 的另一入门选择；按需查询语法 |
| [菜鸟教程：NumPy](https://www.runoob.com/numpy/numpy-tutorial.html) | 中文，在线教程 | 数组形状、数据类型、索引与切片、广播、数组运算及基础线性代数 | 已有 Python 基础后学习；用于数值计算和模型数据准备 |
| [W3School Pandas 教程](https://www.w3school.com.cn/pandas/index.asp) | 中文，在线教程与示例 | Series、DataFrame、CSV 读写、数据选择与缺失值处理 | 按课题需要学习表格与实验数据处理 |
| [菜鸟教程：Matplotlib](https://www.runoob.com/matplotlib/matplotlib-tutorial.html) | 中文，在线教程 | 折线图、散点图、坐标轴、图例与多子图 | 已有 Python 基础；用于实验与仿真结果可视化 |
| [菜鸟教程：Linux](https://www.runoob.com/linux/linux-tutorial.html) | 中文，在线教程 | 系统目录、文件操作、权限、远程登录与常用命令 | Linux 零基础入门；不必学习系统管理或服务器部署 |
| [菜鸟教程：Shell](https://www.runoob.com/linux/linux-shell.html) | 中文，Bash 入门教程 | 变量、参数、条件判断、循环、输入输出重定向 | 学过 Linux 基本命令后阅读；帮助理解批处理脚本 |
| [菜鸟教程：Git](https://www.runoob.com/git/git-tutorial.html) | 中文，在线教程 | 工作区、暂存区、版本库、提交历史、分支和远程仓库 | 零基础入门；与 Pro Git 中文版配合使用 |
| [Learn Git Branching](https://learngitbranching.js.org/?locale=zh_CN) | 中文，交互练习 | 基础提交、分支、合并及远程仓库概念 | Git 入门后在模拟仓库中练习，不影响实际科研仓库 |
| [上海交通大学 Slurm 作业调度系统](https://docs.hpc.sjtu.edu.cn/job/slurm.html) | 中文，高校超算平台手册 | 基本批处理脚本、CPU/GPU 资源、作业提交与状态查询 | Slurm 中文入门与脚本示例；具体配置不可直接照搬 |
| [中国科学技术大学 Slurm 作业调度系统](https://scc.ustc.edu.cn/zlsc/user_doc/html/slurm/slurm.html) | 中文，高校超算平台手册 | `srun`、`sbatch`、`salloc`、`squeue`、`scancel` 等常用操作及资源请求 | Slurm 命令查询与进阶补充；以本组集群规定为准 |

建议先掌握 Python 基础和 Linux 常用命令，再按实际需求学习数据处理、Git 协作与 Shell 脚本。接触集群时重点理解登录节点和计算节点的区别、任务脚本的资源请求、日志及任务状态。不要在未确认集群规定的情况下直接照搬其他高校的分区、账号、资源配额或软件加载命令。

新增资料入口及上述主题范围核对日期：2026-12-27。未逐一运行所有示例；具体 API、参数和软件版本以相应官方文档及实际环境为准。

## 与 Coding Agent 的关系

Agent 可以帮助编写脚本和提交文件，但学生需要理解文件路径、命令用途、资源请求和日志结果。运行前应知道所用环境；运行后应能区分语法错误、环境问题、资源不足和科学模型问题。

## 待组内补充

集群登录方式、账号申请、分区及配额、推荐软件环境、任务脚本说明、存储与备份位置。当前初稿不填写未经确认的地址或配置。

资料入口核对日期：2026-10-12。
