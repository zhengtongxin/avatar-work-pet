#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build/module-cache
run_suite() {
    local name="$1"; shift
    xcrun swiftc -swift-version 5 -module-cache-path build/module-cache "$@" -o "build/$name"
    "build/$name"
}
run_suite activity-tests Sources/ActivityLog.swift Tests/ActivityTests.swift
run_suite game-tests Sources/{GameLogic,AvatarCatalog,Reminders}.swift Tests/GameTests.swift
run_suite update-tests Sources/Updates.swift Tests/UpdateTests.swift
run_suite payroll-tests Sources/{SGHolidays,Payroll}.swift Tests/PayrollTests.swift
if [[ ${1:-} == --desktop ]]; then
    run_suite desktop-smoke Sources/{Lang,WelcomeGuide,SGHolidays,Payroll,MoyuWindow,AvatarCatalog,AvatarStore,Avatars,PetView,GameLogic,Games,Reminders}.swift Tests/DesktopSmoke.swift
fi
