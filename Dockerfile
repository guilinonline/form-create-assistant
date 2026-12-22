# form-create-assistant —— 表单设计器 AI 助理服务镜像
#
# 定位(部署文档六):独立 Node 服务,设计器 AI 面板经平台网关代理访问;
# 3001 仅对平台代理可达(docker run -p 127.0.0.1:3001:3001 绑宿主回环,
# 镜像内监听 0.0.0.0——回环语义由端口映射保证,容器内无需保真实现)。
#
# 构建与推送(与 cv-agent-runtime 同款流水线;117 无外网,镜像经内网 Registry 分发):
#   docker build -t guilin2014/form-create-assistant:<tag> .
#   docker tag  guilin2014/form-create-assistant:<tag> image.tanzhishuke.com/guilin2014/form-create-assistant:<tag>
#   docker push image.tanzhishuke.com/guilin2014/form-create-assistant:<tag>
#   → 目标机 docker pull + docker run(见部署文档六章/run 命令示例)
#
# 运行配置全部经 -e 环境变量注入(密钥不落盘;dotenv 不装 .env 文件时直通):
#   HOST=0.0.0.0             镜像内固定监听全部网卡(对外收缩靠 -p 回环绑定)
#   PORT=3001                服务端口
#   TRUSTED_IPS=             可信来源 IP 白名单(填 docker 网桥网关,通常 172.17.0.1;
#                            平台代理经 -p 转发后 assistant 看到的来源=网关 IP)
#   INTERNAL_TOKEN=          共享密钥(与平台 yaml formAssistant.token 一致;不设=拒绝所有)
#   AGENT_API=               OpenAI 兼容网关地址(sub2api)
#   DEFAULT_TOKEN=           llm 网关密钥(仅服务端持有)
#   DEFAULT_AGENT=other / DEFAULT_MODEL=<名> / DEFAULT_UI_FRAMEWORK=ant-design-vue【必设】
#
# 说明:tsx 在 devDependencies,容器内全量安装不裁 dev(--production 裁掉会起不来);
#       服务极小(无状态/无数据库),全量装代价可忽略。tsx 直跑 TS 与裸机 pnpm start 同形态,
#       不做 tsc 预编译(改代码重启即生效,零构建步骤)。

FROM node:22-alpine

LABEL maintainer="cvyun-platform" \
      description="FormCreate AI 表单助理(表单设计器自然语言生成表单规则)"

WORKDIR /app

# corepack 启用 pnpm(node22 自带 corepack,pin 版本随 packageManager 字段或 latest)
RUN corepack enable

# 依赖层先装(锁文件先行,源码变更不触发重装)
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

# 源码层(SYSTEM_PROMPT.md 在 src/service/ 内,随源码 COPY——chat.ts 按 __dirname 相对读取)
COPY src ./src

ENV HOST=0.0.0.0 \
    PORT=3001 \
    NODE_ENV=production

EXPOSE 3001

# tsx 运行时直跑 TS(与裸机 pnpm start 同形态)
CMD ["pnpm", "start"]
