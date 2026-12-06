#!/bin/bash
set -e
cd "$(dirname "$0")"
mkdir -p backups
FILE="backups/jenkins_backup_$(date +%Y-%m-%d_%H-%M).tar.gz"
tar czf "$FILE" --exclude=./workspace --exclude=./caches --exclude=./war --exclude=./.cache -C jenkins_home .
echo "$(date '+%F %T') created $FILE ($(du -h "$FILE" | cut -f1))"

ls -1t backups/jenkins_backup_*.tar.gz | tail -n +8 | xargs -r rm --
