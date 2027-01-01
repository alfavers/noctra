#!/usr/bin/env bats
load helper

@test "the internet test measures, keeps results and explains failures" {
  python3 "$ROOT/tests/test_speed.py"
}

@test "nothing is measured without being asked" {
  run noctra speed history
  [ "$status" -eq 0 ]
  run noctra speed unknown
  [ "$status" -eq 2 ]
}
