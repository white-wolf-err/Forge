#!/usr/bin/env bash

echo "Draining battery safely..."
echo "Press Ctrl+C to stop."

while true; do
  yes > /dev/null &
  PIDS+=($!)
  sleep 0.2
done
