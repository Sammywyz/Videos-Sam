@echo off
cd /d "%~dp0"
echo Instalando o edge-tts (so na primeira vez)...
py -m pip install --user edge-tts || python -m pip install --user edge-tts
echo Gerando o narrador (voz Antonio)...
py gerar_narrador.py || python gerar_narrador.py
echo.
echo Manda o arquivo narrador_antonio.zip desta pasta no chat do Claude.
pause
