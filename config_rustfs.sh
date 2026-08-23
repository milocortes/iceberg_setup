#!/bin/bash
# 1.- Host Requirements
# Local path data/rustfs/data (or custom path) for mounting object data
# Create data and logs
mkdir -p ./data/rustfs/{data,logs}

# 2.- Configuration File Preparation
# Change the owner of these directories
sudo chown -R 10001:10001 ./data/rustfs/{data,logs}
