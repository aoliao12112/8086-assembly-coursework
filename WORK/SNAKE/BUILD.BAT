@echo off
echo Snake build log > BUILD.LOG
echo [1/6] Assemble main module... >> BUILD.LOG
masm snake.asm; >> BUILD.LOG
if errorlevel 1 goto failed
echo [2/6] Assemble game module... >> BUILD.LOG
masm game.asm; >> BUILD.LOG
if errorlevel 1 goto failed
echo [3/6] Assemble input module... >> BUILD.LOG
masm input.asm; >> BUILD.LOG
if errorlevel 1 goto failed
echo [4/6] Assemble timer module... >> BUILD.LOG
masm timer.asm; >> BUILD.LOG
if errorlevel 1 goto failed
echo [5/6] Assemble drawing module... >> BUILD.LOG
masm draw.asm; >> BUILD.LOG
if errorlevel 1 goto failed
echo [6/6] Link executable... >> BUILD.LOG
link snake.obj+game.obj+input.obj+timer.obj+draw.obj,snake.exe,snake.map; >> BUILD.LOG
if errorlevel 1 goto failed
echo BUILD SUCCESSFUL >> BUILD.LOG
goto end

:failed
echo BUILD FAILED >> BUILD.LOG

:end
