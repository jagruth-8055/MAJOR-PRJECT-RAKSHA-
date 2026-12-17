@echo off
cd /d "%~dp0.."
node tooling\serve-build.js 4173 build\web > server.log 2> server.err
