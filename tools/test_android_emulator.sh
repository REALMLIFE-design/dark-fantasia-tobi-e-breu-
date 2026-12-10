#!/usr/bin/env bash
set -euo pipefail
: "${PROJECT_PATH:?PROJECT_PATH precisa apontar para o projeto Godot}"
: "${RUNNER_TEMP:?RUNNER_TEMP precisa estar definido pelo GitHub Actions}"
PACKAGE_ID="com.tobiebreu.darkworld3d"
APK_PATH="$PROJECT_PATH/build/TobiEBreu.apk"
LOG_PATH="$RUNNER_TEMP/android-launch.log"
CRASH_LOG_PATH="$RUNNER_TEMP/android-crash-buffer.log"
FAILURE_LOG_PATH="$RUNNER_TEMP/android-launch-failure.log"
STARTUP_WAIT="${TOBI_TEST_SLEEP_SECONDS:-60}"
INTERACTION_WAIT="${TOBI_TEST_POST_TAP_SECONDS:-20}"
[[ -s "$APK_PATH" ]] || { echo "ERRO: APK não encontrado em $APK_PATH"; exit 1; }
adb wait-for-device
for attempt in $(seq 1 60); do
  BOOT_STATE="$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)"
  [[ "$BOOT_STATE" == "1" ]] && break
  sleep 2
done
[[ "${BOOT_STATE:-}" == "1" ]] || { echo "ERRO: Android não terminou o boot"; exit 1; }
adb logcat -c || true
adb shell wm size 1280x720 >/dev/null 2>&1 || true
INSTALL_TIMEOUT_SECONDS="${TOBI_TEST_INSTALL_TIMEOUT_SECONDS:-420}"
install_ok=false
if timeout "$INSTALL_TIMEOUT_SECONDS" adb install -r --streaming "$APK_PATH"; then
  install_ok=true
else
  echo "Instalação ADB por streaming falhou; tentando modo tradicional."
  if timeout "$INSTALL_TIMEOUT_SECONDS" adb install -r --no-streaming "$APK_PATH"; then
    install_ok=true
  fi
fi
[[ "$install_ok" == "true" ]] || { echo "ERRO: não foi possível instalar o APK"; exit 1; }
adb shell am force-stop "$PACKAGE_ID" || true
adb shell monkey -p "$PACKAGE_ID" -c android.intent.category.LAUNCHER 1
sleep "$STARTUP_WAIT"
APP_PID="$(adb shell pidof "$PACKAGE_ID" 2>/dev/null | tr -d '\r' || true)"
if [[ -z "$APP_PID" ]]; then
  adb logcat -d -t 3000 > "$FAILURE_LOG_PATH" || true
  cat "$FAILURE_LOG_PATH"
  echo "ERRO: o jogo fechou antes de permanecer aberto"
  exit 1
fi
# A validação do APK não depende de um patch PCK opcional ou de rede externa.
adb logcat -d -v threadtime -t 8000 > "$LOG_PATH" || true
# The Android immersive-mode confirmation is a native system overlay.
# Detect it through the accessibility tree before tapping its "GOT IT" button;
# never tap the Friends/Google menu item when the overlay is absent.
WINDOW_XML_PATH="$RUNNER_TEMP/android-window.xml"
if timeout 20 adb shell uiautomator dump /sdcard/darkworld-window.xml >/dev/null 2>&1   && timeout 10 adb pull /sdcard/darkworld-window.xml "$WINDOW_XML_PATH" >/dev/null 2>&1; then
  if grep -qi "GOT IT" "$WINDOW_XML_PATH"; then
    echo "Android immersive-mode hint detected; dismissing it."
    adb shell input tap 920 528
    sleep 1
    if timeout 20 adb shell uiautomator dump /sdcard/darkworld-window.xml >/dev/null 2>&1       && timeout 10 adb pull /sdcard/darkworld-window.xml "$WINDOW_XML_PATH" >/dev/null 2>&1       && grep -qi "GOT IT" "$WINDOW_XML_PATH"; then
      echo "ERRO: o aviso nativo de tela cheia continuou aberto"
      exit 1
    fi
  fi
else
  echo "ERRO: não foi possível verificar a árvore de acessibilidade Android"
  exit 1
fi
# O primeiro acesso abre o login. O layout Android é horizontal:
# convidado fica no centro da coluna direita; depois, a primeira opção do menu inicia a aventura.
wait_for_marker() {
  local marker="$1"
  local timeout_seconds="$2"
  for attempt in $(seq 1 "$timeout_seconds"); do
    if adb logcat -d -t 12000 2>/dev/null | grep -Fq "$marker"; then
      return 0
    fi
    APP_PID="$(adb shell pidof "$PACKAGE_ID" 2>/dev/null | tr -d '\\r' || true)"
    [[ -n "$APP_PID" ]] || return 1
    sleep 1
  done
  return 1
}
assert_game_running() {
  APP_PID="$(adb shell pidof "$PACKAGE_ID" 2>/dev/null | tr -d '\\r' || true)"
  [[ -n "$APP_PID" ]] || { echo "ERRO: o jogo fechou depois da interação inicial"; exit 1; }
}
if ! wait_for_marker "DARK_WORLD_LOGIN_GATE_READY" 30; then
  adb logcat -d -t 5000 > "$FAILURE_LOG_PATH" || true
  cat "$FAILURE_LOG_PATH"
  echo "ERRO: a tela de login não ficou pronta"
  exit 1
fi
adb shell input tap 640 423
assert_game_running
if ! wait_for_marker "DARK_WORLD_LEGEND_BOOT_READY" 30; then
  adb logcat -d -t 8000 > "$FAILURE_LOG_PATH" || true
  cat "$FAILURE_LOG_PATH"
  echo "ERRO: não foi possível abrir o menu após entrar como convidado"
  exit 1
fi
# Save a genuine screenshot of the game's first menu before entering the world.
sleep 2
adb exec-out screencap -p > "$RUNNER_TEMP/android-menu.png"
[[ -s "$RUNNER_TEMP/android-menu.png" ]] || { echo "ERRO: captura do menu vazia"; exit 1; }
adb shell input tap 640 256
assert_game_running
# O mundo só passa quando o marcador é emitido após a construção da cena 3D.
if ! wait_for_marker "TOBI_BREU_WORLD_READY" 180; then
  adb logcat -d -t 12000 > "$FAILURE_LOG_PATH" || true
  cat "$FAILURE_LOG_PATH"
  echo "ERRO: o mundo 3D não terminou de carregar em 180 segundos"
  exit 1
fi
# Avança as quatro páginas da introdução para validar também a entrada na gameplay.
# Cada toque só é enviado depois que a página correspondente apareceu: em
# aparelhos/drivers lentos (Vulkan por software) toques enviados durante o
# fade-in eram descartados e a introdução nunca terminava.
sleep 2
for page in 1 2 3 4; do
  if adb logcat -d -t 12000 2>/dev/null | grep -Fq "TOBI_BREU_BOOT_READY"; then
    break
  fi
  if ! wait_for_marker "TOBI_BREU_INTRO_PAGE_READY=$page" 60; then
    if adb logcat -d -t 12000 2>/dev/null | grep -Fq "TOBI_BREU_BOOT_READY"; then
      break
    fi
    adb logcat -d -t 12000 > "$FAILURE_LOG_PATH" || true
    cat "$FAILURE_LOG_PATH"
    echo "ERRO: a introdução não chegou à página $page"
    exit 1
  fi
  sleep 1
  if [[ "$page" == "1" ]]; then
    # Prova visual da introdução: a captura acontece depois do fade-in da
    # primeira página, antes do toque que a avança.
    adb exec-out screencap -p > "$RUNNER_TEMP/android-intro.png" || true
    [[ -s "$RUNNER_TEMP/android-intro.png" ]] || { echo "ERRO: captura da introdução vazia"; exit 1; }
  fi
  adb shell input tap 640 653
  sleep 1
  assert_game_running
done
if ! wait_for_marker "TOBI_BREU_BOOT_READY" 45; then
  adb logcat -d -t 12000 > "$FAILURE_LOG_PATH" || true
  cat "$FAILURE_LOG_PATH"
  echo "ERRO: a introdução não terminou e a gameplay não ficou pronta"
  exit 1
fi
# Só considerar a demo aprovada quando a cena 3D terminar de montar.
# O processo ficar aberto não basta: esperamos o marcador emitido pelo mundo.
world_ready=false
for attempt in $(seq 1 90); do
  if adb logcat -d -t 12000 2>/dev/null | grep -Fq "TOBI_BREU_WORLD_READY"; then
    world_ready=true
    break
  fi
  APP_PID="$(adb shell pidof "$PACKAGE_ID" 2>/dev/null | tr -d '\r' || true)"
  if [[ -z "$APP_PID" ]]; then
    break
  fi
  sleep 1
done
APP_PID="$(adb shell pidof "$PACKAGE_ID" 2>/dev/null | tr -d '\r' || true)"
if [[ -z "$APP_PID" ]]; then
  adb logcat -d -t 5000 > "$FAILURE_LOG_PATH" || true
  cat "$FAILURE_LOG_PATH"
  echo "ERRO: o jogo fechou depois da interação inicial"
  exit 1
fi
if [[ "$world_ready" != "true" ]]; then
  adb logcat -d -t 12000 > "$FAILURE_LOG_PATH" || true
  cat "$FAILURE_LOG_PATH"
  echo "ERRO: o mundo 3D não terminou de carregar em 90 segundos"
  exit 1
fi
# World-ready only means construction finished. Na primeira vez a introdução
# já inicia a aventura automaticamente; em visitas seguintes o menu pausado
# pede o toque em JOGAR.
if ! adb logcat -d -t 12000 2>/dev/null | grep -Fq "TOBI_BREU_GAME_STARTED"; then
  adb shell input tap 640 340
  assert_game_running
fi
if ! wait_for_marker "TOBI_BREU_GAME_STARTED" 30; then
  adb logcat -d -t 12000 > "$FAILURE_LOG_PATH" || true
  cat "$FAILURE_LOG_PATH"
  echo "ERRO: o botão JOGAR não iniciou a aventura"
  exit 1
fi
# Captura limpa do mundo 3D logo ao entrar na gameplay (antes de mover/atacar).
# O Vulkan por software do emulador roda a poucos quadros por segundo; esperar
# apenas 2s pegava o quadro do fade da introdução em vez do mundo já limpo.
sleep 45
adb exec-out screencap -p > "$RUNNER_TEMP/android-world-start.png" || true
# Exercise live gameplay controls: move with the joystick, then use the sword.
adb shell input swipe 150 600 205 600 700
assert_game_running
adb shell input tap 1165 616
assert_game_running
sleep 3
adb logcat -d -v threadtime -t 12000 > "$LOG_PATH" || true
adb logcat -b crash -d -v threadtime > "$CRASH_LOG_PATH" 2>/dev/null || true
# Diagnóstico de renderização: mantém as mensagens do Godot no log do CI para
# investigar tela branca, shaders e câmera sem precisar de aparelho físico.
echo "TOBI_BREU_LOGCAT_DIAGNOSTIC_BEGIN"
grep -aEi "TOBI_BREU|godot|shader|script error|parse error|ERROR:|background|sky|camera" "$LOG_PATH" \
  | grep -av "Nonexistent 'bool' constructor" | tail -160 || true
echo "TOBI_BREU_LOGCAT_DIAGNOSTIC_END"
RESUMED_ACTIVITY="$(adb shell dumpsys activity activities 2>/dev/null | tr -d '\r' || true)"
if [[ -n "$RESUMED_ACTIVITY" ]] && ! grep -E "mResumedActivity.*$PACKAGE_ID|topResumedActivity.*$PACKAGE_ID" <<< "$RESUMED_ACTIVITY"; then
  echo "$RESUMED_ACTIVITY"
  echo "ERRO: o jogo não permaneceu em primeiro plano"
  tail -n 160 "$LOG_PATH" || true
  exit 1
fi
# O buffer crash pode conter falhas de serviços do próprio emulador (ex.: Bluetooth).
# Só reprovar quando o PID ou o nome do processo do jogo aparecer literalmente.
if grep -Fq "pid $APP_PID (" "$CRASH_LOG_PATH" \
  || grep -Fq "pid: $APP_PID," "$CRASH_LOG_PATH" \
  || grep -Fq ">>> $PACKAGE_ID <<<" "$CRASH_LOG_PATH" \
  || grep -Fq "Process: $PACKAGE_ID" "$CRASH_LOG_PATH" \
  || grep -Fq "Process $PACKAGE_ID has died" "$LOG_PATH" "$CRASH_LOG_PATH"; then
  echo "ERRO: falha fatal no processo Android do jogo (PID $APP_PID)"
  cat "$CRASH_LOG_PATH" || true
  exit 1
fi
adb exec-out screencap -p > "$RUNNER_TEMP/android-world.png"
[[ -s "$RUNNER_TEMP/android-world.png" ]] || { echo "ERRO: captura do jogo vazia"; exit 1; }
echo "TOBI_BREU_ANDROID_SCREENSHOT=$RUNNER_TEMP/android-world.png"
echo "TOBI_BREU_ANDROID_INTERACTION_OK pid=$APP_PID"
