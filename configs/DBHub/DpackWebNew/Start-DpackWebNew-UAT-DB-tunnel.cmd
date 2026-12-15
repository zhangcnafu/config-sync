@echo off
chcp 65001 >nul
setlocal
rem UAT（三个数据库共用） 数据库隧道；连接后请保持本窗口打开。
rem AWS 凭证仅用于 SSM 隧道，数据库密码由 DBHub 的 .env 提供。
title UAT（三个数据库共用） 数据库隧道 - 25435
echo 正在检查 AWS 身份，环境：UAT（三个数据库共用），本地端口：25435
aws sts get-caller-identity --profile 426185718151_11.YIMM_Dev_STG --region ap-southeast-3
if errorlevel 1 (
  echo AWS 凭证不可用，请按现有登录流程刷新该环境凭证后重试。
  pause
  exit /b 1
)
echo 正在建立隧道，请保持本窗口打开。
aws ssm start-session --profile 426185718151_11.YIMM_Dev_STG --target i-0e95f3a862295bee6 --region ap-southeast-3 --document-name AWS-StartPortForwardingSessionToRemoteHost --parameters "host=rds-stg-dpackweb-pg-01-instance-1.c9gwwcimcc5j.ap-southeast-3.rds.amazonaws.com,portNumber=5432,localPortNumber=25435"
echo 隧道已结束；如有报错，请检查凭证、网络及本地端口占用。
pause
endlocal
