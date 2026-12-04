#!/bin/bash

URL="${1:-http://localhost:3000/health}"

if curl -fs "$URL" > /dev/null; then
  echo "PASSED"
  exit 0
else
  echo "FAILED"
  exit 1
fi