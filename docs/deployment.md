# Web服务部署操作手册

## 1. 部署环境

操作系统：Ubuntu 24.04

部署节点：ops-node01

部署方式：Jenkins Pipeline + Docker Compose

## 2. 环境依赖

需要安装以下工具：

- Git
- Docker Engine
- Docker Compose V2
- Bash
- curl
- Python 3
- Jenkins
- Java 21

## 3. 部署前检查

### 检查主机

```bash
hostname
hostname -I
```

### 检查系统资源

```bash
free -h
df -h /
uptime
```

### 检查Docker服务

```bash
systemctl is-active docker
docker ps
docker compose version
```

### 检查Jenkins服务

```bash
systemctl is-active jenkins
sudo -u jenkins docker ps
```

### 检查当前服务版本

```bash
docker inspect ops-web \
  --format '{{.Config.Image}}'
```

首次部署没有旧容器时，可以跳过当前版本检查。

### 检查项目配置

在项目根目录执行：

```bash
./scripts/validate.sh
docker compose config
```

## 4. 手动部署

仅用于独立实验或经过确认的人工发布。

### 获取项目

```bash
git clone <仓库地址>
cd jenkins-docker-cicd
```

### 检查脚本

```bash
chmod +x scripts/*.sh

for file in scripts/*.sh; do
    bash -n "$file" || break
done
```

确认全部脚本语法正确后继续。

### 检查版本文件

```bash
cat web/version.json
```

确认版本为manual-v2后构建对应镜像。

### 构建镜像

```bash
docker build -t ops-web:manual-v2 .
```

### 执行部署

```bash
./scripts/deploy.sh ops-web:manual-v2
```

### 验证部署

```bash
docker compose ps

./scripts/smoke-test.sh \
  http://127.0.0.1:8135 \
  manual-v2
```

## 5. Jenkins自动化部署

### 提交代码

```bash
git status
git diff
git add <本次修改的文件>
git commit -m "feat: update web service"
git push
```

### 触发流水线

1. 登录Jenkins。
2. 进入ops-web-cicd任务。
3. 点击Build Now。
4. 查看Console Output。
5. 确认所有流水线阶段通过。

### 验证正式容器

```bash
docker inspect ops-web \
  --format '{{.Config.Image}}'

docker inspect ops-web \
  --format '{{.State.Health.Status}}'
```

预期健康状态为healthy。

### 验证HTTP服务

```bash
curl -i http://127.0.0.1:8135/health

curl -fsS http://127.0.0.1:8135/version.json
```

## 6. 部署成功标准

- Jenkins流水线执行成功。
- 正式容器正常运行。
- Docker健康状态为healthy。
- 健康接口返回HTTP 200及ok。
- 版本接口与Jenkins构建版本一致。
- 临时测试容器已经清理。
- 发布结果已经归档。

## 7. 部署失败处理

1. 确认第一个失败的流水线阶段。
2. 查看Console Output中的具体错误。
3. 检查诊断信息及容器日志。
4. 确认正式服务是否受到影响。
5. 检查是否已经完成自动回滚。
6. 必要时按照回滚手册进行人工恢复。
7. 修复问题后重新发布。

## 8. 注意事项

- 禁止未经确认删除旧版本镜像。
- 禁止同时执行人工部署和Jenkins部署。
- 禁止将密码和令牌提交到Git。
- 禁止直接修改Jenkins工作空间作为永久修复。
- 发布前应确认存在可靠的恢复方案。
- 不带镜像变量执行Compose更新可能恢复默认镜像。
