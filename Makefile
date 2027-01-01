#
#  Author: Hari Sekhon
#  Date: 2016-01-17 12:56:53 +0000 (Sun, 17 Jan 2016)
#
#  vim:ts=4:sts=4:sw=4:noet
#
#  https://github.com/HariSekhon/Configs
#
#  If you're using my code you're welcome to connect with me on LinkedIn and optionally send me feedback
#
#  https://www.linkedin.com/in/HariSekhon
#

# Spliced off from HariSekhon/DevOps-Bash-tools

REPO := HariSekhon/Configs

CODE_FILES := $(shell git ls-files | grep -E -e '\.sh$$' -e '\.py$$' | sort)

.PHONY: link
link:
	@setup/link.sh

.PHONY: unlink
unlink:
	@setup/unlink.sh

.PHONY: sync
sync:
	@setup/sync_configs_to_adjacent_repos.sh
