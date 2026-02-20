#!/bin/sh
set -e

echo "Starting deployer container..."

echo "Waiting for local blockchain RPC..."
until wget -qO- http://blockchain:8545 > /dev/null 2>&1; do
  sleep 1
done

echo "RPC is up ✅"

echo "Compiling contracts..."
npm run compile

echo "Deploying contracts..."
npm run deploy

echo "Done ✅"
echo "Addresses saved in deployments/addresses.json"

# keep container alive so logs remain visible
tail -f /dev/null
