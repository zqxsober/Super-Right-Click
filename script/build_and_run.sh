#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-run}"
APP_NAME="Super Right Click"
SCHEME_NAME="SuperRightClick"
BUNDLE_ID="com.zqxsober.SuperRightClick"
CONFIGURATION="${CONFIGURATION:-Debug}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_PATH="$ROOT_DIR/SuperRightClick.xcodeproj"
DERIVED_DATA_PATH="$ROOT_DIR/build/DerivedData"
APP_BUNDLE="$DERIVED_DATA_PATH/Build/Products/$CONFIGURATION/$APP_NAME.app"

pkill -x "$APP_NAME" >/dev/null 2>&1 || true

if command -v xcodegen >/dev/null 2>&1; then
    xcodegen generate --spec "$ROOT_DIR/project.yml" >/dev/null
elif [[ ! -d "$PROJECT_PATH" ]]; then
    echo "xcodegen is required because SuperRightClick.xcodeproj is missing" >&2
    exit 1
else
    echo "xcodegen not found; using the checked-in SuperRightClick.xcodeproj" >&2
fi

xcodebuild \
    -project "$PROJECT_PATH" \
    -scheme "$SCHEME_NAME" \
    -configuration "$CONFIGURATION" \
    -derivedDataPath "$DERIVED_DATA_PATH" \
    CODE_SIGNING_ALLOWED="${CODE_SIGNING_ALLOWED:-YES}" \
    CODE_SIGNING_REQUIRED="${CODE_SIGNING_REQUIRED:-NO}" \
    CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}" \
    build

open_app() {
    /usr/bin/open -n "$APP_BUNDLE"
}

case "$MODE" in
    run)
        open_app
        ;;
    --debug|debug)
        open_app
        sleep 1
        APP_PID="$(pgrep -n -x "$APP_NAME" || true)"
        if [[ -z "$APP_PID" ]]; then
            echo "Unable to locate running $APP_NAME process" >&2
            exit 1
        fi
        lldb -p "$APP_PID"
        ;;
    --logs|logs)
        open_app
        /usr/bin/log stream --info --style compact --predicate "process == \"$APP_NAME\""
        ;;
    --telemetry|telemetry)
        open_app
        /usr/bin/log stream --info --style compact --predicate "subsystem == \"$BUNDLE_ID\""
        ;;
    --verify|verify)
        open_app
        sleep 1
        pgrep -x "$APP_NAME" >/dev/null
        echo "$APP_NAME launched successfully"
        ;;
    *)
        echo "usage: $0 [run|--debug|--logs|--telemetry|--verify]" >&2
        exit 2
        ;;
esac
