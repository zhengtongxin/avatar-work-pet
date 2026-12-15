#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build/module-cache
run_suite() {
    local name="$1"; shift
    xcrun swiftc -swift-version 5 -module-cache-path build/module-cache "$@" -o "build/$name"
    "build/$name"
}
run_suite shift-tests Sources/Shift.swift Tests/main.swift
run_suite activity-tests Sources/ActivityLog.swift Tests/ActivityTests.swift
run_suite payroll-tests Sources/{SGHolidays,Payroll}.swift Tests/PayrollTests.swift
if [[ ${1:-} == --desktop ]]; then
    run_suite desktop-smoke Sources/{SGHolidays,Payroll,MoyuWindow,PetView}.swift Tests/DesktopSmoke.swift
fi
