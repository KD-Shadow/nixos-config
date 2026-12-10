# SPDX-License-Identifier: GPL-3.0-or-later
#
# Ported from dhrruvsharma/shell:
#   https://github.com/dhrruvsharma/shell/blob/main/quickshell/scripts/manga_server.py
# The port and its changes: Copyright (C) 2026 dhrruvsharma,
# GPL-3.0-or-later. See LICENSE file.
#
# The Luau panel is ported from the Quickshell/QML plugins in dhrruvsharma/shell.
# The original UI code is (c) 2026 dhrruvsharma and is used with permission.
# The Noctalia plugin is (c) 2026 deadduck-9.
#
import os, sys

import os, sys

# Taken from dhrruvsharma/shell:
#   https://github.com/dhrruvsharma/shell/blob/main/quickshell/scripts/novel_server/main.py
#
# Unmodified from upstream except for this header.
#
# This file is distributed under the GNU General Public License, version 3
# or (at your option) any later version. See the LICENSE file.
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from server import run
run()