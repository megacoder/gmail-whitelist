#!/bin/sh
# build_gmail_whitelist_repo.sh
# Self-extracting builder for the full gmail-whitelist project

set -e

echo "Creating gmail-whitelist/ directory tree..."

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
<PASTE CORE.PY CONTENT HERE>
EOF

###############################################
# gmail_whitelist/cli.py
###############################################
cat << 'EOF' > gmail-whitelist/gmail_whitelist/cli.py
<PASTE CLI.PY CONTENT HERE>
EOF

###############################################
# tests/test_gmail_whitelist_basic.py
###############################################
cat << 'EOF' > gmail-whitelist/tests/test_gmail_whitelist_basic.py
<PASTE BASIC TEST HERE>
EOF

###############################################
# tests/test_gmail_whitelist_reverse.py
###############################################
cat << 'EOF' > gmail-whitelist/tests/test_gmail_whitelist_reverse.py
<PASTE REVERSE TEST HERE>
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
<PASTE PYPROJECT.TOML HERE>
EOF

###############################################
# Makefile
###############################################
cat << 'EOF' > gmail-whitelist/Makefile
<PASTE MAKEFILE HERE>
EOF

###############################################
# README.md
###############################################
cat << 'EOF' > gmail-whitelist/README.md
<PASTE README HERE>
EOF

###############################################
# LICENSE
###############################################
cat << 'EOF' > gmail-whitelist/LICENSE
<PASTE MIT LICENSE HERE>
EOF

###############################################
# GitHub Actions workflow
###############################################
cat << 'EOF' > gmail-whitelist/.github/workflows/gmail-whitelist-tests.yml
<PASTE WORKFLOW HERE>
EOF

echo "gmail-whitelist project created successfully."
echo "You can now run:"
echo "  cd gmail-whitelist"
echo "  zip -r ../gmail-whitelist.zip ."

