#!/bin/sh
# build_gmail_whitelist_repo.sh
# Self-extracting builder for the full gmail-whitelist project
# Regenerated fresh, overwrites existing directory

set -e

echo "Building gmail-whitelist project..."

# Remove existing directory if present
if [ -d gmail-whitelist ]; then
    echo "Removing existing gmail-whitelist directory..."
    rm -rf gmail-whitelist
fi

echo "Creating directory tree..."
mkdir -p gmail-whitelist/gmail_whitelist
mkdir -p gmail-whitelist/tests
mkdir -p gmail-whitelist/examples
mkdir -p gmail-whitelist/.github/workflows

###############################################
# gmail_whitelist/__init__.py
###############################################
cat << 'EOF' > gmail-whitelist/gmail_whitelist/__init__.py
"""
gmail-whitelist package
"""
__version__ = "1.0.0"
EOF

###############################################
# gmail_whitelist/core.py
###############################################
cat << 'EOF' > gmail-whitelist/gmail_whitelist/core.py
import xml.etree.ElementTree as ET
from xml.dom import minidom

ATOM_NS = "http://www.w3.org/2005/Atom"
APPS_NS = "http://schemas.google.com/apps/2006"

ET.register_namespace("", ATOM_NS)
ET.register_namespace("apps", APPS_NS)


def prettify(elem):
    """Return a pretty-printed XML string as bytes."""
    rough = ET.tostring(elem, encoding="utf-8")
    reparsed = minidom.parseString(rough)
    return reparsed.toprettyxml(indent="  ", encoding="UTF-8")


def build_whitelist_entry(label, patterns):
    """Create one <entry> element for a whitelist rule."""
    entry = ET.Element(f"{{{ATOM_NS}}}entry")
    ET.SubElement(entry, f"{{{ATOM_NS}}}category", term="filter")

    from_expr = " OR ".join(patterns)

    ET.SubElement(entry, f"{{{APPS_NS}}}property",
                  name="from", value=from_expr)
    ET.SubElement(entry, f"{{{APPS_NS}}}property",
                  name="label", value=label)
    ET.SubElement(entry, f"{{{APPS_NS}}}property",
                  name="shouldArchive", value="true")

    return entry


def build_catchall_entry():
    """Create the final catch-all rule."""
    entry = ET.Element(f"{{{ATOM_NS}}}entry")
    ET.SubElement(entry, f"{{{ATOM_NS}}}category", term="filter")

    ET.SubElement(entry, f"{{{APPS_NS}}}property",
                  name="hasTheWord", value='-{""}')
    ET.SubElement(entry, f"{{{APPS_NS}}}property",
                  name="label", value="Spam")
    ET.SubElement(entry, f"{{{APPS_NS}}}property",
                  name="shouldArchive", value="true")

    return entry


def parse_whitelist_file(path):
    """Parse a whitelist file into a list of (label, patterns)."""
    rules = []

    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue

            parts = line.split()
            if len(parts) < 2:
                raise ValueError(f"Invalid line (needs label + patterns): {line}")

            label = parts[0]
            patterns = parts[1:]
            rules.append((label, patterns))

    return rules


def reverse_export(xml_path, out_stream):
    """Convert Gmail filters.xml back into text rules."""
    tree = ET.parse(xml_path)
    root = tree.getroot()

    for entry in root.findall(f"{{{ATOM_NS}}}entry"):
        props = entry.findall(f"{{{APPS_NS}}}property")

        label = None
        from_expr = None

        for p in props:
            name = p.attrib.get("name")
            value = p.attrib.get("value")

            if name == "label":
                label = value
            elif name == "from":
                from_expr = value

        if label and from_expr:
            patterns = from_expr.split(" OR ")
            print(label, *patterns, file=out_stream)


def build_filters_xml(whitelist_files):
    """Build the complete filters.xml as pretty-printed bytes."""
    feed = ET.Element(f"{{{ATOM_NS}}}feed")

    all_rules = []
    for path in whitelist_files:
        all_rules.extend(parse_whitelist_file(path))

    # Deterministic ordering
    all_rules.sort(key=lambda x: x[0].lower())

    for label, patterns in all_rules:
        feed.append(build_whitelist_entry(label, patterns))

    feed.append(build_catchall_entry())

    return prettify(feed)
EOF

###############################################
# gmail_whitelist/cli.py
###############################################
cat << 'EOF' > gmail-whitelist/gmail_whitelist/cli.py
import argparse
import sys

from .core import build_filters_xml, reverse_export

EXIT_OK = 0
EXIT_ERR = 1
EXIT_BAD_INPUT = 2
EXIT_PARSE_FAIL = 3


def main():
    parser = argparse.ArgumentParser(
        description="Generate Gmail filters.xml from whitelist files."
    )

    parser.add_argument("files", nargs="*", help="Whitelist rule files")
    parser.add_argument("--dry-run", action="store_true",
                        help="Print XML to stdout instead of writing")
    parser.add_argument("--reverse", metavar="XMLFILE",
                        help="Convert filters.xml → text rules")
    parser.add_argument("--output", "-o", metavar="FILE",
                        help="Write XML output to FILE instead of stdout")

    args = parser.parse_args()

    # Reverse export mode
    if args.reverse:
        try:
            reverse_export(args.reverse, sys.stdout)
            return EXIT_OK
        except Exception as e:
            print(f"Error: {e}", file=sys.stderr)
            return EXIT_PARSE_FAIL

    # Normal build mode
    if not args.files:
        print("No whitelist files provided.", file=sys.stderr)
        return EXIT_BAD_INPUT

    try:
        xml_bytes = build_filters_xml(args.files)
    except Exception as e:
        print(f"Error: {e}", file=sys.stderr)
        return EXIT_PARSE_FAIL

    # Dry-run mode
    if args.dry_run:
        sys.stdout.buffer.write(xml_bytes)
        return EXIT_OK

    # Write to output file if specified
    if args.output:
        try:
            with open(args.output, "wb") as f:
                f.write(xml_bytes)
            return EXIT_OK
        except Exception as e:
            print(f"Error writing to {args.output}: {e}", file=sys.stderr)
            return EXIT_ERR

    # Default: stdout
    sys.stdout.buffer.write(xml_bytes)
    return EXIT_OK


if __name__ == "__main__":
    sys.exit(main())
EOF

###############################################
# tests/test_gmail_whitelist_basic.py
###############################################
cat << 'EOF' > gmail-whitelist/tests/test_gmail_whitelist_basic.py
import subprocess
import tempfile
import xml.etree.ElementTree as ET
import os


def run(cmd):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True)


def test_basic_build():
    # Create a simple whitelist file
    with tempfile.NamedTemporaryFile("w", delete=False) as f:
        f.write("SASE tommy@example.com\n")
        fname = f.name

    with tempfile.NamedTemporaryFile("wb", delete=False) as out:
        outname = out.name

    try:
        result = run(f"python -m gmail_whitelist.cli {fname} --output {outname}")
        assert result.returncode == 0, result.stderr

        tree = ET.parse(outname)
        root = tree.getroot()

        entries = root.findall("{http://www.w3.org/2005/Atom}entry")
        # One whitelist entry + one catch-all
        assert len(entries) == 2
    finally:
        os.unlink(fname)
        os.unlink(outname)
EOF

###############################################
# tests/test_gmail_whitelist_reverse.py
###############################################
cat << 'EOF' > gmail-whitelist/tests/test_gmail_whitelist_reverse.py
import subprocess
import tempfile
import os


def run(cmd):
    return subprocess.run(cmd, shell=True, capture_output=True, text=True)


def test_reverse_roundtrip():
    # Build XML from a whitelist
    with tempfile.NamedTemporaryFile("w", delete=False) as f:
        f.write("TestLabel a@b.com c@d.com\n")
        fname = f.name

    with tempfile.NamedTemporaryFile("wb", delete=False) as out:
        outname = out.name

    try:
        build = run(f"python -m gmail_whitelist.cli {fname} --output {outname}")
        assert build.returncode == 0, build.stderr

        # Reverse it
        result = run(f"python -m gmail_whitelist.cli --reverse {outname}")
        assert result.returncode == 0, result.stderr
        assert "TestLabel a@b.com c@d.com" in result.stdout
    finally:
        os.unlink(fname)
        os.unlink(outname)
EOF

###############################################
# examples/whitelist.txt
###############################################
cat << 'EOF' > gmail-whitelist/examples/whitelist.txt
# Example whitelist file
SASE tommyreynolds@yahoo.com oldest.software.guy@gmail.com
Family jeane.reynolds@example.com charles.reynolds@example.com
GitHub no-reply@github.com
EOF

###############################################
# examples/sample_filters.xml
###############################################
cat << 'EOF' > gmail-whitelist/examples/sample_filters.xml
<?xml version="1.0" encoding="UTF-8"?>
<feed xmlns="http://www.w3.org/2005/Atom" xmlns:apps="http://schemas.google.com/apps/2006">
  <entry>
    <category term="filter"/>
    <apps:property name="from" value="tommyreynolds@yahoo.com OR oldest.software.guy@gmail.com"/>
    <apps:property name="label" value="SASE"/>
    <apps:property name="shouldArchive" value="true"/>
  </entry>
  <entry>
    <category term="filter"/>
    <apps:property name="hasTheWord" value="-{&quot;&quot;}"/>
    <apps:property name="label" value="Spam"/>
    <apps:property name="shouldArchive" value="true"/>
  </entry>
</feed>
EOF

###############################################
# pyproject.toml
###############################################
cat << 'EOF' > gmail-whitelist/pyproject.toml
[project]
name = "gmail-whitelist"
version = "1.0.0"
description = "Generate Gmail filters.xml from human-editable whitelist files."
authors = [{ name = "Tommy Reynolds" }]
license = { file = "LICENSE" }
requires-python = ">=3.9"

[project.scripts]
gmail-whitelist = "gmail_whitelist.cli:main"

[build-system]
requires = ["setuptools"]
build-backend = "setuptools.build_meta"
EOF

###############################################
# Makefile
###############################################
cat << 'EOF' > gmail-whitelist/Makefile
PYTHON = python

test:
    $(PYTHON) -m pytest -q

lint:
    flake8 gmail_whitelist

build:
    $(PYTHON) -m build

clean:
    rm -rf dist build *.egg-info
EOF

###############################################
# README.md
###############################################
cat << 'EOF' > gmail-whitelist/README.md
# gmail-whitelist

`gmail-whitelist` generates Gmail `filters.xml` from human-editable whitelist files.

## Install

From the project root:

```bash
pip install .

