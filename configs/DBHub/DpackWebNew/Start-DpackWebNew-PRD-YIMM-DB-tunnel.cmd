@echo off
chcp 65001 >nul
setlocal
rem PRD YIMM 数据库隧道；连接后请保持本窗口打开。
rem AWS 凭证仅用于 SSM 隧道，数据库密码由 DBHub 的 .env 提供。
title PRD YIMM 数据库隧道 - 25434
echo 正在检查 AWS 身份，环境：PRD YIMM，本地端口：25434
aws sts get-caller-identity --profile 426185718151_01.YIMM_Dev_PRD --region ap-southeast-3
if errorlevel 1 (
  echo AWS 凭证不可用，请按现有登录流程刷新该环境凭证后重试。
  pause
  exit /b 1
)
echo 正在建立隧道，请保持本窗口打开。
aws ssm start-session --profile 426185718151_01.YIMM_Dev_PRD --target i-0fb0f7ea17aba09ee --region ap-southeast-3 --document-name AWS-StartPortForwardingSessionToRemoteHost --parameters "host=rds-prd-dpackweb-yimm-pg-01.cluster-c9gwwcimcc5j.ap-southeast-3.rds.amazonaws.com,portNumber=5432,localPortNumber=25434"
echo 隧道已结束；如有报错，请检查凭证、网络及本地端口占用。
pause
endlocal
