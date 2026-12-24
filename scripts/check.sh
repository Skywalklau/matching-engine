#!/usr/bin/env bash
# Build and test. This is exactly what GitHub runs.
#
#   ./scripts/check.sh              run every check
#   ./scripts/check.sh release      run one: release, debug, asan or tsan
set -euo pipefail
cd "$(dirname "$0")/.."

presets=("$@")
if [ ${#presets[@]} -eq 0 ]; then presets=(release debug asan tsan); fi

case "$(uname -s)" in
    Linux) system=Linux ;;
    *)     system=Windows ;;
esac

for preset in "${presets[@]}"; do
    echo "=== $preset ==="

    # GCC 13's thread checker can crash at startup when Linux randomises memory
    # addresses heavily, so turn that off for this check only.
    run=()
    if [ "$preset" = tsan ]; then run=(setarch "$(uname -m)" -R); fi

    cmake --preset "$preset"
    # The build also runs the test program, to list its tests.
    "${run[@]}" cmake --build --preset "$preset"
    # Fail if no tests are found, so an empty run can never look like a pass.
    "${run[@]}" ctest --test-dir "build/$system-$preset" \
        --output-on-failure --no-tests=error --timeout 120 -j 4
done

echo "All checks passed: ${presets[*]}"
