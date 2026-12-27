#!/usr/bin/env python3
"""Writes Google Play release notes for a version from CHANGELOG.md.

Usage: python3 tool/play_release_notes.py VERSION [OUTPUT_FILE]

Lists the features, fixes and performance improvements, in changelog order, as
plain text. Google Play allows 500 characters, so what doesn't fit is left out.
"""
import re
import sys
from pathlib import Path

CHANGELOG = Path(__file__).resolve().parent.parent / 'CHANGELOG.md'
LIMIT = 500
SECTIONS = {'Features', 'Bug Fixes', 'Performance Improvements'}
FALLBACK = 'Bug fixes and improvements.'
MORE = '…and more.'


def entries(changelog, version):
    """The user-facing changes of [version], without Markdown."""
    in_version = False
    section = None
    result = []
    for line in changelog.splitlines():
        if line.startswith('## '):
            in_version = line.split()[1] == version
            section = None
        elif line.startswith('### '):
            section = line[4:].strip()
        elif in_version and section in SECTIONS and line.startswith(' - '):
            result.append(clean(line[3:]))
    return result


def clean(entry):
    entry = re.sub(r' \(\[[0-9a-f]{8}\]\([^)]*\)\)$', '', entry.strip())
    entry = entry.replace('**BREAKING** ', '')
    entry = re.sub(r'\[([^\]]*)\]\([^)]*\)', r'\1', entry)  # Links.
    entry = re.sub(r'\*\*|`', '', entry).rstrip('.')
    return '• ' + entry[:1].upper() + entry[1:]


def release_notes(changes):
    if not changes:
        return FALLBACK
    if len('\n'.join(changes)) <= LIMIT:
        return '\n'.join(changes)
    kept = []
    for change in changes:
        if len('\n'.join([*kept, change, MORE])) > LIMIT:
            break
        kept.append(change)
    return '\n'.join([*kept, MORE]) if kept else FALLBACK


if __name__ == '__main__':
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    changes = entries(CHANGELOG.read_text(encoding='utf-8'), sys.argv[1])
    if not changes:
        print(f'No user-facing changes for {sys.argv[1]} in CHANGELOG.md, '
              'using a generic note', file=sys.stderr)
    notes = release_notes(changes)
    if len(sys.argv) == 3:
        output = Path(sys.argv[2])
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(notes + '\n', encoding='utf-8')
    else:
        print(notes)
